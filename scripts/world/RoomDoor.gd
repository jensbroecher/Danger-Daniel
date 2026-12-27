class_name RoomDoor
extends Area3D

## Door trigger transitioning the player between rooms/scenes.

signal door_entered(target_room_id: String, target_spawn_id: String)

@export var target_room_id: String = ""
@export var target_spawn_id: String = "left"
@export var facing_dir: int = 1

var _cooldown: float = 1.6


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 # Player
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)


func refresh_cooldown(seconds: float = 1.6) -> void:
	_cooldown = maxf(_cooldown, seconds)


func _on_body_entered(body: Node3D) -> void:
	if _cooldown > 0.0:
		return
	if body is PlayerAdventurer and not target_room_id.is_empty():
		_cooldown = 1.8
		door_entered.emit(target_room_id, target_spawn_id)
		var mgrs := get_tree().get_nodes_in_group("room_manager")
		if not mgrs.is_empty() and mgrs[0].has_method("transition_to"):
			mgrs[0].call("transition_to", target_room_id, target_spawn_id, global_position)
