extends Control

# 목표 시간 및 하드 모드 가림 시점
const TARGET_TIME: float = 10.00
const TARGET_CS: int = 1000         # 10.00초 = 1000 센티초 (10:00만 성공)
const HARD_HIDE_TIME: float = 7.00  # 하드 모드 시 숫자가 가려지는 시점
const MAX_TIME: float = 20.00       # 20초 도달 시 자동 정지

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

enum State {
	READY_1,
	RUNNING_1,
	RESULT_1,
	READY_2,
	RUNNING_2,
	TRANSITION_OUT,
	FINAL_RESULT
}

var current_state: State = State.READY_1
var start_time_usec: int = 0
var elapsed_sec: float = 0.0

var record_1: float = 0.0
var record_2: float = 0.0

@onready var play_area: Control = %PlayArea
@onready var result_area: Control = %ResultArea
@onready var attempt_badge: Label = %AttemptBadge
@onready var circular_timer: CircularTimer = %CircularTimer
@onready var time_label: Label = %TimeLabel
@onready var btn_start: Button = %BtnStart
@onready var result_label_1: Label = %ResultLabel1
@onready var result_label_2: Label = %ResultLabel2
@onready var btn_back: Button = %BtnBack

func _ready() -> void:
	time_label.pivot_offset = time_label.size * 0.5
	circular_timer.pivot_offset = circular_timer.size * 0.5
	
	btn_start.button_down.connect(_on_start_button_down)
	btn_back.pressed.connect(_on_back_pressed)
	
	result_area.visible = false
	play_area.visible = true
	play_area.position.x = 0.0
	_setup_ready_state(1)

func _set_buttons_interactive(enabled: bool) -> void:
	btn_start.disabled = not enabled
	btn_start.mouse_filter = Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_IGNORE
	btn_back.disabled = not enabled
	btn_back.mouse_filter = Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_IGNORE

func _setup_ready_state(attempt_num: int) -> void:
	elapsed_sec = 0.0
	circular_timer.reset_ring()
	circular_timer.fill_color = Color(0.2, 0.85, 0.95, 1.0)
	time_label.text = "00:00"
	time_label.modulate = Color.WHITE
	
	if attempt_num == 1:
		current_state = State.READY_1
		attempt_badge.text = "1차 시도"
		btn_start.text = "시작"
	else:
		current_state = State.READY_2
		attempt_badge.text = "2차 시도"
		btn_start.text = "시작"
		
	btn_start.visible = true
	_set_buttons_interactive(true)

func _on_start_button_down() -> void:
	if current_state == State.READY_1:
		_begin_timer(State.RUNNING_1)
	elif current_state == State.RESULT_1:
		elapsed_sec = 0.0
		circular_timer.reset_ring()
		circular_timer.fill_color = Color(0.2, 0.85, 0.95, 1.0)
		time_label.text = "00:00"
		time_label.modulate = Color.WHITE
		attempt_badge.text = "2차 시도"
		_begin_timer(State.RUNNING_2)

func _begin_timer(next_running_state: State) -> void:
	# 타이머 작동 중에는 모든 버튼 입력 차단 및 숨김
	_set_buttons_interactive(false)
	btn_start.visible = false
	start_time_usec = Time.get_ticks_usec()
	current_state = next_running_state

func _input(event: InputEvent) -> void:
	if current_state != State.RUNNING_1 and current_state != State.RUNNING_2:
		return
		
	# 오직 화면 터치만 허용하고 입력 이벤트를 즉시 소모
	if event is InputEventScreenTouch and event.pressed and not event.is_echo():
		get_viewport().set_input_as_handled()
		if Time.get_ticks_usec() - start_time_usec < 50_000:
			return
		_stop_timer()

func _process(_delta: float) -> void:
	if current_state != State.RUNNING_1 and current_state != State.RUNNING_2:
		return
		
	elapsed_sec = (Time.get_ticks_usec() - start_time_usec) / 1_000_000.0
	
	# 20초 도달 시 클릭한 것과 동일하게 자동 정지
	if elapsed_sec >= MAX_TIME:
		elapsed_sec = MAX_TIME
		_stop_timer()
		return
	
	var is_hidden: bool = GameData.is_hard_mode and elapsed_sec >= HARD_HIDE_TIME
	circular_timer.set_time(elapsed_sec, is_hidden)
	
	if is_hidden:
		time_label.text = "??:??"
	else:
		time_label.text = _format_time(elapsed_sec)

func _stop_timer() -> void:
	elapsed_sec = (Time.get_ticks_usec() - start_time_usec) / 1_000_000.0
	if elapsed_sec >= MAX_TIME:
		elapsed_sec = MAX_TIME
	
	# GameConfig 보정 판정으로 당첨이면 기록 자체를 정확히 10.0초로 고정
	if GameConfig.is_win(elapsed_sec):
		elapsed_sec = TARGET_TIME
		
	var formatted := _format_time(elapsed_sec)
	circular_timer.set_time(elapsed_sec, false)
	time_label.text = formatted
	
	_play_stop_effect(elapsed_sec)
	
	if current_state == State.RUNNING_1:
		record_1 = elapsed_sec
		current_state = State.RESULT_1
		btn_start.text = "2차 시도"
		btn_start.visible = true
		
		# 방금 터치한 손가락이 바로 '2차 시도' 버튼을 누르지 않도록 0.2초 후 활성화
		await get_tree().create_timer(0.2).timeout
		if current_state == State.RESULT_1:
			_set_buttons_interactive(true)
		
	elif current_state == State.RUNNING_2:
		record_2 = elapsed_sec
		current_state = State.TRANSITION_OUT
		await get_tree().create_timer(0.85).timeout
		_slide_to_final_result()

func _play_stop_effect(stopped_sec: float) -> void:
	var is_win := _is_exact_win(stopped_sec)
	
	var highlight_color := Color(1.0, 0.85, 0.15) if is_win else Color(1.0, 0.45, 0.35)
	circular_timer.fill_color = highlight_color
	circular_timer.queue_redraw()
	time_label.modulate = highlight_color
	
	time_label.pivot_offset = time_label.size * 0.5
	circular_timer.pivot_offset = circular_timer.size * 0.5
	
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	time_label.scale = Vector2(1.35, 1.35)
	circular_timer.scale = Vector2(1.08, 1.08)
	tween.tween_property(time_label, "scale", Vector2.ONE, 0.25)
	tween.tween_property(circular_timer, "scale", Vector2.ONE, 0.25)

func _slide_to_final_result() -> void:
	current_state = State.FINAL_RESULT
	_set_buttons_interactive(true)
	
	result_label_1.text = _build_result_line(1, record_1)
	result_label_2.text = _build_result_line(2, record_2)
	
	var screen_w := size.x
	result_area.position.x = -screen_w
	result_area.visible = true
	
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(play_area, "position:x", screen_w, 0.45)
	tween.tween_property(result_area, "position:x", 0.0, 0.45)
	await tween.finished
	
	play_area.visible = false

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

# 부호(빠름/느림)와 초 단위 오차 구간에 따라 세분화된 멘트 반환
func _get_judgment_message(diff_cs: int) -> String:
	var abs_diff_cs: int = abs(diff_cs)
	
	if abs_diff_cs == 0:
		return MSG_WIN.pick_random()
	elif abs_diff_cs <= 2:       # 0.01 ~ 0.02초 차이
		return MSG_HAIRLINE.pick_random()
	elif abs_diff_cs <= 5:       # 0.03 ~ 0.05초 차이
		return MSG_NEAR_MISS.pick_random()
	elif abs_diff_cs <= 15:      # 0.06 ~ 0.15초 차이
		return MSG_CLOSE.pick_random()
	elif abs_diff_cs <= 35:      # 0.16 ~ 0.35초 차이
		return MSG_OFF_BEAT.pick_random()
	elif abs_diff_cs <= 70:      # 0.36 ~ 0.70초 차이
		return MSG_MID_FAIL.pick_random()
	elif abs_diff_cs <= 150:     # 약 1초 차이 (0.71 ~ 1.50초)
		return MSG_TOO_FAST.pick_random() if diff_cs < 0 else MSG_TOO_SLOW.pick_random()
	elif abs_diff_cs <= 250:     # 약 2초 차이 (1.51 ~ 2.50초)
		return MSG_DIFF_2S.pick_random()
	elif abs_diff_cs <= 350:     # 약 3초 차이 (2.51 ~ 3.50초)
		return MSG_DIFF_3S.pick_random()
	elif abs_diff_cs <= 450:     # 약 4초 차이 (3.51 ~ 4.50초)
		return MSG_DIFF_4S.pick_random()
	elif abs_diff_cs <= 550:     # 약 5초 차이 (4.51 ~ 5.50초)
		return MSG_DIFF_5S.pick_random()
	elif abs_diff_cs <= 650:     # 약 6초 차이 (5.51 ~ 6.50초)
		return MSG_DIFF_6S.pick_random()
	elif abs_diff_cs <= 750:     # 약 7초 차이 (6.51 ~ 7.50초)
		return MSG_DIFF_7S.pick_random()
	elif abs_diff_cs <= 850:     # 약 8초 차이 (7.51 ~ 8.50초)
		return MSG_DIFF_8S.pick_random()
	else:                        # 9초 이상 차이 (8.51초 이상)
		return MSG_DIFF_9S.pick_random()

func _format_time(sec_val: float) -> String:
	var total_cs: int = roundi(sec_val * 100.0)
	var s: int = total_cs / 100
	var cs: int = total_cs % 100
	return "%02d:%02d" % [s, cs]

func _on_back_pressed() -> void:
	SceneTransition.change_scene_to_file("res://com.ms.dd.sc.main/scene/mod_select.tscn")
