class_name SunPrismSwitch
extends StaticBody3D

## Ancient Mayan solar prism energized by Daniel's flashlight beam.
## When charged, fires a golden sunbeam to the Sun Vault Seal and unfolds
## linked OrigamiPopPlatform bridges & stairs!

signal prism_charged(prism: SunPrismSwitch)

@export var charge_duration: float = 0.55
@export var beam_target: Vector3 = Vector3(0.0, 8.0, 0.0)

var linked_platforms: Array[OrigamiPopPlatform] = []
var charge: float = 0.0
var is_charged: bool = false

var _lit_this_frame: bool = false
var _crystal_pivot: Node3D
var _crystal_mat: StandardMaterial3D
var _light: OmniLight3D
var _bob_time: float = 0.0
var _pulse_boost: float = 0.0


func _ready() -> void:
	add_to_group("light_receptors")
	set_meta("fold_role", "floor_prop")
	collision_layer = CardboardBuilder.INTERACTABLE_LAYER
	collision_mask = 0

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.9, 1.5, 0.9)
	col.shape = box
	col.position = Vector3(0.0, 0.75, 0.0)
	add_child(col)

	# Carved dark cardboard Mayan sun pedestal
	var ped := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.86, 0.82, 0.82)
	ped.mesh = pm
	ped.position = Vector3(0.0, 0.41, 0.0)
	ped.material_override = CardboardMaterials.get_temple_frieze_mat(Vector3(0.6, 0.6, 0.6), true)
	ped.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(ped)

	var cap := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.02, 0.14, 0.98)
	cap.mesh = cm
	cap.position = Vector3(0.0, 0.86, 0.0)
	cap.material_override = CardboardMaterials.get_cardboard_face_mat(Vector3(0.5, 0.5, 0.5), Color(0.92, 0.76, 0.44))
	add_child(cap)

	# Faceted golden crystal diamond (unique material per instance for smooth glow ramp!)
	_crystal_pivot = Node3D.new()
	_crystal_pivot.position = Vector3(0.0, 1.32, 0.0)
	add_child(_crystal_pivot)

	_crystal_mat = StandardMaterial3D.new()
	_crystal_mat.albedo_color = Color(0.98, 0.80, 0.28)
	_crystal_mat.roughness = 0.28
	_crystal_mat.metallic = 0.22
	_crystal_mat.emission_enabled = true
	_crystal_mat.emission = Color(1.0, 0.78, 0.22)
	_crystal_mat.emission_energy_multiplier = 0.25

	var upper := MeshInstance3D.new()
	var up_m := PrismMesh.new()
	up_m.size = Vector3(0.52, 0.48, 0.46)
	upper.mesh = up_m
	upper.position = Vector3(0.0, 0.24, 0.0)
	upper.material_override = _crystal_mat
	upper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_crystal_pivot.add_child(upper)

	var lower := MeshInstance3D.new()
	var lo_m := PrismMesh.new()
	lo_m.size = Vector3(0.52, 0.48, 0.46)
	lower.mesh = lo_m
	lower.position = Vector3(0.0, -0.24, 0.0)
	lower.rotation_degrees = Vector3(0.0, 0.0, 180.0)
	lower.material_override = _crystal_mat
	lower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_crystal_pivot.add_child(lower)

	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.84, 0.36)
	_light.light_energy = 0.4
	_light.omni_range = 6.5
	_light.position = Vector3(0.0, 1.32, 0.35)
	add_child(_light)

	_bob_time = randf() * TAU


func on_illuminated(delta: float) -> void:
	if is_charged:
		return
	_lit_this_frame = true
	charge = minf(1.0, charge + delta / maxf(0.1, charge_duration))
	_update_visual_state()
	if charge >= 1.0:
		complete_charge()


func on_bolt_hit(_bolt: Node3D, _hit_pos: Vector3) -> String:
	SfxManager.play_sound("switch_hit", 0.08, -6.5, 1.25)
	_pulse_boost = 0.55
	return "stick"


func _physics_process(delta: float) -> void:
	_bob_time += delta
	if _pulse_boost > 0.0:
		_pulse_boost = maxf(0.0, _pulse_boost - delta * 2.2)

	if not is_charged and not _lit_this_frame and charge > 0.0:
		charge = maxf(0.0, charge - delta * 0.35)
	_lit_this_frame = false

	if _crystal_pivot != null:
		var spin_speed := 1.2 + charge * 4.5 + (2.0 if is_charged else 0.0)
		_crystal_pivot.rotation.y += delta * spin_speed
		_crystal_pivot.position.y = 1.32 + sin(_bob_time * 3.0) * 0.08
		var s := 1.0 + charge * 0.22 + _pulse_boost * 0.18 + (sin(_bob_time * 5.0) * 0.05 if is_charged else 0.0)
		_crystal_pivot.scale = Vector3.ONE * s

	_update_visual_state()


func _update_visual_state() -> void:
	var c := 1.0 if is_charged else charge
	if _crystal_mat != null:
		_crystal_mat.emission_energy_multiplier = lerpf(0.25, 3.2, c) + _pulse_boost * 1.4
	if _light != null:
		_light.light_energy = lerpf(0.4, 4.2, c) + _pulse_boost * 1.2


func complete_charge() -> void:
	if is_charged:
		return
	is_charged = true
	charge = 1.0
	_update_visual_state()

	SfxManager.play_sound("switch_hit", 0.04, -2.0)
	SfxManager.play_sound("coin", 0.04, -4.0)

	# Radiant golden sunbeam linking the charged prism up to the Sun Vault Seal
	var beam_mat := StandardMaterial3D.new()
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.albedo_color = Color(1.0, 0.88, 0.38, 0.86)
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var beam_mi := CardboardBuilder._make_rope_seg(
		Vector3(0.0, 1.32, -0.05),
		to_local(beam_target),
		beam_mat,
		0.075
	)
	beam_mi.name = "SunBeam"
	beam_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam_mi)

	for p in linked_platforms:
		if is_instance_valid(p):
			p.unfold(false)

	prism_charged.emit(self)
