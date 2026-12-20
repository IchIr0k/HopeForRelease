extends Node

@onready var title_screen = get_node_or_null("TitleScreen")
@onready var room_screen = get_node_or_null("IntroRoom")
@onready var map_screen = get_node_or_null("MapScreen")
@onready var minigame_screen = get_node_or_null("MinigamePlaceholder")
@onready var hack_game = get_node_or_null("PonyHackGame")
@onready var data_flow_game = get_node_or_null("MinigameDataFlow")
@onready var ending_screen = get_node_or_null("EndingScreen")
@onready var crt_overlay = get_node_or_null("CRT_Overlay")

var in_exam: bool = false
var exam_stage: int = 0
var exam_lives: int = 3


func _ready() -> void:
	if title_screen:
		title_screen.start_new_game.connect(_on_title_start_new_game)
		title_screen.continue_game.connect(_show_map)
		title_screen.start_demo_mode.connect(_on_title_start_demo_mode)
	if room_screen:
		room_screen.intro_completed.connect(_show_map)
	if map_screen:
		map_screen.open_minigame.connect(_show_minigame)
		map_screen.return_to_title.connect(_show_title)
	if minigame_screen:
		minigame_screen.return_to_map.connect(_show_map)
		minigame_screen.game_won.connect(_on_game_won)
		minigame_screen.game_lost.connect(_on_game_lost)
	if hack_game:
		hack_game.game_completed.connect(_show_map)
		hack_game.return_to_map.connect(_on_exit_minigame)
		hack_game.exam_stage_cleared.connect(_on_exam_stage_cleared)
		hack_game.game_lost.connect(_on_game_lost)
	if data_flow_game:
		data_flow_game.game_completed.connect(_show_map)
		data_flow_game.return_to_map.connect(_on_exit_minigame)
		data_flow_game.exam_stage_cleared.connect(_on_exam_stage_cleared)
		data_flow_game.game_lost.connect(_on_game_lost)
	if ending_screen:
		ending_screen.restart_requested.connect(_on_ending_resolved)
	_show_title()


func _show_title() -> void:
	in_exam = false
	GameManager.stop_demo()
	AudioManager.play_music("menu")
	if crt_overlay: crt_overlay.visible = false
	if title_screen:
		title_screen.visible = true
		title_screen.process_mode = Node.PROCESS_MODE_INHERIT
		title_screen.update_menu_state()
	if room_screen:
		room_screen.visible = false
		room_screen.process_mode = Node.PROCESS_MODE_DISABLED
	if map_screen:
		map_screen.visible = false
		map_screen.process_mode = Node.PROCESS_MODE_DISABLED
	if minigame_screen: minigame_screen.visible = false
	if hack_game: hack_game.visible = false
	if data_flow_game: data_flow_game.visible = false
	if ending_screen: ending_screen.visible = false


func _on_title_start_new_game() -> void:
	GameManager.reset_progress()
	_show_room()


func _on_title_start_demo_mode() -> void:
	GameManager.start_demo()
	_show_map()


func _show_room() -> void:
	in_exam = false
	AudioManager.play_music("room")
	if crt_overlay: crt_overlay.visible = false
	if title_screen:
		title_screen.visible = false
		title_screen.process_mode = Node.PROCESS_MODE_DISABLED
	if room_screen:
		room_screen.visible = true
		room_screen.process_mode = Node.PROCESS_MODE_INHERIT
		room_screen.reset_room()
	if map_screen:
		map_screen.visible = false
		map_screen.process_mode = Node.PROCESS_MODE_DISABLED
	if minigame_screen: minigame_screen.visible = false
	if hack_game: hack_game.visible = false
	if data_flow_game: data_flow_game.visible = false
	if ending_screen: ending_screen.visible = false


func _show_map() -> void:
	in_exam = false
	if not GameManager.is_demo_mode:
		GameManager.has_save = true
	AudioManager.play_music("map")
	if crt_overlay: crt_overlay.visible = false
	if title_screen:
		title_screen.visible = false
		title_screen.process_mode = Node.PROCESS_MODE_DISABLED
	if room_screen:
		room_screen.visible = false
		room_screen.process_mode = Node.PROCESS_MODE_DISABLED
	if map_screen:
		map_screen.visible = true
		map_screen.process_mode = Node.PROCESS_MODE_INHERIT
	if minigame_screen: minigame_screen.visible = false
	if hack_game: hack_game.visible = false
	if data_flow_game: data_flow_game.visible = false
	if ending_screen: ending_screen.visible = false


func _on_exit_minigame() -> void:
	in_exam = false
	_show_map()


func _show_minigame(node_id: String) -> void:
	if crt_overlay: crt_overlay.visible = false
	GameManager.active_node_id = node_id
	if map_screen: map_screen.visible = false
	if ending_screen: ending_screen.visible = false
	if hack_game: hack_game.visible = false
	if data_flow_game: data_flow_game.visible = false
	if minigame_screen: minigame_screen.visible = false

	if node_id == "c4_final":
		in_exam = true
		exam_stage = 1
		exam_lives = 3
		AudioManager.play_music("exam")
		if hack_game:
			hack_game.visible = true
			hack_game.start_exam_stage("c4_exam_1", exam_lives)
		return

	in_exam = false
	AudioManager.play_music("puzzle")
	if node_id in ["c1_2", "c2_top_1", "c2_bot_1", "c3_bot_1"] and data_flow_game:
		data_flow_game.visible = true
		data_flow_game.setup_level(node_id)
	elif node_id in ["c1_1", "c2_top_2", "c3_bot_2", "c3_top_1"] and hack_game:
		hack_game.visible = true
		hack_game.setup_level(node_id)
	elif minigame_screen:
		minigame_screen.visible = true
		minigame_screen.setup(node_id)


func _on_exam_stage_cleared(remaining_lives: int) -> void:
	exam_lives = remaining_lives
	if hack_game: hack_game.visible = false
	if data_flow_game: data_flow_game.visible = false
	if exam_stage == 1:
		exam_stage = 2
		if data_flow_game:
			data_flow_game.visible = true
			data_flow_game.start_exam_stage("c4_exam_2", exam_lives)
	elif exam_stage == 2:
		exam_stage = 3
		if hack_game:
			hack_game.visible = true
			hack_game.start_exam_stage("c4_exam_3", exam_lives)
	elif exam_stage == 3:
		in_exam = false
		GameManager.complete_node("c4_final")
		_on_game_won()


func _on_game_won() -> void:
	in_exam = false
	AudioManager.play_music("victory")
	if minigame_screen: minigame_screen.visible = false
	if hack_game: hack_game.visible = false
	if data_flow_game: data_flow_game.visible = false
	if ending_screen: ending_screen.show_victory()


func _on_game_lost() -> void:
	in_exam = false
	AudioManager.play_music("defeat")
	if minigame_screen: minigame_screen.visible = false
	if hack_game: hack_game.visible = false
	if data_flow_game: data_flow_game.visible = false
	if ending_screen: ending_screen.show_defeat()


func _on_ending_resolved() -> void:
	if GameManager.is_demo_mode:
		_show_map()
	elif "c4_final" in GameManager.completed_nodes:
		_show_title()
	else:
		_show_map()
