extends SceneTree

## Headless automated gameplay verification for Paperfold Chronicles.
## Run with:
##   Godot_v4.8-stable_win64_console.exe --headless --path <project> -s res://tests/test_gameplay.gd

var _failures: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		print("[PASS] %s" % msg)
	else:
		print("[FAIL] %s" % msg)
		_failures += 1


func _wait_physics(frames: int) -> void:
	for i in range(frames):
		await physics_frame


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	var main_scene := load("res://scenes/Main.tscn") as PackedScene
	_assert(main_scene != null, "Main.tscn loads cleanly")
	var main := main_scene.instantiate()
	root.add_child(main)
	await _wait_physics(6)

	var player := main.player as PlayerAdventurer
	var rm := main.room_manager as RoomManager
	var cam_rig := main.camera_rig as CameraRig3D

	# 1. Initial state & Room 0 (Jungle Arrival) load + Collapsing Suspension Bridge
	_assert(
		rm.current_room != null and rm.current_room.room_id == "room_00" and absf(player.global_position.z) < 0.001 and player.hp == 5 and player.bolts == 5,
		"Main scene & Room 0 (Jungle Arrival) load cleanly; Player spawns at Z == 0.0 with 5 HP and 5 Bolts"
	)
	var has_jeep := rm.current_room.has_node("OffroadJeep")
	var has_trunk := rm.current_room.has_node("FallenTrunkRoadblock")
	var has_vista := rm.current_room.has_node("HorizonVista")
	var col_bridge := rm.current_room.get_node_or_null("CollapsingSuspensionBridge") as CollapsingBridge
	_assert(has_jeep and has_trunk and has_vista and col_bridge != null, "Room 0 contains OffroadJeep, FallenTrunkRoadblock, HorizonVista, and CollapsingBridge")
	if col_bridge != null:
		player.global_position = Vector3(6.8, 0.1, 0.0)
		await _wait_physics(22)
		_assert(col_bridge.collapsed_count > 0 and GameState.is_cleared("r0_bridge_collapsed"), "Crossing CollapsingBridge collapses planks behind player and sets r0_bridge_collapsed flag")
		# Verify hazard respawn repairs the fully collapsed bridge so player never gets stuck!
		player.hp = 5
		player._invuln_timer = 0.0
		player.is_hazard_resetting = false
		player.take_hazard_damage(1, true)
		await create_timer(0.85).timeout
		await _wait_physics(2)
		_assert(
			not col_bridge.is_fully_collapsed and col_bridge.collapsed_count == 0 and not GameState.is_cleared("r0_bridge_collapsed"),
			"Hazard respawn repairs CollapsingBridge so player never gets stuck after collapse"
		)
		GameState.reset()

	# Move to Room 1 (Jungle Threshold) for core movement & combat tests
	rm.load_room_immediate("room_01", "left", false)
	await _wait_physics(6)

	# 2. Horizontal movement, jump, gravity, Z-lock
	var start_x := player.global_position.x
	player.velocity = Vector3(6.5, 11.0, 0.0)
	await _wait_physics(10)
	var mid_y := player.global_position.y
	await _wait_physics(40)
	_assert(
		player.global_position.x > start_x + 0.5 and mid_y > 0.5 and absf(player.global_position.z) < 0.001,
		"Player horizontal movement, jump, gravity, and Z-plane lock (abs(z) < 0.001)"
	)

	# 3. Machete slash slices VineBarrier and damages enemy
	var vine: VineBarrier = null
	var spider: SpiderEnemy = null
	for c in rm.current_room.get_children():
		if c is VineBarrier:
			vine = c
		elif c is SpiderEnemy:
			spider = c
	_assert(vine != null and spider != null, "Room 1 contains VineBarrier and SpiderEnemy")
	if vine != null:
		player.global_position = vine.global_position + Vector3(-1.0, 0.1, 0.0)
		player.set_facing(1)
		player._slash_cooldown = 0.0
		await _wait_physics(4)
		player.perform_machete_slash()
		await _wait_physics(4)
		_assert(not is_instance_valid(vine) or vine.is_cut, "Machete slash slices VineBarrier")
	if spider != null and is_instance_valid(spider):
		var old_hp := spider.hp
		player.global_position = spider.global_position + Vector3(-0.9, 0.0, 0.0)
		player.set_facing(1)
		player._slash_cooldown = 0.0
		await _wait_physics(4)
		player.perform_machete_slash()
		await _wait_physics(4)
		_assert(not is_instance_valid(spider) or spider.hp < old_hp, "Machete slash damages SpiderEnemy")

	# 4. Crossbow shot -> STUCK_WORLD -> player recovery (5 -> 4 -> 5)
	player.bolts = 5
	player._shoot_cooldown = 0.0
	player.global_position = Vector3(-7.2, 0.1, 0.0)
	player.set_facing(-1)
	await _wait_physics(4)
	var bolt := player.shoot_crossbow(Vector3(-1.0, 0.02, 0.0))
	_assert(bolt != null and player.bolts == 4, "Crossbow shot decrements bolts (5 -> 4)")
	await _wait_physics(16)
	_assert(is_instance_valid(bolt) and bolt.state == CrossbowBolt.State.STUCK_WORLD, "Bolt hits solid wall and enters STUCK_WORLD")
	if is_instance_valid(bolt):
		player.global_position = Vector3(bolt.global_position.x + 0.35, 0.1, 0.0)
		bolt.pickup_timer = 0.0
		await _wait_physics(5)
		_assert(player.bolts == 5, "Moving player to stuck bolt recovers it (4 -> 5)")

	# 5. Crossbow shot hits GuardianEnemy (survives at 1 HP -> EMBEDDED_ENEMY), defeating drops bolt -> player recovers
	rm.load_room_immediate("room_02", "left")
	await _wait_physics(6)
	var guardian: GuardianEnemy = null
	for c in rm.current_room.get_children():
		if c is GuardianEnemy:
			guardian = c
	_assert(guardian != null and not cam_rig.is_scrolling, "Room 2 (Temple Canopy) loads with fixed camera and GuardianEnemy")
	if guardian != null:
		player.bolts = 5
		player._shoot_cooldown = 0.0
		player.global_position = guardian.global_position + Vector3(-2.6, 0.05, 0.0)
		player.set_facing(1)
		await _wait_physics(4)
		var g_bolt := player.shoot_crossbow(Vector3(1.0, 0.0, 0.0))
		await _wait_physics(14)
		_assert(
			is_instance_valid(guardian) and guardian.hp == 1 and is_instance_valid(g_bolt) and g_bolt.state == CrossbowBolt.State.EMBEDDED_ENEMY,
			"Crossbow shot embeds in surviving GuardianEnemy (3 -> 1 HP, EMBEDDED_ENEMY)"
		)
		# Finish guardian with machete -> bolt drops to ground
		guardian.take_damage(1, 1.0, null)
		await _wait_physics(22)
		_assert(
			is_instance_valid(g_bolt) and g_bolt.state == CrossbowBolt.State.DROPPED_GROUND,
			"Defeating enemy drops embedded bolt (DROPPED_GROUND)"
		)
		if is_instance_valid(g_bolt):
			player.global_position = Vector3(g_bolt.global_position.x, g_bolt.global_position.y - 0.5, 0.0)
			g_bolt.pickup_timer = 0.0
			await _wait_physics(4)
			_assert(player.bolts == 5, "Player recovers dropped bolt from defeated enemy (4 -> 5)")

	# 6. Empty quiver blocks firing and emits signal
	var empty_signal_hit := [false]
	player.empty_quiver_triggered.connect(func(): empty_signal_hit[0] = true)
	player.bolts = 0
	player._shoot_cooldown = 0.0
	var no_bolt := player.shoot_crossbow(Vector3.RIGHT)
	_assert(no_bolt == null and empty_signal_hit[0], "Empty quiver (0 bolts) blocks firing and triggers empty_quiver signal")

	# 7. Room 3 (Echoing Caverns) twilight lighting, PulleyPlatform, BeetleEnemy, BatEnemy
	rm.load_room_immediate("room_03", "left")
	await _wait_physics(6)
	var has_pulley := false
	var has_beetle := false
	var has_bat := false
	for c in rm.current_room.get_children():
		if c is PulleyPlatform:
			has_pulley = true
		elif c is BeetleEnemy:
			has_beetle = true
		elif c is BatEnemy:
			has_bat = true
	_assert(
		rm.current_room.is_twilight_cavern and has_pulley and has_beetle and has_bat,
		"Room 3 (Echoing Caverns) loads twilight cavern lighting, PulleyPlatform, BeetleEnemy, and BatEnemy"
	)

	# 8. Room 4 scrolling camera + GearSwitch hit by bolt lowers Drawbridge
	rm.load_room_immediate("room_04", "left")
	await _wait_physics(6)
	_assert(cam_rig.is_scrolling and cam_rig.max_x > cam_rig.min_x, "Room 4 (Ancient Aqueduct) uses scrolling camera (max_x > min_x)")
	var gear: GearSwitch = null
	var bridge: Drawbridge = null
	for c in rm.current_room.get_children():
		if c is GearSwitch:
			gear = c
		elif c is Drawbridge:
			bridge = c
	_assert(gear != null and bridge != null and not bridge.is_lowered, "Room 4 GearSwitch and raised Drawbridge found")
	if gear != null and bridge != null:
		player.bolts = 5
		player._shoot_cooldown = 0.0
		player.global_position = Vector3(-3.8, 0.1, 0.0)
		player.set_facing(1)
		await _wait_physics(4)
		var sw_bolt := player.shoot_crossbow(Vector3(1.0, 0.08, 0.0).normalized())
		await _wait_physics(32)
		_assert(gear.is_activated and bridge.is_lowered and is_instance_valid(sw_bolt), "Bolt hits GearSwitch across chasm and lowers Drawbridge")

		# 8b. QuiverRack spare-bolt refill even when bolts are stuck far away
		var quiver: QuiverRack = null
		for c in rm.current_room.get_children():
			if c is QuiverRack:
				quiver = c
		_assert(quiver != null, "Room 4 contains QuiverRack")
		if quiver != null:
			player.bolts = 4
			player._shoot_cooldown = 0.0
			player.global_position = Vector3(-4.0, 0.1, 0.0)
			player.set_facing(1)
			await _wait_physics(2)
			player.shoot_crossbow(Vector3(1.0, 0.05, 0.0).normalized())
			await _wait_physics(12)
			var pre_refill_bolts := get_nodes_in_group("crossbow_bolts").size()
			_assert(player.bolts == 3 and pre_refill_bolts == 2, "Player has 3 bolts with 2 bolts stuck away (3 + 2 == 5)")
			player.global_position = quiver.global_position + Vector3(0.0, 0.1, 0.0)
			quiver._cooldown = 0.0
			await _wait_physics(48)
			var post_refill_loose := get_nodes_in_group("crossbow_bolts").size()
			_assert(
				player.bolts == 5 and (player.bolts + post_refill_loose) <= player.max_bolts,
				"QuiverRack refills missing bolts to 5/5 even when old bolts are stuck far away (total <= 5)"
			)

	# 8c. Pop-Up Stage Fold-In check (room unfolds FIRST, THEN enemies appear; Drawbridge intact)
	rm.load_room_immediate("room_04", "left", false)
	await _wait_physics(4)
	var test_plat_pivot: Node3D = null
	var test_bridge: Drawbridge = null
	var test_enemy: EnemyBase = null
	for c in rm.current_room.get_children():
		if c.has_meta("fold_role") and str(c.get_meta("fold_role")) == "platform" and c.has_node("VisualPivot"):
			test_plat_pivot = c.get_node("VisualPivot") as Node3D
		elif c is Drawbridge:
			test_bridge = c
		elif c is EnemyBase and test_enemy == null:
			test_enemy = c
	_assert(test_plat_pivot != null and test_bridge != null and test_enemy != null, "Room 4 exposes platform VisualPivot, Drawbridge, and EnemyBase for fold-in test")
	if test_plat_pivot != null and test_bridge != null and test_enemy != null:
		var bridge_rot_before := test_bridge._pivot.rotation.z
		rm.current_room.prepare_folded_state(0.0)
		_assert(
			test_plat_pivot.rotation.x < -1.0 and not test_enemy.visible and not test_enemy.is_physics_processing(),
			"prepare_folded_state folds platform VisualPivot flat and hides enemies until room unfolds"
		)
		var env_dur := rm.current_room.play_fold_in_animation(0.0)
		await create_timer(env_dur + 0.65).timeout
		await _wait_physics(4)
		_assert(
			absf(test_plat_pivot.rotation.x) < 0.05 and absf(test_bridge._pivot.rotation.z - bridge_rot_before) < 0.02 and test_enemy.visible and test_enemy.is_physics_processing(),
			"play_fold_in_animation unfolds room first, preserves Drawbridge angle, then pops enemies in"
		)

	# 9. Room 5 dark cave + Flashlight toggles SpotLight3D/cone & illuminates cave spider
	rm.load_room_immediate("room_05", "left")
	await _wait_physics(6)
	_assert(rm.current_room.is_dark_room, "Room 5 (Sunken Catacombs) activates dark room lighting preset")
	var cave_spider: SpiderEnemy = null
	for c in rm.current_room.get_children():
		if c is SpiderEnemy:
			cave_spider = c
	player.set_flashlight(true)
	if cave_spider != null:
		player.global_position = cave_spider.global_position + Vector3(-2.8, 0.0, 0.0)
		player.set_facing(1)
	await _wait_physics(8)
	var spot := player.get_node("FlashlightPivot/FlashlightSpot") as SpotLight3D
	var cone := player.get_node("FlashlightPivot/FlashlightCone") as MeshInstance3D
	_assert(
		player.flashlight_on and spot.visible and spot.shadow_enabled and cone.visible,
		"Flashlight toggles SpotLight3D (shadow_enabled == true) and volumetric cone"
	)
	if cave_spider != null:
		_assert(cave_spider.illuminated_timer > 0.0, "Flashlight beam illuminates and recoils nearby cave SpiderEnemy")

	# 10. Backtracking regression test (cleared Room 1 vine/crate + full shutter & fold-in cycle!)
	var r1_crate: CardboardCrate = null
	rm.load_room_immediate("room_01", "left", false)
	await _wait_physics(4)
	for c in rm.current_room.get_children():
		if c is CardboardCrate:
			r1_crate = c
	if r1_crate != null:
		r1_crate.on_machete_hit(1.0)
	await _wait_physics(4)
	rm.load_room_immediate("room_02", "left", false)
	await _wait_physics(4)
	await rm.transition_to("room_01", "right")
	await _wait_physics(10)
	_assert(
		is_instance_valid(rm.current_room) and rm.current_room.room_id == "room_01" and player.visible and not player.is_in_door_anim and absf(player.global_position.z) < 0.001 and player.controls_enabled,
		"Backtracking via transition_to() into previously cleared Room 1 plays gate enter and finishes cleanly at Z == 0"
	)

	# 11. Crouch & crawl under Room 1 low overhang (1.10m clearance) using real crouch action!
	player.global_position = Vector3(-4.2, 0.05, 0.0)
	player.set_facing(1)
	Input.action_press("crouch")
	await _wait_physics(4)
	_assert(player.is_crouching and player._capsule.height < 0.9, "Crouching shrinks player capsule height (< 0.9m)")
	player.global_position = Vector3(-1.4, 0.05, 0.0)
	Input.action_release("crouch")
	await _wait_physics(4)
	_assert(player.is_crouching and not player.can_stand_up(), "Player stays crouched and cannot stand up while directly underneath Room 1 low overhang")
	player.global_position = Vector3(1.6, 0.05, 0.0)
	await _wait_physics(4)
	_assert(player.can_stand_up() and not player.is_crouching and is_equal_approx(player._capsule.height, 1.48), "Standing auto-restores capsule height to 1.48m once clear of overhang")

	# 12. Player KO animation plays before delayed Game Over popup appears
	var hud := main.hud as CardboardHud
	player.hp = 1
	player._invuln_timer = 0.0
	player.controls_enabled = true
	player.take_damage(1, -1.0)
	_assert(
		player.is_dead and not player.controls_enabled and not hud._overlay_panel.visible and player._body_front.texture == player._tex_ko,
		"KO starts immediately with KO sprite while Game Over popup stays hidden"
	)
	await create_timer(1.55).timeout
	_assert(
		player._visual_pivot.rotation.x < -1.2 and hud._overlay_panel.visible,
		"After KO topple animation and hold, player lies flat and Game Over popup appears"
	)
	main.restart_game()
	await _wait_physics(4)
	_assert(
		not player.is_dead and player.hp == 5 and not hud._overlay_panel.visible and absf(player._visual_pivot.rotation.x) < 0.05,
		"Restart after KO resets player state, HP, upright pose, and hides Game Over popup"
	)

	# 13. Exported CC0 SFX & Ambience library loaded cleanly via SfxManager manifest
	_assert(
		SfxManager.instance != null and SfxManager.instance._loaded_wav_count >= 20 and SfxManager.instance._amb_a != null and SfxManager.instance._amb_b != null and SfxManager.instance._streams.has("amb_jungle") and SfxManager.instance._streams.has("amb_cavern"),
		"SfxManager loads >=20 exported audio streams plus jungle/cavern ambience loops"
	)
	# Verify no duplicate WAV+OGG entries for one-shots (e.g. step has 4 variants, not 8)
	var step_count: int = (SfxManager.instance._streams.get("step", []) as Array).size()
	_assert(step_count > 0 and step_count <= 5, "One-shot manifest filter avoids duplicate WAV+OGG variants (step=%d)" % step_count)
	# Verify all exported AudioStreamRandomizer .tres files load cleanly with non-null sub-streams
	var sfx_dir := DirAccess.open("res://assets/audio/sfx")
	var tres_count := 0
	var tres_bad := 0
	if sfx_dir != null:
		sfx_dir.list_dir_begin()
		var sf := sfx_dir.get_next()
		while not sf.is_empty():
			if sf.ends_with(".tres"):
				tres_count += 1
				var res := load("res://assets/audio/sfx/" + sf)
				if res is AudioStreamRandomizer:
					var rnd := res as AudioStreamRandomizer
					for si in range(rnd.streams_count):
						if rnd.get_stream(si) == null:
							tres_bad += 1
				else:
					tres_bad += 1
			sf = sfx_dir.get_next()
		sfx_dir.list_dir_end()
	_assert(tres_count >= 28 and tres_bad == 0, "All %d exported AudioStreamRandomizer .tres files load cleanly (bad=%d)" % [tres_count, tres_bad])
	var required_sfx := [
		"bolt_hit_enemy", "enemy_hurt", "enemy_scream", "player_scream", "spider_hiss", "spider_squish", "dart_deflect", "guardian_cry",
		"bat_screech", "beetle_clack", "chomper_snap", "hornet_buzz", "hornet_sting",
		"blowpipe_fire", "jeep_engine", "jeep_brake", "bridge_snap", "slope_slide",
		"water_splash", "waterfall_roar", "amb_rapids"
	]
	var missing_sfx := []
	for sid in required_sfx:
		if not SfxManager.instance._streams.has(sid) or (SfxManager.instance._streams[sid] as Array).is_empty():
			missing_sfx.append(sid)
	_assert(missing_sfx.is_empty(), "All %d new enemy/sequence SFX & rapids ambience streams loaded (missing=%s)" % [required_sfx.size(), str(missing_sfx)])

	# 14. Improved machete slash: 2-hit alternating combo + mid-air blowdart deflection
	rm.load_room_immediate("room_01", "left", false)
	await _wait_physics(4)
	player.global_position = Vector3(-3.5, 0.1, 0.0)
	player.set_facing(1)
	player.controls_enabled = true
	player._slash_cooldown = 0.0
	player._slash_combo_step = 0
	player._slash_combo_timer = 0.0
	player.perform_machete_slash()
	var step_1 := player._slash_combo_step
	player._slash_cooldown = 0.0
	player.perform_machete_slash()
	var step_2 := player._slash_combo_step
	_assert(step_1 == 1 and step_2 == 2, "Machete slash performs alternating 2-hit combo (1 -> 2)")

	var test_dart := DartProjectile.new()
	rm.current_room.add_child(test_dart)
	test_dart.launch(player.global_position + Vector3(1.0, 0.9, 0.0), -1.0)
	test_dart.velocity = Vector3.ZERO
	await _wait_physics(2)
	player._slash_cooldown = 0.0
	player.perform_machete_slash()
	await _wait_physics(4)
	_assert(is_instance_valid(test_dart) and test_dart.is_deflected and test_dart.velocity.x > 0.0, "Machete slash deflects incoming DartProjectile back forward (vx=%.2f)" % (test_dart.velocity.x if is_instance_valid(test_dart) else 0.0))
	if is_instance_valid(test_dart):
		test_dart.queue_free()

	# 15. Room 2b (Canopy Ascent): vertical UP camera, SwingVine grab/pump/climb/launch, 3 new enemies
	rm.load_room_immediate("room_02b", "left", false)
	await _wait_physics(6)
	var has_vine := false
	var has_chomper := false
	var has_hornet := false
	var has_totem := false
	var first_vine: SwingVine = null
	var first_totem: DartTotemEnemy = null
	for c in rm.current_room.get_children():
		if c is SwingVine:
			has_vine = true
			if first_vine == null:
				first_vine = c
		elif c is ChomperEnemy:
			has_chomper = true
		elif c is HornetEnemy:
			has_hornet = true
		elif c is DartTotemEnemy:
			has_totem = true
			if first_totem == null:
				first_totem = c
	_assert(
		cam_rig.max_y > cam_rig.min_y and has_vine and has_chomper and has_hornet and has_totem,
		"Room 2b (Canopy Ascent) loads upward vertical bounds, SwingVine, ChomperEnemy, HornetEnemy, and DartTotemEnemy"
	)
	if first_vine != null:
		first_vine.angle = 0.0
		first_vine.angular_vel = 0.0
		player.attached_vine = null
		player._vine_regrab_timer = 0.0
		player.controls_enabled = true
		player.global_position = first_vine.get_point_at_dist(3.2) - Vector3(0.0, 1.05, 0.0)
		player.velocity = Vector3(4.0, 2.0, 0.0)
		var grab_d := first_vine.try_grab(player.global_position, player.velocity)
		_assert(grab_d >= 0.0, "SwingVine.try_grab latches onto airborne player within reach")
		if grab_d >= 0.0:
			player.attached_vine = first_vine
			first_vine.rider = player
			player._vine_grab_dist = grab_d
			var ang_before := first_vine.angular_vel
			first_vine.apply_pump(1.0, 0.2)
			var ang_after := first_vine.angular_vel
			player._vine_grab_dist = clampf(player._vine_grab_dist - 0.6, 1.3, first_vine.vine_length - 0.35)
			player._release_vine(true)
			_assert(
				ang_after > ang_before and player.attached_vine == null and player.velocity.y >= 10.5,
				"Swinging liana pump increases angular velocity and jump release launches player upward"
			)

	# 16. DartTotemEnemy fires DartProjectile at Y + 1.08m (safely clear of crouched player!)
	if first_totem != null:
		var pre_darts := get_nodes_in_group("dart_projectiles").size()
		first_totem._fire_dart()
		await _wait_physics(2)
		var darts := get_nodes_in_group("dart_projectiles")
		var dart_y := -100.0
		if darts.size() > pre_darts:
			dart_y = (darts[darts.size() - 1] as Node3D).global_position.y - first_totem.global_position.y
		_assert(
			darts.size() > pre_darts and dart_y > 0.95 and dart_y < 1.25,
			"DartTotemEnemy fires DartProjectile at crouch-dodgeable height (rel_y=%.2f)" % dart_y
		)

	# 17. Room 3b (Sunken Well): vertical DOWN camera, twilight cavern, safe bottom basin above kill_y
	rm.load_room_immediate("room_03b", "left", false)
	await _wait_physics(6)
	player.global_position = Vector3(-5.0, -14.65, 0.0)
	player.hp = 5
	player._invuln_timer = 0.0
	await _wait_physics(10)
	_assert(
		rm.current_room.is_twilight_cavern and cam_rig.min_y < cam_rig.max_y and player.kill_y <= -20.0 and player.hp == 5 and player.global_position.y < -14.0,
		"Room 3b (Sunken Well) loads downward vertical bounds, twilight cavern, kill_y <= -20, and safe bottom basin"
	)

	# 18. Room 2b uses HorizonVista & tall trunks (no stacked trees) + Hornet sting attack check
	rm.load_room_immediate("room_02b", "left", false)
	await _wait_physics(6)
	var r2b_has_vista := rm.current_room.has_node("HorizonVista")
	var hornet_test: HornetEnemy = null
	for c in rm.current_room.get_children():
		if c is HornetEnemy:
			hornet_test = c
	_assert(r2b_has_vista and hornet_test != null, "Room 2b (Canopy Ascent) includes HorizonVista and HornetEnemy")
	if hornet_test != null:
		player.global_position = hornet_test.global_position + Vector3(-3.5, -0.5, 0.0)
		await _wait_physics(6)
		_assert(hornet_test.is_stinging and hornet_test._front_sprite.texture == hornet_test._tex_sting, "HornetEnemy switches to aggressive sting pose when player enters range")

	# 19. Room 2c (Canopy Slide): downhill slope sliding & BlowdartHunterEnemy aimed dart
	rm.load_room_immediate("room_02c", "left", false)
	await _wait_physics(6)
	var r2c_hunter: BlowdartHunterEnemy = null
	for c in rm.current_room.get_children():
		if c is BlowdartHunterEnemy:
			r2c_hunter = c
	player.global_position = Vector3(-18.0, 12.5, 0.0)
	player.velocity = Vector3.ZERO
	player.controls_enabled = true
	await _wait_physics(28)
	_assert(player.is_sliding and player.velocity.x > 8.0, "Room 2c (Canopy Slide) activates downhill sliding pose and speed (vx=%.2f)" % player.velocity.x)
	_assert(r2c_hunter != null, "Room 2c contains BlowdartHunterEnemy")
	if r2c_hunter != null:
		var pre_hd := get_nodes_in_group("dart_projectiles").size()
		r2c_hunter._aim_dir = Vector3(-1.0, -0.2, 0.0).normalized()
		r2c_hunter._fire_dart()
		await _wait_physics(2)
		_assert(get_nodes_in_group("dart_projectiles").size() > pre_hd, "BlowdartHunterEnemy fires aimed DartProjectile toward player")

	# 20. Room 3c (Underground Rapids): CardboardRaft boards player, rides waterfalls, has QuiverRack & BlowdartHunters
	rm.load_room_immediate("room_03c", "left", false)
	await _wait_physics(6)
	var raft := rm.current_room.get_node_or_null("CardboardRaft") as CardboardRaft
	var r3c_hunters := 0
	for c in rm.current_room.get_children():
		if c is BlowdartHunterEnemy:
			r3c_hunters += 1
	_assert(
		raft != null and raft.get_child_count() > 0 and r3c_hunters >= 3 and rm.current_room.ambience_override == "rapids",
		"Room 3c (Underground Rapids) loads CardboardRaft, %d BlowdartHunters, and rapids ambience" % r3c_hunters
	)
	if raft != null:
		# Fold + unfold room first to verify VisualPivot keeps raft hull solid (never scaled flat!)
		rm.current_room.prepare_folded_state(raft.global_position.x)
		var r_fold_dur := rm.current_room.play_fold_in_animation(raft.global_position.x)
		await create_timer(r_fold_dur + 0.1).timeout
		var raft_quiver := raft.get_node_or_null("RaftQuiverRack") as Node3D
		_assert(raft_quiver != null and raft_quiver.position.z > 0.05, "CardboardRaft QuiverRack is offset cleanly in Z (%.2f) from raft standee" % (raft_quiver.position.z if raft_quiver != null else -1.0))
		# Drop Daniel onto the raft from above and verify he lands solidly without falling through!
		player.global_position = raft.global_position + Vector3(0.0, 2.2, 0.0)
		player.velocity = Vector3.ZERO
		player.controls_enabled = true
		await _wait_physics(24)
		_assert(raft.is_riding and player.global_position.y >= 0.20, "Jumping onto CardboardRaft lands solidly (y=%.2f) and starts ride" % player.global_position.y)
		# Jump raft right before first waterfall drop and confirm it plunges down cleanly!
		raft.global_position = Vector3(-22.2, 0.0, 0.0)
		raft._wp_idx = 2
		raft._in_waterfall = false
		await _wait_physics(70)
		_assert(raft.waterfalls_cleared >= 1 and raft.global_position.y <= -4.4, "CardboardRaft plunges down waterfall and clears drop (cleared=%d, y=%.2f)" % [raft.waterfalls_cleared, raft.global_position.y])
		var mid_heart_ok := false
		for c in rm.current_room.get_children():
			if c is PickupItem and (c as PickupItem).item_type == PickupItem.ItemType.HEART and c.global_position.x >= -16.0 and c.global_position.x <= 4.0:
				mid_heart_ok = true
				break
		_assert(mid_heart_ok, "Room 3c (Underground Rapids) includes mid-ride Heart pickup along Tier 1 raft path")

	# 21. Title Screen overlay & seamless transition + dynamic Gamepad / Touch / Keyboard hints
	GameState.reset()
	rm.load_room_immediate("room_00", "left", false, true)
	await _wait_physics(4)
	main.enter_title_screen()
	var r0_jeep := rm.current_room.get_node_or_null("OffroadJeep") as Node3D
	_assert(
		hud.is_title_active and not hud._hud_stack.visible and not hud._touch_root.visible and not player.visible and r0_jeep != null and r0_jeep.position.x < -16.0 and hud._title_main_lbl.text == "DANGER DANIEL" and hud._title_sub_lbl.text == "SECRETS OF XOCHITLAN" and hud._title_hero != null and hud._title_hero.texture != null and hud._title_hero.visible and hud._title_credit_lbl != null and hud._title_credit_lbl.visible and hud._title_credit_lbl.text.contains("jabro.games"),
		"Title screen displays 'DANGER DANIEL: SECRETS OF XOCHITLAN' with hero Daniel standee, creator credit, hides HUD/touch/player, and parks Jeep off-screen"
	)
	main.start_game_from_title(InputPrompts.Mode.GAMEPAD)
	await create_timer(2.2).timeout
	await _wait_physics(4)
	_assert(
		not hud.is_title_active and hud._hud_stack.visible and not hud._touch_root.visible and player.visible and player.controls_enabled and absf(r0_jeep.position.x - (-10.8)) < 0.25 and hud._machete_label.text == "X" and hud._flashlight_label.text == "Y",
		"Starting with Gamepad seamlessly drives Jeep in, reveals HUD with X/Y hints, and keeps touch hidden"
	)
	rm.load_room_immediate("room_01", "left", false)
	await _wait_physics(4)
	player.global_position = Vector3(3.2, 0.1, 0.0)
	await _wait_physics(4)
	InputPrompts.set_mode(InputPrompts.Mode.TOUCH, self)
	await _wait_physics(2)
	_assert(
		hud._touch_root.visible and hud._machete_label.text == "⚔" and player.is_thought_visible and player._thought_label.text.contains("SLASH"),
		"Touch mode displays crafted touch controls and updates Thought Bubble to touch prompts"
	)
	InputPrompts.set_mode(InputPrompts.Mode.GAMEPAD, self)
	await _wait_physics(2)
	_assert(
		not hud._touch_root.visible and player.is_thought_visible and player._thought_label.text.contains("[X]") and player._thought_label.text.contains("[B]"),
		"Gamepad mode updates Thought Bubble dynamically to [X]/[B] prompts"
	)
	InputPrompts.set_mode(InputPrompts.Mode.KEYBOARD, self)
	await _wait_physics(2)
	_assert(
		not hud._touch_root.visible and hud._machete_label.text == "J" and player.is_thought_visible and player._thought_label.text.contains("[J]"),
		"Keyboard mode restores [J]/[K]/[F] Thought Bubble prompts and hides touch controls"
	)
	# Leaving ThoughtZone hides the bubble cleanly
	_assert(
		player._thought_bg.no_depth_test and player._thought_label.no_depth_test and player._thought_bg.render_priority < player._thought_label.outline_render_priority and player._thought_label.outline_render_priority < player._thought_label.render_priority,
		"Thought bubble disables depth test and orders bg < outline < text render priority so it is never obstructed"
	)
	player.global_position = Vector3(-1.0, 0.1, 0.0)
	await _wait_physics(6)
	_assert(not player.is_thought_visible, "Leaving ThoughtZone hides Danger Daniel's thought bubble")

	# 22. Species-appropriate enemy defeat SFX (no human scream on bugs/animals/plants/totems!)
	var e_hornet := HornetEnemy.new()
	var e_spider := SpiderEnemy.new()
	var e_beetle := BeetleEnemy.new()
	var e_bat := BatEnemy.new()
	var e_chomper := ChomperEnemy.new()
	var e_totem := DartTotemEnemy.new()
	var e_guardian := GuardianEnemy.new()
	var e_hunter := BlowdartHunterEnemy.new()
	var non_human_bad := []
	for e in [e_hornet, e_spider, e_beetle, e_bat, e_chomper, e_totem]:
		if e._get_death_sfx() == "enemy_scream":
			non_human_bad.append(e.get_class())
	var sfx_loaded := true
	for sid in ["hornet_die", "bug_die", "spider_squish", "totem_crumble"]:
		if not SfxManager.instance._streams.has(sid) or (SfxManager.instance._streams[sid] as Array).is_empty():
			sfx_loaded = false
	_assert(
		non_human_bad.is_empty() and sfx_loaded and e_spider._get_death_sfx() == "spider_squish" and e_guardian._get_death_sfx() == "enemy_scream" and e_hunter._get_death_sfx() == "enemy_scream" and e_guardian.dramatic_fall_on_death and e_hunter.dramatic_fall_on_death,
		"Non-human enemies use species SFX (%s) while human-style Guardian/Hunter scream & fall dramatically" % str([e_hornet._get_death_sfx(), e_spider._get_death_sfx(), e_totem._get_death_sfx()])
	)
	for e in [e_hornet, e_spider, e_beetle, e_bat, e_chomper, e_totem, e_hunter]:
		e.queue_free()

	# 23. Human-style enemy dramatic off-screen drop on defeat
	rm.load_room_immediate("room_02", "left", false)
	await _wait_physics(4)
	rm.current_room.add_child(e_guardian)
	e_guardian.global_position = Vector3(2.0, 0.2, 0.0)
	e_guardian.spawn_origin = Vector3(2.0, 0.2, 0.0)
	e_guardian.hp = 1
	e_guardian.take_damage(1, 1.0, null)
	var z_after := e_guardian.global_position.z
	var fg_no_depth := e_guardian._front_sprite != null and e_guardian._front_sprite.no_depth_test
	var started_fall := e_guardian._is_falling_offscreen
	await create_timer(1.15).timeout
	var dropped_low := (not is_instance_valid(e_guardian)) or (e_guardian.global_position.y < -3.0)
	_assert(started_fall and z_after >= 2.4 and fg_no_depth and dropped_low, "Defeated GuardianEnemy pops to foreground (z=%.2f, no_depth=%s) and drops off bottom of screen" % [z_after, str(fg_no_depth)])

	# 24. Spike/trap hazard damage delays briefly then resets player to beginning of room
	rm.load_room_immediate("room_01", "left", false)
	await _wait_physics(4)
	player.hp = 5
	player._invuln_timer = 0.0
	player.is_hazard_resetting = false
	player.global_position = Vector3(2.0, 0.1, 0.0)
	var spawn_ref := player.room_spawn_position
	player.take_hazard_damage(1, true)
	var mid_reset := player.is_hazard_resetting and player.global_position.distance_to(spawn_ref) > 1.0 and not player.controls_enabled
	await create_timer(0.85).timeout
	await _wait_physics(2)
	_assert(
		mid_reset and not player.is_hazard_resetting and player.controls_enabled and player.hp == 4 and player.global_position.distance_to(spawn_ref) < 0.2,
		"Hazard hit delays briefly before resetting player to room start with controls restored"
	)

	# 25. All-12-Rooms Coin Clearance Audit (0 coins overlapping any wall or platform!)
	GameState.reset()
	var overlapping_coins: Array[String] = []
	var all_rooms := ["room_00", "room_01", "room_02", "room_02b", "room_02c", "room_03", "room_03b", "room_03c", "room_04", "room_04b", "room_05", "room_06", "room_07"]
	var check_shape := SphereShape3D.new()
	check_shape.radius = 0.36
	for rid in all_rooms:
		rm.load_room_immediate(rid, "left", false)
		await _wait_physics(4)
		var space := rm.current_room.get_world_3d().direct_space_state
		if space == null:
			continue
		for node in rm.current_room.find_children("*", "PickupItem", true, false):
			var pk := node as PickupItem
			if pk == null or not is_instance_valid(pk):
				continue
			var qp := PhysicsShapeQueryParameters3D.new()
			qp.shape = check_shape
			qp.collision_mask = 1 # World solids
			qp.collide_with_bodies = true
			qp.collide_with_areas = false
			qp.transform = Transform3D(Basis.IDENTITY, pk.global_position)
			if not space.intersect_shape(qp, 1).is_empty():
				overlapping_coins.append("%s:%s@%s" % [rid, pk.persist_key, str(pk.global_position)])
	_assert(overlapping_coins.is_empty(), "All 13 rooms have 0 pickups overlapping walls/platforms (hits=%s)" % str(overlapping_coins))

	# 26. Confirm 0 immersion-breaking wooden signposts remain across all 12 rooms
	var signpost_count := 0
	var thought_zone_count := 0
	for rid in all_rooms:
		rm.load_room_immediate(rid, "left", false)
		await _wait_physics(2)
		for n in rm.current_room.find_children("*", "Label3D", true, false):
			if n.has_meta("prompt_template") and not (n.get_parent() is GearSwitch):
				signpost_count += 1
		thought_zone_count += rm.current_room.find_children("*", "ThoughtZone", true, false).size()
	_assert(signpost_count == 0 and thought_zone_count >= 12, "All 13 rooms use %d ThoughtZones and 0 wooden signposts" % thought_zone_count)

	# 27. Audit all 12 rooms: 0 background spinning gears, 0 decorative diorama_arch temple doors, 0 portal destination labels, shader depth on every portal
	var bg_gear_hits: Array[String] = []
	var door_label_hits: Array[String] = []
	var door_missing_shader: Array[String] = []
	var door_total := 0
	var arch_hits: Array[String] = []
	for rid in all_rooms:
		rm.load_room_immediate(rid, "left", false)
		await _wait_physics(2)
		for sp in rm.current_room.find_children("*", "Sprite3D", true, false):
			var s3 := sp as Sprite3D
			if s3.texture == null:
				continue
			var rpath := s3.texture.resource_path
			if rpath.ends_with("diorama_gear.png"):
				bg_gear_hits.append("%s:%s" % [rid, str(s3.get_path())])
			if rpath.ends_with("diorama_arch.png"):
				arch_hits.append("%s@%.2f" % [rid, s3.global_position.x])
		for child in rm.current_room.get_children():
			if str(child.name).begins_with("TempleDoor_"):
				door_total += 1
				if not child.find_children("*", "Label3D", true, false).is_empty():
					door_label_hits.append("%s:%s" % [rid, str(child.name)])
				var dp := child.get_node_or_null("PortalDepthPlane") as MeshInstance3D
				if dp == null or not (dp.material_override is ShaderMaterial):
					door_missing_shader.append("%s:%s" % [rid, str(child.name)])
	_assert(
		bg_gear_hits.is_empty() and arch_hits.is_empty(),
		"All 12 rooms have 0 background spinning gears and 0 decorative diorama_arch doors (gears=%s, arches=%s)" % [str(bg_gear_hits), str(arch_hits)]
	)
	_assert(
		door_total >= 14 and door_label_hits.is_empty() and door_missing_shader.is_empty(),
		"All %d TempleDoor portals hide destination labels and use ShaderMaterial depth planes (labels=%s, missing=%s)" % [door_total, str(door_label_hits), str(door_missing_shader)]
	)

	# 28. Keyboard crossbow auto-aim targets nearest clear-LoS enemy (including elevated Hornet!)
	GameState.reset()
	rm.load_room_immediate("room_02b", "left", false)
	await _wait_physics(6)
	var aa_hornet: HornetEnemy = null
	for c in rm.current_room.get_children():
		if c is HornetEnemy:
			aa_hornet = c
	_assert(aa_hornet != null, "Room 2b contains HornetEnemy for auto-aim test")
	if aa_hornet != null:
		aa_hornet.global_position = Vector3(2.8, 10.6, 0.0)
		var old_h_hp := aa_hornet.hp
		player.global_position = Vector3(-2.6, 8.3, 0.0)
		player.set_facing(1)
		player.bolts = 5
		player._shoot_cooldown = 0.0
		await _wait_physics(2)
		var auto_dir := player._compute_aim_direction(false)
		var aa_bolt := player.shoot_crossbow(auto_dir)
		await _wait_physics(26)
		_assert(
			auto_dir.y > 0.2 and aa_bolt != null and ((not is_instance_valid(aa_hornet)) or aa_hornet.hp < old_h_hp or aa_hornet.is_dead),
			"Keyboard crossbow auto-aims upward (dir_y=%.2f) and hits elevated HornetEnemy" % auto_dir.y
		)

	# 29. Crouch-sliding under Chute 2 overhang in Room 2c stays smooth & collects coin r2c_c2_2
	GameState.reset()
	rm.load_room_immediate("room_02c", "left", false)
	await _wait_physics(6)
	player.global_position = Vector3(-2.2, 8.9, 0.0)
	player.velocity = Vector3(8.5, 0.0, 0.0)
	player.controls_enabled = true
	player.set_crouching(true)
	Input.action_press("crouch")
	await _wait_physics(60)
	Input.action_release("crouch")
	_assert(
		player.global_position.x > 5.0 and GameState.is_cleared("r2c_c2_2"),
		"Crouch-sliding down Chute 2 passes cleanly under overhang (x=%.2f) and collects coin r2c_c2_2" % player.global_position.x
	)

	# 30. Restart keeps Jeep parked (no vanish / no intro replay), Iris wipe shader exists, Debug menu jumps to any room
	main.restart_game()
	await _wait_physics(4)
	var r0_after_restart := rm.current_room.get_node_or_null("OffroadJeep") as Node3D
	_assert(
		GameState.is_cleared("r0_arrived") and r0_after_restart != null and absf(r0_after_restart.position.x - (-10.8)) < 0.25,
		"Restart keeps r0_arrived cleared and Jeep parked at -10.8 without vanish or intro replay"
	)
	_assert(
		hud._iris_rect != null and hud._iris_rect.material is ShaderMaterial,
		"CardboardHud uses custom ShaderMaterial iris wipe transition"
	)
	hud.toggle_debug_menu()
	var dbg_was_open := hud.is_debug_open and hud._debug_panel.visible
	main.debug_jump_to_room("room_03c")
	await _wait_physics(4)
	_assert(
		dbg_was_open and not hud.is_debug_open and rm.current_room.room_id == "room_03c" and player.visible and player.controls_enabled,
		"Debug menu opens cleanly and jumps directly to room_03c with controls enabled"
	)

	# 31. All 5 biome BGM loops load cleanly and switch across all rooms
	var bgm_files := {
		"jungle": "res://assets/audio/music/bgm_jungle.ogg",
		"canopy_rush": "res://assets/audio/music/bgm_canopy_rush.ogg",
		"caverns": "res://assets/audio/music/bgm_caverns.ogg",
		"rapids": "res://assets/audio/music/bgm_rapids.ogg",
		"catacombs": "res://assets/audio/music/bgm_catacombs.ogg",
	}
	var bad_bgm: Array[String] = []
	for tid in bgm_files:
		var st := load(str(bgm_files[tid])) as AudioStreamOggVorbis
		if st == null or not st.loop:
			bad_bgm.append(str(tid))
	_assert(
		bad_bgm.is_empty(),
		"All 5 biome BGM loops load as looping AudioStreamOggVorbis (bad=%s)" % str(bad_bgm)
	)
	var room_bgm_expected := {
		"room_00": "jungle",
		"room_02c": "canopy_rush",
		"room_03": "caverns",
		"room_03c": "rapids",
		"room_04b": "catacombs",
		"room_05": "catacombs",
		"room_06": "catacombs",
		"room_07": "canopy_rush",
	}
	var bgm_mismatches: Array[String] = []
	for rid in room_bgm_expected:
		rm.load_room_immediate(str(rid), "left", false, true)
		await _wait_physics(2)
		var got: String = SfxManager.instance._current_music if SfxManager.instance != null else "MISSING"
		if got != str(room_bgm_expected[rid]):
			bgm_mismatches.append("%s:%s!=%s" % [rid, got, room_bgm_expected[rid]])
	_assert(
		bgm_mismatches.is_empty(),
		"SfxManager switches cleanly across all 5 biome BGM tracks (mismatches=%s)" % str(bgm_mismatches)
	)

	# 32. Anti-flicker mipmaps + triplanar materials, opaque water bodies, Flooded Catacombs & jumping Piranhas + SFX
	var face_mat := CardboardMaterials.get_cardboard_face_mat()
	var missing_mips: Array[String] = []
	var tdir := DirAccess.open("res://assets/textures")
	if tdir != null:
		tdir.list_dir_begin()
		var tf := tdir.get_next()
		while not tf.is_empty():
			if tf.ends_with(".import"):
				var txt := FileAccess.get_file_as_string("res://assets/textures/" + tf)
				if not txt.contains("mipmaps/generate=true"):
					missing_mips.append(tf)
			tf = tdir.get_next()
		tdir.list_dir_end()
	_assert(
		missing_mips.is_empty() and face_mat.uv1_triplanar and face_mat.texture_filter == BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC,
		"All 12 textures enable mipmaps and cardboard materials use triplanar anisotropic filtering (missing=%s)" % str(missing_mips)
	)

	var bad_water: Array[String] = []
	for wrid in ["room_03", "room_03b", "room_03c", "room_04b"]:
		rm.load_room_immediate(wrid, "left", false, true)
		await _wait_physics(2)
		var ow := rm.current_room.find_children("OpaqueWaterVolume", "MeshInstance3D", true, false)
		if ow.is_empty():
			bad_water.append("%s:missing" % wrid)
		else:
			var wm := (ow[0] as MeshInstance3D).material_override as StandardMaterial3D
			if wm == null or wm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				bad_water.append("%s:transparent" % wrid)
	_assert(
		bad_water.is_empty(),
		"All water rooms render solid opaque water bodies underneath (bad=%s)" % str(bad_water)
	)

	var missing_psfx: Array[String] = []
	for sid in ["piranha_jump", "piranha_bite", "piranha_die"]:
		if SfxManager.instance == null or not SfxManager.instance._streams.has(sid):
			missing_psfx.append(sid)
	_assert(missing_psfx.is_empty(), "Piranha SFX loaded in SfxManager (missing=%s)" % str(missing_psfx))

	rm.load_room_immediate("room_04b", "left", false, true)
	await _wait_physics(4)
	var rafts_in_4b := rm.current_room.find_children("*", "CardboardRaft", true, false).size()
	var piranhas := rm.current_room.find_children("*", "PiranhaEnemy", true, false)
	var leaped_ok := false
	var defeated_ok := false
	var splash_sprites_ok := false
	if piranhas.size() > 0:
		var pe := piranhas[0] as PiranhaEnemy
		splash_sprites_ok = (
			pe._warn_ripple is Sprite3D
			and pe._warn_ripple.texture != null
			and pe._warn_ripple.texture.resource_path.ends_with("fx_water_ripple.png")
			and pe._splash_fx is Sprite3D
			and pe._splash_fx.texture != null
			and pe._splash_fx.texture.resource_path.ends_with("fx_water_splash.png")
		)
		pe.trigger_leap()
		await _wait_physics(18)
		leaped_ok = pe.global_position.y > pe.water_surface_y + 1.0 and pe._visual_pivot.visible
		pe.take_damage(2, 1.0)
		defeated_ok = pe.is_dead
	_assert(
		rafts_in_4b == 0 and piranhas.size() >= 5 and leaped_ok and defeated_ok and splash_sprites_ok,
		"Room 4b (Flooded Catacombs) has 0 rafts, %d jumping Piranhas, leap=%s, defeat=%s, splash_sprites=%s" % [piranhas.size(), str(leaped_ok), str(defeated_ok), str(splash_sprites_ok)]
	)

	# 33. Cave side-wall anti-flicker: zero overlapping CardboardWall AABBs, non-shadowing WallRims, clear room_03 floor & doorway bounds
	var wall_issues: Array[String] = []
	for crid in ["room_03", "room_04b", "room_05", "room_06"]:
		rm.load_room_immediate(crid, "left", false, true)
		await _wait_physics(2)
		var wall_aabbs: Array[Dictionary] = []
		for wnode in rm.current_room.find_children("CardboardWall*", "StaticBody3D", true, false):
			var wbody := wnode as StaticBody3D
			var piv := wbody.get_node_or_null("VisualPivot")
			if piv == null:
				continue
			for m in piv.get_children():
				if not (m is MeshInstance3D):
					continue
				var mi := m as MeshInstance3D
				if mi.name == "WallRim":
					if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
						wall_issues.append("%s:rim_shadow" % crid)
				elif mi.mesh is BoxMesh:
					var waabb: AABB = mi.global_transform * mi.get_aabb()
					wall_aabbs.append({"aabb": waabb, "z": wbody.global_position.z, "x": wbody.global_position.x})
					if crid == "room_03" and absf(wbody.global_position.z) < 0.5:
						if waabb.position.y < -0.001:
							wall_issues.append("room_03:wall_below_floor(y=%.3f)" % waabb.position.y)
						var inner_x := absf(waabb.end.x) if waabb.position.x < 0.0 else absf(waabb.position.x)
						if inner_x < 9.60:
							wall_issues.append("room_03:wall_clips_door(inner_x=%.3f)" % inner_x)
		for i in range(wall_aabbs.size()):
			for j in range(i + 1, wall_aabbs.size()):
				var a: AABB = wall_aabbs[i]["aabb"]
				var b: AABB = wall_aabbs[j]["aabb"]
				if a.intersects(b):
					wall_issues.append("%s:overlap(%d,%d)" % [crid, i, j])
	_assert(
		wall_issues.is_empty(),
		"Cave rooms have non-overlapping side walls, non-shadowing WallRims, and clear room_03 bounds (issues=%s)" % str(wall_issues)
	)

	# 34. Final Room (room_06: The Sun Sanctum): tilting SeesawBridges, swinging PendulumBlades & Golden Sun Idol
	rm.load_room_immediate("room_06", "left", false, true)
	await _wait_physics(4)
	var r6_seesaws := rm.current_room.find_children("*", "SeesawBridge", true, false)
	var r6_pendulums := rm.current_room.find_children("*", "PendulumBlade", true, false)
	var r6_sunbeams := rm.current_room.find_children("SunBeam", "MeshInstance3D", true, false)
	var r6_idols := 0
	for n in rm.current_room.find_children("*", "PickupItem", true, false):
		if (n as PickupItem).item_type == PickupItem.ItemType.IDOL:
			r6_idols += 1
	var lighting_ok := rm.current_room.is_twilight_cavern and not rm.current_room.is_dark_room
	var seesaw_tilted := false
	if r6_seesaws.size() >= 1:
		var s1 := r6_seesaws[0] as SeesawBridge
		player.global_position = s1.global_position + Vector3(2.2, 1.6, 0.0)
		player.velocity = Vector3.ZERO
		player.controls_enabled = true
		await _wait_physics(30)
		seesaw_tilted = s1.current_tilt_rad < -0.05
	var pend_ok := false
	if r6_pendulums.size() >= 1:
		var pb := r6_pendulums[0] as PendulumBlade
		var blade_front := pb.get_node_or_null("VisualPivot/SwingPivot/BladeStandee/Front") as Sprite3D
		var tex_ok := blade_front != null and blade_front.texture != null and blade_front.texture.resource_path.ends_with("trap_pendulum_blade.png")
		var ang_a := pb.current_angle
		await _wait_physics(10)
		pend_ok = tex_ok and absf(pb.current_angle - ang_a) > 0.04
	_assert(
		lighting_ok and r6_seesaws.size() >= 2 and r6_pendulums.size() >= 3 and r6_idols == 1 and r6_sunbeams.is_empty() and seesaw_tilted and pend_ok,
		"Room 6 (The Sun Sanctum): twilight=%s, seesaws=%d, pendulums=%d, idols=%d, tilted=%s, pend_swing=%s" % [str(lighting_ok), r6_seesaws.size(), r6_pendulums.size(), r6_idols, str(seesaw_tilted), str(pend_ok)]
	)

	# 35. Verify popup plaque bounds & text wrapping (Victory overlay & long toast fit cleanly inside borders)
	hud.show_victory(42)
	hud.show_toast("THE SUN VAULT OPENS — CLAIM THE GOLDEN IDOL!", 2.0)
	await _wait_physics(3)
	var ov_wrap_ok := (
		hud._overlay_title.autowrap_mode != TextServer.AUTOWRAP_OFF
		and hud._overlay_sub.autowrap_mode != TextServer.AUTOWRAP_OFF
		and hud._toast_label.autowrap_mode != TextServer.AUTOWRAP_OFF
	)
	var ov_size_ok := (
		hud._overlay_panel.size.x >= 620.0
		and hud._overlay_panel.size.y >= 248.0
		and hud._toast_panel.size.x >= 680.0
		and hud._overlay_sub.get_rect().end.y <= hud._overlay_panel.size.y
	)
	hud.hide_overlay()
	hud._toast_panel.visible = false
	_assert(
		ov_wrap_ok and ov_size_ok,
		"CardboardHud popups wrap cleanly inside expanded borders (wrap=%s, ov_size=%s, toast_w=%.0f)" % [str(ov_wrap_ok), str(hud._overlay_panel.size), hud._toast_panel.size.x]
	)

	# 36. World 1 Rolling Boulder Escape (room_06 Idol -> room_07 Temple Escape -> Boulder chase, hazard reset & Archway crash victory)
	var missing_bsfx: Array[String] = []
	for sid in ["boulder_rumble", "boulder_crash", "temple_quake"]:
		if SfxManager.instance == null or not SfxManager.instance._streams.has(sid):
			missing_bsfx.append(sid)
	_assert(missing_bsfx.is_empty(), "Temple Escape boulder SFX loaded in SfxManager (missing=%s)" % str(missing_bsfx))

	GameState.reset()
	player.reset_stats()
	rm.load_room_immediate("room_06", "left", false, true)
	await _wait_physics(4)
	player.collect_idol()
	await _wait_physics(4)
	_assert(
		player.has_idol and rm.current_room != null and rm.current_room.room_id == "room_07",
		"Collecting Golden Sun Idol in room_06 launches STAGE 1-12: TEMPLE ESCAPE (room_07)"
	)

	var r7_boulder := rm.current_room.get_node_or_null("RollingBoulder") as RollingBoulder
	var r7_bridge := rm.current_room.get_node_or_null("EscapeCollapsingBridge") as CollapsingBridge
	var r7_jeep := rm.current_room.get_node_or_null("EscapeJeep") as Node3D
	var r7_vista := rm.current_room.get_node_or_null("HorizonVista") as Node3D
	var b_front := r7_boulder._standee.get_node_or_null("Front") as Sprite3D if (r7_boulder != null and r7_boulder._standee != null) else null
	var b_tex_ok := b_front != null and b_front.texture != null and b_front.texture.resource_path.ends_with("hazard_rolling_boulder.png")
	_assert(
		r7_boulder != null and b_tex_ok and r7_bridge != null and r7_jeep != null and r7_vista != null,
		"Room 7 (Temple Escape) builds RollingBoulder with sprite, CollapsingBridge, EscapeJeep, and sunlit HorizonVista"
	)

	if r7_boulder != null:
		# Start drop and verify boulder drops & rolls rightward while spinning
		player.controls_enabled = true
		r7_boulder.start_drop_immediately()
		await _wait_physics(42)
		var rolled_ok := r7_boulder.state == RollingBoulder.State.ROLLING and r7_boulder.position.x > r7_boulder.start_pos.x + 1.5 and r7_boulder._spin_pivot.rotation.z < -0.2
		_assert(
			rolled_ok,
			"RollingBoulder drops onto temple floor and rolls rightward spinning (state=%d, x=%.2f, rot=%.2f)" % [r7_boulder.state, r7_boulder.position.x, r7_boulder._spin_pivot.rotation.z]
		)

		# Verify hazard reset resets boulder cleanly to WAITING at start_pos
		player.hp = 5
		player._invuln_timer = 0.0
		player.is_hazard_resetting = false
		player.take_hazard_damage(1, true)
		await create_timer(0.85).timeout
		await _wait_physics(3)
		_assert(
			r7_boulder.state == RollingBoulder.State.WAITING and absf(r7_boulder.position.x - r7_boulder.start_pos.x) < 0.05,
			"Hazard respawn in room_07 resets RollingBoulder cleanly to start_pos"
		)

		# Verify reaching sunlit EscapeVictoryZone crashes boulder into exit archway and shows Victory!
		var escaped_hit := [false]
		player.world_escaped.connect(func(): escaped_hit[0] = true)
		r7_boulder.position = Vector3(31.2, -5.0, 0.0)
		r7_boulder.state = RollingBoulder.State.ROLLING
		player.global_position = Vector3(38.4, -7.2, 0.0)
		player.velocity = Vector3.ZERO
		await _wait_physics(24)
		_assert(
			escaped_hit[0] and r7_boulder.state == RollingBoulder.State.CRASHED and hud._overlay_panel.visible and hud._last_overlay_mode == "victory",
			"Clearing Temple Exit Archway crashes RollingBoulder into archway and triggers World 1 Victory (state=%d, escaped=%s)" % [r7_boulder.state, str(escaped_hit[0])]
		)
		hud.hide_overlay()

	print("--------------------------------------------------")
	if _failures == 0:
		print("ALL GAMEPLAY CHECKS PASSED!")
		quit(0)
	else:
		print("FAILED CHECKS: %d" % _failures)
		quit(1)
