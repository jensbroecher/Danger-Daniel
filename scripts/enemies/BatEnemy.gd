class_name BatEnemy
extends EnemyBase

## Folded origami cave bat that swoops in dark catacombs and retreats from the flashlight!

var _tex_1: Texture2D
var _tex_2: Texture2D
var _home_pos: Vector3 = Vector3.ZERO
var _swoop_phase: float = 0.0
var _screech_cd: float = 0.0


func _ready() -> void:
	max_hp = 1
	move_speed = 3.6
	contact_damage = 1
	drop_coins = 1
	super._ready()
	_home_pos = global_position
	_swoop_phase = randf() * TAU


func _get_hurt_sfx() -> String:
	return "bat_screech"


func _get_death_sfx() -> String:
	return "bat_screech"


func _setup_collision_and_visuals() -> void:
	_tex_1 = load("res://assets/sprites/bat_1.png") as Texture2D
	_tex_2 = load("res://assets/sprites/bat_2.png") as Texture2D

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.44
	col.shape = sph
	col.position = Vector3(0.0, 0.45, 0.0)
	add_child(col)

	_standee = CardboardBuilder.make_standee(_tex_1, 0.0068, 0.035, Color(0.45, 0.36, 0.30), true)
	_standee.position = Vector3(0.0, 0.45, 0.0)
	_visual_pivot.add_child(_standee)
	_front_sprite = _standee.get_node("Front") as Sprite3D
	_back_sprite = _standee.get_node_or_null("Back") as Sprite3D


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_screech_cd = maxf(0.0, _screech_cd - delta)
	_update_common_visuals(delta)
	_swoop_phase += delta * 2.8

	var player := _find_player()
	var target_pos := _home_pos + Vector3(sin(_swoop_phase * 0.7) * 2.2, sin(_swoop_phase * 1.4) * 0.55, 0.0)

	if illuminated_timer > 0.0:
		# Flashlight blinds/repels origami bat upward!
		target_pos = _home_pos + Vector3(0.0, 1.8, 0.0)
		if _screech_cd <= 0.0:
			_screech_cd = 1.6
			SfxManager.play_sound("bat_screech", 0.12, -5.0)
	elif player != null and player.global_position.distance_to(global_position) < 7.2:
		target_pos = player.global_position + Vector3(0.0, 0.95 + sin(_swoop_phase * 2.2) * 0.65, 0.0)
		if _screech_cd <= 0.0 and player.global_position.distance_to(global_position) < 5.2:
			_screech_cd = 2.4
			SfxManager.play_sound("bat_screech", 0.14, -5.5)

	var diff := target_pos - global_position
	diff.z = 0.0
	if diff.length() > 0.15:
		set_facing(1 if diff.x >= 0.0 else -1)
		velocity = diff.normalized() * move_speed
	else:
		velocity = velocity.lerp(Vector3.ZERO, delta * 5.0)

	move_and_slide()
	position.z = 0.0

	_anim_time += delta * (12.0 if illuminated_timer > 0.0 else 8.5)
	var tex := _tex_1 if int(_anim_time) % 2 == 0 else _tex_2
	if _front_sprite.texture != tex:
		_front_sprite.texture = tex
		if _back_sprite != null:
			_back_sprite.texture = tex
