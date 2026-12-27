class_name Drawbridge
extends StaticBody3D

## Hinged cardboard drawbridge lowered across a chasm by a GearSwitch.
## Pivot sits at the left edge (local X = 0) and rotates down into place.

@export var bridge_length: float = 7.4
@export var bridge_width: float = 1.65

var is_lowered: bool = false
var _pivot: Node3D
var _col: CollisionShape3D


func _ready() -> void:
	collision_layer = 1 # World
	collision_mask = 0

	_pivot = Node3D.new()
	_pivot.name = "BridgePivot"
	add_child(_pivot)

	# Bridge slab built rightward from hinge X = 0 -> bridge_length
	var deck := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(bridge_length, 0.30, bridge_width)
	deck.mesh = box
	deck.position = Vector3(bridge_length * 0.5, -0.15, 0.0)
	deck.material_override = CardboardMaterials.get_cardboard_face_mat(Vector3(bridge_length * 0.38, 1.0, 1.0), Color(0.95, 0.86, 0.72))
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_pivot.add_child(deck)

	var edge := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(bridge_length, 0.30)
	edge.mesh = quad
	edge.position = Vector3(bridge_length * 0.5, -0.15, bridge_width * 0.5 + 0.008)
	edge.material_override = CardboardMaterials.get_cardboard_edge_mat(bridge_length)
	_pivot.add_child(edge)

	# Tape straps on bridge deck
	_pivot.add_child(CardboardBuilder.make_tape_patch(Vector3(1.2, -0.15, bridge_width * 0.5 + 0.03), Vector2(0.76, 0.24), -8.0))
	_pivot.add_child(CardboardBuilder.make_tape_patch(Vector3(bridge_length - 1.2, -0.15, bridge_width * 0.5 + 0.03), Vector2(0.76, 0.24), 10.0))

	# Collision stays disabled until lowered
	_col = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(bridge_length, 0.32, 1.65)
	_col.shape = shape
	_col.position = Vector3(bridge_length * 0.5, -0.16, 0.0)
	_col.disabled = true
	add_child(_col)

	# Start raised upright (+68 degrees so entire corrugated edge reads inside frame)
	_pivot.rotation_degrees.z = 68.0


func lower(instant: bool = false) -> void:
	if is_lowered:
		return
	is_lowered = true
	_col.disabled = false
	if instant:
		_pivot.rotation_degrees.z = 0.0
	else:
		var tw := create_tween()
		tw.tween_property(_pivot, "rotation_degrees:z", 0.0, 0.72).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
