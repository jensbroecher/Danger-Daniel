class_name VineBarrier
extends StaticBody3D

## Blocking cardboard & green construction-paper vine barrier sliced open with the Machete.

@export var persist_key: String = ""
var is_cut: bool = false


func _ready() -> void:
	if not persist_key.is_empty() and GameState.is_cleared(persist_key):
		queue_free()
		return

	collision_layer = 1 | 16 # World | Interactables
	collision_mask = 0

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.95, 3.3, 1.55)
	col.shape = box
	col.position = Vector3(0.0, 1.65, 0.0)
	add_child(col)

	var tex := load("res://assets/sprites/prop_vine_barrier.png") as Texture2D
	var st_1 := CardboardBuilder.make_standee(tex, 0.0108, 0.06, Color(0.50, 0.42, 0.28), true)
	st_1.position = Vector3(0.0, 1.68, 0.05)
	add_child(st_1)

	var st_2 := CardboardBuilder.make_standee(tex, 0.0102, 0.04, Color(0.45, 0.36, 0.24), true)
	st_2.position = Vector3(0.18, 1.62, -0.22)
	st_2.rotation_degrees = Vector3(0.0, 18.0, 4.0)
	add_child(st_2)

	var lbl := Label3D.new()
	lbl.text = "[J] CUT"
	lbl.position = Vector3(0.0, 3.45, 0.2)
	lbl.font_size = 24
	lbl.outline_size = 5
	lbl.modulate = Color(0.96, 0.90, 0.72)
	lbl.outline_modulate = Color(0.18, 0.12, 0.08)
	add_child(lbl)


func on_machete_hit(dir_x: float) -> void:
	if is_cut:
		return
	is_cut = true
	if not persist_key.is_empty():
		GameState.mark_cleared(persist_key)
	SfxManager.play_sound("vine_cut", 0.08, -2.5)
	collision_layer = 0
	_spawn_paper_scraps(dir_x)
	queue_free()


func on_bolt_hit(_bolt: Node3D, _hit_pos: Vector3) -> String:
	# Crossbow bolts stick into thick vines — player must slice them with Machete!
	return "stick"


func _spawn_paper_scraps(dir_x: float) -> void:
	var parent := get_parent()
	if parent == null:
		return
	for i in range(7):
		var scrap := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(randf_range(0.24, 0.44), randf_range(0.14, 0.28))
		scrap.mesh = q
		scrap.material_override = CardboardMaterials.get_solid_paper_mat(
			Color(0.42, 0.56, 0.28) if i % 2 == 0 else Color(0.58, 0.44, 0.28)
		)
		var start_pos := global_position + Vector3(randf_range(-0.3, 0.3), randf_range(0.6, 2.6), randf_range(-0.1, 0.3))
		parent.add_child(scrap)
		scrap.global_position = start_pos
		var tw := scrap.create_tween()
		tw.set_parallel(true)
		var end_pos := start_pos + Vector3(signf(dir_x) * randf_range(1.2, 2.8), randf_range(-1.8, 0.9), randf_range(0.2, 1.0))
		tw.tween_property(scrap, "global_position", end_pos, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(scrap, "rotation_degrees", Vector3(randf_range(-180, 180), randf_range(-180, 180), randf_range(-240, 240)), 0.55)
		tw.tween_property(scrap, "scale", Vector3.ZERO, 0.22).set_delay(0.35)
		tw.chain().tween_callback(scrap.queue_free)
