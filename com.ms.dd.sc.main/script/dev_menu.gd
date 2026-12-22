extends Control

func _ready() -> void:
	$CenterContainer/VBoxContainer/BtnContent.pressed.connect(_on_content_pressed)
	$CenterContainer/VBoxContainer/BtnQuit.pressed.connect(_on_quit_pressed)
	$CenterContainer/VBoxContainer/BtnSettings.pressed.connect(_on_setting_pressed)
	$CenterContainer/VBoxContainer/BtnCredits.pressed.connect(_on_credits_pressed)
	$CenterContainer/VBoxContainer/BtnStats.pressed.connect(_on_stats_pressed)
	$CenterContainer/VBoxContainer/BtnHost.pressed.connect(_on_host_pressed)
	$CenterContainer/VBoxContainer/BtnPr.pressed.connect(_on_pr_pressed)
	
	
func _on_content_pressed() -> void:
	SceneTransition.change_scene_to_file("res://com.ms.dd.sc.main/scene/mod_select.tscn")

func _on_quit_pressed() -> void:
	get_tree().quit()

func _on_setting_pressed() -> void:
	SceneTransition.change_scene_to_file("res://com.ms.dd.sc.main/scene/setting_panel.tscn")

func _on_credits_pressed() -> void:
	SceneTransition.change_scene_to_file("res://com.ms.dd.sc.main/scene/credits.tscn")

func _on_stats_pressed() -> void:
	SceneTransition.change_scene_to_file("res://com.ms.dd.sc.main/scene/stats_panel.tscn")

func _on_host_pressed() -> void:
	SceneTransition.change_scene_to_file("res://com.ms.dd.sc.main/scene/host_board.tscn")

func _on_pr_pressed() -> void:
	SceneTransition.change_scene_to_file("res://com.ms.dd.sc.main/scene/prize_admin.tscn")
