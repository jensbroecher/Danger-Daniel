class_name GuardianEnemy
extends EnemyBase

## Ancient Mayan/Aztec cardboard cutout temple guardian.
## Patrols temple platforms and performs a telegraphed macuahuitl blade lunge.

var _tex_1: Texture2D
var _tex_2: Texture2D
var _tex_atk: Texture2D
var _attack_timer: float = 0.0
var _attack_cooldown: float = 0.0


func _init() -> void:
	dramatic_fall_on_death = true


func _ready() -> void:
	max_hp = 3
	move_speed = 2.0
	contact_damage = 1
	drop_coins = 2
	dramatic_fall_on_death = true
	super._ready()


func _get_hurt_sfx() -> String:
	return "enemy_hurt"


func _get_death_sfx() -> String:
	return "enemy_scream"


func _setup_collision_and_visuals() -> void:
	_tex_1 = load("res://assets/sprites/guardian_1.png") as Texture2D
	_tex_2 = load("res://assets/sprites/guardian_2.png") as Texture2D
	_tex_atk = load("res://assets/sprites/guardian_attack.png") as Texture2D

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.56
	col.shape = cap
	col.position = Vector3(0.0, 0.80, 0.0)
	add_child(col)

	_standee = CardboardBuilder.make_standee(_tex_1, 0.0082, 0.072, Color(0.54, 0.40, 0.28), true)
	_standee.position = Vector3(0.0, 0.98, 0.0)
	_visual_pivot.add_child(_standee)
	_front_sprite = _standee.get_node("Front") as Sprite3D
	_back_sprite = _standee.get_node_or_null("Back") as Sprite3D


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_update_common_visuals(delta)

	var player := _find_player()
	if _attack_timer > 0.0:
		_attack_timer -= delta
		if _attack_timer > 0.28:
			# Windup telegraph
			velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
			_visual_pivot.scale = Vector3(0.92, 1.08, 1.0)
		else:
			# Strike lunge
			velocity.x = float(facing_dir) * (5.8 if _has_floor_ahead(facing_dir) else 0.0)
	else:
		var chasing := false
		if player != null and absf(player.global_position.y - global_position.y) < 1.9:
			var dx := player.global_position.x - global_position.x
			if absf(dx) < 5.2:
				chasing = true
				set_facing(1 if dx >= 0.0 else -1)
				if absf(dx) < 2.3 and _attack_cooldown <= 0.0:
					_attack_timer = 0.60
					_attack_cooldown = 1.45
					SfxManager.play_sound("guardian_cry", 0.08, -3.5)

		if is_on_floor():
			if not chasing:
				if is_on_wall() or not _has_floor_ahead(facing_dir):
					set_facing(-facing_dir)
				elif (global_position.x - spawn_origin.x) * float(facing_dir) > patrol_half_width:
					set_facing(-facing_dir)
			if not _has_floor_ahead(facing_dir):
				velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			else:
				velocity.x = move_toward(velocity.x, float(facing_dir) * (move_speed * (1.28 if chasing else 1.0)), 16.0 * delta)

	velocity.y -= 28.0 * delta
	move_and_slide()
	position.z = 0.0

	var target := _tex_atk if _attack_timer > 0.0 else (_tex_1 if int(_anim_time) % 2 == 0 else _tex_2)
	_anim_time += delta * 5.2
	if _front_sprite.texture != target:
		_front_sprite.texture = target
		if _back_sprite != null:
			_back_sprite.texture = target
