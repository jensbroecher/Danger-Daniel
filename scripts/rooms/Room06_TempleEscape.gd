extends RoomBase

## STAGE 1-12: TEMPLE ESCAPE (World 1 Rolling Boulder Finale!)
## After lifting the Golden Paper Sun Idol, a giant corrugated-cardboard Aztec Sun
## Boulder drops behind Daniel and chases him through collapsing temple halls,
## downhill slides, and a snapping suspension bridge straight out into sunlit
## daylight and his waiting Offroad Jeep!

var boulder: RollingBoulder
var escape_jeep: Node3D
var _wheel_l: Sprite3D
var _wheel_r: Sprite3D
var _bridge: CollapsingBridge
var _crates_root: Node3D
var _escape_triggered: bool = false


func _init() -> void:
	room_id = "room_07"
	stage_title = "STAGE 1-12: TEMPLE ESCAPE"
	is_dark_room = false
	is_twilight_cavern = false
	ambience_override = "jungle"
	cam_min_x = -36.5
	cam_max_x = 44.5
	cam_min_y = -8.4
	cam_max_y = 2.0
	kill_y = -18.0
	spawn_points = {
		"default": Vector3(-34.0, 0.1, 0.0),
		"left": Vector3(-34.0, 0.1, 0.0),
		"right": Vector3(41.0, -7.5, 0.0),
	}


func build_room() -> void:
	# --- BACKDROPS: DARK STONE TEMPLE INTERIOR -> BRIGHT SUNLIT JUNGLE VISTA! ---
	add_child(CardboardBuilder.make_horizon_vista(80.0, 48.0, -8.8, 52.0, 30.0))
	add_child(CardboardBuilder.make_backdrop_wall(86.0, 26.0, -8.4, true, -7.5, -0.5))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_cave_ring_outer.png", Vector3(-28.0, 2.2, -4.6), 0.028, 0.14, false))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_cave_ring_outer.png", Vector3(-4.0, 0.2, -5.0), 0.028, 0.14, false))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_cave_ring_outer.png", Vector3(18.0, -1.6, -4.8), 0.028, 0.14, false))

	# Outer boundary walls (seated cleanly +0.02m above floors)
	add_child(CardboardBuilder.make_wall(Vector3(1.6, 18.0, 2.4), Vector3(-46.8, 9.02, 0.0), true))
	add_child(CardboardBuilder.make_wall(Vector3(1.6, 14.0, 2.4), Vector3(55.4, -0.58, 0.0), false))

	# --- SECTION 1: CRUMBLING TEMPLE START HALL (X = -46.0 .. -25.4, Y = 0.0) ---
	add_child(CardboardBuilder.make_platform(Vector3(20.6, 2.8, 2.4), Vector3(-35.7, -1.4, 0.0), false, true, true))
	add_child(CardboardBuilder.make_lantern_post(Vector3(-37.5, 0.0, -0.30), false))
	add_child(CardboardBuilder.make_lantern_post(Vector3(-28.0, 0.0, -0.30), false))
	add_child(CardboardBuilder.make_glow_mushrooms(Vector3(-31.2, 0.0, -0.35), 0.9))
	add_child(CardboardBuilder.make_thought_zone(
		Vector3(-33.4, 1.8, 0.0),
		"IT'S COMING! RUN FOR DAYLIGHT!\n{JUMP} pits & {CROUCH} under low arches!",
		Vector3(7.4, 4.2, 2.0)
	))

	# Pit Jump #1 (X = -25.4 .. -21.8, 3.6m forgiving sprint jump)
	add_child(CardboardBuilder.make_spike_pit(Vector3(-23.6, -2.55, 0.0), 3.6, 1, true))
	spawn_coin(Vector3(-24.6, 1.55, 0.0), "r7_c_p1_l")
	spawn_coin(Vector3(-23.6, 1.92, 0.0), "r7_c_p1_m")
	spawn_coin(Vector3(-22.6, 1.55, 0.0), "r7_c_p1_r")

	# Mid Temple Hall (X = -21.8 .. -12.0, Y = 0.0)
	add_child(CardboardBuilder.make_platform(Vector3(9.8, 2.8, 2.4), Vector3(-16.9, -1.4, 0.0), false, true, true))
	add_child(CardboardBuilder.make_lantern_post(Vector3(-19.5, 0.0, -0.30), false))
	spawn_coin(Vector3(-17.4, 2.10, 0.0), "r7_c_h1")
	spawn_coin(Vector3(-14.2, 1.20, 0.0), "r7_c_h2")

	# --- SECTION 2: DOWNHILL TEMPLE CHUTE #1 (X = -12.0, Y = 0.0 -> X = +2.0, Y = -4.0) ---
	var chute_1 := SlideSlope.new()
	chute_1.name = "EscapeChute1"
	chute_1.start_pos = Vector3(-12.0, 0.0, 0.0)
	chute_1.end_pos = Vector3(2.0, -4.0, 0.0)
	chute_1.is_dark = true
	add_child(chute_1)

	# Low stone temple lintel over Chute #1 (standing grazes, crouch-slide zips smoothly under!)
	add_child(CardboardBuilder.make_platform(Vector3(3.0, 0.72, 2.0), Vector3(-4.8, 0.14, 0.0), false, true, false))
	for i in range(4):
		var t := float(i + 1) / 5.0
		spawn_coin(Vector3(lerpf(-12.0, 2.0, t), lerpf(0.0, -4.0, t) + 0.78, 0.0), "r7_c_s1_%d" % i)

	# --- SECTION 3: COLLAPSING GORGE BRIDGE & TERRACE (X = +2.0 .. +23.4, Y = -4.0) ---
	add_child(CardboardBuilder.make_platform(Vector3(5.0, 2.8, 2.4), Vector3(4.5, -5.4, 0.0), false, true, true))
	add_child(CardboardBuilder.make_lantern_post(Vector3(5.4, -4.0, -0.30), false))

	_bridge = CollapsingBridge.new()
	_bridge.name = "EscapeCollapsingBridge"
	_bridge.start_pos = Vector3(7.0, -4.05, 0.0)
	_bridge.end_pos = Vector3(16.6, -4.05, 0.0)
	_bridge.plank_count = 9
	_bridge.persist_key = ""
	add_child(_bridge)

	add_child(CardboardBuilder.make_spike_pit(Vector3(11.8, -7.8, 0.0), 9.4, 1, true))
	for i in range(4):
		var t := float(i) / 3.0
		spawn_coin(Vector3(lerpf(8.6, 15.0, t), -2.65 + sin(t * PI) * 0.55, 0.0), "r7_c_br_%d" % i)

	add_child(CardboardBuilder.make_platform(Vector3(6.8, 2.8, 2.4), Vector3(20.0, -5.4, 0.0), false, true, true))
	add_child(CardboardBuilder.make_lantern_post(Vector3(17.8, -4.0, -0.30), false))
	spawn_coin(Vector3(19.8, -1.90, 0.0), "r7_c_t2")

	# --- SECTION 4: FINAL DAYLIGHT SPRINT CHUTE (X = +23.4, Y = -4.0 -> X = +34.4, Y = -7.6) ---
	var chute_2 := SlideSlope.new()
	chute_2.name = "EscapeChute2"
	chute_2.start_pos = Vector3(23.4, -4.0, 0.0)
	chute_2.end_pos = Vector3(34.4, -7.6, 0.0)
	chute_2.is_dark = false
	add_child(chute_2)
	for i in range(4):
		var t := float(i + 1) / 5.0
		spawn_coin(Vector3(lerpf(23.4, 34.4, t), lerpf(-4.0, -7.6, t) + 0.92, 0.0), "r7_c_s2_%d" % i)

	# --- GRAND TEMPLE EXIT ARCHWAY (X = +35.2, Y = -7.6) ---
	# Opening height = 3.2m: Daniel sprints cleanly through, giant 4.5m boulder JAMS & CRASHES!
	var arch_lintel := CardboardBuilder.make_platform(Vector3(3.2, 6.8, 2.8), Vector3(35.2, -1.0, 0.0), false, true, true)
	arch_lintel.name = "TempleExitArchLintel"
	add_child(arch_lintel)
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_face_temple.png", Vector3(35.2, -2.0, -1.55), 0.0115, 0.14, false))

	# Warm shaft of jungle sunlight pouring into the temple mouth!
	var exit_sun := SpotLight3D.new()
	exit_sun.light_color = Color(1.0, 0.92, 0.66)
	exit_sun.light_energy = 11.0
	exit_sun.spot_range = 20.0
	exit_sun.spot_angle = 36.0
	exit_sun.position = Vector3(40.5, -0.5, 1.5)
	exit_sun.rotation_degrees = Vector3(-48.0, 38.0, 0.0)
	add_child(exit_sun)

	# --- SUNLIT JUNGLE CLEARING & WAITING OFFROAD JEEP (X = +34.4 .. +55.0, Y = -7.6) ---
	add_child(CardboardBuilder.make_platform(Vector3(20.6, 2.8, 2.4), Vector3(44.7, -9.0, 0.0), true, false, true))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_tree_1.png", Vector3(41.5, -4.0, -4.6), 0.017, 0.10))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_tree_2.png", Vector3(49.5, -3.9, -5.2), 0.017, 0.10))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_ferns.png", Vector3(39.4, -7.08, -1.05), 0.0095, 0.04))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_ferns.png", Vector3(50.8, -7.08, -1.05), 0.0095, 0.04))

	# Parked Offroad 4x4 Jeep awaiting Daniel's getaway!
	escape_jeep = Node3D.new()
	escape_jeep.name = "EscapeJeep"
	escape_jeep.set_meta("fold_role", "floor_prop")
	escape_jeep.position = Vector3(46.0, -7.6, -0.45)
	add_child(escape_jeep)

	var jeep_tex := load("res://assets/sprites/prop_offroad_jeep.png") as Texture2D
	var j_body := CardboardBuilder.make_standee(jeep_tex, 0.0122, 0.09, Color(0.46, 0.50, 0.34), true)
	j_body.position = Vector3(0.0, 1.28, 0.0)
	escape_jeep.add_child(j_body)

	var wh_tex := load("res://assets/sprites/prop_jeep_wheel.png") as Texture2D
	_wheel_l = Sprite3D.new()
	_wheel_l.texture = wh_tex
	_wheel_l.pixel_size = 0.0122
	_wheel_l.position = Vector3(-0.92, 0.46, 0.10)
	_wheel_l.shaded = true
	escape_jeep.add_child(_wheel_l)

	_wheel_r = Sprite3D.new()
	_wheel_r.texture = wh_tex
	_wheel_r.pixel_size = 0.0122
	_wheel_r.position = Vector3(0.98, 0.46, 0.10)
	_wheel_r.shaded = true
	escape_jeep.add_child(_wheel_r)

	# Respawnable smashable crates along the sprint path
	_crates_root = Node3D.new()
	_crates_root.name = "EscapeCrates"
	add_child(_crates_root)
	_spawn_escape_crates()

	# Escape Victory Trigger Zone right past the Temple Exit Archway!
	var escape_area := Area3D.new()
	escape_area.name = "EscapeVictoryZone"
	escape_area.collision_layer = 0
	escape_area.collision_mask = 2 # Player
	escape_area.position = Vector3(38.4, -5.6, 0.0)
	var ecol := CollisionShape3D.new()
	var ebox := BoxShape3D.new()
	ebox.size = Vector3(3.4, 5.2, 2.4)
	ecol.shape = ebox
	escape_area.add_child(ecol)
	escape_area.body_entered.connect(_on_escape_zone_entered)
	add_child(escape_area)

	# --- THE GIANT CARDBOARD AZTEC SUN BOULDER! ---
	boulder = RollingBoulder.new()
	boulder.name = "RollingBoulder"
	boulder.start_pos = Vector3(-42.5, 5.8, 0.0)
	boulder.stop_x = 33.8
	boulder.ground_profile = [
		Vector2(-46.0, 0.0),
		Vector2(-12.0, 0.0),
		Vector2(2.0, -4.0),
		Vector2(23.4, -4.0),
		Vector2(34.4, -7.6),
		Vector2(56.0, -7.6),
	]
	add_child(boulder)

	# Ceiling stalactites inside the temple portion only (stopping before daylight exit!)
	var sx := -41.0
	while sx < 32.0:
		var st := CardboardBuilder.make_diorama_sprite(
			"res://assets/sprites/diorama_stalactites.png",
			Vector3(sx, 7.6, 2.25),
			0.0135,
			0.08,
			false,
			"top"
		)
		(st.get_node("Front") as Sprite3D).modulate = Color(0.72, 0.66, 0.58)
		add_child(st)
		sx += 6.4


func _spawn_escape_crates() -> void:
	if not is_instance_valid(_crates_root):
		return
	for c in _crates_root.get_children():
		c.queue_free()
	for pos in [Vector3(-17.4, 0.0, 0.0), Vector3(19.8, -4.0, 0.0)]:
		var crate := CardboardCrate.new()
		crate.position = pos
		crate.persist_key = ""
		crate.coin_count = 1
		_crates_root.add_child(crate)


func on_player_hazard_reset() -> void:
	if _escape_triggered:
		return
	if is_instance_valid(_bridge):
		_bridge.reset_intact(true)
	if is_instance_valid(boulder):
		boulder.reset_boulder()
	_spawn_escape_crates()


func _on_escape_zone_entered(body: Node3D) -> void:
	if _escape_triggered or not (body is PlayerAdventurer):
		return
	var player := body as PlayerAdventurer
	if player.is_dead or player.is_hazard_resetting:
		return
	trigger_escape_victory(player)


func trigger_escape_victory(player: PlayerAdventurer) -> void:
	if _escape_triggered:
		return
	_escape_triggered = true

	# Boulder rockets into the archway behind Daniel and wedges tightly!
	if is_instance_valid(boulder):
		boulder.trigger_crash_sprint()

	player.controls_enabled = false
	player.velocity = Vector3.ZERO
	player.set_facing(1)

	SfxManager.play_sound("idol_fanfare", 0.0, -1.5)

	# In headless test mode, emit immediately so tests don't have to wait 2s
	if DisplayServer.get_name() == "headless":
		player.complete_world_escape()
		return

	# Cinematic getaway: Daniel dashes to the Jeep, hops in, and drives off into the horizon!
	var dash_tw := create_tween()
	dash_tw.tween_property(player, "global_position:x", 44.8, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await dash_tw.finished
	if not is_instance_valid(player):
		return

	# Hop into the Jeep
	SfxManager.play_sound("jump", 0.04, -3.5)
	var hop_tw := create_tween()
	hop_tw.set_parallel(true)
	hop_tw.tween_property(player, "global_position:x", 46.0, 0.24)
	hop_tw.tween_property(player, "global_position:y", -6.2, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop_tw.tween_property(player, "scale", Vector3(0.2, 0.2, 0.2), 0.22).set_delay(0.10)
	await hop_tw.finished
	if not is_instance_valid(player):
		return
	player.visible = false
	player.scale = Vector3.ONE

	# Rev the Offroad Jeep and zoom off right toward World 2!
	if is_instance_valid(escape_jeep):
		SfxManager.play_sound("jeep_engine", 0.02, -1.0)
		var j_tw := create_tween()
		j_tw.set_parallel(true)
		j_tw.tween_property(escape_jeep, "position:x", 54.0, 1.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		j_tw.tween_property(escape_jeep, "rotation:z", deg_to_rad(2.8), 0.22)
		if _wheel_l != null:
			j_tw.tween_property(_wheel_l, "rotation:z", -TAU * 2.6, 1.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		if _wheel_r != null:
			j_tw.tween_property(_wheel_r, "rotation:z", -TAU * 2.6, 1.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await j_tw.finished

	if is_instance_valid(player):
		player.complete_world_escape()
