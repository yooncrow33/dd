extends Control

# 목표 시간 및 하드 모드 가림 시점
const TARGET_TIME: float = 10.00
const TARGET_CS: int = 1000         # 10.00초 = 1000 센티초 (10:00만 성공)
const HARD_HIDE_TIME: float = 7.00  # 하드 모드 시 숫자가 가려지는 시점

# 판정 구간별 랜덤 멘트 (추후 외부 데이터/리소스로 분리 가능)
const MSG_WIN: Array[String] = [
	"🎉 정확히 10:00! 상품 당첨!",
	"🎉 이걸하누 ㅋ 상품 당첨!",
	"🎉 어캐했냐? 상품 당첨!"
]

const MSG_NEAR_MISS: Array[String] = [
	"ㅋㅋㅋ 이걸 놓치네",
	"아 까비~ 손가락 쥐남?",
	"ㅋㅋ",
	"다 와서 미끄러지네 ㅋ"
]

const MSG_CLOSE: Array[String] = [
	"아쉽긴 한데 어림도 없죠 ㅋ",
	"감 다 죽었네 ㅋㅋ",
	"어설프게 아까워서 더 열받지요?",
	"뇌랑 손가락이랑 따로 노는 중 ㅋ"
]

const MSG_MID_FAIL: Array[String] = [
	"10초가 몇 초인지 까먹음?",
	"속으로 숫자 건너뛰면서 셌지 ㅋ",
	"눈 감고 찍어도 이거보단 잘 나오겠다"	
]

const MSG_FAR_FAIL: Array[String] = [
	"아깝지도 않네 ㅋ",
	"이걸 못 맞추네 ㅋㅋㅋ",
	"대충 누르고 딴짓했지?",
	"10초 맞추기라니까 혼자 뭐 함? ㅋ",
	"재능 없다 접어라 ㅋㅋ"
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
	# UI 중심점 설정 (이펙트 스케일 애니메이션용)
	time_label.pivot_offset = time_label.size * 0.5
	circular_timer.pivot_offset = circular_timer.size * 0.5
	
	# 버튼 시그널 연결 (button_down을 써야 누르는 즉시 반응)
	btn_start.button_down.connect(_on_start_button_down)
	btn_back.pressed.connect(_on_back_pressed)
	
	# 초기 상태 세팅
	result_area.visible = false
	play_area.visible = true
	play_area.position.x = 0.0
	_setup_ready_state(1)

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

func _on_start_button_down() -> void:
	if current_state == State.READY_1:
		_begin_timer(State.RUNNING_1)
	elif current_state == State.RESULT_1:
		# 1차 멈춘 상태 후 '2차 시도' 버튼을 누르면 즉시 2차 측정 시작
		elapsed_sec = 0.0
		circular_timer.reset_ring()
		circular_timer.fill_color = Color(0.2, 0.85, 0.95, 1.0)
		time_label.text = "00:00"
		time_label.modulate = Color.WHITE
		attempt_badge.text = "2차 시도"
		_begin_timer(State.RUNNING_2)

func _begin_timer(next_running_state: State) -> void:
	btn_start.visible = false
	start_time_usec = Time.get_ticks_usec()
	current_state = next_running_state

# 화면 어디든 손가락이 닿는 Raw 터치 이벤트 가로채기
func _input(event: InputEvent) -> void:
	if current_state != State.RUNNING_1 and current_state != State.RUNNING_2:
		return
		
	if event is InputEventScreenTouch and event.pressed and not event.is_echo():
		# 시작 터치와 겹치는 0.05초 이내 노이즈 방어
		if Time.get_ticks_usec() - start_time_usec < 50_000:
			return
			
		get_viewport().set_input_as_handled()
		_stop_timer()

func _process(_delta: float) -> void:
	if current_state != State.RUNNING_1 and current_state != State.RUNNING_2:
		return
		
	elapsed_sec = (Time.get_ticks_usec() - start_time_usec) / 1_000_000.0
	var is_hidden: bool = GameData.is_hard_mode and elapsed_sec >= HARD_HIDE_TIME
	
	circular_timer.set_time(elapsed_sec, is_hidden)
	
	if is_hidden:
		time_label.text = "??:??"
	else:
		time_label.text = _format_time(elapsed_sec)

func _stop_timer() -> void:
	# 멈춘 시점의 정확한 시간 고정
	elapsed_sec = (Time.get_ticks_usec() - start_time_usec) / 1_000_000.0
	var formatted := _format_time(elapsed_sec)
	
	# 하드 모드였더라도 멈춘 순간 실제 기록 공개
	circular_timer.set_time(elapsed_sec, false)
	time_label.text = formatted
	
	_play_stop_effect(elapsed_sec)
	
	if current_state == State.RUNNING_1:
		record_1 = elapsed_sec
		current_state = State.RESULT_1
		btn_start.text = "2차 시도"
		btn_start.visible = true
		
	elif current_state == State.RUNNING_2:
		record_2 = elapsed_sec
		current_state = State.TRANSITION_OUT
		# 2차 기록을 0.85초간 보여준 뒤 결과 슬라이드 실행
		await get_tree().create_timer(0.85).timeout
		_slide_to_final_result()

func _play_stop_effect(stopped_sec: float) -> void:
	var is_win := _is_exact_win(stopped_sec)
	
	# 정확히 10:00일 때만 황금색, 아니면 주황색 강조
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
	
	# 1차 / 2차 결과 텍스트 세팅 (상하 좌측 정렬 박스용)
	result_label_1.text = _build_result_line(1, record_1)
	result_label_2.text = _build_result_line(2, record_2)
	
	var screen_w := size.x
	result_area.position.x = -screen_w
	result_area.visible = true
	
	# 기존 요소는 오른쪽으로, 결과 박스는 왼쪽 밖에서 중앙으로 슬라이드
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(play_area, "position:x", screen_w, 0.45)
	tween.tween_property(result_area, "position:x", 0.0, 0.45)
	await tween.finished
	
	play_area.visible = false

func _build_result_line(attempt_num: int, rec: float) -> String:
	var rec_cs: int = int(rec * 100.0)
	var diff_cs: int = rec_cs - TARGET_CS
	var diff_sec: float = diff_cs / 100.0
	var sign_str := "+" if diff_cs > 0 else ""
	var status := _get_judgment_message(abs(diff_cs))
	
	return "%d차 시도   |   기록: %s   (오차 %s%.2f초)   -   %s" % [
		attempt_num,
		_format_time(rec),
		sign_str,
		diff_sec,
		status
	]

# 화면 표시(10:00)와 동일하게 센티초 단위로 정확히 일치할 때만 성공 판정
func _is_exact_win(sec_val: float) -> bool:
	return int(sec_val * 100.0) == TARGET_CS

# 오차(센티초 절대값) 구간에 따라 랜덤 멘트 반환
func _get_judgment_message(abs_diff_cs: int) -> String:
	if abs_diff_cs == 0:
		return MSG_WIN.pick_random()
	elif abs_diff_cs <= 10:      # 0.01초 ~ 0.10초 차이
		return MSG_NEAR_MISS.pick_random()
	elif abs_diff_cs <= 50:      # 0.11초 ~ 0.50초 차이
		return MSG_CLOSE.pick_random()
	elif abs_diff_cs < 100:      # 0.51초 ~ 0.99초 차이
		return MSG_MID_FAIL.pick_random()
	else:                        # 1.00초 이상 차이
		return MSG_FAR_FAIL.pick_random()

func _format_time(sec_val: float) -> String:
	var total_cs: int = int(sec_val * 100.0)
	var s: int = total_cs / 100
	var cs: int = total_cs % 100
	return "%02d:%02d" % [s, cs]

func _on_back_pressed() -> void:
	SceneTransition.change_scene_to_file("res://com.ms.dd.sc.main/scene/mod_select.tscn")
