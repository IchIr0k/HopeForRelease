extends Control

signal game_completed
signal exam_stage_cleared(remaining_lives: int)
signal game_lost
signal return_to_map

@onready var grid_container: Control = $CenterContainer/BoardWrapper/GridArea
@onready var status_label: Label = $TopUI/StatusLabel
@onready var progress_label: Label = $TopUI/ProgressLabel
@onready var dialogue_bubble: PanelContainer = $DialogueBubble
@onready var hint_bubble: Label = $DialogueBubble/HintText
@onready var btn_back: Button = $TopUI/BtnBack
@onready var btn_reset: Button = $BottomUI/BtnReset
@onready var btn_undo: Button = $BottomUI/BtnUndo

var levels_data: Dictionary = {
	"c1_2": {
		"title": "1 курс: Целостный маршрут",
		"hint": "Ксюша: Закрась все ячейки (стрелки / WASD / клик) до EX. Внизу кнопки: «Шаг назад» (Z) и «Сброс» (R).",
		"layout": ["S###.", "####.", ".####", ".###E"]
	},
	"c2_top_1": {
		"title": "2 курс: Узкие проходы",
		"hint": "Рома: Видишь пустые тёмные клетки? Сюда шагать нельзя — это барьеры. Сделай петлю в начале, чтобы не оставить пропусков!",
		"layout": ["S#.##", "#####", "#.###", "####E"]
	},
	"c2_bot_1": {
		"title": "2 курс: Условие доступа",
		"hint": "Рома: Новые блоки — ключ [K] и замок [X]! Пока не наступишь на [K] наверху, проход через [X] закрыт.",
		"layout": ["S##K.", "####.", "L####", "####E"]
	},
	"c3_bot_1": {
		"title": "3 курс: Двойной буфер [2x]",
		"hint": "Ксюша: Жёлтая ячейка «2x» — двойной буфер: наступи на неё ДВА раза, чтобы вернуться к EX.",
		"layout": ["#####", "S#2##", "###..", "####E"]
	},
	"c4_exam_2": {
		"title": "Демоэкзамен (2 из 3): Контур данных",
		"hint": "Студент: Ксюша и Рома не отвечают... Справлюсь сам!",
		"layout": ["#####P", "S#2##K", "###P.L", "####.E"]
	}
}

var current_node_id: String = "c1_2"
var level_layout: Array = []
var cell_size: float = 74.0
var cell_gap: float = 8.0
var grid_w: int = 0
var grid_h: int = 0
var valid_cells: Array[Vector2i] = []
var start_pos: Vector2i = Vector2i.ZERO
var target_pos: Vector2i = Vector2i.ZERO
var key_pos: Vector2i = Vector2i(-1, -1)
var lock_pos: Vector2i = Vector2i(-1, -1)
var portal_cells: Array[Vector2i] = []
var double_cells: Array[Vector2i] = []
var total_required_visits: int = 0
var player_pos: Vector2i = Vector2i.ZERO
var visited_path: Array[Vector2i] = []
var cell_nodes: Dictionary = {}
var robot_node: Panel = null
var hint_portrait: TextureRect = null
var hint_speaker_label: Label = null
var is_won: bool = false
var is_resetting: bool = false
var is_exam_mode: bool = false
var exam_lives: int = 3


func _ready() -> void:
	btn_back.pressed.connect(func(): return_to_map.emit())
	btn_reset.pressed.connect(_reset_puzzle)
	btn_undo.pressed.connect(_undo_step)
	status_label.offset_left = -360
	status_label.offset_right = 360
	status_label.add_theme_font_size_override("font_size", 12)
	progress_label.offset_left = -260
	progress_label.add_theme_font_size_override("font_size", 10)
	btn_back.add_theme_font_size_override("font_size", 10)
	btn_back.text = "← КАРТА"
	btn_undo.add_theme_font_size_override("font_size", 10)
	btn_reset.add_theme_font_size_override("font_size", 10)
	dialogue_bubble.offset_left = -460
	dialogue_bubble.offset_right = 460
	dialogue_bubble.offset_top = -204
	dialogue_bubble.offset_bottom = -80
	hint_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_bubble.add_theme_font_size_override("font_size", 13)
	hint_bubble.add_theme_constant_override("line_spacing", 5)
	var dst = StyleBoxFlat.new()
	dst.bg_color = Color(0.03, 0.055, 0.10, 0.95)
	dst.border_color = Color("#4ecdc4")
	dst.set_border_width_all(2)
	dst.border_width_left = 5
	dst.set_corner_radius_all(6)
	dst.content_margin_left = 14
	dst.content_margin_right = 18
	dst.content_margin_top = 10
	dst.content_margin_bottom = 10
	dialogue_bubble.add_theme_stylebox_override("panel", dst)

	var d_hbox := HBoxContainer.new()
	d_hbox.add_theme_constant_override("separation", 16)
	dialogue_bubble.add_child(d_hbox)
	hint_portrait = TextureRect.new()
	hint_portrait.custom_minimum_size = Vector2(104, 104)
	hint_portrait.size_flags_vertical = Control.SIZE_FILL
	hint_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hint_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hint_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d_hbox.add_child(hint_portrait)

	var d_vbox := VBoxContainer.new()
	d_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_vbox.size_flags_vertical = Control.SIZE_FILL
	d_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	d_vbox.add_theme_constant_override("separation", 6)
	d_hbox.add_child(d_vbox)

	hint_speaker_label = Label.new()
	hint_speaker_label.name = "HintSpeakerLabel"
	hint_speaker_label.add_theme_font_size_override("font_size", 15)
	hint_speaker_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d_vbox.add_child(hint_speaker_label)

	hint_speaker_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hint_bubble.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hint_bubble.reparent(d_vbox)
	hint_bubble.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_bubble.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	setup_level("c1_2")


func start_exam_stage(stage_id: String, lives: int) -> void:
	is_exam_mode = true
	exam_lives = lives
	setup_level(stage_id)


func setup_level(node_id: String) -> void:
	current_node_id = node_id
	if not node_id.begins_with("c4_"): is_exam_mode = false
	var data = levels_data.get(node_id, levels_data["c1_2"])
	level_layout = data["layout"]
	if level_layout[0].length() >= 6 or level_layout.size() >= 5:
		cell_size = 64.0
		cell_gap = 7.0
	else:
		cell_size = 74.0
		cell_gap = 8.0
	_build_grid()
	_reset_puzzle()


func _set_hint_text(txt: String) -> void:
	var speaker_str: String = "Система"
	var body_str: String = txt
	var speaker_col: Color = Color("#fbbf24")
	var tex: Texture2D = null

	if txt.begins_with("Рома:"):
		speaker_str = "Рома"
		body_str = txt.substr(5).strip_edges()
		speaker_col = Color("#ff6b6b")
		var r_mood: String = "talk"
		if "Тупик" in body_str or "Условие" in body_str or "Рано" in body_str:
			r_mood = "angry"
		elif "Отлично" in body_str:
			r_mood = "happy"
		tex = GameManager.get_character_portrait("Рома", r_mood)
	elif txt.begins_with("Ксюша:"):
		speaker_str = "Ксюша"
		body_str = txt.substr(6).strip_edges()
		speaker_col = Color("#4ecdc4")
		var k_mood: String = "think" if "ДВА" in body_str else "talk"
		tex = GameManager.get_character_portrait("Ксюша", k_mood)
	elif txt.begins_with("Студент:"):
		speaker_str = "Студент"
		body_str = txt.substr(8).strip_edges()
		speaker_col = Color("#acd3ff")

	var dst: StyleBoxFlat = dialogue_bubble.get_theme_stylebox("panel")
	dst.border_color = speaker_col
	if hint_speaker_label:
		hint_speaker_label.text = speaker_str
		hint_speaker_label.add_theme_color_override("font_color", speaker_col)
	hint_bubble.text = body_str
	hint_bubble.add_theme_color_override("font_color", Color("#f1f5f9"))
	if hint_portrait:
		if tex:
			hint_portrait.texture = tex
			hint_portrait.visible = true
		else:
			hint_portrait.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible or is_won or is_resetting: return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_UP, KEY_W: _try_move(Vector2i.UP)
			KEY_DOWN, KEY_S: _try_move(Vector2i.DOWN)
			KEY_LEFT, KEY_A: _try_move(Vector2i.LEFT)
			KEY_RIGHT, KEY_D: _try_move(Vector2i.RIGHT)
			KEY_Z: _undo_step()
			KEY_R: _reset_puzzle()


func _build_grid() -> void:
	grid_h = level_layout.size()
	grid_w = level_layout[0].length()
	valid_cells.clear()
	cell_nodes.clear()
	portal_cells.clear()
	double_cells.clear()
	key_pos = Vector2i(-1, -1)
	lock_pos = Vector2i(-1, -1)
	total_required_visits = 0
	for child in grid_container.get_children(): child.queue_free()
	grid_container.custom_minimum_size = Vector2(grid_w * (cell_size + cell_gap) - cell_gap, grid_h * (cell_size + cell_gap) - cell_gap)
	for y in range(grid_h):
		for x in range(grid_w):
			var cell_char = level_layout[y][x]
			var pos = Vector2i(x, y)
			if cell_char != ".":
				valid_cells.append(pos)
				var cell_panel = _create_cell_panel(pos, cell_char)
				grid_container.add_child(cell_panel)
				cell_nodes[pos] = cell_panel
				if cell_char == "2":
					double_cells.append(pos)
					total_required_visits += 2
				else: total_required_visits += 1
				if cell_char == "S": start_pos = pos
				elif cell_char == "E": target_pos = pos
				elif cell_char == "K": key_pos = pos
				elif cell_char == "L": lock_pos = pos
				elif cell_char == "P": portal_cells.append(pos)
	robot_node = Panel.new()
	robot_node.custom_minimum_size = Vector2(cell_size - 10, cell_size - 10)
	robot_node.size = robot_node.custom_minimum_size
	robot_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r_style = StyleBoxFlat.new()
	r_style.bg_color = Color("#161d29")
	r_style.border_color = Color("#6be5ff")
	r_style.set_border_width_all(3)
	r_style.set_corner_radius_all(10)
	robot_node.add_theme_stylebox_override("panel", r_style)
	var face_label = Label.new()
	face_label.text = "(•_•)"
	face_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	face_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	face_label.add_theme_font_size_override("font_size", 10 if cell_size < 70 else 11)
	face_label.add_theme_color_override("font_color", Color("#7dd3fc"))
	robot_node.add_child(face_label)
	grid_container.add_child(robot_node)


func _create_cell_panel(pos: Vector2i, cell_char: String) -> Panel:
	var p = Panel.new()
	p.custom_minimum_size = Vector2(cell_size, cell_size)
	p.size = Vector2(cell_size, cell_size)
	p.position = Vector2(pos.x * (cell_size + cell_gap), pos.y * (cell_size + cell_gap))
	p.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			var diff = pos - player_pos
			if diff in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]: _try_move(diff)
	)
	var lbl = Label.new()
	lbl.name = "IconLabel"
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 16 if cell_size >= 70 else 13)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	match cell_char:
		"E": lbl.text = "EX"
		"K": lbl.text = "[K]"
		"L": lbl.text = "[X]"
		"P": lbl.text = "<>"
		"2": lbl.text = "2x"
		_: lbl.text = ""
	p.add_child(lbl)
	return p


func _reset_puzzle() -> void:
	is_won = false
	is_resetting = false
	visited_path.clear()
	player_pos = start_pos
	visited_path.append(player_pos)
	_update_robot_position(false)
	_refresh_visuals()
	var data = levels_data.get(current_node_id, levels_data["c1_2"])
	status_label.text = data["title"]
	status_label.add_theme_color_override("font_color", Color("#fbbf24") if is_exam_mode else Color.WHITE)
	_set_hint_text(data["hint"])


func _get_max_visits(pos: Vector2i) -> int:
	return 2 if pos in double_cells else 1


func _has_key() -> bool:
	if key_pos == Vector2i(-1, -1): return true
	return key_pos in visited_path


func _try_move(dir: Vector2i) -> void:
	var next_pos = player_pos + dir
	if next_pos not in valid_cells: return
	if visited_path.size() >= 2 and next_pos == visited_path[visited_path.size() - 2]:
		_undo_step()
		return
	if visited_path.count(next_pos) >= _get_max_visits(next_pos): return
	if next_pos == lock_pos and not _has_key():
		if is_exam_mode:
			_set_hint_text("Студент: Закрыто... Точно, сначала надо забрать ключ [K], а потом идти к замку [X].")
		else:
			_set_hint_text("Рома: Условие доступа не выполнено! Сначала забери ключ [K], потом иди в [X].")
		_shake_node(cell_nodes[lock_pos])
		return
	if next_pos == target_pos and visited_path.size() < total_required_visits - 1:
		if is_exam_mode:
			_set_hint_text("Студент: Рано к выходу — в контуре ещё остались незаполненные ячейки памяти.")
		else:
			_set_hint_text("Рома: Рано на выход! В алгоритме остались необработанные ячейки памяти.")
		_shake_node(cell_nodes[target_pos])
		return
	player_pos = next_pos
	visited_path.append(player_pos)
	AudioManager.play_sfx("step")
	if player_pos == key_pos and visited_path.count(key_pos) == 1:
		AudioManager.play_sfx("key")
	elif player_pos == lock_pos:
		AudioManager.play_sfx("unlock")
	if player_pos in portal_cells and portal_cells.size() >= 2:
		var other_portal = portal_cells[1] if portal_cells[0] == player_pos else portal_cells[0]
		if other_portal not in visited_path:
			AudioManager.play_sfx("portal")
			visited_path.append(other_portal)
			player_pos = other_portal
			_update_robot_position(false)
		else: _update_robot_position(true)
	else: _update_robot_position(true)
	_refresh_visuals()
	if player_pos == target_pos and visited_path.size() == total_required_visits: _trigger_win()
	else: _check_dead_end()


func _undo_step() -> void:
	if is_won or is_resetting or visited_path.size() <= 1: return
	AudioManager.play_sfx("undo")
	var popped = visited_path.pop_back()
	if popped in portal_cells and visited_path.size() >= 1 and visited_path.back() in portal_cells:
		visited_path.pop_back()
	player_pos = visited_path.back()
	_update_robot_position(true)
	_refresh_visuals()


func _update_robot_position(animate: bool) -> void:
	var target_pixel = Vector2(player_pos.x * (cell_size + cell_gap) + 5, player_pos.y * (cell_size + cell_gap) + 5)
	if animate:
		var tw = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(robot_node, "position", target_pixel, 0.1)
	else: robot_node.position = target_pixel


func _can_step_onto(pos: Vector2i) -> bool:
	if pos not in valid_cells: return false
	if visited_path.count(pos) >= _get_max_visits(pos): return false
	if pos == lock_pos and not _has_key(): return false
	if pos == target_pos and visited_path.size() < total_required_visits - 1: return false
	return true


func _refresh_visuals() -> void:
	if is_exam_mode: progress_label.text = "%d/%d | ШАНСЫ:%d/3" % [visited_path.size(), total_required_visits, exam_lives]
	else: progress_label.text = "Заполнено: %d/%d" % [visited_path.size(), total_required_visits]
	var unlocked = _has_key()
	for pos in valid_cells:
		var node: Panel = cell_nodes[pos]
		var lbl: Label = node.get_node("IconLabel")
		var v_count = visited_path.count(pos)
		var max_v = _get_max_visits(pos)
		var style = StyleBoxFlat.new()
		style.set_corner_radius_all(8)
		if v_count >= max_v:
			style.bg_color = Color("#b84b39")
			style.border_color = Color("#e08e45")
			style.set_border_width_all(2)
			if pos in double_cells: lbl.text = ""
		elif pos in double_cells and v_count == 1:
			style.bg_color = Color("#7a5c19")
			style.border_color = Color("#eab308")
			style.set_border_width_all(2)
			lbl.text = "1x"
		elif pos in double_cells:
			style.bg_color = Color("#1c2f3b")
			style.border_color = Color("#ca8a04")
			style.set_border_width_all(2)
			lbl.text = "2x"
		elif pos == target_pos:
			style.bg_color = Color("#241936")
			style.border_color = Color("#d97706")
			style.set_border_width_all(2)
		elif pos == lock_pos:
			if unlocked:
				style.bg_color = Color("#123020")
				style.border_color = Color("#34d399")
				lbl.text = "[OK]"
			else:
				style.bg_color = Color("#301518")
				style.border_color = Color("#e11d48")
				lbl.text = "[X]"
			style.set_border_width_all(2)
		elif pos == key_pos:
			style.bg_color = Color("#2b230f")
			style.border_color = Color("#eab308")
			style.set_border_width_all(2)
		elif pos in portal_cells:
			style.bg_color = Color("#0f2a33")
			style.border_color = Color("#22d3ee")
			style.set_border_width_all(2)
		else:
			style.bg_color = Color("#141c26")
			style.border_color = Color("#28374a")
			style.set_border_width_all(2)
		node.add_theme_stylebox_override("panel", style)


func _check_dead_end() -> void:
	var has_forward_move = false
	for dir in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if _can_step_onto(player_pos + dir):
			has_forward_move = true
			break
	if not has_forward_move: _trigger_dead_end()


func _trigger_dead_end() -> void:
	AudioManager.play_sfx("error")
	is_resetting = true
	if is_exam_mode:
		_set_hint_text("Студент: Чёрт, тупик — дальше хода нет... Отмотаю и попробую обойти иначе.")
	else:
		_set_hint_text("Рома: Тупик — из этой клетки больше нет хода! Отматываем и пробуем другой маршрут.")
	status_label.text = "Тупик: контур заперт, перезагрузка..."
	status_label.add_theme_color_override("font_color", Color("#f87171"))
	_shake_node(robot_node)
	var r_style: StyleBoxFlat = robot_node.get_theme_stylebox("panel")
	r_style.border_color = Color("#ef4444")
	if is_exam_mode:
		exam_lives -= 1
		progress_label.text = "%d/%d | ШАНСЫ:%d/3" % [visited_path.size(), total_required_visits, exam_lives]
		if exam_lives <= 0:
			_set_hint_text("Студент: Попытки закончились... Не получилось сдать второй билет.")
			await get_tree().create_timer(1.2).timeout
			r_style.border_color = Color("#6be5ff")
			game_lost.emit()
			return
	await get_tree().create_timer(0.75).timeout
	r_style.border_color = Color("#6be5ff")
	_reset_puzzle()


func _trigger_win() -> void:
	AudioManager.play_sfx("win", 0.0)
	is_won = true
	if is_exam_mode:
		_set_hint_text("Студент: Есть! Второй билет закрыт, иду дальше!")
	else:
		_set_hint_text("Рома: Отлично! Весь контур обработан без единого пропуска!")
	status_label.text = "Контур замкнут — модуль успешно пройден!"
	status_label.add_theme_color_override("font_color", Color("#34d399"))
	if not is_exam_mode: GameManager.complete_node(current_node_id)
	await get_tree().create_timer(1.1).timeout
	if is_exam_mode: exam_stage_cleared.emit(exam_lives)
	else: game_completed.emit()


func _shake_node(node: Control) -> void:
	var tw = create_tween()
	var orig = node.position
	for i in range(4): tw.tween_property(node, "position", orig + Vector2(randf_range(-5, 5), randf_range(-3, 3)), 0.03)
	tw.tween_property(node, "position", orig, 0.03)
