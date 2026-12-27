class_name DartProjectile
extends Node3D

## Sharp bamboo/cardboard blowdart fired by DartTotemEnemy.
## Can be crouched underneath, jumped over, OR deflected/sliced mid-air with the Machete!

const SPEED := 11.5
const WORLD_LAYER := 1
const PLAYER_LAYER := 2
const ENEMY_LAYER := 4
const INTERACTABLE_LAYER := 16

var velocity: Vector3 = Vector3.ZERO
var is_deflected: bool = false
var _life: float = 4.0
var _destroyed: bool = false
var _hit_area: Area3D
var _deflect_area: Area3D


func _ready() -> void:
	add_to_group("dart_projectiles")

	var tex := load("res://assets/sprites/projectile_dart.png") as Texture2D
	var st := CardboardBuilder.make_standee(tex, 0.0062, 0.025, Color(0.54, 0.40, 0.28), true)
	add_child(st)

	# Damage detection area (hits player normally, hits enemies once deflected!)
	_hit_area = Area3D.new()
	_hit_area.collision_layer = 0
	_hit_area.collision_mask = PLAYER_LAYER | ENEMY_LAYER
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.82, 0.34, 1.3)
	col.shape = box
	_hit_area.add_child(col)
	_hit_area.body_entered.connect(_on_body_entered)
	add_child(_hit_area)

	# Generous machete deflection hitbox on Interactables layer
	_deflect_area = Area3D.new()
	_deflect_area.name = "DeflectArea"
	_deflect_area.collision_layer = INTERACTABLE_LAYER
	_deflect_area.collision_mask = 0
	var dcol := CollisionShape3D.new()
	var dbox := BoxShape3D.new()
	dbox.size = Vector3(1.35, 0.85, 1.5)
	dcol.shape = dbox
	_deflect_area.add_child(dcol)
	add_child(_deflect_area)


func launch(start_pos: Vector3, dir_x: float) -> void:
	launch_dir(start_pos, Vector3(1.0 if dir_x >= 0.0 else -1.0, 0.0, 0.0))


func launch_dir(start_pos: Vector3, dir: Vector3) -> void:
	global_position = Vector3(start_pos.x, start_pos.y, 0.0)
	var d := Vector3(dir.x, dir.y, 0.0)
	if d.length_squared() < 0.0001:
		d = Vector3.RIGHT
	d = d.normalized()
	velocity = d * SPEED
	rotation.z = atan2(d.y, d.x)


func _physics_process(delta: float) -> void:
	if _destroyed:
		return
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return

	var prev_pos := global_position
	var next_pos := prev_pos + velocity * delta
	next_pos.z = 0.0

	var space := get_world_3d().direct_space_state
	if space != null:
		var q := PhysicsRayQueryParameters3D.create(prev_pos, next_pos, WORLD_LAYER)
		q.collide_with_bodies = true
		q.collide_with_areas = false
		if not space.intersect_ray(q).is_empty():
			_shatter_into_scraps(-signf(velocity.x))
			return

	global_position = next_pos


func _on_body_entered(body: Node3D) -> void:
	if _destroyed:
		return
	if is_deflected:
		if body is EnemyBase:
			var e := body as EnemyBase
			if not e.is_dead:
				e.take_damage(2, signf(velocity.x), null)
				_shatter_into_scraps(signf(velocity.x))
		return
	if body is PlayerAdventurer:
		(body as PlayerAdventurer).take_damage(1, signf(velocity.x))
		_shatter_into_scraps(signf(velocity.x))


func on_machete_hit(dir_x: float) -> void:
	if _destroyed or is_deflected:
		return
	is_deflected = true
	_life = 2.2
	var push_x := signf(dir_x) if dir_x != 0.0 else -signf(velocity.x)
	if push_x == 0.0:
		push_x = 1.0
	velocity = Vector3(push_x * SPEED * 1.45, 0.0, 0.0)
	rotation.z = atan2(velocity.y, velocity.x)
	# Quick bright spark flash on deflected dart
	var parent := get_parent()
	if parent != null:
		for i in range(4):
			var sp := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(0.16, 0.16)
			sp.mesh = q
			sp.material_override = CardboardMaterials.get_solid_paper_mat(
				Color(1.0, 0.96, 0.65),
				0.25,
				Color(1.0, 0.90, 0.40),
				1.6
			)
			parent.add_child(sp)
			sp.global_position = global_position + Vector3(0.0, 0.0, 0.18)
			var tw := sp.create_tween()
			tw.set_parallel(true)
			tw.tween_property(sp, "global_position", sp.global_position + Vector3(push_x * randf_range(0.4, 1.2), randf_range(-0.7, 0.9), 0.1), 0.20)
			tw.tween_property(sp, "scale", Vector3.ZERO, 0.20)
			tw.chain().tween_callback(sp.queue_free)


func _shatter_into_scraps(dir_x: float) -> void:
	_destroyed = true
	var parent := get_parent()
	if parent != null:
		for i in range(4):
			var p := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(0.18, 0.14)
			p.mesh = q
			p.material_override = CardboardMaterials.get_solid_paper_mat(
				Color(0.95, 0.65, 0.24) if i % 2 == 0 else Color(0.76, 0.60, 0.40)
			)
			var start := global_position
			parent.add_child(p)
			p.global_position = start
			var tw := p.create_tween()
			tw.set_parallel(true)
			tw.tween_property(p, "global_position", start + Vector3(signf(dir_x) * randf_range(0.6, 1.8), randf_range(-0.6, 1.1), 0.2), 0.34)
			tw.tween_property(p, "rotation_degrees", Vector3(0, 0, randf_range(-240, 240)), 0.34)
			tw.tween_property(p, "scale", Vector3.ZERO, 0.14).set_delay(0.20)
			tw.chain().tween_callback(p.queue_free)
	queue_free()
