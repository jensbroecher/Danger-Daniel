extends SceneTree

## Visual render audit capture script (non-headless Forward+ screenshots).
## Captures Room 1, Room 2 (Temple Canopy), Room 3 (Aqueduct), and Room 4 (Dark Catacombs w/ Flashlight ON).

const OUT_DIR := "C:/Users/schre/.gemini/antigravity/brain/91b35cb0-0662-4eb1-bfa2-f58222c69175/scratch"


func _wait_frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _save_shot(filename: String) -> void:
	await _wait_frames(12)
	await _save_shot_immediate(filename)


func _save_shot_immediate(filename: String) -> void:
	await process_frame
	var img := root.get_texture().get_image()
	if img != null:
		var path := OUT_DIR + "/" + filename
		img.save_png(path)
		print("Saved screenshot: ", path)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var main_scene := load("res://scenes/Main.tscn") as PackedScene
	var main := main_scene.instantiate()
	root.add_child(main)
	await _wait_frames(18)

	var player := main.player as PlayerAdventurer
	var rm := main.room_manager as RoomManager
	player.controls_enabled = false

	# Title Screen Overlay: Danger Daniel: Secrets of Xochitlan over live sunlit diorama!
	await _save_shot("preview_title_screen.png")

	# Seamlessly transition into the Jeep arrival sequence and capture Room 0!
	main.start_game_from_title(InputPrompts.Mode.KEYBOARD)
	await create_timer(2.2).timeout
	player.controls_enabled = false
	player.global_position = Vector3(-8.4, 0.05, 0.0)
	player.set_facing(1)
	main.camera_rig.snap_to_target()
	await _save_shot("preview_room0_arrival.png")

	# Room 1: Jungle Threshold (Thought Bubble + Touch controls showcase!)
	rm.load_room_immediate("room_01", "left")
	player.global_position = Vector3(3.2, 0.05, 0.0)
	player.set_facing(1)
	main.camera_rig.snap_to_target()
	InputPrompts.set_mode(InputPrompts.Mode.TOUCH, self)
	await _wait_frames(18)
	await _save_shot("preview_touch_hud.png")
	InputPrompts.set_mode(InputPrompts.Mode.KEYBOARD, self)
	player.global_position = Vector3(-5.2, 0.05, 0.0)
	await _wait_frames(18)
	await _save_shot("preview_room1_threshold.png")

	# Room 1: Crawling underneath the low mossy overhang!
	player.global_position = Vector3(-1.4, 0.05, 0.0)
	player.set_facing(1)
	player.set_crouching(true)
	player._body_front.texture = player._tex_crawl_1
	if player._body_back != null:
		player._body_back.texture = player._tex_crawl_1
	await _save_shot_immediate("preview_room1_crawl.png")
	player.set_crouching(false)

	# Room 2: Temple Canopy MID-FOLD screenshot (~0.24s into pop-up book fold-in!)
	rm.load_room_immediate("room_02", "left", true)
	player.global_position = Vector3(-1.2, 0.05, 0.0)
	player.set_facing(1)
	await create_timer(0.24).timeout
	await _save_shot_immediate("preview_room2_mid_fold.png")

	# Room 2: Temple Canopy fully unfolded
	await create_timer(0.85).timeout
	await _save_shot("preview_room2_canopy.png")

	# Room 2b: Canopy Ascent (continuous tall trunks + open parallax horizon vista!)
	rm.load_room_immediate("room_02b", "left")
	player.global_position = Vector3(-4.2, 3.05, 0.0)
	player.set_facing(1)
	main.camera_rig.snap_to_target()
	await _save_shot("preview_room2b_ascent.png")

	# Room 2b upper canopy view showing DartTotem, Hornet, and Lianas #2/#3
	player.global_position = Vector3(-4.2, 8.25, 0.0)
	player.set_facing(1)
	main.camera_rig.snap_to_target()
	await _save_shot("preview_room2b_ascent_top.png")

	# Room 2c: Canopy Slide (long jungle slope slide overlooking mountains!)
	rm.load_room_immediate("room_02c", "left")
	player.global_position = Vector3(-16.0, 12.1, 0.0)
	player.set_facing(1)
	player.is_sliding = true
	player._body_front.texture = player._tex_slide
	if player._body_back != null:
		player._body_back.texture = player._tex_slide
	main.camera_rig.snap_to_target()
	await _save_shot("preview_room2c_slide.png")
	player.is_sliding = false

	# Room 3: Echoing Caverns (cavern homage with rings, lanterns, mushrooms, pulley, bat, beetle, water!)
	rm.load_room_immediate("room_03", "left")
	player.global_position = Vector3(-1.4, 0.05, 0.0)
	player.set_facing(1)
	main.camera_rig.snap_to_target()
	await _save_shot("preview_room3_echoing_caverns.png")

	# Room 3b: Sunken Well (vertical DOWN cavern shaft with root lianas & glowing mushrooms!)
	rm.load_room_immediate("room_03b", "left")
	player.global_position = Vector3(-5.2, -7.75, 0.0)
	player.set_facing(1)
	main.camera_rig.snap_to_target()
	await _save_shot("preview_room3b_well.png")

	# Room 3b: Bottom basin view with water spikes, rope bridge, and Guardian
	player.global_position = Vector3(-3.6, -14.7, 0.0)
	player.set_facing(1)
	main.camera_rig.snap_to_target()
	await _save_shot("preview_room3b_well_bottom.png")

	# Room 3c: Underground Rapids (raft ride + cascading waterfall + blowdart hunter!)
	rm.load_room_immediate("room_03c", "left")
	var raft := rm.current_room.get_node_or_null("CardboardRaft") as CardboardRaft
	if raft != null:
		raft.global_position = Vector3(-24.8, 0.0, 0.0)
		raft._prev_pos = raft.global_position
	player.global_position = Vector3(-24.8, 0.38, 0.0)
	player.velocity = Vector3.ZERO
	player.set_facing(1)
	main.camera_rig.snap_to_target()
	await _save_shot("preview_room3c_rapids.png")

	# Room 4: Ancient Aqueduct (Scrolling room - GearSwitch & Drawbridge puzzle)
	rm.load_room_immediate("room_04", "left")
	player.global_position = Vector3(-4.0, 0.05, 0.0)
	player.set_facing(1)
	main.camera_rig.snap_to_target()
	await _save_shot("preview_room4_aqueduct.png")

	# Room 5: Sunken Catacombs (Dark ruins with Flashlight ON illuminating spider!)
	player.set_flashlight(true)
	rm.load_room_immediate("room_05", "left")
	player.global_position = Vector3(-12.2, 0.05, 0.0)
	player.set_facing(1)
	main.camera_rig.snap_to_target()
	await _save_shot("preview_room5_catacombs_dark.png")

	quit(0)
