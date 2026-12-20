extends Control

const MOD_SELECT_SCENE := "res://com.ms.dd.sc.main/scene/mod_select.tscn"

var _showing_hard: bool = false

@onready var btn_back: Button = %BtnBack
@onready var label_ip_info: Label = %LabelIpInfo
@onready var label_status: Label = %LabelStatus
@onready var btn_stop_host: Button = %BtnStopHost
@onready var btn_reset: Button = %BtnReset
@onready var btn_tab_normal: Button = %BtnTabNormal
@onready var btn_tab_hard: Button = %BtnTabHard
@onready var rank_list: VBoxContainer = %RankList
@onready var reset_dialog: ConfirmationDialog = %ResetDialog
@onready var start_host_dialog: ConfirmationDialog = %StartHostDialog

func _ready() -> void:
	btn_back.pressed.connect(_on_back_pressed)
	btn_stop_host.pressed.connect(_on_stop_host_pressed)
	btn_reset.pressed.connect(_on_reset_pressed)
	btn_tab_normal.pressed.connect(_switch_tab.bind(false))
	btn_tab_hard.pressed.connect(_switch_tab.bind(true))

	reset_dialog.title = "기록 초기화 확인"
	reset_dialog.dialog_text = "일반 / 하드 모드의 모든 랭킹 기록이 삭제됩니다.\n정말 초기화할까요?"
	reset_dialog.confirmed.connect(_on_reset_confirmed)

	start_host_dialog.title = "호스트 모드 시작"
	start_host_dialog.dialog_text = "호스트는 같은 와이파이 안에서 1대만 켜야 합니다.\n이 기기를 호스트로 시작할까요?"
	start_host_dialog.ok_button_text = "시작"
	start_host_dialog.cancel_button_text = "취소"
	start_host_dialog.confirmed.connect(_on_start_host_confirmed)
	start_host_dialog.canceled.connect(_on_start_host_canceled)

	if not RankingNet.rankings_updated.is_connected(_refresh_list):
		RankingNet.rankings_updated.connect(_refresh_list)
	if not RankingNet.host_status_changed.is_connected(_update_status_ui):
		RankingNet.host_status_changed.connect(_update_status_ui)

	_update_ip_info()
	_update_status_ui(RankingNet.is_hosting)
	_switch_tab(false)

	# 아직 호스트가 안 켜져 있으면 먼저 물어봄
	if not RankingNet.is_hosting:
		start_host_dialog.popup_centered()

func _on_start_host_confirmed() -> void:
	var err := RankingNet.start_host()
	_update_ip_info()
	_update_status_ui(err == OK)
	if err != OK:
		label_status.text = "● 서버 시작 실패 (코드 %d)" % err
	_refresh_list()

func _on_start_host_canceled() -> void:
	_disconnect_signals()
	SceneTransition.change_scene_to_file(MOD_SELECT_SCENE)

func _on_stop_host_pressed() -> void:
	RankingNet.stop_host()
	_disconnect_signals()
	SceneTransition.change_scene_to_file(MOD_SELECT_SCENE)

func _update_ip_info() -> void:
	var ips := RankingNet.get_local_ipv4_list()
	if ips.is_empty():
		label_ip_info.text = "IP 없음 (와이파이 연결 확인) : %d" % RankingNet.host_port
	else:
		label_ip_info.text = "호스트 IP: %s  |  포트: %d" % [" / ".join(ips), RankingNet.host_port]

func _update_status_ui(running: bool) -> void:
	btn_stop_host.disabled = not running
	if running:
		label_status.text = "● 서버 가동 중 (v%d)" % RankingNet.version
		label_status.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55))
	else:
		label_status.text = "● 서버 중지됨"
		label_status.add_theme_color_override("font_color", Color(1.0, 0.4, 0.4))

func _switch_tab(is_hard: bool) -> void:
	_showing_hard = is_hard
	btn_tab_normal.disabled = not is_hard
	btn_tab_hard.disabled = is_hard
	_refresh_list()

func _refresh_list() -> void:
	_update_status_ui(RankingNet.is_hosting)
	for child in rank_list.get_children():
		child.queue_free()

	var list := RankingNet.get_sorted_list(_showing_hard)
	if list.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "등록된 기록이 없습니다."
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rank_list.add_child(empty_lbl)
		return

	var rank := 1
	for item in list:
		var lbl := Label.new()
		var diff_sec := float(item["diff_cs"]) / 100.0
		var rel_time := RankingNet.format_relative_time(int(item["ts"]))
		lbl.text = "%d위   %s   -   오차 %.2f초   /   %s" % [
			rank,
			str(item["id"]),
			diff_sec,
			rel_time
		]
		lbl.add_theme_font_size_override("font_size", 26)
		rank_list.add_child(lbl)
		rank += 1

func _on_reset_pressed() -> void:
	reset_dialog.popup_centered()

func _on_reset_confirmed() -> void:
	RankingNet.reset_all_rankings()
	_refresh_list()

func _disconnect_signals() -> void:
	if RankingNet.rankings_updated.is_connected(_refresh_list):
		RankingNet.rankings_updated.disconnect(_refresh_list)
	if RankingNet.host_status_changed.is_connected(_update_status_ui):
		RankingNet.host_status_changed.disconnect(_update_status_ui)

func _on_back_pressed() -> void:
	_disconnect_signals()
	SceneTransition.change_scene_to_file(MOD_SELECT_SCENE)
