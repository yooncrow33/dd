extends Control
class_name CircularTimer

@export var ring_radius: float = 170.0
@export var ring_width: float = 22.0
@export var bg_color: Color = Color(0.2, 0.22, 0.28, 0.6)

# 색상 단계: 일반(청록) -> 중간 경고(주황) -> 위험 그라데이션(적색)
@export var fill_color: Color = Color(0.2, 0.85, 0.95, 1.0)
@export var mid_warn_color: Color = Color(1.0, 0.58, 0.1, 1.0)
@export var danger_grad_start: Color = Color(1.0, 0.22, 0.08, 1.0)
@export var danger_grad_end: Color = Color(0.88, 0.02, 0.14, 1.0)

# 색상이 서서히 붉어지는 구간 (초 단위) - 6.5초에 걸쳐 점진적 변화
@export var color_shift_start: float = 2.0
@export var color_shift_end: float = 8.5

# 리퀴드 글래스 배경 설정
@export var enable_liquid_bg: bool = true
@export var liquid_padding: float = 14.0 # 링 바깥쪽보다 얼마나 더 크게 만들지(px)
@export var liquid_blur: float = 1.6
@export var liquid_refract: float = 0.026
@export var liquid_wobble_speed: float = 1.5
@export var liquid_wobble_amount: float = 0.004
@export var liquid_tint: Color = Color(0.14, 0.2, 0.28, 0.28)

var elapsed_sec: float = 0.0
var hide_progress: bool = false # 하드 모드 마지막 3초 숨김용

# 이펙트 상태 변수
var _start_t: float = 1.0
var _stop_t: float = 1.0
var _click_pos: Vector2 = Vector2.ZERO
var _has_click_pos: bool = false
var _sparks: Array[Dictionary] = []

# 내부 리퀴드 배경 노드
var _liquid_rect: ColorRect
var _liquid_mat: ShaderMaterial

const START_DURATION := 0.65
const STOP_DURATION := 0.60

const LIQUID_SHADER_CODE := """
shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float blur_amount : hint_range(0.0, 4.0) = 1.6;
uniform float refract_strength : hint_range(0.0, 0.08) = 0.026;
uniform float wobble_speed : hint_range(0.0, 5.0) = 1.5;
uniform float wobble_amount : hint_range(0.0, 0.02) = 0.004;
uniform vec4 tint_color : source_color = vec4(0.14, 0.2, 0.28, 0.28);

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float dist = length(centered);

	float alpha = 1.0 - smoothstep(0.49, 0.50, dist);
	if (alpha <= 0.0) {
		discard;
	}

	vec2 dir = (dist > 0.0001) ? normalize(centered) : vec2(0.0);
	float wave = sin(centered.x * 18.0 + TIME * wobble_speed)
	           * cos(centered.y * 18.0 - TIME * wobble_speed * 0.8);
	float edge_factor = pow(dist * 2.0, 2.0);
	vec2 offset = dir * (edge_factor * refract_strength + wave * wobble_amount);

	float r = textureLod(screen_texture, SCREEN_UV - offset * 1.1, blur_amount).r;
	float g = textureLod(screen_texture, SCREEN_UV - offset,       blur_amount).g;
	float b = textureLod(screen_texture, SCREEN_UV - offset * 0.9, blur_amount).b;
	vec3 col = mix(vec3(r, g, b), tint_color.rgb, tint_color.a);

	float rim = smoothstep(0.41, 0.49, dist) * 0.22;
	float spec = smoothstep(0.55, 0.0, length(UV - vec2(0.32, 0.28))) * 0.12;
	col += vec3(rim + spec);

	COLOR = vec4(col, alpha);
}
"""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_setup_liquid_bg()
	set_process(false)

func _setup_liquid_bg() -> void:
	if _liquid_rect != null:
		return
	
	var shader := Shader.new()
	shader.code = LIQUID_SHADER_CODE
	
	_liquid_mat = ShaderMaterial.new()
	_liquid_mat.shader = shader
	_liquid_mat.set_shader_parameter("blur_amount", liquid_blur)
	_liquid_mat.set_shader_parameter("refract_strength", liquid_refract)
	_liquid_mat.set_shader_parameter("wobble_speed", liquid_wobble_speed)
	_liquid_mat.set_shader_parameter("wobble_amount", liquid_wobble_amount)
	_liquid_mat.set_shader_parameter("tint_color", liquid_tint)
	
	_liquid_rect = ColorRect.new()
	_liquid_rect.name = "LiquidGlassBG"
	_liquid_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_liquid_rect.show_behind_parent = true
	_liquid_rect.material = _liquid_mat
	_liquid_rect.visible = enable_liquid_bg
	add_child(_liquid_rect)
	
	_update_liquid_rect(ring_radius, ring_width)

func _update_liquid_rect(current_radius: float, current_width: float) -> void:
	if _liquid_rect == null:
		return
	_liquid_rect.visible = enable_liquid_bg
	if not enable_liquid_bg:
		return
	
	var outer_r := current_radius + (current_width * 0.5) + liquid_padding
	var diameter := outer_r * 2.0
	var center := size * 0.5
	
	_liquid_rect.size = Vector2(diameter, diameter)
	_liquid_rect.position = center - Vector2(outer_r, outer_r)

func set_time(sec: float, is_hidden: bool = false) -> void:
	elapsed_sec = maxf(sec, 0.0)
	hide_progress = is_hidden
	queue_redraw()

func reset_ring() -> void:
	elapsed_sec = 0.0
	hide_progress = false
	_start_t = 1.0
	_stop_t = 1.0
	_has_click_pos = false
	_sparks.clear()
	set_process(false)
	queue_redraw()

## 타이머 시작 시 호출
func play_start_effect() -> void:
	_start_t = 0.0
	_spawn_ring_sparks(16, fill_color, 260.0)
	set_process(true)
	queue_redraw()

## 타이머 정지 / 판정 클릭 시 호출
func play_stop_effect(pos: Vector2 = Vector2(-1, -1)) -> void:
	_stop_t = 0.0
	if pos.x >= 0.0:
		_click_pos = pos
		_has_click_pos = true
	else:
		_click_pos = size * 0.5
		_has_click_pos = false
	
	var current_col := _get_current_base_color()
	_spawn_ring_sparks(20, current_col.lerp(Color.WHITE, 0.45), 320.0)
	set_process(true)
	queue_redraw()

## 기존 함수명 호환용
func play_click_effect(pos: Vector2 = Vector2(-1, -1)) -> void:
	play_stop_effect(pos)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		play_stop_effect(event.position)

func _process(delta: float) -> void:
	var active := false
	
	if _start_t < 1.0:
		_start_t = minf(_start_t + delta / START_DURATION, 1.0)
		active = true
	
	if _stop_t < 1.0:
		_stop_t = minf(_stop_t + delta / STOP_DURATION, 1.0)
		active = true
	
	for i in range(_sparks.size() - 1, -1, -1):
		var s := _sparks[i]
		s["t"] += delta / s["dur"]
		if s["t"] >= 1.0:
			_sparks.remove_at(i)
		else:
			s["pos"] += s["vel"] * delta
			s["vel"] *= pow(0.08, delta) # 강한 감속
			active = true
	
	if not active:
		set_process(false)
	queue_redraw()

func _spawn_ring_sparks(count: int, col: Color, speed: float) -> void:
	var center := size * 0.5
	for i in range(count):
		var angle := (TAU / float(count)) * float(i) + randf_range(-0.12, 0.12)
		var dir := Vector2(cos(angle), sin(angle))
		_sparks.append({
			"pos": center + dir * ring_radius,
			"vel": dir * randf_range(speed * 0.65, speed * 1.25),
			"dir": dir,
			"len": randf_range(12.0, 26.0),
			"col": col,
			"t": 0.0,
			"dur": randf_range(0.35, 0.55)
		})

func _get_heat_ratio() -> float:
	return clampf((elapsed_sec - color_shift_start) / maxf(color_shift_end - color_shift_start, 0.01), 0.0, 1.0)

func _get_current_base_color() -> Color:
	var heat := _get_heat_ratio()
	if heat < 0.5:
		return fill_color.lerp(mid_warn_color, heat * 2.0)
	return mid_warn_color.lerp(danger_grad_start, (heat - 0.5) * 2.0)

func _draw() -> void:
	var center := size * 0.5
	
	# 시작 이펙트: 바깥에서 안쪽으로 강하게 조여들며 탄성 안착
	var start_ease := 1.0 - pow(1.0 - _start_t, 3.0)
	var start_radius_offset := (1.0 - start_ease) * 42.0 if _start_t < 1.0 else 0.0
	var start_flash := (1.0 - _start_t) if _start_t < 1.0 else 0.0
	
	# 정지 이펙트: 순간 팽창 후 묵직하게 복귀 (펀치감)
	var stop_punch := sin(minf(_stop_t * 2.2, 1.0) * PI) * (1.0 - _stop_t) if _stop_t < 1.0 else 0.0
	var stop_flash := pow(1.0 - _stop_t, 2.0) if _stop_t < 1.0 else 0.0
	
	var current_radius := ring_radius + start_radius_offset + (stop_punch * 22.0)
	var current_width := ring_width + (start_flash * 10.0) + (stop_punch * 16.0)
	
	# 0. 리퀴드 글래스 배경 크기/위치 동기화
	_update_liquid_rect(current_radius, current_width)
	
	# 1. 배경 트랙 원
	draw_arc(center, current_radius, 0.0, TAU, 96, bg_color, current_width, true)
	
	# 2. 진행 게이지 계산
	var phase := int(floor(elapsed_sec)) % 2
	var frac := fmod(elapsed_sec, 1.0)
	var top_angle := -PI * 0.5
	var start_angle := top_angle
	var end_angle := top_angle
	
	if phase == 0:
		end_angle = top_angle + (frac * TAU)
	else:
		start_angle = top_angle + (frac * TAU)
		end_angle = top_angle + TAU
	
	var heat := _get_heat_ratio()
	var flash_boost := maxf(start_flash * 0.5, stop_flash * 0.75)
	
	# 3. 진행 아크 렌더링 (노말 모드일 때만)
	if not hide_progress and elapsed_sec > 0.0:
		# 정지 순간 외곽 글로우 아우라
		if stop_flash > 0.01:
			var glow_col := _get_current_base_color().lerp(Color.WHITE, 0.5)
			glow_col.a = stop_flash * 0.45
			_draw_gradient_arc(center, current_radius, start_angle, end_angle, 96, current_width + 24.0, heat, 0.0, glow_col)
		
		# 메인 진행 링
		_draw_gradient_arc(center, current_radius, start_angle, end_angle, 96, current_width, heat, flash_boost, Color.TRANSPARENT)
		
		# 정지 이펙트: 현재 게이지 모양 그대로 바깥으로 퍼지는 잔상(Ghost) 아크
		if _stop_t < 1.0:
			var ghost_ease := 1.0 - pow(1.0 - _stop_t, 3.0)
			var ghost_radius := ring_radius + (ghost_ease * 55.0)
			var ghost_col := _get_current_base_color().lerp(Color.WHITE, 0.4)
			ghost_col.a = (1.0 - _stop_t) * 0.75
			_draw_gradient_arc(center, ghost_radius, start_angle, end_angle, 96, lerpf(ring_width, 3.0, ghost_ease), heat, 0.0, ghost_col)
	
	# 4. 시작 이펙트: 2중 충격파 파동
	if _start_t < 1.0:
		var e1 := 1.0 - pow(1.0 - _start_t, 3.0)
		var wave1_col := Color(fill_color.r, fill_color.g, fill_color.b, (1.0 - _start_t) * 0.9)
		draw_arc(center, ring_radius + e1 * 95.0, 0.0, TAU, 96, wave1_col, lerpf(14.0, 1.5, e1), true)
		
		var t2 := clampf((_start_t - 0.12) / 0.88, 0.0, 1.0)
		if t2 > 0.0:
			var e2 := 1.0 - pow(1.0 - t2, 2.5)
			var wave2_col := Color(1.0, 1.0, 1.0, (1.0 - t2) * 0.65)
			draw_arc(center, ring_radius + e2 * 60.0, 0.0, TAU, 96, wave2_col, lerpf(6.0, 1.0, e2), true)
	
	# 5. 정지 이펙트: 전체 링 충격파 + 클릭 지점 이중 리플
	if _stop_t < 1.0:
		var se := 1.0 - pow(1.0 - _stop_t, 3.0)
		var ring_wave_col := _get_current_base_color().lerp(Color.WHITE, 0.6)
		ring_wave_col.a = (1.0 - _stop_t) * 0.85
		draw_arc(center, ring_radius + se * 85.0, 0.0, TAU, 96, ring_wave_col, lerpf(12.0, 1.0, se), true)
		
		if _has_click_pos:
			var r1 := lerpf(10.0, 110.0, se)
			draw_arc(_click_pos, r1, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, (1.0 - _stop_t) * 0.9), lerpf(8.0, 1.0, se), true)
			var r2 := lerpf(4.0, 65.0, se)
			draw_arc(_click_pos, r2, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, (1.0 - _stop_t) * 0.55), lerpf(4.0, 1.0, se), true)
	
	# 6. 방사형 스파크 파티클
	for s in _sparks:
		var st: float = s["t"]
		var alpha := (1.0 - st) * 0.95
		var c: Color = s["col"]
		c.a = alpha
		var p1: Vector2 = s["pos"]
		var p2: Vector2 = p1 + s["dir"] * (s["len"] * (1.0 - st * 0.6))
		draw_line(p1, p2, c, lerpf(4.5, 1.0, st), true)

func _draw_gradient_arc(
	center: Vector2,
	radius: float,
	start_angle: float,
	end_angle: float,
	steps: int,
	width: float,
	heat: float,
	flash_boost: float,
	override_color: Color
) -> void:
	var arc_span := end_angle - start_angle
	if absf(arc_span) < 0.001:
		return
	
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var angle := start_angle + (arc_span * t)
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
		
		if override_color.a > 0.0:
			colors.append(override_color)
			continue
		
		# 3단계 색상 보간: 청록(0.0) -> 주황(0.5) -> 붉은 그라데이션(1.0)
		var red_grad_col := danger_grad_start.lerp(danger_grad_end, t)
		var final_col: Color
		if heat < 0.5:
			final_col = fill_color.lerp(mid_warn_color, heat * 2.0)
		else:
			final_col = mid_warn_color.lerp(red_grad_col, (heat - 0.5) * 2.0)
		
		if flash_boost > 0.0:
			final_col = final_col.lerp(Color.WHITE, flash_boost)
		
		colors.append(final_col)
	
	draw_polyline_colors(points, colors, width, true)

## 구간별 차등 정지 이펙트 (성공: 팽창+스파크 / 실패: 수축)
func play_tier_stop_effect(pos: Vector2, is_win: bool, spawn_sparks: bool, scale_factor: float) -> void:
	_stop_t = 0.0
	if pos.x >= 0.0:
		_click_pos = pos
		_has_click_pos = true
	else:
		_click_pos = size * 0.5
		_has_click_pos = false
	
	if spawn_sparks:
		var spark_count := 32 if is_win else 16
		var spark_speed := 420.0 if is_win else 280.0
		_spawn_ring_sparks(spark_count, fill_color.lerp(Color.WHITE, 0.45), spark_speed)
	else:
		_sparks.clear()
	
	set_process(true)
	queue_redraw()
