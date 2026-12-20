extends Control

# 목표 시간 및 하드 모드 가림 시점
const TARGET_TIME: float = 10.00
const TARGET_CS: int = 1000         # 10.00초 = 1000 센티초 (10:00만 성공)
const HARD_HIDE_TIME: float = 7.00  # 하드 모드 시 숫자가 가려지는 시점
const MAX_TIME: float = 20.00       # 20초 도달 시 자동 정지
const POPUP_POOL_SIZE: int = 16     # 팝업 라벨 오브젝트 풀 크기

# 1. 정확히 10:00 (0.00초 오차)
const MSG_WIN: Array[String] = [
	"🎉 정확히 10:00! 상품 당첨!",
	"🎉 이걸 하네 ㅋ 상품 당첨!",
	"🎉 어캐 했냐? 상품 당첨!",
	"🎉 인간 스톱워치 인정. 당첨!",
	"🎉 소름 돋네 ㅋ 바로 당첨!",
	"🎉 오늘 운 다 썼네 ㅋ 당첨!"
]

# 2. 0.01 ~ 0.02초 차이 (피눈물 구간)
const MSG_HAIRLINE: Array[String] = [
	"0.01초 차이 실화냐 ㅋ",
	"와 이걸 미끄러지네 ㅋㅋ",
	"손톱만큼 모자랐죠? ㅋ",
	"아까워서 잠 못 자겠네 ㅋ",
	"숨만 참았어도 맞췄다",
	"방금 화면 뚫어질 뻔 ㅋ",
	"이게 안 들어가네 ㅋㅋㅋ"
]

# 3. 0.03 ~ 0.05초 차이 (찰나의 순간)
const MSG_NEAR_MISS: Array[String] = [
	"ㅋㅋㅋ 이걸 놓치네",
	"아 까비~ 손가락 쥐남?",
	"다 와서 미끄러지네 ㅋ",
	"반사신경 살짝 늦었죠? ㅋ",
	"오~ 좀 치는데? 근데 땡 ㅋ",
	"거의 다 왔는데 아쉽네 ㅋ",
	"눈은 맞췄는데 손이 늦음"
]

# 4. 0.06 ~ 0.15초 차이 (아까운 척하기 애매한 구간)
const MSG_CLOSE: Array[String] = [
	"아쉽긴 한데 어림도 없죠 ㅋ",
	"감 다 죽었네 ㅋㅋ",
	"어설프게 아까워서 더 열받죠?",
	"뇌랑 손가락이랑 따로 노는 중 ㅋ",
	"방금 내적 비명 질렀지? ㅋ",
	"조금만 더 침착했어도 ㅋ",
	"아깝다고 우기기엔 좀 큼 ㅋ"
]

# 5. 0.16 ~ 0.35초 차이 (박자 엇나감)
const MSG_OFF_BEAT: Array[String] = [
	"박자 감각 어디 팔아먹음?",
	"속으로 숫자 너무 빨리 셌네 ㅋ",
	"감이 올 듯 말 듯 안 오죠?",
	"리듬 타다 삐끗했네 ㅋ",
	"긴장해서 손가락 굳었네 ㅋ",
	"이 정도면 그냥 운에 맡긴 듯",
	"애매하게 빗나가는 재능 ㅋ"
]

# 6. 0.36 ~ 0.70초 차이 (체감 시간 고장)
const MSG_MID_FAIL: Array[String] = [
	"10초가 몇 초인지 까먹음?",
	"속으로 숫자 건너뛰면서 셌지 ㅋ",
	"눈 감고 찍어도 이거보단 낫겠다",
	"체감 시간 고장 난 듯 ㅋ",
	"지금 9초대랑 10초대 구분 못 하죠?",
	"손가락이 마음대로 움직이네 ㅋ",
	"연습 조금 더 하고 오실게요~"
]

# 7-A. 0.71 ~ 1.50초 빠름 (성급함)
const MSG_TOO_FAST: Array[String] = [
	"성격 급한 거 티 나네 ㅋ",
	"아직 10초 안 됐는데 왜 누름?",
	"어딜 그렇게 급하게 가세요 ㅋ",
	"배고파서 빨리 눌렀나 봄 ㅋ",
	"1초가 0.8초처럼 느껴지죠?",
	"조급함의 최후 ㅋㅋ"
]

# 7-B. 0.71 ~ 1.50초 늦음 (뇌정지)
const MSG_TOO_SLOW: Array[String] = [
	"누르는 거 깜빡한 줄 ㅋ",
	"방금 딴생각했지? ㅋㅋ",
	"세월아 네월아~ 10초 지났어요",
	"반응속도 실화냐 ㅋㅋ",
	"손가락 동상 걸렸나 봄 ㅋ",
	"다 지나가고 누르면 어떡함 ㅋ"
]

# 8. 약 2초 차이 (1.51 ~ 2.50초)
const MSG_DIFF_2S: Array[String] = [
	"2초나 차이 나는데 안 아깝죠? ㅋ",
	"이건 아쉽다는 말도 사치임",
	"10초가 아니라 8초 맞춘 듯 ㅋ",
	"시계 안 보고 감으로만 찍었네",
	"2초면 컵라면 물도 더 붓겠다"
]

# 9. 약 3초 차이 (2.51 ~ 3.50초)
const MSG_DIFF_3S: Array[String] = [
	"3초 차이면 다른 게임 하는 중 ㅋ",
	"숫자 세다가 중간에 까먹었죠?",
	"혹시 7초 맞추기인 줄 알았음?",
	"3초 동안 무슨 생각 하셨어요 ㅋ",
	"감각이 아예 외출했네 ㅋㅋ"
]

# 10. 약 4초 차이 (3.51 ~ 4.50초)
const MSG_DIFF_4S: Array[String] = [
	"4초 오차는 좀 양심 없지 ㅋ",
	"대충 누르고 딴짓했죠? 다 티 남",
	"초시계가 장식으로 보이나 봄 ㅋ",
	"반올림해도 10초 근처도 못 감",
	"손가락이 미끄러진 거죠? 그렇죠?"
]

# 11. 약 5초 차이 (4.51 ~ 5.50초)
const MSG_DIFF_5S: Array[String] = [
	"딱 절반 맞췄네! 5초 게임 ㅋ",
	"10초의 반토막을 내버리네 ㅋㅋ",
	"반타작했으니 만족하시나요?",
	"5초면 신호등도 한 번 바뀌겠다",
	"혹시 5초 맞추기 룰로 착각함?"
]

# 12. 약 6초 차이 (5.51 ~ 6.50초)
const MSG_DIFF_6S: Array[String] = [
	"6초 차이면 그냥 막 누른 거죠?",
	"타이머 고장 난 줄 알았네 ㅋ",
	"숫자 세기 포기한 거 다 보임",
	"이 정도면 예술의 경지인데 ㅋ",
	"10초가 4초처럼 지나갔나 봄"
]

# 13. 약 7초 차이 (6.51 ~ 7.50초)
const MSG_DIFF_7S: Array[String] = [
	"7초 오차 ㅋㅋㅋ 버튼 테스트 중?",
	"시작하고 3초 만에 누른 거 실화?",
	"지나가던 고양이도 이거보단 잘함",
	"화면 터치 잘 되나 확인하셨죠?",
	"10초 기다릴 인내심이 부족했네 ㅋ"
]

# 14. 약 8초 차이 (7.51 ~ 8.50초)
const MSG_DIFF_8S: Array[String] = [
	"8초 차이 ㅋ 성질 급한 한국인 인증",
	"누르자마자 바로 껐네 ㅋㅋㅋ",
	"10초가 무슨 뜻인지 모르시죠?",
	"이건 일부러 틀리려고 작정했네",
	"기록 세우러 온 게 아니라 놀러 왔네 ㅋ"
]

# 15. 9초 이상 차이 (8.51초 이상)
const MSG_DIFF_9S: Array[String] = [
	"9초 차이 ㅋㅋㅋ 광클 연습하세요?",
	"시작 버튼이랑 정지 버튼 헷갈렸죠?",
	"0초대 기록 세우시는 중인가 봄 ㅋ",
	"혹시 잠들었다가 방금 깼어요?",
	"10초 맞추기 룰 설명 다시 해드림?"
]

# ==============================================================================
# 바닥에서 튀어 오르는 직관적 반응 텍스트 풀 (6단계 확장)
# ==============================================================================

# 1. 정확히 10:00 성공
const POPUP_TIER_WIN: Array[String] = [
	"어캐했누?!",
	"미쳤다!!",
	"인간이냐?!",
	"레전드",
	"이걸 하네?!",
	"실화냐?!",
	"미침??",
	"핵 씀?!",
	"인간 스톱워치!!",
	"찢었다!!",
	"오늘 운 다 씀 ㅋ",
	"이게 될지 몰랐는데"
]

# 2. 0.01 ~ 0.10초 차이 (극한의 아까움)
const POPUP_TIER_010: Array[String] = [
	"ㄲㅂ! ㅋ",
	"아깝다 ㅋ",
	"한 끗 차이!",
	"손가락 쥐남?",
	"으악 ㅋ",
	"미끄러졌네 ㅋ",
	"숨만 참았어도 ㅋ",
	"피눈물 나네 ㅋ",
	"이걸 놓치네 ㅋㅋ",
	"거의 다 왔는데!",
	"아까워 죽겠네 ㅋ",
	"간발의 차 ㅋ"
]

# 3. 0.11 ~ 0.50초 차이 (아까운 척하기 애매함)
const POPUP_TIER_050: Array[String] = [
	"풉!",
	"어림없죠 ㅋ",
	"박자 엇나감 ㅋ",
	"아쉽네~ ㅋ",
	"긴장했누 ㅋ",
	"삐끗!",
	"감 다 죽었네 ㅋ",
	"손 따로 뇌 따로 ㅋ",
	"조급했죠? ㅋ",
	"아깝다고 우기기엔 ㅋ",
	"리듬 깨졌네 ㅋ",
	"살짝 빗나감 ㅋ"
]

# 4. 0.51 ~ 1.00초 차이 (체감 시간 고장)
const POPUP_TIER_100: Array[String] = [
	"ㅋ",
	"풉ㅋ",
	"감 다 죽었네",
	"눈 감고 누름?",
	"에이~ ㅋ",
	"체감 고장 ㅋ",
	"10초 까먹음?",
	"숫자 건너뛰었지 ㅋ",
	"연습 더 하세요~",
	"찍어도 이것보단 ㅋ",
	"9초랑 10초 구분 못 함?",
	"손이 제멋대로 ㅋ"
]

# 5. 1.01 ~ 2.00초 차이 (성급함 / 뇌정지)
const POPUP_TIER_200: Array[String] = [
	"ㅋㅋㅋ",
	"성질 급하네 ㅋ",
	"뇌정지 옴?",
	"딴생각했지?",
	"어딜 감? ㅋ",
	"실화냐 ㅋㅋ",
	"시계 안 봄? ㅋ",
	"컵라면 물 붓겠다 ㅋ",
	"누르는 거 깜빡함?",
	"동상 걸렸나 봄 ㅋ",
	"아쉽다는 말도 사치 ㅋ",
	"8초 게임인 줄? ㅋ"
]

# 6. 2.01초 이상 차이 (대참사)
const POPUP_TIER_OVER: Array[String] = [
	"ㅋㅋㅋㅋㅋ",
	"타이머 고장남?",
	"광클 연습함?",
	"놀러 왔네 ㅋ",
	"막 누르네 ㅋ",
	"잠들었음?",
	"버튼 테스트 중?",
	"고양이도 이거보단 ㅋ",
	"시작이랑 정지 헷갈림?",
	"딴 게임 하는 중 ㅋ",
	"양심 없네 ㅋ",
	"룰 설명 다시 해드림?"
]

enum State {
	READY_1,
	RUNNING_1,
	RESULT_1,
	READY_2,
	RUNNING_2,
	RESULT_2,
	FINAL_RESULT
}

var current_state: State = State.READY_1
var start_time_usec: int = 0
var elapsed_sec: float = 0.0
var _can_advance_to_final: bool = false

var record_1: float = 0.0
var record_2: float = 0.0

var _flash_tween: Tween
var _shake_tween: Tween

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

@onready var play_area: Control = %PlayArea
@onready var result_area: Control = %ResultArea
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

	if screen_flash:
		screen_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		screen_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
		screen_flash.color = Color(1.0, 1.0, 1.0, 0.0)

	_init_popup_pool()
	_init_rank_popup()

	btn_start.button_down.connect(_on_start_button_down)
	btn_back.pressed.connect(_on_back_pressed)

	result_area.visible = false
	play_area.visible = true
	play_area.position.x = 0.0
	_setup_ready_state(1)

	_t_scene_enter = Time.get_ticks_usec()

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
			_popup_timer = randf_range(0.25, 0.52)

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

	if GameConfig.is_win(elapsed_sec):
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

		await get_tree().create_timer(0.35).timeout
		if current_state == State.RESULT_2:
			_can_advance_to_final = true
			btn_back.disabled = false
			btn_back.mouse_filter = Control.MOUSE_FILTER_STOP

func _play_stop_effect(stopped_sec: float) -> void:
	var rec_cs: int = roundi(stopped_sec * 100.0)
	var abs_diff_cs: int = abs(rec_cs - TARGET_CS)
	var is_win := _is_exact_win(stopped_sec) or abs_diff_cs == 0

	var flash_col: Color
	var highlight_col: Color
	var ring_scale_target: float
	var ring_tilt_deg: float
	var label_scale_peak: float
	var shake_strength: float
	var popup_pool: Array[String]
	var popup_color: Color

	if is_win:
		flash_col = Color(1.0, 0.88, 0.2, 0.65)
		highlight_col = Color(1.0, 0.85, 0.15)
		ring_scale_target = 1.15
		ring_tilt_deg = 0.0
		label_scale_peak = 1.50
		shake_strength = 14.0
		popup_pool = POPUP_TIER_WIN
		popup_color = Color(1.0, 0.92, 0.25)
	elif abs_diff_cs <= 10:
		flash_col = Color(1.0, 0.22, 0.22, 0.50)
		highlight_col = Color(1.0, 0.35, 0.30)
		ring_scale_target = 0.88
		ring_tilt_deg = randf_range(-4.0, 4.0)
		label_scale_peak = 1.40
		shake_strength = 18.0
		popup_pool = POPUP_TIER_010
		popup_color = Color(1.0, 0.45, 0.40)
	elif abs_diff_cs <= 50:
		flash_col = Color(1.0, 0.55, 0.15, 0.35)
		highlight_col = Color(1.0, 0.60, 0.25)
		ring_scale_target = 0.90
		ring_tilt_deg = randf_range(-5.0, 5.0)
		label_scale_peak = 1.30
		shake_strength = 9.0
		popup_pool = POPUP_TIER_050
		popup_color = Color(1.0, 0.72, 0.35)
	elif abs_diff_cs <= 100:
		flash_col = Color(0.85, 0.30, 0.45, 0.25)
		highlight_col = Color(0.95, 0.50, 0.60)
		ring_scale_target = 0.86
		ring_tilt_deg = randf_range(-7.0, 7.0)
		label_scale_peak = 1.20
		shake_strength = 4.0
		popup_pool = POPUP_TIER_100
		popup_color = Color(0.95, 0.65, 0.75)
	elif abs_diff_cs <= 200:
		flash_col = Color(0.30, 0.45, 0.65, 0.28)
		highlight_col = Color(0.55, 0.70, 0.85)
		ring_scale_target = 0.80
		ring_tilt_deg = randf_range(-10.0, 10.0)
		label_scale_peak = 0.88
		shake_strength = 0.0
		popup_pool = POPUP_TIER_200
		popup_color = Color(0.65, 0.82, 1.0)
	else:
		flash_col = Color(0.08, 0.08, 0.12, 0.45)
		highlight_col = Color(0.65, 0.65, 0.70)
		ring_scale_target = 0.74
		ring_tilt_deg = randf_range(-15.0, 15.0)
		label_scale_peak = 0.82
		shake_strength = 0.0
		popup_pool = POPUP_TIER_OVER
		popup_color = Color(0.80, 0.80, 0.85)

	_trigger_screen_flash(flash_col, 0.45 if is_win else 0.32)

	circular_timer.fill_color = highlight_col
	circular_timer.queue_redraw()
	time_label.modulate = highlight_col
	time_label.pivot_offset = time_label.size * 0.5
	circular_timer.pivot_offset = circular_timer.size * 0.5

	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	time_label.scale = Vector2(label_scale_peak, label_scale_peak)
	tween.tween_property(time_label, "scale", Vector2.ONE, 0.28)

	if is_win or abs_diff_cs <= 100:
		circular_timer.scale = Vector2(ring_scale_target, ring_scale_target)
		circular_timer.rotation = deg_to_rad(ring_tilt_deg)
		tween.tween_property(circular_timer, "scale", Vector2.ONE, 0.30)
		tween.tween_property(circular_timer, "rotation", 0.0, 0.30)
	else:
		tween.tween_property(circular_timer, "scale", Vector2(ring_scale_target, ring_scale_target), 0.35).set_trans(Tween.TRANS_BOUNCE)
		tween.tween_property(circular_timer, "rotation", deg_to_rad(ring_tilt_deg), 0.35).set_trans(Tween.TRANS_BOUNCE)

	if shake_strength > 0.0:
		_trigger_screen_shake(shake_strength, 0.26)

	_popup_pool_texts = popup_pool.duplicate()
	_popup_pool_texts.shuffle()
	_popup_color = popup_color
	_popup_is_win = is_win
	_popup_cursor = 0
	_popup_active = true
	_popup_timer = 0.38

	_spawn_one_popup()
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

func _trigger_screen_shake(strength: float, duration: float) -> void:
	if _shake_tween and _shake_tween.is_valid():
		_shake_tween.kill()
	play_area.position = Vector2.ZERO

	var steps := 6
	var step_time := duration / float(steps)
	_shake_tween = create_tween()
	for i in range(steps):
		var decay := 1.0 - (float(i) / float(steps))
		var offset := Vector2(
			randf_range(-strength, strength) * decay,
			randf_range(-strength * 0.5, strength * 0.5) * decay
		)
		_shake_tween.tween_property(play_area, "position", offset, step_time)
	_shake_tween.tween_property(play_area, "position", Vector2.ZERO, step_time * 0.5)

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
	var abs_diff_cs: int = abs(diff_cs)

	if abs_diff_cs == 0:
		return MSG_WIN.pick_random()
	elif abs_diff_cs <= 2:
		return MSG_HAIRLINE.pick_random()
	elif abs_diff_cs <= 5:
		return MSG_NEAR_MISS.pick_random()
	elif abs_diff_cs <= 15:
		return MSG_CLOSE.pick_random()
	elif abs_diff_cs <= 35:
		return MSG_OFF_BEAT.pick_random()
	elif abs_diff_cs <= 70:
		return MSG_MID_FAIL.pick_random()
	elif abs_diff_cs <= 150:
		return MSG_TOO_FAST.pick_random() if diff_cs < 0 else MSG_TOO_SLOW.pick_random()
	elif abs_diff_cs <= 250:
		return MSG_DIFF_2S.pick_random()
	elif abs_diff_cs <= 350:
		return MSG_DIFF_3S.pick_random()
	elif abs_diff_cs <= 450:
		return MSG_DIFF_4S.pick_random()
	elif abs_diff_cs <= 550:
		return MSG_DIFF_5S.pick_random()
	elif abs_diff_cs <= 650:
		return MSG_DIFF_6S.pick_random()
	elif abs_diff_cs <= 750:
		return MSG_DIFF_7S.pick_random()
	elif abs_diff_cs <= 850:
		return MSG_DIFF_8S.pick_random()
	else:
		return MSG_DIFF_9S.pick_random()

func _format_time(sec_val: float) -> String:
	var total_cs: int = roundi(sec_val * 100.0)
	var s: int = total_cs / 100
	var cs: int = total_cs % 100
	return "%02d:%02d" % [s, cs]

func _on_back_pressed() -> void:
	if not _session_recorded and current_state == State.FINAL_RESULT:
		_commit_session_stats("")
	if RankingNet.client_request_finished.is_connected(_on_rank_response):
		RankingNet.client_request_finished.disconnect(_on_rank_response)
	if RankingNet.rankings_updated.is_connected(_update_rank_button_text):
		RankingNet.rankings_updated.disconnect(_update_rank_button_text)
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

	label_popup_title.text = "[%s] 랭킹 등록" % mode_text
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
