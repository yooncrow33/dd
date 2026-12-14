extends Control

func _ready() -> void:
	$CenterContainer/VBoxContainer/BtnContent.pressed.connect(_on_content_pressed)
	$CenterContainer/VBoxContainer/BtnQuit.pressed.connect(_on_quit_pressed)
	$CenterContainer/VBoxContainer/BtnSettings.pressed.connect(_on_setting_pressed)

func _on_content_pressed() -> void:
	SceneTransition.change_scene_to_file("res://com.ms.dd.sc.main/scene/mod_select.tscn")

func _on_quit_pressed() -> void:
	get_tree().quit()

func _on_setting_pressed() -> void:
	SceneTransition.change_scene_to_file("res://com.ms.dd.sc.main/scene/setting_panel.tscn")
