extends Control

signal return_to_map
signal game_won
signal game_lost

@onready var title_label: Label = $Panel/VBox/TitleLabel
@onready var desc_label: Label = $Panel/VBox/DescLabel
@onready var complete_btn: Button = $Panel/VBox/Buttons/CompleteButton
@onready var fail_btn: Button = $Panel/VBox/Buttons/FailButton
@onready var back_btn: Button = $Panel/VBox/Buttons/BackButton
@onready var status_label: Label = $Panel/VBox/StatusLabel

var current_node_id: String = ""

func _ready() -> void:
	complete_btn.pressed.connect(_on_complete_pressed)
	fail_btn.pressed.connect(_on_fail_pressed)
	back_btn.pressed.connect(_on_back_pressed)

func setup(node_id: String) -> void:
	current_node_id = node_id
	var data = GameManager.nodes_data.get(node_id, {})
	title_label.text = data.get("title", "Испытание")
	desc_label.text = data.get("desc", "")
	status_label.text = ""
	
	if node_id == "c4_final":
		title_label.text = "ФИНАЛЬНЫЙ ЭКЗАМЕН ПО ЛОГИКЕ"
		complete_btn.text = "Сдать экзамен на отлично"
		fail_btn.text = "Допустить критическую ошибку"
	else:
		complete_btn.text = "Отметить выполненным"
		fail_btn.text = "Тест ошибки"

func _on_complete_pressed() -> void:
	GameManager.complete_node(current_node_id)
	
	if current_node_id == "c4_final":
		game_won.emit()
		return
		
	status_label.text = "Испытание успешно пройдено!"
	status_label.modulate = Color.GREEN
	await get_tree().create_timer(0.5).timeout
	return_to_map.emit()

func _on_fail_pressed() -> void:
	if current_node_id == "c4_final":
		game_lost.emit()
		return
		
	status_label.text = "Ошибка алгоритма! Попробуйте снова."
	status_label.modulate = Color.RED

func _on_back_pressed() -> void:
	return_to_map.emit()
