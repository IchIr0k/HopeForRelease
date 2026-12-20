extends Node

signal progress_updated

enum NodeState {
	LOCKED,
	AVAILABLE,
	COMPLETED
}

var completed_nodes: Array[String] = []
var active_node_id: String = ""
var has_save: bool = false
var is_demo_mode: bool = false
var _pre_demo_completed: Array[String] = []
var _pre_demo_has_save: bool = false

var nodes_data: Dictionary = {
	"c1_1": {
		"title": "Линейный алгоритм",
		"course": "1 курс • База",
		"desc": "Направь поток команд стрелками, чтобы обойти ошибки.",
		"pos": Vector2(90, 380),
		"color": Color("#e6f1f5"),
		"unlock_condition": [[]]
	},
	"c1_2": {
		"title": "Целостный маршрут",
		"course": "1 курс • База",
		"desc": "Пройди все ячейки памяти за один проход без пропусков.",
		"pos": Vector2(245, 380),
		"color": Color("#e6f1f5"),
		"unlock_condition": [["c1_1"]]
	},
	"c2_top_1": {
		"title": "Узкие проходы",
		"course": "2 курс • Ветвление",
		"desc": "Продумай порядок шагов заранее, чтобы не запереть путь.",
		"pos": Vector2(365, 240),
		"color": Color("#ff7700"),
		"unlock_condition": [["c1_2"]],
		"exclusive_with": ["c2_bot_1"]
	},
	"c2_top_2": {
		"title": "Логический флаг",
		"course": "2 курс • Условие",
		"desc": "Сначала забери ключ (флаг = true), затем открой замок.",
		"pos": Vector2(575, 240),
		"color": Color("#ff7700"),
		"unlock_condition": [["c2_top_1"]],
		"exclusive_with": ["c2_bot_1"]
	},
	"c2_bot_1": {
		"title": "Условие доступа",
		"course": "2 курс • Сложный",
		"desc": "Собери данные и ключ, чтобы открыть закрытый сектор.",
		"pos": Vector2(470, 490),
		"color": Color("#ff7700"),
		"unlock_condition": [["c1_2"]],
		"exclusive_with": ["c2_top_1", "c2_top_2"]
	},
	"c3_top_1": {
		"title": "Цикл и переход",
		"course": "3 курс • Сложный",
		"desc": "Накопи счётчик x до 3 в цикле и прыгни через портал.",
		"pos": Vector2(805, 240),
		"color": Color("#ff3344"),
		"unlock_condition": [["c2_top_2"], ["c2_bot_1"]],
		"exclusive_with": ["c3_bot_1", "c3_bot_2"]
	},
	"c3_bot_1": {
		"title": "Двойной буфер [2x]",
		"course": "3 курс • Буфер",
		"desc": "Пройди ячейки [2x] дважды — повторное чтение данных.",
		"pos": Vector2(695, 490),
		"color": Color("#ff3344"),
		"unlock_condition": [["c2_top_2"], ["c2_bot_1"]],
		"exclusive_with": ["c3_top_1"]
	},
	"c3_bot_2": {
		"title": "Цикл со счётчиком",
		"course": "3 курс • Циклы",
		"desc": "Увеличивай x += 1 по кругу, пока условие x >= 3 не сработает.",
		"pos": Vector2(925, 490),
		"color": Color("#ff3344"),
		"unlock_condition": [["c3_bot_1"]],
		"exclusive_with": ["c3_top_1"]
	},
	"c4_final": {
		"title": "Итоговый Демоэкзамен",
		"course": "4 курс • Финал",
		"desc": "3 билета подряд и 3 попытки. Проверим всё, чему научился!",
		"pos": Vector2(1125, 360),
		"color": Color("#ff1122"),
		"is_boss": true,
		"unlock_condition": [["c3_top_1"], ["c3_bot_2"]]
	}
}

const PORTRAIT_MOOD_COORDS: Dictionary = {
	"neutral": Vector2i(0, 0),
	"talk": Vector2i(1, 0),
	"think": Vector2i(2, 0),
	"happy": Vector2i(0, 1),
	"angry": Vector2i(1, 1),
	"surprised": Vector2i(2, 1)
}

var _portrait_cache: Dictionary = {}


func start_demo() -> void:
	if not is_demo_mode:
		_pre_demo_completed = completed_nodes.duplicate()
		_pre_demo_has_save = has_save
		is_demo_mode = true
		completed_nodes.clear()
		progress_updated.emit()


func stop_demo() -> void:
	if is_demo_mode:
		is_demo_mode = false
		completed_nodes = _pre_demo_completed.duplicate()
		has_save = _pre_demo_has_save
		progress_updated.emit()


func is_node_excluded(node_id: String) -> bool:
	if is_demo_mode:
		return false
	if node_id in completed_nodes:
		return false
	var node_info = nodes_data.get(node_id)
	if not node_info:
		return false
	for excl_id in node_info.get("exclusive_with", []):
		if excl_id in completed_nodes:
			return true
	return false


func get_node_state(node_id: String) -> NodeState:
	if node_id in completed_nodes:
		return NodeState.COMPLETED
	var node_info = nodes_data.get(node_id)
	if not node_info:
		return NodeState.LOCKED
	if is_demo_mode:
		return NodeState.AVAILABLE
	if is_node_excluded(node_id):
		return NodeState.LOCKED
	var conditions = node_info["unlock_condition"]
	if conditions.is_empty() or conditions == [[]]:
		return NodeState.AVAILABLE
	for branch in conditions:
		var branch_completed = true
		for req_node in branch:
			if req_node not in completed_nodes:
				branch_completed = false
				break
		if branch_completed:
			return NodeState.AVAILABLE
	return NodeState.LOCKED


func complete_node(node_id: String) -> void:
	if node_id not in completed_nodes:
		completed_nodes.append(node_id)
		progress_updated.emit()


func reset_progress() -> void:
	is_demo_mode = false
	completed_nodes.clear()
	_pre_demo_completed.clear()
	_pre_demo_has_save = false
	active_node_id = ""
	has_save = false
	progress_updated.emit()


func get_character_portrait(speaker: String, mood: String = "neutral") -> Texture2D:
	var char_key: String = ""
	if speaker == "Ксюша":
		char_key = "ksyusha"
	elif speaker == "Рома" or speaker == "???":
		char_key = "roma"
	else:
		return null

	var clean_mood: String = mood if PORTRAIT_MOOD_COORDS.has(mood) else "neutral"
	var cache_key: String = "%s_%s" % [char_key, clean_mood]
	if _portrait_cache.has(cache_key):
		return _portrait_cache[cache_key]

	var mood_path: String = "res://assets/characters/%s_%s.png" % [char_key, clean_mood]
	if ResourceLoader.exists(mood_path):
		var single_tex: Texture2D = load(mood_path)
		_portrait_cache[cache_key] = single_tex
		return single_tex

	var sheet_path: String = "res://assets/characters/%s_sheet.png" % char_key
	if not ResourceLoader.exists(sheet_path):
		sheet_path = "res://assets/characters/%s_default.png" % char_key
	if not ResourceLoader.exists(sheet_path):
		return null

	var base_tex: Texture2D = load(sheet_path)
	if base_tex == null:
		return null

	var tex_w: float = float(base_tex.get_width())
	var tex_h: float = float(base_tex.get_height())
	if tex_w > tex_h * 1.25:
		var grid_coord: Vector2i = PORTRAIT_MOOD_COORDS[clean_mood]
		var cell_w: float = tex_w / 3.0
		var cell_h: float = tex_h / 2.0
		var pad_x: float = cell_w * 0.055
		var pad_top: float = cell_h * 0.05
		var pad_bot: float = cell_h * 0.015
		var atlas := AtlasTexture.new()
		atlas.atlas = base_tex
		atlas.region = Rect2(
			grid_coord.x * cell_w + pad_x,
			grid_coord.y * cell_h + pad_top,
			cell_w - pad_x * 2.0,
			cell_h - pad_top - pad_bot
		)
		_portrait_cache[cache_key] = atlas
		return atlas

	_portrait_cache[cache_key] = base_tex
	return base_tex
