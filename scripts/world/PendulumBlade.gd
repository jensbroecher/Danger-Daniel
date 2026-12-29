class_name PendulumBlade
extends Node3D

## Rhythmic swinging Mesoamerican cardboard crescent axe blade suspended from
## the ceiling by a kraft rod & braided twine. Ducks cleanly underneath or
## sprint past on the upswing!

@export var arm_length: float = 3.45
@export var max_angle_deg: float = 42.0
@export var swing_speed: float = 1.85
@export var phase_offset: float = 0.0
@export var damage: int = 1

var current_angle: float = 0.0

var _time: float = 0.0
var _prev_sin: float = 0.0
var _visual_pivot: Node3D
var _swing_pivot: Node3D
var _blade_standee: Node3D


func _ready() -> void:
	set_meta("fold_role", "ceiling_prop")

	_visual_pivot = Node3D.new()
	_visual_pivot.name = "VisualPivot"
	add_child(_visual_pivot)

	# Ceiling taped cardboard mounting bracket
	var mount := MeshInstance3D.new()
	var mb := BoxMesh.new()
	mb.size = Vector3(0.74, 0.28, 0.36)
	mount.mesh = mb
	mount.position = Vector3(0.0, 0.04, -0.02)
	mount.material_override = CardboardMaterials.get_cardboard_face_mat(Vector3(0.5, 0.5, 1.0), Color(0.58, 0.42, 0.28))
	_visual_pivot.add_child(mount)
	_visual_pivot.add_child(CardboardBuilder.make_tape_patch(Vector3(0.0, 0.10, 0.18), Vector2(0.84, 0.26), -7.0))

	_swing_pivot = Node3D.new()
	_swing_pivot.name = "SwingPivot"
	_visual_pivot.add_child(_swing_pivot)

	# Kraft-cardboard / wooden pendulum rod
	var rod := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.14, arm_length, 0.10)
	rod.mesh = rm
	rod.position = Vector3(0.0, -arm_length * 0.5, -0.02)
	rod.material_override = CardboardMaterials.get_cardboard_face_mat(Vector3(0.4, 1.8, 0.4), Color(0.56, 0.40, 0.26))
	rod.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_swing_pivot.add_child(rod)

	# Twin braided twine support cords flanking the rod
	var rope_mat := CardboardMaterials.get_solid_paper_mat(Color(0.52, 0.39, 0.24), 0.95)
	for rx in [-0.14, 0.14]:
		_swing_pivot.add_child(CardboardBuilder._make_rope_seg(
			Vector3(rx, 0.0, 0.02),
			Vector3(rx * 0.65, -arm_length + 0.32, 0.02),
			rope_mat,
			0.024
		))

	# Hand-inked die-cut cardboard crescent axe blade standee
	var blade_tex := load("res://assets/sprites/trap_pendulum_blade.png") as Texture2D
	_blade_standee = CardboardBuilder.make_standee(blade_tex, 0.0082, 0.075, Color(0.48, 0.36, 0.24), true)
	_blade_standee.name = "BladeStandee"
	_blade_standee.position = Vector3(0.0, -arm_length, 0.04)
	_swing_pivot.add_child(_blade_standee)

	# Matching crescent blade hazard trigger
	var hazard := Area3D.new()
	hazard.name = "HazardArea"
	hazard.collision_layer = CardboardBuilder.HAZARD_LAYER
	hazard.collision_mask = 2 # Player
	hazard.set_meta("damage", damage)
	hazard.set_meta("respawn_at_ledge", true)

	var hcol := CollisionShape3D.new()
	var hbox := BoxShape3D.new()
	hbox.size = Vector3(1.85, 0.82, 1.55)
	hcol.shape = hbox
	hcol.position = Vector3(0.0, -arm_length - 0.12, 0.0)
	hazard.add_child(hcol)
	hazard.body_entered.connect(func(body: Node3D):
		if body.has_method("take_hazard_damage"):
			body.take_hazard_damage(damage, true)
	)
	_swing_pivot.add_child(hazard)

	_prev_sin = sin(phase_offset)
	current_angle = _prev_sin * deg_to_rad(max_angle_deg)
	_swing_pivot.rotation.z = current_angle


func _physics_process(delta: float) -> void:
	_time += delta * swing_speed
	var s := sin(_time + phase_offset)
	current_angle = s * deg_to_rad(max_angle_deg)
	if _swing_pivot != null:
		_swing_pivot.rotation.z = current_angle

	# Subtle proximity-attenuated swoosh whenever the blade whips through bottom dead center
	if (_prev_sin < 0.0 and s >= 0.0) or (_prev_sin > 0.0 and s <= 0.0):
		var player := get_tree().get_first_node_in_group("player") as Node3D if is_inside_tree() else null
		if player != null:
			var dx := absf(global_position.x - player.global_position.x)
			if dx <= 13.0:
				var vol := lerpf(-3.5, -8.5, clampf(dx / 13.0, 0.0, 1.0))
				SfxManager.play_sound("vine_swing", 0.06, vol, 0.92)
	_prev_sin = s
