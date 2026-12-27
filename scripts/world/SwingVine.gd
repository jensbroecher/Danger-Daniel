class_name SwingVine
extends Node3D

## Pendulum-physics swinging cardboard liana (or gnarled cave root).
## Players can grab mid-air, pump swing left/right with A/D, climb up/down
## with W/S, and launch off with tangential momentum using Jump!

@export var vine_length: float = 5.2
@export var is_cave_root: bool = false
@export var idle_sway_amp: float = 0.12

var angle: float = 0.0
var angular_vel: float = 0.0
var rider: Node3D = null

var _pivot: Node3D
var _sway_time: float = 0.0


func _ready() -> void:
	add_to_group("swing_vines")
	set_meta("fold_role", "ceiling_prop")
	_sway_time = randf() * TAU

	# Ceiling taped mounting tab
	var mount := MeshInstance3D.new()
	var mb := BoxMesh.new()
	mb.size = Vector3(0.62, 0.24, 0.30)
	mount.mesh = mb
	mount.position = Vector3(0.0, 0.04, -0.05)
	mount.material_override = CardboardMaterials.get_cardboard_face_mat(Vector3(0.5, 0.5, 1.0), Color(0.62, 0.45, 0.30))
	add_child(mount)
	add_child(CardboardBuilder.make_tape_patch(Vector3(0.0, 0.12, 0.12), Vector2(0.76, 0.24), -8.0))

	_pivot = Node3D.new()
	_pivot.name = "VinePivot"
	add_child(_pivot)

	# Braided twine / gnarled root rope cylinder
	var rope_col := Color(0.42, 0.30, 0.20) if is_cave_root else Color(0.38, 0.50, 0.26)
	var rope := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.072 if is_cave_root else 0.062
	cyl.bottom_radius = 0.056 if is_cave_root else 0.050
	cyl.height = vine_length
	cyl.radial_segments = 7
	rope.mesh = cyl
	rope.position = Vector3(0.0, -vine_length * 0.5, 0.0)
	rope.material_override = CardboardMaterials.get_solid_paper_mat(rope_col, 0.94)
	rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_pivot.add_child(rope)

	# Paired die-cut green paper leaves along jungle lianas
	if not is_cave_root:
		var leaf_tex := load("res://assets/sprites/prop_vine_leaf.png") as Texture2D
		var y := -0.9
		var idx := 0
		while y > -vine_length + 0.7:
			var leaf := CardboardBuilder.make_standee(leaf_tex, 0.0068, 0.03, Color(0.42, 0.54, 0.32), true)
			leaf.position = Vector3(0.0, y, 0.04 if idx % 2 == 0 else -0.04)
			leaf.rotation_degrees.z = -12.0 if idx % 2 == 0 else 14.0
			_pivot.add_child(leaf)
			y -= 1.05
			idx += 1

	# Cardboard grip knot at the tip
	var knot := MeshInstance3D.new()
	var ks := SphereMesh.new()
	ks.radius = 0.14
	knot.mesh = ks
	knot.position = Vector3(0.0, -vine_length, 0.0)
	knot.material_override = CardboardMaterials.get_cardboard_face_mat(Vector3(0.4, 0.4, 1.0), Color(0.56, 0.42, 0.28))
	_pivot.add_child(knot)


func _physics_process(delta: float) -> void:
	_sway_time += delta
	var grav_accel := -(16.5 / maxf(1.2, vine_length)) * sin(angle)
	angular_vel += grav_accel * delta

	if rider == null:
		# Gentle canopy breeze idle motion
		var breeze := sin(_sway_time * 1.4) * idle_sway_amp * 0.45
		angular_vel += breeze * delta
		angular_vel *= pow(0.985, delta * 60.0)
	else:
		angular_vel *= pow(0.992, delta * 60.0)

	angle = clampf(angle + angular_vel * delta, -1.18, 1.18)
	if absf(angle) >= 1.179 and signf(angular_vel) == signf(angle):
		angular_vel *= -0.35

	_pivot.rotation.z = angle


func apply_pump(input_x: float, delta: float) -> void:
	angular_vel += input_x * (6.2 / maxf(1.2, vine_length)) * delta
	angular_vel = clampf(angular_vel, -3.4, 3.4)


func get_point_at_dist(dist: float) -> Vector3:
	var d := clampf(dist, 0.5, vine_length)
	return Vector3(
		global_position.x + sin(angle) * d,
		global_position.y - cos(angle) * d,
		0.0
	)


func get_tangent_velocity(dist: float) -> Vector3:
	var d := clampf(dist, 0.5, vine_length)
	return Vector3(
		angular_vel * d * cos(angle),
		angular_vel * d * sin(angle),
		0.0
	)


func try_grab(player_pos: Vector3, player_vel: Vector3) -> float:
	if rider != null:
		return -1.0
	var grip_pt := Vector2(player_pos.x, player_pos.y + 1.05)
	var a := Vector2(global_position.x, global_position.y)
	var dir := Vector2(sin(angle), -cos(angle))
	var rel := grip_pt - a
	var proj := rel.dot(dir)
	if proj < 1.0 or proj > vine_length + 0.35:
		return -1.0
	var closest := a + dir * clampf(proj, 1.3, vine_length - 0.3)
	if grip_pt.distance_to(closest) <= 0.98:
		var dist := clampf(proj, 1.3, vine_length - 0.3)
		angular_vel = clampf(angular_vel + (player_vel.x * cos(angle)) / maxf(1.5, dist) * 0.85, -3.2, 3.2)
		return dist
	return -1.0
