class_name HornetEnemy
extends EnemyBase

## Hovering origami jungle hornet that patrols in a figure-8 and telegraphs
## a quick swoop-dash when the explorer enters range!

var _tex_1: Texture2D
var _tex_2: Texture2D
var _tex_sting: Texture2D
var _home_pos: Vector3 = Vector3.ZERO
var _phase: float = 0.0
var _telegraph_timer: float = 0.0
var _dash_timer: float = 0.0
var _dash_dir: Vector3 = Vector3.LEFT
var _dash_cooldown: float = 0.0
var _buzz_timer: float = 0.4
var is_stinging: bool = false


func _ready() -> void:
	max_hp = 1
	move_speed = 4.2
	contact_damage = 1
	drop_coins = 1
	super._ready()
	_home_pos = global_position
	_phase = randf() * TAU
	_buzz_timer = randf_range(0.25, 0.9)


func _get_hurt_sfx() -> String:
	return "hornet_buzz"


func _get_death_sfx() -> String:
	return "hornet_die"


func _setup_collision_and_visuals() -> void:
	_tex_1 = load("res://assets/sprites/hornet_1.png") as Texture2D
	_tex_2 = load("res://assets/sprites/hornet_2.png") as Texture2D
	_tex_sting = load("res://assets/sprites/hornet_sting.png") as Texture2D

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.45
	col.shape = sph
	col.position = Vector3(0.0, 0.45, 0.0)
	add_child(col)

	_standee = CardboardBuilder.make_standee(_tex_1, 0.0068, 0.04, Color(0.58, 0.44, 0.24), true)
	_standee.position = Vector3(0.0, 0.45, 0.0)
	_visual_pivot.add_child(_standee)
	_front_sprite = _standee.get_node("Front") as Sprite3D
	_back_sprite = _standee.get_node_or_null("Back") as Sprite3D


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_dash_cooldown = maxf(0.0, _dash_cooldown - delta)
	_update_common_visuals(delta)
	_phase += delta * 3.0

	var player := _find_player()

	# Ambient wasp wing buzz when near the explorer
	if player != null:
		var dist_p := player.global_position.distance_to(global_position)
		if dist_p < 11.0:
			_buzz_timer -= delta
			if _buzz_timer <= 0.0:
				_buzz_timer = randf_range(0.85, 1.35)
				var atten := clampf((dist_p - 2.0) * 1.1, 0.0, 10.0)
				SfxManager.play_sound("hornet_buzz", 0.09, -6.5 - atten)

	if _dash_timer > 0.0:
		is_stinging = true
		_dash_timer -= delta
		velocity = _dash_dir * 10.2
		_standee.rotation.z = clampf(_dash_dir.y * 0.45, -0.45, 0.45)
	elif _telegraph_timer > 0.0:
		is_stinging = true
		_telegraph_timer -= delta
		velocity = -_dash_dir * 1.6
		_standee.rotation.z = clampf(_dash_dir.y * 0.35, -0.35, 0.35)
		if _telegraph_timer <= 0.0:
			_dash_timer = 0.48
			_dash_cooldown = 2.0
			SfxManager.play_sound("hornet_sting", 0.10, -3.5)
	else:
		is_stinging = false
		_standee.rotation.z = lerpf(_standee.rotation.z, 0.0, minf(1.0, delta * 10.0))
		var target := _home_pos + Vector3(sin(_phase * 0.8) * 2.4, sin(_phase * 1.6) * 0.72, 0.0)
		var diff := target - global_position
		diff.z = 0.0
		velocity = diff.normalized() * move_speed if diff.length() > 0.15 else Vector3.ZERO
		if absf(velocity.x) > 0.2:
			set_facing(1 if velocity.x >= 0.0 else -1)

		if player != null and _dash_cooldown <= 0.0 and player.global_position.distance_to(global_position) < 6.8:
			var aim := (player.global_position + Vector3(0.0, 0.75, 0.0)) - global_position
			aim.z = 0.0
			if aim.length() > 0.2:
				_dash_dir = aim.normalized()
				set_facing(1 if _dash_dir.x >= 0.0 else -1)
				_telegraph_timer = 0.32
				is_stinging = true

	move_and_slide()
	position.z = 0.0

	_anim_time += delta * 18.0
	var tex := _tex_sting if (is_stinging and _tex_sting != null) else (_tex_1 if int(_anim_time) % 2 == 0 else _tex_2)
	if _front_sprite != null and _front_sprite.texture != tex:
		_front_sprite.texture = tex
		if _back_sprite != null:
			_back_sprite.texture = tex
