extends RoomBase

## STAGE 1-3: CANOPY ASCENT (Vertical UPWARD climbing & liana-swinging diorama!)
## Showcases vertical camera scrolling, 3 swinging cardboard lianas, and all 3 new
## enemies: ChomperEnemy, HornetEnemy, and DartTotemEnemy.


func _init() -> void:
	room_id = "room_02b"
	stage_title = "STAGE 1-3: CANOPY ASCENT"
	is_dark_room = false
	cam_min_x = -2.0
	cam_max_x = 2.0
	cam_min_y = 0.0
	cam_max_y = 12.6
	kill_y = -10.0
	spawn_points = {
		"default": Vector3(-7.0, 0.1, 0.0),
		"left": Vector3(-7.0, 0.1, 0.0),
		"right": Vector3(6.6, 12.1, 0.0),
	}


func build_room() -> void:
	# Wide open sky/mountain horizon vista behind continuous tall framing trunks!
	add_child(CardboardBuilder.make_horizon_vista(64.0, 0.0, 1.5, 3.0, 44.0))

	# Continuous tall jungle tree trunks flanking left & right (NO stacked duplicate trees!)
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_tall_trunk.png", Vector3(-8.4, 9.8, -4.6), 0.025, 0.12, true, "center"))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_tall_trunk.png", Vector3(8.6, 9.8, -5.2), 0.025, 0.12, true, "center"))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_pyramid.png", Vector3(0.5, 2.8, -7.2), 0.013, 0.16))
	for spec in [[-5.0, -2.2], [0.2, -2.7], [5.2, -3.2]]:
		add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_hanging_vines.png", Vector3(spec[0], 19.6, spec[1]), 0.013, 0.05))

	# Outer shaft boundary walls
	add_child(CardboardBuilder.make_wall(Vector3(1.8, 28.0, 2.4), Vector3(-11.4, 9.0, 0.0), false))
	add_child(CardboardBuilder.make_wall(Vector3(1.8, 28.0, 2.4), Vector3(11.4, 9.0, 0.0), false))

	# --- BOTTOM TIER (Y = 0.0) ---
	add_child(CardboardBuilder.make_platform(Vector3(22.0, 2.8, 2.4), Vector3(0.0, -1.4, 0.0), true, false, true))
	add_child(CardboardBuilder.make_temple_doorway(Vector3(-8.8, 0.0, -0.1), -1, "room_02", "right", false, "<< CANOPY"))
	add_child(CardboardBuilder.make_thought_zone(Vector3(-2.6, 2.0, 0.0), "Sturdy vines! {JUMP} to grab,\n{MOVE} swing, {CLIMB} climb!", Vector3(6.4, 4.4, 2.0)))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_rock.png", Vector3(-4.2, 0.56, -0.95), 0.0085, 0.10))

	# Snap-paper jungle chomper guarding the climb start!
	var chomper := ChomperEnemy.new()
	chomper.position = Vector3(2.2, 0.05, 0.0)
	add_child(chomper)

	# Stepping mossy ledge launching toward Liana #1
	add_child(CardboardBuilder.make_platform(Vector3(4.2, 0.65, 1.8), Vector3(-4.2, 2.35, 0.0), true, false, true))
	spawn_coin(Vector3(-4.2, 3.3, 0.0), "r2b_c_step1")

	# Liana #1 -> swings right to Mid Terrace (Y = 4.5)
	var vine1 := SwingVine.new()
	vine1.vine_length = 4.8
	vine1.position = Vector3(-0.2, 8.2, 0.0)
	add_child(vine1)
	spawn_coin(Vector3(0.6, 5.2, 0.0), "r2b_c_v1")

	# --- MID TIER (Y = 4.5 -> 8.2) ---
	add_child(CardboardBuilder.make_platform(Vector3(8.2, 0.85, 2.2), Vector3(6.4, 4.1, 0.0), true, false, true))
	var quiver := QuiverRack.new()
	quiver.position = Vector3(8.4, 4.52, 0.0)
	add_child(quiver)
	var crate := CardboardCrate.new()
	crate.persist_key = "r2b_crate_mid"
	crate.coin_count = 2
	crate.drop_heart_if_hurt = true
	crate.position = Vector3(6.2, 4.52, 0.0)
	add_child(crate)

	# Liana #2 -> swings left up to Totem Terrace (Y = 8.2)
	var vine2 := SwingVine.new()
	vine2.vine_length = 4.8
	vine2.position = Vector3(0.2, 12.2, 0.0)
	add_child(vine2)
	spawn_coin(Vector3(-1.4, 9.2, 0.0), "r2b_c_v2")

	add_child(CardboardBuilder.make_platform(Vector3(8.4, 0.85, 2.2), Vector3(-6.4, 7.8, 0.0), true, false, true))
	var totem := DartTotemEnemy.new()
	totem.position = Vector3(-8.8, 8.22, 0.0)
	add_child(totem)

	# Origami jungle hornet patrolling the upper airspace!
	var hornet := HornetEnemy.new()
	hornet.position = Vector3(2.8, 10.6, 0.0)
	add_child(hornet)

	# --- UPPER CANOPY SUMMIT (Y = 12.0) ---
	var vine3 := SwingVine.new()
	vine3.vine_length = 4.8
	vine3.position = Vector3(0.6, 16.4, 0.0)
	add_child(vine3)
	spawn_coin(Vector3(1.8, 13.4, 0.0), "r2b_c_v3")

	add_child(CardboardBuilder.make_platform(Vector3(8.8, 0.90, 2.4), Vector3(6.6, 11.55, 0.0), true, false, true))
	var summit_tower := CardboardBuilder.make_wall(Vector3(3.8, 13.0, 1.6), Vector3(9.4, 5.2, -0.85), false)
	summit_tower.collision_layer = 0
	summit_tower.set_meta("fold_role", "backdrop_prop")
	for tc in summit_tower.get_children():
		if tc is CollisionShape3D:
			tc.disabled = true
	add_child(summit_tower)
	for cx in [3.0, 4.2]:
		spawn_coin(Vector3(cx, 12.9, 0.0), "r2b_c_top_%s" % str(cx))

	var vines_top := VineBarrier.new()
	vines_top.persist_key = "r2b_vines_exit"
	vines_top.position = Vector3(6.0, 12.0, 0.0)
	add_child(vines_top)

	add_child(CardboardBuilder.make_temple_doorway(Vector3(8.6, 12.0, -0.1), 1, "room_02c", "left", false, "SLIDE >>"))

	# Foreground proscenium framing (kept clear of outer walls)
	var fg_l := CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_fg_trunk.png", Vector3(-10.8, 2.4, 2.35), 0.015, 0.09, false, "center")
	fg_l.set_meta("fold_role", "wing_left")
	add_child(fg_l)
	var fg_r := CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_fg_trunk.png", Vector3(10.8, 12.0, 2.35), 0.015, 0.09, false, "center")
	fg_r.scale.x = -1.0
	fg_r.set_meta("fold_role", "wing_right")
	add_child(fg_r)
