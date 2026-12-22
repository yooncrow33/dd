extends Control

@onready var btn_refresh: Button = %BtnRefresh
@onready var btn_close: Button = %BtnClose
@onready var status_label: Label = %StatusLabel
@onready var item_list_vbox: VBoxContainer = %ItemListVBox
@onready var btn_reset_all: Button = %BtnResetAll

var _busy: bool = false

func _ready() -> void:
	btn_refresh.pressed.connect(_on_refresh_pressed)
	btn_close.pressed.connect(_on_close_pressed)
	btn_reset_all.pressed.connect(_on_reset_all_pressed)

	if not RankingNet.prizes_updated.is_connected(_rebuild_list):
		RankingNet.prizes_updated.connect(_rebuild_list)
	if not RankingNet.client_request_finished.is_connected(_on_net_response):
		RankingNet.client_request_finished.connect(_on_net_response)

	_rebuild_list()
	_on_refresh_pressed()

func _exit_tree() -> void:
	if RankingNet.prizes_updated.is_connected(_rebuild_list):
		RankingNet.prizes_updated.disconnect(_rebuild_list)
	if RankingNet.client_request_finished.is_connected(_on_net_response):
		RankingNet.client_request_finished.disconnect(_on_net_response)

func _rebuild_list() -> void:
	for child in item_list_vbox.get_children():
		child.queue_free()

	for pid in RankingNet.PRIZE_CATALOG.keys():
		var info := RankingNet.get_prize_info(pid)
		var qty := RankingNet.get_prize_qty(pid)
		var max_qty := int(info.get("max_qty", 1))

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		row.custom_minimum_size = Vector2(0, 60)

		var name_lbl := Label.new()
		name_lbl.text = "%s (%s)" % [str(info.get("name", pid)), str(info.get("desc", ""))]
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.add_theme_font_size_override("font_size", 24)
		row.add_child(name_lbl)

		var btn_minus := Button.new()
		btn_minus.text = "-1"
		btn_minus.custom_minimum_size = Vector2(72, 48)
		btn_minus.disabled = _busy or qty <= 0
		btn_minus.pressed.connect(_on_adjust_pressed.bind(pid, qty - 1))
		row.add_child(btn_minus)

		var qty_lbl := Label.new()
		qty_lbl.text = "%d / %d" % [qty, max_qty]
		qty_lbl.custom_minimum_size = Vector2(100, 0)
		qty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		qty_lbl.add_theme_font_size_override("font_size", 24)
		qty_lbl.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45) if qty <= 0 else Color.WHITE)
		row.add_child(qty_lbl)

		var btn_plus := Button.new()
		btn_plus.text = "+1"
		btn_plus.custom_minimum_size = Vector2(72, 48)
		btn_plus.disabled = _busy or qty >= max_qty
		btn_plus.pressed.connect(_on_adjust_pressed.bind(pid, qty + 1))
		row.add_child(btn_plus)

		item_list_vbox.add_child(row)

	status_label.text = "모드: %s | 동기화 완료" % ("호스트(직접)" if RankingNet.is_hosting else "클라이언트(%s)" % RankingNet.host_ip)

func _on_refresh_pressed() -> void:
	if _busy:
		return
	_busy = true
	status_label.text = "호스트에서 상품 수량 불러오는 중..."
	_rebuild_list()
	RankingNet.request_prize_sync()

func _on_adjust_pressed(prize_id: String, new_qty: int) -> void:
	if _busy:
		return
	_busy = true
	status_label.text = "수량 변경 중..."
	_rebuild_list()
	RankingNet.request_admin_set_prize(prize_id, new_qty)

func _on_reset_all_pressed() -> void:
	if _busy:
		return
	_busy = true
	status_label.text = "모든 상품 수량 초기화 중..."
	_rebuild_list()
	RankingNet.request_admin_reset_prizes()

func _on_net_response(ok: bool, result: Dictionary) -> void:
	var cmd := str(result.get("cmd", ""))
	if cmd not in ["prize_sync", "admin_set_prize", "admin_reset_prizes"]:
		return
	_busy = false
	_rebuild_list()
	if not ok:
		status_label.text = "오류: %s" % str(result.get("msg", "호스트 연결 확인 필요"))

func _on_close_pressed() -> void:
	SceneTransition.change_scene_to_file("res://com.ms.dd.sc.main/scene/mod_select.tscn")
