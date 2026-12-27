extends RoomBase

## STAGE 1-5: SUNKEN WELL (Vertical DOWNWARD cavern shaft descent!)
## Descending multi-tier cardboard cenote with root lianas, lanterns, glowing
## mushrooms, a crawlspace treasure alcove, DartTotem, Beetle, Bat, and Guardian.


func _init() -> void:
	room_id = "room_03b"
	stage_title = "STAGE 1-6: SUNKEN WELL"
	is_dark_room = false
	is_twilight_cavern = true
	cam_min_x = -1.5
	cam_max_x = 1.5
	cam_min_y = -14.8
	cam_max_y = 0.0
	kill_y = -24.0
	spawn_points = {
		"default": Vector3(-6.8, 0.1, 0.0),
		"left": Vector3(-6.8, 0.1, 0.0),
		"right": Vector3(6.6, -14.7, 0.0),
	}


func build_room() -> void:
	# Deep vertical subterranean shaft wall
	add_child(CardboardBuilder.make_backdrop_wall(34.0, 34.0, -8.8, true, 0.0, -6.5))

	# Stacked concentric cave rings on distinct Z planes (zero Z-fighting flicker!)
	var well_ring_specs := [[1.6, -4.6], [-5.8, -5.8], [-13.0, -7.0]]
	for rs in well_ring_specs:
		add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_cave_ring_mid.png", Vector3(0.0, rs[0], rs[1]), 0.025, 0.12, true))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_face_temple.png", Vector3(-1.4, -12.6, -3.8), 0.011, 0.14, true))

	# Outer shaft walls
	add_child(CardboardBuilder.make_wall(Vector3(1.8, 28.0, 2.4), Vector3(-11.0, -6.5, 0.0), true))
	add_child(CardboardBuilder.make_wall(Vector3(1.8, 28.0, 2.4), Vector3(11.0, -6.5, 0.0), true))

	# --- TOP BALCONY (Y = 0.0) ---
	add_child(CardboardBuilder.make_platform(Vector3(8.6, 1.0, 2.4), Vector3(-6.2, -0.5, 0.0), false, true, true))
	add_child(CardboardBuilder.make_temple_doorway(Vector3(-8.4, 0.0, -0.1), -1, "room_03", "right", true, "<< CAVERNS"))
	add_child(CardboardBuilder.make_lantern_post(Vector3(-6.8, 0.0, -0.25), false))
	add_child(CardboardBuilder.make_glow_mushrooms(Vector3(-4.2, 0.0, -0.35), 0.95))

	# Root Liana #1 guiding downward right
	var root1 := SwingVine.new()
	root1.vine_length = 4.6
	root1.is_cave_root = true
	root1.position = Vector3(0.4, 3.6, 0.0)
	add_child(root1)
	spawn_coin(Vector3(0.8, 0.3, 0.0), "r3b_c_r1")

	# --- UPPER-MID SHELF (Y = -3.6) ---
	add_child(CardboardBuilder.make_platform(Vector3(8.4, 0.95, 2.4), Vector3(6.2, -4.08, 0.0), false, true, true))
	add_child(CardboardBuilder.make_glow_mushrooms(Vector3(8.6, -3.6, -0.35), 0.92))
	var beetle := BeetleEnemy.new()
	beetle.position = Vector3(4.8, -3.55, 0.0)
	beetle.patrol_half_width = 1.9
	add_child(beetle)

	var bat := BatEnemy.new()
	bat.position = Vector3(-1.2, -3.4, 0.0)
	add_child(bat)

	# --- LOWER-MID LEDGE & CRAWLSPACE ALCOVE (Y = -7.8) ---
	add_child(CardboardBuilder.make_platform(Vector3(9.4, 0.95, 2.4), Vector3(-5.8, -8.28, 0.0), false, true, true))
	# Low crawlspace ceiling slab (1.10m clearance underneath!) hiding a heart & coin
	add_child(CardboardBuilder.make_platform(Vector3(3.6, 0.64, 1.8), Vector3(-7.8, -6.38, 0.0), false, true, true))
	spawn_heart(Vector3(-8.4, -7.24, 0.0), "r3b_heart_crawl")
	spawn_coin(Vector3(-7.2, -7.24, 0.0), "r3b_c_crawl")

	var totem := DartTotemEnemy.new()
	totem.position = Vector3(-2.6, -7.75, 0.0)
	add_child(totem)

	# Root Liana #2 above the water basin
	var root2 := SwingVine.new()
	root2.vine_length = 4.6
	root2.is_cave_root = true
	root2.position = Vector3(1.6, -6.2, 0.0)
	add_child(root2)
	spawn_coin(Vector3(2.2, -9.8, 0.0), "r3b_c_r2")

	# Right stepping ledge (Y = -11.4)
	add_child(CardboardBuilder.make_platform(Vector3(5.6, 0.85, 2.2), Vector3(7.4, -11.82, 0.0), false, true, true))
	add_child(CardboardBuilder.make_lantern_post(Vector3(8.2, -11.4, -0.25), true))

	# --- BOTTOM BASIN (Y = -14.8) ---
	add_child(CardboardBuilder.make_platform(Vector3(8.6, 2.8, 2.4), Vector3(-6.4, -16.2, 0.0), false, true, true))
	add_child(CardboardBuilder.make_platform(Vector3(8.6, 2.8, 2.4), Vector3(6.4, -16.2, 0.0), false, true, true))
	add_child(CardboardBuilder.make_water_spike_pit(Vector3(0.0, -17.3, 0.0), 4.4, 1))
	add_child(CardboardBuilder.make_rope_bridge(Vector3(-2.15, -14.85, 0.0), Vector3(2.15, -14.85, 0.0), 7))

	add_child(CardboardBuilder.make_glow_mushrooms(Vector3(-5.6, -14.8, -0.35), 1.0))
	add_child(CardboardBuilder.make_lantern_post(Vector3(6.8, -14.8, -0.25), true))

	var guardian := GuardianEnemy.new()
	guardian.position = Vector3(4.2, -14.75, 0.0)
	guardian.patrol_half_width = 1.6
	add_child(guardian)

	add_child(CardboardBuilder.make_temple_doorway(Vector3(8.2, -14.8, -0.1), 1, "room_03c", "left", true, "RAPIDS >>"))

	# Cave stalactite ceiling & bottom kraft ferns
	for sx in [-6.0, 0.0, 6.0]:
		var st := CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_stalactites.png", Vector3(sx, 5.4, 2.25), 0.0135, 0.08, false, "top")
		add_child(st)
	var kf_l := CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_kraft_ferns.png", Vector3(-8.4, -16.2, 2.2), 0.012, 0.05, false)
	var kf_r := CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_kraft_ferns.png", Vector3(8.4, -16.2, 2.2), 0.012, 0.05, false)
	kf_l.set_meta("fold_role", "floor_prop")
	kf_r.set_meta("fold_role", "floor_prop")
	add_child(kf_l)
	add_child(kf_r)
