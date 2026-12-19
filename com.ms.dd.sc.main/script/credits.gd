extends Control

func _ready() -> void:
	$BtnBack.pressed.connect(_on_back_pressed)

func _on_back_pressed() -> void:
	SceneTransition.change_scene_to_file("res://com.ms.dd.sc.main/scene/dev_menu.tscn")
