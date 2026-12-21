extends Node

signal rankings_updated
signal host_status_changed(is_running: bool)
signal client_request_finished(ok: bool, result: Dictionary)

const DEFAULT_PORT: int = 8080
const HOST_SAVE_PATH: String = "user://rankings.json"
const CLIENT_SAVE_PATH: String = "user://ranking_client.json"
const MAX_CHANGELOG: int = 200
const TARGET_CS: int = 1000
const CONNECT_TIMEOUT_SEC: float = 3.0

# --- 호스트 상태 ---
var _server: TCPServer = null
var _server_peers: Array[Dictionary] = [] # { "peer": StreamPeerTCP, "buf": String, "t0": int }
var is_hosting: bool = false
var host_port: int = DEFAULT_PORT

# --- 공용/호스트 데이터 ---
var version: int = 0
var normal_records: Dictionary = {} # { "학번": { "sec": float, "diff_cs": int, "ts": int } }
var hard_records: Dictionary = {}
var changelog: Array[Dictionary] = [] # [{ "v": int, "mode": "normal"|"hard", "id": String, "sec": float, "diff_cs": int, "ts": int }]

# --- 클라이언트 상태 ---
var host_ip: String = ""
var client_version: int = 0
var pending_queue: Array[Dictionary] = [] # 전송 실패 시 임시 보관

var _client_peer: StreamPeerTCP = null
var _client_buf: String = ""
var _client_payload: Dictionary = {}
var _client_started_msec: int = 0
var _client_busy: bool = false
var _client_req_sent: bool = false

func _ready() -> void:
	_load_client_state()
	if FileAccess.file_exists(HOST_SAVE_PATH):
		_load_host_data()

func _process(_delta: float) -> void:
	if is_hosting and _server != null:
		_process_server()
	if _client_busy:
		_process_client()

# ==============================================================================
# 1. 학번 검증 함수 (추후 학년/반/번호 규칙은 여기만 수정)
# ==============================================================================
const STUDENT_ID_PATTERN := r"^(?:1(?:5(?:0[1-9]|1\d|2[0-5])|[12678](?:0[1-9]|1\d|2[0-6])|[34](?:0[1-9]|1\d|2[0-7]))|2(?:[268](?:0[1-9]|1\d|2[0-7])|[134579](?:0[1-9]|1\d|2[0-8]))|3(?:5(?:0[1-9]|1\d|2[0-7])|[1-478](?:0[1-9]|1\d|2[0-8])|6(?:0[1-9]|[12]\d)))$"

var _student_id_regex: RegEx = null

func is_valid_student_id(student_id: String) -> bool:
	if _student_id_regex == null:
		_student_id_regex = RegEx.new()
		_student_id_regex.compile(STUDENT_ID_PATTERN)
	return _student_id_regex.search(student_id) != null

# ==============================================================================
# 2. 호스트 모드 (서버 시작/중지/초기화)
# ==============================================================================
func start_host(port: int = DEFAULT_PORT) -> Error:
	stop_host()
	host_port = port
	_load_host_data()
	_server = TCPServer.new()
	var err := _server.listen(host_port, "0.0.0.0")
	if err == OK:
		is_hosting = true
		DisplayServer.screen_set_keep_on(true)
		host_status_changed.emit(true)
	else:
		_server = null
		is_hosting = false
		host_status_changed.emit(false)
	return err

func stop_host() -> void:
	for entry in _server_peers:
		var p: StreamPeerTCP = entry["peer"]
		p.disconnect_from_host()
	_server_peers.clear()
	if _server != null:
		_server.stop()
		_server = null
	if is_hosting:
		is_hosting = false
		DisplayServer.screen_set_keep_on(false)
		host_status_changed.emit(false)

func reset_all_rankings() -> void:
	normal_records.clear()
	hard_records.clear()
	changelog.clear()
	version += 1
	client_version = version # 추가
	_save_host_data()
	_save_client_state() # 추가
	rankings_updated.emit()

func get_local_ipv4_list() -> Array[String]:
	var result: Array[String] = []
	for addr in IP.get_local_addresses():
		if addr.count(".") == 3 and not addr.begins_with("127.") and not addr.begins_with("169.254."):
			if not result.has(addr):
				result.append(addr)
	return result

# ==============================================================================
# 3. 클라이언트 설정 / 요청 API
# ==============================================================================
func set_host_config(ip: String, port: int = DEFAULT_PORT) -> void:
	host_ip = ip.strip_edges()
	host_port = port
	_save_client_state()

func is_client_busy() -> bool:
	return _client_busy

func request_ping() -> bool:
	return _send_request({"cmd": "ping"})

func request_sync() -> bool:
	# 호스트 자신이면 통신 불필요
	if is_hosting:
		rankings_updated.emit()
		return true
	return _send_request({"cmd": "sync", "client_version": client_version})

func request_submit_record(student_id: String, sec_val: float, is_hard: bool) -> bool:
	var rec_cs: int = roundi(sec_val * 100.0)
	var diff_cs: int = abs(rec_cs - TARGET_CS)
	var ts: int = int(Time.get_unix_time_from_system())
	var payload := {
		"cmd": "submit",
		"mode": "hard" if is_hard else "normal",
		"id": student_id,
		"sec": sec_val,
		"diff_cs": diff_cs,
		"ts": ts
	}

	# 호스트 기기에서 직접 플레이한 경우 로컬에서 바로 반영
	if is_hosting:
		var res := _apply_record(payload["mode"], student_id, sec_val, diff_cs, ts)
		client_request_finished.emit(true, res)
		return true

	return _send_request(payload)

func retry_pending_one() -> bool:
	if pending_queue.is_empty() or _client_busy:
		return false
	var next_item: Dictionary = pending_queue[0]
	return _send_request(next_item)

func _send_request(payload: Dictionary) -> bool:
	if _client_busy:
		return false
	if host_ip.is_empty():
		client_request_finished.emit(false, {"error": "no_host_ip", "msg": "호스트 IP가 설정되지 않았습니다."})
		return false

	_client_peer = StreamPeerTCP.new()
	var err := _client_peer.connect_to_host(host_ip, host_port)
	if err != OK:
		_client_peer = null
		if payload.get("cmd") == "submit":
			_enqueue_pending(payload)
		client_request_finished.emit(false, {"error": "connect_fail", "msg": "호스트에 연결할 수 없습니다."})
		return false

	_client_payload = payload
	_client_buf = ""
	_client_started_msec = Time.get_ticks_msec()
	_client_req_sent = false
	_client_busy = true
	return true

# ==============================================================================
# 4. 내부 TCP 처리 (서버 / 클라이언트)
# ==============================================================================
func _process_server() -> void:
	while _server.is_connection_available():
		var peer := _server.take_connection()
		if peer != null:
			_server_peers.append({"peer": peer, "buf": "", "t0": Time.get_ticks_msec(), "closing": false, "close_at": 0})

	var now := Time.get_ticks_msec()
	var i := _server_peers.size() - 1
	while i >= 0:
		var entry: Dictionary = _server_peers[i]
		var peer: StreamPeerTCP = entry["peer"]
		peer.poll()
		var st := peer.get_status()

		# 이미 응답을 보낸 연결은 클라이언트가 끊거나 0.5초 뒤 안전하게 종료
		if bool(entry.get("closing", false)):
			if st == StreamPeerTCP.STATUS_NONE or st == StreamPeerTCP.STATUS_ERROR or now >= int(entry.get("close_at", 0)):
				peer.disconnect_from_host()
				_server_peers.remove_at(i)
			i -= 1
			continue

		var elapsed_ms := now - int(entry["t0"])
		if st == StreamPeerTCP.STATUS_ERROR or st == StreamPeerTCP.STATUS_NONE or elapsed_ms > 5000:
			peer.disconnect_from_host()
			_server_peers.remove_at(i)
			i -= 1
			continue

		if st == StreamPeerTCP.STATUS_CONNECTED:
			var avail := peer.get_available_bytes()
			if avail > 0:
				var chunk := peer.get_utf8_string(avail)
				entry["buf"] = String(entry["buf"]) + chunk
				var nl_idx := String(entry["buf"]).find("\n")
				if nl_idx != -1:
					var line := String(entry["buf"]).substr(0, nl_idx)
					var resp := _handle_server_command(line)
					var out := (JSON.stringify(resp) + "\n").to_utf8_buffer()
					peer.put_data(out)
					entry["closing"] = true
					entry["close_at"] = now + 500
		i -= 1

func _handle_server_command(raw_json: String) -> Dictionary:
	var parsed = JSON.parse_string(raw_json)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"ok": false, "error": "bad_json"}

	var req: Dictionary = parsed
	var cmd: String = str(req.get("cmd", ""))

	match cmd:
		"ping":
			return {
				"ok": true,
				"cmd": "ping",
				"version": version,
				"normal_count": normal_records.size(),
				"hard_count": hard_records.size()
			}

		"submit":
			var mode: String = str(req.get("mode", "normal"))
			var sid: String = str(req.get("id", ""))
			var sec_val: float = float(req.get("sec", 0.0))
			var diff_cs: int = int(req.get("diff_cs", 9999))
			var ts: int = int(req.get("ts", Time.get_unix_time_from_system()))
			if not is_valid_student_id(sid):
				return {"ok": false, "cmd": "submit", "error": "invalid_id"}
			return _apply_record(mode, sid, sec_val, diff_cs, ts)

		"sync":
			var cv: int = int(req.get("client_version", 0))
			if cv == version:
				return {"ok": true, "cmd": "sync", "status": "up_to_date", "version": version}
			if cv > 0 and cv < version and not changelog.is_empty():
				var first_v: int = int(changelog[0].get("v", 0))
				if cv >= first_v - 1:
					var changes: Array[Dictionary] = []
					for c in changelog:
						if int(c.get("v", 0)) > cv:
							changes.append(c)
					return {
						"ok": true,
						"cmd": "sync",
						"status": "diff",
						"version": version,
						"changes": changes
					}
			# 첫 접속 / 초기화됨 / 로그 범위 초과 → 전체 전송
			return {
				"ok": true,
				"cmd": "sync",
				"status": "full",
				"version": version,
				"normal": normal_records,
				"hard": hard_records
			}

		_:
			return {"ok": false, "error": "unknown_cmd"}

func _apply_record(mode: String, sid: String, sec_val: float, diff_cs: int, ts: int) -> Dictionary:
	var target_dict: Dictionary = hard_records if mode == "hard" else normal_records
	var status: String = ""

	if not target_dict.has(sid):
		target_dict[sid] = {"sec": sec_val, "diff_cs": diff_cs, "ts": ts}
		status = "created"
	else:
		var old_diff: int = int(target_dict[sid].get("diff_cs", 99999))
		if diff_cs < old_diff:
			target_dict[sid] = {"sec": sec_val, "diff_cs": diff_cs, "ts": ts}
			status = "updated"
		elif diff_cs == old_diff:
			status = "tied"
		else:
			status = "kept_old"

	if status == "created" or status == "updated":
		version += 1
		changelog.append({
			"v": version,
			"mode": mode,
			"id": sid,
			"sec": sec_val,
			"diff_cs": diff_cs,
			"ts": ts
		})
		if changelog.size() > MAX_CHANGELOG:
			changelog.pop_front()
		_save_host_data()
		_save_client_state() # 추가: 호스트 자신도 최신 랭킹을 로컬에 저장
		rankings_updated.emit()

	return {
		"ok": true,
		"cmd": "submit",
		"status": status,
		"version": version,
		"mode": mode,
		"id": sid,
		"sec": target_dict[sid]["sec"],
		"diff_cs": target_dict[sid]["diff_cs"]
	}

func _process_client() -> void:
	if _client_peer == null:
		_finish_client(false, {"error": "no_peer"})
		return

	_client_peer.poll()
	var st := _client_peer.get_status()
	var elapsed_sec := (Time.get_ticks_msec() - _client_started_msec) / 1000.0

	if elapsed_sec > CONNECT_TIMEOUT_SEC or st == StreamPeerTCP.STATUS_ERROR:
		if _client_payload.get("cmd") == "submit":
			_enqueue_pending(_client_payload)
		_finish_client(false, {"error": "timeout_or_error", "msg": "호스트 응답 없음 (IP/와이파이 확인)"})
		return

	if st == StreamPeerTCP.STATUS_CONNECTED:
		if not _client_req_sent:
			var out := (JSON.stringify(_client_payload) + "\n").to_utf8_buffer()
			var err := _client_peer.put_data(out)
			if err != OK:
				if _client_payload.get("cmd") == "submit":
					_enqueue_pending(_client_payload)
				_finish_client(false, {"error": "send_fail", "msg": "전송 중 연결이 끊어졌습니다."})
				return
			_client_req_sent = true
			return # 전송한 프레임에는 바로 읽지 않고 다음 프레임에서 응답 확인

		_client_peer.poll()
		if _client_peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_finish_client(false, {"error": "closed"})
			return

		var avail := _client_peer.get_available_bytes()
		if avail < 0:
			_finish_client(false, {"error": "closed"})
			return
		if avail > 0:
			_client_buf += _client_peer.get_utf8_string(avail)
			var nl_idx := _client_buf.find("\n")
			if nl_idx != -1:
				var line := _client_buf.substr(0, nl_idx)
				var parsed = JSON.parse_string(line)
				if typeof(parsed) == TYPE_DICTIONARY:
					_handle_client_response(parsed)
				else:
					_finish_client(false, {"error": "bad_response"})
	elif st == StreamPeerTCP.STATUS_NONE and _client_req_sent:
		_finish_client(false, {"error": "closed"})

func _handle_client_response(resp: Dictionary) -> void:
	var ok: bool = bool(resp.get("ok", false))
	var cmd: String = str(resp.get("cmd", ""))

	if ok and cmd == "sync":
		var st: String = str(resp.get("status", ""))
		if st == "full":
			normal_records = resp.get("normal", {}).duplicate(true)
			hard_records = resp.get("hard", {}).duplicate(true)
			client_version = int(resp.get("version", 0))
			_save_client_state()
			rankings_updated.emit()
		elif st == "diff":
			var changes: Array = resp.get("changes", [])
			for c in changes:
				var mode: String = str(c.get("mode", "normal"))
				var sid: String = str(c.get("id", ""))
				var d := hard_records if mode == "hard" else normal_records
				d[sid] = {
					"sec": float(c.get("sec", 0.0)),
					"diff_cs": int(c.get("diff_cs", 0)),
					"ts": int(c.get("ts", 0))
				}
			client_version = int(resp.get("version", client_version))
			_save_client_state()
			rankings_updated.emit()
	elif ok and cmd == "submit":
		# 임시 큐에 들어있던 항목이면 제거
		if not pending_queue.is_empty() and pending_queue[0] == _client_payload:
			pending_queue.pop_front()
		_save_client_state()

	_finish_client(ok, resp)

func _finish_client(ok: bool, result: Dictionary) -> void:
	if _client_peer != null:
		_client_peer.disconnect_from_host()
		_client_peer = null
	_client_busy = false
	_client_req_sent = false
	_client_buf = ""
	client_request_finished.emit(ok, result)

# ==============================================================================
# 5. 정렬 및 표시 헬퍼
# ==============================================================================
func get_sorted_list(is_hard: bool) -> Array[Dictionary]:
	var src: Dictionary = hard_records if is_hard else normal_records
	var arr: Array[Dictionary] = []
	for sid in src.keys():
		var item: Dictionary = src[sid]
		arr.append({
			"id": str(sid),
			"sec": float(item.get("sec", 0.0)),
			"diff_cs": int(item.get("diff_cs", 0)),
			"ts": int(item.get("ts", 0))
		})
	arr.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["diff_cs"]) != int(b["diff_cs"]):
			return int(a["diff_cs"]) < int(b["diff_cs"])
		return int(a["ts"]) < int(b["ts"])
	)
	return arr

func format_relative_time(ts: int) -> String:
	var diff: int = maxi(0, int(Time.get_unix_time_from_system()) - ts)
	if diff < 60:
		return "방금 전"
	var mins: int = diff / 60
	if mins < 60:
		return "%d분 전" % mins
	var hours: int = mins / 60
	var rem_mins: int = mins % 60
	if rem_mins == 0:
		return "%d시간 전" % hours
	return "%d시간 %d분 전" % [hours, rem_mins]

# ==============================================================================
# 6. 파일 저장 / 불러오기
# ==============================================================================
func _enqueue_pending(payload: Dictionary) -> void:
	pending_queue.append(payload.duplicate(true))
	_save_client_state()

func _save_host_data() -> void:
	var f := FileAccess.open(HOST_SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	var data := {
		"version": version,
		"normal": normal_records,
		"hard": hard_records,
		"changelog": changelog
	}
	f.store_string(JSON.stringify(data))
	f.flush()
	f.close()

func _load_host_data() -> void:
	if not FileAccess.file_exists(HOST_SAVE_PATH):
		return
	var f := FileAccess.open(HOST_SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	version = int(parsed.get("version", 0))
	normal_records = parsed.get("normal", {}).duplicate(true)
	hard_records = parsed.get("hard", {}).duplicate(true)
	changelog.clear()
	for c in parsed.get("changelog", []):
		if typeof(c) == TYPE_DICTIONARY:
			changelog.append(c)

func _save_client_state() -> void:
	var f := FileAccess.open(CLIENT_SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	var data := {
		"host_ip": host_ip,
		"host_port": host_port,
		"client_version": client_version,
		"normal": normal_records,
		"hard": hard_records,
		"pending_queue": pending_queue
	}
	f.store_string(JSON.stringify(data))
	f.flush()
	f.close()

func _load_client_state() -> void:
	if not FileAccess.file_exists(CLIENT_SAVE_PATH):
		return
	var f := FileAccess.open(CLIENT_SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	host_ip = str(parsed.get("host_ip", ""))
	host_port = int(parsed.get("host_port", DEFAULT_PORT))
	client_version = int(parsed.get("client_version", 0))
	normal_records = parsed.get("normal", {}).duplicate(true)
	hard_records = parsed.get("hard", {}).duplicate(true)
	pending_queue.clear()
	for p in parsed.get("pending_queue", []):
		if typeof(p) == TYPE_DICTIONARY:
			pending_queue.append(p)
			
			
func predict_rank(sec_val: float, is_hard: bool) -> int:
	var my_diff: int = abs(roundi(sec_val * 100.0) - TARGET_CS)
	var list := get_sorted_list(is_hard) 
	var better_count := 0
	for item in list:
		if int(item["diff_cs"]) < my_diff:
			better_count += 1
	return better_count + 1
