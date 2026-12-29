extends RoomBase

## STAGE 1-11: THE SUN SANCTUM (Grand Finale!)
## Clear, golden twilight cardboard temple gauntlet featuring:
## - Tilting Cardboard Seesaw Bridges balanced on carved Mayan fulcrum pins
## - Rhythmic Swinging Cardboard Crescent Pendulum Blades
## - A 3-tier stepped Mayan Sun Pyramid crowned by the Golden Paper Sun Idol!


var _altar_spot: SpotLight3D


func _init() -> void:
	room_id = "room_06"
	stage_title = "STAGE 1-11: THE SUN SANCTUM"
	is_dark_room = false
	is_twilight_cavern = true
	cam_min_x = -12.0
	cam_max_x = 13.5
	cam_min_y = 0.0
	cam_max_y = 3.6
	kill_y = -12.0
	spawn_points = {
		"default": Vector3(-18.4, 0.1, 0.0),
		"left": Vector3(-18.4, 0.1, 0.0),
		"right": Vector3(20.0, 3.85, 0.0),
	}


func build_room() -> void:
	# Warm twilight cardboard cavern backdrop + layered recessed cave silhouettes
	add_child(CardboardBuilder.make_backdrop_wall(60.0, 22.0, -8.4, true, 0.5, 3.6))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_cave_ring_outer.png", Vector3(-10.0, 2.8, -4.6), 0.029, 0.14, false))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_cave_ring_outer.png", Vector3(6.0, 3.2, -5.2), 0.029, 0.14, false))

	# Outer sanctum walls (seated +0.02m cleanly above West Terrace & Pyramid Summit!)
	add_child(CardboardBuilder.make_wall(Vector3(1.6, 16.0, 2.4), Vector3(-22.6, 8.02, 0.0), true))
	add_child(CardboardBuilder.make_wall(Vector3(1.6, 14.0, 2.4), Vector3(24.0, 10.77, 0.0), true))

	# --- WEST ENTRANCE TERRACE (X = -23.6 .. -13.6, Y = 0.0) ---
	add_child(CardboardBuilder.make_platform(Vector3(10.0, 2.8, 2.4), Vector3(-18.6, -1.4, 0.0), false, true, true))
	add_child(CardboardBuilder.make_temple_doorway(Vector3(-20.4, 0.0, -0.1), -1, "room_05", "right", true, "<< CATACOMBS"))
	add_child(CardboardBuilder.make_lantern_post(Vector3(-15.0, 0.0, -0.25), false))
	add_child(CardboardBuilder.make_glow_mushrooms(Vector3(-17.8, 0.0, -0.35), 0.95))
	var q_west := QuiverRack.new()
	q_west.position = Vector3(-16.4, 0.0, 0.0)
	add_child(q_west)
	spawn_heart(Vector3(-14.6, 1.05, 0.0))
	add_child(CardboardBuilder.make_thought_zone(Vector3(-17.2, 1.6, 0.0), "The Sun Sanctum! Cross the tilting bridges\nand dodge the swinging blades to claim the Idol!", Vector3(6.6, 4.0, 2.0)))

	# --- CHASM 1 (X = -13.6 .. -5.6) & SEESAW BRIDGE #1 ---
	add_child(CardboardBuilder.make_spike_pit(Vector3(-9.6, -2.55, 0.0), 8.0, 1, true))
	var seesaw_1 := SeesawBridge.new()
	seesaw_1.name = "SeesawBridge1"
	seesaw_1.position = Vector3(-9.6, -0.05, 0.0)
	seesaw_1.plank_length = 6.4
	seesaw_1.max_tilt_deg = 14.0
	add_child(seesaw_1)
	spawn_coin(Vector3(-11.0, 1.45, 0.0), "r6_c_s1_l")
	spawn_coin(Vector3(-9.6, 1.75, 0.0), "r6_c_s1_m")
	spawn_coin(Vector3(-8.2, 1.45, 0.0), "r6_c_s1_r")

	# --- CENTRAL TEMPLE TERRACE (X = -5.6 .. +3.6, Y = 0.0) & PENDULUM BLADE #1 ---
	add_child(CardboardBuilder.make_platform(Vector3(9.2, 2.8, 2.4), Vector3(-1.0, -1.4, 0.0), false, true, true))
	var q_mid := QuiverRack.new()
	q_mid.position = Vector3(-4.4, 0.0, 0.0)
	add_child(q_mid)
	var pend_1 := PendulumBlade.new()
	pend_1.name = "PendulumBlade1"
	pend_1.position = Vector3(-1.8, 4.75, 0.0)
	pend_1.arm_length = 3.40
	pend_1.max_angle_deg = 42.0
	pend_1.swing_speed = 1.85
	pend_1.phase_offset = 0.0
	add_child(pend_1)
	var hunter := BlowdartHunterEnemy.new()
	hunter.position = Vector3(1.8, 0.05, 0.0)
	hunter.patrol_half_width = 1.3
	add_child(hunter)

	# --- CHASM 2 (X = +3.6 .. +13.2), SEESAW BRIDGE #2 & PENDULUM BLADE #2 ---
	add_child(CardboardBuilder.make_spike_pit(Vector3(8.4, -2.55, 0.0), 9.6, 1, true))
	var seesaw_2 := SeesawBridge.new()
	seesaw_2.name = "SeesawBridge2"
	seesaw_2.position = Vector3(8.4, 0.78, 0.0)
	seesaw_2.plank_length = 7.0
	seesaw_2.max_tilt_deg = 15.0
	add_child(seesaw_2)
	var pend_2 := PendulumBlade.new()
	pend_2.name = "PendulumBlade2"
	pend_2.position = Vector3(8.4, 5.55, 0.0)
	pend_2.arm_length = 3.55
	pend_2.max_angle_deg = 40.0
	pend_2.swing_speed = 1.75
	pend_2.phase_offset = 1.55
	add_child(pend_2)
	var hornet := HornetEnemy.new()
	hornet.position = Vector3(11.6, 4.3, 0.0)
	add_child(hornet)
	spawn_coin(Vector3(6.8, 2.35, 0.0), "r6_c_s2_l")
	spawn_coin(Vector3(10.0, 2.35, 0.0), "r6_c_s2_r")

	# --- GRAND STEPPED MAYAN SUN PYRAMID (X = +13.2 .. +25.0, +0.02m Y clearance between tiers!) ---
	# Tier 1 (Y = -2.8 .. 1.60)
	add_child(CardboardBuilder.make_platform(Vector3(11.8, 4.4, 2.4), Vector3(19.1, -0.60, 0.0), false, false, true))
	var guardian := GuardianEnemy.new()
	guardian.position = Vector3(15.0, 1.65, 0.0)
	guardian.patrol_half_width = 1.4
	add_child(guardian)

	# Tier 2 (Y = 1.62 .. 2.74)
	add_child(CardboardBuilder.make_platform(Vector3(8.0, 1.12, 2.2), Vector3(21.0, 2.18, 0.0), false, false, true))
	var pend_3 := PendulumBlade.new()
	pend_3.name = "PendulumBlade3"
	pend_3.position = Vector3(17.2, 7.15, 0.0)
	pend_3.arm_length = 3.25
	pend_3.max_angle_deg = 38.0
	pend_3.swing_speed = 1.95
	pend_3.phase_offset = 0.75
	add_child(pend_3)
	add_child(CardboardBuilder.make_lantern_post(Vector3(18.6, 2.74, -0.25), false))

	# Tier 3 Summit Altar (Y = 2.76 .. 3.75)
	add_child(CardboardBuilder.make_platform(Vector3(5.6, 0.99, 2.0), Vector3(22.2, 3.255, 0.0), false, false, true))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_face_temple.png", Vector3(21.4, 5.4, -2.6), 0.0125, 0.16, false))

	# Radiant golden skylight spotlight beaming straight onto the Golden Paper Sun Idol!
	_altar_spot = SpotLight3D.new()
	_altar_spot.light_color = Color(1.0, 0.90, 0.56)
	_altar_spot.light_energy = 9.5
	_altar_spot.spot_range = 15.0
	_altar_spot.spot_angle = 28.0
	_altar_spot.shadow_enabled = true
	_altar_spot.position = Vector3(21.4, 11.5, 1.4)
	_altar_spot.rotation_degrees = Vector3(-82.0, 0.0, 0.0)
	add_child(_altar_spot)

	spawn_idol(Vector3(21.4, 5.15, 0.0))
	spawn_coin(Vector3(19.9, 4.85, 0.0), "r6_c_top_l")
	spawn_coin(Vector3(22.8, 4.85, 0.0), "r6_c_top_r")

	add_cave_proscenium_frame(-22.2, 23.6, 0.78, 9.6)


func trigger_idol_escape() -> void:
	## Dramatic temple collapse reaction when Daniel lifts the Golden Sun Idol!
	if is_instance_valid(_altar_spot):
		var ltw := create_tween()
		ltw.tween_property(_altar_spot, "light_color", Color(1.0, 0.42, 0.18), 0.18)
		ltw.tween_property(_altar_spot, "light_energy", 14.0, 0.16)
		ltw.tween_property(_altar_spot, "light_energy", 4.5, 0.14)
		ltw.tween_property(_altar_spot, "light_energy", 12.5, 0.18)

	# Shower falling cardboard rubble chunks from the Sun Sanctum ceiling!
	for i in range(10):
		var chunk := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(randf_range(0.32, 0.58), randf_range(0.28, 0.50))
		chunk.mesh = q
		chunk.material_override = CardboardMaterials.get_solid_paper_mat(
			Color(0.58, 0.46, 0.34) if i % 2 == 0 else Color(0.76, 0.62, 0.44),
			0.92
		)
		chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(chunk)
		var start_p := Vector3(randf_range(16.0, 23.5), randf_range(9.2, 11.2), randf_range(-0.6, 0.9))
		chunk.position = start_p
		var tw := chunk.create_tween()
		tw.set_parallel(true)
		tw.tween_property(chunk, "position:y", 3.4, randf_range(0.55, 0.95)).set_delay(float(i) * 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(chunk, "rotation_degrees:z", randf_range(-240.0, 240.0), 0.85).set_delay(float(i) * 0.05)
		tw.chain().tween_callback(chunk.queue_free)
