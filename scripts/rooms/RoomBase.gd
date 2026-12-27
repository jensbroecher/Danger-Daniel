class_name RoomBase
extends Node3D

## Base class for handcrafted 2.5D cardboard diorama rooms.
## Supports pop-up book fold-in animations when entering a room!

var room_id: String = ""
var stage_title: String = "STAGE 1-1"
var is_dark_room: bool = false
var is_twilight_cavern: bool = false
var ambience_override: String = ""
var is_folding_in: bool = false
var env_fold_duration: float = 0.0
var kill_y: float = -12.0

var cam_min_x: float = 0.0
var cam_max_x: float = 0.0
var cam_min_y: float = 0.0
var cam_max_y: float = 0.0

var spawn_points: Dictionary = {"default": Vector3.ZERO}
var projectiles_root: Node3D
var _fold_entries: Array[Dictionary] = []
var _enemy_entries: Array[Dictionary] = []
var _fold_tween: Tween


func _ready() -> void:
	add_to_group("input_prompt_listeners")
	projectiles_root = Node3D.new()
	projectiles_root.name = "Projectiles"
	add_child(projectiles_root)
	build_room()


func refresh_input_prompts() -> void:
	_refresh_labels_recursive(self)


func _refresh_labels_recursive(n: Node) -> void:
	if n is Label3D and n.has_meta("prompt_template"):
		(n as Label3D).text = InputPrompts.format_hint(str(n.get_meta("prompt_template")))
	for c in n.get_children():
		_refresh_labels_recursive(c)


func build_room() -> void:
	pass


func on_player_hazard_reset() -> void:
	pass


func add_proscenium_frame(left_x: float, right_x: float, is_dark: bool = false) -> void:
	# Foreground framing cardboard tree trunks & corner ferns for deep diorama pop
	var fg_left := CardboardBuilder.make_diorama_sprite(
		"res://assets/sprites/diorama_fg_trunk.png",
		Vector3(left_x, 2.3, 2.35),
		0.0145,
		0.09,
		false,
		"center"
	)
	fg_left.set_meta("fold_role", "wing_left")
	if is_dark:
		(fg_left.get_node("Front") as Sprite3D).modulate = Color(0.38, 0.32, 0.28)
	add_child(fg_left)

	var fg_right := CardboardBuilder.make_diorama_sprite(
		"res://assets/sprites/diorama_fg_trunk.png",
		Vector3(right_x, 2.3, 2.35),
		0.0145,
		0.09,
		false,
		"center"
	)
	fg_right.scale.x = -1.0
	fg_right.set_meta("fold_role", "wing_right")
	if is_dark:
		(fg_right.get_node("Front") as Sprite3D).modulate = Color(0.38, 0.32, 0.28)
	add_child(fg_right)

	var fern_l := CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_ferns.png", Vector3(left_x + 2.4, -1.65, 2.15), 0.012, 0.04, false)
	var fern_r := CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_ferns.png", Vector3(right_x - 2.4, -1.65, 2.15), 0.012, 0.04, false)
	fern_l.set_meta("fold_role", "floor_prop")
	fern_r.set_meta("fold_role", "floor_prop")
	if is_dark:
		(fern_l.get_node("Front") as Sprite3D).modulate = Color(0.34, 0.30, 0.26)
		(fern_r.get_node("Front") as Sprite3D).modulate = Color(0.34, 0.30, 0.26)
	add_child(fern_l)
	add_child(fern_r)

	# Upper diorama stage cardboard valance / canopy overhang strip
	var span: float = right_x - left_x + 12.0
	var mid_x: float = (left_x + right_x) * 0.5
	var top_valance := CardboardBuilder.make_platform(Vector3(span, 1.35, 1.4), Vector3(mid_x, 7.65, 2.15), not is_dark, is_dark, false, 0.1)
	top_valance.collision_layer = 0
	top_valance.set_meta("fold_role", "ceiling_prop")
	for c in top_valance.get_children():
		if c is CollisionShape3D:
			c.disabled = true
	add_child(top_valance)


func add_cave_proscenium_frame(left_x: float, right_x: float, tint_mult: float = 1.0, ceiling_y: float = 6.25) -> void:
	var tint := Color(tint_mult, tint_mult * 0.94, tint_mult * 0.88)
	var col_h := maxf(12.0, ceiling_y + 5.8)
	var col_y := -3.2 + col_h * 0.5

	# Dark corrugated side rock borders
	for spec in [[left_x - 1.30, "wing_left"], [right_x + 1.30, "wing_right"]]:
		var col := CardboardBuilder.make_wall(Vector3(2.2, col_h, 1.1), Vector3(spec[0], col_y, 2.90), true)
		col.collision_layer = 0
		col.set_meta("fold_role", spec[1])
		for c in col.get_children():
			if c is CollisionShape3D:
				c.disabled = true
		var piv := col.get_node_or_null("VisualPivot")
		if piv != null:
			for m in piv.get_children():
				if m is MeshInstance3D:
					(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(col)

	# Ceiling jagged stalactite strips with masking tape tabs
	var x := left_x + 2.4
	while x < right_x - 1.2:
		var st := CardboardBuilder.make_diorama_sprite(
			"res://assets/sprites/diorama_stalactites.png",
			Vector3(x, ceiling_y, 2.25),
			0.0135,
			0.08,
			false,
			"top"
		)
		(st.get_node("Front") as Sprite3D).modulate = tint
		add_child(st)
		x += 6.2

	# Monochrome kraft-paper cave fern cutouts framing bottom corners
	var kf_l := CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_kraft_ferns.png", Vector3(left_x + 2.2, -1.55, 2.2), 0.0125, 0.05, false)
	var kf_r := CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_kraft_ferns.png", Vector3(right_x - 2.2, -1.55, 2.2), 0.0125, 0.05, false)
	kf_l.set_meta("fold_role", "floor_prop")
	kf_r.set_meta("fold_role", "floor_prop")
	(kf_l.get_node("Front") as Sprite3D).modulate = tint
	(kf_r.get_node("Front") as Sprite3D).modulate = tint
	add_child(kf_l)
	add_child(kf_r)


func find_door_near(pos: Vector3, max_dist: float = 4.0) -> Node3D:
	var best: Node3D = null
	var best_d := max_dist
	for child in get_children():
		if is_instance_valid(child) and child is Node3D and str(child.name).begins_with("TempleDoor_"):
			var d := absf((child as Node3D).global_position.x - pos.x)
			if d < best_d:
				best_d = d
				best = child as Node3D
	return best


# ---------------------------------------------------------------------------
# Pop-Up Book Stage Fold-In System
# ---------------------------------------------------------------------------
func prepare_folded_state(entry_x: float) -> void:
	if _fold_tween != null and _fold_tween.is_valid():
		_fold_tween.kill()
	_fold_entries.clear()
	_enemy_entries.clear()

	for child in get_children():
		if not is_instance_valid(child) or child.is_queued_for_deletion():
			continue
		if child == projectiles_root or not (child is Node3D):
			continue
		var node := child as Node3D
		if node is OmniLight3D or node is SpotLight3D or node is Camera3D:
			continue

		if node is EnemyBase:
			var enemy := node as EnemyBase
			enemy.visible = false
			enemy.set_physics_process(false)
			if enemy.has_node("VisualPivot"):
				var ep := enemy.get_node("VisualPivot") as Node3D
				ep.rotation.x = deg_to_rad(-88.0)
				_enemy_entries.append({"enemy": enemy, "pivot": ep})
			else:
				_enemy_entries.append({"enemy": enemy, "pivot": enemy})
			continue

		var target: Node3D = node
		var role := ""
		var use_scale := false

		if node.has_meta("fold_role"):
			role = str(node.get_meta("fold_role"))
			if role in ["backdrop", "platform", "bridge"] and node.has_node("VisualPivot"):
				target = node.get_node("VisualPivot") as Node3D
			elif role == "ceiling_prop" and node.has_node("VisualPivot"):
				target = node.get_node("VisualPivot") as Node3D
		elif node is Drawbridge:
			role = "drawbridge"
			use_scale = true
		elif node is PulleyPlatform:
			role = "pulley"
			use_scale = true
		elif node is VineBarrier or node is CardboardCrate or node is QuiverRack or node is GearSwitch or node is PickupItem:
			role = "floor_prop"
		else:
			continue

		var world_x := node.global_position.x
		var dist_delay := clampf(absf(world_x - entry_x) * 0.022, 0.0, 0.36)
		var final_rot := target.rotation
		var final_scale := target.scale

		var wave := 2
		var dur := 0.58
		var anim_rot := true
		var anim_scale := false

		match role:
			"backdrop":
				wave = 0
				dur = 0.54
				target.rotation.x = deg_to_rad(-84.0)
			"platform":
				wave = 0
				dur = 0.58
				target.rotation.x = deg_to_rad(-88.0)
				target.scale = Vector3(final_scale.x, maxf(0.05, final_scale.y * 0.12), final_scale.z)
				anim_scale = true
			"bridge":
				wave = 0
				dur = 0.58
				target.scale = Vector3(final_scale.x, 0.05, final_scale.z)
				anim_rot = false
				anim_scale = true
			"drawbridge", "pulley":
				wave = 1
				dur = 0.60
				target.scale = Vector3(final_scale.x, 0.05, final_scale.z)
				anim_rot = false
				anim_scale = true
			"backdrop_prop":
				wave = 1
				dur = 0.66
				target.rotation.x = deg_to_rad(-88.0)
				target.scale = Vector3(final_scale.x, maxf(0.03, final_scale.y * 0.05), final_scale.z)
				anim_scale = true
			"floor_prop":
				wave = 1
				dur = 0.62
				target.rotation.x = deg_to_rad(-88.0)
				target.scale = Vector3(final_scale.x, maxf(0.03, final_scale.y * 0.05), final_scale.z)
				anim_scale = true
			"gear_pop":
				wave = 1
				dur = 0.66
				target.scale = Vector3(0.01, 0.01, 0.01)
				anim_rot = false
				anim_scale = true
			"ceiling_prop":
				wave = 2
				dur = 0.58
				target.rotation.x = deg_to_rad(86.0)
			"wing_left":
				wave = 2
				dur = 0.60
				target.rotation.y = deg_to_rad(82.0)
			"wing_right":
				wave = 2
				dur = 0.60
				target.rotation.y = deg_to_rad(-82.0)

		if use_scale:
			anim_rot = false
			anim_scale = true

		var base_delay := 0.0 if wave == 0 else (0.26 if wave == 1 else 0.52)
		_fold_entries.append({
			"target": target,
			"final_rot": final_rot,
			"final_scale": final_scale,
			"delay": base_delay + dist_delay,
			"duration": dur,
			"anim_rot": anim_rot,
			"anim_scale": anim_scale,
			"role": role,
		})


func play_fold_in_animation(entry_x: float = 0.0) -> float:
	if _fold_entries.is_empty() and _enemy_entries.is_empty():
		prepare_folded_state(entry_x)
	if _fold_entries.is_empty() and _enemy_entries.is_empty():
		is_folding_in = false
		env_fold_duration = 0.0
		return 0.0

	is_folding_in = true
	if _fold_tween != null and _fold_tween.is_valid():
		_fold_tween.kill()

	_fold_tween = create_tween()
	_fold_tween.set_parallel(true)

	var max_end := 0.0
	for e in _fold_entries:
		var raw_target: Variant = e["target"]
		if not is_instance_valid(raw_target):
			continue
		var target: Node3D = raw_target as Node3D
		if target == null or target.is_queued_for_deletion():
			continue
		var delay: float = e["delay"]
		var dur: float = e["duration"]
		var final_rot: Vector3 = e["final_rot"]
		var final_scale: Vector3 = e["final_scale"]
		var role: String = e["role"]

		if e["anim_rot"]:
			if role == "wing_left" or role == "wing_right":
				_fold_tween.tween_property(target, "rotation:y", final_rot.y, dur).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			else:
				_fold_tween.tween_property(target, "rotation:x", final_rot.x, dur).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if e["anim_scale"]:
			_fold_tween.tween_property(target, "scale", final_scale, dur).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

		max_end = maxf(max_end, delay + dur)

	env_fold_duration = max_end

	# Staggered tactile paper-folding & cardboard lock-in SFX cues for environment
	_fold_tween.tween_callback(func(): SfxManager.play_sound("paper_fold", 0.08, -5.0)).set_delay(0.05)
	_fold_tween.tween_callback(func(): SfxManager.play_sound("cardboard_pop", 0.09, -6.5)).set_delay(0.32)
	_fold_tween.tween_callback(func(): SfxManager.play_sound("cardboard_pop", 0.10, -7.5)).set_delay(0.62)

	# Enemies only appear & pop upright AFTER the room itself has finished unfolding!
	var enemy_base_delay := env_fold_duration + 0.04
	for i in range(_enemy_entries.size()):
		var entry: Dictionary = _enemy_entries[i]
		var raw_enemy: Variant = entry["enemy"]
		var raw_pivot: Variant = entry["pivot"]
		if not is_instance_valid(raw_enemy) or not is_instance_valid(raw_pivot):
			continue
		var enemy_node: EnemyBase = raw_enemy as EnemyBase
		var pivot_node: Node3D = raw_pivot as Node3D
		if enemy_node == null or pivot_node == null or enemy_node.is_queued_for_deletion():
			continue
		var e_delay := enemy_base_delay + float(i) * 0.06
		_fold_tween.tween_callback(func():
			if is_instance_valid(enemy_node) and not enemy_node.is_queued_for_deletion():
				enemy_node.visible = true
				SfxManager.play_sound("cardboard_pop", 0.10, -5.5)
		).set_delay(e_delay)
		_fold_tween.tween_property(pivot_node, "rotation:x", 0.0, 0.38).set_delay(e_delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_fold_tween.tween_callback(func():
			if is_instance_valid(enemy_node) and not enemy_node.is_queued_for_deletion():
				enemy_node.set_physics_process(true)
		).set_delay(e_delay + 0.38)

	_fold_tween.chain().tween_callback(func():
		is_folding_in = false
	)
	return env_fold_duration


func spawn_coin(pos: Vector3, key: String = "") -> PickupItem:
	var item := PickupItem.new()
	item.item_type = PickupItem.ItemType.COIN
	item.persist_key = key
	item.position = pos
	add_child(item)
	return item


func spawn_heart(pos: Vector3, key: String = "") -> PickupItem:
	var item := PickupItem.new()
	item.item_type = PickupItem.ItemType.HEART
	item.persist_key = key
	item.position = pos
	add_child(item)
	return item


func spawn_idol(pos: Vector3) -> PickupItem:
	var item := PickupItem.new()
	item.item_type = PickupItem.ItemType.IDOL
	item.position = pos
	add_child(item)
	return item
