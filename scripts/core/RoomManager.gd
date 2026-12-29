class_name RoomManager
extends Node

## Manages room loading, cardboard theater shutter transitions, and sunlit vs dark cave lighting.

signal room_changed(room: RoomBase)

@export var room_container: Node3D
@export var player: PlayerAdventurer
@export var camera_rig: CameraRig3D
@export var sun_light: DirectionalLight3D
@export var world_env: WorldEnvironment
@export var hud: CardboardHud

var current_room: RoomBase = null
var _is_transitioning: bool = false
var _shown_dark_hint: bool = false

const ROOM_REGISTRY := {
	"room_00": "res://scripts/rooms/Room00_JungleArrival.gd",
	"room_01": "res://scripts/rooms/Room01_JungleThreshold.gd",
	"room_02": "res://scripts/rooms/Room02_TempleCanopy.gd",
	"room_02b": "res://scripts/rooms/Room02b_CanopyAscent.gd",
	"room_02c": "res://scripts/rooms/Room02c_CanopySlide.gd",
	"room_03": "res://scripts/rooms/Room03_EchoingCaverns.gd",
	"room_03b": "res://scripts/rooms/Room03b_SunkenWell.gd",
	"room_03c": "res://scripts/rooms/Room03c_UndergroundRapids.gd",
	"room_04": "res://scripts/rooms/Room03_AncientAqueduct.gd",
	"room_04b": "res://scripts/rooms/Room04b_FloodedCatacombs.gd",
	"room_05": "res://scripts/rooms/Room04_SunkenCatacombs.gd",
	"room_06": "res://scripts/rooms/Room05_SunVaultFinale.gd",
	"room_07": "res://scripts/rooms/Room06_TempleEscape.gd",
}


func _ready() -> void:
	add_to_group("room_manager")


func load_room_immediate(room_id: String, spawn_id: String = "default", animate_fold: bool = false, defer_arrival: bool = false) -> RoomBase:
	if not ROOM_REGISTRY.has(room_id):
		push_error("Unknown room_id: " + room_id)
		return null

	if is_instance_valid(current_room):
		current_room.queue_free()
		current_room = null

	var script_res := load(ROOM_REGISTRY[room_id]) as GDScript
	var room_node := script_res.new() as RoomBase
	room_node.room_id = room_id
	room_container.add_child(room_node)
	current_room = room_node

	# Position player at requested spawn marker
	var spawn_pos: Vector3 = room_node.spawn_points.get(spawn_id, room_node.spawn_points.get("default", Vector3.ZERO))
	if player != null:
		player.kill_y = room_node.kill_y
		player.hide_thought("")
		player._in_slide_zone_count = 0
		player.is_sliding = false
		player.is_hazard_resetting = false
		player.riding_raft = null
		player.global_position = Vector3(spawn_pos.x, spawn_pos.y, 0.0)
		player.room_spawn_position = player.global_position
		player.last_safe_position = player.global_position
		player.velocity = Vector3.ZERO
		player.projectiles_root = room_node.projectiles_root
		if spawn_id == "right":
			player.set_facing(-1)
		else:
			player.set_facing(1)

	if camera_rig != null:
		camera_rig.target = player
		camera_rig.configure_bounds(room_node.cam_min_x, room_node.cam_max_x, room_node.cam_min_y, room_node.cam_max_y)

	_apply_lighting_preset(room_node.is_dark_room, room_node.is_twilight_cavern)
	var amb := room_node.ambience_override
	if amb.is_empty():
		amb = "cavern" if (room_node.is_dark_room or room_node.is_twilight_cavern) else "jungle"
	SfxManager.set_ambience(amb)

	var bgm_id := "jungle"
	if room_id in ["room_02c", "room_07"]:
		bgm_id = "canopy_rush"
	elif room_id in ["room_03", "room_03b"]:
		bgm_id = "caverns"
	elif room_id == "room_03c":
		bgm_id = "rapids"
	elif room_id in ["room_04b", "room_05", "room_06"]:
		bgm_id = "catacombs"
	SfxManager.set_music(bgm_id)

	if hud != null:
		hud.set_stage_title(room_node.stage_title)
		if room_node.is_dark_room and not player.flashlight_on and not _shown_dark_hint:
			_shown_dark_hint = true
			hud.show_toast(InputPrompts.format_hint("DARK CATACOMBS — PRESS {FLASHLIGHT} FOR FLASHLIGHT!"), 4.2)

	if animate_fold:
		room_node.prepare_folded_state(spawn_pos.x)
		if player != null:
			player.hide_for_room_entry()
		var env_dur := room_node.play_fold_in_animation(spawn_pos.x)
		if not defer_arrival and room_node.has_method("play_arrival_sequence") and DisplayServer.get_name() != "headless" and not GameState.is_cleared("r0_arrived"):
			get_tree().create_timer(env_dur + 0.08).timeout.connect(func():
				if is_instance_valid(room_node) and is_instance_valid(player):
					room_node.call("play_arrival_sequence", player, hud)
			)
		elif player != null:
			player.play_popup_entrance(env_dur + 0.06, 0.44)

	room_changed.emit(room_node)
	return room_node


func transition_to(room_id: String, spawn_id: String = "left", exit_door_pos: Vector3 = Vector3.INF) -> void:
	if _is_transitioning or not ROOM_REGISTRY.has(room_id):
		return
	_is_transitioning = true
	if is_instance_valid(player):
		player.controls_enabled = false

	# 1. Walk into the exit doorway if triggered from a gate
	if exit_door_pos.is_finite() and is_instance_valid(player):
		await player.play_door_exit(exit_door_pos)

	SfxManager.play_sound("door", 0.05, -4.0)

	if is_instance_valid(hud):
		if is_instance_valid(player):
			var cam := get_viewport().get_camera_3d()
			if cam != null:
				var scr_sz := get_viewport().get_visible_rect().size
				if scr_sz.x > 0.0 and scr_sz.y > 0.0:
					hud.set_iris_center(cam.unproject_position(player.global_position + Vector3(0.0, 0.9, 0.0)) / scr_sz)
		await hud.play_shutter_close()

	# 2. Load room folded flat & keep player hidden while iris stays closed
	load_room_immediate(room_id, spawn_id, false)
	var spawn_pos := Vector3.ZERO
	if is_instance_valid(current_room) and is_instance_valid(player):
		spawn_pos = current_room.spawn_points.get(spawn_id, current_room.spawn_points.get("default", Vector3.ZERO))
		current_room.prepare_folded_state(player.global_position.x)
		player.hide_for_room_entry()

	if is_instance_valid(hud):
		if is_instance_valid(player):
			var cam2 := get_viewport().get_camera_3d()
			if cam2 != null:
				var scr_sz2 := get_viewport().get_visible_rect().size
				if scr_sz2.x > 0.0 and scr_sz2.y > 0.0:
					hud.set_iris_center(cam2.unproject_position(spawn_pos + Vector3(0.0, 0.9, 0.0)) / scr_sz2)
		await hud.play_shutter_open()

	# 3. Unfold the entire room first before characters appear!
	var env_dur := 0.0
	if is_instance_valid(current_room) and is_instance_valid(player):
		env_dur = current_room.play_fold_in_animation(player.global_position.x)
	if env_dur > 0.0:
		await get_tree().create_timer(env_dur + 0.04).timeout

	# 4. Now step out of the arrival doorway (or pop upright if no gate nearby)
	if is_instance_valid(current_room) and is_instance_valid(player):
		var arrival_door := current_room.find_door_near(spawn_pos)
		if arrival_door != null:
			var door_area := arrival_door.get_node_or_null("RoomDoor")
			if door_area != null and door_area.has_method("refresh_cooldown"):
				door_area.call("refresh_cooldown", 1.8)
			var exit_facing := -1 if spawn_id == "right" else 1
			await player.play_door_enter(arrival_door.global_position, spawn_pos, exit_facing)
		else:
			player.play_popup_entrance(0.0, 0.42)
			await get_tree().create_timer(0.42).timeout

	if is_instance_valid(player) and player.hp > 0:
		player.controls_enabled = true
	_is_transitioning = false


func _apply_lighting_preset(is_dark: bool, is_twilight: bool = false) -> void:
	if sun_light != null:
		if is_dark:
			sun_light.light_color = Color(0.55, 0.62, 0.78)
			sun_light.light_energy = 0.08
		elif is_twilight:
			sun_light.light_color = Color(1.0, 0.86, 0.68)
			sun_light.light_energy = 0.62
		else:
			sun_light.light_color = Color(1.0, 0.92, 0.78)
			sun_light.light_energy = 1.65

	if world_env != null and world_env.environment != null:
		var env := world_env.environment
		if is_dark:
			env.background_color = Color(0.06, 0.05, 0.05)
			env.ambient_light_color = Color(0.32, 0.27, 0.24)
			env.ambient_light_energy = 0.30
			env.fog_enabled = true
			env.fog_light_color = Color(0.07, 0.06, 0.06)
			env.fog_density = 0.018
		elif is_twilight:
			env.background_color = Color(0.18, 0.13, 0.09)
			env.ambient_light_color = Color(0.68, 0.56, 0.44)
			env.ambient_light_energy = 0.42
			env.fog_enabled = true
			env.fog_light_color = Color(0.28, 0.21, 0.15)
			env.fog_density = 0.018
		else:
			env.background_color = Color(0.32, 0.23, 0.15)
			env.ambient_light_color = Color(0.82, 0.68, 0.50)
			env.ambient_light_energy = 0.56
			env.fog_enabled = true
			env.fog_light_color = Color(0.56, 0.42, 0.28)
			env.fog_density = 0.012
