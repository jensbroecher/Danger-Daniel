class_name CardboardRaft
extends Node3D

## Self-driving lashed bamboo cardboard raft for the Underground Rapids stage!
## Starts waiting at the west dock, launches automatically once the explorer boards,
## rides across rushing cavern terraces AND plunges down cascading waterfalls while
## the player shoots at Blowdart Hunters, Bats, Hornets, and Dart Totems.
## Includes a mounted QuiverRack at the stern so the player never runs out of bolts!

signal ride_started()
signal waterfall_entered(index: int)
signal ride_finished()

@export var river_waypoints: Array[Vector2] = []
@export var flat_speed: float = 4.6
@export var waterfall_speed: float = 7.4
@export var raft_width: float = 4.2

var is_riding: bool = false
var is_docked: bool = false
var waterfalls_cleared: int = 0
var _wp_idx: int = 0
var _in_waterfall: bool = false
var _bob_time: float = 0.0
var _prev_pos: Vector3 = Vector3.ZERO
var _deck_body: StaticBody3D
var _visual_root: Node3D
var _rider: PlayerAdventurer = null


func _ready() -> void:
	set_meta("fold_role", "bridge")
	_visual_root = Node3D.new()
	_visual_root.name = "VisualPivot"
	add_child(_visual_root)

	# Thick rock-solid StaticBody3D hull so jumping onto the raft never tunnels through!
	_deck_body = StaticBody3D.new()
	_deck_body.collision_layer = CardboardBuilder.WORLD_LAYER
	_deck_body.collision_mask = 0
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(raft_width + 0.35, 0.90, 2.2)
	col.shape = box
	col.position = Vector3(0.0, -0.12, 0.0)
	_deck_body.add_child(col)
	add_child(_deck_body)

	# Die-cut lashed bamboo raft cutout
	var tex := load("res://assets/sprites/prop_raft.png") as Texture2D
	var st := CardboardBuilder.make_standee(tex, 0.0135, 0.08, Color(0.56, 0.42, 0.28), true)
	st.position = Vector3(0.0, 0.28, -0.18)
	_visual_root.add_child(st)

	# Warm bow lantern lighting up the subterranean river & incoming waterfalls!
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.84, 0.48)
	lamp.light_energy = 3.2
	lamp.omni_range = 10.5
	lamp.position = Vector3(1.85, 1.35, 0.65)
	_visual_root.add_child(lamp)

	# Mounted stern QuiverRack offset cleanly forward in Z so it never Z-fights the raft standee!
	var quiver := QuiverRack.new()
	quiver.name = "RaftQuiverRack"
	quiver.position = Vector3(-1.38, 0.34, 0.16)
	add_child(quiver)

	# Boarding trigger Area3D
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 2 # Player
	var acol := CollisionShape3D.new()
	var abox := BoxShape3D.new()
	abox.size = Vector3(raft_width + 0.1, 2.2, 2.0)
	acol.shape = abox
	acol.position = Vector3(0.0, 1.0, 0.0)
	area.add_child(acol)
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)
	add_child(area)

	if not river_waypoints.is_empty():
		global_position = Vector3(river_waypoints[0].x, river_waypoints[0].y, 0.0)
	_prev_pos = global_position


func _on_body_entered(body: Node3D) -> void:
	if body is PlayerAdventurer:
		var p := body as PlayerAdventurer
		_rider = p
		p.riding_raft = self
		if not is_riding and not is_docked:
			start_ride()


func _on_body_exited(body: Node3D) -> void:
	if body == _rider:
		_rider.riding_raft = null
		_rider = null


func start_ride() -> void:
	if is_riding or is_docked or river_waypoints.size() < 2:
		return
	is_riding = true
	_wp_idx = 1
	SfxManager.play_sound("water_splash", 0.08, -4.5)
	ride_started.emit()


func reset_to_start() -> void:
	is_riding = false
	is_docked = false
	_in_waterfall = false
	waterfalls_cleared = 0
	_wp_idx = 0
	_rider = null
	if not river_waypoints.is_empty():
		global_position = Vector3(river_waypoints[0].x, river_waypoints[0].y, 0.0)
	_prev_pos = global_position
	if _visual_root != null:
		_visual_root.rotation.z = 0.0


func _physics_process(delta: float) -> void:
	_bob_time += delta
	_prev_pos = global_position

	if is_riding and _wp_idx < river_waypoints.size():
		var target_2d: Vector2 = river_waypoints[_wp_idx]
		var target := Vector3(target_2d.x, target_2d.y, 0.0)
		var diff := target - global_position
		diff.z = 0.0
		var falling_now := diff.y < -0.55 and absf(diff.x) > 0.1
		if falling_now and not _in_waterfall:
			_in_waterfall = true
			SfxManager.play_sound("waterfall_roar", 0.04, -3.5)
			waterfall_entered.emit(waterfalls_cleared)
		elif not falling_now and _in_waterfall:
			_in_waterfall = false
			waterfalls_cleared += 1
			SfxManager.play_sound("water_splash", 0.08, -2.0)
			_spawn_splash_burst()
			var rn := get_parent()
			if rn != null and rn.get_parent() != null and rn.get_parent().get_parent() != null:
				var main_n := rn.get_parent().get_parent()
				if main_n.has_node("CameraRig"):
					main_n.get_node("CameraRig").call("add_shake", 0.24, 0.24)

		var spd := waterfall_speed if falling_now else flat_speed
		var step := spd * delta
		if diff.length() <= step:
			global_position = target
			_wp_idx += 1
			if _wp_idx >= river_waypoints.size():
				if _in_waterfall:
					_in_waterfall = false
					waterfalls_cleared += 1
					SfxManager.play_sound("water_splash", 0.08, -2.0)
					_spawn_splash_burst()
				is_riding = false
				is_docked = true
				ride_finished.emit()
		else:
			global_position += diff.normalized() * step

		var target_tilt := atan2(diff.y, maxf(0.5, absf(diff.x))) * 0.45 if falling_now else sin(_bob_time * 3.8) * 0.03
		_visual_root.rotation.z = lerpf(_visual_root.rotation.z, target_tilt, minf(1.0, delta * 9.0))
	else:
		_visual_root.position.y = sin(_bob_time * 2.4) * 0.07
		_visual_root.rotation.z = sin(_bob_time * 1.9) * 0.025

	# Explicitly carry rider along raft delta so plunges feel rock-solid!
	var moved := global_position - _prev_pos
	moved.z = 0.0
	if is_instance_valid(_rider) and not _rider.is_dead:
		if moved.length_squared() > 0.000001 and _rider.global_position.y >= global_position.y - 0.5 and absf(_rider.global_position.x - global_position.x) <= raft_width * 0.62:
			_rider.global_position += moved
		_rider.last_safe_position = global_position + Vector3(0.0, 0.52, 0.0)


func _spawn_splash_burst() -> void:
	var parent := get_parent()
	if parent == null:
		return
	for i in range(8):
		var p := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(randf_range(0.22, 0.36), randf_range(0.18, 0.30))
		p.mesh = q
		p.material_override = CardboardMaterials.get_solid_paper_mat(
			Color(0.84, 0.94, 0.96) if i % 2 == 0 else Color(0.42, 0.68, 0.78)
		)
		parent.add_child(p)
		p.global_position = global_position + Vector3(randf_range(-1.6, 1.8), 0.3, 0.4)
		var tw := p.create_tween()
		tw.set_parallel(true)
		tw.tween_property(p, "global_position", p.global_position + Vector3(randf_range(-1.8, 2.2), randf_range(1.4, 2.8), 0.2), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "rotation_degrees", Vector3(0, 0, randf_range(-200, 200)), 0.45)
		tw.tween_property(p, "scale", Vector3.ZERO, 0.18).set_delay(0.27)
		tw.chain().tween_callback(p.queue_free)
