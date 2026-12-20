extends Control

signal restart_requested

@onready var document_panel: PanelContainer = $DocumentPanel
@onready var status_info: Label = $DocumentPanel/Margin/VBox/StatusInfo
@onready var stamp: Label = $Stamp
@onready var dialogue_box: PanelContainer = $DialogueBox
@onready var speaker_label: Label = $DialogueBox/Margin/VBox/SpeakerLabel
@onready var text_label: Label = $DialogueBox/Margin/VBox/TextLabel
@onready var prompt_label: Label = $DialogueBox/Margin/VBox/PromptLabel
@onready var action_button: Button = $ActionButton

var doc_header: Label = null
var doc_title: Label = null
var doc_project: Label = null
var doc_details: Label = null
var exam_status_lbl: Label = null

var bg_decor: Control = null
var portrait_rect: TextureRect = null
var is_victory: bool = true
var dialogue_step: int = 0
var is_typing: bool = false
var _has_stamped: bool = false
var text_tween: Tween
var active_script: Array[Dictionary] = []

const COLOR_ROMA = Color("#ff6b6b")
const COLOR_KSYUSHA = Color("#4ecdc4")
const COLOR_SYSTEM = Color("#e0e0e0")

var revelation_dialogue: Array[Dictionary] = [
	{"speaker": "Рома", "mood": "think", "color": COLOR_ROMA, "text": "Помнишь две старые зачётки на полу в кабинете? Нас на самом деле нет внутри этого терминала."},
	{"speaker": "Ксюша", "mood": "neutral", "color": COLOR_KSYUSHA, "text": "Мы появились после того, как ты мельком увидел имена на тех зачётках."},
	{"speaker": "Ксюша", "mood": "talk", "color": COLOR_KSYUSHA, "text": "Всё это обучение — твой собственный внутренний диалог. Мы были образами твоих же решений на каждой развилке."},
	{"speaker": "Рома", "mood": "talk", "color": COLOR_ROMA, "text": "Я — твоя смелость и готовность рисковать, а Ксюша — порядок и внимательность."},
	{"speaker": "Ксюша", "mood": "surprised", "color": COLOR_KSYUSHA, "text": "И вот система дошла до последней страницы твоей электронной зачётки. Смотри на экран..."}
]

var defeat_intro_dialogue: Array[Dictionary] = [
	{"speaker": "Рома", "mood": "surprised", "color": COLOR_ROMA, "text": "Чёрт, поток оборвался прямо на финальном рубеже... Все три попытки сгорели."},
	{"speaker": "Ксюша", "mood": "think", "color": COLOR_KSYUSHA, "text": "Терминал фиксирует ошибки и формирует итоговый протокол. Смотри..."}
]

var victory_dialogue: Array[Dictionary] = [
	{"speaker": "Ксюша", "mood": "happy", "color": COLOR_KSYUSHA, "text": "Кстати, про ту пустую последнюю строчку в зачётках на полу... Не переживай, никто учёбу не завалил."},
	{"speaker": "Рома", "mood": "happy", "color": COLOR_ROMA, "text": "Настоящие Рома и Ксюша выпустились уже давным-давно и оба работают по своей специальности! Просто старые зачётки затерялись в кабинете до сдачи в архив."},
	{"speaker": "Ксюша", "mood": "talk", "color": COLOR_KSYUSHA, "text": "А здесь с тобой всё время говорили твои собственные решения. На каждой развилке ты сам выбирал, каким специалистом станешь."},
	{"speaker": "Рома", "mood": "happy", "color": COLOR_ROMA, "text": "Поздравляем с выпуском и релизом, коллега! Все 4 курса позади — теперь всё в твоих руках."},
	{"speaker": "Система", "mood": "neutral", "color": COLOR_SYSTEM, "text": "[ Зачётная книжка заполнена и передана в архив. Демоэкзамен сдан. ]"}
]

var defeat_dialogue: Array[Dictionary] = [
	{"speaker": "Рома", "mood": "talk", "color": COLOR_ROMA, "text": "Эй, не вешай нос! На пересдачах бывали почти все — главное не закрывать зачётку раньше времени."},
	{"speaker": "Ксюша", "mood": "think", "color": COLOR_KSYUSHA, "text": "Пока ты анализируешь, почему алгоритм зашёл в тупик, и исправляешь ошибки — ты уже становишься сильнее."},
	{"speaker": "Рома", "mood": "happy", "color": COLOR_ROMA, "text": "Выдыхай, собирайся с мыслями и заходи на пересдачу. Мы в тебя верим — в этот раз прорвёшься!"}
]


func _ready() -> void:
	action_button.pressed.connect(_on_action_pressed)
	_setup_ending_visuals()


func _setup_ending_visuals() -> void:
	bg_decor = Control.new()
	bg_decor.name = "BgDecor"
	bg_decor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_decor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_decor.draw.connect(_on_bg_decor_draw)
	add_child(bg_decor)
	var bg_node = get_node_or_null("Background")
	if bg_node:
		move_child(bg_decor, bg_node.get_index() + 1)
	else:
		move_child(bg_decor, 0)

	document_panel.anchor_left = 0.5
	document_panel.anchor_right = 0.5
	document_panel.anchor_top = 0.0
	document_panel.anchor_bottom = 0.0
	document_panel.offset_left = -420.0
	document_panel.offset_right = 420.0
	document_panel.offset_top = 42.0
	document_panel.offset_bottom = 426.0
	document_panel.custom_minimum_size = Vector2(840, 384)

	var doc_st := StyleBoxFlat.new()
	doc_st.bg_color = Color(0.04, 0.07, 0.12, 0.97)
	doc_st.border_color = Color("#38bdf8")
	doc_st.set_border_width_all(2)
	doc_st.border_width_top = 6
	doc_st.set_corner_radius_all(8)
	doc_st.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	doc_st.shadow_size = 18
	document_panel.add_theme_stylebox_override("panel", doc_st)

	var doc_margin = get_node_or_null("DocumentPanel/Margin")
	if doc_margin and doc_margin is MarginContainer:
		doc_margin.add_theme_constant_override("margin_left", 28)
		doc_margin.add_theme_constant_override("margin_right", 28)
		doc_margin.add_theme_constant_override("margin_top", 18)
		doc_margin.add_theme_constant_override("margin_bottom", 16)

	var doc_vbox = get_node_or_null("DocumentPanel/Margin/VBox")
	if doc_vbox and doc_vbox is VBoxContainer:
		doc_vbox.add_theme_constant_override("separation", 9)

	var sep_st := StyleBoxLine.new()
	sep_st.color = Color("#1e3a5f")
	sep_st.thickness = 2
	var doc_sep = get_node_or_null("DocumentPanel/Margin/VBox/HSeparator")
	if doc_sep and doc_sep is HSeparator:
		doc_sep.add_theme_stylebox_override("separator", sep_st)

	doc_header = get_node_or_null("DocumentPanel/Margin/VBox/HeaderLabel")
	if doc_header:
		doc_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		doc_header.add_theme_font_size_override("font_size", 11)
		doc_header.add_theme_color_override("font_color", Color("#7dd3fc"))

	doc_title = get_node_or_null("DocumentPanel/Margin/VBox/TitleLabel")
	if doc_title:
		doc_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		doc_title.add_theme_font_size_override("font_size", 17)
		doc_title.add_theme_color_override("font_color", Color("#f8fafc"))

	doc_project = get_node_or_null("DocumentPanel/Margin/VBox/ProjectNameLabel")
	if doc_project:
		doc_project.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		doc_project.add_theme_font_size_override("font_size", 12)
		doc_project.add_theme_color_override("font_color", Color("#4ecdc4"))

	doc_details = get_node_or_null("DocumentPanel/Margin/VBox/DocDetails")
	if doc_details:
		doc_details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		doc_details.add_theme_font_size_override("font_size", 11)
		doc_details.add_theme_color_override("font_color", Color("#cbd5e1"))
		doc_details.add_theme_constant_override("line_spacing", 5)
		doc_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	if doc_vbox and not doc_vbox.has_node("GradebookTable"):
		var table_box := PanelContainer.new()
		table_box.name = "GradebookTable"
		table_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var table_st := StyleBoxFlat.new()
		table_st.bg_color = Color(0.025, 0.045, 0.085, 0.94)
		table_st.border_color = Color("#1e3a5f")
		table_st.set_border_width_all(1)
		table_st.set_corner_radius_all(6)
		table_box.add_theme_stylebox_override("panel", table_st)

		var table_pad := MarginContainer.new()
		table_pad.add_theme_constant_override("margin_left", 18)
		table_pad.add_theme_constant_override("margin_right", 18)
		table_pad.add_theme_constant_override("margin_top", 10)
		table_pad.add_theme_constant_override("margin_bottom", 10)
		table_box.add_child(table_pad)

		var table_vbox := VBoxContainer.new()
		table_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		table_vbox.add_theme_constant_override("separation", 8)
		table_pad.add_child(table_vbox)

		var courses_list: Array[Array] = [
			["1 КУРС  •  Линейный алгоритм и обход памяти", "[ ЗАЧТЕНО ]", Color("#4ade80")],
			["2 КУРС  •  Ветвление и логические флаги", "[ ЗАЧТЕНО ]", Color("#4ade80")],
			["3 КУРС  •  Циклы (x += 1) и буферизация", "[ ЗАЧТЕНО ]", Color("#4ade80")],
			["4 КУРС  •  Итоговый демоэкзамен (3 билета)", "[ ПРОВЕРКА ]", Color("#fde047")]
		]
		for row_idx in range(courses_list.size()):
			var row_info: Array = courses_list[row_idx]
			var row_box := HBoxContainer.new()
			row_box.add_theme_constant_override("separation", 10)
			table_vbox.add_child(row_box)

			var left_lbl := Label.new()
			left_lbl.text = row_info[0]
			left_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			left_lbl.add_theme_font_size_override("font_size", 11)
			left_lbl.add_theme_color_override("font_color", Color("#e2e8f0"))
			row_box.add_child(left_lbl)

			var right_lbl := Label.new()
			right_lbl.text = row_info[1]
			right_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			right_lbl.add_theme_font_size_override("font_size", 11)
			right_lbl.add_theme_color_override("font_color", row_info[2])
			row_box.add_child(right_lbl)
			if row_idx == 3:
				exam_status_lbl = right_lbl

			if row_idx < 3:
				var r_sep := HSeparator.new()
				var r_sep_st := StyleBoxLine.new()
				r_sep_st.color = Color(0.12, 0.20, 0.32, 0.65)
				r_sep_st.thickness = 1
				r_sep.add_theme_stylebox_override("separator", r_sep_st)
				table_vbox.add_child(r_sep)

		doc_vbox.add_child(table_box)
		doc_vbox.move_child(table_box, status_info.get_index())

	status_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_info.add_theme_font_size_override("font_size", 12)
	status_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	stamp.anchor_left = 0.0
	stamp.anchor_right = 0.0
	stamp.anchor_top = 0.0
	stamp.anchor_bottom = 0.0
	stamp.add_theme_font_size_override("font_size", 15)
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stamp.z_index = 20

	speaker_label.add_theme_font_size_override("font_size", 17)
	text_label.add_theme_font_size_override("font_size", 15)
	text_label.add_theme_constant_override("line_spacing", 6)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt_label.visible = false

	dialogue_box.anchor_left = 0.5
	dialogue_box.anchor_right = 0.5
	dialogue_box.anchor_top = 1.0
	dialogue_box.anchor_bottom = 1.0
	dialogue_box.offset_left = -420.0
	dialogue_box.offset_right = 420.0
	dialogue_box.offset_top = -250.0
	dialogue_box.offset_bottom = -82.0
	dialogue_box.custom_minimum_size = Vector2(840, 168)
	var box_st := StyleBoxFlat.new()
	box_st.bg_color = Color(0.035, 0.055, 0.10, 0.96)
	box_st.border_color = Color("#4ecdc4")
	box_st.set_border_width_all(2)
	box_st.border_width_left = 5
	box_st.set_corner_radius_all(6)
	dialogue_box.add_theme_stylebox_override("panel", box_st)

	var d_margin: MarginContainer = $DialogueBox/Margin
	d_margin.add_theme_constant_override("margin_left", 16)
	d_margin.add_theme_constant_override("margin_right", 20)
	d_margin.add_theme_constant_override("margin_top", 10)
	d_margin.add_theme_constant_override("margin_bottom", 10)
	var vbox: VBoxContainer = $DialogueBox/Margin/VBox
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 10)
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 18)
	d_margin.add_child(hbox)
	portrait_rect = TextureRect.new()
	portrait_rect.custom_minimum_size = Vector2(144, 144)
	portrait_rect.size_flags_vertical = Control.SIZE_FILL
	portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(portrait_rect)
	vbox.reparent(hbox)
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	action_button.anchor_left = 0.5
	action_button.anchor_right = 0.5
	action_button.anchor_top = 1.0
	action_button.anchor_bottom = 1.0
	action_button.offset_left = -220.0
	action_button.offset_right = 220.0
	action_button.offset_top = -64.0
	action_button.offset_bottom = -18.0
	action_button.add_theme_font_size_override("font_size", 12)
	action_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _on_bg_decor_draw() -> void:
	if not bg_decor:
		return
	var w: float = bg_decor.size.x if bg_decor.size.x > 0.0 else 1280.0
	var h: float = bg_decor.size.y if bg_decor.size.y > 0.0 else 720.0
	var grid_col := Color(0.22, 0.45, 0.65, 0.07)
	var step: float = 40.0
	var gx: float = 0.0
	while gx <= w:
		bg_decor.draw_line(Vector2(gx, 0.0), Vector2(gx, h), grid_col, 1.0)
		gx += step
	var gy: float = 0.0
	while gy <= h:
		bg_decor.draw_line(Vector2(0.0, gy), Vector2(w, gy), grid_col, 1.0)
		gy += step
	var corner_col := Color("#34d399") if is_victory else Color("#ef4444")
	corner_col.a = 0.40
	var m: float = 28.0
	var cl: float = 36.0
	bg_decor.draw_line(Vector2(m, m), Vector2(m + cl, m), corner_col, 2.0)
	bg_decor.draw_line(Vector2(m, m), Vector2(m, m + cl), corner_col, 2.0)
	bg_decor.draw_line(Vector2(w - m, m), Vector2(w - m - cl, m), corner_col, 2.0)
	bg_decor.draw_line(Vector2(w - m, m), Vector2(w - m, m + cl), corner_col, 2.0)
	bg_decor.draw_line(Vector2(m, h - m), Vector2(m + cl, h - m), corner_col, 2.0)
	bg_decor.draw_line(Vector2(m, h - m), Vector2(m, h - m - cl), corner_col, 2.0)
	bg_decor.draw_line(Vector2(w - m, h - m), Vector2(w - m - cl, h - m), corner_col, 2.0)
	bg_decor.draw_line(Vector2(w - m, h - m), Vector2(w - m, h - m - cl), corner_col, 2.0)


func _style_action_button(victory_mode: bool) -> void:
	var accent: Color = Color("#34d399") if victory_mode else Color("#ef4444")
	var bg_norm: Color = Color(0.06, 0.20, 0.13, 0.95) if victory_mode else Color(0.24, 0.06, 0.08, 0.95)
	var bg_hov: Color = Color(0.09, 0.28, 0.18, 1.0) if victory_mode else Color(0.32, 0.08, 0.11, 1.0)
	var st_norm := StyleBoxFlat.new()
	st_norm.bg_color = bg_norm
	st_norm.border_color = accent
	st_norm.set_border_width_all(2)
	st_norm.set_corner_radius_all(6)
	st_norm.content_margin_left = 20
	st_norm.content_margin_right = 20
	st_norm.content_margin_top = 12
	st_norm.content_margin_bottom = 12
	var st_hov := st_norm.duplicate()
	st_hov.bg_color = bg_hov
	st_hov.border_color = Color.WHITE
	action_button.add_theme_stylebox_override("normal", st_norm)
	action_button.add_theme_stylebox_override("hover", st_hov)
	action_button.add_theme_stylebox_override("pressed", st_hov)
	action_button.add_theme_color_override("font_color", Color("#ecfdf5") if victory_mode else Color("#fef2f2"))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_advance_dialogue()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_accept"):
		_advance_dialogue()


func show_victory() -> void:
	is_victory = true
	_start_ending_sequence()


func show_defeat() -> void:
	is_victory = false
	_start_ending_sequence()


func _start_ending_sequence() -> void:
	visible = true
	_has_stamped = false
	stamp.visible = false
	action_button.visible = false
	dialogue_box.visible = true
	prompt_label.visible = false
	var doc_st: StyleBoxFlat = document_panel.get_theme_stylebox("panel")
	if doc_st:
		doc_st.border_color = Color("#38bdf8")
	if bg_decor:
		bg_decor.queue_redraw()
	if doc_header:
		doc_header.text = "ЗАЧЁТНАЯ КНИЖКА  •  ИТОГОВАЯ АТТЕСТАЦИЯ"
	if doc_title:
		doc_title.text = "РЕШЕНИЕ АТТЕСТАЦИОННОЙ КОМИССИИ"
	if doc_project:
		doc_project.text = "Дисциплина: Алгоритмизация и логика программирования"
	if doc_details:
		doc_details.text = "Верификация учебных модулей и итогового демоэкзамена"
	if exam_status_lbl:
		exam_status_lbl.text = "[ ПРОВЕРКА ]"
		exam_status_lbl.add_theme_color_override("font_color", Color("#fde047"))
	status_info.text = "Формирование итоговой записи на последней странице..."
	status_info.add_theme_color_override("font_color", Color("#fde047"))

	document_panel.modulate.a = 0.0
	var intro_tw := create_tween()
	intro_tw.tween_property(document_panel, "modulate:a", 1.0, 0.3)

	active_script = revelation_dialogue.duplicate() if is_victory else defeat_intro_dialogue.duplicate()
	dialogue_step = 0
	_display_current_step()


func _advance_dialogue() -> void:
	if is_typing:
		if text_tween: text_tween.kill()
		text_label.visible_ratio = 1.0
		is_typing = false
		return
	dialogue_step += 1
	if dialogue_step < active_script.size():
		_display_current_step()
	else:
		if not _has_stamped:
			_has_stamped = true
			_slam_stamp()
		else:
			action_button.visible = true


func _display_current_step() -> void:
	var line = active_script[dialogue_step]
	var speaker_str: String = line["speaker"]
	var mood_str: String = line.get("mood", "neutral")
	speaker_label.text = speaker_str
	speaker_label.add_theme_color_override("font_color", line["color"])
	var box_st: StyleBoxFlat = dialogue_box.get_theme_stylebox("panel")
	if box_st:
		box_st.border_color = line["color"]
	if portrait_rect:
		var tex: Texture2D = GameManager.get_character_portrait(speaker_str, mood_str)
		if tex:
			portrait_rect.texture = tex
			portrait_rect.visible = true
		else:
			portrait_rect.texture = null
			portrait_rect.visible = false
	text_label.text = line["text"]
	text_label.visible_ratio = 0.0
	is_typing = true
	if text_tween: text_tween.kill()
	text_tween = create_tween()
	text_tween.tween_property(text_label, "visible_ratio", 1.0, line["text"].length() * 0.025)
	text_tween.finished.connect(func(): is_typing = false)
	AudioManager.play_sfx("type_ksyusha" if speaker_str == "Ксюша" else "type_roma")


func _slam_stamp() -> void:
	dialogue_box.visible = false
	var stamp_st := StyleBoxFlat.new()
	stamp_st.set_border_width_all(4)
	stamp_st.set_corner_radius_all(6)
	stamp_st.content_margin_left = 20
	stamp_st.content_margin_right = 20
	stamp_st.content_margin_top = 10
	stamp_st.content_margin_bottom = 10
	if is_victory:
		if doc_title:
			doc_title.text = "ОТМЕТКА О ВЫПУСКЕ И ВЫДАЧЕ ДИПЛОМА"
		if doc_details:
			doc_details.text = "Квалификация присвоена  •  Документ передаётся в архив колледжа"
		if exam_status_lbl:
			exam_status_lbl.text = "[ СДАНО 3/3 ]"
			exam_status_lbl.add_theme_color_override("font_color", Color("#4ade80"))
		status_info.text = "Последняя строка заполнена — выпуск подтверждён!"
		status_info.add_theme_color_override("font_color", Color("#40ff60"))
		stamp.text = "ДИПЛОМ ВЫДАН — РЕЛИЗ ПОДТВЕРЖДЁН"
		stamp.add_theme_color_override("font_color", Color("#33ff44"))
		stamp_st.bg_color = Color(0.04, 0.18, 0.09, 0.90)
		stamp_st.border_color = Color("#34d399")
		action_button.text = "[ ВЫЙТИ В РЕАЛЬНОСТЬ ]"
	else:
		if doc_title:
			doc_title.text = "ОТМЕТКА О ПЕРЕСДАЧЕ ДЕМОЭКЗАМЕНА"
		if doc_details:
			doc_details.text = "Рекомендация: повторить циклы, условия и пошаговую отладку"
		if exam_status_lbl:
			exam_status_lbl.text = "[ ПЕРЕСДАЧА ]"
			exam_status_lbl.add_theme_color_override("font_color", Color("#f87171"))
		status_info.text = "Последняя строка остаётся открытой до пересдачи экзамена."
		status_info.add_theme_color_override("font_color", Color("#ff4444"))
		stamp.text = "СБОЙ СБОРКИ — ОТПРАВЛЕН НА ПЕРЕСДАЧУ"
		stamp.add_theme_color_override("font_color", Color("#ff4444"))
		stamp_st.bg_color = Color(0.22, 0.04, 0.05, 0.90)
		stamp_st.border_color = Color("#ef4444")
		action_button.text = "[ ПЕРЕСДАТЬ ДЕМОЭКЗАМЕН ]"
	stamp.add_theme_stylebox_override("normal", stamp_st)
	_style_action_button(is_victory)

	stamp.visible = true
	stamp.reset_size()
	var center_x: float = (size.x if size.x > 0.0 else 1280.0) * 0.5
	stamp.position = Vector2(center_x - stamp.size.x * 0.5, 290.0 - stamp.size.y * 0.5)
	stamp.pivot_offset = stamp.size * 0.5
	stamp.scale = Vector2(3.2, 3.2)
	stamp.rotation_degrees = -22.0
	stamp.modulate.a = 0.0
	var tw = create_tween().set_parallel(true)
	tw.tween_property(stamp, "scale", Vector2(1.0, 1.0), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(stamp, "rotation_degrees", -6.0, 0.25)
	tw.tween_property(stamp, "modulate:a", 1.0, 0.15)
	await tw.finished

	var doc_st: StyleBoxFlat = document_panel.get_theme_stylebox("panel")
	if doc_st:
		doc_st.border_color = Color("#34d399") if is_victory else Color("#ef4444")
	AudioManager.play_sfx("stamp", 0.02)
	_screen_shake()
	await get_tree().create_timer(0.8).timeout
	dialogue_box.visible = true
	active_script = victory_dialogue.duplicate() if is_victory else defeat_dialogue.duplicate()
	dialogue_step = 0
	_display_current_step()


func _screen_shake() -> void:
	var orig_pos = position
	var shake_tw = create_tween()
	for i in range(5):
		shake_tw.tween_property(self, "position", orig_pos + Vector2(randf_range(-8, 8), randf_range(-6, 6)), 0.03)
	shake_tw.tween_property(self, "position", orig_pos, 0.04)


func _on_action_pressed() -> void:
	visible = false
	restart_requested.emit()
