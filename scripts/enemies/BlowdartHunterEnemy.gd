class_name BlowdartHunterEnemy
extends EnemyBase

## Masked cardboard jungle Blowdart Hunter armed with a long bamboo blowpipe.
## Aims at the explorer (even across water or below on a raft/slope!) and fires
## deflectable aimed blowdarts with a bright amber warning glint.

var _tex_idle: Texture2D
var _tex_aim: Texture2D
var _fire_timer: float = 1.4
var _telegraph_timer: float = 0.0
var _fire_interval: float = 2.6
var _aim_dir: Vector3 = Vector3.LEFT


func _init() -> void:
	dramatic_fall_on_death = true


func _ready() -> void:
	max_hp = 2
	move_speed = 0.0
	contact_damage = 1
	drop_coins = 2
	dramatic_fall_on_death = true
	super._ready()


func _get_hurt_sfx() -> String:
	return "enemy_hurt"


func _get_death_sfx() -> String:
	return "enemy_scream"


func _setup_collision_and_visuals() -> void:
	_tex_idle = load("res://assets/sprites/hunter_idle.png") as Texture2D
	_tex_aim = load("res://assets/sprites/hunter_aim.png") as Texture2D

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.42
	col.shape = cap
	col.position = Vector3(0.0, 0.72, 0.0)
	add_child(col)

	_standee = CardboardBuilder.make_standee(_tex_idle, 0.0078, 0.068, Color(0.46, 0.50, 0.34), true)
	_standee.position = Vector3(0.0, 0.90, 0.0)
	_visual_pivot.add_child(_standee)
	_front_sprite = _standee.get_node("Front") as Sprite3D
	_back_sprite = _standee.get_node_or_null("Back") as Sprite3D


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_update_common_visuals(delta)

	var player := _find_player()
	if player == null:
		return
	var diff := (player.global_position + Vector3(0.0, 0.85, 0.0)) - (global_position + Vector3(0.0, 0.95, 0.0))
	diff.z = 0.0
	if absf(diff.x) > 15.5 or absf(diff.y) > 7.5:
		_telegraph_timer = 0.0
		_set_tex(_tex_idle)
		return

	set_facing(1 if diff.x >= 0.0 else -1)
	if diff.length() > 0.2:
		_aim_dir = diff.normalized()

	if _telegraph_timer > 0.0:
		_telegraph_timer -= delta
		_set_tex(_tex_aim)
		_visual_pivot.scale = Vector3(0.95, 1.06, 1.0)
		if _telegraph_timer <= 0.0:
			_fire_dart()
			_set_tex(_tex_idle)
			_fire_timer = _fire_interval
	else:
		_fire_timer -= delta
		if _fire_timer <= 0.0:
			_telegraph_timer = 0.45


func _fire_dart() -> void:
	var dart := DartProjectile.new()
	var parent := get_parent()
	if parent != null:
		parent.add_child(dart)
	var dir := _aim_dir if _aim_dir.length_squared() > 0.01 else Vector3(float(facing_dir), 0.0, 0.0)
	var muzzle := global_position + Vector3(float(facing_dir) * 0.95, 0.98, 0.0)
	dart.launch_dir(muzzle, dir)
	SfxManager.play_sound("blowpipe_fire", 0.08, -3.0)
	_visual_pivot.scale = Vector3(1.14, 0.90, 1.0)


func _set_tex(tex: Texture2D) -> void:
	if _front_sprite != null and _front_sprite.texture != tex:
		_front_sprite.texture = tex
		if _back_sprite != null:
			_back_sprite.texture = tex
