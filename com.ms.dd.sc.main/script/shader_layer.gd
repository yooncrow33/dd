extends CanvasLayer

@onready var color_rect: ColorRect = $ColorRect

func set_crt_enabled(enabled: bool) -> void:
	color_rect.visible = enabled

func toggle_crt() -> void:
	color_rect.visible = not color_rect.visible
