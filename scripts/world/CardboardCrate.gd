class_name CardboardCrate
extends StaticBody3D

## Breakable taped expedition supply crate containing gold paper coins or a heart.

@export var persist_key: String = ""
@export var coin_count: int = 2
@export var drop_heart_if_hurt: bool = false

var _broken: bool = false


func _ready() -> void:
	if not persist_key.is_empty() and GameState.is_cleared(persist_key):
		queue_free()
		return

	collision_layer = 1 | 16
	collision_mask = 0

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.12, 1.12, 1.25)
	col.shape = box
	col.position = Vector3(0.0, 0.56, 0.0)
	add_child(col)

	var tex := load("res://assets/sprites/prop_crate.png") as Texture2D
	var st := CardboardBuilder.make_standee(tex, 0.0076, 0.14, Color(0.58, 0.44, 0.30), true)
	st.position = Vector3(0.0, 0.58, 0.06)
	add_child(st)


func on_machete_hit(dir_x: float) -> void:
	_smash(dir_x)


func on_bolt_hit(bolt: Node3D, _hit_pos: Vector3) -> String:
	var dx: float = 1.0 if bolt != null and bolt.get("velocity") != null and (bolt.get("velocity") as Vector3).x >= 0.0 else -1.0
	_smash(dx)
	return "drop"


func _smash(dir_x: float) -> void:
	if _broken:
		return
	_broken = true
	if not persist_key.is_empty():
		GameState.mark_cleared(persist_key)
	collision_layer = 0
	SfxManager.play_sound("bolt_stick", 0.12, -2.0)

	var parent := get_parent()
	if parent != null:
		var spawn_heart := false
		if drop_heart_if_hurt:
			var players := get_tree().get_nodes_in_group("player")
			if not players.is_empty() and (players[0] as PlayerAdventurer).hp < (players[0] as PlayerAdventurer).max_hp:
				spawn_heart = true

		if spawn_heart:
			var heart := PickupItem.new()
			heart.item_type = PickupItem.ItemType.HEART
			heart.position = global_position + Vector3(0.0, 0.72, 0.0)
			parent.add_child(heart)
		else:
			for i in range(coin_count):
				var coin := PickupItem.new()
				coin.item_type = PickupItem.ItemType.COIN
				coin.position = global_position + Vector3(randf_range(-0.45, 0.45), 0.75 + float(i) * 0.2, 0.0)
				parent.add_child(coin)

		# Cardboard confetti burst
		for i in range(5):
			var piece := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(0.28, 0.22)
			piece.mesh = q
			piece.material_override = CardboardMaterials.get_solid_paper_mat(Color(0.72, 0.56, 0.38))
			var start_pos := global_position + Vector3(0, 0.55, 0.1)
			parent.add_child(piece)
			piece.global_position = start_pos
			var tw := piece.create_tween()
			tw.set_parallel(true)
			var dest := start_pos + Vector3(signf(dir_x) * randf_range(0.6, 2.2) + randf_range(-0.8, 0.8), randf_range(-0.6, 1.4), randf_range(0.1, 0.8))
			tw.tween_property(piece, "global_position", dest, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(piece, "rotation_degrees", Vector3(0, randf_range(-180, 180), randf_range(-200, 200)), 0.45)
			tw.tween_property(piece, "scale", Vector3.ZERO, 0.18).set_delay(0.28)
			tw.chain().tween_callback(piece.queue_free)

	queue_free()
