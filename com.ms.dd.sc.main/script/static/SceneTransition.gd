extends CanvasLayer

# ==========================================
# 1. 튜닝용 상수 (이 값들만 바꾸면 나머지는 자동 계산됨)
# ==========================================
const COVER_DURATION: float = 0.4      # 화면을 덮는 기본 시간(초)
const REVEAL_DURATION: float = 0.4     # 화면이 걷히는 기본 시간(초)
const SPEED_SCALE: float = 1.0         # 전체 속도 배율 (2.0 = 2배 빠름, 0.5 = 2배 느림)
const SLANT_RATIO: float = 0.25        # 평행사변형 기울기 비율 (0.0 = 직사각형, 클수록 왼쪽 위가 더 뾰족함)
const CURTAIN_COLOR: Color = Color.BLACK

# ==========================================
# 2. 상수와 현재 해상도에 반응하는 자동 계산 Getter
# ==========================================
var screen_size: Vector2:
	get:
		return get_viewport().get_visible_rect().size

var slant_width: float:
	get:
		return screen_size.y * SLANT_RATIO

var actual_cover_duration: float:
	get:
		return COVER_DURATION / maxf(SPEED_SCALE, 0.01)

var actual_reveal_duration: float:
	get:
		return REVEAL_DURATION / maxf(SPEED_SCALE, 0.01)

var start_x: float:
	get:
		return screen_size.x

var covered_x: float:
	get:
		return -slant_width

var end_x: float:
	get:
		return -(screen_size.x + slant_width * 2.0 + 10.0) # 여유분 10px 추가

var parallelogram_points: PackedVector2Array:
	get:
		var w := screen_size.x
		var h := screen_size.y
		var s := slant_width
		return PackedVector2Array([
			Vector2(0.0, 0.0),          # 왼쪽 위 (가장 먼저 진입)
			Vector2(w + s, 0.0),        # 오른쪽 위
			Vector2(w + s * 2.0, h),    # 오른쪽 아래 (가장 마지막에 퇴장)
			Vector2(s, h)               # 왼쪽 아래
		])

# ==========================================
# 3. 실행 로직 (동시성 잠금 포함)
# ==========================================
var curtain: Polygon2D
var _tween: Tween
var _is_transitioning: bool = false
signal _transition_finished

func _ready() -> void:
	layer = 100
	
	for child in get_children():
		if child is CanvasItem:
			child.visible = false
			
	curtain = Polygon2D.new()
	curtain.color = CURTAIN_COLOR
	curtain.visible = false
	add_child(curtain)

func change_scene_to_file(target_path: String) -> void:
	# 이미 전환 애니메이션이 진행 중이면 완전히 끝날 때까지 대기
	if _is_transitioning:
		await _transition_finished
		
	_is_transitioning = true
	await _cover_screen()
	get_tree().change_scene_to_file(target_path)
	await get_tree().process_frame # 새 씬이 트리에 안정적으로 올라올 때까지 1프레임 대기
	await _reveal_screen()
	_is_transitioning = false
	_transition_finished.emit()

func change_scene_to_packed(packed_scene: PackedScene) -> void:
	# 이미 전환 애니메이션이 진행 중이면 완전히 끝날 때까지 대기
	if _is_transitioning:
		await _transition_finished
		
	_is_transitioning = true
	await _cover_screen()
	get_tree().change_scene_to_packed(packed_scene)
	await get_tree().process_frame
	await _reveal_screen()
	_is_transitioning = false
	_transition_finished.emit()

func _cover_screen() -> void:
	if _tween and _tween.is_running():
		_tween.kill()
		
	curtain.polygon = parallelogram_points
	curtain.position = Vector2(start_x, 0.0)
	curtain.visible = true
	
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(curtain, "position:x", covered_x, actual_cover_duration)
	await _tween.finished

func _reveal_screen() -> void:
	if _tween and _tween.is_running():
		_tween.kill()
		
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(curtain, "position:x", end_x, actual_reveal_duration)
	await _tween.finished
	
	curtain.visible = false 
