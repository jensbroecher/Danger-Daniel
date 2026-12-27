class_name GearSwitch
extends StaticBody3D

## Ancient cardboard toothed gear bullseye switch triggered by a Crossbow Bolt
## (or Machete if reachable). Spins its gear and lowers a linked Drawbridge!

signal activated()

@export var persist_key: String = ""
@export var target_bridge: Drawbridge = null

var is_activated: bool = false
var _gear_visual: Node3D


func _ready() -> void:
	collision_layer = 16 # Interactables
	collision_mask = 0

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.82
	col.shape = sph
	add_child(col)

	var tex := load("res://assets/sprites/prop_gear_switch.png") as Texture2D
	_gear_visual = CardboardBuilder.make_standee(tex, 0.0092, 0.08, Color(0.54, 0.40, 0.28), true)
	add_child(_gear_visual)

	var lbl := Label3D.new()
	lbl.set_meta("prompt_template", "SHOOT {CROSSBOW}")
	lbl.text = InputPrompts.format_hint("SHOOT {CROSSBOW}")
	lbl.position = Vector3(0.0, 1.15, 0.18)
	lbl.font_size = 24
	lbl.outline_size = 5
	lbl.modulate = Color(1.0, 0.90, 0.62)
	lbl.outline_modulate = Color(0.18, 0.12, 0.08)
	add_child(lbl)

	if not persist_key.is_empty() and GameState.is_cleared(persist_key):
		is_activated = true
		if target_bridge != null:
			target_bridge.lower(true)


func on_bolt_hit(_bolt: Node3D, _hit_pos: Vector3) -> String:
	activate()
	return "stick"


func on_machete_hit(_dir_x: float) -> void:
	activate()


func activate() -> void:
	if is_activated:
		return
	is_activated = true
	if not persist_key.is_empty():
		GameState.mark_cleared(persist_key)
	SfxManager.play_sound("switch_hit", 0.04, -2.0)

	var tw := create_tween()
	tw.tween_property(_gear_visual, "rotation_degrees:z", -360.0, 0.72).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if target_bridge != null:
		target_bridge.lower(false)

	activated.emit()
