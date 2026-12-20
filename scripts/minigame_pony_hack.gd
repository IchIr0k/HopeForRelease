extends Control

signal game_completed
signal exam_stage_cleared(remaining_lives: int)
signal game_lost
signal return_to_map

@onready var bg_texture_rect: TextureRect = $Background
@onready var btn_back: Button = $TopBar/BtnBack
@onready var title_label: Label = $TopBar/TitleLabel
@onready var status_label: Label = $TopBar/StatusLabel
@onready var key_badge: Label = $TopBar/KeyBadge
@onready var grid_area: Control = $GridArea
@onready var control_panel: PanelContainer = $ControlPanel
@onready var tray_title: Label = $ControlPanel/Margin/VBox/TrayTitle
@onready var tray_slots_area: Control = $ControlPanel/Margin/VBox/TraySlotsArea
@onready var btn_run: Button = $ControlPanel/Margin/VBox/BtnRun
@onready var btn_stop: Button = $ControlPanel/Margin/VBox/BtnRow/BtnStop
@onready var btn_clear: Button = $ControlPanel/Margin/VBox/BtnRow/BtnClear
@onready var hint_panel: PanelContainer = $HintPanel
@onready var hint_label: Label = $HintPanel/HintMargin/HintLabel
@onready var blocks_layer: Control = $BlocksLayer

const CELL_W: float = 116.0
const CELL_H: float = 48.0
const CELL_GAP_X: float = 10.0
const CELL_GAP_Y: float = 10.0
const HEADER_H: float = 24.0
const GUTTER_W: float = 44.0
const MAX_STEPS: int = 45

var levels_data: Dictionary = {
	"c1_1": {
		"title": "1 курс: Линейный путь и обход сбоев",
		"hint": "Ксюша: Ставь зелёные стрелки в [ + ], чтобы обойти ошибки [!] ERR и дойти до ВЫХОД. Справа: ЗАПУСК, СТОП и СБРОС.",
		"start_pos": Vector2i(0, 0),
		"start_dir": Vector2i.DOWN,
		"inventory": ["RIGHT", "UP", "RIGHT", "DOWN"],
		"grid": [
			["ST", "..", "__", "CD", "__"],
			["CD", "..", "CD", "..", "CD"],
			["__", "CD", "__", "..", "CD"],
			["ER", "..", "ER", "..", "CD"],
			["..", "..", "..", "..", "EX"]
		],
		"code_names": {
			Vector2i(0, 1): "init();", Vector2i(1, 2): "bus();", Vector2i(2, 1): "ram();",
			Vector2i(3, 0): "jmp();", Vector2i(4, 1): "load();", Vector2i(4, 2): "run();",
			Vector2i(4, 3): "ok();", Vector2i(0, 3): "[!] ERR", Vector2i(2, 3): "[!] ERR"
		}
	},
	"c2_top_2": {
		"title": "2 курс: Условие доступа (Ключ и Замок)",
		"hint": "Рома: Новые блоки — [K] КЛЮЧ и [X] ЗАМОК! Это как условие «if»: пока не возьмёшь ключ, замок не пропустит к выходу.",
		"start_pos": Vector2i(2, 0),
		"start_dir": Vector2i.DOWN,
		"inventory": ["LEFT", "DOWN", "RIGHT", "UP"],
		"grid": [
			["..", "..", "ST", "..", ".."],
			["..", "..", "CD", "..", "EX"],
			["__", "CD", "__", "ER", "LK"],
			["KY", "..", "CD", "ER", "CD"],
			["__", "CD", "CD", "CD", "__"]
		],
		"code_names": {
			Vector2i(2, 1): "auth();", Vector2i(1, 2): "go_l();", Vector2i(2, 3): "fail();",
			Vector2i(1, 4): "lib();", Vector2i(2, 4): "chk();", Vector2i(3, 4): "go_r();",
			Vector2i(4, 3): "open();", Vector2i(3, 2): "[!] ERR", Vector2i(3, 3): "[!] ERR"
		}
	},
	"c3_bot_2": {
		"title": "3 курс: Цикл со счётчиком",
		"hint": "Ксюша: Цикл! Блок «x+=1» прибавляет 1 к счётчику, а «x>=3» при x=3 выпустит поток по стрелке к выходу.",
		"start_pos": Vector2i(0, 0),
		"start_dir": Vector2i.DOWN,
		"inventory": ["DOWN", "RIGHT", "UP", "LEFT"],
		"gate_dirs": { Vector2i(2, 2): Vector2i.RIGHT },
		"grid": [
			["ST", "..", "..", "..", ".."],
			["__", "CD", "__", "..", ".."],
			["IN", "..", "G3", "CD", "EX"],
			["CD", "..", "CD", "..", ".."],
			["__", "CD", "__", "..", ".."]
		],
		"code_names": {
			Vector2i(1, 1): "back();", Vector2i(0, 3): "step();", Vector2i(1, 4): "next();",
			Vector2i(2, 3): "up();", Vector2i(3, 2): "exit();"
		}
	},
	"c3_top_1": {
		"title": "3 курс: Цикл и переход через портал",
		"hint": "Рома: Портал «<> ПОРТ A» переносит поток во второй такой же блок! Сделай цикл x+=1 до x=3 — и прыгай за ключом.",
		"start_pos": Vector2i(0, 0),
		"start_dir": Vector2i.DOWN,
		"inventory": ["DOWN", "RIGHT", "UP", "LEFT", "DOWN"],
		"gate_dirs": { Vector2i(2, 2): Vector2i.RIGHT },
		"grid": [
			["ST", "..", "..", "PA", "__"],
			["__", "CD", "__", "..", "CD"],
			["IN", "..", "G3", "PA", "KY"],
			["CD", "..", "CD", "..", "LK"],
			["__", "CD", "__", "..", "EX"]
		],
		"code_names": {
			Vector2i(1, 1): "back();", Vector2i(0, 3): "step();", Vector2i(1, 4): "next();",
			Vector2i(2, 3): "up();", Vector2i(4, 1): "get();"
		}
	},
	"c4_exam_1": {
		"title": "Демоэкзамен (1 из 3): Цикл и портал",
		"hint": "Студент: Странно... А где Ксюша и Рома? Почему они замолчали? Ладно, попробую сам построить цикл до x=2 и выйти через портал.",
		"is_exam": true,
		"start_pos": Vector2i(4, 0),
		"start_dir": Vector2i.DOWN,
		"inventory": ["DOWN", "LEFT", "UP", "RIGHT", "DOWN"],
		"gate_dirs": { Vector2i(2, 2): Vector2i.LEFT },
		"grid": [
			["PA", "..", "..", "..", "ST"],
			["CD", "..", "__", "CD", "__"],
			["CD", "__", "G2", "..", "IN"],
			["CD", "PA", "CD", "..", "CD"],
			["EX", "..", "__", "CD", "__"]
		],
		"code_names": {
			Vector2i(3, 1): "go();", Vector2i(4, 3): "dn();", Vector2i(3, 4): "lf();",
			Vector2i(2, 3): "up();", Vector2i(0, 1): "a();", Vector2i(0, 2): "b();", Vector2i(0, 3): "c();"
		}
	},
	"c4_exam_3": {
		"title": "Демоэкзамен (3 из 3): Финальный билет",
		"hint": "Студент: Их всё ещё нет... Значит, надо справиться самому!",
		"is_exam": true,
		"has_boss_hand": true,
		"start_pos": Vector2i(0, 0),
		"start_dir": Vector2i.DOWN,
		"inventory": ["RIGHT", "DOWN", "RIGHT", "DOWN", "LEFT"],
		"grid": [
			["ST", "..", "..", "PA", "__"],
			["__", "CD", "__", "..", "CD"],
			["CD", "..", "KY", "PB", "__"],
			["ER", "ER", "__", "PA", "ER"],
			["EX", "LK", "PB", "ER", ".."]
		],
		"code_names": {
			Vector2i(1, 1): "mod1();", Vector2i(0, 2): "trap();", Vector2i(4, 1): "b1();",
			Vector2i(0, 3): "[!] ERR", Vector2i(1, 3): "[!] ERR",
			Vector2i(4, 3): "[!] ERR", Vector2i(3, 4): "[!] ERR"
		}
	}
}

var current_node_id: String = "c1_1"
var active_level: Dictionary = {}
var cell_panels: Dictionary = {}
var slot_occupants: Dictionary = {}
var draggable_blocks: Array[Control] = []
var dragged_block: Control = null
var drag_offset: Vector2 = Vector2.ZERO
var is_simulating: bool = false
var is_paused: bool = false
var sim_token: int = 0
var has_key: bool = false
var loop_x: int = 0
var current_ptr_pos: Vector2i = Vector2i(-1, -1)
var pointer_node: Panel = null
var active_line_bar: Panel = null
var gutter_arrow: Label = null
var legend_lbl: Label = null
var hint_portrait: TextureRect = null
var hint_speaker_label: Label = null
var is_exam_mode: bool = false
var exam_lives: int = 3
var boss_hand_node: Control = null
var _boss_cursor_seen: bool = false
var boss_hand_enabled: bool = false
var boss_timer: float = 0.0
var is_boss_acting: bool = false
var mode_overlay: Control = null


func _ready() -> void:
	btn_back.pressed.connect(_on_back_pressed)
	btn_run.pressed.connect(_on_run_pause_pressed)
	btn_stop.pressed.connect(_stop_simulation)
	btn_clear.pressed.connect(_clear_all_blocks)
	var bg_path = "res://locations/hack_bg.png"
	if bg_texture_rect.texture == null and ResourceLoader.exists(bg_path):
		bg_texture_rect.texture = load(bg_path)
	_fix_ui_bounds_and_fonts()
	_hide_stray_placeholder_labels()
	if not tray_slots_area.item_rect_changed.is_connected(_realign_tray_blocks):
		tray_slots_area.item_rect_changed.connect(_realign_tray_blocks)
	if not control_panel.item_rect_changed.is_connected(_realign_tray_blocks):
		control_panel.item_rect_changed.connect(_realign_tray_blocks)
	visibility_changed.connect(func():
		if visible:
			call_deferred("_realign_tray_blocks")
	)
	_create_pointer_node()
	_create_boss_hand()
	_create_mode_overlay()
	setup_level("c1_1")


func _hide_stray_placeholder_labels() -> void:
	for node in find_children("*", "Label", true, false):
		if node != hint_label and node is Label and "Подсказка" in node.text:
			node.visible = false


func _fix_ui_bounds_and_fonts() -> void:
	title_label.offset_left = -360
	title_label.offset_right = 360
	title_label.add_theme_font_size_override("font_size", 12)
	status_label.offset_left = -430
	status_label.offset_right = 430
	status_label.add_theme_font_size_override("font_size", 10)
	key_badge.offset_left = -250
	key_badge.add_theme_font_size_override("font_size", 10)
	btn_back.add_theme_font_size_override("font_size", 10)
	btn_back.text = "← КАРТА"
	tray_title.text = "БЛОКИ (ТЯНИ В СЛОТЫ):"
	tray_title.add_theme_font_size_override("font_size", 10)
	tray_slots_area.custom_minimum_size = Vector2(340, 155)
	btn_run.custom_minimum_size = Vector2(0, 38)
	btn_run.add_theme_font_size_override("font_size", 11)
	btn_stop.custom_minimum_size = Vector2(0, 32)
	btn_stop.add_theme_font_size_override("font_size", 10)
	btn_stop.text = "[] СТОП"
	btn_clear.custom_minimum_size = Vector2(0, 32)
	btn_clear.add_theme_font_size_override("font_size", 10)
	btn_clear.text = "<< СБРОС"
	var vbox = $ControlPanel/Margin/VBox
	vbox.add_theme_constant_override("separation", 8)
	if not vbox.has_node("LegendLabel"):
		legend_lbl = Label.new()
		legend_lbl.name = "LegendLabel"
		legend_lbl.text = "[K] Ключ  [X] Замок  <> Порт\nx+=1 Цикл  if Выход"
		legend_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		legend_lbl.add_theme_font_size_override("font_size", 9)
		legend_lbl.add_theme_color_override("font_color", Color("#7c93ad"))
		vbox.add_child(legend_lbl)
	hint_panel.offset_top = -184
	hint_panel.offset_bottom = -38
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.add_theme_font_size_override("font_size", 14)
	hint_label.add_theme_constant_override("line_spacing", 5)
	var hst = StyleBoxFlat.new()
	hst.bg_color = Color(0.03, 0.055, 0.10, 0.95)
	hst.border_color = Color("#38bdf8")
	hst.set_border_width_all(2)
	hst.border_width_left = 5
	hst.set_corner_radius_all(6)
	hint_panel.add_theme_stylebox_override("panel", hst)

	var hint_margin: MarginContainer = $HintPanel/HintMargin
	hint_margin.add_theme_constant_override("margin_left", 16)
	hint_margin.add_theme_constant_override("margin_right", 20)
	hint_margin.add_theme_constant_override("margin_top", 10)
	hint_margin.add_theme_constant_override("margin_bottom", 10)
	var h_hbox := HBoxContainer.new()
	h_hbox.add_theme_constant_override("separation", 18)
	hint_margin.add_child(h_hbox)
	hint_portrait = TextureRect.new()
	hint_portrait.custom_minimum_size = Vector2(124, 124)
	hint_portrait.size_flags_vertical = Control.SIZE_FILL
	hint_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hint_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hint_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h_hbox.add_child(hint_portrait)

	var hint_vbox := VBoxContainer.new()
	hint_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_vbox.size_flags_vertical = Control.SIZE_FILL
	hint_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hint_vbox.add_theme_constant_override("separation", 8)
	h_hbox.add_child(hint_vbox)

	hint_speaker_label = Label.new()
	hint_speaker_label.name = "HintSpeakerLabel"
	hint_speaker_label.add_theme_font_size_override("font_size", 16)
	hint_speaker_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_vbox.add_child(hint_speaker_label)

	hint_speaker_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hint_label.reparent(hint_vbox)
	hint_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN


func _create_mode_overlay() -> void:
	mode_overlay = Control.new()
	mode_overlay.name = "BossModeOverlay"
	mode_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mode_overlay.z_index = 120
	mode_overlay.visible = false
	add_child(mode_overlay)

	var bg_dim := ColorRect.new()
	bg_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_dim.color = Color(0.01, 0.02, 0.05, 0.84)
	mode_overlay.add_child(bg_dim)

	var card := PanelContainer.new()
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -350.0
	card.offset_right = 350.0
	card.offset_top = -195.0
	card.offset_bottom = 195.0
	var card_st := StyleBoxFlat.new()
	card_st.bg_color = Color(0.035, 0.055, 0.10, 0.98)
	card_st.border_color = Color("#38bdf8")
	card_st.set_border_width_all(2)
	card_st.border_width_top = 6
	card_st.set_corner_radius_all(8)
	card_st.shadow_color = Color(0.0, 0.0, 0.0, 0.7)
	card_st.shadow_size = 20
	card.add_theme_stylebox_override("panel", card_st)
	mode_overlay.add_child(card)

	var m_pad := MarginContainer.new()
	m_pad.add_theme_constant_override("margin_left", 26)
	m_pad.add_theme_constant_override("margin_right", 26)
	m_pad.add_theme_constant_override("margin_top", 20)
	m_pad.add_theme_constant_override("margin_bottom", 22)
	card.add_child(m_pad)

	var m_vbox := VBoxContainer.new()
	m_vbox.add_theme_constant_override("separation", 12)
	m_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	m_pad.add_child(m_vbox)

	var hdr_tag := Label.new()
	hdr_tag.text = "[ ФИНАЛ  •  БИЛЕТ 3 ИЗ 3 ]"
	hdr_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr_tag.add_theme_font_size_override("font_size", 10)
	hdr_tag.add_theme_color_override("font_color", Color("#7dd3fc"))
	m_vbox.add_child(hdr_tag)

	var m_title := Label.new()
	m_title.text = "ВЫБОР РЕЖИМА ИСПЫТАНИЯ"
	m_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	m_title.add_theme_font_size_override("font_size", 15)
	m_title.add_theme_color_override("font_color", Color("#fde047"))
	m_vbox.add_child(m_title)

	var h_sep := HSeparator.new()
	var sep_st := StyleBoxLine.new()
	sep_st.color = Color("#1e293b")
	sep_st.thickness = 2
	h_sep.add_theme_stylebox_override("separator", sep_st)
	m_vbox.add_child(h_sep)

	var m_desc := Label.new()
	m_desc.text = "Терминал нестабилен. Выбери, как сдавать финальный билет:"
	m_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	m_desc.add_theme_font_size_override("font_size", 11)
	m_desc.add_theme_color_override("font_color", Color("#cbd5e1"))
	m_vbox.add_child(m_desc)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 18)
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	m_vbox.add_child(btn_row)

	var btn_easy := _build_mode_card_button(
		"СПОКОЙНАЯ СБОРКА",
		"ЛЁГКИЙ РЕЖИМ",
		"• Без курсора сбоя\n• Блоки стоят на месте\n• Можно думать без спешки",
		Color("#34d399"),
		Color(0.05, 0.16, 0.12, 0.96),
		Color("#a7f3d0")
	)
	btn_easy.pressed.connect(func(): _select_final_mode(false))
	btn_row.add_child(btn_easy)

	var btn_hard := _build_mode_card_button(
		"СТРЕСС-ТЕСТ СРЕДЫ",
		"СЛОЖНЫЙ РЕЖИМ",
		"• Вирусный курсор активен\n• Перетаскивает стрелки\n• Лови момент на || ПАУЗЕ",
		Color("#ef4444"),
		Color(0.18, 0.05, 0.07, 0.96),
		Color("#fecaca")
	)
	btn_hard.pressed.connect(func(): _select_final_mode(true))
	btn_row.add_child(btn_hard)


func _build_mode_card_button(tag_txt: String, title_txt: String, body_txt: String, accent: Color, bg_col: Color, body_col: Color) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(305, 195)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var st_norm := StyleBoxFlat.new()
	st_norm.bg_color = bg_col
	st_norm.border_color = accent
	st_norm.set_border_width_all(2)
	st_norm.border_width_top = 4
	st_norm.set_corner_radius_all(6)

	var st_hov := st_norm.duplicate()
	st_hov.bg_color = bg_col.lightened(0.08)
	st_hov.border_color = Color.WHITE

	btn.add_theme_stylebox_override("normal", st_norm)
	btn.add_theme_stylebox_override("hover", st_hov)
	btn.add_theme_stylebox_override("pressed", st_hov)
	btn.add_theme_stylebox_override("focus", st_hov)

	var pad := MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", 16)
	pad.add_theme_constant_override("margin_right", 16)
	pad.add_theme_constant_override("margin_top", 14)
	pad.add_theme_constant_override("margin_bottom", 14)
	btn.add_child(pad)

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 10)
	pad.add_child(box)

	var tag_lbl := Label.new()
	tag_lbl.text = tag_txt
	tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag_lbl.add_theme_font_size_override("font_size", 9)
	tag_lbl.add_theme_color_override("font_color", accent)
	box.add_child(tag_lbl)

	var ttl_lbl := Label.new()
	ttl_lbl.text = title_txt
	ttl_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttl_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ttl_lbl.add_theme_font_size_override("font_size", 13)
	ttl_lbl.add_theme_color_override("font_color", Color.WHITE)
	box.add_child(ttl_lbl)

	var body_lbl := Label.new()
	body_lbl.text = body_txt
	body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	body_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body_lbl.add_theme_font_size_override("font_size", 10)
	body_lbl.add_theme_color_override("font_color", body_col)
	body_lbl.add_theme_constant_override("line_spacing", 6)
	box.add_child(body_lbl)

	var cta_lbl := Label.new()
	cta_lbl.text = "[ ВЫБРАТЬ ]"
	cta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cta_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cta_lbl.add_theme_font_size_override("font_size", 10)
	cta_lbl.add_theme_color_override("font_color", accent)
	box.add_child(cta_lbl)

	return btn


func _select_final_mode(use_boss_hand: bool) -> void:
	boss_hand_enabled = use_boss_hand
	_boss_cursor_seen = false
	boss_timer = 0.0
	is_boss_acting = false
	if boss_hand_node:
		boss_hand_node.visible = false
	if mode_overlay:
		mode_overlay.visible = false
	if hint_panel:
		hint_panel.visible = true
	if boss_hand_enabled:
		title_label.text = "Демоэкзамен (3 из 3): Сложный режим"
	else:
		title_label.text = "Демоэкзамен (3 из 3): Лёгкий режим"
	_set_hint_text("Студент: Их всё ещё нет... Ладно, последний рывок! Спокойно соберу маршрут до диплома.")


func start_exam_stage(stage_id: String, lives: int) -> void:
	is_exam_mode = true
	exam_lives = lives
	setup_level(stage_id)


func setup_level(node_id: String) -> void:
	_stop_simulation()
	current_node_id = node_id
	if not node_id.begins_with("c4_"): is_exam_mode = false
	active_level = levels_data.get(node_id, levels_data["c1_1"])
	title_label.text = active_level["title"]
	_set_hint_text(active_level["hint"])
	boss_hand_enabled = active_level.get("has_boss_hand", false)
	_boss_cursor_seen = false
	boss_timer = 0.0
	is_boss_acting = false
	if boss_hand_node: boss_hand_node.visible = false
	if mode_overlay:
		mode_overlay.visible = boss_hand_enabled
		if mode_overlay.visible:
			mode_overlay.move_to_front()
	if hint_panel:
		hint_panel.visible = not (mode_overlay and mode_overlay.visible)
	_build_grid_visuals()
	_build_inventory_blocks()
	_reset_simulation_visuals()


func _set_hint_text(txt: String) -> void:
	var speaker_str: String = "Система"
	var body_str: String = txt
	var speaker_col: Color = Color("#fbbf24")
	var tex: Texture2D = null

	if txt.begins_with("Рома:"):
		speaker_str = "Рома"
		body_str = txt.substr(5).strip_edges()
		speaker_col = Color("#ff6b6b")
		tex = GameManager.get_character_portrait("Рома", "talk")
	elif txt.begins_with("Ксюша:"):
		speaker_str = "Ксюша"
		body_str = txt.substr(6).strip_edges()
		speaker_col = Color("#4ecdc4")
		var k_mood: String = "think" if "Цикл" in body_str or "цикл" in body_str else "talk"
		tex = GameManager.get_character_portrait("Ксюша", k_mood)
	elif txt.begins_with("Студент:"):
		speaker_str = "Студент"
		body_str = txt.substr(8).strip_edges()
		speaker_col = Color("#acd3ff")

	var hst: StyleBoxFlat = hint_panel.get_theme_stylebox("panel")
	hst.border_color = speaker_col
	if hint_speaker_label:
		hint_speaker_label.text = speaker_str
		hint_speaker_label.add_theme_color_override("font_color", speaker_col)
	hint_label.text = body_str
	hint_label.add_theme_color_override("font_color", Color("#f1f5f9"))
	if hint_portrait:
		if tex:
			hint_portrait.texture = tex
			hint_portrait.visible = true
		else:
			hint_portrait.visible = false


func _create_pointer_node() -> void:
	pointer_node = Panel.new()
	pointer_node.custom_minimum_size = Vector2(CELL_W + 6, CELL_H + 6)
	pointer_node.size = pointer_node.custom_minimum_size
	pointer_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pointer_node.visible = false
	var p_style = StyleBoxFlat.new()
	p_style.bg_color = Color(0.2, 0.85, 1.0, 0.14)
	p_style.border_color = Color("#38bdf8")
	p_style.set_border_width_all(2)
	p_style.set_corner_radius_all(4)
	pointer_node.add_theme_stylebox_override("panel", p_style)
	blocks_layer.add_child(pointer_node)


func _create_boss_hand() -> void:
	boss_hand_node = Control.new()
	boss_hand_node.size = Vector2(56, 84)
	boss_hand_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_hand_node.z_index = 90
	boss_hand_node.visible = false

	var custom_cursor_path = "res://assets/boss_cursor.png"
	if ResourceLoader.exists(custom_cursor_path):
		var tex = TextureRect.new()
		tex.texture = load(custom_cursor_path)
		tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		boss_hand_node.add_child(tex)
	else:
		var cursor_canvas := Control.new()
		cursor_canvas.size = Vector2(56, 76)
		cursor_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cursor_canvas.draw.connect(func(): _on_boss_cursor_draw(cursor_canvas))
		boss_hand_node.add_child(cursor_canvas)
		cursor_canvas.queue_redraw()

		var tag_bg := Panel.new()
		tag_bg.position = Vector2(18, 50)
		tag_bg.size = Vector2(52, 18)
		tag_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tst := StyleBoxFlat.new()
		tst.bg_color = Color(0.22, 0.04, 0.06, 0.92)
		tst.border_color = Color("#ef4444")
		tst.set_border_width_all(1)
		tst.set_corner_radius_all(3)
		tag_bg.add_theme_stylebox_override("panel", tst)
		boss_hand_node.add_child(tag_bg)

		var tag := Label.new()
		tag.text = "СБОЙ"
		tag.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tag.add_theme_color_override("font_color", Color("#fca5a5"))
		tag.add_theme_font_size_override("font_size", 8)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag_bg.add_child(tag)

	blocks_layer.add_child(boss_hand_node)


func _on_boss_cursor_draw(canvas: Control) -> void:
	var cursor_rows: Array[String] = [
		"#           ",
		"##          ",
		"#.#         ",
		"#..#        ",
		"#...#       ",
		"#....#      ",
		"#.....#     ",
		"#......#    ",
		"#.......#   ",
		"#........#  ",
		"#.........# ",
		"#......#####",
		"#...#..#    ",
		"#..# #..#   ",
		"#.#  #..#   ",
		"##    #..#  ",
		"#     #..#  ",
		"       ##   "
	]
	var px: float = 4.0
	var shadow_col := Color(0.95, 0.18, 0.24, 0.50)
	var outline_col := Color("#0a0a0f")
	var fill_col := Color("#fff1f2")

	for r_idx in range(cursor_rows.size()):
		var row_str: String = cursor_rows[r_idx]
		for c_idx in range(row_str.length()):
			var cell_sym: String = row_str[c_idx]
			if cell_sym != " ":
				canvas.draw_rect(Rect2(c_idx * px + 3.0, r_idx * px + 3.0, px, px), shadow_col)

	for r_idx in range(cursor_rows.size()):
		var row_str: String = cursor_rows[r_idx]
		for c_idx in range(row_str.length()):
			var cell_sym: String = row_str[c_idx]
			if cell_sym == "#":
				canvas.draw_rect(Rect2(c_idx * px, r_idx * px, px, px), outline_col)
			elif cell_sym == ".":
				canvas.draw_rect(Rect2(c_idx * px, r_idx * px, px, px), fill_col)


func _build_grid_visuals() -> void:
	for child in grid_area.get_children(): child.queue_free()
	cell_panels.clear()
	slot_occupants.clear()
	var grid_matrix: Array = active_level["grid"]
	var custom_names: Dictionary = active_level.get("code_names", {})
	var rows: int = grid_matrix.size()
	var cols: int = grid_matrix[0].size()
	var total_w: float = GUTTER_W + cols * (CELL_W + CELL_GAP_X) + 8.0
	var total_h: float = HEADER_H + rows * (CELL_H + CELL_GAP_Y) + 6.0
	var editor_bg = Panel.new()
	editor_bg.position = Vector2(-6, -8)
	editor_bg.size = Vector2(total_w + 6, total_h + 6)
	editor_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var est = StyleBoxFlat.new()
	est.bg_color = Color(0.03, 0.05, 0.085, 0.94)
	est.border_color = Color(0.16, 0.24, 0.35, 0.9)
	est.set_border_width_all(2)
	est.set_corner_radius_all(8)
	editor_bg.add_theme_stylebox_override("panel", est)
	grid_area.add_child(editor_bg)
	var header_bar = Panel.new()
	header_bar.position = Vector2(-4, -6)
	header_bar.size = Vector2(total_w + 2, HEADER_H)
	header_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hst = StyleBoxFlat.new()
	hst.bg_color = Color(0.05, 0.08, 0.13, 0.98)
	hst.border_color = Color(0.15, 0.22, 0.32, 0.8)
	hst.border_width_bottom = 1
	header_bar.add_theme_stylebox_override("panel", hst)
	grid_area.add_child(header_bar)
	var str_hdr = Label.new()
	str_hdr.text = "СТР"
	str_hdr.position = Vector2(0, -6)
	str_hdr.size = Vector2(GUTTER_W - 6, HEADER_H)
	str_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	str_hdr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	str_hdr.add_theme_font_size_override("font_size", 9)
	str_hdr.add_theme_color_override("font_color", Color(0.45, 0.58, 0.72, 0.9))
	str_hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid_area.add_child(str_hdr)
	for x in range(cols):
		var col_x: float = GUTTER_W + 4 + x * (CELL_W + CELL_GAP_X)
		var col_hdr = Label.new()
		col_hdr.text = "COL %d" % [x + 1]
		col_hdr.position = Vector2(col_x, -6)
		col_hdr.size = Vector2(CELL_W, HEADER_H)
		col_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col_hdr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		col_hdr.add_theme_font_size_override("font_size", 9)
		col_hdr.add_theme_color_override("font_color", Color(0.4, 0.55, 0.7, 0.85))
		col_hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid_area.add_child(col_hdr)
		if x > 0:
			var v_line = ColorRect.new()
			v_line.position = Vector2(col_x - CELL_GAP_X / 2.0, -6)
			v_line.size = Vector2(1, total_h + 2)
			v_line.color = Color(0.14, 0.21, 0.30, 0.35)
			v_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			grid_area.add_child(v_line)
	var gutter_bg = Panel.new()
	gutter_bg.position = Vector2(-4, HEADER_H - 6)
	gutter_bg.size = Vector2(GUTTER_W - 2, total_h - HEADER_H + 4)
	gutter_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gst = StyleBoxFlat.new()
	gst.bg_color = Color(0.02, 0.035, 0.06, 0.95)
	gst.border_color = Color(0.14, 0.21, 0.30, 0.8)
	gst.border_width_right = 1
	gutter_bg.add_theme_stylebox_override("panel", gst)
	grid_area.add_child(gutter_bg)
	active_line_bar = Panel.new()
	active_line_bar.position = Vector2(GUTTER_W - 4, HEADER_H)
	active_line_bar.size = Vector2(total_w - GUTTER_W + 2, CELL_H + 6)
	active_line_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	active_line_bar.visible = false
	var lst = StyleBoxFlat.new()
	lst.bg_color = Color(0.18, 0.55, 0.85, 0.14)
	lst.border_color = Color(0.25, 0.70, 0.95, 0.35)
	lst.border_width_top = 1
	lst.border_width_bottom = 1
	active_line_bar.add_theme_stylebox_override("panel", lst)
	grid_area.add_child(active_line_bar)
	gutter_arrow = Label.new()
	gutter_arrow.text = ">"
	gutter_arrow.size = Vector2(16, CELL_H)
	gutter_arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	gutter_arrow.add_theme_color_override("font_color", Color("#38bdf8"))
	gutter_arrow.add_theme_font_size_override("font_size", 10)
	gutter_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gutter_arrow.visible = false
	grid_area.add_child(gutter_arrow)
	for y in range(rows):
		var row_y: float = HEADER_H + 4 + y * (CELL_H + CELL_GAP_Y)
		if y > 0:
			var h_line = ColorRect.new()
			h_line.position = Vector2(-4, row_y - CELL_GAP_Y / 2.0)
			h_line.size = Vector2(total_w + 2, 1)
			h_line.color = Color(0.12, 0.18, 0.26, 0.35)
			h_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			grid_area.add_child(h_line)
		var ln_lbl = Label.new()
		ln_lbl.text = "%02d" % [y + 1]
		ln_lbl.position = Vector2(14, row_y)
		ln_lbl.size = Vector2(GUTTER_W - 22, CELL_H)
		ln_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		ln_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ln_lbl.add_theme_color_override("font_color", Color(0.35, 0.45, 0.58, 0.85))
		ln_lbl.add_theme_font_size_override("font_size", 10)
		ln_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid_area.add_child(ln_lbl)
		for x in range(cols):
			var coord = Vector2i(x, y)
			var code_type: String = grid_matrix[y][x]
			if code_type == "..": continue
			var panel = Panel.new()
			panel.custom_minimum_size = Vector2(CELL_W, CELL_H)
			panel.size = Vector2(CELL_W, CELL_H)
			panel.position = Vector2(GUTTER_W + 4 + x * (CELL_W + CELL_GAP_X), row_y)
			panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var lbl = Label.new()
			lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lbl.add_theme_font_size_override("font_size", 10)
			lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lbl.name = "CellLabel"
			panel.add_child(lbl)
			_apply_cell_appearance(panel, lbl, code_type, custom_names.get(coord, ""), coord)
			grid_area.add_child(panel)
			cell_panels[coord] = panel


func _apply_cell_appearance(panel: Panel, lbl: Label, code_type: String, custom_text: String, coord: Vector2i) -> void:
	var st = StyleBoxFlat.new()
	st.set_corner_radius_all(4)
	st.set_border_width_all(1)
	match code_type:
		"ST":
			lbl.text = "СТАРТ " + _dir_to_arrow(active_level["start_dir"])
			lbl.add_theme_color_override("font_color", Color("#6ee7b7"))
			st.bg_color = Color(0.06, 0.18, 0.13, 0.9)
			st.border_color = Color("#34d399")
		"EX":
			lbl.text = "ДИПЛОМ" if is_exam_mode else "ВЫХОД"
			lbl.add_theme_color_override("font_color", Color("#fde047"))
			st.bg_color = Color(0.20, 0.16, 0.05, 0.9)
			st.border_color = Color("#eab308")
		"__":
			lbl.text = "[ + ]"
			lbl.add_theme_color_override("font_color", Color(0.45, 0.65, 0.85, 0.75))
			st.bg_color = Color(0.02, 0.04, 0.08, 0.95)
			st.border_color = Color(0.25, 0.42, 0.62, 0.85)
		"CD":
			lbl.text = custom_text if custom_text != "" else "step();"
			lbl.add_theme_color_override("font_color", Color("#8fa3b8"))
			st.bg_color = Color(0, 0, 0, 0)
			st.border_color = Color(0, 0, 0, 0)
		"KY":
			lbl.text = "[K] КЛЮЧ"
			lbl.add_theme_color_override("font_color", Color("#fcd34d"))
			st.bg_color = Color(0.16, 0.13, 0.05, 0.75)
			st.border_color = Color("#d97706")
		"LK":
			lbl.text = "[X] ЗАМОК"
			lbl.add_theme_color_override("font_color", Color("#fb923c"))
			st.bg_color = Color(0.18, 0.08, 0.04, 0.8)
			st.border_color = Color("#ea580c")
		"ER":
			lbl.text = custom_text if custom_text != "" else "[!] ОШИБКА"
			lbl.add_theme_color_override("font_color", Color("#fda4af"))
			st.bg_color = Color(0.18, 0.05, 0.07, 0.7)
			st.border_color = Color("#e11d48")
		"PA":
			lbl.text = "<> ПОРТ A"
			lbl.add_theme_color_override("font_color", Color("#5eead4"))
			st.bg_color = Color(0.05, 0.15, 0.16, 0.75)
			st.border_color = Color("#14b8a6")
		"PB":
			lbl.text = "<> ПОРТ B"
			lbl.add_theme_color_override("font_color", Color("#d8b4fe"))
			st.bg_color = Color(0.13, 0.07, 0.20, 0.75)
			st.border_color = Color("#a855f7")
		"IN":
			lbl.text = "x+=1 [%d]" % loop_x
			lbl.add_theme_color_override("font_color", Color("#7dd3fc"))
			st.bg_color = Color(0.05, 0.13, 0.22, 0.85)
			st.border_color = Color("#0284c7")
		"G2", "G3":
			var req = 2 if code_type == "G2" else 3
			var gdir = active_level.get("gate_dirs", {}).get(coord, Vector2i.DOWN)
			lbl.text = "x>=%d %s" % [req, _dir_to_arrow(gdir)]
			lbl.add_theme_color_override("font_color", Color("#c4b5fd"))
			st.bg_color = Color(0.12, 0.09, 0.22, 0.85)
			st.border_color = Color("#7c3aed")
	panel.add_theme_stylebox_override("panel", st)


func _build_inventory_blocks() -> void:
	for blk in draggable_blocks:
		if is_instance_valid(blk): blk.queue_free()
	draggable_blocks.clear()
	dragged_block = null
	await get_tree().process_frame
	await get_tree().process_frame
	var inv_list: Array = active_level["inventory"]
	var tray_origin: Vector2 = tray_slots_area.global_position
	var block_w: float = 68.0
	var block_h: float = 44.0
	var gap_x: float = 16.0
	var gap_y: float = 8.0
	var cols: int = 2
	var start_x_offset: float = 86.0
	var start_y_offset: float = 10.0
	for i in range(inv_list.size()):
		var dir_key: String = inv_list[i]
		var col: int = i % cols
		var row: int = int(float(i) / cols)
		var home_pos := tray_origin + Vector2(start_x_offset + col * (block_w + gap_x), start_y_offset + row * (block_h + gap_y))
		var blk := _create_draggable_block(dir_key, home_pos, Vector2(block_w, block_h))
		blk.set_meta("inv_index", i)
		blocks_layer.add_child(blk)
		draggable_blocks.append(blk)


func _realign_tray_blocks() -> void:
	if draggable_blocks.is_empty() or not is_instance_valid(tray_slots_area):
		return
	var tray_origin: Vector2 = tray_slots_area.global_position
	var block_w: float = 68.0
	var block_h: float = 44.0
	var gap_x: float = 16.0
	var gap_y: float = 8.0
	var cols: int = 2
	var start_x_offset: float = 86.0
	var start_y_offset: float = 10.0
	for blk in draggable_blocks:
		if not is_instance_valid(blk): continue
		var idx: int = blk.get_meta("inv_index", -1)
		if idx < 0: continue
		var col: int = idx % cols
		var row: int = int(float(idx) / cols)
		var home_pos := tray_origin + Vector2(start_x_offset + col * (block_w + gap_x), start_y_offset + row * (block_h + gap_y))
		blk.set_meta("home_pos", home_pos)
		if blk != dragged_block and blk.get_meta("slot_coord", Vector2i(-1, -1)) == Vector2i(-1, -1):
			blk.global_position = home_pos


func _create_draggable_block(dir_key: String, home_pos: Vector2, blk_size: Vector2) -> Panel:
	var blk = Panel.new()
	blk.custom_minimum_size = blk_size
	blk.size = blk_size
	blk.global_position = home_pos
	blk.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	blk.mouse_filter = Control.MOUSE_FILTER_STOP
	blk.set_meta("dir_key", dir_key)
	blk.set_meta("home_pos", home_pos)
	blk.set_meta("home_size", blk_size)
	blk.set_meta("slot_coord", Vector2i(-1, -1))
	var st = StyleBoxFlat.new()
	st.bg_color = Color("#123326")
	st.border_color = Color("#34d399")
	st.set_border_width_all(2)
	st.set_corner_radius_all(6)
	blk.add_theme_stylebox_override("panel", st)
	var lbl = Label.new()
	lbl.name = "ArrowLabel"
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", Color("#6ee7b7"))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = _key_to_arrow_text(dir_key)
	blk.add_child(lbl)
	blk.gui_input.connect(func(ev): _on_block_gui_input(ev, blk))
	return blk


func _on_block_gui_input(event: InputEvent, blk: Panel) -> void:
	if (is_simulating and not is_paused) or is_boss_acting: return
	if mode_overlay and mode_overlay.visible: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var prev_slot: Vector2i = blk.get_meta("slot_coord")
		if is_paused and prev_slot == current_ptr_pos:
			status_label.text = "Этот блок сейчас выполняется — дождитесь следующего шага!"
			return
		dragged_block = blk
		AudioManager.play_sfx("grab")
		blk.move_to_front()
		blk.z_index = 50
		drag_offset = blk.size / 2.0
		_highlight_available_slots(true)
		if prev_slot != Vector2i(-1, -1):
			slot_occupants.erase(prev_slot)
			blk.set_meta("slot_coord", Vector2i(-1, -1))
			blk.set_meta("prev_slot", prev_slot)
		else:
			blk.set_meta("prev_slot", Vector2i(-1, -1))


func _highlight_available_slots(active: bool) -> void:
	var grid_matrix: Array = active_level.get("grid", [])
	for coord in cell_panels.keys():
		if grid_matrix[coord.y][coord.x] == "__":
			var p: Panel = cell_panels[coord]
			var st: StyleBoxFlat = p.get_theme_stylebox("panel").duplicate()
			st.border_color = Color("#38bdf8") if active else Color(0.25, 0.42, 0.62, 0.85)
			st.set_border_width_all(2 if active else 1)
			p.add_theme_stylebox_override("panel", st)


func _process(delta: float) -> void:
	if dragged_block:
		dragged_block.global_position = get_global_mouse_position() - drag_offset
	if visible and boss_hand_enabled and not is_paused and not is_boss_acting and dragged_block == null and not (mode_overlay and mode_overlay.visible):
		if slot_occupants.size() >= 2:
			boss_timer += delta
			var trigger_interval = 2.6 if is_simulating else 5.5
			if boss_timer >= trigger_interval:
				boss_timer = 0.0
				_trigger_boss_hand_sabotage()


func _input(event: InputEvent) -> void:
	if dragged_block and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_finish_drag()


func _finish_drag() -> void:
	var blk = dragged_block
	dragged_block = null
	blk.z_index = 0
	_highlight_available_slots(false)
	var blk_center: Vector2 = blk.global_position + blk.size / 2.0
	var best_slot: Vector2i = Vector2i(-1, -1)
	var best_dist: float = 80.0
	var grid_matrix: Array = active_level["grid"]
	for coord in cell_panels.keys():
		if grid_matrix[coord.y][coord.x] == "__":
			if is_paused and coord == current_ptr_pos: continue
			var panel: Panel = cell_panels[coord]
			var d := blk_center.distance_to(panel.global_position + panel.size / 2.0)
			if d < best_dist:
				best_dist = d
				best_slot = coord
	var prev_slot: Vector2i = blk.get_meta("prev_slot", Vector2i(-1, -1))
	if best_slot != Vector2i(-1, -1):
		if slot_occupants.has(best_slot):
			var other_blk: Panel = slot_occupants[best_slot]
			if prev_slot != Vector2i(-1, -1): _snap_block_to_slot(other_blk, prev_slot)
			else: _return_block_to_tray(other_blk)
		_snap_block_to_slot(blk, best_slot)
	else:
		_return_block_to_tray(blk)


func _snap_block_to_slot(blk: Panel, coord: Vector2i) -> void:
	slot_occupants[coord] = blk
	AudioManager.play_sfx("drop")
	blk.set_meta("slot_coord", coord)
	var target_panel: Panel = cell_panels[coord]
	var tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(blk, "global_position", target_panel.global_position + Vector2(3, 3), 0.12)
	tw.tween_property(blk, "size", Vector2(CELL_W - 6, CELL_H - 6), 0.12)


func _return_block_to_tray(blk: Panel) -> void:
	_realign_tray_blocks()
	blk.set_meta("slot_coord", Vector2i(-1, -1))
	var tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(blk, "global_position", blk.get_meta("home_pos"), 0.15)
	tw.tween_property(blk, "size", blk.get_meta("home_size"), 0.15)


func _clear_all_blocks() -> void:
	_stop_simulation()
	slot_occupants.clear()
	for blk in draggable_blocks: _return_block_to_tray(blk)
	_reset_simulation_visuals()


func _trigger_boss_hand_sabotage() -> void:
	var candidates: Array[Vector2i] = []
	for c in slot_occupants.keys():
		if c != current_ptr_pos and is_instance_valid(slot_occupants[c]):
			candidates.append(c)
	if candidates.size() < 2: return
	candidates.shuffle()
	var slot_a: Vector2i = candidates[0]
	var slot_b: Vector2i = candidates[1]
	var blk_a: Panel = slot_occupants[slot_a]
	var blk_b: Panel = slot_occupants[slot_b]
	is_boss_acting = true
	boss_hand_node.visible = true
	boss_hand_node.move_to_front()
	boss_hand_node.global_position = Vector2(1280, -90)
	var grab_a: Vector2 = blk_a.global_position + blk_a.size * 0.5 - Vector2(4, 4)
	var grab_b: Vector2 = blk_b.global_position + blk_b.size * 0.5 - Vector2(4, 4)

	var tw1 = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw1.tween_property(boss_hand_node, "global_position", grab_a, 0.35)
	await tw1.finished
	if not visible or is_paused:
		boss_hand_node.visible = false
		is_boss_acting = false
		return
	_flash_panel(blk_a, Color("#ef4444"))
	AudioManager.play_sfx("glitch")
	var tw2 = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw2.tween_property(boss_hand_node, "global_position", grab_b, 0.40)
	tw2.tween_property(blk_a, "global_position", blk_b.global_position, 0.40)
	await tw2.finished
	if is_instance_valid(blk_a) and is_instance_valid(blk_b):
		_snap_block_to_slot(blk_a, slot_b)
		_snap_block_to_slot(blk_b, slot_a)
		_flash_panel(blk_a, Color("#ef4444"))
		_flash_panel(blk_b, Color("#ef4444"))

	if not _boss_cursor_seen:
		_boss_cursor_seen = true
		_set_hint_text("Студент: Стоп, что это за курсор?! Он сам переставляет блоки! Надо ловить момент на || ПАУЗУ!")
	else:
		var boss_phrases = [
			"Студент: Опять этот курсор! Он поменял блоки местами — надо ставить на || ПАУЗУ.",
			"Студент: Перестановка! Логика сбилась — проверю на || ПАУЗЕ, куда теперь пойдёт поток.",
			"Студент: Не мешай мне! Сейчас поймаю момент на || ПАУЗЕ и верну стрелки обратно."
		]
		_set_hint_text(boss_phrases[randi() % boss_phrases.size()])

	var tw3 = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw3.tween_property(boss_hand_node, "global_position", Vector2(1300, -110), 0.3)
	await tw3.finished
	boss_hand_node.visible = false
	is_boss_acting = false


func _on_run_pause_pressed() -> void:
	if mode_overlay and mode_overlay.visible: return
	if not is_simulating:
		_start_simulation()
	elif not is_paused:
		is_paused = true
		btn_run.text = "> ДАЛЬШЕ"
		btn_run.add_theme_color_override("font_color", Color("#6ee7b7"))
		status_label.text = "Пауза — поправьте стрелки и нажмите ДАЛЬШЕ"
		status_label.add_theme_color_override("font_color", Color("#fde047"))
	else:
		if dragged_block: _finish_drag()
		is_paused = false
		btn_run.text = "|| ПАУЗА"
		btn_run.add_theme_color_override("font_color", Color("#fbbf24"))
		status_label.text = "Выполнение алгоритма..."
		status_label.add_theme_color_override("font_color", Color("#7dd3fc"))


func _start_simulation() -> void:
	is_simulating = true
	is_paused = false
	sim_token += 1
	var my_token: int = sim_token
	boss_timer = 1.4
	btn_run.text = "|| ПАУЗА"
	btn_run.add_theme_color_override("font_color", Color("#fbbf24"))
	btn_clear.disabled = true
	_reset_simulation_visuals()
	status_label.text = "Выполнение алгоритма..."
	status_label.add_theme_color_override("font_color", Color("#7dd3fc"))
	current_ptr_pos = active_level["start_pos"]
	var ptr_dir: Vector2i = active_level["start_dir"]
	var steps: int = 0
	var grid_matrix: Array = active_level["grid"]
	var rows: int = grid_matrix.size()
	var cols: int = grid_matrix[0].size()
	pointer_node.visible = true
	pointer_node.move_to_front()
	pointer_node.global_position = cell_panels[current_ptr_pos].global_position - Vector2(3, 3)
	_update_active_line_highlight(current_ptr_pos.y)
	while is_simulating and sim_token == my_token:
		var wait_t := 0.28
		while wait_t > 0.0:
			while is_paused and is_simulating and sim_token == my_token:
				await get_tree().process_frame
			if not is_simulating or sim_token != my_token: return
			await get_tree().process_frame
			wait_t -= get_process_delta_time()
		if is_paused: continue
		if not is_simulating or sim_token != my_token: return
		current_ptr_pos += ptr_dir
		steps += 1
		if steps > MAX_STEPS:
			_trigger_sim_error("Бесконечный цикл! Указатель ходит по кругу и не выходит.")
			return
		if current_ptr_pos.y < 0 or current_ptr_pos.y >= rows or current_ptr_pos.x < 0 or current_ptr_pos.x >= cols:
			_trigger_sim_error("Выход за границы памяти! Указатель ушёл за пределы таблицы.")
			return
		var cell_code: String = grid_matrix[current_ptr_pos.y][current_ptr_pos.x]
		if cell_code == "..":
			_trigger_sim_error("Сбой адресации: указатель попал в пустой сектор!")
			return
		_update_active_line_highlight(current_ptr_pos.y)
		var target_panel: Panel = cell_panels[current_ptr_pos]
		var move_tw = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		move_tw.tween_property(pointer_node, "global_position", target_panel.global_position - Vector2(3, 3), 0.14)
		await move_tw.finished
		if not is_simulating or sim_token != my_token: return
		AudioManager.play_sfx("step")
		match cell_code:
			"ER":
				_trigger_sim_error("Критическая ошибка! Поток задел ловушку — нужен другой поворот.")
				return
			"KY":
				if not has_key:
					has_key = true
					AudioManager.play_sfx("key")
					_update_status_badge()
					status_label.text = "Ключ получен! Флаг доступа = true, замок открыт."
					_flash_panel(target_panel, Color("#fcd34d"))
					_unlock_lock_visuals()
			"LK":
				if not has_key:
					_trigger_sim_error("Нет доступа! Сначала возьми [K] КЛЮЧ, чтобы условие стало истинным.")
					return
				else:
					AudioManager.play_sfx("unlock")
					_flash_panel(target_panel, Color("#34d399"))
			"IN":
				loop_x += 1
				var lbl: Label = target_panel.get_node("CellLabel")
				lbl.text = "x+=1 [%d]" % loop_x
				_update_status_badge()
				_flash_panel(target_panel, Color("#38bdf8"))
				_refresh_gates_visuals()
			"G2", "G3":
				var req = 2 if cell_code == "G2" else 3
				if loop_x >= req:
					ptr_dir = active_level.get("gate_dirs", {}).get(current_ptr_pos, Vector2i.DOWN)
					_flash_panel(target_panel, Color("#34d399"))
					status_label.text = "x >= %d выполнено! Условие сработало, поток выходит." % req
				else: _flash_panel(target_panel, Color("#a78bfa"))
			"PA", "PB":
				var portal_col = Color("#5eead4") if cell_code == "PA" else Color("#d8b4fe")
				var other_portal := _find_other_portal(current_ptr_pos, cell_code)
				if other_portal != Vector2i(-1, -1):
					AudioManager.play_sfx("portal")
					_flash_panel(target_panel, portal_col)
					await get_tree().create_timer(0.10).timeout
					if not is_simulating or sim_token != my_token: return
					current_ptr_pos = other_portal
					_update_active_line_highlight(current_ptr_pos.y)
					pointer_node.global_position = cell_panels[current_ptr_pos].global_position - Vector2(3, 3)
					_flash_panel(cell_panels[current_ptr_pos], portal_col)
			"__":
				if slot_occupants.has(current_ptr_pos):
					var placed_blk: Panel = slot_occupants[current_ptr_pos]
					ptr_dir = _key_to_vec(placed_blk.get_meta("dir_key"))
					_flash_panel(placed_blk, Color("#ffffff"))
			"CD", "ST":
				_flash_panel(target_panel, Color("#60a5fa"))
			"EX":
				_trigger_sim_victory(target_panel)
				return


func _update_active_line_highlight(row_y: int) -> void:
	var target_y := HEADER_H + 4 + row_y * (CELL_H + CELL_GAP_Y)
	if active_line_bar and gutter_arrow:
		active_line_bar.visible = true
		gutter_arrow.visible = true
		var tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(active_line_bar, "position:y", target_y - 3.0, 0.12)
		tw.tween_property(gutter_arrow, "position", Vector2(2, target_y), 0.12)


func _stop_simulation() -> void:
	is_simulating = false
	is_paused = false
	sim_token += 1
	current_ptr_pos = Vector2i(-1, -1)
	btn_run.text = "> ЗАПУСК"
	btn_run.add_theme_color_override("font_color", Color("#6ee7b7"))
	btn_run.disabled = false
	btn_clear.disabled = false
	if pointer_node: pointer_node.visible = false
	if active_line_bar: active_line_bar.visible = false
	if gutter_arrow: gutter_arrow.visible = false
	_reset_simulation_visuals()


func _reset_simulation_visuals() -> void:
	has_key = false
	loop_x = 0
	_update_status_badge()
	if is_exam_mode:
		status_label.text = "Демоэкзамен: осталось попыток %d из 3" % exam_lives
		status_label.add_theme_color_override("font_color", Color("#fbbf24"))
	else:
		status_label.text = "Перетащите стрелки в слоты [ + ] и нажмите ЗАПУСК"
		status_label.add_theme_color_override("font_color", Color("#94a3b8"))
	if active_level.has("grid"):
		var grid_matrix: Array = active_level["grid"]
		var custom_names: Dictionary = active_level.get("code_names", {})
		for coord in cell_panels.keys():
			var ctype: String = grid_matrix[coord.y][coord.x]
			if ctype in ["LK", "IN", "G2", "G3"]:
				var p: Panel = cell_panels[coord]
				_apply_code_token_style_or_reset(p, ctype, custom_names.get(coord, ""), coord)


func _apply_code_token_style_or_reset(p: Panel, ctype: String, ctext: String, coord: Vector2i) -> void:
	_apply_cell_appearance(p, p.get_node("CellLabel"), ctype, ctext, coord)


func _refresh_gates_visuals() -> void:
	var grid_matrix: Array = active_level["grid"]
	for coord in cell_panels.keys():
		var ctype: String = grid_matrix[coord.y][coord.x]
		if ctype in ["G2", "G3"]:
			var req = 2 if ctype == "G2" else 3
			if loop_x >= req:
				var p: Panel = cell_panels[coord]
				var lbl: Label = p.get_node("CellLabel")
				var gdir = active_level.get("gate_dirs", {}).get(coord, Vector2i.DOWN)
				lbl.text = "TRUE %s" % _dir_to_arrow(gdir)
				lbl.add_theme_color_override("font_color", Color("#34d399"))
				var st: StyleBoxFlat = p.get_theme_stylebox("panel").duplicate()
				st.border_color = Color("#34d399")
				st.bg_color = Color(0.07, 0.22, 0.14, 0.9)
				p.add_theme_stylebox_override("panel", st)


func _update_status_badge() -> void:
	if is_exam_mode:
		key_badge.text = "ШАНСЫ:%d/3 | x=%d" % [exam_lives, loop_x]
		key_badge.add_theme_color_override("font_color", Color("#f87171") if exam_lives == 1 else Color("#fbbf24"))
	elif "IN" in str(active_level.get("grid", [])):
		key_badge.text = "СЧЁТЧИК x = %d" % loop_x
		key_badge.add_theme_color_override("font_color", Color("#7dd3fc"))
	else:
		if has_key:
			key_badge.text = "КЛЮЧ: [ ЕСТЬ ]"
			key_badge.add_theme_color_override("font_color", Color("#34d399"))
		else:
			key_badge.text = "КЛЮЧ: [ НЕТ ]"
			key_badge.add_theme_color_override("font_color", Color("#64748b"))


func _unlock_lock_visuals() -> void:
	var grid_matrix: Array = active_level["grid"]
	for coord in cell_panels.keys():
		if grid_matrix[coord.y][coord.x] == "LK":
			var p: Panel = cell_panels[coord]
			var lbl: Label = p.get_node("CellLabel")
			lbl.text = "[OK] ОТКРЫТ"
			lbl.add_theme_color_override("font_color", Color("#34d399"))
			var st: StyleBoxFlat = p.get_theme_stylebox("panel").duplicate()
			st.border_color = Color("#34d399")
			st.bg_color = Color(0.07, 0.20, 0.14, 0.9)
			p.add_theme_stylebox_override("panel", st)


func _trigger_sim_error(err_text: String) -> void:
	AudioManager.play_sfx("error")
	is_simulating = false
	is_paused = false
	btn_run.text = "> ЗАПУСК"
	btn_run.add_theme_color_override("font_color", Color("#6ee7b7"))
	status_label.text = err_text
	status_label.add_theme_color_override("font_color", Color("#f87171"))
	if pointer_node:
		var pst: StyleBoxFlat = pointer_node.get_theme_stylebox("panel")
		pst.border_color = Color("#ef4444")
		pst.bg_color = Color(0.9, 0.2, 0.2, 0.25)
	var orig_pos = grid_area.position
	var tw = create_tween()
	for i in range(6): tw.tween_property(grid_area, "position", orig_pos + Vector2(randf_range(-6, 6), randf_range(-4, 4)), 0.03)
	tw.tween_property(grid_area, "position", orig_pos, 0.04)
	if is_exam_mode:
		exam_lives -= 1
		_update_status_badge()
		if exam_lives <= 0:
			status_label.text = "Попытки закончились — демоэкзамен не сдан."
			await get_tree().create_timer(1.3).timeout
			btn_run.disabled = false
			btn_clear.disabled = false
			if pointer_node: pointer_node.visible = false
			if active_line_bar: active_line_bar.visible = false
			if gutter_arrow: gutter_arrow.visible = false
			game_lost.emit()
			return
	await get_tree().create_timer(1.1).timeout
	btn_run.disabled = false
	btn_clear.disabled = false
	if pointer_node:
		var pst_ok: StyleBoxFlat = pointer_node.get_theme_stylebox("panel")
		pst_ok.border_color = Color("#38bdf8")
		pst_ok.bg_color = Color(0.2, 0.85, 1.0, 0.14)
		pointer_node.visible = false
	if active_line_bar: active_line_bar.visible = false
	if gutter_arrow: gutter_arrow.visible = false
	if is_exam_mode:
		status_label.text = "Осталось попыток: %d из 3" % exam_lives
		status_label.add_theme_color_override("font_color", Color("#fbbf24"))


func _trigger_sim_victory(exit_panel: Panel) -> void:
	AudioManager.play_sfx("win", 0.0)
	is_simulating = false
	is_paused = false
	btn_run.text = "> ЗАПУСК"
	status_label.text = "Алгоритм сработал! Выход достигнут."
	status_label.add_theme_color_override("font_color", Color("#34d399"))
	_flash_panel(exit_panel, Color("#34d399"))
	if not is_exam_mode: GameManager.complete_node(current_node_id)
	await get_tree().create_timer(1.1).timeout
	btn_run.disabled = false
	btn_clear.disabled = false
	if is_exam_mode: exam_stage_cleared.emit(exam_lives)
	else: game_completed.emit()


func _find_other_portal(current_coord: Vector2i, portal_code: String) -> Vector2i:
	var grid_matrix: Array = active_level["grid"]
	for y in range(grid_matrix.size()):
		for x in range(grid_matrix[y].size()):
			var c = Vector2i(x, y)
			if c != current_coord and grid_matrix[y][x] == portal_code: return c
	return Vector2i(-1, -1)


func _flash_panel(panel: Control, col: Color) -> void:
	var orig_mod = panel.modulate
	panel.modulate = col * 1.35
	var tw = create_tween()
	tw.tween_property(panel, "modulate", orig_mod, 0.25)


func _dir_to_arrow(d: Vector2i) -> String:
	if d == Vector2i.UP: return "↑"
	if d == Vector2i.DOWN: return "↓"
	if d == Vector2i.LEFT: return "←"
	return "→"


func _key_to_arrow_text(k: String) -> String:
	match k:
		"UP": return "↑"
		"DOWN": return "↓"
		"LEFT": return "←"
		"RIGHT": return "→"
	return "?"


func _key_to_vec(k: String) -> Vector2i:
	match k:
		"UP": return Vector2i.UP
		"DOWN": return Vector2i.DOWN
		"LEFT": return Vector2i.LEFT
		"RIGHT": return Vector2i.RIGHT
	return Vector2i.RIGHT


func _on_back_pressed() -> void:
	if mode_overlay:
		mode_overlay.visible = false
	if hint_panel:
		hint_panel.visible = true
	_stop_simulation()
	return_to_map.emit()
