extends RoomBase

## STAGE 1-3: ANCIENT AQUEDUCT (Long horizontal scrolling room — 54m wide!)
## Showcases 2.5D multi-plane parallax AND the Crossbow Gear-Switch Drawbridge puzzle
## where the player shoots a bolt across a chasm, lowers the bridge, walks across,
## and retrieves their stuck bolt right back!


func _init() -> void:
	room_id = "room_04"
	stage_title = "STAGE 1-8: ANCIENT AQUEDUCT"
	is_dark_room = false
	cam_min_x = -17.0
	cam_max_x = 17.0
	cam_min_y = 0.0
	cam_max_y = 0.0
	spawn_points = {
		"default": Vector3(-23.2, 0.1, 0.0),
		"left": Vector3(-23.2, 0.1, 0.0),
		"right": Vector3(23.0, 0.1, 0.0),
	}


func build_room() -> void:
	# Wide open parallax horizon vista behind framing jungle clusters!
	add_child(CardboardBuilder.make_horizon_vista(96.0, 0.0, -1.5, 8.0, 28.0))

	# Rich multi-plane parallax jungle & ruins (staggered Z planes — zero flicker!)
	var tree_specs := [
		[-22.0, -5.2, 1], [-13.0, -6.1, 2], [-3.5, -5.5, 1],
		[6.5, -6.4, 2], [15.0, -5.4, 1], [22.5, -6.2, 2],
	]
	for ts in tree_specs:
		var path := "res://assets/sprites/diorama_tree_1.png" if int(ts[2]) == 1 else "res://assets/sprites/diorama_tree_2.png"
		add_child(CardboardBuilder.make_diorama_sprite(path, Vector3(ts[0], 3.4, ts[1]), 0.015, 0.10))

	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_pyramid.png", Vector3(2.0, 2.8, -7.2), 0.013, 0.16))

	var vine_specs := [[-18.0, -2.2], [-10.0, -2.7], [-1.0, -2.3], [8.0, -2.8], [17.0, -2.4]]
	for vs in vine_specs:
		add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_hanging_vines.png", Vector3(vs[0], 5.9, vs[1]), 0.012, 0.05))

	# Left/right outer boundaries
	add_child(CardboardBuilder.make_wall(Vector3(1.6, 10.0, 2.4), Vector3(-27.2, 3.5, 0.0), false))
	add_child(CardboardBuilder.make_wall(Vector3(1.6, 10.0, 2.4), Vector3(27.2, 3.5, 0.0), false))

	# --- SECTION A: West Canopy Platforms ---
	add_child(CardboardBuilder.make_platform(Vector3(12.0, 2.8, 2.4), Vector3(-20.8, -1.4, 0.0), true, false, true))
	add_child(CardboardBuilder.make_temple_doorway(Vector3(-25.0, 0.0, -0.1), -1, "room_03c", "right", false, "<< RAPIDS"))

	# Elevated stepping platform & secret vine alcove
	add_child(CardboardBuilder.make_platform(Vector3(4.6, 0.65, 1.8), Vector3(-16.5, 2.2, 0.0), true, false, true))
	for cx in [-17.8, -16.5, -15.2]:
		spawn_coin(Vector3(cx, 3.1, 0.0), "r3_a_c_%s" % str(cx))

	var vines_a := VineBarrier.new()
	vines_a.persist_key = "r3_vines_west"
	vines_a.position = Vector3(-16.2, 0.0, 0.0)
	add_child(vines_a)

	var crate_a := CardboardCrate.new()
	crate_a.persist_key = "r3_crate_west"
	crate_a.coin_count = 3
	crate_a.drop_heart_if_hurt = true
	crate_a.position = Vector3(-14.2, 0.0, 0.0)
	add_child(crate_a)

	# Rope bridge connecting West to Center Puzzle ledge
	add_child(CardboardBuilder.make_rope_bridge(Vector3(-14.8, -0.05, 0.0), Vector3(-10.0, -0.05, 0.0), 7))
	add_child(CardboardBuilder.make_spike_pit(Vector3(-12.4, -2.6, 0.0), 4.7, 1, false))

	var spider_a := SpiderEnemy.new()
	spider_a.position = Vector3(-7.6, 0.05, 0.0)
	spider_a.patrol_half_width = 2.0
	add_child(spider_a)

	# --- SECTION B: Crossbow Gear-Switch Drawbridge Puzzle ---
	add_child(CardboardBuilder.make_platform(Vector3(6.8, 2.8, 2.4), Vector3(-6.6, -1.4, 0.0), true, false, true))
	add_child(CardboardBuilder.make_thought_zone(Vector3(-5.4, 1.5, 0.0), "That gear switch across the gap...\nI can hit it with {CROSSBOW}!", Vector3(5.6, 3.8, 2.0)))

	# Spare bolt quiver rack so player can never softlock
	var quiver := QuiverRack.new()
	quiver.position = Vector3(-8.4, 0.0, 0.0)
	add_child(quiver)

	# Chasm with spikes below the Drawbridge
	add_child(CardboardBuilder.make_spike_pit(Vector3(0.5, -2.9, 0.0), 7.2, 1, false))

	# Drawbridge (starts raised on right edge or left edge — let's hinge at X = -3.2 -> +4.2!)
	var bridge := Drawbridge.new()
	bridge.bridge_length = 7.4
	bridge.position = Vector3(-3.2, 0.0, 0.0)
	add_child(bridge)

	# Merged continuous East Ruin platform (no seam flicker!) + GearSwitch across the chasm
	add_child(CardboardBuilder.make_platform(Vector3(22.6, 2.8, 2.4), Vector3(15.5, -1.4, 0.0), true, false, true))
	var gear_switch := GearSwitch.new()
	gear_switch.persist_key = "r3_gear_drawbridge"
	gear_switch.target_bridge = bridge
	gear_switch.position = Vector3(4.9, 1.15, 0.0)
	add_child(gear_switch)

	# --- SECTION C: East Ruin Facade & Twin Guardians ---
	var g1 := GuardianEnemy.new()
	g1.position = Vector3(15.0, 0.05, 0.0)
	g1.patrol_half_width = 2.6
	add_child(g1)

	var g2 := GuardianEnemy.new()
	g2.position = Vector3(20.0, 0.05, 0.0)
	g2.patrol_half_width = 2.2
	add_child(g2)

	var chomper_e := ChomperEnemy.new()
	chomper_e.position = Vector3(17.6, 0.05, 0.0)
	add_child(chomper_e)

	for cx in [10.0, 11.4, 12.8]:
		spawn_coin(Vector3(cx, 1.15, 0.0), "r3_e_c_%s" % str(cx))

	add_child(CardboardBuilder.make_temple_doorway(Vector3(24.8, 0.0, -0.1), 1, "room_04b", "left", true, "FLOODED >>"))

	# Foreground proscenium frame at ends of scrolling room
	add_proscenium_frame(-26.8, 26.8, false)
