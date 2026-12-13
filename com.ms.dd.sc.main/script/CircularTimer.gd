extends Control
class_name CircularTimer

@export var ring_radius: float = 170.0
@export var ring_width: float = 22.0
@export var bg_color: Color = Color(0.2, 0.22, 0.28, 0.6)
@export var fill_color: Color = Color(0.2, 0.85, 0.95, 1.0)

var elapsed_sec: float = 0.0
var hide_progress: bool = false # 하드 모드 마지막 3초 숨김용

func set_time(sec: float, is_hidden: bool = false) -> void:
	elapsed_sec = maxf(sec, 0.0)
	hide_progress = is_hidden
	queue_redraw()

func reset_ring() -> void:
	elapsed_sec = 0.0
	hide_progress = false
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	
	# 1. 배경 트랙 원
	draw_arc(center, ring_radius, 0.0, TAU, 96, bg_color, ring_width, true)
	
	if hide_progress or elapsed_sec <= 0.0:
		return
	
	var phase := int(floor(elapsed_sec)) % 2
	var frac := fmod(elapsed_sec, 1.0)
	var top_angle := -PI * 0.5 # 12시 방향 시작점
	
	if phase == 0:
		# 0~1초 구간: 12시 방향부터 시계방향으로 차오름
		var end_angle := top_angle + (frac * TAU)
		draw_arc(center, ring_radius, top_angle, end_angle, 96, fill_color, ring_width, true)
	else:
		# 1~2초 구간: 12시 방향부터 시계방향으로 비워짐
		var start_angle := top_angle + (frac * TAU)
		var end_angle := top_angle + TAU
		draw_arc(center, ring_radius, start_angle, end_angle, 96, fill_color, ring_width, true)
