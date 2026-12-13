extends Control

func _ready() -> void:
	$CenterContainer/VBoxContainer/HBoxContainer/BtnNormal.pressed.connect(_on_mode_selected.bind(false))
	$CenterContainer/VBoxContainer/HBoxContainer/BtnHard.pressed.connect(_on_mode_selected.bind(true))
	$CenterContainer/VBoxContainer/BtnDevBack.pressed.connect(_on_dev_back_pressed)

func _on_mode_selected(hard: bool) -> void:
	GameData.is_hard_mode = hard
	SceneTransition.change_scene_to_file("res://com.ms.dd.sc.main/scene/timer_game.tscn")

func _on_dev_back_pressed() -> void:
	SceneTransition.change_scene_to_file("res://com.ms.dd.sc.main/scene/dev_menu.tscn")
