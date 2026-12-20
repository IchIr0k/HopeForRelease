extends CharacterBody2D

## Плавное 4-направленное перемещение без срывов анимации при быстрых кликах
@export var speed: float = 160.0

@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D

var last_facing_dir: String = "down"

# Таймер, чтобы шаг успевал показаться даже при микро-клике
var step_cooldown: float = 0.0

func _physics_process(delta: float) -> void:
	var direction = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	velocity = direction * speed
	move_and_slide()
	
	if step_cooldown > 0.0:
		step_cooldown -= delta
	
	_update_animation_smooth(direction)

func _update_animation_smooth(direction: Vector2) -> void:
	if not anim_sprite:
		return

	# Если игрок жмёт клавиши движения
	if direction != Vector2.ZERO:
		step_cooldown = 0.12 # Даём анимации минимум 0.12 секунды проиграться
		
		# Определяем направление
		if abs(direction.x) > abs(direction.y):
			if direction.x > 0:
				last_facing_dir = "right"
				_play_if_needed("walk_right")
			else:
				last_facing_dir = "left"
				_play_if_needed("walk_left")
		else:
			if direction.y > 0:
				last_facing_dir = "down"
				_play_if_needed("walk_down")
			else:
				last_facing_dir = "up"
				_play_if_needed("walk_up")
				
	# Если отпустил клавиши, но кулдаун шага истёк — переходим в стойку
	elif step_cooldown <= 0.0:
		match last_facing_dir:
			"down":
				_play_if_needed("idle_down")
			"up":
				_play_if_needed("idle_up")
			"left":
				_play_if_needed("idle_left")
			"right":
				_play_if_needed("idle_right")

## Функция, которая не даёт сбрасывать первый кадр анимации каждый тик
func _play_if_needed(anim_name: String) -> void:
	if anim_sprite.animation != anim_name or not anim_sprite.is_playing():
		anim_sprite.play(anim_name)
