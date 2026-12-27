class_name BeetleEnemy
extends EnemyBase

## Armored kraft-cardboard cave beetle patrolling cavern ledges.
## Performs a brief brisk scuttle-charge when the player stands nearby.

var _tex_1: Texture2D
var _tex_2: Texture2D
var _clack_cd: float = 0.0


func _ready() -> void:
	max_hp = 2
	move_speed = 2.1
	contact_damage = 1
	drop_coins = 1
	super._ready()


func _get_hurt_sfx() -> String:
	return "beetle_clack"


func _get_death_sfx() -> String:
	return "bug_die"


func _setup_collision_and_visuals() -> void:
	_tex_1 = load("res://assets/sprites/beetle_1.png") as Texture2D
	_tex_2 = load("res://assets/sprites/beetle_2.png") as Texture2D

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 0.85
	col.shape = cap
	col.position = Vector3(0.0, 0.38, 0.0)
	col.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	add_child(col)

	_standee = CardboardBuilder.make_standee(_tex_1, 0.0068, 0.06, Color(0.54, 0.40, 0.28), true)
	_standee.position = Vector3(0.0, 0.50, 0.0)
	_visual_pivot.add_child(_standee)
	_front_sprite = _standee.get_node("Front") as Sprite3D
	_back_sprite = _standee.get_node_or_null("Back") as Sprite3D


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_clack_cd = maxf(0.0, _clack_cd - delta)
	_update_common_visuals(delta)

	var speed := move_speed
	var player := _find_player()
	if player != null and absf(player.global_position.y - global_position.y) < 1.5:
		var dx := player.global_position.x - global_position.x
		if absf(dx) < 4.0:
			set_facing(1 if dx >= 0.0 else -1)
			speed = 3.55
			if _clack_cd <= 0.0:
				_clack_cd = 1.4
				SfxManager.play_sound("beetle_clack", 0.14, -4.5)

	if is_on_floor():
		if is_on_wall() or not _has_floor_ahead(facing_dir):
			set_facing(-facing_dir)
		elif (global_position.x - spawn_origin.x) * float(facing_dir) > patrol_half_width:
			set_facing(-facing_dir)
		if _has_floor_ahead(facing_dir):
			velocity.x = move_toward(velocity.x, float(facing_dir) * speed, 16.0 * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)

	velocity.y -= 26.0 * delta
	move_and_slide()
	position.z = 0.0

	_anim_time += delta * (speed * 4.0)
	var target := _tex_1 if int(_anim_time) % 2 == 0 else _tex_2
	if _front_sprite.texture != target:
		_front_sprite.texture = target
		if _back_sprite != null:
			_back_sprite.texture = target
