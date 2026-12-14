extends Node

const SAVE_PATH := "user://game_config.cfg"
const MIN_VAL: int = 0
const MAX_VAL: int = 100000      # 100,000 = 10.0000초 (1단위 = 0.0001초)
const TARGET_UNITS: int = 100000 # 목표 시간 10.0000초

# 노말 / 하드 보정값 (0 ~ 100,000)
var normal_tolerance: int = 100  # 기본값: ±0.0100초
var hard_tolerance: int = 200    # 기본값: ±0.0200초

func _ready() -> void:
	load_config()

# 현재 모드에 맞는 보정값 반환
func get_current_tolerance() -> int:
	return hard_tolerance if GameData.is_hard_mode else normal_tolerance

# 정답 판정 (elapsed_sec 기준)
func is_win(elapsed_sec: float) -> bool:
	var current_units: int = roundi(elapsed_sec * 10000.0)
	return abs(current_units - TARGET_UNITS) <= get_current_tolerance()

# 값 설정 및 자동 저장
func set_tolerances(normal_val: int, hard_val: int) -> void:
	normal_tolerance = clampi(normal_val, MIN_VAL, MAX_VAL)
	hard_tolerance = clampi(hard_val, MIN_VAL, MAX_VAL)
	save_config()

func save_config() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("tolerance", "normal", normal_tolerance)
	cfg.set_value("tolerance", "hard", hard_tolerance)
	cfg.save(SAVE_PATH)

func load_config() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		normal_tolerance = clampi(cfg.get_value("tolerance", "normal", 100), MIN_VAL, MAX_VAL)
		hard_tolerance = clampi(cfg.get_value("tolerance", "hard", 200), MIN_VAL, MAX_VAL)
