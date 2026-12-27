class_name CollapsingBridge
extends Node3D

## Dramatic one-way cardboard suspension bridge over a jungle gorge.
## As the explorer walks across it from left to right, planks shudder, snap,
## and tumble into the ravine behind them — leaving no way back to the jeep!

@export var start_pos: Vector3 = Vector3(-3.4, -0.05, 0.0)
@export var end_pos: Vector3 = Vector3(6.4, -0.05, 0.0)
@export var plank_count: int = 10
@export var persist_key: String = "r0_bridge_collapsed"

var collapsed_count: int = 0
var is_fully_collapsed: bool = false

var _planks: Array[Dictionary] = []
var _ropes: Array[Node3D] = []


func _ready() -> void:
	set_meta("fold_role", "bridge")
	_build_bridge()
	if not persist_key.is_empty() and GameState.is_cleared(persist_key):
		collapse_all_immediately()


func _build_bridge() -> void:
	var span := end_pos.x - start_pos.x
	var base_y := (start_pos.y + end_pos.y) * 0.5
	var sag := 0.58

	var post_mat := CardboardMaterials.get_cardboard_face_mat(Vector3(1, 1, 1), Color(0.68, 0.50, 0.34))
	for px in [start_pos.x, end_pos.x]:
		for pz in [-0.66, 0.66]:
			var post := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.14
			cyl.bottom_radius = 0.16
			cyl.height = 1.05
			post.mesh = cyl
			post.position = Vector3(px, base_y + 0.36, pz)
			post.material_override = post_mat
			add_child(post)

	var plank_w := (span / float(plank_count)) * 0.82
	var plank_mat := CardboardMaterials.get_cardboard_face_mat(Vector3(0.5, 0.5, 1.0), Color(0.95, 0.88, 0.78))
	var edge_mat := CardboardMaterials.get_cardboard_edge_mat(plank_w)
	var rope_mat := CardboardMaterials.get_solid_paper_mat(Color(0.56, 0.42, 0.28), 0.96)

	var prev_f := Vector3(start_pos.x, base_y + 0.62, 0.66)
	var prev_b := Vector3(start_pos.x, base_y + 0.62, -0.66)

	for i in range(plank_count):
		var t := (float(i) + 0.5) / float(plank_count)
		var x := lerpf(start_pos.x, end_pos.x, t)
		var y := base_y - sin(t * PI) * sag
		var tilt := atan(-cos(t * PI) * PI * sag / maxf(0.1, span))

		var p_node := Node3D.new()
		p_node.position = Vector3(x, y, 0.0)
		p_node.rotation.z = tilt
		add_child(p_node)

		var body := StaticBody3D.new()
		body.collision_layer = CardboardBuilder.WORLD_LAYER
		body.collision_mask = 0
		var col := CollisionShape3D.new()
		var c_box := BoxShape3D.new()
		c_box.size = Vector3((span / float(plank_count)) * 1.18, 0.22, 1.65)
		col.shape = c_box
		col.position = Vector3(0.0, -0.04, 0.0)
		body.add_child(col)
		p_node.add_child(body)

		var p_mi := MeshInstance3D.new()
		var p_box := BoxMesh.new()
		p_box.size = Vector3(plank_w, 0.16, 1.32)
		p_mi.mesh = p_box
		p_mi.material_override = plank_mat
		p_node.add_child(p_mi)

		var e_mi := MeshInstance3D.new()
		var e_q := QuadMesh.new()
		e_q.size = Vector2(plank_w, 0.16)
		e_mi.mesh = e_q
		e_mi.position = Vector3(0.0, 0.0, 0.675)
		e_mi.material_override = edge_mat
		p_node.add_child(e_mi)

		var curr_f := Vector3(x, y + 0.52 - sin(t * PI) * 0.10, 0.66)
		var curr_b := Vector3(x, y + 0.52 - sin(t * PI) * 0.10, -0.66)
		var rf := CardboardBuilder._make_rope_seg(prev_f, curr_f, rope_mat)
		var rb := CardboardBuilder._make_rope_seg(prev_b, curr_b, rope_mat)
		add_child(rf)
		add_child(rb)
		_ropes.append(rf)
		_ropes.append(rb)
		prev_f = curr_f
		prev_b = curr_b

		_planks.append({
			"node": p_node,
			"col": col,
			"x": x,
			"state": 0, # 0 intact, 1 shuddering, 2 fallen
			"timer": 0.0,
			"base_y": y,
		})

	var end_rf := CardboardBuilder._make_rope_seg(prev_f, Vector3(end_pos.x, base_y + 0.62, 0.66), rope_mat)
	var end_rb := CardboardBuilder._make_rope_seg(prev_b, Vector3(end_pos.x, base_y + 0.62, -0.66), rope_mat)
	add_child(end_rf)
	add_child(end_rb)
	_ropes.append(end_rf)
	_ropes.append(end_rb)


func _physics_process(delta: float) -> void:
	if is_fully_collapsed:
		return

	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var player := players[0] as Node3D
		if player != null:
			var px := player.global_position.x
			# Trigger each plank as the player steps past or crosses it
			for i in range(_planks.size()):
				var p: Dictionary = _planks[i]
				if int(p["state"]) == 0 and px >= float(p["x"]) - 0.15:
					p["state"] = 1
					p["timer"] = 0.24
			# Once player reaches far bank, drop all remaining planks permanently!
			if px >= end_pos.x + 0.65:
				for i in range(_planks.size()):
					var p: Dictionary = _planks[i]
					if int(p["state"]) == 0:
						p["state"] = 1
						p["timer"] = 0.08 + float(i) * 0.04
				is_fully_collapsed = true
				if not persist_key.is_empty():
					GameState.mark_cleared(persist_key)
				for r in _ropes:
					if is_instance_valid(r):
						var tw := r.create_tween()
						tw.tween_property(r, "position:y", r.position.y - 6.5, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
						tw.tween_callback(r.queue_free)

	for i in range(_planks.size()):
		var p: Dictionary = _planks[i]
		if int(p["state"]) == 1:
			var n := p["node"] as Node3D
			p["timer"] = float(p["timer"]) - delta
			if is_instance_valid(n):
				n.position.y = float(p["base_y"]) + sin(Time.get_ticks_msec() * 0.09 + float(i)) * 0.05
			if float(p["timer"]) <= 0.0:
				_drop_plank(p)


func _drop_plank(p: Dictionary) -> void:
	if int(p["state"]) == 2:
		return
	p["state"] = 2
	collapsed_count += 1
	var col := p["col"] as CollisionShape3D
	if is_instance_valid(col):
		col.disabled = true
	var n := p["node"] as Node3D
	if is_instance_valid(n):
		SfxManager.play_sound("bridge_snap", 0.12, -3.5)
		var tw := n.create_tween()
		tw.set_parallel(true)
		tw.tween_property(n, "position:y", n.position.y - 8.5, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(n, "rotation:z", n.rotation.z + randf_range(-1.6, 1.6), 0.72)
		tw.chain().tween_callback(n.queue_free)
	if collapsed_count >= plank_count - 2 and not persist_key.is_empty():
		GameState.mark_cleared(persist_key)


func collapse_all_immediately() -> void:
	is_fully_collapsed = true
	collapsed_count = plank_count
	for p in _planks:
		p["state"] = 2
		var col := p["col"] as CollisionShape3D
		if is_instance_valid(col):
			col.disabled = true
		var n := p["node"] as Node3D
		if is_instance_valid(n):
			n.visible = false
	for r in _ropes:
		if is_instance_valid(r):
			r.visible = false


func reset_intact(force: bool = true) -> void:
	if force and not persist_key.is_empty():
		GameState.clear_flag(persist_key)
	elif not force and not persist_key.is_empty() and GameState.is_cleared(persist_key):
		return
	for c in get_children():
		c.queue_free()
	_planks.clear()
	_ropes.clear()
	collapsed_count = 0
	is_fully_collapsed = false
	_build_bridge()
