extends RoomBase

## STAGE 1-7: UNDERGROUND RAPIDS (Long self-driving cardboard raft ride!)
## Board the lashed bamboo raft, plunge down 3 cascading paper waterfalls,
## duck under stalactite arches, refill bolts at the stern QuiverRack, and shoot
## Blowdart Hunters, Dart Totems, Cave Bats, and Origami Hornets along ~94m of river!

var raft: CardboardRaft
var _mid_heart: PickupItem
var _waterfall_mats: Array[StandardMaterial3D] = []


func _init() -> void:
	room_id = "room_03c"
	stage_title = "STAGE 1-7: UNDERGROUND RAPIDS"
	is_dark_room = false
	is_twilight_cavern = true
	ambience_override = "rapids"
	cam_min_x = -42.0
	cam_max_x = 46.0
	cam_min_y = -14.2
	cam_max_y = 1.8
	kill_y = -24.0
	spawn_points = {
		"default": Vector3(-49.2, 0.5, 0.0),
		"left": Vector3(-49.2, 0.5, 0.0),
		"right": Vector3(49.2, -13.1, 0.0),
	}


func _process(delta: float) -> void:
	for mat in _waterfall_mats:
		mat.uv1_offset.y += delta * 1.45


func on_player_hazard_reset() -> void:
	if is_instance_valid(raft):
		raft.reset_to_start()
	if not is_instance_valid(_mid_heart):
		_mid_heart = spawn_heart(Vector3(-1.5, -3.35, 0.0))


func build_room() -> void:
	# Long subterranean cavern backdrop wall
	add_child(CardboardBuilder.make_backdrop_wall(128.0, 34.0, -9.2, true, 0.0, -5.5))

	# Staggered concentric cave silhouettes (no hard rectangular box shadows!)
	var ring_z := [-4.8, -6.0, -7.2, -5.4, -6.6]
	var ri := 0
	for rx in [-36.0, -18.0, 0.0, 18.0, 36.0]:
		var ry := -2.5 - float(ri) * 2.2
		add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_cave_ring_mid.png", Vector3(rx, ry, ring_z[ri]), 0.028, 0.14, false))
		ri += 1

	# Outer shaft boundary walls
	add_child(CardboardBuilder.make_wall(Vector3(1.8, 30.0, 2.4), Vector3(-54.8, -6.0, 0.0), true))
	add_child(CardboardBuilder.make_wall(Vector3(1.8, 30.0, 2.4), Vector3(56.4, -6.0, 0.0), true))

	# --- WEST BOARDING PIER (Y = 0.4) ---
	add_child(CardboardBuilder.make_platform(Vector3(8.2, 2.8, 2.4), Vector3(-50.2, -1.0, 0.0), false, true, true))
	add_child(CardboardBuilder.make_temple_doorway(Vector3(-52.0, 0.4, -0.1), -1, "room_03b", "right", true, "<< WELL"))
	add_child(CardboardBuilder.make_lantern_post(Vector3(-48.0, 0.4, -0.25), false))
	add_child(CardboardBuilder.make_glow_mushrooms(Vector3(-49.6, 0.4, -0.35), 0.95))
	add_child(CardboardBuilder.make_thought_zone(Vector3(-48.6, 1.8, 0.0), "A raft! Hop on, shoot {CROSSBOW},\nand {CROUCH} under low rocks!", Vector3(6.0, 4.0, 2.0)))

	# --- RIVER WATER TERRACES & 3 CASCADING PAPER WATERFALLS ---
	# Tier 0: X=-46..-22 (Y=0.0) -> Drop 1: X=-22..-16 (0.0 -> -4.5)
	# Tier 1: X=-16..+4  (Y=-4.5) -> Drop 2: X=+4..+10 (-4.5 -> -9.0)
	# Tier 2: X=+10..+26 (Y=-9.0) -> Drop 3: X=+26..+32 (-9.0 -> -13.5)
	# Tier 3: X=+32..+47 (Y=-13.5)
	_add_water_strip(-34.0, -0.32, 26.0)
	_add_water_strip(-6.0, -4.82, 22.0)
	_add_water_strip(18.0, -9.32, 18.0)
	_add_water_strip(39.5, -13.82, 17.0)

	_add_waterfall(-19.0, -0.2, -4.8, 6.2)
	_add_waterfall(7.0, -4.7, -9.3, 6.2)
	_add_waterfall(29.0, -9.2, -13.8, 6.2)

	# --- SELF-DRIVING CARDBOARD RAFT ---
	raft = CardboardRaft.new()
	raft.name = "CardboardRaft"
	raft.river_waypoints = [
		Vector2(-44.0, 0.0),
		Vector2(-22.0, 0.0),
		Vector2(-16.0, -4.5),
		Vector2(4.0, -4.5),
		Vector2(10.0, -9.0),
		Vector2(26.0, -9.0),
		Vector2(32.0, -13.5),
		Vector2(43.8, -13.5),
	]
	add_child(raft)

	# --- SHOOTING GALLERY ENEMIES & PROPS ALONG THE 94m RIVER RUN ---
	# Riverside hunter ledges (4 Blowdart Hunters!)
	var hunter_specs := [
		Vector3(-29.0, 2.2, 0.0),
		Vector3(-8.0, -2.0, 0.0),
		Vector3(16.0, -6.4, 0.0),
		Vector3(37.0, -10.8, 0.0),
	]
	for hp in hunter_specs:
		add_child(CardboardBuilder.make_platform(Vector3(3.6, 0.72, 2.0), hp - Vector3(0.0, 0.36, 0.0), false, true, true))
		add_child(CardboardBuilder.make_glow_mushrooms(hp + Vector3(1.1, 0.0, -0.35), 0.72))
		var h := BlowdartHunterEnemy.new()
		h.position = hp
		add_child(h)

	# Mid-river Dart Totem pillars (2!)
	for tp in [Vector3(-14.0, -3.6, 0.0), Vector3(21.0, -8.1, 0.0)]:
		add_child(CardboardBuilder.make_platform(Vector3(2.8, 1.2, 2.0), tp - Vector3(0.0, 0.6, 0.0), false, true, false))
		var totem := DartTotemEnemy.new()
		totem.position = tp
		add_child(totem)

	# Swooping Bats & Buzzing Hornets above rapids
	for bp in [Vector3(-34.0, 3.6, 0.0), Vector3(2.0, -0.4, 0.0), Vector3(30.0, -5.8, 0.0)]:
		var bat := BatEnemy.new()
		bat.position = bp
		add_child(bat)
	for wp in [Vector3(-4.0, -1.6, 0.0), Vector3(24.0, -5.4, 0.0)]:
		var wasp := HornetEnemy.new()
		wasp.position = wp
		add_child(wasp)

	# Two low stalactite rock arches to crouch under while riding!
	add_child(CardboardBuilder.make_platform(Vector3(3.8, 0.9, 1.9), Vector3(-36.0, 2.25, 0.0), false, true, false))
	add_child(CardboardBuilder.make_platform(Vector3(3.8, 0.9, 1.9), Vector3(12.5, -6.75, 0.0), false, true, false))

	# Golden coin arcs over every waterfall plunge!
	for spec in [[-19.0, 0.8], [7.0, -3.7], [29.0, -8.2]]:
		var wx: float = spec[0]
		var wy: float = spec[1]
		for i in range(3):
			spawn_coin(Vector3(wx + float(i - 1) * 1.4, wy + (0.9 if i == 1 else 0.2), 0.0), "r3c_wf_%s_%d" % [str(wx), i])

	# Mid-ride recovery heart along Tier 1 raft path (X=-16..+4, raft deck top Y=-4.17)
	_mid_heart = spawn_heart(Vector3(-1.5, -3.35, 0.0))

	# --- EAST EXIT PIER (Y = -13.2) ---
	add_child(CardboardBuilder.make_platform(Vector3(10.0, 2.8, 2.4), Vector3(51.0, -14.6, 0.0), false, true, true))
	add_child(CardboardBuilder.make_lantern_post(Vector3(47.8, -13.2, -0.25), true))
	add_child(CardboardBuilder.make_glow_mushrooms(Vector3(50.2, -13.2, -0.35), 1.0))
	add_child(CardboardBuilder.make_temple_doorway(Vector3(52.4, -13.2, -0.1), 1, "room_04", "left", true, "AQUEDUCT >>"))


func _add_water_strip(center_x: float, y: float, width: float) -> void:
	# Deep opaque river volume + scalloped crests so zero cavern background shows through water
	add_child(CardboardBuilder.make_opaque_water_body(center_x, y + 0.36, width + 1.2, 22.0, true, false))


func _add_waterfall(center_x: float, top_y: float, bot_y: float, width: float) -> void:
	var h := maxf(1.5, top_y - bot_y)
	# Solid opaque slate-blue backing sheet behind animated foam so zero background shows through waterfall
	var back_mi := MeshInstance3D.new()
	var bq := QuadMesh.new()
	bq.size = Vector2(width + 0.15, h + 0.3)
	back_mi.mesh = bq
	back_mi.position = Vector3(center_x, (top_y + bot_y) * 0.5, -0.92)
	back_mi.material_override = CardboardMaterials.get_opaque_water_mat(false)
	back_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(back_mi)

	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(width, h)
	mi.mesh = q
	mi.position = Vector3(center_x, (top_y + bot_y) * 0.5, -0.82)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/sprites/diorama_waterfall.png") as Texture2D
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.uv1_scale = Vector3(maxf(1.0, width * 0.35), maxf(1.0, h * 0.30), 1.0)
	mat.roughness = 0.65
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_waterfall_mats.append(mat)
	# Soft cream-white foaming paper crest at the top edge of the waterfall
	var lip := MeshInstance3D.new()
	var lq := QuadMesh.new()
	lq.size = Vector2(width + 0.4, 0.42)
	lip.mesh = lq
	lip.position = Vector3(center_x, top_y - 0.05, -0.35)
	lip.material_override = CardboardMaterials.get_solid_paper_mat(Color(0.88, 0.96, 0.96), 0.72)
	lip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lip)
