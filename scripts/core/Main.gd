extends Node3D

## Root coordinator for Paperfold Chronicles.
## Wires together WorldEnvironment, DirectionalLight3D, CameraRig3D, PlayerAdventurer,
## RoomManager, SfxManager, and CardboardHud.

var sfx_manager: SfxManager
var world_env: WorldEnvironment
var sun_light: DirectionalLight3D
var room_container: Node3D
var player: PlayerAdventurer
var camera_rig: CameraRig3D
var hud: CardboardHud
var room_manager: RoomManager
var on_title_screen: bool = false


func _ready() -> void:
	sfx_manager = SfxManager.new()
	sfx_manager.name = "SfxManager"
	add_child(sfx_manager)

	_setup_environment()
	_setup_world_and_player()
	_setup_hud_and_rooms()

	# Load starting room unfolded behind the live title screen overlay
	room_manager.load_room_immediate("room_00", "left", false, true)
	if DisplayServer.get_name() != "headless":
		enter_title_screen()


func _setup_environment() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.32, 0.23, 0.15)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.68, 0.50)
	env.ambient_light_energy = 0.56
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.35
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.12
	env.fog_enabled = true
	env.fog_light_color = Color(0.56, 0.42, 0.28)
	env.fog_density = 0.012
	world_env.environment = env
	add_child(world_env)

	# Warm afternoon shadow-casting sunlight angled across the diorama box!
	sun_light = DirectionalLight3D.new()
	sun_light.name = "DioramaSunLight"
	sun_light.light_color = Color(1.0, 0.92, 0.78)
	sun_light.light_energy = 1.65
	sun_light.rotation_degrees = Vector3(-34.0, -28.0, 0.0)
	sun_light.shadow_enabled = true
	sun_light.shadow_bias = 0.06
	sun_light.shadow_normal_bias = 1.4
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun_light.directional_shadow_max_distance = 64.0
	add_child(sun_light)


func _setup_world_and_player() -> void:
	room_container = Node3D.new()
	room_container.name = "RoomContainer"
	add_child(room_container)

	player = PlayerAdventurer.new()
	player.name = "PlayerAdventurer"
	add_child(player)

	camera_rig = CameraRig3D.new()
	camera_rig.name = "CameraRig"
	camera_rig.target = player
	add_child(camera_rig)


func _setup_hud_and_rooms() -> void:
	hud = CardboardHud.new()
	hud.name = "CardboardHud"
	add_child(hud)

	player.hp_changed.connect(hud.update_hp)
	player.bolts_changed.connect(hud.update_bolts)
	player.coins_changed.connect(hud.update_coins)
	player.flashlight_changed.connect(hud.update_flashlight)
	player.empty_quiver_triggered.connect(hud.flash_empty_quiver)
	player.player_died.connect(func():
		SfxManager.duck_music(-14.0, 2.2)
		hud.show_game_over()
	)
	player.idol_collected.connect(_on_idol_collected)
	player.world_escaped.connect(func():
		SfxManager.duck_music(-14.0, 2.2)
		hud.show_victory(player.coins)
	)
	hud.restart_requested.connect(restart_game)
	hud.title_start_requested.connect(start_game_from_title)
	hud.debug_jump_requested.connect(debug_jump_to_room)

	room_manager = RoomManager.new()
	room_manager.name = "RoomManager"
	room_manager.room_container = room_container
	room_manager.player = player
	room_manager.camera_rig = camera_rig
	room_manager.sun_light = sun_light
	room_manager.world_env = world_env
	room_manager.hud = hud
	add_child(room_manager)


func enter_title_screen() -> void:
	on_title_screen = true
	if room_manager.current_room != null and room_manager.current_room.has_method("prepare_for_title_screen"):
		room_manager.current_room.call("prepare_for_title_screen", player)
	if camera_rig != null:
		camera_rig.snap_to_target()
	if hud != null:
		hud.show_title_screen()


func start_game_from_title(input_mode: int = InputPrompts.Mode.KEYBOARD) -> void:
	if not on_title_screen:
		return
	on_title_screen = false
	InputPrompts.set_mode(input_mode, get_tree())
	if hud != null:
		hud.set_touch_controls_visible(input_mode == InputPrompts.Mode.TOUCH)
		hud.dismiss_title_screen()
	get_tree().create_timer(0.15).timeout.connect(func():
		if is_instance_valid(room_manager.current_room) and is_instance_valid(player) and room_manager.current_room.has_method("play_arrival_sequence"):
			room_manager.current_room.call("play_arrival_sequence", player, hud)
		elif is_instance_valid(player) and player.hp > 0:
			player.controls_enabled = true
	)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if ke.keycode == KEY_ASCIICIRCUM or ke.unicode == 94 or ke.physical_keycode == KEY_QUOTELEFT:
			get_viewport().set_input_as_handled()
			if hud != null:
				hud.toggle_debug_menu()
			return
		if hud != null and hud.is_debug_open and ke.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			hud.set_debug_menu_visible(false)
			return
	if on_title_screen:
		return
	if event.is_action_pressed("restart_game"):
		restart_game()
	elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
		if hud != null and hud._overlay_panel != null and hud._overlay_panel.visible:
			restart_game()


func _on_idol_collected() -> void:
	SfxManager.play_sound("temple_quake", 0.04, -1.5)
	if camera_rig != null:
		camera_rig.add_shake(0.32, 1.15)
	if hud != null:
		hud.show_toast("THE TEMPLE IS COLLAPSING — OUTRUN THE BOULDER!", 3.6)
	if room_manager != null and is_instance_valid(room_manager.current_room):
		if room_manager.current_room.has_method("trigger_idol_escape"):
			room_manager.current_room.call("trigger_idol_escape")
	if DisplayServer.get_name() == "headless":
		if room_manager != null:
			room_manager.load_room_immediate("room_07", "left", false, true)
		return
	if player != null:
		player.controls_enabled = false
	get_tree().create_timer(1.05).timeout.connect(func():
		if is_instance_valid(room_manager) and is_instance_valid(player) and not player.is_dead:
			room_manager.transition_to("room_07", "left")
	)


func debug_jump_to_room(room_id: String) -> void:
	on_title_screen = false
	if hud != null:
		hud.set_debug_menu_visible(false)
		hud.force_hide_title_screen()
		hud.hide_overlay()
	GameState.mark_cleared("r0_arrived")
	if player != null:
		if player.is_dead or player.is_hazard_resetting:
			player.reset_stats()
		player.visible = true
		player.controls_enabled = true
	room_manager.load_room_immediate(room_id, "left", false, true)
	if camera_rig != null:
		camera_rig.snap_to_target()


func restart_game() -> void:
	on_title_screen = false
	GameState.reset()
	GameState.mark_cleared("r0_arrived")
	hud.force_hide_title_screen()
	hud.hide_overlay()
	player.set_flashlight(false)
	player.reset_stats()
	room_manager.load_room_immediate("room_00", "left", DisplayServer.get_name() != "headless", true)
