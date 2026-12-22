extends Control

# 목표 시간 및 하드 모드 가림 시점
const TARGET_TIME: float = 10.00
const TARGET_CS: int = 1000         # 10.00초 = 1000 센티초 (10:00만 성공)
const HARD_HIDE_TIME: float = 7.00  # 하드 모드 시 숫자가 가려지는 시점
const MAX_TIME: float = 20.00       # 20초 도달 시 자동 정지
const POPUP_POOL_SIZE: int = 16     # 팝업 라벨 오브젝트 풀 크기

enum State {
	READY_1,
	RUNNING_1,
	RESULT_1,
	READY_2,
	RUNNING_2,
	RESULT_2,
	FINAL_RESULT,
	PRIZE_VIEW
}

var current_state: State = State.READY_1
var start_time_usec: int = 0
var elapsed_sec: float = 0.0
var _can_advance_to_final: bool = false

var record_1: float = 0.0
var record_2: float = 0.0

var _flash_tween: Tween
var _shake_tween: Tween
var _win_bg_overlay: WinBgOverlay
var _confetti_overlay: ConfettiOverlay
var _confetti_burst_token: int = 0

# 오브젝트 풀 및 연속 팝업 제어 변수
var _popup_active: bool = false
var _popup_timer: float = 0.0
var _popup_pool_texts: Array[String] = []
var _popup_color: Color = Color.WHITE
var _popup_is_win: bool = false
var _popup_cursor: int = 0

var _all_popup_nodes: Array[Label] = []
var _available_popups: Array[Label] = []
var _in_use_popups: Array[Label] = []

# 랭킹 팝업 및 통계(방법 A) 제어 변수
var _input_student_id: String = ""
var _best_record_sec: float = 0.0
var _session_recorded: bool = false
var _waiting_rank_response: bool = false
var _rank_submitted: bool = false

# 상품 선택 화면 제어 변수
var _selected_prize_id: String = ""
var _waiting_prize_claim: bool = false
var _prize_celebrating: bool = false
var _can_exit_after_prize: bool = false
var _prize_fx_token: int = 0
var _prize_card_buttons: Dictionary = {} # { "snack_set": Button, ... }

@onready var play_area: Control = %PlayArea
@onready var result_area: Control = %ResultArea
@onready var prize_area: Control = %PrizeArea
@onready var prize_header_label: Label = %PrizeHeaderLabel
@onready var prize_preview_panel: PanelContainer = %PrizePreviewPanel
@onready var prize_preview_image: TextureRect = %PrizePreviewImage
@onready var prize_preview_name: Label = %PrizePreviewName
@onready var prize_preview_desc: Label = %PrizePreviewDesc
@onready var prize_preview_qty: Label = %PrizePreviewQty
@onready var prize_row: HBoxContainer = %PrizeRow
@onready var btn_confirm_prize: Button = %BtnConfirmPrize
@onready var attempt_badge: Label = %AttemptBadge
@onready var circular_timer: CircularTimer = %CircularTimer
@onready var time_label: Label = %TimeLabel
@onready var btn_start: Button = %BtnStart
@onready var result_label_1: Label = %ResultLabel1
@onready var result_label_2: Label = %ResultLabel2
@onready var btn_open_rank: Button = %BtnOpenRank
@onready var btn_back: Button = %BtnBack
@onready var screen_flash: ColorRect = get_node_or_null("ColorRect")

# 랭킹 등록 팝업 노드 (StepChoice 제외 버전)
@onready var rank_popup: ColorRect = %RankPopup
@onready var label_popup_title: Label = %LabelPopupTitle
@onready var label_best_score: Label = %LabelBestScore
@onready var step_input: VBoxContainer = %StepInput
@onready var label_id_display: Label = %LabelIdDisplay
@onready var label_feedback: Label = %LabelFeedback
@onready var keypad_grid: GridContainer = %RankPopup.find_child("KeypadGrid", true, false) as GridContainer
@onready var btn_backspace: Button = %BtnBackspace
@onready var btn_submit: Button = %BtnSubmit
@onready var btn_cancel_input: Button = %BtnCancelInput
@onready var step_done: VBoxContainer = %StepDone
@onready var label_done_msg: Label = %LabelDoneMsg
@onready var btn_close_popup: Button = %BtnClosePopup

var _t_scene_enter: int = 0
var _t_start_1: int = 0
var _t_stop_1: int = 0
var _t_start_2: int = 0
var _t_stop_2: int = 0
var _t_to_result: int = 0

func _ready() -> void:
	time_label.pivot_offset = time_label.size * 0.5
	circular_timer.pivot_offset = circular_timer.size * 0.5
	_update_play_area_pivot()

	if screen_flash:
		screen_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		screen_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
		# 강한 셰이크 시 가장자리 빈 틈 방지용 여유 마진
		screen_flash.offset_left = -90.0
		screen_flash.offset_top = -90.0
		screen_flash.offset_right = 90.0
		screen_flash.offset_bottom = 90.0
		screen_flash.color = Color(1.0, 1.0, 1.0, 0.0)

	_init_win_overlays()
	_init_popup_pool()
	_init_rank_popup()

	btn_start.button_down.connect(_on_start_button_down)
	btn_back.pressed.connect(_on_back_pressed)
	btn_confirm_prize.pressed.connect(_on_confirm_prize_pressed)

	if not RankingNet.prizes_updated.is_connected(_refresh_prize_ui):
		RankingNet.prizes_updated.connect(_refresh_prize_ui)
	if not RankingNet.client_request_finished.is_connected(_on_prize_response):
		RankingNet.client_request_finished.connect(_on_prize_response)

	result_area.visible = false
	prize_area.visible = false
	play_area.visible = true
	_reset_play_area_transform()
	_setup_ready_state(1)

	_t_scene_enter = Time.get_ticks_usec()

func _update_play_area_pivot() -> void:
	var target_size := play_area.size
	if target_size.x <= 0.0 or target_size.y <= 0.0:
		target_size = Vector2(1280.0, 720.0)
	play_area.pivot_offset = target_size * 0.5

func _reset_play_area_transform() -> void:
	if _shake_tween and _shake_tween.is_valid():
		_shake_tween.kill()
	play_area.position = Vector2.ZERO
	play_area.rotation = 0.0

func _init_win_overlays() -> void:
	_win_bg_overlay = WinBgOverlay.new()
	_win_bg_overlay.name = "WinBgOverlay"
	_win_bg_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_win_bg_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_win_bg_overlay.offset_left = -90.0
	_win_bg_overlay.offset_top = -90.0
	_win_bg_overlay.offset_right = 90.0
	_win_bg_overlay.offset_bottom = 90.0
	add_child(_win_bg_overlay)
	if play_area and play_area.get_parent() == self:
		move_child(_win_bg_overlay, play_area.get_index())

	_confetti_overlay = ConfettiOverlay.new()
	_confetti_overlay.name = "ConfettiOverlay"
	_confetti_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_confetti_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_confetti_overlay)
	if screen_flash and screen_flash.get_parent() == self:
		move_child(_confetti_overlay, maxi(screen_flash.get_index(), 0))
	elif rank_popup and rank_popup.get_parent() == self:
		move_child(_confetti_overlay, maxi(rank_popup.get_index(), 0))

func _clear_win_effects() -> void:
	_confetti_burst_token += 1
	_prize_fx_token += 1
	if is_instance_valid(_win_bg_overlay):
		_win_bg_overlay.stop_effect()
	if is_instance_valid(_confetti_overlay):
		_confetti_overlay.clear_particles()
	if screen_flash:
		if _flash_tween and _flash_tween.is_valid():
			_flash_tween.kill()
		screen_flash.color.a = 0.0

func _init_popup_pool() -> void:
	for i in range(POPUP_POOL_SIZE):
		var lbl := Label.new()
		lbl.visible = false
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08, 0.95))
		lbl.add_theme_constant_override("outline_size", 9)

		add_child(lbl)
		if screen_flash and screen_flash.get_parent() == self:
			move_child(lbl, maxi(screen_flash.get_index(), 0))

		_all_popup_nodes.append(lbl)
		_available_popups.append(lbl)

func _acquire_popup_label() -> Label:
	if _available_popups.is_empty():
		return null
	var lbl: Label = _available_popups.pop_back()
	_in_use_popups.append(lbl)
	lbl.visible = true
	lbl.modulate = Color.WHITE
	return lbl

func _release_popup_label(lbl: Label) -> void:
	if not is_instance_valid(lbl):
		return
	if lbl.has_meta("tween"):
		var old_tw: Tween = lbl.get_meta("tween") as Tween
		if old_tw and old_tw.is_valid():
			old_tw.kill()
		lbl.remove_meta("tween")

	lbl.visible = false
	_in_use_popups.erase(lbl)
	if not _available_popups.has(lbl):
		_available_popups.append(lbl)

func _release_all_popups() -> void:
	var active_copy: Array[Label] = _in_use_popups.duplicate()
	for lbl in active_copy:
		_release_popup_label(lbl)

func _set_buttons_interactive(enabled: bool) -> void:
	btn_start.disabled = not enabled
	btn_start.mouse_filter = Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_IGNORE
	btn_back.disabled = not enabled
	btn_back.mouse_filter = Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_IGNORE

func _setup_ready_state(attempt_num: int) -> void:
	elapsed_sec = 0.0
	_can_advance_to_final = false
	_popup_active = false
	_session_recorded = false
	_waiting_rank_response = false
	_rank_submitted = false
	_selected_prize_id = ""
	_waiting_prize_claim = false
	_prize_celebrating = false
	_can_exit_after_prize = false
	_clear_win_effects()
	_reset_play_area_transform()
	_release_all_popups()
	circular_timer.reset_ring()
	circular_timer.scale = Vector2.ONE
	circular_timer.rotation = 0.0
	circular_timer.fill_color = Color(0.2, 0.85, 0.95, 1.0)
	time_label.text = "00:00"
	time_label.modulate = Color.WHITE
	attempt_badge.remove_theme_color_override("font_color")

	if attempt_num == 1:
		current_state = State.READY_1
		attempt_badge.text = "1차 시도"
		btn_start.text = "시작"
	else:
		current_state = State.READY_2
		attempt_badge.text = "2차 시도"
		btn_start.text = "시작"

	btn_start.visible = true
	btn_open_rank.disabled = true
	_set_buttons_interactive(true)

func _on_start_button_down() -> void:
	if current_state == State.READY_1:
		_begin_timer(State.RUNNING_1)
	elif current_state == State.RESULT_1:
		elapsed_sec = 0.0
		_clear_win_effects()
		_reset_play_area_transform()
		circular_timer.reset_ring()
		circular_timer.scale = Vector2.ONE
		circular_timer.rotation = 0.0
		circular_timer.fill_color = Color(0.2, 0.85, 0.95, 1.0)
		time_label.text = "00:00"
		time_label.modulate = Color.WHITE
		attempt_badge.text = "2차 시도"
		_begin_timer(State.RUNNING_2)

func _begin_timer(next_running_state: State) -> void:
	_set_buttons_interactive(false)
	btn_start.visible = false
	start_time_usec = Time.get_ticks_usec()
	if next_running_state == State.RUNNING_1:
		_t_start_1 = start_time_usec
	elif next_running_state == State.RUNNING_2:
		_t_start_2 = start_time_usec
	current_state = next_running_state
	circular_timer.play_start_effect()

	var offset: float
	if GameData.is_hard_mode:
		offset = float(GameConfig.hard_tolerance)
	else:
		offset = float(GameConfig.normal_tolerance)

	if not is_zero_approx(offset):
		var sign_str := "+" if offset > 0.0 else ""
		attempt_badge.text = "아무 곳이나 터치해 스탑!  %s%.2f초만큼 주작중!!!" % [sign_str, offset]
		attempt_badge.add_theme_color_override("font_color", Color.RED)
	else:
		attempt_badge.text = "아무 곳이나 터치해 스탑!"
		attempt_badge.remove_theme_color_override("font_color")

func _input(event: InputEvent) -> void:
	if current_state == State.PRIZE_VIEW and _prize_celebrating and _can_exit_after_prize:
		if event is InputEventScreenTouch and event.pressed and not event.is_echo():
			get_viewport().set_input_as_handled()
			_can_exit_after_prize = false
			_go_to_mod_select()
		return

	if current_state == State.RESULT_2 and _can_advance_to_final:
		if event is InputEventScreenTouch and event.pressed and not event.is_echo():
			if btn_back.visible and btn_back.get_global_rect().has_point(event.position):
				return
			get_viewport().set_input_as_handled()
			_can_advance_to_final = false
			_slide_to_final_result()
		return

	if current_state != State.RUNNING_1 and current_state != State.RUNNING_2:
		return

	if event is InputEventScreenTouch and event.pressed and not event.is_echo():
		get_viewport().set_input_as_handled()
		if Time.get_ticks_usec() - start_time_usec < 50_000:
			return
		var local_touch: Vector2 = circular_timer.get_global_transform().affine_inverse() * event.position
		_stop_timer(local_touch)

func _process(delta: float) -> void:
	if _popup_active:
		_popup_timer -= delta
		if _popup_timer <= 0.0:
			_spawn_one_popup()
			_popup_timer = randf_range(0.22, 0.45) if _prize_celebrating else randf_range(0.25, 0.52)

	if current_state != State.RUNNING_1 and current_state != State.RUNNING_2:
		return

	elapsed_sec = (Time.get_ticks_usec() - start_time_usec) / 1_000_000.0

	if current_state == State.RUNNING_2 and _popup_active and elapsed_sec >= 1.5:
		_popup_active = false

	if elapsed_sec >= MAX_TIME:
		elapsed_sec = MAX_TIME
		_stop_timer(Vector2(-1, -1))
		return

	var is_hidden: bool = GameData.is_hard_mode and elapsed_sec >= HARD_HIDE_TIME
	circular_timer.set_time(elapsed_sec, is_hidden)

	if is_hidden:
		time_label.text = "??:??"
	else:
		time_label.text = _format_time(elapsed_sec)

func _stop_timer(local_touch_pos: Vector2 = Vector2(-1, -1)) -> void:
	elapsed_sec = (Time.get_ticks_usec() - start_time_usec) / 1_000_000.0
	if elapsed_sec >= MAX_TIME:
		elapsed_sec = MAX_TIME

	var is_win := _is_exact_win(elapsed_sec)
	if is_win:
		elapsed_sec = TARGET_TIME

	var formatted := _format_time(elapsed_sec)
	circular_timer.set_time(elapsed_sec, false)
	circular_timer.play_stop_effect(local_touch_pos)
	time_label.text = formatted

	_play_stop_effect(elapsed_sec)
	attempt_badge.remove_theme_color_override("font_color")

	if current_state == State.RUNNING_1:
		_t_stop_1 = Time.get_ticks_usec()
		record_1 = elapsed_sec

		# 1차 만점 시: 화면에는 안 보이게 2차 기록/타임스탬프를 동일하게 채우고 바로 RESULT_2로 전환
		if is_win or roundi(record_1 * 100.0) == TARGET_CS:
			record_2 = record_1
			_t_start_2 = _t_stop_1
			_t_stop_2 = _t_stop_1
			current_state = State.RESULT_2
			_can_advance_to_final = false
			btn_start.visible = false
			attempt_badge.text = "1차 만에 완벽 성공! 화면을 터치해 결과 보기"

			var wait_sec := 0.95 if GameData.is_hard_mode else 0.55
			await get_tree().create_timer(wait_sec).timeout
			if current_state == State.RESULT_2:
				_can_advance_to_final = true
				btn_back.disabled = false
				btn_back.mouse_filter = Control.MOUSE_FILTER_STOP
			return

		current_state = State.RESULT_1
		attempt_badge.text = "1차 시도"
		btn_start.text = "2차 시도"
		btn_start.visible = true

		await get_tree().create_timer(0.25).timeout
		if current_state == State.RESULT_1:
			_set_buttons_interactive(true)

	elif current_state == State.RUNNING_2:
		_t_stop_2 = Time.get_ticks_usec()
		record_2 = elapsed_sec
		current_state = State.RESULT_2
		_can_advance_to_final = false
		btn_start.visible = false
		attempt_badge.text = "화면 아무 곳이나 터치해 결과 보기"

		var wait_sec_2 := 0.65 if (is_win and GameData.is_hard_mode) else 0.35
		await get_tree().create_timer(wait_sec_2).timeout
		if current_state == State.RESULT_2:
			_can_advance_to_final = true
			btn_back.disabled = false
			btn_back.mouse_filter = Control.MOUSE_FILTER_STOP

func _play_stop_effect(stopped_sec: float) -> void:
	var rec_cs: int = roundi(stopped_sec * 100.0)
	var abs_diff_cs: int = abs(rec_cs - TARGET_CS)
	var is_win := _is_exact_win(stopped_sec) or abs_diff_cs == 0
	var is_hard_win := is_win and GameData.is_hard_mode

	var flash_col: Color
	var highlight_col: Color
	var ring_scale_target: float
	var ring_tilt_deg: float
	var label_scale_peak: float
	var shake_strength: float
	var shake_duration: float
	var shake_rot_deg: float
	var popup_color: Color

	if is_hard_win:
		flash_col = Color(1.0, 0.96, 0.72, 0.85)
		highlight_col = Color(1.0, 0.90, 0.25)
		ring_scale_target = 1.24
		ring_tilt_deg = 0.0
		label_scale_peak = 1.72
		shake_strength = 52.0
		shake_duration = 0.95
		shake_rot_deg = 4.2
		popup_color = Color(1.0, 0.95, 0.35)
	elif is_win:
		flash_col = Color(1.0, 0.90, 0.32, 0.70)
		highlight_col = Color(1.0, 0.85, 0.15)
		ring_scale_target = 1.18
		ring_tilt_deg = 0.0
		label_scale_peak = 1.56
		shake_strength = 28.0
		shake_duration = 0.48
		shake_rot_deg = 1.8
		popup_color = Color(1.0, 0.92, 0.25)
	elif abs_diff_cs <= 10:
		flash_col = Color(1.0, 0.22, 0.22, 0.50)
		highlight_col = Color(1.0, 0.35, 0.30)
		ring_scale_target = 0.88
		ring_tilt_deg = randf_range(-4.0, 4.0)
		label_scale_peak = 1.40
		shake_strength = 18.0
		shake_duration = 0.28
		shake_rot_deg = 0.8
		popup_color = Color(1.0, 0.45, 0.40)
	elif abs_diff_cs <= 50:
		flash_col = Color(1.0, 0.55, 0.15, 0.35)
		highlight_col = Color(1.0, 0.60, 0.25)
		ring_scale_target = 0.90
		ring_tilt_deg = randf_range(-5.0, 5.0)
		label_scale_peak = 1.30
		shake_strength = 9.0
		shake_duration = 0.24
		shake_rot_deg = 0.0
		popup_color = Color(1.0, 0.72, 0.35)
	elif abs_diff_cs <= 100:
		flash_col = Color(0.85, 0.30, 0.45, 0.25)
		highlight_col = Color(0.95, 0.50, 0.60)
		ring_scale_target = 0.86
		ring_tilt_deg = randf_range(-7.0, 7.0)
		label_scale_peak = 1.20
		shake_strength = 4.0
		shake_duration = 0.20
		shake_rot_deg = 0.0
		popup_color = Color(0.95, 0.65, 0.75)
	elif abs_diff_cs <= 200:
		flash_col = Color(0.30, 0.45, 0.65, 0.28)
		highlight_col = Color(0.55, 0.70, 0.85)
		ring_scale_target = 0.80
		ring_tilt_deg = randf_range(-10.0, 10.0)
		label_scale_peak = 0.88
		shake_strength = 0.0
		shake_duration = 0.0
		shake_rot_deg = 0.0
		popup_color = Color(0.65, 0.82, 1.0)
	else:
		flash_col = Color(0.08, 0.08, 0.12, 0.45)
		highlight_col = Color(0.65, 0.65, 0.70)
		ring_scale_target = 0.74
		ring_tilt_deg = randf_range(-15.0, 15.0)
		label_scale_peak = 0.82
		shake_strength = 0.0
		shake_duration = 0.0
		shake_rot_deg = 0.0
		popup_color = Color(0.80, 0.80, 0.85)

	var popup_pool: Array[String] = GM.get_popup_pool(abs_diff_cs, is_win, GameData.is_hard_mode)

	if is_hard_win:
		_trigger_double_flash(flash_col, Color(1.0, 0.42, 0.75, 0.42), 0.22, 0.55)
		_win_bg_overlay.play_win_effect(true)
		_launch_win_confetti(true)
	elif is_win:
		_trigger_double_flash(flash_col, Color(1.0, 0.82, 0.18, 0.30), 0.18, 0.40)
		_win_bg_overlay.play_win_effect(false)
		_launch_win_confetti(false)
	else:
		_trigger_screen_flash(flash_col, 0.32)

	circular_timer.fill_color = highlight_col
	circular_timer.queue_redraw()
	time_label.modulate = highlight_col
	time_label.pivot_offset = time_label.size * 0.5
	circular_timer.pivot_offset = circular_timer.size * 0.5

	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	time_label.scale = Vector2(label_scale_peak, label_scale_peak)
	tween.tween_property(time_label, "scale", Vector2.ONE, 0.42 if is_hard_win else 0.30)

	if is_win or abs_diff_cs <= 100:
		circular_timer.scale = Vector2(ring_scale_target, ring_scale_target)
		circular_timer.rotation = deg_to_rad(ring_tilt_deg)
		tween.tween_property(circular_timer, "scale", Vector2.ONE, 0.42 if is_hard_win else 0.32)
		tween.tween_property(circular_timer, "rotation", 0.0, 0.32)
	else:
		tween.tween_property(circular_timer, "scale", Vector2(ring_scale_target, ring_scale_target), 0.35).set_trans(Tween.TRANS_BOUNCE)
		tween.tween_property(circular_timer, "rotation", deg_to_rad(ring_tilt_deg), 0.35).set_trans(Tween.TRANS_BOUNCE)

	if shake_strength > 0.0:
		_trigger_screen_shake(shake_strength, shake_duration, shake_rot_deg, is_hard_win)

	_popup_pool_texts = popup_pool.duplicate()
	_popup_pool_texts.shuffle()
	_popup_color = popup_color
	_popup_is_win = is_win
	_popup_cursor = 0
	_popup_active = true
	_popup_timer = 0.28 if is_hard_win else 0.38

	_spawn_one_popup()
	_spawn_one_popup()
	if is_hard_win:
		_spawn_one_popup()

func _trigger_screen_flash(flash_color: Color, duration: float) -> void:
	if not screen_flash:
		return
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()

	screen_flash.color = flash_color
	screen_flash.visible = true

	_flash_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_flash_tween.tween_property(screen_flash, "color:a", 0.0, duration)

func _trigger_double_flash(first_color: Color, second_color: Color, first_dur: float, second_dur: float) -> void:
	if not screen_flash:
		return
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()

	screen_flash.color = first_color
	screen_flash.visible = true

	_flash_tween = create_tween()
	_flash_tween.tween_property(screen_flash, "color:a", 0.0, first_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_flash_tween.tween_callback(func() -> void:
		if screen_flash:
			screen_flash.color = second_color
	)
	_flash_tween.tween_property(screen_flash, "color:a", 0.0, second_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _trigger_prize_flash_show() -> void:
	if not screen_flash:
		return
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()

	screen_flash.visible = true
	screen_flash.color = Color(1.0, 0.96, 0.72, 0.92)

	_flash_tween = create_tween()
	# 1차: 골드 플래시
	_flash_tween.tween_property(screen_flash, "color:a", 0.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# 2차: 핑크 플래시
	_flash_tween.tween_callback(func() -> void:
		if screen_flash:
			screen_flash.color = Color(1.0, 0.42, 0.75, 0.68)
	)
	_flash_tween.tween_property(screen_flash, "color:a", 0.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# 3차: 스카이 시안 플래시
	_flash_tween.tween_callback(func() -> void:
		if screen_flash:
			screen_flash.color = Color(0.38, 0.88, 1.0, 0.56)
	)
	_flash_tween.tween_property(screen_flash, "color:a", 0.0, 0.40).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# 4차: 화이트 여운 플래시
	_flash_tween.tween_callback(func() -> void:
		if screen_flash:
			screen_flash.color = Color(1.0, 0.98, 0.88, 0.42)
	)
	_flash_tween.tween_property(screen_flash, "color:a", 0.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _trigger_screen_shake(strength: float, duration: float, rot_deg: float = 0.0, is_hard_win: bool = false) -> void:
	_reset_play_area_transform()
	_update_play_area_pivot()

	_shake_tween = create_tween()
	if is_hard_win:
		# 1단계: 강한 초기 충격파 + 회전 셰이크
		var p1_steps := 10
		var p1_dur := duration * 0.42
		var p1_step_t := p1_dur / float(p1_steps)
		for i in range(p1_steps):
			var decay := 1.0 - (float(i) / float(p1_steps)) * 0.35
			var offset := Vector2(
				randf_range(-strength, strength) * decay,
				randf_range(-strength * 0.72, strength * 0.72) * decay
			)
			var rot := deg_to_rad(randf_range(-rot_deg, rot_deg) * decay)
			_shake_tween.tween_property(play_area, "position", offset, p1_step_t)
			_shake_tween.parallel().tween_property(play_area, "rotation", rot, p1_step_t)

		# 2단계: 여진 감쇠
		var p2_steps := 14
		var p2_dur := duration * 0.58
		var p2_step_t := p2_dur / float(p2_steps)
		for j in range(p2_steps):
			var decay2 := (1.0 - (float(j) / float(p2_steps))) * 0.58
			var offset2 := Vector2(
				randf_range(-strength, strength) * decay2,
				randf_range(-strength * 0.65, strength * 0.65) * decay2
			)
			var rot2 := deg_to_rad(randf_range(-rot_deg, rot_deg) * decay2)
			_shake_tween.tween_property(play_area, "position", offset2, p2_step_t)
			_shake_tween.parallel().tween_property(play_area, "rotation", rot2, p2_step_t)
	else:
		var steps := 10 if strength >= 24.0 else 6
		var step_time := duration / float(steps)
		for i in range(steps):
			var decay := 1.0 - (float(i) / float(steps))
			var offset := Vector2(
				randf_range(-strength, strength) * decay,
				randf_range(-strength * 0.6, strength * 0.6) * decay
			)
			var rot := deg_to_rad(randf_range(-rot_deg, rot_deg) * decay)
			_shake_tween.tween_property(play_area, "position", offset, step_time)
			if rot_deg > 0.0:
				_shake_tween.parallel().tween_property(play_area, "rotation", rot, step_time)

	_shake_tween.tween_property(play_area, "position", Vector2.ZERO, 0.06)
	_shake_tween.parallel().tween_property(play_area, "rotation", 0.0, 0.06)

func _launch_win_confetti(is_hard_win: bool) -> void:
	_confetti_burst_token += 1
	var my_token := _confetti_burst_token
	var vp := size
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = get_viewport_rect().size

	if not is_hard_win:
		# 노말: 좌/우 하단에서 화면 상단까지 시원하게 발사 (총 130개)
		_confetti_overlay.spawn_burst(Vector2(vp.x * 0.08, vp.y * 0.94), deg_to_rad(-64.0), deg_to_rad(36.0), 65, 880.0, 1420.0, false)
		_confetti_overlay.spawn_burst(Vector2(vp.x * 0.92, vp.y * 0.94), deg_to_rad(-116.0), deg_to_rad(36.0), 65, 880.0, 1420.0, false)
		return

	# 하드: 3연속 대규모 다방향 폭죽 (총 350개)
	_confetti_overlay.spawn_burst(Vector2(vp.x * 0.06, vp.y * 0.96), deg_to_rad(-60.0), deg_to_rad(42.0), 75, 1020.0, 1680.0, true)
	_confetti_overlay.spawn_burst(Vector2(vp.x * 0.94, vp.y * 0.96), deg_to_rad(-120.0), deg_to_rad(42.0), 75, 1020.0, 1680.0, true)

	await get_tree().create_timer(0.16).timeout
	if my_token != _confetti_burst_token or not is_instance_valid(_confetti_overlay):
		return
	_confetti_overlay.spawn_burst(Vector2(vp.x * 0.50, vp.y * 0.56), deg_to_rad(-90.0), deg_to_rad(360.0), 90, 520.0, 1180.0, true)

	await get_tree().create_timer(0.22).timeout
	if my_token != _confetti_burst_token or not is_instance_valid(_confetti_overlay):
		return
	_confetti_overlay.spawn_burst(Vector2(vp.x * 0.24, vp.y * 0.98), deg_to_rad(-76.0), deg_to_rad(34.0), 55, 1060.0, 1640.0, true)
	_confetti_overlay.spawn_burst(Vector2(vp.x * 0.76, vp.y * 0.98), deg_to_rad(-104.0), deg_to_rad(34.0), 55, 1060.0, 1640.0, true)

func _spawn_one_popup() -> void:
	if _popup_pool_texts.is_empty():
		return

	var lbl := _acquire_popup_label()
	if lbl == null:
		return

	var screen_size := size
	if screen_size.x <= 0.0 or screen_size.y <= 0.0:
		screen_size = get_viewport_rect().size

	lbl.text = _popup_pool_texts[_popup_cursor % _popup_pool_texts.size()]
	var is_left := (_popup_cursor % 2) == 0
	_popup_cursor += 1
	if _popup_cursor % _popup_pool_texts.size() == 0:
		_popup_pool_texts.shuffle()

	var font_sz := randi_range(40, 50) if _popup_is_win else randi_range(34, 44)
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", _popup_color)

	lbl.reset_size()
	lbl.pivot_offset = lbl.size * 0.5

	var min_x := screen_size.x * 0.05 if is_left else screen_size.x * 0.66
	var max_x := (screen_size.x * 0.34 - lbl.size.x) if is_left else (screen_size.x * 0.95 - lbl.size.x)
	if max_x < min_x:
		max_x = min_x + 10.0

	var start_x := randf_range(min_x, max_x)
	var start_y := screen_size.y + 30.0
	lbl.position = Vector2(start_x, start_y)

	var peak_y := screen_size.y * randf_range(0.18, 0.52)
	var drift_x := randf_range(-60.0, 60.0)
	var end_x := clampf(start_x + drift_x, 16.0, screen_size.x - lbl.size.x - 16.0)
	var end_y := screen_size.y + 100.0

	var apex_deg := randf_range(-20.0, 20.0)
	var spin_dir := 1.0 if randf() > 0.5 else -1.0
	var start_rot := deg_to_rad(apex_deg - spin_dir * randf_range(25.0, 50.0))
	var mid_rot := deg_to_rad(apex_deg)
	var end_rot := deg_to_rad(apex_deg + spin_dir * randf_range(70.0, 140.0))

	lbl.rotation = start_rot
	lbl.scale = Vector2(0.5, 0.5)

	var up_dur := randf_range(0.62, 0.78)
	var hang_dur := 0.42
	var down_dur := randf_range(0.72, 0.92)

	var tw := create_tween()
	lbl.set_meta("tween", tw)

	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", peak_y, up_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "position:x", lerpf(start_x, end_x, 0.48), up_dur).set_trans(Tween.TRANS_LINEAR)
	tw.tween_property(lbl, "rotation", mid_rot, up_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "scale", Vector2.ONE, up_dur * 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	tw.chain().tween_interval(hang_dur)

	tw.chain().set_parallel(true)
	tw.tween_property(lbl, "position:y", end_y, down_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(lbl, "position:x", end_x, down_dur).set_trans(Tween.TRANS_LINEAR)
	tw.tween_property(lbl, "rotation", end_rot, down_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(lbl, "scale", Vector2(0.85, 0.85), down_dur)
	tw.tween_property(lbl, "modulate:a", 0.0, down_dur * 0.40).set_delay(down_dur * 0.60)

	tw.chain().tween_callback(func() -> void:
		_release_popup_label(lbl)
	)

func _slide_to_final_result() -> void:
	_t_to_result = Time.get_ticks_usec()
	_session_recorded = false
	_rank_submitted = false
	current_state = State.FINAL_RESULT
	_popup_active = false
	_reset_play_area_transform()
	_confetti_burst_token += 1
	if is_instance_valid(_win_bg_overlay):
		_win_bg_overlay.fade_out(0.35)
	_set_buttons_interactive(true)

	result_label_1.text = _build_result_line(1, record_1)
	result_label_2.text = _build_result_line(2, record_2)
	_best_record_sec = _pick_best_record()
	btn_open_rank.disabled = false
	_update_rank_button_text()

	var screen_w := size.x
	result_area.position.x = -screen_w
	result_area.visible = true

	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(play_area, "position:x", screen_w, 0.45)
	tween.tween_property(result_area, "position:x", 0.0, 0.45)

	for lbl in _in_use_popups:
		if is_instance_valid(lbl):
			tween.tween_property(lbl, "position:x", lbl.position.x + screen_w, 0.45)

	await tween.finished

	play_area.visible = false
	_release_all_popups()
	_clear_win_effects()
	if not RankingNet.is_client_busy():
		RankingNet.request_sync()

func _build_result_line(attempt_num: int, rec: float) -> String:
	var rec_cs: int = roundi(rec * 100.0)
	var diff_cs: int = rec_cs - TARGET_CS
	var diff_sec: float = diff_cs / 100.0
	var sign_str := "+" if diff_cs > 0 else ""
	var status := _get_judgment_message(diff_cs)

	return "%d차 시도   |   기록: %s   (오차 %s%.2f초)   -   %s" % [
		attempt_num,
		_format_time(rec),
		sign_str,
		diff_sec,
		status
	]

func _is_exact_win(sec_val: float) -> bool:
	return GameConfig.is_win(sec_val)

func _get_judgment_message(diff_cs: int) -> String:
	return GM.get_judgment_message(diff_cs, GameData.is_hard_mode)

func _format_time(sec_val: float) -> String:
	var total_cs: int = roundi(sec_val * 100.0)
	var s: int = total_cs / 100
	var cs: int = total_cs % 100
	return "%02d:%02d" % [s, cs]

func _on_back_pressed() -> void:
	if _prize_celebrating or _waiting_prize_claim:
		return

	# 최종 결과에서 나갈 때: 10.00초 성공자만 상품 선택 화면으로 세로 슬라이드
	if current_state == State.FINAL_RESULT:
		var won_any: bool = (roundi(record_1 * 100.0) == TARGET_CS) or (roundi(record_2 * 100.0) == TARGET_CS)
		if won_any:
			_slide_to_prize_area()
			return

	_go_to_mod_select()

func _go_to_mod_select() -> void:
	_popup_active = false
	_can_exit_after_prize = false
	_clear_win_effects()
	_release_all_popups()
	if not _session_recorded and (current_state == State.FINAL_RESULT or current_state == State.PRIZE_VIEW):
		_commit_session_stats("")
	if RankingNet.client_request_finished.is_connected(_on_rank_response):
		RankingNet.client_request_finished.disconnect(_on_rank_response)
	if RankingNet.client_request_finished.is_connected(_on_prize_response):
		RankingNet.client_request_finished.disconnect(_on_prize_response)
	if RankingNet.rankings_updated.is_connected(_update_rank_button_text):
		RankingNet.rankings_updated.disconnect(_update_rank_button_text)
	if RankingNet.prizes_updated.is_connected(_refresh_prize_ui):
		RankingNet.prizes_updated.disconnect(_refresh_prize_ui)
	SceneTransition.change_scene_to_file("res://com.ms.dd.sc.main/scene/mod_select.tscn")

# ==============================================================================
# 랭킹 등록 팝업 & 통계 저장(방법 A)
# ==============================================================================
func _init_rank_popup() -> void:
	rank_popup.visible = false
	rank_popup.mouse_filter = Control.MOUSE_FILTER_STOP

	btn_open_rank.pressed.connect(_open_rank_popup)
	btn_backspace.pressed.connect(_on_backspace_pressed)
	btn_submit.pressed.connect(_on_submit_rank)
	btn_cancel_input.pressed.connect(func() -> void:
		if not _waiting_rank_response:
			rank_popup.visible = false
	)
	btn_close_popup.pressed.connect(func() -> void: rank_popup.visible = false)

	if keypad_grid:
		for child in keypad_grid.get_children():
			if child is Button:
				var digit := (child as Button).text.strip_edges()
				if digit.length() == 1 and digit >= "0" and digit <= "9":
					(child as Button).pressed.connect(_on_num_pressed.bind(digit))

	var btn_num_0 := get_node_or_null("%BtnNum0") as Button
	if btn_num_0 and not btn_num_0.pressed.is_connected(_on_num_pressed):
		btn_num_0.pressed.connect(_on_num_pressed.bind("0"))

	if not RankingNet.client_request_finished.is_connected(_on_rank_response):
		RankingNet.client_request_finished.connect(_on_rank_response)
	if not RankingNet.rankings_updated.is_connected(_update_rank_button_text):
		RankingNet.rankings_updated.connect(_update_rank_button_text)

func _pick_best_record() -> float:
	var diff_1: int = abs(roundi(record_1 * 100.0) - TARGET_CS)
	var diff_2: int = abs(roundi(record_2 * 100.0) - TARGET_CS)
	return record_1 if diff_1 <= diff_2 else record_2

func _update_rank_button_text() -> void:
	if current_state != State.FINAL_RESULT or _rank_submitted:
		return
	var rank_num := RankingNet.predict_rank(_best_record_sec, GameData.is_hard_mode)
	btn_open_rank.text = "랭킹 등록 (지금 하면 %d위!)" % rank_num

func _open_rank_popup() -> void:
	if _rank_submitted:
		return
	var diff_cs: int = roundi(_best_record_sec * 100.0) - TARGET_CS
	var sign_str := "+" if diff_cs > 0 else ""
	var mode_text := "하드 모드" if GameData.is_hard_mode else "일반 모드"

	label_popup_title.text = "[%s] 랭킹 등록 - 학번 입력" % mode_text
	label_best_score.text = "최고 기록: %s (오차 %s%.2f초)" % [
		_format_time(_best_record_sec),
		sign_str,
		diff_cs / 100.0
	]
	_show_input_step()
	rank_popup.visible = true

func _show_input_step() -> void:
	_input_student_id = ""
	label_feedback.text = ""
	_update_id_display()
	step_input.visible = true
	step_done.visible = false
	btn_submit.disabled = false

func _show_done_step(msg: String, color: Color = Color.WHITE) -> void:
	label_done_msg.text = msg
	label_done_msg.add_theme_color_override("font_color", color)
	step_input.visible = false
	step_done.visible = true

func _on_num_pressed(digit: String) -> void:
	if _waiting_rank_response or _input_student_id.length() >= 4:
		return
	_input_student_id += digit
	label_feedback.text = ""
	_update_id_display()

func _on_backspace_pressed() -> void:
	if _waiting_rank_response or _input_student_id.is_empty():
		return
	_input_student_id = _input_student_id.substr(0, _input_student_id.length() - 1)
	label_feedback.text = ""
	_update_id_display()

func _update_id_display() -> void:
	var slots: Array[String] = []
	for i in range(4):
		slots.append(_input_student_id[i] if i < _input_student_id.length() else "_")
	label_id_display.text = "  ".join(slots)

func _on_submit_rank() -> void:
	if _waiting_rank_response or _rank_submitted:
		return
	if not RankingNet.is_valid_student_id(_input_student_id):
		label_feedback.text = "올바른 4자리 학번을 입력해 주세요."
		label_feedback.add_theme_color_override("font_color", Color(1.0, 0.4, 0.4))
		return

	_commit_session_stats(_input_student_id)
	_waiting_rank_response = true
	btn_submit.disabled = true
	label_feedback.text = "호스트에 등록 중..."
	label_feedback.add_theme_color_override("font_color", Color(0.9, 0.9, 0.6))

	RankingNet.request_submit_record(_input_student_id, _best_record_sec, GameData.is_hard_mode)

func _on_rank_response(ok: bool, result: Dictionary) -> void:
	if not _waiting_rank_response:
		return
	if result.has("cmd") and str(result.get("cmd", "")) != "submit":
		return

	_waiting_rank_response = false
	_rank_submitted = true
	btn_submit.disabled = false
	btn_open_rank.disabled = true

	if not ok:
		btn_open_rank.text = "임시 저장 완료"
		_show_done_step(
			"전송 실패 — 기기에 임시 저장됨\n(%s)" % str(result.get("msg", "연결 확인 필요")),
			Color(1.0, 0.65, 0.35)
		)
		return

	btn_open_rank.text = "랭킹 등록 완료"
	var status := str(result.get("status", ""))
	match status:
		"created":
			_show_done_step("등록 완료! (학번: %s)" % _input_student_id, Color(0.45, 1.0, 0.55))
		"updated":
			_show_done_step("기록 갱신 완료! (학번: %s)" % _input_student_id, Color(1.0, 0.9, 0.35))
		"tied":
			_show_done_step("기존 기록과 동률이라 유지했어요.", Color(0.75, 0.85, 1.0))
		"kept_old":
			_show_done_step("이전 기록이 더 좋아서 유지했어요.", Color(0.75, 0.85, 1.0))
		_:
			_show_done_step("등록 처리 완료!", Color(0.45, 1.0, 0.55))

func _commit_session_stats(student_id: String) -> void:
	if _session_recorded:
		return
	_session_recorded = true
	var won_any: bool = (roundi(record_1 * 100.0) == TARGET_CS) or (roundi(record_2 * 100.0) == TARGET_CS)
	StatsStore.record_session({
		"student_id": student_id,
		"is_hard": GameData.is_hard_mode,
		"target": TARGET_TIME,
		"rec1": record_1,
		"rec2": record_2,
		"enter_to_s1": maxf(0.0, (_t_start_1 - _t_scene_enter) / 1_000_000.0),
		"s1_to_s2": maxf(0.0, (_t_start_2 - _t_stop_1) / 1_000_000.0),
		"s2_to_result": maxf(0.0, (_t_to_result - _t_stop_2) / 1_000_000.0),
		"won": won_any
	})

# ==============================================================================
# 상품 선택 화면 (ResultArea → 위로 슬라이드 → 선택 → 확정 폭죽 연출)
# ==============================================================================
func _slide_to_prize_area() -> void:
	current_state = State.PRIZE_VIEW
	_selected_prize_id = ""
	_waiting_prize_claim = false
	_prize_celebrating = false
	_can_exit_after_prize = false
	btn_back.disabled = true
	btn_back.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_rebuild_prize_cards()
	_update_prize_preview()

	var screen_h := size.y
	if screen_h <= 0.0:
		screen_h = get_viewport_rect().size.y

	prize_area.position = Vector2(0.0, screen_h)
	prize_area.rotation = 0.0
	prize_area.visible = true

	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(result_area, "position:y", -screen_h, 0.45)
	tween.tween_property(prize_area, "position:y", 0.0, 0.45)
	await tween.finished

	result_area.visible = false
	result_area.position = Vector2.ZERO
	btn_back.disabled = false
	btn_back.mouse_filter = Control.MOUSE_FILTER_STOP

	if not RankingNet.is_client_busy():
		RankingNet.request_prize_sync()

func _rebuild_prize_cards() -> void:
	for child in prize_row.get_children():
		child.queue_free()
	_prize_card_buttons.clear()

	var ids := RankingNet.get_prize_ids_for_mode(GameData.is_hard_mode)
	var first_available := ""

	for pid in ids:
		var info := RankingNet.get_prize_info(pid)
		if info.is_empty():
			continue

		var qty := RankingNet.get_prize_qty(pid)
		var max_qty := int(info.get("max_qty", 1))
		var is_sold_out := qty <= 0

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(175, 165)
		btn.disabled = is_sold_out
		btn.clip_contents = true
		btn.modulate = Color(0.55, 0.55, 0.58, 0.8) if is_sold_out else Color.WHITE

		var vbox := VBoxContainer.new()
		vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
		vbox.offset_left = 8
		vbox.offset_top = 8
		vbox.offset_right = -8
		vbox.offset_bottom = -8
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(vbox)

		var tex_rect := TextureRect.new()
		tex_rect.custom_minimum_size = Vector2(0, 82)
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var img_path := str(info.get("image", ""))
		if ResourceLoader.exists(img_path):
			tex_rect.texture = load(img_path)
		vbox.add_child(tex_rect)

		var name_lbl := Label.new()
		name_lbl.text = str(info.get("name", pid))
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_lbl.add_theme_font_size_override("font_size", 16)
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(name_lbl)

		var qty_lbl := Label.new()
		qty_lbl.text = "남은 수량: %d / %d" % [qty, max_qty]
		qty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		qty_lbl.add_theme_font_size_override("font_size", 14)
		qty_lbl.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45) if is_sold_out else Color(0.75, 0.95, 0.8))
		qty_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(qty_lbl)

		if is_sold_out:
			var badge := Label.new()
			badge.text = "소진"
			badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			badge.position = Vector2(10, 8)
			badge.size = Vector2(64, 28)
			badge.add_theme_font_size_override("font_size", 16)
			badge.add_theme_color_override("font_color", Color.WHITE)
			badge.add_theme_color_override("font_outline_color", Color(0.65, 0.08, 0.08, 1.0))
			badge.add_theme_constant_override("outline_size", 6)
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(badge)
		elif first_available.is_empty():
			first_available = pid

		btn.pressed.connect(_on_prize_card_pressed.bind(pid))
		prize_row.add_child(btn)
		_prize_card_buttons[pid] = btn

	if _selected_prize_id.is_empty() or RankingNet.get_prize_qty(_selected_prize_id) <= 0:
		_selected_prize_id = first_available

	_highlight_selected_prize_card()

func _refresh_prize_ui() -> void:
	if current_state != State.PRIZE_VIEW or _prize_celebrating:
		return
	_rebuild_prize_cards()
	_update_prize_preview()

func _on_prize_card_pressed(prize_id: String) -> void:
	if _waiting_prize_claim or _prize_celebrating:
		return
	if RankingNet.get_prize_qty(prize_id) <= 0:
		return
	_selected_prize_id = prize_id
	_highlight_selected_prize_card()
	_update_prize_preview()

func _highlight_selected_prize_card() -> void:
	for pid in _prize_card_buttons.keys():
		var btn: Button = _prize_card_buttons[pid]
		if btn.disabled:
			btn.modulate = Color(0.55, 0.55, 0.58, 0.8)
		elif pid == _selected_prize_id:
			btn.modulate = Color(1.0, 0.94, 0.65, 1.0)
		else:
			btn.modulate = Color.WHITE

func _update_prize_preview() -> void:
	if _selected_prize_id.is_empty():
		prize_header_label.text = "모든 상품이 소진되었습니다"
		prize_preview_image.texture = null
		prize_preview_name.text = "상품 소진"
		prize_preview_desc.text = "진행자에게 문의해 주세요."
		prize_preview_qty.text = "남은 수량: 0"
		btn_confirm_prize.text = "나가기"
		btn_confirm_prize.disabled = false
		return

	var info := RankingNet.get_prize_info(_selected_prize_id)
	var qty := RankingNet.get_prize_qty(_selected_prize_id)
	var max_qty := int(info.get("max_qty", 1))
	var img_path := str(info.get("image", ""))

	prize_header_label.text = "축하합니다! 상품을 선택하세요"
	prize_preview_image.texture = load(img_path) if ResourceLoader.exists(img_path) else null
	prize_preview_name.text = str(info.get("name", _selected_prize_id))
	prize_preview_desc.text = str(info.get("desc", ""))
	prize_preview_qty.text = "남은 수량: %d / %d" % [qty, max_qty]
	btn_confirm_prize.text = "확정"
	btn_confirm_prize.disabled = (qty <= 0 or _waiting_prize_claim)

func _on_confirm_prize_pressed() -> void:
	if _waiting_prize_claim or _prize_celebrating:
		return

	# 모든 상품이 소진된 경우 그냥 나가기
	if _selected_prize_id.is_empty():
		_go_to_mod_select()
		return

	_waiting_prize_claim = true
	btn_confirm_prize.disabled = true
	btn_back.disabled = true
	prize_header_label.text = "상품 수량 확인 중..."
	RankingNet.request_claim_prize(_selected_prize_id)

func _on_prize_response(ok: bool, result: Dictionary) -> void:
	if not _waiting_prize_claim:
		return
	if str(result.get("cmd", "")) != "claim_prize":
		return

	_waiting_prize_claim = false

	if not ok:
		btn_back.disabled = false
		if str(result.get("error", "")) == "out_of_stock":
			prize_header_label.text = "방금 소진되었습니다! 다른 상품을 골라주세요."
			_selected_prize_id = ""
			_rebuild_prize_cards()
			_update_prize_preview()
		else:
			prize_header_label.text = "연결 실패: %s" % str(result.get("msg", "호스트 확인 필요"))
			btn_confirm_prize.disabled = false
		return

	_play_prize_confirm_celebration()

func _play_prize_confirm_celebration() -> void:
	_prize_celebrating = true
	_can_exit_after_prize = false
	_prize_fx_token += 1
	var my_fx_token := _prize_fx_token

	btn_confirm_prize.disabled = true
	btn_confirm_prize.text = "축하합니다!"
	btn_back.disabled = true

	var info := RankingNet.get_prize_info(_selected_prize_id)
	var prize_name := str(info.get("name", _selected_prize_id))
	prize_header_label.text = "수령 확정! [%s]" % prize_name

	# 레이어 정렬: PrizeArea -> WinBgOverlay(후광) -> 팝업 -> ConfettiOverlay -> ColorRect(screen_flash)
	if is_instance_valid(_win_bg_overlay):
		move_child(_win_bg_overlay, maxi(prize_area.get_index() + 1, 0))
		_win_bg_overlay.play_win_effect(true)

	for lbl in _all_popup_nodes:
		if is_instance_valid(lbl) and lbl.get_parent() == self:
			move_child(lbl, get_child_count() - 1)

	if is_instance_valid(_confetti_overlay):
		move_child(_confetti_overlay, get_child_count() - 1)

	if screen_flash and screen_flash.get_parent() == self:
		move_child(screen_flash, get_child_count() - 1)

	# 하드 모드급 4연속 컬러렉트 플래시 + 강한 2단계 셰이크(회전 포함) + 컨페티 + 팝업 폭주
	_trigger_prize_flash_show()
	_shake_prize_area(52.0, 1.35, 4.2)
	_launch_win_confetti(true)

	var popup_pool: Array[String] = GM.get_popup_pool(0, true, true)
	_popup_pool_texts = popup_pool.duplicate()
	_popup_pool_texts.shuffle()
	_popup_color = Color(1.0, 0.95, 0.35)
	_popup_is_win = true
	_popup_cursor = 0
	_popup_active = true
	_popup_timer = 0.25
	_spawn_one_popup()
	_spawn_one_popup()
	_spawn_one_popup()

	# 연타로 바로 넘어가는 것 방지용 최소 연출 대기 후 클릭 대기 모드 전환
	_enable_prize_exit_after_delay(my_fx_token)
	# 클릭할 때까지 컨페티와 플래시가 계속 이어지도록 루프
	_run_prize_celebration_loop(my_fx_token)

func _enable_prize_exit_after_delay(my_fx_token: int) -> void:
	await get_tree().create_timer(1.1).timeout
	if my_fx_token != _prize_fx_token or current_state != State.PRIZE_VIEW or not _prize_celebrating:
		return
	var info := RankingNet.get_prize_info(_selected_prize_id)
	var prize_name := str(info.get("name", _selected_prize_id))
	prize_header_label.text = "수령 확정! [%s]  —  화면을 터치해 나가기" % prize_name
	btn_confirm_prize.text = "화면을 터치해 나가기"
	_can_exit_after_prize = true

func _run_prize_celebration_loop(my_fx_token: int) -> void:
	while my_fx_token == _prize_fx_token and current_state == State.PRIZE_VIEW and _prize_celebrating:
		await get_tree().create_timer(1.9).timeout
		if my_fx_token != _prize_fx_token or current_state != State.PRIZE_VIEW or not _prize_celebrating:
			break
		_launch_win_confetti(true)
		_trigger_double_flash(Color(1.0, 0.92, 0.45, 0.32), Color(1.0, 0.42, 0.78, 0.26), 0.24, 0.42)
		_shake_prize_area(16.0, 0.38, 1.4)

func _shake_prize_area(strength: float, duration: float, rot_deg: float = 0.0) -> void:
	if _shake_tween and _shake_tween.is_valid():
		_shake_tween.kill()

	var target_size := prize_area.size
	if target_size.x <= 0.0 or target_size.y <= 0.0:
		target_size = Vector2(1280.0, 720.0)
	prize_area.pivot_offset = target_size * 0.5

	_shake_tween = create_tween()

	# 1단계: 강한 초기 충격파 + 회전 셰이크
	var p1_steps := 12
	var p1_dur := duration * 0.45
	var p1_step_t := p1_dur / float(p1_steps)
	for i in range(p1_steps):
		var decay := 1.0 - (float(i) / float(p1_steps)) * 0.35
		var offset := Vector2(
			randf_range(-strength, strength) * decay,
			randf_range(-strength * 0.72, strength * 0.72) * decay
		)
		var rot := deg_to_rad(randf_range(-rot_deg, rot_deg) * decay)
		_shake_tween.tween_property(prize_area, "position", offset, p1_step_t)
		_shake_tween.parallel().tween_property(prize_area, "rotation", rot, p1_step_t)

	# 2단계: 여진 감쇠
	var p2_steps := 16
	var p2_dur := duration * 0.55
	var p2_step_t := p2_dur / float(p2_steps)
	for j in range(p2_steps):
		var decay2 := (1.0 - (float(j) / float(p2_steps))) * 0.60
		var offset2 := Vector2(
			randf_range(-strength, strength) * decay2,
			randf_range(-strength * 0.65, strength * 0.65) * decay2
		)
		var rot2 := deg_to_rad(randf_range(-rot_deg, rot_deg) * decay2)
		_shake_tween.tween_property(prize_area, "position", offset2, p2_step_t)
		_shake_tween.parallel().tween_property(prize_area, "rotation", rot2, p2_step_t)

	_shake_tween.tween_property(prize_area, "position", Vector2.ZERO, 0.08)
	_shake_tween.parallel().tween_property(prize_area, "rotation", 0.0, 0.08)


# ==============================================================================
# 내부 클래스 1: 성공 배경 오버레이 (블러 광원 번짐 + 은은한 충격파 링)
# ==============================================================================
class WinBgOverlay extends Control:
	const RING_DELAYS := [0.0, 0.20, 0.42]

	var _active: bool = false
	var _is_hard: bool = false
	var _time: float = 0.0
	var _alpha: float = 0.0
	var _fading_out: bool = false
	var _fade_speed: float = 3.0
	var _glow_tex: GradientTexture2D

	var _pulse_colors: Array[Color] = [
		Color(1.0, 0.84, 0.36), # 웜 골드
		Color(1.0, 0.52, 0.78), # 소프트 핑크
		Color(0.38, 0.88, 1.0), # 스카이 시안
		Color(0.76, 0.54, 1.0), # 라벤더
	]

	func _ready() -> void:
		_glow_tex = _create_soft_glow_texture()
		# 빛이 자연스럽게 덧씌워지도록 가산 혼합(Additive) 적용
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = mat

	func _create_soft_glow_texture() -> GradientTexture2D:
		var grad := Gradient.new()
		grad.offsets = PackedFloat32Array([0.0, 0.22, 0.52, 0.80, 1.0])
		grad.colors = PackedColorArray([
			Color(1.0, 1.0, 1.0, 1.0),
			Color(1.0, 1.0, 1.0, 0.62),
			Color(1.0, 1.0, 1.0, 0.22),
			Color(1.0, 1.0, 1.0, 0.05),
			Color(1.0, 1.0, 1.0, 0.0),
		])
		var tex := GradientTexture2D.new()
		tex.width = 256
		tex.height = 256
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(0.5, 0.0)
		tex.gradient = grad
		return tex

	func play_win_effect(is_hard: bool) -> void:
		_active = true
		_is_hard = is_hard
		_time = 0.0
		_alpha = 1.0
		_fading_out = false
		queue_redraw()

	func fade_out(duration: float = 0.35) -> void:
		if not _active:
			return
		_fading_out = true
		_fade_speed = 1.0 / maxf(duration, 0.05)

	func stop_effect() -> void:
		_active = false
		_alpha = 0.0
		_fading_out = false
		queue_redraw()

	func _process(delta: float) -> void:
		if not _active:
			return
		_time += delta
		if _fading_out:
			_alpha = maxf(0.0, _alpha - delta * _fade_speed)
			if _alpha <= 0.001:
				_active = false
		queue_redraw()

	func _draw_glow(pos: Vector2, radius: float, color: Color) -> void:
		if _glow_tex == null or color.a <= 0.001:
			return
		draw_texture_rect(_glow_tex, Rect2(pos - Vector2(radius, radius), Vector2(radius * 2.0, radius * 2.0)), false, color)

	func _draw() -> void:
		if not _active or _alpha <= 0.001:
			return

		var center := size * 0.5
		var max_radius := center.length() * 1.15

		if _is_hard:
			# 1. 중앙에서 부드럽게 퍼지는 대형 블룸 광원
			var burst_boost := maxf(0.0, 1.0 - _time * 1.6)
			var main_rad := lerpf(max_radius * 0.68, max_radius * 0.92, 0.5 + 0.5 * sin(_time * 2.8))
			_draw_glow(center, main_rad, Color(1.0, 0.88, 0.45, (0.28 + 0.24 * burst_boost) * _alpha))
			_draw_glow(center, main_rad * 0.48, Color(1.0, 0.97, 0.82, (0.24 + 0.28 * burst_boost) * _alpha))

			# 2. 천천히 떠다니며 섞이는 대형 컬러 빛방울(보케) 4개 — 날카로운 경계 없음
			for i in range(4):
				var ang := _time * (0.42 + float(i) * 0.11) + float(i) * (TAU / 4.0)
				var dist := Vector2(cos(ang) * size.x * 0.24, sin(ang * 0.9) * size.y * 0.22)
				var col: Color = _pulse_colors[i]
				var orb_a := (0.20 + 0.08 * sin(_time * 3.5 + float(i) * 1.7)) * _alpha
				var orb_rad := lerpf(320.0, 480.0, 0.5 + 0.5 * sin(_time * 1.9 + float(i)))
				_draw_glow(center + dist, orb_rad, Color(col.r, col.g, col.b, orb_a))

			# 3. 얇고 은은하게 겹쳐 퍼지는 충격파 링 3개
			for d in range(RING_DELAYS.size()):
				var t_ring := _time - float(RING_DELAYS[d])
				if t_ring >= 0.0 and t_ring <= 1.35:
					var prog := t_ring / 1.35
					var eased := 1.0 - pow(1.0 - prog, 3.0)
					var radius := lerpf(48.0, max_radius * 0.90, eased)
					var ring_col: Color = Color(1.0, 0.95, 0.70) if d == 0 else _pulse_colors[d]
					var ring_a := (1.0 - prog) * 0.24 * _alpha
					draw_arc(center, radius, 0.0, TAU, 72, Color(ring_col.r, ring_col.g, ring_col.b, ring_a * 0.45), lerpf(44.0, 8.0, prog), true)
					draw_arc(center, radius, 0.0, TAU, 72, Color(ring_col.r, ring_col.g, ring_col.b, ring_a), lerpf(10.0, 2.0, prog), true)
		else:
			# 노말: 중앙의 따뜻한 골드 광원 + 부드러운 링 1개
			var burst_n := maxf(0.0, 1.0 - _time * 1.8)
			var norm_rad := max_radius * (0.62 + 0.06 * sin(_time * 2.2))
			_draw_glow(center, norm_rad, Color(1.0, 0.88, 0.48, (0.18 + 0.16 * burst_n) * _alpha))
			_draw_glow(center, norm_rad * 0.42, Color(1.0, 0.96, 0.80, (0.14 + 0.14 * burst_n) * _alpha))

			if _time <= 1.05:
				var prog_n := _time / 1.05
				var eased_n := 1.0 - pow(1.0 - prog_n, 3.0)
				var rad_n := lerpf(44.0, max_radius * 0.72, eased_n)
				var a_n := (1.0 - prog_n) * 0.20 * _alpha
				draw_arc(center, rad_n, 0.0, TAU, 64, Color(1.0, 0.92, 0.55, a_n * 0.5), lerpf(28.0, 6.0, prog_n), true)
				draw_arc(center, rad_n, 0.0, TAU, 64, Color(1.0, 0.95, 0.70, a_n), lerpf(6.0, 1.5, prog_n), true)

# ==============================================================================
# 내부 클래스 2: 컨페티 파티클 데이터 (오브젝트 풀링용 타입 클래스)
# ==============================================================================
class ConfettiParticle:
	var pos: Vector2 = Vector2.ZERO
	var vel: Vector2 = Vector2.ZERO
	var gravity: float = 0.0
	var drag: float = 0.0
	var half_w_base: float = 0.0
	var h: float = 0.0
	var rot: float = 0.0
	var rot_speed: float = 0.0
	var flip_phase: float = 0.0
	var flip_speed: float = 0.0
	var bend_phase: float = 0.0
	var bend_speed: float = 0.0
	var bend_amp: float = 0.0
	var sway_phase: float = 0.0
	var sway_freq: float = 0.0
	var sway_amp: float = 0.0
	var color: Color = Color.WHITE
	var life: float = 0.0
	var max_life: float = 1.0
	var inv_max_life: float = 1.0
	var active: bool = false

# ==============================================================================
# 내부 클래스 3: 고정 크기 풀링 + 단일 배치 드로우 2D 컨페티 오버레이
# ==============================================================================
class ConfettiOverlay extends Control:
	const NORMAL_PALETTE: Array[Color] = [
		Color(1.00, 0.85, 0.38), # 파스텔 골드
		Color(1.00, 0.58, 0.68), # 코랄 핑크
		Color(0.50, 0.92, 0.78), # 민트
		Color(0.54, 0.80, 1.00), # 스카이 블루
		Color(0.78, 0.64, 1.00), # 라벤더
		Color(1.00, 0.96, 0.88), # 샴페인 화이트
	]

	const HARD_PALETTE: Array[Color] = [
		Color(1.00, 0.86, 0.24), # 브라이트 골드
		Color(1.00, 0.96, 0.72), # 골드 하이라이트
		Color(1.00, 0.46, 0.68), # 비비드 로즈 핑크
		Color(0.36, 0.92, 0.88), # 브라이트 민트
		Color(0.46, 0.78, 1.00), # 일렉트릭 스카이
		Color(0.84, 0.56, 1.00), # 파스텔 바이올렛
		Color(1.00, 1.00, 1.00), # 퓨어 화이트
	]

	const MAX_PARTICLES := 520
	const SEGMENTS := 3
	const VERTS_PER_STRIP := (SEGMENTS + 1) * 2 # 8 (4단면 x 좌/우)
	const VERTS_PER_PARTICLE := VERTS_PER_STRIP * 2 # 16 (그림자 8 + 본체 8)
	const INDICES_PER_STRIP := SEGMENTS * 6 # 18 (3쿼드 x 2삼각형 x 3정점)
	const INDICES_PER_PARTICLE := INDICES_PER_STRIP * 2 # 36
	const SHADOW_OFFSET := Vector2(5.0, 7.0)
	const SIN_60 := 0.8660254 # sin(PI / 3)

	# 고정 크기 링 버퍼 풀
	var _pool: Array[ConfettiParticle] = []
	var _write_idx: int = 0
	var _active_count: int = 0

	# 단일 배치 드로우용 재사용 버퍼 (프레임당 다중 폴리곤 할당 제거)
	var _batch_points: PackedVector2Array = PackedVector2Array()
	var _batch_colors: PackedColorArray = PackedColorArray()
	var _batch_indices: PackedInt32Array = PackedInt32Array()

	func _init() -> void:
		_pool.resize(MAX_PARTICLES)
		for i in range(MAX_PARTICLES):
			_pool[i] = ConfettiParticle.new()

	func spawn_burst(origin: Vector2, dir_angle: float, spread_rad: float, count: int, speed_min: float, speed_max: float, is_hard: bool) -> void:
		var palette := HARD_PALETTE if is_hard else NORMAL_PALETTE
		var pal_size := palette.size()
		var half_spread := spread_rad * 0.5
		var w_min := 11.0 if is_hard else 10.0
		var w_max := 18.0 if is_hard else 16.0
		var h_min := 16.0 if is_hard else 14.0
		var h_max := 26.0 if is_hard else 22.0
		var life_min := 3.2 if is_hard else 2.6
		var life_max := 4.8 if is_hard else 4.0

		for _i in range(count):
			var p := _pool[_write_idx]
			_write_idx += 1
			if _write_idx == MAX_PARTICLES:
				_write_idx = 0
			if not p.active:
				p.active = true
				_active_count += 1

			var ang := dir_angle + randf_range(-half_spread, half_spread)
			var spd := randf_range(speed_min, speed_max)
			p.pos = origin + Vector2(randf_range(-20.0, 20.0), randf_range(-14.0, 14.0))
			p.vel = Vector2(cos(ang), sin(ang)) * spd
			p.gravity = randf_range(440.0, 660.0)
			p.drag = randf_range(1.0, 1.65)
			p.half_w_base = randf_range(w_min, w_max) * 0.5
			p.h = randf_range(h_min, h_max)
			p.rot = randf_range(0.0, TAU)
			p.rot_speed = randf_range(-6.5, 6.5)
			p.flip_phase = randf_range(0.0, TAU)
			p.flip_speed = randf_range(7.0, 14.0)
			p.bend_phase = randf_range(0.0, TAU)
			p.bend_speed = randf_range(6.0, 11.0)
			p.bend_amp = randf_range(3.0, 7.5)
			p.sway_phase = randf_range(0.0, TAU)
			p.sway_freq = randf_range(3.2, 5.8)
			p.sway_amp = randf_range(55.0, 130.0)
			p.color = palette[randi() % pal_size]
			p.life = 0.0
			p.max_life = randf_range(life_min, life_max)
			p.inv_max_life = 1.0 / p.max_life

		queue_redraw()

	func clear_particles() -> void:
		for i in range(MAX_PARTICLES):
			_pool[i].active = false
		_write_idx = 0
		_active_count = 0
		queue_redraw()

	func _process(delta: float) -> void:
		if _active_count == 0:
			return

		var h_limit := size.y + 80.0
		var active_seen := 0
		var total_active := _active_count
		for i in range(MAX_PARTICLES):
			if active_seen >= total_active:
				break
			var p := _pool[i]
			if not p.active:
				continue
			active_seen += 1

			p.life += delta
			if p.life >= p.max_life or p.pos.y > h_limit:
				p.active = false
				_active_count -= 1
				continue

			var damp := maxf(0.0, 1.0 - p.drag * delta)
			p.vel.x *= damp
			# 종이 낙하 시 공기 저항으로 종단 속도 제한
			p.vel.y = minf(p.vel.y * damp + p.gravity * delta, 260.0)

			p.sway_phase += p.sway_freq * delta
			p.pos.x += (p.vel.x + sin(p.sway_phase) * p.sway_amp) * delta
			p.pos.y += p.vel.y * delta

			p.rot += p.rot_speed * delta
			p.flip_phase += p.flip_speed * delta
			p.bend_phase += p.bend_speed * delta

		queue_redraw()

	func _write_particle_indices(p_idx: int) -> void:
		var i_base := p_idx * INDICES_PER_PARTICLE
		var v_sh := p_idx * VERTS_PER_PARTICLE
		var v_bd := v_sh + VERTS_PER_STRIP
		for s in range(SEGMENTS):
			var s_i := i_base + s * 6
			var a := v_sh + s * 2
			_batch_indices[s_i] = a
			_batch_indices[s_i + 1] = a + 1
			_batch_indices[s_i + 2] = a + 3
			_batch_indices[s_i + 3] = a
			_batch_indices[s_i + 4] = a + 3
			_batch_indices[s_i + 5] = a + 2

			var b_i := s_i + INDICES_PER_STRIP
			var b := v_bd + s * 2
			_batch_indices[b_i] = b
			_batch_indices[b_i + 1] = b + 1
			_batch_indices[b_i + 2] = b + 3
			_batch_indices[b_i + 3] = b
			_batch_indices[b_i + 4] = b + 3
			_batch_indices[b_i + 5] = b + 2

	func _shade_color(base_col: Color, seg_shade: float, alpha: float) -> Color:
		if seg_shade > 1.0:
			var t := minf((seg_shade - 1.0) * 1.4, 0.45)
			return Color(
				base_col.r + (1.0 - base_col.r) * t,
				base_col.g + (1.0 - base_col.g) * t,
				base_col.b + (1.0 - base_col.b) * t,
				alpha
			)
		var k := 1.0 - minf(1.0 - seg_shade, 0.42)
		return Color(base_col.r * k, base_col.g * k, base_col.b * k, alpha)

	func _draw() -> void:
		if _active_count == 0:
			return

		var req_verts := _active_count * VERTS_PER_PARTICLE
		var req_indices := _active_count * INDICES_PER_PARTICLE
		if _batch_points.size() != req_verts:
			_batch_points.resize(req_verts)
			_batch_colors.resize(req_verts)
		if _batch_indices.size() != req_indices:
			var prev_particles := _batch_indices.size() / INDICES_PER_PARTICLE
			_batch_indices.resize(req_indices)
			for p_idx in range(prev_particles, _active_count):
				_write_particle_indices(p_idx)

		var drawn := 0
		var idx := _write_idx
		for _k in range(MAX_PARTICLES):
			if drawn >= _active_count:
				break
			var p := _pool[idx]
			idx += 1
			if idx == MAX_PARTICLES:
				idx = 0
			if not p.active:
				continue

			var life_ratio := clampf(p.life * p.inv_max_life, 0.0, 1.0)
			var alpha := 1.0
			if life_ratio > 0.72:
				alpha = clampf((1.0 - life_ratio) / 0.28, 0.0, 1.0)

			var flip_cos := cos(p.flip_phase)
			var flip_sin := sin(p.flip_phase)
			var sin_bend := sin(p.bend_phase)
			var cos_bend := cos(p.bend_phase)

			# 3D 뒤집힘 표현: 폭을 cos(flip_phase)로 압축
			var abs_flip := absf(flip_cos)
			var min_w := maxf(abs_flip, 0.14)
			var half_w := p.half_w_base * (min_w if flip_cos >= 0.0 else -min_w)
			var dir_y := Vector2(cos(p.rot), sin(p.rot))
			var dir_x := Vector2(-dir_y.y, dir_y.x)
			var side_vec := dir_x * half_w

			# 각도 및 휘어짐에 따른 그림자 / 하이라이트 계산
			var shade_base := 0.72 + 0.28 * abs_flip
			if flip_cos < 0.0:
				shade_base *= 0.84

			# 루프 불변 삼각함수 값을 파티클당 1회만 계산 (u=0, 1 양 끝단은 curve=0)
			var s_term := SIN_60 * sin_bend * p.bend_amp
			var c_term := SIN_60 * cos_bend * (p.bend_amp * 0.28)
			var curve_scale := flip_sin * 0.65
			var c1 := (s_term + c_term) * curve_scale
			var c2 := (s_term - c_term) * curve_scale

			var half_h := p.h * 0.5
			var third_h := p.h * 0.16666667
			var pos := p.pos

			var spine0 := pos - dir_y * half_h
			var spine1 := pos - dir_y * third_h + dir_x * c1
			var spine2 := pos + dir_y * third_h + dir_x * c2
			var spine3 := pos + dir_y * half_h

			var l0 := spine0 - side_vec
			var r0 := spine0 + side_vec
			var l1 := spine1 - side_vec
			var r1 := spine1 + side_vec
			var l2 := spine2 - side_vec
			var r2 := spine2 + side_vec
			var l3 := spine3 - side_vec
			var r3 := spine3 + side_vec

			var v_sh := drawn * VERTS_PER_PARTICLE
			var v_bd := v_sh + VERTS_PER_STRIP

			# 드롭 섀도우 (정점 8개, 인덱스 18개 공유)
			_batch_points[v_sh] = l0 + SHADOW_OFFSET
			_batch_points[v_sh + 1] = r0 + SHADOW_OFFSET
			_batch_points[v_sh + 2] = l1 + SHADOW_OFFSET
			_batch_points[v_sh + 3] = r1 + SHADOW_OFFSET
			_batch_points[v_sh + 4] = l2 + SHADOW_OFFSET
			_batch_points[v_sh + 5] = r2 + SHADOW_OFFSET
			_batch_points[v_sh + 6] = l3 + SHADOW_OFFSET
			_batch_points[v_sh + 7] = r3 + SHADOW_OFFSET

			var shadow_col := Color(0.02, 0.02, 0.05, 0.18 * alpha)
			_batch_colors[v_sh] = shadow_col
			_batch_colors[v_sh + 1] = shadow_col
			_batch_colors[v_sh + 2] = shadow_col
			_batch_colors[v_sh + 3] = shadow_col
			_batch_colors[v_sh + 4] = shadow_col
			_batch_colors[v_sh + 5] = shadow_col
			_batch_colors[v_sh + 6] = shadow_col
			_batch_colors[v_sh + 7] = shadow_col

			# 본체 3세그먼트 (정점 8개, 단면별 연속 그라데이션 음영)
			_batch_points[v_bd] = l0
			_batch_points[v_bd + 1] = r0
			_batch_points[v_bd + 2] = l1
			_batch_points[v_bd + 3] = r1
			_batch_points[v_bd + 4] = l2
			_batch_points[v_bd + 5] = r2
			_batch_points[v_bd + 6] = l3
			_batch_points[v_bd + 7] = r3

			var base_col := p.color
			var shade_step := 0.06 * sin_bend
			var col0 := _shade_color(base_col, shade_base - 1.5 * shade_step, alpha)
			var col1 := _shade_color(base_col, shade_base - 0.5 * shade_step, alpha)
			var col2 := _shade_color(base_col, shade_base + 0.5 * shade_step, alpha)
			var col3 := _shade_color(base_col, shade_base + 1.5 * shade_step, alpha)

			_batch_colors[v_bd] = col0
			_batch_colors[v_bd + 1] = col0
			_batch_colors[v_bd + 2] = col1
			_batch_colors[v_bd + 3] = col1
			_batch_colors[v_bd + 4] = col2
			_batch_colors[v_bd + 5] = col2
			_batch_colors[v_bd + 6] = col3
			_batch_colors[v_bd + 7] = col3

			drawn += 1

		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _batch_indices, _batch_points, _batch_colors)
