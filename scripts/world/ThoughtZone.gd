class_name ThoughtZone
extends Area3D

## Invisible proximity trigger that pops up a natural paper Thought Bubble
## above Danger Daniel's head when entering an area of interest (and hides it
## cleanly when he leaves). Dynamically reflects Keyboard / Gamepad / Touch!

@export var thought_template: String = ""
@export var zone_size: Vector3 = Vector3(5.2, 3.8, 2.0)

var _player_inside: PlayerAdventurer = null


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 # Player

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = zone_size
	col.shape = box
	add_child(col)

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _physics_process(_delta: float) -> void:
	if _player_inside != null and is_instance_valid(_player_inside):
		if _player_inside.visible and not _player_inside.is_dead and not _player_inside.is_thought_visible:
			_player_inside.show_thought(thought_template)
		elif (not _player_inside.visible or _player_inside.is_dead) and _player_inside.active_thought_template == thought_template:
			_player_inside.hide_thought(thought_template)


func _on_body_entered(body: Node3D) -> void:
	if body is PlayerAdventurer:
		var p := body as PlayerAdventurer
		_player_inside = p
		if p.visible and not p.is_dead:
			p.show_thought(thought_template)


func _on_body_exited(body: Node3D) -> void:
	if body is PlayerAdventurer:
		var p := body as PlayerAdventurer
		if p == _player_inside:
			_player_inside = null
		p.hide_thought(thought_template)
