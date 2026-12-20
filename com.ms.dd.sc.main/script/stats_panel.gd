extends Control

@onready var stats_label: Label = %StatsLabel
@onready var btn_back: Button = %BtnBack
@onready var btn_clear: Button = %BtnClear

const BACK_SCENE_PATH := "res://com.ms.dd.sc.main/scene/dev_menu.tscn"
const LINE_WIDTH := 42

func _ready() -> void:
	btn_back.pressed.connect(_on_back_pressed)
	btn_clear.pressed.connect(_on_clear_pressed)
	_refresh()

func _refresh() -> void:
	stats_label.text = _build_report(StatsStore.load_data())

func _build_report(d: Dictionary) -> String:
	var n: int = int(d["total_sessions"])
	if n == 0:
		return "=== STOPWATCH STATS ===\n\nNo records yet."

	var sep := "-".repeat(LINE_WIDTH)
	var lines: Array[String] = []

	lines.append("=== STOPWATCH STATS ===")
	lines.append(sep)
	lines.append(_row("PLAYS", "%d (N:%d / H:%d)" % [n, int(d["normal_sessions"]), int(d["hard_sessions"])]))
	lines.append(_row("WINS", "%d (%.1f%%)" % [int(d["win_sessions"]), (float(d["win_sessions"]) / n) * 100.0]))
	lines.append(_row("BEST ERROR", "%.2fs" % float(d["best_err"])))

	lines.append(sep)
	lines.append("[ AVG TIME / ERROR ]")
	lines.append(_row("TRY 1 AVG", "%.2fs (err %.2f)" % [float(d["sum_rec1"]) / n, float(d["sum_abs_err1"]) / n]))
	lines.append(_row("TRY 2 AVG", "%.2fs (err %.2f)" % [float(d["sum_rec2"]) / n, float(d["sum_abs_err2"]) / n]))

	lines.append(sep)
	lines.append("[ AVG WAIT TIME ]")
	lines.append(_row("ENTER -> TRY 1", "%.2fs" % (float(d["sum_enter_to_s1"]) / n)))
	lines.append(_row("TRY 1 -> TRY 2", "%.2fs" % (float(d["sum_s1_to_s2"]) / n)))
	lines.append(_row("TRY 2 -> RESULT", "%.2fs" % (float(d["sum_s2_to_result"]) / n)))

	lines.append(sep)
	lines.append("[ RECENT LOGS ]")
	lines.append("%s|%s|%s|%s|%s" % [
		_pad("NO", 4, true),
		_pad("M", 3, true),
		_pad("TRY1", 6, true),
		_pad("TRY2", 6, true),
		_pad("WAIT(1/2/R)", 15, true)
	])
	lines.append(sep)

	var recent: Array = d["recent"]
	for item in recent:
		var mark := "*" if bool(item.get("won", false)) else ""
		var waits := "%.1f/%.1f/%.1f" % [float(item["w1"]), float(item["w2"]), float(item["wr"])]
		lines.append("%s|%s|%s|%s|%s" % [
			_pad(str(item["no"]) + mark, 4, true),
			_pad(str(item["mode"]), 3, true),
			_pad("%.2f" % float(item["rec1"]), 6, true),
			_pad("%.2f" % float(item["rec2"]), 6, true),
			_pad(waits, 15, true)
		])

	return "\n".join(lines)

func _row(key: String, val: String, key_w: int = 16, val_w: int = 23) -> String:
	return "%s | %s" % [_pad(key, key_w, false), _pad(val, val_w, true)]

func _pad(text: String, target_w: int, align_right: bool) -> String:
	var diff := maxi(0, target_w - text.length())
	var spaces := " ".repeat(diff)
	return (spaces + text) if align_right else (text + spaces)

func _on_back_pressed() -> void:
	SceneTransition.change_scene_to_file(BACK_SCENE_PATH)


func _on_clear_pressed() -> void:
	StatsStore.clear_data()
	_refresh()
	
func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag or event is InputEventMouseMotion:
		print("drag: ", event)
