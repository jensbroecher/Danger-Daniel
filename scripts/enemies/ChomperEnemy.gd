class_name ChomperEnemy
extends EnemyBase

## Snap-paper jungle flytrap plant that stays coiled until an explorer nears,
## then opens wide with a brief telegraph and snaps forward/upward!

var _tex_closed: Texture2D
var _tex_open: Texture2D
var _snap_timer: float = 0.0
var _cooldown: float = 0.0


func _ready() -> void:
	max_hp = 2
	move_speed = 0.0
	contact_damage = 1
	drop_coins = 1
	super._ready()


func _get_hurt_sfx() -> String:
	return "chomper_snap"


func _get_death_sfx() -> String:
	return "vine_cut"


func _setup_collision_and_visuals() -> void:
	_tex_closed = load("res://assets/sprites/chomper_closed.png") as Texture2D
	_tex_open = load("res://assets/sprites/chomper_open.png") as Texture2D

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.48
	cap.height = 1.25
	col.shape = cap
	col.position = Vector3(0.0, 0.65, 0.0)
	add_child(col)

	_standee = CardboardBuilder.make_standee(_tex_closed, 0.0074, 0.065, Color(0.45, 0.50, 0.32), true)
	_standee.position = Vector3(0.0, 0.78, 0.0)
	_visual_pivot.add_child(_standee)
	_front_sprite = _standee.get_node("Front") as Sprite3D
	_back_sprite = _standee.get_node_or_null("Back") as Sprite3D


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	_update_common_visuals(delta)

	var player := _find_player()
	if player != null:
		set_facing(1 if player.global_position.x >= global_position.x else -1)

	if _snap_timer > 0.0:
		_snap_timer -= delta
		if _snap_timer > 0.22:
			# Windup open jaw telegraph
			_set_tex(_tex_open)
			_visual_pivot.scale = Vector3(0.90, 1.18, 1.0)
		else:
			# Snap forward lunge
			_set_tex(_tex_closed)
			_standee.position.x = 0.32
	else:
		_standee.position.x = lerpf(_standee.position.x, 0.0, delta * 10.0)
		if player != null and _cooldown <= 0.0:
			var dist := global_position.distance_to(player.global_position)
			if dist < 2.95:
				_snap_timer = 0.58
				_cooldown = 1.35
				SfxManager.play_sound("chomper_snap", 0.10, -3.0)
		else:
			_set_tex(_tex_closed)


func _set_tex(tex: Texture2D) -> void:
	if _front_sprite != null and _front_sprite.texture != tex:
		_front_sprite.texture = tex
		if _back_sprite != null:
			_back_sprite.texture = tex
