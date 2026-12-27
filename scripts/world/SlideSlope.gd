class_name SlideSlope
extends Node3D

## Tilted corrugated cardboard jungle chute that puts PlayerAdventurer into
## a thrilling boot-first downhill slide while still allowing jumps, crouches,
## machete slashes, and crossbow shots!

@export var start_pos: Vector3 = Vector3(-22.0, 14.0, 0.0)
@export var end_pos: Vector3 = Vector3(-8.0, 9.6, 0.0)
@export var thickness: float = 0.95
@export var depth: float = 2.4
@export var is_dark: bool = false


func _ready() -> void:
	set_meta("fold_role", "bridge")
	var diff := end_pos - start_pos
	var length := maxf(1.0, Vector2(diff.x, diff.y).length())
	var angle := atan2(diff.y, diff.x)
	var mid := (start_pos + end_pos) * 0.5

	var tilt_root := Node3D.new()
	tilt_root.position = mid
	tilt_root.rotation.z = angle
	add_child(tilt_root)

	# Solid angled slide deck
	var body := StaticBody3D.new()
	body.collision_layer = CardboardBuilder.WORLD_LAYER
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(length + 0.25, thickness, depth)
	col.shape = box
	col.position = Vector3(0.0, -thickness * 0.5, 0.0)
	body.add_child(col)
	tilt_root.add_child(body)

	# Visual cardboard deck + exposed corrugated front rim + moss strip (inset to prevent Z-fighting!)
	var base_h := maxf(0.1, thickness - 0.20)
	var deck := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(length + 0.14, base_h, depth - 0.06)
	deck.mesh = dm
	deck.position = Vector3(0.0, -0.18 - base_h * 0.5, 0.0)
	deck.material_override = CardboardMaterials.get_temple_frieze_mat(Vector3(maxf(1.0, length * 0.35), 1.0, 1.0), is_dark)
	tilt_root.add_child(deck)

	var top_mi := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(length + 0.18, 0.20, depth + 0.04)
	top_mi.mesh = tm
	top_mi.position = Vector3(0.0, -0.08, 0.0)
	top_mi.material_override = CardboardMaterials.get_cardboard_face_mat(Vector3(maxf(1.0, length * 0.4), 1.0, 1.0), Color(0.96, 0.90, 0.78))
	tilt_root.add_child(top_mi)

	var edge_mi := MeshInstance3D.new()
	var eq := QuadMesh.new()
	eq.size = Vector2(length + 0.18, 0.20)
	edge_mi.mesh = eq
	edge_mi.position = Vector3(0.0, -0.08, depth * 0.5 + 0.046)
	edge_mi.material_override = CardboardMaterials.get_cardboard_edge_mat(length)
	edge_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tilt_root.add_child(edge_mi)

	if not is_dark:
		var moss := MeshInstance3D.new()
		var mq := QuadMesh.new()
		mq.size = Vector2(length + 0.22, 0.52)
		moss.mesh = mq
		moss.position = Vector3(0.0, -0.22, depth * 0.5 + 0.076)
		moss.material_override = CardboardMaterials.get_paper_moss_mat(length)
		moss.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tilt_root.add_child(moss)

	# Trigger Area3D slightly above the chute surface to activate downhill slide pose/speed
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 2 # Player
	var acol := CollisionShape3D.new()
	var abox := BoxShape3D.new()
	abox.size = Vector3(length, 1.65, 1.8)
	acol.shape = abox
	acol.position = Vector3(0.0, 0.72, 0.0)
	area.add_child(acol)
	area.body_entered.connect(func(b: Node3D):
		if b is PlayerAdventurer:
			(b as PlayerAdventurer).enter_slide_zone()
	)
	area.body_exited.connect(func(b: Node3D):
		if b is PlayerAdventurer:
			(b as PlayerAdventurer).exit_slide_zone()
	)
	tilt_root.add_child(area)
