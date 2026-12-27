class_name CardboardBuilder
extends RefCounted

## Reusable procedural 3D diorama builders for Paperfold Chronicles.
## Gives every 2D cutout slab thickness, corrugated front edges, paper moss,
## masking tape, real 3D shadow casting, and paper-crease VisualPivots so
## rooms can unfold like a cardboard pop-up book on entry.

const WORLD_LAYER := 1
const HAZARD_LAYER := 8
const INTERACTABLE_LAYER := 16


static func make_standee(
	tex: Texture2D,
	pixel_size: float = 0.0085,
	thickness: float = 0.065,
	back_tint: Color = Color(0.60, 0.45, 0.30, 1.0),
	cast_shadow: bool = true
) -> Node3D:
	var root := Node3D.new()
	root.name = "Standee"

	var front := Sprite3D.new()
	front.name = "Front"
	front.texture = tex
	front.pixel_size = pixel_size
	front.shaded = true
	front.double_sided = true
	front.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	front.alpha_scissor_threshold = 0.45
	front.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(front)

	if thickness > 0.005:
		var back := Sprite3D.new()
		back.name = "Back"
		back.texture = tex
		back.pixel_size = pixel_size
		back.modulate = back_tint
		back.shaded = true
		back.double_sided = true
		back.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		back.alpha_scissor_threshold = 0.45
		back.position = Vector3(0.0, 0.0, -thickness)
		back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(back)

	return root


static func make_tape_patch(pos: Vector3, size: Vector2 = Vector2(0.82, 0.30), rot_deg: float = -12.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	mi.mesh = quad
	mi.material_override = CardboardMaterials.get_masking_tape_mat()
	mi.position = pos
	mi.rotation_degrees = Vector3(0.0, 0.0, rot_deg)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func make_platform(
	size: Vector3,
	pos: Vector3,
	has_moss: bool = true,
	is_dark: bool = false,
	add_tape: bool = true,
	collide_z_depth: float = 1.6
) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "CardboardPlatform"
	body.position = pos
	body.collision_layer = WORLD_LAYER
	body.collision_mask = 0
	body.set_meta("fold_role", "platform")

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, size.y, maxf(size.z, collide_z_depth))
	col.shape = box
	body.add_child(col)

	var deck_h: float = minf(0.28, size.y)
	var half_h: float = size.y * 0.5
	var half_z: float = size.z * 0.5

	# VisualPivot sits on the back-bottom cardboard crease so unfolding hinges cleanly
	var pivot := Node3D.new()
	pivot.name = "VisualPivot"
	var pivot_off := Vector3(0.0, half_h, half_z)
	pivot.position = -pivot_off
	body.add_child(pivot)

	# Main corrugated/frieze structural base below the top deck (slightly inset in Y to prevent Z-fighting!)
	var base_h: float = size.y - deck_h
	if base_h > 0.06:
		var base_mi := MeshInstance3D.new()
		var base_mesh := BoxMesh.new()
		base_mesh.size = Vector3(size.x - 0.06, base_h - 0.02, size.z - 0.08)
		base_mi.mesh = base_mesh
		base_mi.position = Vector3(0.0, -deck_h * 0.5 - 0.01, -0.04) + pivot_off
		var uv := Vector3(maxf(1.0, size.x * 0.35), maxf(1.0, base_h * 0.35), 1.0)
		base_mi.material_override = CardboardMaterials.get_temple_frieze_mat(uv, is_dark)
		base_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		pivot.add_child(base_mi)

	# Top kraft cardboard deck slab
	var deck_mi := MeshInstance3D.new()
	var deck_mesh := BoxMesh.new()
	deck_mesh.size = Vector3(size.x, deck_h, size.z)
	deck_mi.mesh = deck_mesh
	deck_mi.position = Vector3(0.0, half_h - deck_h * 0.5, 0.0) + pivot_off
	var deck_tint := Color(0.58, 0.50, 0.44) if is_dark else Color(1.0, 0.96, 0.90)
	deck_mi.material_override = CardboardMaterials.get_cardboard_face_mat(Vector3(maxf(1.0, size.x * 0.38), 1.0, 1.0), deck_tint)
	deck_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	pivot.add_child(deck_mi)

	# Front exposed sinusoidal corrugated flute strip along the deck rim
	var edge_mi := MeshInstance3D.new()
	var edge_quad := QuadMesh.new()
	edge_quad.size = Vector2(size.x, deck_h)
	edge_mi.mesh = edge_quad
	edge_mi.position = Vector3(0.0, half_h - deck_h * 0.5, half_z + 0.028) + pivot_off
	var edge_tint := Color(0.62, 0.54, 0.46) if is_dark else Color.WHITE
	edge_mi.material_override = CardboardMaterials.get_cardboard_edge_mat(size.x, edge_tint)
	edge_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(edge_mi)

	# Optional draped green construction paper moss overhang
	if has_moss and not is_dark:
		var moss_h: float = minf(0.62, maxf(0.42, size.y * 0.55))
		var moss_mi := MeshInstance3D.new()
		var moss_quad := QuadMesh.new()
		moss_quad.size = Vector2(size.x + 0.14, moss_h)
		moss_mi.mesh = moss_quad
		moss_mi.position = Vector3(0.0, half_h - moss_h * 0.5 + 0.02, half_z + 0.056) + pivot_off
		moss_mi.material_override = CardboardMaterials.get_paper_moss_mat(size.x)
		moss_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(moss_mi)

	# Optional angled masking tape patches on front corners
	if add_tape and size.x >= 2.2:
		var tx: float = size.x * 0.36
		var ty: float = maxf(-half_h + 0.25, half_h - deck_h - 0.12)
		pivot.add_child(make_tape_patch(Vector3(-tx, ty, half_z + 0.086) + pivot_off, Vector2(0.76, 0.24), -16.0))
		if size.x >= 5.0:
			pivot.add_child(make_tape_patch(Vector3(tx, ty - 0.08, half_z + 0.086) + pivot_off, Vector2(0.70, 0.22), 11.0))

	return body


static func make_wall(size: Vector3, pos: Vector3, is_dark: bool = false) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "CardboardWall"
	body.position = pos
	body.collision_layer = WORLD_LAYER
	body.collision_mask = 0
	body.set_meta("fold_role", "platform")

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, size.y, maxf(size.z, 1.6))
	col.shape = box
	body.add_child(col)

	var pivot := Node3D.new()
	pivot.name = "VisualPivot"
	var pivot_off := Vector3(0.0, size.y * 0.5, size.z * 0.5)
	pivot.position = -pivot_off
	body.add_child(pivot)

	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size.x, size.y, size.z + 0.08)
	mi.mesh = mesh
	mi.position = pivot_off
	mi.material_override = CardboardMaterials.get_temple_frieze_mat(Vector3(maxf(1.0, size.x * 0.35), maxf(1.0, size.y * 0.35), 1.0), is_dark)
	pivot.add_child(mi)

	# Exposed corrugated edge on front face seam
	var rim := MeshInstance3D.new()
	rim.name = "WallRim"
	var rim_quad := QuadMesh.new()
	rim_quad.size = Vector2(size.y, minf(0.22, size.x))
	rim.mesh = rim_quad
	rim.position = Vector3(0.0, 0.0, (size.z + 0.08) * 0.5 + 0.032) + pivot_off
	rim.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	rim.material_override = CardboardMaterials.get_cardboard_edge_mat(size.y, Color(0.65, 0.56, 0.48) if is_dark else Color.WHITE)
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(rim)

	return body


static func make_rope_bridge(start_pos: Vector3, end_pos: Vector3, plank_count: int = 8) -> Node3D:
	var root := Node3D.new()
	root.name = "RopeBridge"
	root.set_meta("fold_role", "bridge")

	var span: float = end_pos.x - start_pos.x
	var mid_x: float = (start_pos.x + end_pos.x) * 0.5
	var base_y: float = (start_pos.y + end_pos.y) * 0.5
	var sag: float = 0.52

	# Anchor wooden/cardboard posts
	var post_mat := CardboardMaterials.get_cardboard_face_mat(Vector3(1, 1, 1), Color(0.72, 0.55, 0.38))
	for px in [start_pos.x, end_pos.x]:
		for pz in [-0.62, 0.62]:
			var post := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.13
			cyl.bottom_radius = 0.15
			cyl.height = 0.92
			post.mesh = cyl
			post.position = Vector3(px, base_y + 0.30, pz)
			post.material_override = post_mat
			root.add_child(post)

	# Individual corrugated cardboard planks + smooth collision
	var plank_w: float = (span / float(plank_count)) * 0.80
	var rope_mat := CardboardMaterials.get_solid_paper_mat(Color(0.56, 0.42, 0.28), 0.96)
	var plank_mat := CardboardMaterials.get_cardboard_face_mat(Vector3(0.5, 0.5, 1.0), Color(0.95, 0.88, 0.78))
	var edge_mat := CardboardMaterials.get_cardboard_edge_mat(plank_w)

	var body := StaticBody3D.new()
	body.collision_layer = WORLD_LAYER
	body.collision_mask = 0
	root.add_child(body)

	var prev_front := Vector3(start_pos.x, base_y + 0.56, 0.62)
	var prev_back := Vector3(start_pos.x, base_y + 0.56, -0.62)

	for i in range(plank_count):
		var t: float = (float(i) + 0.5) / float(plank_count)
		var x: float = lerpf(start_pos.x, end_pos.x, t)
		var y: float = base_y - sin(t * PI) * sag
		var dy_dx: float = -cos(t * PI) * PI * sag / maxf(0.1, span)
		var tilt: float = atan(dy_dx)

		var plank_root := Node3D.new()
		plank_root.position = Vector3(x, y, 0.0)
		plank_root.rotation.z = tilt
		root.add_child(plank_root)

		var p_mi := MeshInstance3D.new()
		var p_box := BoxMesh.new()
		p_box.size = Vector3(plank_w, 0.14, 1.28)
		p_mi.mesh = p_box
		p_mi.material_override = plank_mat
		plank_root.add_child(p_mi)

		var e_mi := MeshInstance3D.new()
		var e_quad := QuadMesh.new()
		e_quad.size = Vector2(plank_w, 0.14)
		e_mi.mesh = e_quad
		e_mi.position = Vector3(0.0, 0.0, 0.648)
		e_mi.material_override = edge_mat
		plank_root.add_child(e_mi)

		# Smooth slightly overlapping collision segment
		var col := CollisionShape3D.new()
		var c_box := BoxShape3D.new()
		c_box.size = Vector3((span / float(plank_count)) * 1.15, 0.22, 1.6)
		col.shape = c_box
		col.position = Vector3(x, y - 0.04, 0.0)
		col.rotation.z = tilt
		body.add_child(col)

		# Rope segments
		var curr_front := Vector3(x, y + 0.50 - sin(t * PI) * 0.10, 0.62)
		var curr_back := Vector3(x, y + 0.50 - sin(t * PI) * 0.10, -0.62)
		root.add_child(_make_rope_seg(prev_front, curr_front, rope_mat))
		root.add_child(_make_rope_seg(prev_back, curr_back, rope_mat))
		# Vertical tie cord
		root.add_child(_make_rope_seg(Vector3(x, y + 0.02, 0.62), curr_front, rope_mat, 0.02))
		root.add_child(_make_rope_seg(Vector3(x, y + 0.02, -0.62), curr_back, rope_mat, 0.02))
		prev_front = curr_front
		prev_back = curr_back

	root.add_child(_make_rope_seg(prev_front, Vector3(end_pos.x, base_y + 0.56, 0.62), rope_mat))
	root.add_child(_make_rope_seg(prev_back, Vector3(end_pos.x, base_y + 0.56, -0.62), rope_mat))

	var _unused := mid_x
	return root


static func _make_rope_seg(a: Vector3, b: Vector3, mat: Material, radius: float = 0.032) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var d: Vector3 = b - a
	var length: float = maxf(0.02, d.length())
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = length
	cyl.radial_segments = 6
	mi.mesh = cyl
	mi.material_override = mat
	mi.position = (a + b) * 0.5
	var up := d.normalized()
	if absf(up.dot(Vector3.UP)) > 0.99:
		mi.rotation.x = 0.0
	else:
		var z_axis := up.cross(Vector3.FORWARD).normalized()
		if z_axis.length_squared() < 0.001:
			z_axis = Vector3.RIGHT
		var x_axis := up.cross(z_axis).normalized()
		mi.basis = Basis(x_axis, up, z_axis).orthonormalized()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func make_spike_pit(center_pos: Vector3, width: float, damage: int = 1, is_dark: bool = false) -> Node3D:
	var root := Node3D.new()
	root.name = "SpikePit"
	root.position = center_pos
	root.set_meta("fold_role", "floor_prop")

	var spike_mat := CardboardMaterials.get_cardboard_face_mat(Vector3(0.4, 0.6, 1.0), Color(0.55, 0.44, 0.34) if is_dark else Color(0.86, 0.72, 0.54))
	var rows := [-0.34, 0.0, 0.34]
	var count: int = maxi(3, int(width / 0.52))
	for r_idx in range(rows.size()):
		var rz: float = rows[r_idx]
		for i in range(count):
			var t: float = (float(i) + 0.5) / float(count) - 0.5
			var sx: float = t * (width - 0.3) + (0.14 if r_idx == 1 else 0.0)
			var h: float = 0.95 + (0.22 if r_idx == 1 else -0.05) + fmod(float(i * 37), 5.0) * 0.05
			var spike := MeshInstance3D.new()
			var prism := PrismMesh.new()
			prism.size = Vector3(0.36, h, 0.09)
			spike.mesh = prism
			spike.position = Vector3(sx, h * 0.5, rz)
			spike.material_override = spike_mat
			spike.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			root.add_child(spike)

	# Dark base trough
	var trough := MeshInstance3D.new()
	var t_box := BoxMesh.new()
	t_box.size = Vector3(width + 0.4, 0.35, 1.45)
	trough.mesh = t_box
	trough.position = Vector3(0.0, -0.15, 0.0)
	trough.material_override = CardboardMaterials.get_dark_cave_mat(Vector3(2, 1, 1))
	root.add_child(trough)

	# Hazard trigger Area3D
	var area := Area3D.new()
	area.name = "HazardArea"
	area.collision_layer = HAZARD_LAYER
	area.collision_mask = 2 # Player
	area.set_meta("damage", damage)
	area.set_meta("respawn_at_ledge", true)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width - 0.15, 1.05, 1.35)
	col.shape = shape
	col.position = Vector3(0.0, 0.48, 0.0)
	area.add_child(col)
	area.body_entered.connect(func(body: Node3D):
		if body.has_method("take_hazard_damage"):
			body.take_hazard_damage(damage, true)
	)
	root.add_child(area)
	return root


static func make_temple_doorway(
	pos: Vector3,
	facing_dir: int,
	target_room_id: String,
	target_spawn_id: String,
	is_dark: bool = false,
	hint_text: String = ""
) -> Node3D:
	var root := Node3D.new()
	root.name = "TempleDoor_%s" % target_room_id
	root.position = pos
	root.set_meta("fold_role", "floor_prop")

	var mat := CardboardMaterials.get_temple_frieze_mat(Vector3(1.0, 1.6, 1.0), is_dark)
	var inner_mat := CardboardMaterials.get_temple_frieze_mat(Vector3(1.0, 1.5, 1.0), true)
	var edge_mat := CardboardMaterials.get_cardboard_edge_mat(2.2, Color(0.62, 0.52, 0.44) if is_dark else Color.WHITE)

	# Left & Right carved pillars + top lintel positioned behind Z = 0.0 so characters never clip through
	for px in [-0.92, 0.92]:
		var pillar := MeshInstance3D.new()
		var p_box := BoxMesh.new()
		p_box.size = Vector3(0.56, 3.05, 0.54)
		pillar.mesh = p_box
		pillar.position = Vector3(px, 1.52, -0.34)
		pillar.material_override = mat
		root.add_child(pillar)

	var lintel := MeshInstance3D.new()
	var l_box := BoxMesh.new()
	l_box.size = Vector3(2.65, 0.62, 0.60)
	lintel.mesh = l_box
	lintel.position = Vector3(0.0, 3.22, -0.34)
	lintel.material_override = mat
	root.add_child(lintel)

	var lintel_edge := MeshInstance3D.new()
	var l_quad := QuadMesh.new()
	l_quad.size = Vector2(2.65, 0.62)
	lintel_edge.mesh = l_quad
	lintel_edge.position = Vector3(0.0, 3.22, -0.032)
	lintel_edge.material_override = edge_mat
	root.add_child(lintel_edge)

	# 3D recessed corridor tunnel behind the front doorway pillars
	for sx in [-0.68, 0.68]:
		var side_wall := MeshInstance3D.new()
		var sw_box := BoxMesh.new()
		sw_box.size = Vector3(0.14, 2.92, 1.15)
		side_wall.mesh = sw_box
		side_wall.position = Vector3(sx, 1.46, -0.92)
		side_wall.material_override = inner_mat
		side_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(side_wall)

	var ceiling := MeshInstance3D.new()
	var c_box := BoxMesh.new()
	c_box.size = Vector3(1.42, 0.16, 1.15)
	ceiling.mesh = c_box
	ceiling.position = Vector3(0.0, 2.88, -0.92)
	ceiling.material_override = inner_mat
	ceiling.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ceiling)

	var floor_slab := MeshInstance3D.new()
	var f_box := BoxMesh.new()
	f_box.size = Vector3(1.44, 0.08, 1.18)
	floor_slab.mesh = f_box
	floor_slab.position = Vector3(0.0, 0.04, -0.88)
	floor_slab.material_override = inner_mat
	floor_slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(floor_slab)

	# Inner stepped archway frame adding physical depth layers inside the doorway
	for jx in [-0.56, 0.56]:
		var jamb := MeshInstance3D.new()
		var j_box := BoxMesh.new()
		j_box.size = Vector3(0.14, 2.74, 0.14)
		jamb.mesh = j_box
		jamb.position = Vector3(jx, 1.37, -0.92)
		jamb.material_override = inner_mat
		jamb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(jamb)

	var inner_beam := MeshInstance3D.new()
	var ib_box := BoxMesh.new()
	ib_box.size = Vector3(1.26, 0.22, 0.14)
	inner_beam.mesh = ib_box
	inner_beam.position = Vector3(0.0, 2.72, -0.92)
	inner_beam.material_override = inner_mat
	inner_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(inner_beam)

	# Custom parallax depth shader backdrop plane (no destination labels!)
	var depth_plane := MeshInstance3D.new()
	depth_plane.name = "PortalDepthPlane"
	var dp_quad := QuadMesh.new()
	dp_quad.size = Vector2(1.36, 2.90)
	depth_plane.mesh = dp_quad
	depth_plane.position = Vector3(0.0, 1.45, -1.36)
	depth_plane.material_override = CardboardMaterials.get_portal_depth_mat(is_dark)
	depth_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(depth_plane)

	# Keep hint_text in signature for compatibility, intentionally unused so portals never spoil destinations
	var _unused_hint := hint_text

	# Transition trigger Area3D
	var door := RoomDoor.new()
	door.name = "RoomDoor"
	door.target_room_id = target_room_id
	door.target_spawn_id = target_spawn_id
	door.facing_dir = facing_dir
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.15, 2.6, 1.5)
	col.shape = shape
	col.position = Vector3(0.0, 1.3, 0.0)
	door.add_child(col)
	root.add_child(door)

	return root


static func make_backdrop_wall(width: float, height: float, z_pos: float, is_dark: bool = false, center_x: float = 0.0, center_y: float = 3.0) -> Node3D:
	var root := Node3D.new()
	root.name = "BackdropWall"
	root.set_meta("fold_role", "backdrop")

	# VisualPivot sits on the bottom crease of the backdrop cardboard wall
	var pivot := Node3D.new()
	pivot.name = "VisualPivot"
	var pivot_pos := Vector3(center_x, center_y - height * 0.5, z_pos)
	pivot.position = pivot_pos
	root.add_child(pivot)

	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(width, height)
	mi.mesh = quad
	mi.position = Vector3(0.0, height * 0.5, 0.0)
	var uv := Vector3(maxf(2.0, width * 0.22), maxf(2.0, height * 0.22), 1.0)
	mi.material_override = CardboardMaterials.get_dark_cave_mat(uv) if is_dark else CardboardMaterials.get_cardboard_face_mat(uv, Color(0.84, 0.72, 0.58))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(mi)

	# Taped vertical cardboard box seams every ~10m
	var x := center_x - width * 0.5 + 8.0
	var idx := 0
	while x < center_x + width * 0.5 - 4.0:
		var local_x := x - center_x
		var seam := MeshInstance3D.new()
		var s_quad := QuadMesh.new()
		s_quad.size = Vector2(0.08, height)
		seam.mesh = s_quad
		seam.position = Vector3(local_x, height * 0.5, 0.06)
		seam.material_override = CardboardMaterials.get_solid_paper_mat(Color(0.18, 0.12, 0.08) if is_dark else Color(0.42, 0.30, 0.19))
		pivot.add_child(seam)
		if not is_dark:
			pivot.add_child(make_tape_patch(Vector3(local_x, height * 0.5 + 2.5 + float(idx % 2) * 1.4, 0.11), Vector2(1.1, 0.36), -7.0 if idx % 2 == 0 else 6.0))
			pivot.add_child(make_tape_patch(Vector3(local_x, height * 0.5 - 1.2, 0.11), Vector2(1.0, 0.32), 8.0))
		x += 10.0
		idx += 1

	return root


static func make_diorama_sprite(
	tex_path: String,
	pos: Vector3,
	pixel_size: float = 0.014,
	thickness: float = 0.10,
	cast_shadow: bool = true,
	pivot_mode: String = "auto"
) -> Node3D:
	var resolved_mode := pivot_mode
	if resolved_mode == "auto":
		if tex_path.contains("hanging_vines") or tex_path.contains("stalactites"):
			resolved_mode = "top"
		else:
			resolved_mode = "bottom"

	var tex: Texture2D = load(tex_path) as Texture2D
	var standee := make_standee(tex, pixel_size, thickness, Color(0.50, 0.38, 0.25), cast_shadow)

	if tex != null and resolved_mode == "bottom":
		var half_h: float = tex.get_height() * pixel_size * 0.5
		(standee.get_node("Front") as Sprite3D).position.y += half_h
		if standee.has_node("Back"):
			(standee.get_node("Back") as Sprite3D).position.y += half_h
		standee.position = Vector3(pos.x, pos.y - half_h, pos.z)
		standee.set_meta("fold_role", "backdrop_prop")
	elif tex != null and resolved_mode == "top":
		var half_h: float = tex.get_height() * pixel_size * 0.5
		(standee.get_node("Front") as Sprite3D).position.y -= half_h
		if standee.has_node("Back"):
			(standee.get_node("Back") as Sprite3D).position.y -= half_h
		standee.position = Vector3(pos.x, pos.y + half_h, pos.z)
		standee.set_meta("fold_role", "ceiling_prop")
	else:
		standee.position = pos
		standee.set_meta("fold_role", "gear_pop")

	return standee


static func make_thought_zone(
	pos: Vector3,
	template: String,
	size: Vector3 = Vector3(5.2, 3.8, 2.0)
) -> ThoughtZone:
	var tz := ThoughtZone.new()
	tz.position = pos
	tz.thought_template = template
	tz.zone_size = size
	return tz


static func make_signpost(pos: Vector3, text: String, is_dark: bool = false) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.set_meta("fold_role", "floor_prop")

	var post := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.18, 1.45, 0.08)
	post.mesh = pm
	post.position = Vector3(0.0, 0.72, 0.0)
	post.material_override = CardboardMaterials.get_cardboard_face_mat(Vector3(0.4, 1.0, 1.0), Color(0.62, 0.45, 0.30))
	root.add_child(post)

	var max_line_len := 10
	var line_count := 1
	var lines := text.split("\n")
	line_count = lines.size()
	for ln in lines:
		if ln.length() > max_line_len:
			max_line_len = ln.length()
	var board_w: float = maxf(2.6, float(max_line_len) * 0.165)
	var board_h: float = 0.62 + float(line_count) * 0.28
	var board := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(board_w, board_h, 0.09)
	board.mesh = bm
	board.position = Vector3(0.0, 1.55, 0.04)
	board.material_override = CardboardMaterials.get_cardboard_face_mat(Vector3(1.0, 0.5, 1.0), Color(0.50, 0.40, 0.32) if is_dark else Color(0.96, 0.88, 0.72))
	root.add_child(board)

	var lbl := Label3D.new()
	lbl.set_meta("prompt_template", text)
	lbl.text = InputPrompts.format_hint(text)
	lbl.position = Vector3(0.0, 1.55, 0.11)
	lbl.font_size = 38
	lbl.pixel_size = 0.0052
	lbl.outline_size = 6 if is_dark else 0
	lbl.modulate = Color(1.0, 0.92, 0.72) if is_dark else Color(0.18, 0.11, 0.06)
	lbl.outline_modulate = Color(0.08, 0.05, 0.03)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(lbl)

	return root


static func make_lantern_post(pos: Vector3, flip_x: bool = false) -> Node3D:
	var root := Node3D.new()
	root.name = "LanternPost"
	root.position = pos
	root.set_meta("fold_role", "floor_prop")

	var tex := load("res://assets/sprites/prop_lantern_post.png") as Texture2D
	var st := make_standee(tex, 0.0095, 0.06, Color(0.52, 0.38, 0.26), true)
	st.position = Vector3(0.0, 1.38, -0.35)
	if flip_x:
		(st.get_node("Front") as Sprite3D).flip_h = true
		if st.has_node("Back"):
			(st.get_node("Back") as Sprite3D).flip_h = true
	root.add_child(st)

	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.80, 0.44)
	light.light_energy = 2.8
	light.omni_range = 7.2
	light.position = Vector3(-0.42 if flip_x else 0.42, 1.55, 0.45)
	root.add_child(light)

	return root


static func make_glow_mushrooms(pos: Vector3, scale_mult: float = 1.0) -> Node3D:
	var root := Node3D.new()
	root.name = "GlowMushrooms"
	root.position = pos
	root.scale = Vector3.ONE * scale_mult
	root.set_meta("fold_role", "floor_prop")

	var tex := load("res://assets/sprites/prop_glow_mushrooms.png") as Texture2D
	var st := make_standee(tex, 0.0072, 0.04, Color(0.45, 0.60, 0.56), true)
	st.position = Vector3(0.0, 0.68, -0.45)
	(st.get_node("Front") as Sprite3D).modulate = Color(1.08, 1.18, 1.14)
	root.add_child(st)

	var glow := OmniLight3D.new()
	glow.light_color = Color(0.50, 0.96, 0.84)
	glow.light_energy = 1.6
	glow.omni_range = 4.6
	glow.position = Vector3(0.0, 0.65, 0.35)
	root.add_child(glow)

	return root


static func make_opaque_water_body(
	center_x: float,
	surface_y: float,
	width: float,
	depth: float = 16.0,
	is_dark: bool = false,
	add_hazard: bool = false,
	damage: int = 1
) -> Node3D:
	var root := Node3D.new()
	root.name = "OpaqueWaterBody"
	root.set_meta("fold_role", "floor_prop")

	var opaque_mat := CardboardMaterials.get_opaque_water_mat(is_dark)

	# Solid opaque 3D water slab extending deep below surface so NOTHING shows through underneath
	var body_mi := MeshInstance3D.new()
	body_mi.name = "OpaqueWaterVolume"
	var box := BoxMesh.new()
	box.size = Vector3(width + 0.6, depth, 3.0)
	body_mi.mesh = box
	body_mi.position = Vector3(center_x, surface_y - 0.08 - depth * 0.5, -0.35)
	body_mi.material_override = opaque_mat
	body_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(body_mi)

	# Front opaque paper skirt directly beneath scalloped wave crests
	var skirt_mi := MeshInstance3D.new()
	var sq := QuadMesh.new()
	sq.size = Vector2(width + 0.6, depth)
	skirt_mi.mesh = sq
	skirt_mi.position = Vector3(center_x, surface_y - 0.14 - depth * 0.5, 1.16)
	skirt_mi.material_override = opaque_mat
	skirt_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(skirt_mi)

	# Layered scalloped paper wave crests sitting right on top of the opaque volume
	var back_wave := MeshInstance3D.new()
	var bwq := QuadMesh.new()
	bwq.size = Vector2(width + 0.5, 0.72)
	back_wave.mesh = bwq
	back_wave.position = Vector3(center_x, surface_y - 0.04, -0.65)
	var bw_mat := CardboardMaterials.get_paper_water_mat(width).duplicate() as StandardMaterial3D
	bw_mat.albedo_color = Color(0.58, 0.68, 0.78)
	back_wave.material_override = bw_mat
	back_wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(back_wave)

	for spec in [[0.34, 0.0, 0.78], [0.90, -0.10, 0.68]]:
		var w_mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(width + 0.5, spec[2])
		w_mi.mesh = q
		w_mi.position = Vector3(center_x, surface_y + spec[1], spec[0])
		w_mi.material_override = CardboardMaterials.get_paper_water_mat(width)
		w_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(w_mi)

	if add_hazard:
		var area := Area3D.new()
		area.name = "HazardArea"
		area.collision_layer = HAZARD_LAYER
		area.collision_mask = 2 # Player
		area.set_meta("damage", damage)
		area.set_meta("respawn_at_ledge", true)

		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(width, 2.2, 1.55)
		col.shape = shape
		col.position = Vector3(center_x, surface_y - 1.35, 0.0)
		area.add_child(col)
		area.body_entered.connect(func(body: Node3D):
			if body.has_method("take_hazard_damage"):
				SfxManager.play_sound("water_splash", 0.06, -3.5)
				body.take_hazard_damage(damage, true)
		)
		root.add_child(area)

	return root


static func make_water_spike_pit(center_pos: Vector3, width: float, damage: int = 1) -> Node3D:
	var root := make_spike_pit(center_pos, width, damage, true)
	root.name = "WaterSpikePit"

	# Solid opaque water body filling completely underneath the wavy surface so nothing shows through
	var deep_water := make_opaque_water_body(0.0, 0.72, width + 0.2, 10.0, true, false)
	root.add_child(deep_water)

	# Extra scalloped crest directly in front of the spikes for layered paper depth
	var w_mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(width + 0.5, 0.60)
	w_mi.mesh = q
	w_mi.position = Vector3(0.0, 0.44, 0.68)
	w_mi.material_override = CardboardMaterials.get_paper_water_mat(width)
	w_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(w_mi)

	return root


static func make_horizon_vista(
	width: float,
	center_x: float = 0.0,
	base_y: float = 0.0,
	sun_x: float = 6.0,
	sky_height: float = 28.0
) -> Node3D:
	## Deep multi-plane sunlit jungle parallax horizon vista (zero shadow flicker).
	var root := Node3D.new()
	root.name = "HorizonVista"
	root.set_meta("fold_role", "backdrop")

	var pivot := Node3D.new()
	pivot.name = "VisualPivot"
	pivot.position = Vector3(center_x, base_y - 4.0, -34.0)
	root.add_child(pivot)

	# 1. Warm marker-colored sky horizon sheet (unshaded so distant sky glows cleanly)
	var sky_tex := load("res://assets/sprites/diorama_sky_horizon.png") as Texture2D
	var sky := MeshInstance3D.new()
	var sky_q := QuadMesh.new()
	sky_q.size = Vector2(width, sky_height)
	sky.mesh = sky_q
	sky.position = Vector3(0.0, sky_height * 0.5, 0.0)
	var sky_mat := StandardMaterial3D.new()
	sky_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky_mat.albedo_texture = sky_tex
	sky_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	sky.material_override = sky_mat
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(sky)

	# 2. Hanging golden paper sun cutout on thin twine string
	var sun_tex := load("res://assets/sprites/diorama_paper_sun.png") as Texture2D
	var sun_sp := Sprite3D.new()
	sun_sp.texture = sun_tex
	sun_sp.pixel_size = 0.028
	sun_sp.shaded = false
	sun_sp.position = Vector3(sun_x - center_x, sky_height * 0.58, 3.5)
	sun_sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(sun_sp)
	var string_mi := _make_rope_seg(
		Vector3(sun_x - center_x, sky_height * 0.58 + 2.8, 3.45),
		Vector3(sun_x - center_x, sky_height + 2.0, 3.45),
		CardboardMaterials.get_solid_paper_mat(Color(0.56, 0.44, 0.30)),
		0.035
	)
	pivot.add_child(string_mi)

	# 3. Staggered scissored paper clouds across the open sky
	var cloud_tex := load("res://assets/sprites/diorama_paper_cloud.png") as Texture2D
	var cx := -width * 0.40
	var ci := 0
	while cx < width * 0.42:
		var cl := Sprite3D.new()
		cl.texture = cloud_tex
		cl.pixel_size = 0.024 + float(ci % 2) * 0.006
		cl.shaded = false
		cl.position = Vector3(cx, sky_height * (0.48 + float(ci % 3) * 0.09), 5.6 + float(ci % 3) * 1.4)
		cl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(cl)
		cx += 18.0 + float(ci % 2) * 5.0
		ci += 1

	# 4. Distant blue-sage mountain & pyramid silhouette range (staggered tiles, no Z-fight)
	var mt_tex := load("res://assets/sprites/diorama_distant_mountains.png") as Texture2D
	var mt_w := 36.0
	var mx := -width * 0.5 + mt_w * 0.45
	var mi := 0
	while mx < width * 0.5 + mt_w * 0.25:
		var mt := Sprite3D.new()
		mt.texture = mt_tex
		mt.pixel_size = mt_w / 1024.0
		mt.shaded = false
		mt.position = Vector3(mx, 9.6, 11.4 + float(mi % 2) * 0.35)
		mt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(mt)
		mx += mt_w - 0.8
		mi += 1

	# 5. Mid-distance rolling jungle canopy ridge for rich scrolling parallax depth
	var ridge_tex := load("res://assets/sprites/diorama_mid_canopy_ridge.png") as Texture2D
	var rg_w := 28.0
	var rx := -width * 0.5 + rg_w * 0.4
	var ri := 0
	while rx < width * 0.5 + rg_w * 0.3:
		var rg := Sprite3D.new()
		rg.texture = ridge_tex
		rg.pixel_size = rg_w / 1024.0
		rg.shaded = true
		rg.modulate = Color(0.92, 0.90, 0.84)
		rg.position = Vector3(rx, 5.4, 19.2 + float(ri % 2) * 0.35)
		rg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(rg)
		rx += rg_w - 0.6
		ri += 1

	return root
