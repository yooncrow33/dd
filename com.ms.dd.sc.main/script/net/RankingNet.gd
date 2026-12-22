extends Node

signal rankings_updated
signal prizes_updated
signal host_status_changed(is_running: bool)
signal client_request_finished(ok: bool, result: Dictionary)

const DEFAULT_PORT: int = 8080
const HOST_SAVE_PATH: String = "user://rankings.json"
const HOST_PRIZE_SAVE_PATH: String = "user://prizes.json"
const CLIENT_SAVE_PATH: String = "user://ranking_client.json"
const MAX_CHANGELOG: int = 200
const TARGET_CS: int = 1000
const CONNECT_TIMEOUT_SEC: float = 3.0

# ==============================================================================
# 상품 마스터 데이터 및 모드별 노출 배열 (언제든 배열에서 ID만 추가/제거)
# ==============================================================================
const PRIZE_CATALOG: Dictionary = {
	"snack_set": {
		"id": "snack_set",
		"name": "과자선물세트",
		"desc": "많은 양의 까까",
		"image": "res://prize_snack_set.png",
		"max_qty": 2,
	},
	"chiikawa_big": {
		"id": "chiikawa_big",
		"name": "대형 치이카와 인형",
		"desc": "큰 치이카와",
		"image": "res://prize_chiikawa_big.png",
		"max_qty": 1,
	},
	"chiikawa_toilet": {
		"id": "chiikawa_toilet",
		"name": "치이카와 변기 키링",
		"desc": "뿌지직",
		"image": "res://prize_chiikawa_toilet.png",
		"max_qty": 6,
	},
	"banana_duck": {
		"id": "banana_duck",
		"name": "바나나 오리 인형",
		"desc": "꿱꿱꿱",
		"image": "res://prize_banana_duck.png",
		"max_qty": 2,
	},
	"loopy_big": {
		"id": "loopy_big",
		"name": "잔망루피 대형인형",
		"desc": "^^",
		"image": "res://prize_loopy_big.png",
		"max_qty": 1,
	},
}

const NORMAL_PRIZE_IDS: Array[String] = [
	"snack_set",
	"chiikawa_big",
	"chiikawa_toilet",
	"banana_duck",
	"loopy_big",
]

const HARD_PRIZE_IDS: Array[String] = [
	"snack_set",
	"chiikawa_big",
	"chiikawa_toilet",
	"banana_duck",
	"loopy_big",
]

# --- 호스트 상태 ---
var _server: TCPServer = null
var _server_peers: Array[Dictionary] = []
var is_hosting: bool = false
var host_port: int = DEFAULT_PORT

# --- 공용/호스트 데이터 ---
var version: int = 0
var normal_records: Dictionary = {}
var hard_records: Dictionary = {}
var changelog: Array[Dictionary] = []

# --- 상품 재고 (랭킹과 별도 관리) ---
var prize_stocks: Dictionary = {}

# --- 클라이언트 상태 ---
var host_ip: String = ""
var client_version: int = 0
var pending_queue: Array[Dictionary] = []

var _client_peer: StreamPeerTCP = null
var _client_buf: String = ""
var _client_payload: Dictionary = {}
var _client_started_msec: int = 0
var _client_busy: bool = false
var _client_req_sent: bool = false

func _ready() -> void:
	_init_default_prize_stocks()
	_load_client_state()
	if FileAccess.file_exists(HOST_SAVE_PATH):
		_load_host_data()
	if FileAccess.file_exists(HOST_PRIZE_SAVE_PATH):
		_load_host_prizes()

func _process(_delta: float) -> void:
	if is_hosting and _server != null:
		_process_server()
	if _client_busy:
		_process_client()

# ==============================================================================
# 1. 학번 검증 함수
# ==============================================================================
const STUDENT_ID_PATTERN := r"^(?:1(?:5(?:0[1-9]|1\d|2[0-5])|[12678](?:0[1-9]|1\d|2[0-6])|[34](?:0[1-9]|1\d|2[0-7]))|2(?:[268](?:0[1-9]|1\d|2[0-7])|[134579](?:0[1-9]|1\d|2[0-8]))|3(?:5(?:0[1-9]|1\d|2[0-7])|[1-478](?:0[1-9]|1\d|2[0-8])|6(?:0[1-9]|[12]\d)))$"

var _student_id_regex: RegEx = null

func is_valid_student_id(student_id: String) -> bool:
	if _student_id_regex == null:
		_student_id_regex = RegEx.new()
		_student_id_regex.compile(STUDENT_ID_PATTERN)
	return _student_id_regex.search(student_id) != null

# ==============================================================================
# 2. 상품 헬퍼
# ==============================================================================
func _init_default_prize_stocks() -> void:
	prize_stocks.clear()
	for pid in PRIZE_CATALOG.keys():
		prize_stocks[pid] = int(PRIZE_CATALOG[pid]["max_qty"])

func _normalize_prize_stocks() -> void:
	for pid in PRIZE_CATALOG.keys():
		var max_q := int(PRIZE_CATALOG[pid]["max_qty"])
		if not prize_stocks.has(pid):
			prize_stocks[pid] = max_q
		else:
			prize_stocks[pid] = clampi(int(prize_stocks[pid]), 0, max_q)

func get_prize_ids_for_mode(is_hard: bool) -> Array[String]:
	return HARD_PRIZE_IDS if is_hard else NORMAL_PRIZE_IDS

func get_prize_info(prize_id: String) -> Dictionary:
	return PRIZE_CATALOG.get(prize_id, {})

func get_prize_qty(prize_id: String) -> int:
	if not PRIZE_CATALOG.has(prize_id):
		return 0
	return maxi(0, int(prize_stocks.get(prize_id, PRIZE_CATALOG[prize_id]["max_qty"])))

func reset_all_prizes_local() -> void:
	_init_default_prize_stocks()
	_save_host_prizes()
	_save_client_state()
	prizes_updated.emit()

# ==============================================================================
# 3. 호스트 모드 (서버 시작/중지/초기화)
# ==============================================================================
func start_host(port: int = DEFAULT_PORT) -> Error:
	stop_host()
	host_port = port
	_load_host_data()
	_load_host_prizes()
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
	client_version = version
	_save_host_data()
	_save_client_state()
	rankings_updated.emit()

func get_local_ipv4_list() -> Array[String]:
	var result: Array[String] = []
	for addr in IP.get_local_addresses():
		if addr.count(".") == 3 and not addr.begins_with("127.") and not addr.begins_with("169.254."):
			if not result.has(addr):
				result.append(addr)
	return result

# ==============================================================================
# 4. 클라이언트 설정 / 요청 API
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
	if is_hosting:
		rankings_updated.emit()
		return true
	return _send_request({"cmd": "sync", "client_version": client_version})

func request_prize_sync() -> bool:
	if is_hosting:
		prizes_updated.emit()
		client_request_finished.emit(true, {"ok": true, "cmd": "prize_sync", "prizes": prize_stocks.duplicate(true)})
		return true
	return _send_request({"cmd": "prize_sync"})

func request_claim_prize(prize_id: String) -> bool:
	if not PRIZE_CATALOG.has(prize_id):
		client_request_finished.emit(false, {"cmd": "claim_prize", "error": "invalid_prize", "msg": "존재하지 않는 상품입니다."})
		return false
	if is_hosting:
		var res := _apply_claim_prize(prize_id)
		client_request_finished.emit(bool(res.get("ok", false)), res)
		return true
	return _send_request({"cmd": "claim_prize", "id": prize_id})

func request_admin_set_prize(prize_id: String, qty: int) -> bool:
	if not PRIZE_CATALOG.has(prize_id):
		client_request_finished.emit(false, {"cmd": "admin_set_prize", "error": "invalid_prize"})
		return false
	if is_hosting:
		var res := _apply_admin_set_prize(prize_id, qty)
		client_request_finished.emit(true, res)
		return true
	return _send_request({"cmd": "admin_set_prize", "id": prize_id, "qty": qty})

func request_admin_reset_prizes() -> bool:
	if is_hosting:
		reset_all_prizes_local()
		client_request_finished.emit(true, {"ok": true, "cmd": "admin_reset_prizes", "prizes": prize_stocks.duplicate(true)})
		return true
	return _send_request({"cmd": "admin_reset_prizes"})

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
		client_request_finished.emit(false, {"cmd": str(payload.get("cmd", "")), "error": "no_host_ip", "msg": "호스트 IP가 설정되지 않았습니다."})
		return false

	_client_peer = StreamPeerTCP.new()
	var err := _client_peer.connect_to_host(host_ip, host_port)
	if err != OK:
		_client_peer = null
		if payload.get("cmd") == "submit":
			_enqueue_pending(payload)
		client_request_finished.emit(false, {"cmd": str(payload.get("cmd", "")), "error": "connect_fail", "msg": "호스트에 연결할 수 없습니다."})
		return false

	_client_payload = payload
	_client_buf = ""
	_client_started_msec = Time.get_ticks_msec()
	_client_req_sent = false
	_client_busy = true
	return true

# ==============================================================================
# 5. 내부 TCP 처리 (서버 / 클라이언트)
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
			return {
				"ok": true,
				"cmd": "sync",
				"status": "full",
				"version": version,
				"normal": normal_records,
				"hard": hard_records
			}

		"prize_sync":
			return {
				"ok": true,
				"cmd": "prize_sync",
				"prizes": prize_stocks.duplicate(true)
			}

		"claim_prize":
			var pid: String = str(req.get("id", ""))
			if not PRIZE_CATALOG.has(pid):
				return {"ok": false, "cmd": "claim_prize", "error": "invalid_prize"}
			return _apply_claim_prize(pid)

		"admin_set_prize":
			var pid_set: String = str(req.get("id", ""))
			var qty_set: int = int(req.get("qty", 0))
			if not PRIZE_CATALOG.has(pid_set):
				return {"ok": false, "cmd": "admin_set_prize", "error": "invalid_prize"}
			return _apply_admin_set_prize(pid_set, qty_set)

		"admin_reset_prizes":
			reset_all_prizes_local()
			return {
				"ok": true,
				"cmd": "admin_reset_prizes",
				"prizes": prize_stocks.duplicate(true)
			}

		_:
			return {"ok": false, "error": "unknown_cmd"}

func _apply_claim_prize(prize_id: String) -> Dictionary:
	_normalize_prize_stocks()
	var current_qty := int(prize_stocks.get(prize_id, 0))
	if current_qty <= 0:
		return {
			"ok": false,
			"cmd": "claim_prize",
			"error": "out_of_stock",
			"id": prize_id,
			"prizes": prize_stocks.duplicate(true),
			"msg": "이미 소진된 상품입니다."
		}
	prize_stocks[prize_id] = current_qty - 1
	_save_host_prizes()
	_save_client_state()
	prizes_updated.emit()
	return {
		"ok": true,
		"cmd": "claim_prize",
		"id": prize_id,
		"qty": prize_stocks[prize_id],
		"prizes": prize_stocks.duplicate(true)
	}

func _apply_admin_set_prize(prize_id: String, qty: int) -> Dictionary:
	_normalize_prize_stocks()
	var max_q := int(PRIZE_CATALOG[prize_id]["max_qty"])
	prize_stocks[prize_id] = clampi(qty, 0, max_q)
	_save_host_prizes()
	_save_client_state()
	prizes_updated.emit()
	return {
		"ok": true,
		"cmd": "admin_set_prize",
		"id": prize_id,
		"qty": prize_stocks[prize_id],
		"prizes": prize_stocks.duplicate(true)
	}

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
		_save_client_state()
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
		_finish_client(false, {"cmd": str(_client_payload.get("cmd", "")), "error": "no_peer"})
		return

	_client_peer.poll()
	var st := _client_peer.get_status()
	var elapsed_sec := (Time.get_ticks_msec() - _client_started_msec) / 1000.0

	if elapsed_sec > CONNECT_TIMEOUT_SEC or st == StreamPeerTCP.STATUS_ERROR:
		if _client_payload.get("cmd") == "submit":
			_enqueue_pending(_client_payload)
		_finish_client(false, {"cmd": str(_client_payload.get("cmd", "")), "error": "timeout_or_error", "msg": "호스트 응답 없음 (IP/와이파이 확인)"})
		return

	if st == StreamPeerTCP.STATUS_CONNECTED:
		if not _client_req_sent:
			var out := (JSON.stringify(_client_payload) + "\n").to_utf8_buffer()
			var err := _client_peer.put_data(out)
			if err != OK:
				if _client_payload.get("cmd") == "submit":
					_enqueue_pending(_client_payload)
				_finish_client(false, {"cmd": str(_client_payload.get("cmd", "")), "error": "send_fail", "msg": "전송 중 연결이 끊어졌습니다."})
				return
			_client_req_sent = true
			return

		_client_peer.poll()
		if _client_peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_finish_client(false, {"cmd": str(_client_payload.get("cmd", "")), "error": "closed"})
			return

		var avail := _client_peer.get_available_bytes()
		if avail < 0:
			_finish_client(false, {"cmd": str(_client_payload.get("cmd", "")), "error": "closed"})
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
					_finish_client(false, {"cmd": str(_client_payload.get("cmd", "")), "error": "bad_response"})
	elif st == StreamPeerTCP.STATUS_NONE and _client_req_sent:
		_finish_client(false, {"cmd": str(_client_payload.get("cmd", "")), "error": "closed"})

func _handle_client_response(resp: Dictionary) -> void:
	var ok: bool = bool(resp.get("ok", false))
	var cmd: String = str(resp.get("cmd", ""))

	if resp.has("prizes") and typeof(resp["prizes"]) == TYPE_DICTIONARY:
		prize_stocks = (resp["prizes"] as Dictionary).duplicate(true)
		_normalize_prize_stocks()
		_save_client_state()
		prizes_updated.emit()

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
# 6. 정렬 및 표시 헬퍼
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
# 7. 파일 저장 / 불러오기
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

func _save_host_prizes() -> void:
	var f := FileAccess.open(HOST_PRIZE_SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"prizes": prize_stocks}))
	f.flush()
	f.close()

func _load_host_prizes() -> void:
	if not FileAccess.file_exists(HOST_PRIZE_SAVE_PATH):
		_init_default_prize_stocks()
		return
	var f := FileAccess.open(HOST_PRIZE_SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	if parsed.has("prizes") and typeof(parsed["prizes"]) == TYPE_DICTIONARY:
		prize_stocks = (parsed["prizes"] as Dictionary).duplicate(true)
	_normalize_prize_stocks()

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
		"pending_queue": pending_queue,
		"prize_stocks": prize_stocks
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
	if parsed.has("prize_stocks") and typeof(parsed["prize_stocks"]) == TYPE_DICTIONARY:
		prize_stocks = (parsed["prize_stocks"] as Dictionary).duplicate(true)
		_normalize_prize_stocks()

func predict_rank(sec_val: float, is_hard: bool) -> int:
	var my_diff: int = abs(roundi(sec_val * 100.0) - TARGET_CS)
	var list := get_sorted_list(is_hard)
	var ahead_count := 0
	for item in list:
		if int(item["diff_cs"]) <= my_diff:
			ahead_count += 1
	return ahead_count + 1
