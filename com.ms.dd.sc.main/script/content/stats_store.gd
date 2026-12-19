class_name StatsStore
extends RefCounted

const SAVE_PATH := "user://stopwatch_stats.json"
const MAX_RECENT_LOGS := 50 # 파일 비대화 방지용 최근 기록 보관 수

static func _default_data() -> Dictionary:
	return {
		"total_sessions": 0,
		"win_sessions": 0,          # 1차 또는 2차 중 하나라도 10:00 성공
		"hard_sessions": 0,
		"normal_sessions": 0,
		"sum_enter_to_s1": 0.0,     # 씬 진입 -> 1차 시작 대기
		"sum_s1_to_s2": 0.0,        # 1차 종료 -> 2차 시작 대기
		"sum_s2_to_result": 0.0,    # 2차 종료 -> 결과 화면 진입 대기
		"sum_rec1": 0.0,            # 1차 기록 합
		"sum_rec2": 0.0,            # 2차 기록 합
		"sum_abs_err1": 0.0,        # 1차 절대 오차 합 (실력 지표)
		"sum_abs_err2": 0.0,        # 2차 절대 오차 합
		"best_err": -1.0,           # 역대 최소 오차(초)
		"recent": []                # 최근 세션 요약 로그
	}

static func load_data() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return _default_data()
	
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_warning("통계 파일 읽기 실패: %s" % FileAccess.get_open_error())
		return _default_data()
	
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	
	if typeof(parsed) != TYPE_DICTIONARY:
		return _default_data()
	
	# 구버전 파일 호환용 기본 키 병합
	var data := _default_data()
	for k in data.keys():
		if parsed.has(k):
			data[k] = parsed[k]
	return data

static func record_session(session: Dictionary) -> void:
	var data := load_data()
	var n: int = int(data["total_sessions"]) + 1
	data["total_sessions"] = n
	
	var is_hard: bool = bool(session.get("is_hard", false))
	if is_hard:
		data["hard_sessions"] = int(data["hard_sessions"]) + 1
	else:
		data["normal_sessions"] = int(data["normal_sessions"]) + 1
	
	var rec1: float = float(session.get("rec1", 0.0))
	var rec2: float = float(session.get("rec2", 0.0))
	var target: float = float(session.get("target", 10.0))
	var err1: float = absf(rec1 - target)
	var err2: float = absf(rec2 - target)
	
	if bool(session.get("won", false)):
		data["win_sessions"] = int(data["win_sessions"]) + 1
	
	data["sum_enter_to_s1"] = float(data["sum_enter_to_s1"]) + float(session.get("enter_to_s1", 0.0))
	data["sum_s1_to_s2"] = float(data["sum_s1_to_s2"]) + float(session.get("s1_to_s2", 0.0))
	data["sum_s2_to_result"] = float(data["sum_s2_to_result"]) + float(session.get("s2_to_result", 0.0))
	data["sum_rec1"] = float(data["sum_rec1"]) + rec1
	data["sum_rec2"] = float(data["sum_rec2"]) + rec2
	data["sum_abs_err1"] = float(data["sum_abs_err1"]) + err1
	data["sum_abs_err2"] = float(data["sum_abs_err2"]) + err2
	
	var min_err: float = minf(err1, err2)
	var prev_best: float = float(data["best_err"])
	if prev_best < 0.0 or min_err < prev_best:
		data["best_err"] = min_err
	
	var recent: Array = data["recent"]
	recent.push_front({
		"no": n,
		"mode": "H" if is_hard else "N",
		"rec1": rec1,
		"rec2": rec2,
		"w1": float(session.get("enter_to_s1", 0.0)),
		"w2": float(session.get("s1_to_s2", 0.0)),
		"wr": float(session.get("s2_to_result", 0.0)),
		"won": bool(session.get("won", false))
	})
	if recent.size() > MAX_RECENT_LOGS:
		recent.resize(MAX_RECENT_LOGS)
	data["recent"] = recent
	
	_save_data(data)

static func clear_data() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

static func _save_data(data: Dictionary) -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("통계 파일 쓰기 실패: %s" % FileAccess.get_open_error())
		return
	file.store_string(JSON.stringify(data))
	file.close()
