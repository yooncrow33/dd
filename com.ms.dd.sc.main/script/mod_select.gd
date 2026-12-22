extends Control

const HOST_BOARD_SCENE := "res://com.ms.dd.sc.main/scene/host_board.tscn"
const AUTO_REFRESH_INTERVAL := 60.0

var _showing_hard: bool = false
var _auto_refresh_timer: Timer

@onready var btn_rank_normal: Button = %BtnRankNormal
@onready var btn_rank_hard: Button = %BtnRankHard
@onready var btn_refresh_rank: Button = %BtnRefreshRank
@onready var btn_net_setting: Button = %BtnNetSetting
@onready var mod_rank_list: VBoxContainer = %ModRankList

@onready var net_popup: ColorRect = %NetPopup
@onready var input_host_ip: LineEdit = %InputHostIp
@onready var label_ping_result: Label = %LabelPingResult
@onready var btn_save_ping: Button = %BtnSavePing
@onready var btn_close_net: Button = %BtnCloseNet
@onready var btn_go_host: Button = %BtnGoHost

const RANK_FONT: Font = preload("res://HadaMono-Bold.ttf")

func _ready() -> void:
	$CenterContainer/VBoxContainer/VBoxModeSelect/HBoxContainer/BtnNormal.pressed.connect(_on_mode_selected.bind(false))
	$CenterContainer/VBoxContainer/VBoxModeSelect/HBoxContainer/BtnHard.pressed.connect(_on_mode_selected.bind(true))
	$BtnDevBack.pressed.connect(_on_dev_back_pressed)

	btn_rank_normal.pressed.connect(_switch_rank_tab.bind(false))
	btn_rank_hard.pressed.connect(_switch_rank_tab.bind(true))
	btn_refresh_rank.pressed.connect(_on_refresh_pressed)
	btn_net_setting.pressed.connect(_open_net_popup)

	btn_save_ping.pressed.connect(_on_save_and_ping)
	btn_close_net.pressed.connect(func() -> void: net_popup.visible = false)
	btn_go_host.pressed.connect(_on_go_host_pressed)

	net_popup.visible = false

	if not RankingNet.rankings_updated.is_connected(_refresh_rank_list):
		RankingNet.rankings_updated.connect(_refresh_rank_list)
	if not RankingNet.client_request_finished.is_connected(_on_net_response):
		RankingNet.client_request_finished.connect(_on_net_response)

	_setup_auto_refresh_timer()
	_switch_rank_tab(false)
	_try_auto_sync()

func _setup_auto_refresh_timer() -> void:
	_auto_refresh_timer = Timer.new()
	_auto_refresh_timer.wait_time = AUTO_REFRESH_INTERVAL
	_auto_refresh_timer.one_shot = false
	_auto_refresh_timer.autostart = true
	_auto_refresh_timer.timeout.connect(_on_auto_refresh_timeout)
	add_child(_auto_refresh_timer)

func _on_auto_refresh_timeout() -> void:
	_refresh_rank_list()
	if not RankingNet.is_hosting:
		_try_auto_sync()

func _try_auto_sync() -> void:
	if not RankingNet.host_ip.is_empty() and not RankingNet.is_client_busy():
		RankingNet.request_sync()

func _switch_rank_tab(is_hard: bool) -> void:
	_showing_hard = is_hard
	btn_rank_normal.disabled = not is_hard
	btn_rank_hard.disabled = is_hard
	_refresh_rank_list()

func _on_refresh_pressed() -> void:
	if RankingNet.is_hosting:
		_refresh_rank_list()
		return
	if RankingNet.host_ip.is_empty():
		_open_net_popup()
		label_ping_result.text = "먼저 호스트 IP를 입력해 주세요."
		label_ping_result.add_theme_color_override("font_color", Color(1.0, 0.7, 0.35))
		return
	btn_refresh_rank.disabled = true
	btn_refresh_rank.text = "갱신 중..."
	if _auto_refresh_timer:
		_auto_refresh_timer.start()
	if not RankingNet.pending_queue.is_empty():
		RankingNet.retry_pending_one()
	else:
		RankingNet.request_sync()

func _refresh_rank_list() -> void:
	for child in mod_rank_list.get_children():
		child.queue_free()

	var list := RankingNet.get_sorted_list(_showing_hard)
	if list.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "아직 등록된 기록이 없습니다."
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.add_theme_font_override("font", RANK_FONT)
		empty_lbl.add_theme_color_override("font_color", Color.BLACK)
		empty_lbl.add_theme_font_size_override("font_size", 32)
		mod_rank_list.add_child(empty_lbl)
		return

	var rank := 1
	for item in list:
		var lbl := Label.new()
		var diff_sec := float(item["diff_cs"]) / 100.0
		var rel_time := RankingNet.format_relative_time(int(item["ts"]))
		
		var rank_str := "%3d위" % rank
		var id_str := _pad_right(str(item["id"]), 4) # 닉네임 최대 폭에 맞게 조절
		
		lbl.text = "%s  %s - 오차 %5.2f초 / %s" % [
			rank_str,
			id_str,
			diff_sec,
			rel_time
		]
		lbl.add_theme_font_override("font", RANK_FONT)
		lbl.add_theme_color_override("font_color", Color.BLACK)
		lbl.add_theme_font_size_override("font_size", 32)
		mod_rank_list.add_child(lbl)
		rank += 1

func _open_net_popup() -> void:
	input_host_ip.text = RankingNet.host_ip
	label_ping_result.text = ""
	net_popup.visible = true

func _on_save_and_ping() -> void:
	var ip := input_host_ip.text.strip_edges()
	if ip.is_empty():
		label_ping_result.text = "IP 주소를 입력해 주세요."
		label_ping_result.add_theme_color_override("font_color", Color(1.0, 0.4, 0.4))
		return
	RankingNet.set_host_config(ip)
	label_ping_result.text = "연결 테스트 중..."
	label_ping_result.add_theme_color_override("font_color", Color(0.9, 0.9, 0.6))
	btn_save_ping.disabled = true
	RankingNet.request_ping()

func _on_net_response(ok: bool, result: Dictionary) -> void:
	var cmd := str(result.get("cmd", ""))
	if cmd == "ping" or not ok:
		btn_save_ping.disabled = false
		if ok:
			label_ping_result.text = "연결 성공! (일반 %d명 / 하드 %d명)" % [
				int(result.get("normal_count", 0)),
				int(result.get("hard_count", 0))
			]
			label_ping_result.add_theme_color_override("font_color", Color(0.2, 0.75, 0.3))
			RankingNet.request_sync()
		else:
			var err_msg := str(result.get("msg", "IP와 같은 와이파이인지 확인하세요."))
			label_ping_result.text = "연결 실패! %s" % err_msg
			label_ping_result.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35))

	if cmd == "sync" or cmd == "submit" or not ok:
		btn_refresh_rank.disabled = false
		btn_refresh_rank.text = "새로고침"

func _disconnect_signals() -> void:
	if _auto_refresh_timer:
		_auto_refresh_timer.stop()
	if RankingNet.rankings_updated.is_connected(_refresh_rank_list):
		RankingNet.rankings_updated.disconnect(_refresh_rank_list)
	if RankingNet.client_request_finished.is_connected(_on_net_response):
		RankingNet.client_request_finished.disconnect(_on_net_response)

func _on_mode_selected(hard: bool) -> void:
	_disconnect_signals()
	GameData.is_hard_mode = hard
	SceneTransition.change_scene_to_file("res://com.ms.dd.sc.main/scene/timer_game.tscn")

func _on_go_host_pressed() -> void:
	_disconnect_signals()
	SceneTransition.change_scene_to_file(HOST_BOARD_SCENE)

func _on_dev_back_pressed() -> void:
	_disconnect_signals()
	SceneTransition.change_scene_to_file("res://com.ms.dd.sc.main/scene/dev_menu.tscn")
	
# 표시 너비 계산 (한글/전각 문자 2칸, 영문/숫자/기호 1칸)
func _get_display_width(text: String) -> int:
	var w := 0
	for i in text.length():
		var code := text.unicode_at(i)
		# 한글 자모, 완성형 한글, 전각 문자 대역
		if (code >= 0x1100 and code <= 0x11FF) \
			or (code >= 0x3130 and code <= 0x318F) \
			or (code >= 0xAC00 and code <= 0xD7AF) \
			or (code >= 0xFF00 and code <= 0xFFEF):
			w += 2
		else:
			w += 1
	return w

# 원하는 표시 너비(target_width)만큼 오른쪽에 공백 채우기
func _pad_right(text: String, target_width: int) -> String:
	var pad := target_width - _get_display_width(text)
	if pad > 0:
		return text + " ".repeat(pad)
	return text
