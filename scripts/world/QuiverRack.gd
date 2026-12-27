class_name QuiverRack
extends Area3D

## Expedition spare-bolt rack that ensures players can never softlock if they shoot
## crossbow bolts into an unreachable chasm or wall. Walking up (or pressing [E])
## refills missing bolts; if older bolts remain stuck far away, the farthest one
## is recalled/removed so total bolts in play never exceed max_bolts.

var _cooldown: float = 0.0
var _standee: Node3D
var _label: Label3D
var _base_label_y: float = 1.85
var _bob_time: float = 0.0


func _ready() -> void:
	collision_layer = 32 # Pickups
	collision_mask = 2 # Player

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.85, 1.8, 1.5)
	col.shape = box
	col.position = Vector3(0.0, 0.9, 0.0)
	add_child(col)

	var tex := load("res://assets/sprites/prop_quiver_rack.png") as Texture2D
	_standee = CardboardBuilder.make_standee(tex, 0.0086, 0.06, Color(0.55, 0.42, 0.30), true)
	_standee.position = Vector3(0.0, 0.82, -0.18)
	add_child(_standee)

	_label = Label3D.new()
	_label.text = "SPARE BOLTS"
	_label.position = Vector3(0.0, _base_label_y, 0.1)
	_label.font_size = 24
	_label.outline_size = 5
	_label.modulate = Color(1.0, 0.90, 0.65)
	_label.outline_modulate = Color(0.18, 0.12, 0.08)
	add_child(_label)


func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	_bob_time += delta

	var player: PlayerAdventurer = null
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		player = players[0] as PlayerAdventurer

	_update_label_feedback(player)

	if player == null:
		return

	var overlapping := false
	for b in get_overlapping_bodies():
		if b == player:
			overlapping = true
			break

	if overlapping and player.bolts < player.max_bolts:
		var interact_pressed := Input.is_action_just_pressed("interact")
		if _cooldown <= 0.0 or interact_pressed:
			_refill_one_bolt(player)


func _update_label_feedback(player: PlayerAdventurer) -> void:
	if _label == null:
		return
	if player == null:
		_label.text = "SPARE BOLTS"
		_label.modulate = Color(1.0, 0.90, 0.65)
		_label.position.y = _base_label_y
		return

	var dist := global_position.distance_to(player.global_position)
	if player.bolts < player.max_bolts:
		_label.text = "SPARE BOLTS — WALK UP"
		_label.modulate = Color(1.0, 0.90, 0.50)
		_label.position.y = _base_label_y + sin(_bob_time * 4.5) * 0.08
	elif dist < 3.5:
		_label.text = "SPARE BOLTS (FULL %d/%d)" % [player.bolts, player.max_bolts]
		_label.modulate = Color(0.86, 0.78, 0.62, 0.85)
		_label.position.y = _base_label_y
	else:
		_label.text = "SPARE BOLTS"
		_label.modulate = Color(1.0, 0.90, 0.65)
		_label.position.y = _base_label_y


func _refill_one_bolt(player: PlayerAdventurer) -> void:
	# Free farthest excess bolt(s) in the room so total bolts in play never exceed max_bolts
	var active_bolts: Array[Node] = []
	for n in get_tree().get_nodes_in_group("crossbow_bolts"):
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			active_bolts.append(n)

	while player.bolts + active_bolts.size() >= player.max_bolts and not active_bolts.is_empty():
		var remove_idx := 0
		var best_dist := -1.0
		var found_non_flying := false
		for i in range(active_bolts.size()):
			var b := active_bolts[i]
			var is_non_flying := true
			if b.get("state") != null and int(b.get("state")) == CrossbowBolt.State.FLYING:
				is_non_flying = false
			var d := 0.0
			if b is Node3D:
				d = (b as Node3D).global_position.distance_to(player.global_position)
			if is_non_flying and not found_non_flying:
				found_non_flying = true
				best_dist = d
				remove_idx = i
			elif is_non_flying == found_non_flying and d > best_dist:
				best_dist = d
				remove_idx = i
		var to_remove: Node = active_bolts[remove_idx]
		active_bolts.remove_at(remove_idx)
		to_remove.queue_free()

	player.collect_bolt(1)
	_cooldown = 0.28
	var tw := create_tween()
	tw.tween_property(_standee, "scale", Vector3(1.16, 0.84, 1.0), 0.08)
	tw.tween_property(_standee, "scale", Vector3.ONE, 0.14)
