class_name CrossbowBolt
extends Node3D

## Recoverable crossbow bolt with 4 states:
##   FLYING -> STUCK_WORLD | EMBEDDED_ENEMY | DROPPED_GROUND
## Players can walk close to stuck or dropped bolts (or yank them off living
## enemies / collect them after defeating the enemy) to refill their quiver.

enum State {
	FLYING,
	STUCK_WORLD,
	EMBEDDED_ENEMY,
	DROPPED_GROUND,
}

const SPEED := 21.0
const BOLT_GRAVITY := 7.5
const DROP_GRAVITY := 22.0
const PICKUP_RADIUS := 1.20
const PICKUP_DELAY := 0.22

const WORLD_LAYER := 1
const ENEMY_LAYER := 4
const INTERACTABLE_LAYER := 16

var state: State = State.FLYING
var velocity: Vector3 = Vector3.ZERO
var pickup_timer: float = 0.0
var resting_on_floor: bool = false
var _bob_time: float = 0.0
var _wobble_tween: Tween
var _embedded_enemy: Node3D = null
var _embedded_local_offset: Vector3 = Vector3.ZERO
var _visual_root: Node3D
var _glint: MeshInstance3D
var _drop_base_y: float = 0.0
var _damage: int = 2
var _shooter: Node3D = null


func _ready() -> void:
	var tex: Texture2D = load("res://assets/sprites/projectile_bolt.png") as Texture2D
	_visual_root = CardboardBuilder.make_standee(tex, 0.0056, 0.025, Color(0.55, 0.42, 0.30), true)
	add_child(_visual_root)

	# Small warm brass/amber glint diamond above recoverable bolts so they are easy to spot
	_glint = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.22, 0.22)
	_glint.mesh = quad
	_glint.position = Vector3(0.0, 0.42, 0.08)
	_glint.rotation_degrees = Vector3(0.0, 0.0, 45.0)
	_glint.material_override = CardboardMaterials.get_solid_paper_mat(
		Color(1.0, 0.88, 0.40),
		0.4,
		Color(1.0, 0.82, 0.28),
		1.4
	)
	_glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glint.visible = false
	add_child(_glint)

	add_to_group("crossbow_bolts")


func launch(start_pos: Vector3, direction: Vector3, shooter: Node3D = null, speed: float = SPEED) -> void:
	global_position = Vector3(start_pos.x, start_pos.y, 0.0)
	velocity = Vector3(direction.x, direction.y, 0.0).normalized() * speed
	_shooter = shooter
	state = State.FLYING
	_update_visual_angle()


func is_recoverable() -> bool:
	return state != State.FLYING


func _update_visual_angle() -> void:
	if _visual_root != null and velocity.length_squared() > 0.0001:
		_visual_root.rotation.z = atan2(velocity.y, velocity.x)


func _physics_process(delta: float) -> void:
	if state == State.FLYING:
		_step_flying(delta)
	elif state == State.STUCK_WORLD:
		pickup_timer = maxf(0.0, pickup_timer - delta)
		_bob_time += delta
		_glint.visible = true
		_glint.position.y = 0.40 + sin(_bob_time * 5.0) * 0.07
		_check_player_pickup()
	elif state == State.EMBEDDED_ENEMY:
		pickup_timer = maxf(0.0, pickup_timer - delta)
		if not is_instance_valid(_embedded_enemy):
			drop_to_ground(Vector3(0.0, 2.2, 0.0))
			return
		global_position = _embedded_enemy.global_position + _embedded_local_offset
		global_position.z = 0.08
		_bob_time += delta
		_glint.visible = true
		_glint.position.y = 0.42 + sin(_bob_time * 6.0) * 0.06
		_check_player_pickup()
	elif state == State.DROPPED_GROUND:
		pickup_timer = maxf(0.0, pickup_timer - delta)
		_step_dropped(delta)
		_check_player_pickup()


func _step_flying(delta: float) -> void:
	velocity.y -= BOLT_GRAVITY * delta
	var prev_pos := global_position
	var next_pos := prev_pos + velocity * delta
	next_pos.z = 0.0
	_update_visual_angle()

	var space := get_world_3d().direct_space_state
	if space == null:
		global_position = next_pos
		return

	# 1. Check enemies first along flight segment
	var enemy_query := PhysicsRayQueryParameters3D.create(prev_pos, next_pos, ENEMY_LAYER)
	enemy_query.collide_with_areas = true
	enemy_query.collide_with_bodies = true
	var enemy_hit := space.intersect_ray(enemy_query)
	if not enemy_hit.is_empty():
		var target: Object = enemy_hit["collider"]
		var enemy_node: Node = _resolve_enemy_node(target)
		if enemy_node != null and enemy_node.has_method("take_damage"):
			var hit_dir: float = 1.0 if velocity.x >= 0.0 else -1.0
			var hit_pos: Vector3 = enemy_hit["position"]
			global_position = Vector3(hit_pos.x, hit_pos.y, 0.05)
			enemy_node.take_damage(_damage, hit_dir, self)
			if is_instance_valid(enemy_node) and enemy_node.get("hp") != null and int(enemy_node.get("hp")) > 0:
				_embed_in_enemy(enemy_node as Node3D, hit_pos)
			else:
				drop_to_ground(Vector3(-hit_dir * 1.6, 3.8, 0.0))
			return

	# 2. Check interactables (GearSwitch, Crate, VineBarrier)
	var int_query := PhysicsRayQueryParameters3D.create(prev_pos, next_pos, INTERACTABLE_LAYER)
	int_query.collide_with_areas = true
	int_query.collide_with_bodies = true
	var int_hit := space.intersect_ray(int_query)
	if not int_hit.is_empty():
		var collider: Object = int_hit["collider"]
		var hit_pos: Vector3 = int_hit["position"]
		if collider.has_method("on_bolt_hit"):
			var action: String = str(collider.call("on_bolt_hit", self, hit_pos))
			if action == "stick":
				_stick_in_world(hit_pos)
				return
			elif action == "drop":
				drop_to_ground(Vector3(-signf(velocity.x) * 1.2, 3.4, 0.0))
				return
		elif collider is Node and (collider as Node).get_parent() != null and (collider as Node).get_parent().has_method("on_bolt_hit"):
			var p := (collider as Node).get_parent()
			var action: String = str(p.call("on_bolt_hit", self, hit_pos))
			if action == "stick":
				_stick_in_world(hit_pos)
				return
			elif action == "drop":
				drop_to_ground(Vector3(-signf(velocity.x) * 1.2, 3.4, 0.0))
				return

	# 3. Check solid World geometry
	var world_query := PhysicsRayQueryParameters3D.create(prev_pos, next_pos, WORLD_LAYER)
	world_query.collide_with_bodies = true
	world_query.collide_with_areas = false
	var world_hit := space.intersect_ray(world_query)
	if not world_hit.is_empty():
		_stick_in_world(world_hit["position"])
		return

	global_position = next_pos
	if global_position.y < -18.0 or absf(global_position.x) > 85.0:
		queue_free()


func _resolve_enemy_node(target: Object) -> Node:
	if target == null:
		return null
	if target.has_method("take_damage"):
		return target as Node
	if target is Node:
		var p := (target as Node).get_parent()
		if p != null and p.has_method("take_damage"):
			return p
	return null


func _stick_in_world(hit_pos: Vector3) -> void:
	var dir := velocity.normalized() if velocity.length_squared() > 0.001 else Vector3.RIGHT
	global_position = Vector3(hit_pos.x - dir.x * 0.14, hit_pos.y - dir.y * 0.14, 0.06)
	state = State.STUCK_WORLD
	pickup_timer = PICKUP_DELAY
	SfxManager.play_sound("bolt_stick", 0.08, -3.0)
	_play_stick_wobble()


func _embed_in_enemy(enemy: Node3D, hit_pos: Vector3) -> void:
	state = State.EMBEDDED_ENEMY
	_embedded_enemy = enemy
	_embedded_local_offset = hit_pos - enemy.global_position
	_embedded_local_offset.z = 0.08
	pickup_timer = PICKUP_DELAY
	_play_stick_wobble()
	if enemy.has_signal("died"):
		var cb := Callable(self, "_on_embedded_enemy_died")
		if not enemy.is_connected("died", cb):
			enemy.connect("died", cb)


func _on_embedded_enemy_died(_enemy: Node) -> void:
	if state == State.EMBEDDED_ENEMY:
		drop_to_ground(Vector3(randf_range(-1.4, 1.4), 3.6, 0.0))


func drop_to_ground(initial_vel: Vector3) -> void:
	state = State.DROPPED_GROUND
	_embedded_enemy = null
	velocity = Vector3(initial_vel.x, initial_vel.y, 0.0)
	resting_on_floor = false
	pickup_timer = 0.16
	global_position.z = 0.06


func _step_dropped(delta: float) -> void:
	_bob_time += delta
	_glint.visible = true
	if resting_on_floor:
		global_position.y = _drop_base_y + sin(_bob_time * 4.5) * 0.06
		_visual_root.rotation.z = lerpf(_visual_root.rotation.z, 0.16, delta * 8.0)
		_glint.position.y = 0.36 + sin(_bob_time * 5.0) * 0.06
		return

	velocity.y -= DROP_GRAVITY * delta
	var prev_pos := global_position
	var next_pos := prev_pos + velocity * delta
	next_pos.z = 0.06

	var space := get_world_3d().direct_space_state
	if space != null and velocity.y <= 0.0:
		var query := PhysicsRayQueryParameters3D.create(prev_pos + Vector3(0, 0.15, 0), next_pos + Vector3(0, -0.18, 0), WORLD_LAYER)
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			_drop_base_y = hit["position"].y + 0.24
			global_position = Vector3(next_pos.x, _drop_base_y, 0.06)
			velocity = Vector3.ZERO
			resting_on_floor = true
			return

	global_position = next_pos
	_visual_root.rotation.z += delta * 7.5
	if global_position.y < -18.0:
		queue_free()


func _play_stick_wobble() -> void:
	if _wobble_tween != null and _wobble_tween.is_valid():
		_wobble_tween.kill()
	var base_rot := _visual_root.rotation.z
	_wobble_tween = create_tween()
	_wobble_tween.tween_property(_visual_root, "rotation:z", base_rot + 0.16, 0.04)
	_wobble_tween.tween_property(_visual_root, "rotation:z", base_rot - 0.10, 0.05)
	_wobble_tween.tween_property(_visual_root, "rotation:z", base_rot + 0.05, 0.05)
	_wobble_tween.tween_property(_visual_root, "rotation:z", base_rot, 0.06)


func _check_player_pickup() -> void:
	if pickup_timer > 0.0:
		return
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var player := players[0] as PlayerAdventurer
	if player == null:
		return
	var dist := Vector2(global_position.x - player.global_position.x, global_position.y - (player.global_position.y + 0.85)).length()
	if dist <= PICKUP_RADIUS:
		if player.bolts < player.max_bolts:
			player.collect_bolt(1)
			queue_free()
