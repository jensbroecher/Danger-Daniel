class_name EnemyBase
extends CharacterBody3D

## Base class for 2.5D cardboard cutout enemies locked to Z = 0.

signal died(enemy: Node)

const WORLD_LAYER := 1
const PLAYER_LAYER := 2
const ENEMY_LAYER := 4

@export var max_hp: int = 2
@export var move_speed: float = 2.4
@export var contact_damage: int = 1
@export var drop_coins: int = 1
@export var dramatic_fall_on_death: bool = false

var hp: int = 2
var facing_dir: int = -1
var is_dead: bool = false
var illuminated_timer: float = 0.0
var spawn_origin: Vector3 = Vector3.ZERO
var patrol_half_width: float = 3.2

var _last_hit_dir_x: float = 1.0
var _is_falling_offscreen: bool = false
var _fall_vel: Vector3 = Vector3.ZERO
var _fall_spin: float = 0.0
var _fall_elapsed: float = 0.0

var _hit_flash_timer: float = 0.0
var _anim_time: float = 0.0
var _flip_tween: Tween

var _visual_pivot: Node3D
var _standee: Node3D
var _front_sprite: Sprite3D
var _back_sprite: Sprite3D
var _hurtbox: Area3D


func _ready() -> void:
	add_to_group("enemies")
	hp = max_hp
	spawn_origin = global_position
	collision_layer = ENEMY_LAYER
	collision_mask = WORLD_LAYER
	axis_lock_linear_z = true

	_visual_pivot = Node3D.new()
	_visual_pivot.name = "VisualPivot"
	add_child(_visual_pivot)

	_setup_collision_and_visuals()
	_setup_hurtbox()


func _setup_collision_and_visuals() -> void:
	pass


func _setup_hurtbox() -> void:
	_hurtbox = Area3D.new()
	_hurtbox.name = "Hurtbox"
	_hurtbox.collision_layer = ENEMY_LAYER
	_hurtbox.collision_mask = PLAYER_LAYER
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.05, 1.30, 1.35)
	col.shape = box
	col.position = Vector3(0.0, 0.70, 0.0)
	_hurtbox.add_child(col)
	_hurtbox.body_entered.connect(_on_hurtbox_body_entered)
	add_child(_hurtbox)


func _on_hurtbox_body_entered(body: Node3D) -> void:
	if is_dead:
		return
	if body.has_method("take_damage"):
		var push_dir: float = 1.0 if body.global_position.x >= global_position.x else -1.0
		body.take_damage(contact_damage, push_dir)


func set_facing(new_dir: int) -> void:
	if new_dir == facing_dir:
		return
	facing_dir = 1 if new_dir >= 0 else -1
	var target_y: float = 0.0 if facing_dir > 0 else PI
	if _flip_tween != null and _flip_tween.is_valid():
		_flip_tween.kill()
	_flip_tween = create_tween()
	_flip_tween.tween_property(_visual_pivot, "rotation:y", target_y, 0.14).set_trans(Tween.TRANS_SINE)


func on_illuminated(delta: float) -> void:
	illuminated_timer = maxf(illuminated_timer, 0.25)
	var _d := delta


func _get_hurt_sfx() -> String:
	return "cardboard_pop"


func _get_death_sfx() -> String:
	return "bug_die"


func _get_death_vol_db() -> float:
	return -2.5


func _process(delta: float) -> void:
	if _is_falling_offscreen:
		_fall_elapsed += delta
		_fall_vel.y -= 28.0 * delta
		global_position += _fall_vel * delta
		if _visual_pivot != null:
			_visual_pivot.rotation.z += _fall_spin * delta
		if _fall_elapsed >= 1.6 or global_position.y < spawn_origin.y - 18.0:
			queue_free()


func take_damage(amount: int, hit_dir_x: float = 0.0, bolt: Node3D = null) -> void:
	if is_dead:
		return
	hp -= amount
	_hit_flash_timer = 0.18
	if hit_dir_x != 0.0:
		_last_hit_dir_x = signf(hit_dir_x)
		velocity.x = _last_hit_dir_x * 4.8
		velocity.y = 3.2
	_visual_pivot.scale = Vector3(1.16, 0.84, 1.0)
	if bolt != null:
		SfxManager.play_sound("bolt_hit_enemy", 0.08, -2.0)

	if hp <= 0:
		_die()
	else:
		SfxManager.play_sound(_get_hurt_sfx(), 0.12, -4.0)


func _die() -> void:
	is_dead = true
	collision_layer = 0
	if _hurtbox != null:
		_hurtbox.monitoring = false
		_hurtbox.collision_layer = 0
	SfxManager.play_sound(_get_death_sfx(), 0.12, _get_death_vol_db())
	died.emit(self)

	# Drop gold paper coin(s)
	var parent_node := get_parent()
	if parent_node != null and drop_coins > 0:
		for i in range(drop_coins):
			var coin := PickupItem.new()
			coin.item_type = PickupItem.ItemType.COIN
			coin.position = global_position + Vector3(randf_range(-0.4, 0.4), 0.75, 0.0)
			parent_node.add_child(coin)

	if dramatic_fall_on_death:
		# Classic console dramatic off-screen drop in front of ALL platforms and proscenium props!
		set_physics_process(false)
		global_position.z = 2.65
		_fall_vel = Vector3(_last_hit_dir_x * 2.6, 8.8, 0.0)
		_fall_spin = -_last_hit_dir_x * 9.5
		_fall_elapsed = 0.0
		_is_falling_offscreen = true
		if _front_sprite != null:
			_front_sprite.modulate = Color(1.0, 0.65, 0.58)
			_front_sprite.no_depth_test = true
			_front_sprite.render_priority = 65
			_front_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if _back_sprite != null:
			_back_sprite.no_depth_test = true
			_back_sprite.render_priority = 64
			_back_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return

	# Cardboard standee topples flat onto the diorama stage
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_visual_pivot, "rotation:x", deg_to_rad(-86.0), 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(_visual_pivot, "position:y", -0.1, 0.36)
	tw.chain().tween_interval(0.35)
	tw.chain().tween_callback(queue_free)


func _has_floor_ahead(dir_x: int) -> bool:
	var space := get_world_3d().direct_space_state
	if space == null:
		return true
	var from_pt := global_position + Vector3(float(dir_x) * 0.65, 0.35, 0.0)
	var to_pt := from_pt + Vector3(0.0, -1.05, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from_pt, to_pt, WORLD_LAYER)
	return not space.intersect_ray(query).is_empty()


func _update_common_visuals(delta: float) -> void:
	_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
	illuminated_timer = maxf(0.0, illuminated_timer - delta)
	_visual_pivot.scale = _visual_pivot.scale.lerp(Vector3.ONE, minf(1.0, delta * 12.0))
	if _front_sprite != null:
		if _hit_flash_timer > 0.0:
			_front_sprite.modulate = Color(1.0, 0.42, 0.35)
		elif illuminated_timer > 0.0:
			_front_sprite.modulate = Color(1.18, 1.12, 0.92)
		else:
			_front_sprite.modulate = Color.WHITE


func _find_player() -> PlayerAdventurer:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return null
	return players[0] as PlayerAdventurer
