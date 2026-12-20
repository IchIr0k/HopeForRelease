extends Control

signal back_requested

@onready var music_slider: HSlider = $SoundBlock/MusicSlider
@onready var sfx_slider: HSlider = $SoundBlock/SfxSlider
@onready var fullscreen_check: CheckBox = $ScreenBlock/FullscreenCheck
@onready var btn_back: Button = $BtnBack

func _ready() -> void:
	btn_back.pressed.connect(_on_back_pressed)
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	music_slider.value_changed.connect(_on_music_value_changed)
	sfx_slider.value_changed.connect(_on_sfx_value_changed)
	
	# Проверяем, развернуто ли окно прямо сейчас в Windows
	var mode = DisplayServer.window_get_mode()
	var is_full = (mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	fullscreen_check.set_pressed_no_signal(is_full)

func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _on_back_pressed() -> void:
	visible = false
	back_requested.emit()

func _on_fullscreen_toggled(is_fullscreen: bool) -> void:
	if is_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(Vector2i(1280, 720))

func _on_music_value_changed(val: float) -> void:
	_set_bus_volume("Music", val)

func _on_sfx_value_changed(val: float) -> void:
	_set_bus_volume("SFX", val)

func _set_bus_volume(bus_name: String, percent: float) -> void:
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		bus_index = AudioServer.get_bus_index("Master")
		
	if bus_index != -1:
		if percent <= 1.0:
			AudioServer.set_bus_mute(bus_index, true)
		else:
			AudioServer.set_bus_mute(bus_index, false)
			var db = linear_to_db(percent / 100.0)
			AudioServer.set_bus_volume_db(bus_index, db)
