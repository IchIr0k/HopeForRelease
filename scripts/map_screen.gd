extends Control

signal open_minigame(node_id: String)
signal return_to_title

@onready var lines_drawer: Control = $MapArea/LinesDrawer
@onready var nodes_container: Control = $MapArea/NodesContainer
@onready var info_panel: PanelContainer = $InfoPanel
@onready var title_label: Label = $InfoPanel/MarginContainer/VBox/TitleLabel
@onready var course_label: Label = $InfoPanel/MarginContainer/VBox/CourseLabel
@onready var desc_label: Label = $InfoPanel/MarginContainer/VBox/DescLabel
@onready var start_button: Button = $InfoPanel/MarginContainer/VBox/StartButton
@onready var curator_bar: PanelContainer = $CuratorBar
@onready var curator_status_label: Label = $CuratorBar/Margin/CuratorStatus
@onready var btn_menu: Button = get_node_or_null("BtnMenu") if get_node_or_null("BtnMenu") else get_node_or_null("TopBar/BtnMenu")

var curator_portrait: TextureRect = null
var curator_speaker_label: Label = null
var demo_badge: Label = null
var hovered_node_id: String = ""
var node_buttons: Dictionary = {}
var arc_rotation: float = 0.0
var curator_tween: Tween
var last_spoken_stage: int = -1


func _ready() -> void:
	lines_drawer.draw.connect(_on_lines_drawer_draw)
	start_button.pressed.connect(_on_start_pressed)
	GameManager.progress_updated.connect(_refresh_map)
	var game_title = get_node_or_null("TopBar/GameTitle")
	if game_title: game_title.visible = false
	if btn_menu: btn_menu.pressed.connect(_on_btn_menu_pressed)
	_style_description_panels()
	_create_demo_badge()
	info_panel.visible = false
	info_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	curator_bar.visible = false
	_create_node_buttons()
	_refresh_map()


func _create_demo_badge() -> void:
	demo_badge = Label.new()
	demo_badge.name = "DemoBadge"
	demo_badge.text = "[ ДЕМО: ВСЕ УРОВНИ ОТКРЫТЫ ]"
	demo_badge.anchor_left = 1.0
	demo_badge.anchor_right = 1.0
	demo_badge.anchor_top = 1.0
	demo_badge.anchor_bottom = 1.0
	demo_badge.offset_left = -460.0
	demo_badge.offset_right = -70.0
	demo_badge.offset_top = -66.0
	demo_badge.offset_bottom = -42.0
	demo_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	demo_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	demo_badge.add_theme_font_size_override("font_size", 10)
	demo_badge.add_theme_color_override("font_color", Color("#7dd3fc"))
	demo_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	demo_badge.visible = false
	add_child(demo_badge)


func _style_description_panels() -> void:
	info_panel.anchor_left = 0.0
	info_panel.anchor_top = 0.0
	info_panel.anchor_right = 0.0
	info_panel.anchor_bottom = 0.0
	info_panel.custom_minimum_size = Vector2(240, 0)
	info_panel.size = Vector2(240, 95)
	info_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var margin: MarginContainer = $InfoPanel/MarginContainer
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	var vbox: VBoxContainer = $InfoPanel/MarginContainer/VBox
	vbox.add_theme_constant_override("separation", 4)
	vbox.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var info_st = StyleBoxFlat.new()
	info_st.bg_color = Color(0.03, 0.06, 0.11, 0.94)
	info_st.border_color = Color("#38bdf8")
	info_st.set_border_width_all(2)
	info_st.border_width_left = 4
	info_st.set_corner_radius_all(6)
	info_panel.add_theme_stylebox_override("panel", info_st)
	course_label.add_theme_color_override("font_color", Color("#38bdf8"))
	course_label.add_theme_font_size_override("font_size", 9)
	course_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.add_theme_color_override("font_color", Color("#f8fafc"))
	title_label.add_theme_font_size_override("font_size", 11)
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.add_theme_color_override("font_color", Color("#94a3b8"))
	desc_label.add_theme_font_size_override("font_size", 9)
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	start_button.add_theme_font_size_override("font_size", 9)
	start_button.flat = true
	start_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var cur_st = StyleBoxFlat.new()
	cur_st.bg_color = Color(0.035, 0.055, 0.10, 0.95)
	cur_st.border_color = Color("#4ecdc4")
	cur_st.set_border_width_all(2)
	cur_st.border_width_left = 5
	cur_st.set_corner_radius_all(6)
	curator_bar.add_theme_stylebox_override("panel", cur_st)
	curator_status_label.add_theme_color_override("font_color", Color("#f1f5f9"))
	curator_status_label.add_theme_font_size_override("font_size", 13)
	curator_status_label.add_theme_constant_override("line_spacing", 5)
	curator_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var cur_margin: MarginContainer = $CuratorBar/Margin
	cur_margin.add_theme_constant_override("margin_left", 14)
	cur_margin.add_theme_constant_override("margin_right", 18)
	cur_margin.add_theme_constant_override("margin_top", 10)
	cur_margin.add_theme_constant_override("margin_bottom", 10)
	var cur_hbox := HBoxContainer.new()
	cur_hbox.add_theme_constant_override("separation", 16)
	cur_margin.add_child(cur_hbox)
	curator_portrait = TextureRect.new()
	curator_portrait.custom_minimum_size = Vector2(108, 108)
	curator_portrait.size_flags_vertical = Control.SIZE_FILL
	curator_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	curator_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	curator_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cur_hbox.add_child(curator_portrait)

	var cur_vbox := VBoxContainer.new()
	cur_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cur_vbox.size_flags_vertical = Control.SIZE_FILL
	cur_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	cur_vbox.add_theme_constant_override("separation", 6)
	cur_hbox.add_child(cur_vbox)

	curator_speaker_label = Label.new()
	curator_speaker_label.name = "CuratorSpeakerLabel"
	curator_speaker_label.add_theme_font_size_override("font_size", 15)
	curator_speaker_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cur_vbox.add_child(curator_speaker_label)

	curator_speaker_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	curator_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	curator_status_label.reparent(cur_vbox)
	curator_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	curator_status_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN


func _process(delta: float) -> void:
	arc_rotation += delta * 1.2
	lines_drawer.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		_on_btn_menu_pressed()


func _on_btn_menu_pressed() -> void:
	info_panel.visible = false
	_hide_curator_bar()
	return_to_title.emit()


func _create_node_buttons() -> void:
	for node_id in GameManager.nodes_data.keys():
		var data = GameManager.nodes_data[node_id]
		var is_boss: bool = data.get("is_boss", false)
		var btn_size = Vector2(80, 80) if is_boss else Vector2(50, 50)
		var btn = Button.new()
		btn.custom_minimum_size = btn_size
		btn.size = btn_size
		btn.position = data["pos"] - (btn_size / 2.0)
		btn.flat = true
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.mouse_entered.connect(func(): _on_node_hovered(node_id))
		btn.mouse_exited.connect(func(): _on_node_unhovered())
		btn.pressed.connect(func(): _on_node_clicked(node_id))
		nodes_container.add_child(btn)
		node_buttons[node_id] = btn


func _on_node_hovered(node_id: String) -> void:
	hovered_node_id = node_id
	var data = GameManager.nodes_data[node_id]
	var state = GameManager.get_node_state(node_id)
	var is_excl: bool = GameManager.is_node_excluded(node_id)
	title_label.text = data["title"]
	course_label.text = data["course"]
	desc_label.text = "Путь закрыт: уже выбрана другая ветка." if is_excl else data["desc"]
	var st: StyleBoxFlat = info_panel.get_theme_stylebox("panel")
	st.border_color = Color("#475569") if is_excl else data["color"]
	course_label.add_theme_color_override("font_color", Color("#64748b") if is_excl else data["color"])
	match state:
		GameManager.NodeState.LOCKED:
			start_button.disabled = true
			start_button.text = "[ ПУТЬ ЗАКРЫТ ]" if is_excl else "[ ЗАБЛОКИРОВАНО ]"
		GameManager.NodeState.AVAILABLE:
			start_button.disabled = false
			start_button.text = "[ КЛИК: ЗАПУСК ]"
		GameManager.NodeState.COMPLETED:
			start_button.disabled = false
			start_button.text = "[ OK: ПРОЙДЕНО ]"
	info_panel.visible = true
	info_panel.size = Vector2(240.0, 0.0)
	info_panel.reset_size()
	var n_pos: Vector2 = data["pos"]
	var panel_w: float = 240.0
	var panel_h: float = clampf(info_panel.size.y, 95.0, 220.0)
	info_panel.size = Vector2(panel_w, panel_h)
	var target_x: float = n_pos.x + 42.0 if n_pos.x < 720.0 else n_pos.x - panel_w - 42.0
	var target_y: float = clamp(n_pos.y - panel_h / 2.0, 95.0, 500.0)
	target_x = clamp(target_x, 60.0, 1220.0 - panel_w)
	info_panel.position = Vector2(target_x, target_y)


func _on_node_unhovered() -> void:
	hovered_node_id = ""
	info_panel.visible = false


func _on_node_clicked(node_id: String) -> void:
	if GameManager.get_node_state(node_id) != GameManager.NodeState.LOCKED:
		info_panel.visible = false
		_hide_curator_bar()
		open_minigame.emit(node_id)


func _on_start_pressed() -> void:
	if hovered_node_id != "": _on_node_clicked(hovered_node_id)


func _refresh_map() -> void:
	if demo_badge:
		demo_badge.visible = GameManager.is_demo_mode
	if GameManager.is_demo_mode:
		if last_spoken_stage != 99:
			last_spoken_stage = -1
	elif GameManager.completed_nodes.is_empty() or last_spoken_stage == 99:
		last_spoken_stage = -1
	_check_and_show_curator_reaction()
	lines_drawer.queue_redraw()


func _on_lines_drawer_draw() -> void:
	for target_id in GameManager.nodes_data.keys():
		var target_data = GameManager.nodes_data[target_id]
		var target_pos = target_data["pos"]
		var target_excluded: bool = GameManager.is_node_excluded(target_id)
		for branch in target_data["unlock_condition"]:
			for source_id in branch:
				if GameManager.nodes_data.has(source_id):
					var source_pos = GameManager.nodes_data[source_id]["pos"]
					var source_excluded: bool = GameManager.is_node_excluded(source_id)
					var is_excluded_edge: bool = target_excluded or source_excluded
					var is_active: bool = GameManager.is_demo_mode or ((GameManager.get_node_state(source_id) == GameManager.NodeState.COMPLETED) and not is_excluded_edge)
					var line_col: Color
					if is_active:
						line_col = Color(1.0, 1.0, 1.0, 0.75 if GameManager.is_demo_mode else 0.9)
					elif is_excluded_edge:
						line_col = Color(0.28, 0.32, 0.40, 0.22)
					else:
						line_col = Color(0.4, 0.45, 0.55, 0.4)
					_draw_dashed_line(source_pos, target_pos, line_col, 3.0 if is_active else 2.0, 8.0)

	for node_id in GameManager.nodes_data.keys():
		var data = GameManager.nodes_data[node_id]
		var pos: Vector2 = data["pos"]
		var state = GameManager.get_node_state(node_id)
		var is_excl: bool = GameManager.is_node_excluded(node_id)
		var base_color: Color = data["color"]
		var is_boss: bool = data.get("is_boss", false)
		var current_color = base_color
		if is_excl:
			current_color = base_color.darkened(0.75)
			current_color.a = 0.30
		elif state == GameManager.NodeState.LOCKED:
			current_color = base_color.darkened(0.6)
			current_color.a = 0.5
		elif state == GameManager.NodeState.COMPLETED:
			current_color = Color("#22c55e")
		if node_id == hovered_node_id and not is_excl:
			current_color = Color.WHITE
		var radius = 34.0 if is_boss else 18.0
		lines_drawer.draw_circle(pos, radius, current_color)
		if not is_excl:
			var arc_radius = radius + (14.0 if is_boss else 9.0)
			var arc_len = PI * 0.45
			lines_drawer.draw_arc(pos, arc_radius, arc_rotation, arc_rotation + arc_len, 24, current_color, 2.0, true)
			lines_drawer.draw_arc(pos, arc_radius, arc_rotation + PI, arc_rotation + PI + arc_len, 24, current_color, 2.0, true)
		if state == GameManager.NodeState.COMPLETED and not is_boss:
			_draw_checkmark(pos)
		elif is_boss:
			_draw_hazard_icon(pos, radius * 0.7)


func _draw_checkmark(pos: Vector2) -> void:
	lines_drawer.draw_polyline(PackedVector2Array([pos + Vector2(-7, 0), pos + Vector2(-2, 6), pos + Vector2(8, -6)]), Color("#051018"), 3.5, true)


func _draw_dashed_line(from: Vector2, to: Vector2, color: Color, width: float, dash_len: float) -> void:
	var dir = (to - from).normalized()
	var dist = (to - from).length()
	var curr = 0.0
	while curr < dist:
		lines_drawer.draw_line(from + dir * curr, from + dir * min(curr + dash_len, dist), color, width)
		curr += dash_len * 2.0


func _draw_hazard_icon(pos: Vector2, icon_size: float) -> void:
	lines_drawer.draw_colored_polygon(PackedVector2Array([pos + Vector2(0, -icon_size), pos + Vector2(icon_size, icon_size * 0.8), pos + Vector2(-icon_size, icon_size * 0.8)]), Color.BLACK)
	lines_drawer.draw_line(pos + Vector2(0, -icon_size * 0.3), pos + Vector2(0, icon_size * 0.2), Color.WHITE, 3.0)
	lines_drawer.draw_circle(pos + Vector2(0, icon_size * 0.5), 2.0, Color.WHITE)


func _check_and_show_curator_reaction() -> void:
	if GameManager.is_demo_mode:
		if last_spoken_stage != 99:
			last_spoken_stage = 99
			_show_curator_message("Ксюша: Деморежим активен! Все 4 курса и Демоэкзамен открыты — выбирай любой уровень и пробуй.", "happy")
		return
	var completed = GameManager.completed_nodes.size()
	var has_c3_done: bool = ("c3_top_1" in GameManager.completed_nodes) or ("c3_bot_2" in GameManager.completed_nodes)
	if completed == 0 and last_spoken_stage != 0:
		last_spoken_stage = 0
		_show_curator_message("Рома: Начинаем с первой точки! Посмотрим, как быстро ты освоишься с потоком команд.", "talk")
	elif has_c3_done and last_spoken_stage != 4:
		last_spoken_stage = 4
		_show_curator_message("Ксюша: Впереди Демоэкзамен! Покажи всё, чему научился за эти курсы — мы в тебя верим!", "surprised")
	elif "c3_bot_1" in GameManager.completed_nodes and not has_c3_done and last_spoken_stage != 3:
		last_spoken_stage = 3
		_show_curator_message("Рома: Ветка циклов выбрана! За время учёбы приходится делать много разных решений — доводи выбранный путь до конца.", "talk")
	elif "c2_top_1" in GameManager.completed_nodes and not ("c3_bot_1" in GameManager.completed_nodes) and not has_c3_done and last_spoken_stage != 2:
		last_spoken_stage = 2
		_show_curator_message("Ксюша: Ты выбрал пошаговый маршрут. Во время учёбы каждое решение открывает одни возможности и закрывает другие — идём по этой ветке!", "think")
	elif "c2_bot_1" in GameManager.completed_nodes and not ("c3_bot_1" in GameManager.completed_nodes) and not has_c3_done and last_spoken_stage != 2:
		last_spoken_stage = 2
		_show_curator_message("Рома: Сразу в сложную ветку! В жизни и в учёбе так всегда: выбираешь один путь — и остальные варианты отпадают. Уважаю за смелость!", "happy")
	elif "c1_2" in GameManager.completed_nodes and completed == 2 and last_spoken_stage != 1:
		last_spoken_stage = 1
		_show_curator_message("Ксюша: Первый курс закрыт! Дальше развилка: выбери длинный путь или короткий посложнее — вернуться назад уже не выйдет.", "happy")


func _show_curator_message(text: String, mood: String = "talk") -> void:
	var speaker_str: String = "Система"
	var body_str: String = text
	var speaker_col: Color = Color("#38bdf8")
	var tex: Texture2D = null

	if text.begins_with("Рома:"):
		speaker_str = "Рома"
		body_str = text.substr(5).strip_edges()
		speaker_col = Color("#ff6b6b")
		tex = GameManager.get_character_portrait("Рома", mood)
	elif text.begins_with("Ксюша:"):
		speaker_str = "Ксюша"
		body_str = text.substr(6).strip_edges()
		speaker_col = Color("#4ecdc4")
		tex = GameManager.get_character_portrait("Ксюша", mood)

	var cur_st: StyleBoxFlat = curator_bar.get_theme_stylebox("panel")
	cur_st.border_color = speaker_col
	if curator_speaker_label:
		curator_speaker_label.text = speaker_str
		curator_speaker_label.add_theme_color_override("font_color", speaker_col)
	curator_status_label.text = body_str
	curator_status_label.add_theme_color_override("font_color", Color("#f1f5f9"))
	if curator_portrait:
		if tex:
			curator_portrait.texture = tex
			curator_portrait.visible = true
		else:
			curator_portrait.visible = false
	curator_bar.modulate.a = 0.0
	curator_bar.visible = true
	if curator_tween: curator_tween.kill()
	curator_tween = create_tween()
	curator_tween.tween_property(curator_bar, "modulate:a", 1.0, 0.3)
	curator_tween.tween_interval(6.0)
	curator_tween.tween_property(curator_bar, "modulate:a", 0.0, 0.5)
	curator_tween.finished.connect(func(): curator_bar.visible = false)


func _hide_curator_bar() -> void:
	if curator_tween: curator_tween.kill()
	curator_bar.visible = false
