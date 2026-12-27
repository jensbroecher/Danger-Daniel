class_name PulleyPlatform
extends AnimatableBody3D

## Ceiling-mounted cardboard pulley elevator platform suspended by twine ropes.
## Moves smoothly vertically using sync_to_physics = true so the player rides stably.

@export var platform_width: float = 2.8
@export var travel_height: float = 3.0
@export var cycle_speed: float = 1.05
@export var anchor_height_above_base: float = 5.4

var _base_y: float = 0.0
var _phase: float = 0.0
var _wheel: Node3D
var _rope_left: MeshInstance3D
var _rope_right: MeshInstance3D


func _ready() -> void:
	collision_layer = 1 # World
	collision_mask = 0
	sync_to_physics = true
	_base_y = position.y

	# Collision slab
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(platform_width, 0.30, 1.65)
	col.shape = box
	add_child(col)

	# Kraft deck & exposed corrugated edge
	var deck := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(platform_width, 0.30, 1.48)
	deck.mesh = dm
	deck.material_override = CardboardMaterials.get_cardboard_face_mat(Vector3(1.2, 0.8, 1.0), Color(0.88, 0.76, 0.62))
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(deck)

	var edge := MeshInstance3D.new()
	var eq := QuadMesh.new()
	eq.size = Vector2(platform_width, 0.30)
	edge.mesh = eq
	edge.position = Vector3(0.0, 0.0, 0.748)
	edge.material_override = CardboardMaterials.get_cardboard_edge_mat(platform_width)
	add_child(edge)

	# Small side wooden rails
	for sx in [-platform_width * 0.45, platform_width * 0.45]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.14, 0.65, 0.14)
		post.mesh = pm
		post.position = Vector3(sx, 0.32, 0.56)
		post.material_override = CardboardMaterials.get_cardboard_face_mat(Vector3(0.5, 0.8, 1.0), Color(0.65, 0.48, 0.32))
		add_child(post)

	# Twin ropes connecting up to fixed pulley wheel (re-scaled dynamically)
	var rope_mat := CardboardMaterials.get_solid_paper_mat(Color(0.58, 0.44, 0.28), 0.96)
	_rope_left = _make_rope(rope_mat)
	_rope_right = _make_rope(rope_mat)
	add_child(_rope_left)
	add_child(_rope_right)

	# Pulley wheel mounted stationary at ceiling height above base
	var wheel_tex := load("res://assets/sprites/prop_pulley_wheel.png") as Texture2D
	_wheel = CardboardBuilder.make_standee(wheel_tex, 0.0080, 0.08, Color(0.50, 0.38, 0.26), true)
	add_child(_wheel)

	_update_visuals(0.0)


func _make_rope(mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.032
	cyl.bottom_radius = 0.032
	cyl.height = 1.0
	cyl.radial_segments = 6
	mi.mesh = cyl
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _physics_process(delta: float) -> void:
	_phase += delta * cycle_speed
	var offset_y: float = (sin(_phase) * 0.5 + 0.5) * travel_height
	position.y = _base_y + offset_y
	_update_visuals(offset_y)


func _update_visuals(offset_y: float) -> void:
	var rel_anchor_y: float = anchor_height_above_base - offset_y
	_wheel.position = Vector3(0.0, rel_anchor_y, 0.0)
	_wheel.rotation.z = offset_y * 1.45

	var rope_len: float = maxf(0.4, rel_anchor_y - 0.15)
	for pair in [[_rope_left, -platform_width * 0.42], [_rope_right, platform_width * 0.42]]:
		var rope: MeshInstance3D = pair[0]
		var sx: float = pair[1]
		rope.scale = Vector3(1.0, rope_len, 1.0)
		rope.position = Vector3(sx * 0.52, rope_len * 0.5 + 0.15, 0.0)
		rope.rotation.z = atan2(sx * 0.90, rope_len)
