class_name SeesawBridge
extends Node3D

## Tilting cardboard seesaw bridge balanced on a carved Mesoamerican fulcrum pin.
## Smoothly tilts toward whichever side Danger Daniel stands on and springs back
## level once he hops off!

@export var plank_length: float = 6.6
@export var max_tilt_deg: float = 15.0
@export var tilt_speed: float = 4.2
@export var return_speed: float = 2.6

var current_tilt_rad: float = 0.0

var _plank_body: AnimatableBody3D
var _rider: PlayerAdventurer = null
var _creak_cd: float = 0.0


func _ready() -> void:
	# Stationary carved fulcrum pedestal standee behind the plank (foldable prop visual only)
	var fulcrum_holder := Node3D.new()
	fulcrum_holder.name = "FulcrumVisual"
	fulcrum_holder.set_meta("fold_role", "floor_prop")
	add_child(fulcrum_holder)

	var fulcrum_tex := load("res://assets/sprites/prop_fulcrum_pin.png") as Texture2D
	var fulcrum := CardboardBuilder.make_standee(fulcrum_tex, 0.0082, 0.08, Color(0.52, 0.38, 0.25), true)
	fulcrum.position = Vector3(0.0, -0.58, -0.10)
	fulcrum_holder.add_child(fulcrum)

	# Tilting physics deck plank (sync_to_physics keeps PlayerAdventurer firmly grounded!)
	_plank_body = AnimatableBody3D.new()
	_plank_body.name = "SeesawPlank"
	_plank_body.collision_layer = CardboardBuilder.WORLD_LAYER
	_plank_body.collision_mask = 0
	_plank_body.sync_to_physics = true
	add_child(_plank_body)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(plank_length, 0.34, 1.75)
	col.shape = box
	_plank_body.add_child(col)

	# Corrugated kraft cardboard deck slab
	var deck := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(plank_length, 0.34, 1.52)
	deck.mesh = dm
	deck.material_override = CardboardMaterials.get_cardboard_face_mat(Vector3(maxf(1.0, plank_length * 0.38), 1.0, 1.0), Color(0.96, 0.86, 0.68))
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_plank_body.add_child(deck)

	# Exposed sinusoidal corrugated flute strip along front rim
	var edge := MeshInstance3D.new()
	var eq := QuadMesh.new()
	eq.size = Vector2(plank_length, 0.34)
	edge.mesh = eq
	edge.position = Vector3(0.0, 0.0, 0.788)
	edge.material_override = CardboardMaterials.get_cardboard_edge_mat(plank_length)
	edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_plank_body.add_child(edge)

	# Angled masking tape patches near both ends
	var tx := plank_length * 0.38
	_plank_body.add_child(CardboardBuilder.make_tape_patch(Vector3(-tx, 0.0, 0.805), Vector2(0.76, 0.24), -14.0))
	_plank_body.add_child(CardboardBuilder.make_tape_patch(Vector3(tx, 0.0, 0.805), Vector2(0.74, 0.22), 12.0))

	# Brass paper-fastener brad pin cap right at the center pivot
	var pin := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.16
	cyl.bottom_radius = 0.16
	cyl.height = 0.08
	cyl.radial_segments = 16
	pin.mesh = cyl
	pin.position = Vector3(0.0, 0.0, 0.80)
	pin.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	pin.material_override = CardboardMaterials.get_solid_paper_mat(Color(0.88, 0.70, 0.30), 0.42)
	pin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_plank_body.add_child(pin)

	# Rider sensor Area3D riding along with the plank
	var sensor := Area3D.new()
	sensor.name = "RiderSensor"
	sensor.collision_layer = 0
	sensor.collision_mask = 2 # Player
	var scol := CollisionShape3D.new()
	var sbox := BoxShape3D.new()
	sbox.size = Vector3(plank_length + 0.2, 1.6, 1.8)
	scol.shape = sbox
	scol.position = Vector3(0.0, 0.85, 0.0)
	sensor.add_child(scol)
	sensor.body_entered.connect(_on_body_entered)
	sensor.body_exited.connect(_on_body_exited)
	_plank_body.add_child(sensor)


func _on_body_entered(body: Node3D) -> void:
	if body is PlayerAdventurer:
		_rider = body as PlayerAdventurer


func _on_body_exited(body: Node3D) -> void:
	if body == _rider:
		_rider = null


func _physics_process(delta: float) -> void:
	if _creak_cd > 0.0:
		_creak_cd = maxf(0.0, _creak_cd - delta)

	var prev_sign := signf(current_tilt_rad)
	var half_len := maxf(0.5, plank_length * 0.5)
	var target_rad := 0.0

	if is_instance_valid(_rider):
		var dy := _rider.global_position.y - global_position.y
		if _rider.is_on_floor() or (dy > -0.6 and dy < 1.2):
			var rel_x := clampf(_rider.global_position.x - global_position.x, -half_len, half_len)
			# Right-hand rule around +Z: standing on +X tips right side DOWN (rotation.z < 0)
			target_rad = -(rel_x / half_len) * deg_to_rad(max_tilt_deg)
		current_tilt_rad = lerpf(current_tilt_rad, target_rad, minf(1.0, delta * tilt_speed))
		if _creak_cd <= 0.0 and absf(current_tilt_rad) > 0.06 and prev_sign != 0.0 and signf(current_tilt_rad) != prev_sign:
			SfxManager.play_sound("paper_fold", 0.08, -7.5, 0.92)
			_creak_cd = 0.7
	else:
		_rider = null
		current_tilt_rad = lerpf(current_tilt_rad, 0.0, minf(1.0, delta * return_speed))

	if _plank_body != null:
		_plank_body.rotation.z = current_tilt_rad
