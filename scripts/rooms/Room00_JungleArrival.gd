extends RoomBase

## STAGE 1-0: JUNGLE ARRIVAL (Opening cinematic arrival with Jeep, open horizon vista,
## fallen giant tree roadblock, and one-way collapsing suspension bridge!)

var jeep_root: Node3D
var _wheel_l: Sprite3D
var _wheel_r: Sprite3D
var _bridge: CollapsingBridge
var _arrival_done: bool = false


func _init() -> void:
	room_id = "room_00"
	stage_title = "STAGE 1-0: JUNGLE ARRIVAL"
	is_dark_room = false
	cam_min_x = -8.0
	cam_max_x = 12.0
	cam_min_y = 0.0
	cam_max_y = 0.0
	kill_y = -12.0
	spawn_points = {
		"default": Vector3(-8.4, 0.1, 0.0),
		"left": Vector3(-8.4, 0.1, 0.0),
		"right": Vector3(15.6, 0.1, 0.0),
	}


func build_room() -> void:
	# Wide open sunlit horizon vista with mountains, clouds, sun & mid canopy ridge!
	add_child(CardboardBuilder.make_horizon_vista(78.0, 2.0, -1.2, 8.0, 30.0))

	# Dense framing jungle clusters at left & right edges, opening wide in the center!
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_tree_1.png", Vector3(-16.5, 3.6, -4.6), 0.017, 0.10))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_tree_2.png", Vector3(-12.2, 3.4, -5.8), 0.016, 0.10))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_tree_1.png", Vector3(13.8, 3.5, -5.2), 0.0165, 0.10))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_tree_2.png", Vector3(18.6, 3.7, -4.4), 0.017, 0.10))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_hanging_vines.png", Vector3(-14.0, 6.2, -2.2), 0.013, 0.05))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_hanging_vines.png", Vector3(15.2, 6.1, -2.5), 0.013, 0.05))

	# Outer boundary walls
	add_child(CardboardBuilder.make_wall(Vector3(1.8, 11.0, 2.4), Vector3(-20.4, 4.0, 0.0), false))
	add_child(CardboardBuilder.make_wall(Vector3(1.8, 11.0, 2.4), Vector3(22.2, 4.0, 0.0), false))

	# West jungle trail landing (X = -20 to -3.4)
	add_child(CardboardBuilder.make_platform(Vector3(16.6, 2.8, 2.4), Vector3(-11.7, -1.4, 0.0), true, false, true))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_ferns.png", Vector3(-15.5, 0.52, -1.05), 0.0095, 0.04))

	# Fallen giant mossy tree trunk blocking the off-road vehicle!
	var trunk := CardboardBuilder.make_diorama_sprite("res://assets/sprites/prop_fallen_trunk.png", Vector3(-6.4, 1.32, -0.58), 0.0115, 0.12, true, "bottom")
	trunk.name = "FallenTrunkRoadblock"
	add_child(trunk)

	# Off-road cardboard 4x4 Jeep parked in front of roadblock (wheels spin on arrival!)
	jeep_root = Node3D.new()
	jeep_root.name = "OffroadJeep"
	jeep_root.set_meta("fold_role", "floor_prop")
	jeep_root.position = Vector3(-10.8, 0.0, -0.45)
	add_child(jeep_root)

	var jeep_tex := load("res://assets/sprites/prop_offroad_jeep.png") as Texture2D
	var j_body := CardboardBuilder.make_standee(jeep_tex, 0.0122, 0.09, Color(0.46, 0.50, 0.34), true)
	j_body.position = Vector3(0.0, 1.28, 0.0)
	jeep_root.add_child(j_body)

	var wh_tex := load("res://assets/sprites/prop_jeep_wheel.png") as Texture2D
	_wheel_l = Sprite3D.new()
	_wheel_l.texture = wh_tex
	_wheel_l.pixel_size = 0.0122
	_wheel_l.position = Vector3(-0.92, 0.46, 0.10)
	_wheel_l.shaded = true
	jeep_root.add_child(_wheel_l)

	_wheel_r = Sprite3D.new()
	_wheel_r.texture = wh_tex
	_wheel_r.pixel_size = 0.0122
	_wheel_r.position = Vector3(0.98, 0.46, 0.10)
	_wheel_r.shaded = true
	jeep_root.add_child(_wheel_r)

	# Deep jungle gorge & one-way collapsing cardboard suspension bridge (X = -3.4 to +6.4)
	_bridge = CollapsingBridge.new()
	_bridge.name = "CollapsingSuspensionBridge"
	_bridge.start_pos = Vector3(-3.4, -0.05, 0.0)
	_bridge.end_pos = Vector3(6.4, -0.05, 0.0)
	_bridge.plank_count = 10
	_bridge.persist_key = "r0_bridge_collapsed"
	add_child(_bridge)

	add_child(CardboardBuilder.make_spike_pit(Vector3(1.5, -4.2, 0.0), 9.6, 1, false))

	# Arc of golden coins encouraging the dramatic run across the collapsing bridge!
	for i in range(5):
		var t := float(i) / 4.0
		spawn_coin(Vector3(lerpf(-2.0, 5.2, t), 1.15 + sin(t * PI) * 0.95, 0.0), "r0_br_c_%d" % i)

	# East ancient ruin entrance landing (X = +6.4 to +22.0)
	add_child(CardboardBuilder.make_platform(Vector3(15.6, 2.8, 2.4), Vector3(14.2, -1.4, 0.0), true, false, true))
	add_child(CardboardBuilder.make_thought_zone(Vector3(-6.4, 1.5, 0.0), "Road's blocked...\nGotta cross on foot!", Vector3(6.8, 3.8, 2.0)))
	add_child(CardboardBuilder.make_thought_zone(Vector3(10.2, 1.5, 0.0), "Whoa, no going back!\nInto the ruins...", Vector3(5.6, 3.8, 2.0)))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_rock.png", Vector3(13.2, 0.56, -0.95), 0.009, 0.10))

	add_child(CardboardBuilder.make_temple_doorway(Vector3(18.2, 0.0, -0.1), 1, "room_01", "left", false, "RUINS >>"))
	add_proscenium_frame(-19.8, 21.6, false)


func on_player_hazard_reset() -> void:
	if is_instance_valid(_bridge):
		_bridge.reset_intact(true)


func prepare_for_title_screen(player: PlayerAdventurer) -> void:
	_arrival_done = false
	if is_instance_valid(jeep_root):
		jeep_root.position.x = -18.5
		jeep_root.rotation.z = 0.0
	if is_instance_valid(player):
		player.controls_enabled = false
		player.visible = false
		player.global_position = Vector3(-6.4, 0.1, 0.0)


func play_arrival_sequence(player: PlayerAdventurer, hud: CardboardHud = null) -> void:
	if _arrival_done or GameState.is_cleared("r0_arrived"):
		return
	_arrival_done = true
	GameState.mark_cleared("r0_arrived")
	if not is_instance_valid(jeep_root) or not is_instance_valid(player):
		return

	player.controls_enabled = false
	player.visible = false
	player.global_position = Vector3(-9.2, 0.1, 0.0)
	jeep_root.position.x = -18.5

	SfxManager.play_sound("jeep_engine", 0.02, -1.0)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(jeep_root, "position:x", -10.8, 1.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if _wheel_l != null:
		tw.tween_property(_wheel_l, "rotation:z", -TAU * 2.2, 1.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if _wheel_r != null:
		tw.tween_property(_wheel_r, "rotation:z", -TAU * 2.2, 1.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		SfxManager.play_sound("jeep_brake", 0.04, -2.5)
		var dip := create_tween()
		dip.tween_property(jeep_root, "rotation:z", deg_to_rad(-3.5), 0.12)
		dip.tween_property(jeep_root, "rotation:z", 0.0, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	).set_delay(1.18)

	await tw.finished
	if not is_instance_valid(player):
		return
	player.global_position = Vector3(-8.4, 0.1, 0.0)
	player.set_facing(1)
	player.play_popup_entrance(0.0, 0.36)
	await get_tree().create_timer(0.36).timeout
	if is_instance_valid(player) and player.hp > 0:
		player.controls_enabled = true
