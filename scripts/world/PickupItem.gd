class_name PickupItem
extends Area3D

## Collectible paper sun coin, stitched heart, or the final Golden Paper Sun Idol.

enum ItemType {
	COIN,
	HEART,
	IDOL,
}

@export var item_type: ItemType = ItemType.COIN
@export var persist_key: String = ""

var _base_y: float = 0.0
var _phase: float = 0.0
var _visual: Node3D
var _collected: bool = false


func _ready() -> void:
	if not persist_key.is_empty() and GameState.is_cleared(persist_key):
		queue_free()
		return

	collision_layer = 32 # Pickups
	collision_mask = 2 # Player

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.92 if item_type == ItemType.IDOL else 0.62
	col.shape = sph
	add_child(col)

	var tex_path := "res://assets/sprites/pickup_coin.png"
	var px_size := 0.0058
	if item_type == ItemType.HEART:
		tex_path = "res://assets/sprites/pickup_heart.png"
		px_size = 0.0064
	elif item_type == ItemType.IDOL:
		tex_path = "res://assets/sprites/pickup_idol.png"
		px_size = 0.0092

	var tex := load(tex_path) as Texture2D
	_visual = CardboardBuilder.make_standee(tex, px_size, 0.045 if item_type != ItemType.IDOL else 0.10, Color(0.68, 0.50, 0.22), true)
	add_child(_visual)

	if item_type == ItemType.IDOL:
		var glow := OmniLight3D.new()
		glow.light_color = Color(1.0, 0.88, 0.45)
		glow.light_energy = 2.8
		glow.omni_range = 6.5
		glow.position = Vector3(0.0, 0.2, 0.8)
		add_child(glow)

	_base_y = position.y
	_phase = randf() * TAU
	body_entered.connect(_on_body_entered)
	call_deferred("_ensure_clear_of_world")


func _ensure_clear_of_world() -> void:
	if _collected or not is_inside_tree():
		return
	var space := get_world_3d().direct_space_state
	if space == null:
		return
	var params := PhysicsShapeQueryParameters3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.42
	params.shape = sph
	params.collision_mask = 1 # World solids
	params.collide_with_bodies = true
	params.collide_with_areas = false
	params.transform = Transform3D(Basis.IDENTITY, global_position)
	if space.intersect_shape(params, 1).is_empty():
		return
	var offsets := [
		Vector3(0.0, 0.55, 0.0), Vector3(0.0, 0.95, 0.0),
		Vector3(-0.65, 0.0, 0.0), Vector3(0.65, 0.0, 0.0),
		Vector3(-0.65, 0.55, 0.0), Vector3(0.65, 0.55, 0.0),
		Vector3(0.0, -0.45, 0.0), Vector3(-1.1, 0.4, 0.0), Vector3(1.1, 0.4, 0.0),
	]
	for off in offsets:
		params.transform = Transform3D(Basis.IDENTITY, global_position + off)
		if space.intersect_shape(params, 1).is_empty():
			global_position += off
			_base_y = position.y
			return


func _process(delta: float) -> void:
	if _collected:
		return
	_phase += delta
	position.y = _base_y + sin(_phase * (2.6 if item_type == ItemType.IDOL else 3.4)) * (0.14 if item_type == ItemType.IDOL else 0.10)
	_visual.rotation.y = sin(_phase * 1.8) * 0.28


func _on_body_entered(body: Node3D) -> void:
	if _collected or not (body is PlayerAdventurer):
		return
	var player := body as PlayerAdventurer
	_collected = true
	if not persist_key.is_empty():
		GameState.mark_cleared(persist_key)

	if item_type == ItemType.COIN:
		player.add_coin(1)
	elif item_type == ItemType.HEART:
		player.heal(1)
	elif item_type == ItemType.IDOL:
		player.collect_idol()

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_visual, "scale", Vector3.ONE * 1.45, 0.14)
	tw.tween_property(self, "position:y", position.y + 0.8, 0.18)
	tw.chain().tween_callback(queue_free)
