extends RoomBase

## STAGE 1-4: CANOPY SLIDE (Long high-speed downhill jungle slope before the Caverns!)
## Sweeping corrugated cardboard chutes overlooking an open sunlit mountain horizon,
## with jump gaps, a low crouch-slide branch, coins, wasps, and a Blowdart Hunter!


func _init() -> void:
	room_id = "room_02c"
	stage_title = "STAGE 1-4: CANOPY SLIDE"
	is_dark_room = false
	cam_min_x = -24.0
	cam_max_x = 26.0
	cam_min_y = 0.0
	cam_max_y = 14.5
	kill_y = -10.0
	spawn_points = {
		"default": Vector3(-28.0, 14.3, 0.0),
		"left": Vector3(-28.0, 14.3, 0.0),
		"right": Vector3(28.0, 0.1, 0.0),
	}


func build_room() -> void:
	# Expansive sunlit mountain horizon vista gliding past as you slide!
	add_child(CardboardBuilder.make_horizon_vista(116.0, 2.0, 2.5, 16.0, 42.0))

	# Tall continuous framing canopy trunks (staggered Z, never stacked!)
	for spec in [[-26.0, -5.2], [-10.0, -6.4], [8.0, -5.8], [24.0, -6.6]]:
		var trunk := CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_tall_trunk.png", Vector3(spec[0], 10.2, spec[1]), 0.025, 0.12, true, "center")
		add_child(trunk)
	for spec in [[-22.0, 19.2, -2.4], [-2.0, 15.2, -2.8], [16.0, 10.4, -2.3]]:
		add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_hanging_vines.png", Vector3(spec[0], spec[1], spec[2]), 0.013, 0.05))

	# Outer wall bounds
	add_child(CardboardBuilder.make_wall(Vector3(1.8, 28.0, 2.4), Vector3(-33.4, 8.0, 0.0), false))
	add_child(CardboardBuilder.make_wall(Vector3(1.8, 28.0, 2.4), Vector3(34.6, 8.0, 0.0), false))

	# --- LAUNCH DECK (Y = 14.2) ---
	add_child(CardboardBuilder.make_platform(Vector3(9.4, 2.2, 2.4), Vector3(-28.4, 13.1, 0.0), true, false, true))
	var launch_tower := CardboardBuilder.make_wall(Vector3(5.2, 14.4, 1.6), Vector3(-30.6, 5.8, -0.85), false)
	launch_tower.collision_layer = 0
	launch_tower.set_meta("fold_role", "backdrop_prop")
	for tc in launch_tower.get_children():
		if tc is CollisionShape3D:
			tc.disabled = true
	add_child(launch_tower)
	add_child(CardboardBuilder.make_temple_doorway(Vector3(-30.6, 14.2, -0.1), -1, "room_02b", "right", false, "<< ASCENT"))
	add_child(CardboardBuilder.make_thought_zone(Vector3(-26.8, 15.6, 0.0), "Steep drop ahead! {BOOST},\n{JUMP} gaps, {CROUCH} low!", Vector3(6.4, 4.0, 2.0)))

	# --- CHUTE 1: (-23.8, 14.2) -> (-9.2, 9.6) ---
	var s1 := SlideSlope.new()
	s1.start_pos = Vector3(-23.8, 14.2, 0.0)
	s1.end_pos = Vector3(-9.2, 9.6, 0.0)
	add_child(s1)
	for i in range(5):
		var t := float(i + 1) / 6.0
		spawn_coin(Vector3(lerpf(-23.8, -9.2, t), lerpf(14.2, 9.6, t) + 1.05, 0.0), "r2c_c1_%d" % i)

	# Buzzing hornet over first jump gap
	var h1 := HornetEnemy.new()
	h1.position = Vector3(-6.0, 11.4, 0.0)
	add_child(h1)

	# --- CHUTE 2: (-4.2, 9.4) -> (+10.8, 4.8) ---
	# Forgiving jump landing ledge & low branch to duck underneath while sliding!
	var s2 := SlideSlope.new()
	s2.start_pos = Vector3(-4.2, 9.4, 0.0)
	s2.end_pos = Vector3(10.8, 4.8, 0.0)
	add_child(s2)
	var c2_offsets := [0.85, 0.72, 0.65, 0.80, 0.85]
	for i in range(5):
		var t := float(i + 1) / 6.0
		var cy_off: float = c2_offsets[i]
		spawn_coin(Vector3(lerpf(-4.2, 10.8, t), lerpf(9.4, 4.8, t) + cy_off, 0.0), "r2c_c2_%d" % i)
	# Low mossy branch overhang (standing must duck, crouch-slide passes cleanly underneath!)
	add_child(CardboardBuilder.make_platform(Vector3(3.4, 0.65, 1.8), Vector3(3.0, 9.48, 0.0), true, false, false))

	# Perched Blowdart Hunter on a side branch overlooking Chute 2/3!
	add_child(CardboardBuilder.make_platform(Vector3(3.6, 0.72, 2.0), Vector3(11.6, 8.2, 0.0), true, false, true))
	var hunter := BlowdartHunterEnemy.new()
	hunter.position = Vector3(11.4, 8.56, 0.0)
	add_child(hunter)

	# --- CHUTE 3: (+14.8, 4.6) -> (+24.2, 0.0) ---
	var s3 := SlideSlope.new()
	s3.start_pos = Vector3(14.8, 4.6, 0.0)
	s3.end_pos = Vector3(24.2, 0.0, 0.0)
	add_child(s3)
	for i in range(4):
		var t := float(i + 1) / 5.0
		spawn_coin(Vector3(lerpf(14.8, 24.2, t), lerpf(4.6, 0.0, t) + 1.05, 0.0), "r2c_c3_%d" % i)

	var h2 := HornetEnemy.new()
	h2.position = Vector3(19.5, 4.8, 0.0)
	add_child(h2)

	# --- CAVERN-MOUTH LANDING (Y = 0.0) ---
	add_child(CardboardBuilder.make_platform(Vector3(11.6, 2.8, 2.4), Vector3(29.0, -1.4, 0.0), true, false, true))
	add_child(CardboardBuilder.make_glow_mushrooms(Vector3(26.2, 0.0, -0.35), 0.95))
	add_child(CardboardBuilder.make_temple_doorway(Vector3(30.8, 0.0, -0.1), 1, "room_03", "left", true, "CAVERNS >>"))

	# Deep ravine floor safety visual (far below chutes)
	add_child(CardboardBuilder.make_spike_pit(Vector3(-6.8, -4.5, 0.0), 8.2, 1, false))
	add_child(CardboardBuilder.make_spike_pit(Vector3(12.8, -4.5, 0.0), 8.2, 1, false))
