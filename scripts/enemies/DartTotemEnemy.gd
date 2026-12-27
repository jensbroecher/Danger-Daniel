class_name DartTotemEnemy
extends EnemyBase

## Stationary carved Tiki cardboard totem that telegraphs glowing amber eyes
## and fires horizontal blowdarts at Y + 1.08m (crouch under, jump over, or slash-deflect!).

var _tex_idle: Texture2D
var _tex_fire: Texture2D
var _fire_timer: float = 1.6
var _telegraph_timer: float = 0.0
var _fire_interval: float = 2.4


func _ready() -> void:
	max_hp = 3
	move_speed = 0.0
	contact_damage = 1
	drop_coins = 2
	super._ready()


func _get_hurt_sfx() -> String:
	return "bolt_stick"


func _get_death_sfx() -> String:
	return "totem_crumble"


func _setup_collision_and_visuals() -> void:
	_tex_idle = load("res://assets/sprites/totem_idle.png") as Texture2D
	_tex_fire = load("res://assets/sprites/totem_fire.png") as Texture2D

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.05, 2.0, 1.25)
	col.shape = box
	col.position = Vector3(0.0, 1.0, 0.0)
	add_child(col)

	_standee = CardboardBuilder.make_standee(_tex_idle, 0.0080, 0.10, Color(0.50, 0.38, 0.25), true)
	_standee.position = Vector3(0.0, 1.18, 0.0)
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
	var dx := player.global_position.x - global_position.x
	var dy := absf(player.global_position.y - global_position.y)
	if absf(dx) > 12.5 or dy > 3.6:
		_telegraph_timer = 0.0
		_set_tex(_tex_idle)
		return

	set_facing(1 if dx >= 0.0 else -1)

	if _telegraph_timer > 0.0:
		_telegraph_timer -= delta
		_set_tex(_tex_fire)
		_standee.position.x = sin(Time.get_ticks_msec() * 0.08) * 0.05
		if _telegraph_timer <= 0.0:
			_standee.position.x = 0.0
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
	var muzzle := global_position + Vector3(float(facing_dir) * 0.72, 1.08, 0.0)
	dart.launch(muzzle, float(facing_dir))
	SfxManager.play_sound("dart_fire", 0.06, -3.5)
	_visual_pivot.scale = Vector3(1.12, 0.92, 1.0)


func _set_tex(tex: Texture2D) -> void:
	if _front_sprite != null and _front_sprite.texture != tex:
		_front_sprite.texture = tex
		if _back_sprite != null:
			_back_sprite.texture = tex
