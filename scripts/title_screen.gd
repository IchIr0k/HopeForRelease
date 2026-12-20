extends Control

signal start_new_game
signal continue_game
signal start_demo_mode

@onready var btn_new_game: Button = $ButtonsContainer/BtnNewGame
@onready var btn_continue: Button = $ButtonsContainer/BtnContinue
@onready var btn_quit: Button = $ButtonsContainer/BtnQuit
@onready var btn_settings: TextureButton = $BtnSettings
@onready var settings_menu: Control = get_node_or_null("SettingsMenu")
@onready var background: TextureRect = $Background
@onready var title_label: Control = get_node_or_null("TitleLabel")

@export_group("Monitor Screen Bounds")
@export var screen_left: float = 110.0
@export var screen_top: float = 65.0
@export var screen_right: float = 110.0
@export var screen_bottom: float = 85.0
@export var edge_fade_px: float = 24.0
@export var debug_show_bounds: bool = false

var flicker_mat: ShaderMaterial = null
var btn_demo: Button = null

const SNIPPET_COUNT: int = 20
const CODE_SNIPPETS: Array[String] = [
	"print(\"hello world\")",
	"x = input()",
	"if x >= 3:",
	"for i in range(4):",
	"while true:",
	"return 0",
	"init();",
	"x += 1",
	"hope = true",
	"if has_key:",
	"release()",
	"break",
	"print(x)",
	"def main():",
	"run();",
	"import logic",
	"else:",
	"debug(1)"
]
const CODE_COLORS: Array[Color] = [
	Color("#38bdf8"),
	Color("#4ecdc4"),
	Color("#6ee7b7"),
	Color("#7dd3fc")
]
const CURSOR_RADIUS: float = 140.0

var code_layer: Control = null
var code_font: Font = null
var falling_snippets: Array[Dictionary] = []


func _ready() -> void:
	btn_new_game.pressed.connect(func(): start_new_game.emit())
	btn_continue.pressed.connect(func(): continue_game.emit())
	btn_quit.pressed.connect(func(): get_tree().quit())
	btn_settings.pressed.connect(_on_settings_pressed)
	_create_demo_button()
	if settings_menu:
		settings_menu.visible = false
		settings_menu.back_requested.connect(_on_settings_closed)
	_setup_falling_code()
	_setup_title_flicker()
	update_menu_state()


func _create_demo_button() -> void:
	btn_demo = Button.new()
	btn_demo.name = "BtnDemo"
	btn_demo.text = "Демоверсия"
	btn_demo.anchor_left = 1.0
	btn_demo.anchor_right = 1.0
	btn_demo.anchor_top = 1.0
	btn_demo.anchor_bottom = 1.0
	btn_demo.offset_left = -252.0
	btn_demo.offset_right = -78.0
	btn_demo.offset_top = -108.0
	btn_demo.offset_bottom = -66.0
	btn_demo.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	if ResourceLoader.exists("res://assets/fonts/PressStart2P-Regular.ttf"):
		var demo_font: Font = load("res://assets/fonts/PressStart2P-Regular.ttf")
		btn_demo.add_theme_font_override("font", demo_font)
	btn_demo.add_theme_font_size_override("font_size", 11)
	btn_demo.add_theme_color_override("font_color", Color("#7dd3fc"))
	btn_demo.add_theme_color_override("font_hover_color", Color("#ffffff"))
	btn_demo.add_theme_color_override("font_pressed_color", Color("#4ecdc4"))

	var st_norm := StyleBoxFlat.new()
	st_norm.bg_color = Color(0.02, 0.05, 0.10, 0.90)
	st_norm.border_color = Color("#38bdf8")
	st_norm.set_border_width_all(2)
	st_norm.set_corner_radius_all(4)
	st_norm.content_margin_left = 12
	st_norm.content_margin_right = 12
	st_norm.content_margin_top = 8
	st_norm.content_margin_bottom = 8

	var st_hov := st_norm.duplicate()
	st_hov.bg_color = Color(0.05, 0.13, 0.22, 0.96)
	st_hov.border_color = Color.WHITE

	var st_press := st_norm.duplicate()
	st_press.bg_color = Color(0.04, 0.10, 0.18, 1.0)
	st_press.border_color = Color("#4ecdc4")

	btn_demo.add_theme_stylebox_override("normal", st_norm)
	btn_demo.add_theme_stylebox_override("hover", st_hov)
	btn_demo.add_theme_stylebox_override("pressed", st_press)
	btn_demo.add_theme_stylebox_override("focus", st_hov)

	btn_demo.pressed.connect(func(): start_demo_mode.emit())
	add_child(btn_demo)
	if settings_menu:
		move_child(btn_demo, settings_menu.get_index())


func _setup_falling_code() -> void:
	code_layer = Control.new()
	code_layer.name = "FallingCodeLayer"
	code_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	code_layer.offset_left = screen_left
	code_layer.offset_top = screen_top
	code_layer.offset_right = -screen_right
	code_layer.offset_bottom = -screen_bottom
	code_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	code_layer.clip_contents = true
	add_child(code_layer)
	if background:
		move_child(code_layer, background.get_index() + 1)
	else:
		move_child(code_layer, 0)

	if debug_show_bounds:
		var dbg_rect := ReferenceRect.new()
		dbg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dbg_rect.border_color = Color("#ff3366")
		dbg_rect.border_width = 2.0
		dbg_rect.editor_only = false
		dbg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		code_layer.add_child(dbg_rect)

	if ResourceLoader.exists("res://assets/fonts/PressStart2P-Regular.ttf"):
		code_font = load("res://assets/fonts/PressStart2P-Regular.ttf")

	var base_w: float = size.x if size.x > 0.0 else 1280.0
	var base_h: float = size.y if size.y > 0.0 else 720.0
	var area_w: float = maxf(64.0, base_w - screen_left - screen_right)
	var area_h: float = maxf(64.0, base_h - screen_top - screen_bottom)

	falling_snippets.clear()
	for i in range(SNIPPET_COUNT):
		var font_sz: int = [9, 10, 11, 12][randi() % 4]
		var snippet: String = CODE_SNIPPETS[randi() % CODE_SNIPPETS.size()]

		var lbl := Label.new()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if code_font:
			lbl.add_theme_font_override("font", code_font)
		lbl.add_theme_font_size_override("font_size", font_sz)
		lbl.add_theme_color_override("font_color", Color.WHITE)
		_apply_snippet_text(lbl, snippet, font_sz)
		code_layer.add_child(lbl)

		var margin_x: float = minf(60.0, area_w * 0.15)
		var pos := Vector2(randf_range(margin_x, area_w - margin_x), randf_range(0.0, area_h))
		var rot_spd: float = randf_range(0.25, 0.90) * (1.0 if randf() > 0.5 else -1.0)
		var base_col: Color = CODE_COLORS[randi() % CODE_COLORS.size()]
		var base_alpha: float = remap(float(font_sz), 9.0, 12.0, 0.18, 0.38)
		var fall_spd: float = remap(float(font_sz), 9.0, 12.0, 34.0, 74.0) + randf_range(-6.0, 8.0)

		var s_info: Dictionary = {
			"label": lbl,
			"font_sz": font_sz,
			"pos": pos,
			"vel": Vector2.ZERO,
			"fall_speed": fall_spd,
			"sway_phase": randf_range(0.0, TAU),
			"sway_amp": randf_range(6.0, 16.0),
			"rot": randf_range(-0.35, 0.35),
			"base_rot_speed": rot_spd,
			"spin_boost": 0.0,
			"base_color": base_col,
			"base_alpha": base_alpha,
			"cur_scale": 1.0
		}
		falling_snippets.append(s_info)


func _apply_snippet_text(lbl: Label, snippet: String, font_sz: int) -> void:
	lbl.text = snippet
	var font_ref: Font = code_font if code_font else ThemeDB.fallback_font
	var txt_sz: Vector2 = font_ref.get_string_size(snippet, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz)
	var box_sz := Vector2(txt_sz.x + 8.0, float(font_sz) + 8.0)
	lbl.custom_minimum_size = box_sz
	lbl.size = box_sz
	lbl.pivot_offset = box_sz * 0.5


func _process(delta: float) -> void:
	if not visible or not code_layer or falling_snippets.is_empty():
		return

	var dt: float = minf(delta, 0.05)
	var area_w: float = code_layer.size.x if code_layer.size.x > 0.0 else maxf(64.0, 1280.0 - screen_left - screen_right)
	var area_h: float = code_layer.size.y if code_layer.size.y > 0.0 else maxf(64.0, 720.0 - screen_top - screen_bottom)
	var mouse_pos: Vector2 = code_layer.get_local_mouse_position()
	var cursor_active: bool = not (settings_menu and settings_menu.visible)

	for s_info in falling_snippets:
		var lbl: Label = s_info["label"]
		var pos: Vector2 = s_info["pos"]
		var vel: Vector2 = s_info["vel"]

		s_info["sway_phase"] += dt * 1.2
		pos.y += float(s_info["fall_speed"]) * dt
		pos.x += sin(float(s_info["sway_phase"])) * float(s_info["sway_amp"]) * dt

		var proximity: float = 0.0
		if cursor_active:
			var to_item: Vector2 = pos - mouse_pos
			var dist: float = to_item.length()
			if dist < CURSOR_RADIUS:
				proximity = 1.0 - (dist / CURSOR_RADIUS)
				var push_dir: Vector2 = to_item.normalized() if dist > 0.001 else Vector2(randf_range(-1.0, 1.0), -1.0).normalized()
				vel += push_dir * (360.0 * proximity * dt)
				var spin_sign: float = 1.0 if push_dir.x >= 0.0 else -1.0
				s_info["spin_boost"] = clampf(float(s_info["spin_boost"]) + spin_sign * (10.0 * proximity * dt), -10.0, 10.0)

		pos += vel * dt
		vel = vel.lerp(Vector2.ZERO, clampf(dt * 3.5, 0.0, 1.0))
		s_info["spin_boost"] = lerpf(float(s_info["spin_boost"]), 0.0, clampf(dt * 2.2, 0.0, 1.0))
		s_info["rot"] += (float(s_info["base_rot_speed"]) + float(s_info["spin_boost"])) * dt

		if pos.y > area_h + 36.0:
			var margin_x: float = minf(60.0, area_w * 0.15)
			pos = Vector2(randf_range(margin_x, area_w - margin_x), randf_range(-32.0, -12.0))
			vel = Vector2.ZERO
			s_info["spin_boost"] = 0.0
			var next_snippet: String = CODE_SNIPPETS[randi() % CODE_SNIPPETS.size()]
			_apply_snippet_text(lbl, next_snippet, int(s_info["font_sz"]))
		elif pos.x < -60.0:
			pos.x = area_w + 40.0
		elif pos.x > area_w + 60.0:
			pos.x = -40.0

		s_info["pos"] = pos
		s_info["vel"] = vel

		var edge_alpha: float = 1.0
		if edge_fade_px > 0.0:
			var fade_x: float = minf(pos.x, area_w - pos.x) / edge_fade_px
			var fade_y: float = minf(pos.y, area_h - pos.y) / edge_fade_px
			edge_alpha = clampf(minf(fade_x, fade_y), 0.0, 1.0)

		var target_scale: float = 1.0 + proximity * 0.25
		s_info["cur_scale"] = lerpf(float(s_info["cur_scale"]), target_scale, clampf(dt * 10.0, 0.0, 1.0))

		var base_col: Color = s_info["base_color"]
		var glow_col: Color = base_col.lerp(Color("#e0f7ff"), proximity * 0.85)
		glow_col.a = lerpf(float(s_info["base_alpha"]), 0.92, proximity) * edge_alpha

		lbl.position = pos - lbl.pivot_offset
		lbl.rotation = float(s_info["rot"])
		lbl.scale = Vector2(float(s_info["cur_scale"]), float(s_info["cur_scale"]))
		lbl.modulate = glow_col


func _setup_title_flicker() -> void:
	if title_label:
		var tw = create_tween().set_loops()
		tw.tween_property(title_label, "modulate:a", 1.0, 2.0)
		tw.tween_property(title_label, "modulate:a", 0.35, 0.05)
		tw.tween_property(title_label, "modulate:a", 1.0, 0.05)
		tw.tween_property(title_label, "modulate:a", 0.55, 0.07)
		tw.tween_property(title_label, "modulate:a", 1.0, 0.06)
	elif background:
		var sh = Shader.new()
		sh.code = """
shader_type canvas_item;
uniform float title_flicker = 1.0;
void fragment() {
	vec4 col = texture(TEXTURE, UV);
	if (UV.y < 0.45 && UV.x > 0.15 && UV.x < 0.85) {
		float lum = max(col.r, max(col.g, col.b));
		if (lum > 0.12) {
			float mask = smoothstep(0.12, 0.38, lum);
			col.rgb *= mix(1.0, title_flicker, mask);
		}
	}
	COLOR = col;
}
"""
		flicker_mat = ShaderMaterial.new()
		flicker_mat.shader = sh
		background.material = flicker_mat
		var tw = create_tween().set_loops()
		tw.tween_method(_set_flicker_val, 1.0, 1.0, 2.0)
		tw.tween_method(_set_flicker_val, 1.0, 0.35, 0.05)
		tw.tween_method(_set_flicker_val, 0.35, 1.0, 0.05)
		tw.tween_method(_set_flicker_val, 1.0, 0.50, 0.07)
		tw.tween_method(_set_flicker_val, 0.50, 1.0, 0.06)
		tw.tween_method(_set_flicker_val, 1.0, 0.90, 1.2)
		tw.tween_method(_set_flicker_val, 0.90, 0.25, 0.05)
		tw.tween_method(_set_flicker_val, 0.25, 1.0, 0.06)


func _set_flicker_val(val: float) -> void:
	if flicker_mat:
		flicker_mat.set_shader_parameter("title_flicker", val)


func update_menu_state() -> void:
	if GameManager.has_save or GameManager.completed_nodes.size() > 0:
		btn_continue.disabled = false
		btn_continue.modulate = Color(1.0, 1.0, 1.0, 1.0)
	else:
		btn_continue.disabled = true
		btn_continue.modulate = Color(0.5, 0.5, 0.5, 0.4)


func _on_settings_pressed() -> void:
	var tween = create_tween()
	tween.tween_property(btn_settings, "rotation_degrees", btn_settings.rotation_degrees + 90.0, 0.2)
	if settings_menu:
		settings_menu.visible = true


func _on_settings_closed() -> void:
	update_menu_state()
