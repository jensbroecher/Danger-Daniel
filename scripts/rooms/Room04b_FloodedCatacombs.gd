extends RoomBase

## STAGE 1-9: FLOODED CATACOMBS (Dark subterranean ruins — NO boat, jumping piranhas!)
## Deep opaque dark water spans 3 flooded basins beneath carved stone stepping islands
## and a high swinging root vine. Flashlight reveals gleaming jaws & piranha warning ripples.

const WATER_Y := -1.25


func _init() -> void:
	room_id = "room_04b"
	stage_title = "STAGE 1-9: FLOODED CATACOMBS"
	is_dark_room = true
	cam_min_x = -14.0
	cam_max_x = 14.0
	cam_min_y = 0.0
	cam_max_y = 1.6
	kill_y = -12.0
	spawn_points = {
		"default": Vector3(-20.4, 0.1, 0.0),
		"left": Vector3(-20.4, 0.1, 0.0),
		"right": Vector3(20.4, 0.1, 0.0),
	}


func build_room() -> void:
	# Deep dark cardboard cave backdrop (no misleading background temple doors!)
	add_child(CardboardBuilder.make_backdrop_wall(60.0, 18.0, -8.2, true, 0.0, 2.8))

	# Outer shaft boundary walls (seated cleanly above floor islands)
	add_child(CardboardBuilder.make_wall(Vector3(1.6, 12.0, 2.4), Vector3(-24.4, 6.02, 0.0), true))
	add_child(CardboardBuilder.make_wall(Vector3(1.6, 12.0, 2.4), Vector3(24.4, 6.02, 0.0), true))

	# Deep opaque flooded pool extending far beneath camera (ZERO background visible through water!)
	add_child(CardboardBuilder.make_opaque_water_body(0.0, WATER_Y, 52.0, 14.0, true, true, 1))

	# --- WEST ENTRY ISLAND (X = -25.4 .. -15) ---
	add_child(CardboardBuilder.make_platform(Vector3(10.4, 3.2, 2.4), Vector3(-20.2, -1.6, 0.0), false, true, true))
	add_child(CardboardBuilder.make_temple_doorway(Vector3(-22.0, 0.0, -0.1), -1, "room_04", "right", true, "<< AQUEDUCT"))
	add_child(CardboardBuilder.make_lantern_post(Vector3(-17.2, 0.0, -0.25), false))
	add_child(CardboardBuilder.make_glow_mushrooms(Vector3(-19.4, 0.0, -0.35), 0.92))
	add_child(CardboardBuilder.make_thought_zone(Vector3(-18.8, 1.5, 0.0), "Dark flooded water...\nWatch out for jumping piranhas!", Vector3(5.8, 3.8, 2.0)))

	# Basin 1 (X = -15 .. -5): 2 jumping piranhas + mid-pool stepping pillar
	add_child(CardboardBuilder.make_platform(Vector3(3.2, 3.0, 2.2), Vector3(-10.0, -1.5, 0.0), false, true, true))
	add_child(CardboardBuilder.make_glow_mushrooms(Vector3(-10.0, 0.0, -0.35), 0.72))
	_spawn_piranha(-12.8, 4.4, 2.6, 0.3)
	_spawn_piranha(-7.2, 4.7, 2.9, 1.5)
	spawn_coin(Vector3(-12.8, 2.8, 0.0), "r4b_c_b1_l")
	spawn_coin(Vector3(-7.2, 3.0, 0.0), "r4b_c_b1_r")

	# --- CENTER RUIN ISLAND (X = -5 .. +3) ---
	add_child(CardboardBuilder.make_platform(Vector3(8.0, 3.2, 2.4), Vector3(-1.0, -1.6, 0.0), false, true, true))
	add_child(CardboardBuilder.make_lantern_post(Vector3(-3.2, 0.0, -0.25), false))
	var quiver := QuiverRack.new()
	quiver.position = Vector3(-0.2, 0.0, 0.0)
	add_child(quiver)
	var spider := SpiderEnemy.new()
	spider.position = Vector3(1.6, 0.05, 0.0)
	spider.patrol_half_width = 1.3
	add_child(spider)

	# Basin 2 (X = +3 .. +13): high SwingVine option + stepping pillar + 2 jumping piranhas
	add_child(CardboardBuilder.make_platform(Vector3(3.2, 3.0, 2.2), Vector3(8.0, -1.5, 0.0), false, true, true))
	var vine := SwingVine.new()
	vine.position = Vector3(8.0, 6.2, 0.0)
	vine.vine_length = 3.2
	vine.is_cave_root = true
	add_child(vine)
	_spawn_piranha(5.4, 4.6, 2.5, 0.8)
	_spawn_piranha(10.6, 4.9, 2.8, 1.9)
	spawn_coin(Vector3(5.4, 3.1, 0.0), "r4b_c_b2_l")
	spawn_coin(Vector3(8.0, 2.4, 0.0), "r4b_c_b2_m")
	spawn_coin(Vector3(10.6, 3.2, 0.0), "r4b_c_b2_r")

	# Cave Bat overhead in the dark cavern vault
	var bat := BatEnemy.new()
	bat.position = Vector3(0.8, 3.8, 0.0)
	add_child(bat)

	# --- EAST EXIT ISLAND (X = +13 .. +25.4) ---
	add_child(CardboardBuilder.make_platform(Vector3(12.4, 3.2, 2.4), Vector3(19.2, -1.6, 0.0), false, true, true))
	add_child(CardboardBuilder.make_lantern_post(Vector3(15.2, 0.0, -0.25), true))
	add_child(CardboardBuilder.make_glow_mushrooms(Vector3(19.2, 0.0, -0.35), 0.90))
	add_child(CardboardBuilder.make_temple_doorway(Vector3(22.0, 0.0, -0.1), 1, "room_05", "left", true, "SANCTUM >>"))

	# Extra Basin 2/3 foreground piranhas near island edges for tense leaps
	_spawn_piranha(-10.0 + 14.0, 3.9, 3.1, 0.1) # X = 4.0 (just off east edge of center island)
	_spawn_piranha(12.1, 4.3, 3.2, 2.2)

	add_cave_proscenium_frame(-23.8, 23.8, 0.35)


func _spawn_piranha(x: float, height: float, period: float, offset: float) -> PiranhaEnemy:
	var p := PiranhaEnemy.new()
	p.position = Vector3(x, WATER_Y - 1.5, 0.0)
	p.water_surface_y = WATER_Y
	p.jump_height = height
	p.cycle_period = period
	p.phase_offset = offset
	add_child(p)
	return p
