extends Control

@onready var normal_preview: Label = %NormalPreviewLabel
@onready var input_normal: LineEdit = %InputNormal

@onready var hard_preview: Label = %HardPreviewLabel
@onready var input_hard: LineEdit = %InputHard

@onready var btn_save: Button = %BtnSave
@onready var btn_cancel: Button = %BtnCancel
@onready var btn_shader_toggle: Button = %BtnShaderTg

var temp_normal: int = 0
var temp_hard: int = 0

func _ready() -> void:
	# 모바일 숫자 전용 키패드 강제 지정 (기호/문자 방지)
	input_normal.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	input_hard.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	input_normal.max_length = 6 # 최대 100000 (6자리)
	input_hard.max_length = 6
	
	# 입력 중 필터링 및 포커스 해제 시 값 보정
	input_normal.text_changed.connect(_on_normal_text_changed)
	input_normal.focus_exited.connect(_sync_normal_ui)
	
	input_hard.text_changed.connect(_on_hard_text_changed)
	input_hard.focus_exited.connect(_sync_hard_ui)
	
	# 증감 버튼 연결
	%BtnNormalSub100.pressed.connect(func(): _change_normal(-100))
	%BtnNormalSub10.pressed.connect(func(): _change_normal(-10))
	%BtnNormalAdd10.pressed.connect(func(): _change_normal(10))
	%BtnNormalAdd100.pressed.connect(func(): _change_normal(100))
	
	%BtnHardSub100.pressed.connect(func(): _change_hard(-100))
	%BtnHardSub10.pressed.connect(func(): _change_hard(-10))
	%BtnHardAdd10.pressed.connect(func(): _change_hard(10))
	%BtnHardAdd100.pressed.connect(func(): _change_hard(100))
	
	btn_shader_toggle.pressed.connect(_on_shader_toggle_pressed)
	btn_save.pressed.connect(_on_save_pressed)
	btn_cancel.pressed.connect(_on_cancel_pressed)
	
	open_settings()	

# 창을 열 때 호출
func open_settings() -> void:
	temp_normal = GameConfig.normal_tolerance
	temp_hard = GameConfig.hard_tolerance
	_sync_normal_ui()
	_sync_hard_ui()
	visible = true

# --- 노말 모드 입력 처리 ---
func _on_normal_text_changed(new_text: String) -> void:
	var clean_val := _sanitize_int(new_text)
	temp_normal = clampi(clean_val, GameConfig.MIN_VAL, GameConfig.MAX_VAL)
	_update_preview(normal_preview, "노말 보정", temp_normal)

func _change_normal(delta: int) -> void:
	temp_normal = clampi(temp_normal + delta, GameConfig.MIN_VAL, GameConfig.MAX_VAL)
	_sync_normal_ui()

func _sync_normal_ui() -> void:
	input_normal.text = str(temp_normal)
	_update_preview(normal_preview, "노말 보정", temp_normal)

# --- 하드 모드 입력 처리 ---
func _on_hard_text_changed(new_text: String) -> void:
	var clean_val := _sanitize_int(new_text)
	temp_hard = clampi(clean_val, GameConfig.MIN_VAL, GameConfig.MAX_VAL)
	_update_preview(hard_preview, "하드 보정", temp_hard)

func _change_hard(delta: int) -> void:
	temp_hard = clampi(temp_hard + delta, GameConfig.MIN_VAL, GameConfig.MAX_VAL)
	_sync_hard_ui()

func _sync_hard_ui() -> void:
	input_hard.text = str(temp_hard)
	_update_preview(hard_preview, "하드 보정", temp_hard)

# --- 공통 유틸 ---
func _sanitize_int(raw: String) -> int:
	# 숫자 이외 문자 제거
	var digits := ""
	for ch in raw:
		if ch >= "0" and ch <= "9":
			digits += ch
	return int(digits) if digits != "" else 0

func _update_preview(label: Label, title: String, val: int) -> void:
	var tol_sec: float = val / 10000.0
	var min_sec: float = maxf(0.0, 10.0 - tol_sec)
	var max_sec: float = 10.0 + tol_sec
	label.text = "%s: %d  (±%.4f초 | %.4f ~ %.4f초)" % [title, val, tol_sec, min_sec, max_sec]

func _on_save_pressed() -> void:
	GameConfig.set_tolerances(temp_normal, temp_hard)
	exit()
	
func _on_cancel_pressed() -> void:
	exit()
	
func _on_shader_toggle_pressed() -> void:
	ShaderLayer.toggle_crt()
	
func exit() -> void:
	SceneTransition.change_scene_to_file("res://com.ms.dd.sc.main/scene/dev_menu.tscn")
