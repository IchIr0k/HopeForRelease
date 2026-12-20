extends Node2D

signal intro_completed

@onready var player: CharacterBody2D = $Player
@onready var ui_layer: CanvasLayer = $UI
@onready var interaction_label: Label = $UI/InteractionLabel
@onready var dialogue_box: PanelContainer = $UI/DialogueBox
@onready var portrait_rect: TextureRect = $UI/DialogueBox/Margin/HBox/Portrait
@onready var speaker_label: Label = $UI/DialogueBox/Margin/HBox/VBox/Speaker
@onready var text_label: Label = $UI/DialogueBox/Margin/HBox/VBox/Text
@onready var furniture_sprite: Sprite2D = $RoomFurniture
@onready var pc_area = get_node_or_null("DeskStaticBody/PCArea")
@onready var socket_area = get_node_or_null("SocketArea")

var has_noticed_gradebooks: bool = false
var has_cable_connected: bool = false
var is_pc_on: bool = false
var in_dialogue: bool = false
var dialogue_index: int = 0
var nearby_object: String = ""
var default_player_pos: Vector2 = Vector2(640, 440)
var gradebooks_pos: Vector2 = Vector2(560, 345)
var gradebooks_node: Node2D = null
var controls_hint_panel: PanelContainer = null
var controls_tween: Tween
var is_typing: bool = false
var type_tween: Tween

var gradebook_monologue: Array[Dictionary] = [
	{"name": "Студент", "color": Color("#acd3ff"), "text": "Ой, что это... На полу лежат две старые зачётки."},
	{"name": "Студент", "color": Color("#acd3ff"), "text": "Владельцы — «Рома» и «Ксюша». Обложки уже выцвели..."},
	{"name": "Студент", "color": Color("#acd3ff"), "text": "Странно, все семестры закрыты, а самая последняя строчка про аттестацию и диплом — пустая. Будто они так и не выпустились..."},
	{"name": "Студент", "color": Color("#acd3ff"), "text": "Хотя ладно, может просто забыли донести до архива. Мне ещё своё задание делать — пора включить этот ПК."}
]

var student_inner_monologue: Array[Dictionary] = [
	{"name": "Студент", "color": Color("#acd3ff"), "text": "Хм? Экран даже не мигнул."},
	{"name": "Студент", "color": Color("#acd3ff"), "text": "Похоже, он вообще обесточен. Может, сначала проверить розетку слева на стене?"}
]

var story_dialogue: Array[Dictionary] = [
	{"name": "???", "mood": "surprised", "color": Color("#ff6b6b"), "text": "Ого, питание пошло! Привет, первокурсник. Не каждый догадывается начать отладку с розетки."},
	{"name": "Рома", "mood": "happy", "color": Color("#ff6b6b"), "text": "Давай знакомиться: я Рома. Отвечаю тут за практику и смелые решения."},
	{"name": "Ксюша", "mood": "talk", "color": Color("#4ecdc4"), "text": "А я Ксюша. Помогу разобраться с алгоритмами, чтобы они для тебя не казались тёмным лесом."},
	{"name": "Рома", "mood": "talk", "color": Color("#ff6b6b"), "text": "Рома и Ксюша, да — забавное совпадение, правда? Не переживай, сразу зубрить длинный код не придётся."},
	{"name": "Ксюша", "mood": "think", "color": Color("#4ecdc4"), "text": "Любой алгоритм — это просто чёткий порядок шагов. Как ты сейчас: нашёл проблему -> проверил розетку -> запустил ПК."},
	{"name": "Рома", "mood": "happy", "color": Color("#ff6b6b"), "text": "Вот из таких шагов, условий и повторов строится вообще любая программа — от калькулятора до игры."},
	{"name": "Ксюша", "mood": "happy", "color": Color("#4ecdc4"), "text": "В системе открылись 4 курса практики. Начинай с первого — жми Пробел, и поехали разбираться на деле!"}
]

var active_dialogue_array: Array[Dictionary] = []


func _ready() -> void:
	if socket_area and socket_area is Area2D:
		if not socket_area.body_entered.is_connected(_on_cable_area_entered):
			socket_area.body_entered.connect(_on_cable_area_entered)
		if not socket_area.body_exited.is_connected(_on_area_exited):
			socket_area.body_exited.connect(_on_area_exited)
	if pc_area and pc_area is Area2D:
		if not pc_area.body_entered.is_connected(_on_pc_area_entered):
			pc_area.body_entered.connect(_on_pc_area_entered)
		if not pc_area.body_exited.is_connected(_on_area_exited):
			pc_area.body_exited.connect(_on_area_exited)
	_create_floor_gradebooks()
	_create_controls_hint()
	_setup_dialogue_ui()
	reset_room()


func _create_floor_gradebooks() -> void:
	gradebooks_node = Node2D.new()
	gradebooks_node.name = "FloorGradebooks"
	gradebooks_node.position = gradebooks_pos
	add_child(gradebooks_node)
	if player:
		move_child(gradebooks_node, player.get_index())

	var book1 := _make_book_visual(Color("#7f1d1d"), Color("#fca5a5"), Vector2(-8, -4), -0.22)
	var book2 := _make_book_visual(Color("#1e3a8a"), Color("#93c5fd"), Vector2(8, 3), 0.25)
	gradebooks_node.add_child(book1)
	gradebooks_node.add_child(book2)


func _make_book_visual(cover_col: Color, border_col: Color, pos: Vector2, rot: float) -> Control:
	var book := Panel.new()
	book.position = pos - Vector2(13, 9)
	book.size = Vector2(26, 18)
	book.pivot_offset = Vector2(13, 9)
	book.rotation = rot
	book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = cover_col
	st.border_color = border_col
	st.set_border_width_all(1)
	st.set_corner_radius_all(2)
	book.add_theme_stylebox_override("panel", st)
	var pages := ColorRect.new()
	pages.position = Vector2(3, 14)
	pages.size = Vector2(20, 2)
	pages.color = Color("#fef3c7")
	pages.mouse_filter = Control.MOUSE_FILTER_IGNORE
	book.add_child(pages)
	return book


func _create_controls_hint() -> void:
	if not ui_layer:
		return
	controls_hint_panel = PanelContainer.new()
	controls_hint_panel.name = "ControlsHintPanel"
	controls_hint_panel.anchor_left = 0.5
	controls_hint_panel.anchor_right = 0.5
	controls_hint_panel.anchor_top = 0.0
	controls_hint_panel.anchor_bottom = 0.0
	controls_hint_panel.offset_left = -380.0
	controls_hint_panel.offset_right = 380.0
	controls_hint_panel.offset_top = 18.0
	controls_hint_panel.offset_bottom = 64.0
	controls_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls_hint_panel.visible = false

	var cst := StyleBoxFlat.new()
	cst.bg_color = Color(0.03, 0.06, 0.11, 0.94)
	cst.border_color = Color("#38bdf8")
	cst.set_border_width_all(2)
	cst.set_corner_radius_all(6)
	controls_hint_panel.add_theme_stylebox_override("panel", cst)

	var c_margin := MarginContainer.new()
	c_margin.add_theme_constant_override("margin_left", 16)
	c_margin.add_theme_constant_override("margin_right", 16)
	c_margin.add_theme_constant_override("margin_top", 8)
	c_margin.add_theme_constant_override("margin_bottom", 8)
	controls_hint_panel.add_child(c_margin)

	var c_lbl := Label.new()
	c_lbl.text = "Управление: стрелки (← ↑ ↓ →)   |   Взаимодействие / далее: [Пробел]"
	c_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	c_lbl.add_theme_font_size_override("font_size", 11)
	c_lbl.add_theme_color_override("font_color", Color("#e2e8f0"))
	if ResourceLoader.exists("res://assets/fonts/PressStart2P-Regular.ttf"):
		c_lbl.add_theme_font_override("font", load("res://assets/fonts/PressStart2P-Regular.ttf"))
	c_margin.add_child(c_lbl)

	ui_layer.add_child(controls_hint_panel)


func _show_controls_hint() -> void:
	if not controls_hint_panel:
		return
	if controls_tween:
		controls_tween.kill()
	controls_hint_panel.modulate.a = 0.0
	controls_hint_panel.visible = true
	controls_tween = create_tween()
	controls_tween.tween_property(controls_hint_panel, "modulate:a", 1.0, 0.35)
	controls_tween.tween_interval(6.5)
	controls_tween.tween_property(controls_hint_panel, "modulate:a", 0.0, 0.6)
	controls_tween.finished.connect(func(): controls_hint_panel.visible = false)


func _setup_dialogue_ui() -> void:
	if dialogue_box:
		dialogue_box.anchor_left = 0.5
		dialogue_box.anchor_right = 0.5
		dialogue_box.anchor_top = 1.0
		dialogue_box.anchor_bottom = 1.0
		dialogue_box.offset_left = -420.0
		dialogue_box.offset_right = 420.0
		dialogue_box.offset_top = -182.0
		dialogue_box.offset_bottom = -20.0
		var box_st := StyleBoxFlat.new()
		box_st.bg_color = Color(0.035, 0.055, 0.10, 0.94)
		box_st.border_color = Color("#38bdf8")
		box_st.set_border_width_all(2)
		box_st.border_width_left = 5
		box_st.set_corner_radius_all(6)
		dialogue_box.add_theme_stylebox_override("panel", box_st)
	var margin = get_node_or_null("UI/DialogueBox/Margin")
	if margin and margin is MarginContainer:
		margin.add_theme_constant_override("margin_left", 16)
		margin.add_theme_constant_override("margin_right", 20)
		margin.add_theme_constant_override("margin_top", 10)
		margin.add_theme_constant_override("margin_bottom", 10)
	var hbox = get_node_or_null("UI/DialogueBox/Margin/HBox")
	if hbox and hbox is HBoxContainer:
		hbox.add_theme_constant_override("separation", 18)
	if portrait_rect:
		portrait_rect.custom_minimum_size = Vector2(142, 142)
		portrait_rect.size_flags_vertical = Control.SIZE_FILL
		portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var vbox = get_node_or_null("UI/DialogueBox/Margin/HBox/VBox")
	if vbox and vbox is VBoxContainer:
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 10)
	if speaker_label:
		speaker_label.add_theme_font_size_override("font_size", 17)
	if text_label:
		text_label.add_theme_font_size_override("font_size", 15)
		text_label.add_theme_constant_override("line_spacing", 6)
		text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func reset_room() -> void:
	has_noticed_gradebooks = false
	has_cable_connected = false
	is_pc_on = false
	in_dialogue = false
	dialogue_index = 0
	nearby_object = ""
	is_typing = false
	if type_tween: type_tween.kill()
	if controls_tween: controls_tween.kill()
	if gradebooks_node: gradebooks_node.visible = true
	if furniture_sprite and ResourceLoader.exists("res://locations/room_setup_step1.png"):
		furniture_sprite.texture = load("res://locations/room_setup_step1.png")
	if player:
		player.position = default_player_pos
		player.set_physics_process(true)
	if ui_layer: ui_layer.visible = true
	if dialogue_box: dialogue_box.visible = false
	if interaction_label:
		interaction_label.text = ""
		interaction_label.visible = false
	if controls_hint_panel:
		controls_hint_panel.visible = false
	if visible:
		_show_controls_hint()


func _process(_delta: float) -> void:
	if in_dialogue:
		if Input.is_action_just_pressed("ui_accept"): _handle_dialogue_input()
		return
	if not has_noticed_gradebooks and player:
		if player.position.distance_to(gradebooks_pos) < 72.0 or player.position.y <= 355.0:
			has_noticed_gradebooks = true
			active_dialogue_array = gradebook_monologue
			_start_dialogue_sequence()
			return
	if Input.is_action_just_pressed("ui_accept"): _interact()


func _interact() -> void:
	match nearby_object:
		"cable":
			if not has_cable_connected:
				has_cable_connected = true
				AudioManager.play_sfx("cable")
				if furniture_sprite and ResourceLoader.exists("res://locations/room_setup_step2.png"):
					furniture_sprite.texture = load("res://locations/room_setup_step2.png")
				_show_message("Шнур питания подключён к розетке!")
			else:
				_show_message("Шнур уже подключён.")
		"pc":
			if not has_cable_connected:
				active_dialogue_array = student_inner_monologue
				_start_dialogue_sequence()
			elif has_cable_connected and not is_pc_on:
				is_pc_on = true
				AudioManager.play_sfx("pc_on", 0.0)
				interaction_label.visible = false
				active_dialogue_array = story_dialogue
				_start_dialogue_sequence()


func _show_message(text: String) -> void:
	interaction_label.text = text
	interaction_label.visible = true
	await get_tree().create_timer(2.0).timeout
	if not in_dialogue and nearby_object == "":
		interaction_label.visible = false


func _start_dialogue_sequence() -> void:
	in_dialogue = true
	player.set_physics_process(false)
	interaction_label.visible = false
	var anim = player.get_node_or_null("AnimatedSprite2D")
	if anim:
		var dir_str = player.get("last_facing_dir")
		if dir_str and active_dialogue_array == gradebook_monologue:
			anim.play("idle_" + str(dir_str))
		else:
			anim.play("idle_up")
	dialogue_index = 0
	if ui_layer: ui_layer.visible = true
	if dialogue_box: dialogue_box.visible = true
	_display_dialogue_line()


func _handle_dialogue_input() -> void:
	if is_typing:
		if type_tween: type_tween.kill()
		text_label.visible_ratio = 1.0
		is_typing = false
	else:
		dialogue_index += 1
		if dialogue_index < active_dialogue_array.size():
			_display_dialogue_line()
		else:
			ui_layer.visible = false
			dialogue_box.visible = false
			in_dialogue = false
			player.set_physics_process(true)
			nearby_object = ""
			interaction_label.visible = false
			if active_dialogue_array == story_dialogue:
				intro_completed.emit()


func _display_dialogue_line() -> void:
	if type_tween: type_tween.kill()
	var line = active_dialogue_array[dialogue_index]
	var speaker_str: String = line["name"]
	speaker_label.text = speaker_str
	speaker_label.add_theme_color_override("font_color", line["color"])
	if dialogue_box:
		var box_st: StyleBoxFlat = dialogue_box.get_theme_stylebox("panel")
		if box_st:
			box_st.border_color = line["color"]
	if portrait_rect:
		var mood_str: String = line.get("mood", "neutral")
		var tex: Texture2D = GameManager.get_character_portrait(speaker_str, mood_str)
		if tex:
			portrait_rect.texture = tex
			portrait_rect.visible = true
			if speaker_str == "???":
				portrait_rect.modulate = Color(0.20, 0.24, 0.34, 1.0)
			else:
				portrait_rect.modulate = Color.WHITE
		else:
			portrait_rect.texture = null
			portrait_rect.visible = false
	text_label.visible_ratio = 0.0
	text_label.text = line["text"]
	is_typing = true
	type_tween = create_tween()
	type_tween.tween_property(text_label, "visible_ratio", 1.0, line["text"].length() * 0.025)
	type_tween.finished.connect(func(): is_typing = false)
	AudioManager.play_sfx("type_ksyusha" if speaker_str == "Ксюша" else ("type_roma" if speaker_str in ["Рома", "???"] else "type_student"))


func _on_cable_area_entered(body):
	if body == player:
		nearby_object = "cable"
		interaction_label.text = "[Пробел] Подключить провод к розетке" if not has_cable_connected else "Провод подключён"
		interaction_label.visible = true


func _on_pc_area_entered(body):
	if body == player:
		nearby_object = "pc"
		interaction_label.text = "[Пробел] Включить компьютер"
		interaction_label.visible = true


func _on_area_exited(body):
	if body == player:
		nearby_object = ""
		interaction_label.visible = false
