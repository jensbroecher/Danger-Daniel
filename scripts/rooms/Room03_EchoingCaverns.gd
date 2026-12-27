extends RoomBase

## STAGE 1-3: ECHOING CAVERNS (Underground cardboard cavern homage to the 2nd reference image!)
## Features concentric cut-cardboard cave tunnel rings with stalactites, warm hanging lanterns,
## bioluminescent cyan paper mushrooms, ceiling pulley elevator platform, twine-suspended
## kraft bat, carved stone-face cavern shrine, cave beetle, and wavy blue-paper water spike pit!


func _init() -> void:
	room_id = "room_03"
	stage_title = "STAGE 1-5: ECHOING CAVERNS"
	is_dark_room = false
	is_twilight_cavern = true
	cam_min_x = 0.0
	cam_max_x = 0.0
	cam_min_y = 0.0
	cam_max_y = 0.0
	spawn_points = {
		"default": Vector3(-6.4, 0.1, 0.0),
		"left": Vector3(-6.4, 0.1, 0.0),
		"right": Vector3(6.4, 0.1, 0.0),
	}


func build_room() -> void:
	# Deep cavern back wall behind concentric rings
	add_child(CardboardBuilder.make_backdrop_wall(30.0, 16.0, -9.2, true, 0.0, 3.0))

	# 3 Concentric cut-cardboard cave tunnel rings creating dramatic 3D receding depth!
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_cave_ring_deep.png", Vector3(0.0, 2.5, -7.2), 0.025, 0.12, true))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_cave_ring_mid.png", Vector3(0.0, 2.5, -5.2), 0.0265, 0.14, true))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_cave_ring_outer.png", Vector3(0.0, 2.6, -2.8), 0.030, 0.16, true))

	# Carved stone-face Mesoamerican cavern shrine (right background hero piece!)
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_face_temple.png", Vector3(3.4, 2.25, -3.5), 0.0112, 0.16, true))

	# Upper cavern twine string holding the atmosphere together
	var rope_mat := CardboardMaterials.get_solid_paper_mat(Color(0.58, 0.44, 0.28))
	var line_a := CardboardBuilder._make_rope_seg(Vector3(-5.8, 5.4, -1.1), Vector3(0.2, 4.8, -1.1), rope_mat, 0.028)
	var line_b := CardboardBuilder._make_rope_seg(Vector3(0.2, 4.8, -1.1), Vector3(6.0, 5.5, -1.1), rope_mat, 0.028)
	add_child(line_a)
	add_child(line_b)

	# Left & Right Mayan-frieze cardboard platforms (no green moss — pure subterranean kraft!)
	add_child(CardboardBuilder.make_platform(Vector3(9.0, 2.8, 2.4), Vector3(-6.9, -1.4, 0.0), false, false, true))
	add_child(CardboardBuilder.make_platform(Vector3(9.0, 2.8, 2.4), Vector3(6.9, -1.4, 0.0), false, false, true))

	# Outer wall bounds (seated cleanly above floor deck & clear of doorway lintels / proscenium wings)
	add_child(CardboardBuilder.make_wall(Vector3(1.6, 10.0, 2.4), Vector3(-10.45, 5.02, 0.0), false))
	add_child(CardboardBuilder.make_wall(Vector3(1.6, 10.0, 2.4), Vector3(10.45, 5.02, 0.0), false))

	# Center sagging rope bridge spanning the blue-paper cenote water & spike pit!
	add_child(CardboardBuilder.make_rope_bridge(Vector3(-2.45, -0.05, 0.0), Vector3(2.45, -0.05, 0.0), 8))
	add_child(CardboardBuilder.make_water_spike_pit(Vector3(0.0, -2.55, 0.0), 4.9, 1))

	# Hanging warm lantern posts flanking both cavern doorways
	add_child(CardboardBuilder.make_lantern_post(Vector3(-6.8, 0.0, -0.25), false))
	add_child(CardboardBuilder.make_lantern_post(Vector3(6.8, 0.0, -0.25), true))

	# Bioluminescent cyan-mint glowing paper mushrooms & boulders
	add_child(CardboardBuilder.make_glow_mushrooms(Vector3(-5.0, 0.0, -0.35), 1.0))
	add_child(CardboardBuilder.make_glow_mushrooms(Vector3(5.6, 0.0, -0.35), 0.92))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_rock.png", Vector3(-5.8, 0.52, -0.95), 0.0085, 0.10))

	# Ceiling pulley elevator platform on left-center (lifts explorer up to bonus coins!)
	var pulley := PulleyPlatform.new()
	pulley.platform_width = 2.4
	pulley.travel_height = 2.1
	pulley.cycle_speed = 1.0
	pulley.anchor_height_above_base = 4.6
	pulley.position = Vector3(-3.6, 1.35, 0.0)
	add_child(pulley)

	# Bonus coins above pulley ride
	for cx in [-4.0, -3.2]:
		spawn_coin(Vector3(cx, 4.1, 0.0), "r3_cav_c_%s" % str(cx))
	for i in range(3):
		spawn_coin(Vector3(lerpf(-1.2, 1.2, float(i) / 2.0), 1.25 + (0.65 if i == 1 else 0.0), 0.0), "r3_cav_br_%d" % i)

	# Charming kraft-cardboard cave bat swooping near the upper twine string
	var bat := BatEnemy.new()
	bat.position = Vector3(1.1, 3.6, 0.0)
	add_child(bat)

	# Armored cardboard cave beetle patrolling right platform
	var beetle := BeetleEnemy.new()
	beetle.position = Vector3(4.2, 0.05, 0.0)
	beetle.patrol_half_width = 1.65
	add_child(beetle)

	# Recessed Left & Right Temple Doorways
	add_child(CardboardBuilder.make_temple_doorway(Vector3(-8.2, 0.0, -0.1), -1, "room_02c", "right", false, "<< SLIDE"))
	add_child(CardboardBuilder.make_temple_doorway(Vector3(8.2, 0.0, -0.1), 1, "room_03b", "left", false, "WELL >>"))

	# Cave-specific proscenium stalactites & monochrome kraft ferns
	add_cave_proscenium_frame(-9.6, 9.6, 0.92)
