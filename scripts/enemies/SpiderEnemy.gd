class_name SpiderEnemy
extends EnemyBase

## Cardboard jungle spider that patrols platforms, hops toward nearby explorers,
## and recoils nervously when caught in the Flashlight beam!

var _tex_1: Texture2D
var _tex_2: Texture2D
var _lunge_cooldown: float = 0.0
var _hiss_cooldown: float = 0.0


func _ready() -> void:
	max_hp = 2
	move_speed = 2.6
	contact_damage = 1
	drop_coins = 1
	super._ready()


func _get_hurt_sfx() -> String:
	return "spider_hiss"


func _get_death_sfx() -> String:
	return "spider_squish"


func _setup_collision_and_visuals() -> void:
	_tex_1 = load("res://assets/sprites/spider_1.png") as Texture2D
	_tex_2 = load("res://assets/sprites/spider_2.png") as Texture2D

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.40
	cap.height = 0.85
	col.shape = cap
	col.position = Vector3(0.0, 0.44, 0.0)
	col.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	add_child(col)

	_standee = CardboardBuilder.make_standee(_tex_1, 0.0068, 0.055, Color(0.55, 0.42, 0.30), true)
	_standee.position = Vector3(0.0, 0.56, 0.0)
	_visual_pivot.add_child(_standee)
	_front_sprite = _standee.get_node("Front") as Sprite3D
	_back_sprite = _standee.get_node_or_null("Back") as Sprite3D


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_lunge_cooldown = maxf(0.0, _lunge_cooldown - delta)
	_hiss_cooldown = maxf(0.0, _hiss_cooldown - delta)
	_update_common_visuals(delta)

	var speed_mult := 1.0
	var player := _find_player()
	if illuminated_timer > 0.0:
		# Recoil from bright flashlight beam!
		speed_mult = 0.38
		_standee.position.x = sin(Time.get_ticks_msec() * 0.06) * 0.06
		if _hiss_cooldown <= 0.0:
			_hiss_cooldown = 1.6
			SfxManager.play_sound("spider_hiss", 0.10, -5.0)
		if player != null:
			var away_dir: int = 1 if global_position.x >= player.global_position.x else -1
			set_facing(away_dir)
	else:
		_standee.position.x = 0.0
		if player != null and absf(player.global_position.y - global_position.y) < 1.8:
			var dx: float = player.global_position.x - global_position.x
			if absf(dx) < 3.6 and _lunge_cooldown <= 0.0 and is_on_floor():
				set_facing(1 if dx >= 0.0 else -1)
				if _has_floor_ahead(facing_dir):
					velocity.y = 6.2
					velocity.x = float(facing_dir) * 5.2
					_lunge_cooldown = 1.65
					if _hiss_cooldown <= 0.0:
						_hiss_cooldown = 1.2
						SfxManager.play_sound("spider_hiss", 0.12, -4.5)

	if is_on_floor():
		if absf(velocity.x) > move_speed + 0.5:
			velocity.x = move_toward(velocity.x, float(facing_dir) * move_speed * speed_mult, 12.0 * delta)
		else:
			if is_on_wall() or not _has_floor_ahead(facing_dir) or absf(global_position.x - spawn_origin.x) > patrol_half_width:
				if not _has_floor_ahead(facing_dir) or is_on_wall():
					set_facing(-facing_dir)
				elif (global_position.x - spawn_origin.x) * float(facing_dir) > patrol_half_width:
					set_facing(-facing_dir)
			velocity.x = float(facing_dir) * move_speed * speed_mult

	velocity.y -= 26.0 * delta
	move_and_slide()
	position.z = 0.0

	_anim_time += delta * (8.0 * speed_mult + 3.0)
	var target := _tex_1 if int(_anim_time) % 2 == 0 else _tex_2
	if _front_sprite.texture != target:
		_front_sprite.texture = target
		if _back_sprite != null:
			_back_sprite.texture = target
