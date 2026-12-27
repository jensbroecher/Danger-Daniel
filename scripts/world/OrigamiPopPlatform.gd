class_name OrigamiPopPlatform
extends StaticBody3D

## Golden-trimmed cardboard pop-up bridge/step that starts folded flat with zero
## collision until a linked SunPrismSwitch is charged by Daniel's flashlight!

@export var platform_size: Vector3 = Vector3(3.6, 0.42, 2.0)
@export var is_dark: bool = false
@export var unfold_delay: float = 0.0

var is_unfolded: bool = false

var _pivot: Node3D
var _crease_hint: MeshInstance3D
var _col: CollisionShape3D


func _ready() -> void:
	# Intentionally omit fold_role meta so RoomBase.prepare_folded_state leaves it folded flat!
	collision_layer = 0
	collision_mask = 0

	_col = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(platform_size.x, platform_size.y, maxf(platform_size.z, 1.6))
	_col.shape = box
	_col.disabled = true
	add_child(_col)

	var half_h := platform_size.y * 0.5
	var half_z := platform_size.z * 0.5

	_pivot = Node3D.new()
	_pivot.name = "VisualPivot"
	var pivot_off := Vector3(0.0, half_h, half_z)
	_pivot.position = -pivot_off
	add_child(_pivot)

	# Golden-trimmed kraft cardboard deck slab
	var deck_mi := MeshInstance3D.new()
	var deck_mesh := BoxMesh.new()
	deck_mesh.size = platform_size
	deck_mi.mesh = deck_mesh
	deck_mi.position = pivot_off
	var deck_tint := Color(0.84, 0.70, 0.42) if is_dark else Color(1.0, 0.88, 0.58)
	deck_mi.material_override = CardboardMaterials.get_cardboard_face_mat(Vector3(maxf(1.0, platform_size.x * 0.38), 1.0, 1.0), deck_tint)
	deck_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_pivot.add_child(deck_mi)

	# Exposed corrugated edge strip along front rim
	var edge_mi := MeshInstance3D.new()
	var edge_quad := QuadMesh.new()
	edge_quad.size = Vector2(platform_size.x, platform_size.y)
	edge_mi.mesh = edge_quad
	edge_mi.position = Vector3(0.0, 0.0, half_z + 0.032) + pivot_off
	edge_mi.material_override = CardboardMaterials.get_cardboard_edge_mat(platform_size.x, Color(0.95, 0.82, 0.52))
	edge_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pivot.add_child(edge_mi)

	# Thin golden paper accent strip along lower front edge
	var trim_mi := MeshInstance3D.new()
	var trim_quad := QuadMesh.new()
	trim_quad.size = Vector2(platform_size.x + 0.06, 0.09)
	trim_mi.mesh = trim_quad
	trim_mi.position = Vector3(0.0, -half_h + 0.06, half_z + 0.048) + pivot_off
	trim_mi.material_override = CardboardMaterials.get_solid_paper_mat(Color(0.98, 0.78, 0.24), 0.48, Color(0.95, 0.72, 0.18), 0.55)
	trim_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pivot.add_child(trim_mi)

	# Start folded flat inside the back crease
	_pivot.rotation.x = deg_to_rad(-88.0)
	_pivot.scale = Vector3(1.0, 0.04, 1.0)

	# Subtle translucent golden-amber crease preview marking where it will pop up
	_crease_hint = MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(platform_size.x, 0.14)
	_crease_hint.mesh = hq
	_crease_hint.position = Vector3(0.0, -half_h + 0.07, 0.0)
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(1.0, 0.82, 0.30, 0.42)
	hmat.emission_enabled = true
	hmat.emission = Color(1.0, 0.78, 0.24)
	hmat.emission_energy_multiplier = 0.85
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_crease_hint.material_override = hmat
	_crease_hint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_crease_hint)


func unfold(instant: bool = false) -> void:
	if is_unfolded:
		return
	is_unfolded = true
	collision_layer = CardboardBuilder.WORLD_LAYER
	if _col != null:
		_col.disabled = false
	if _crease_hint != null:
		_crease_hint.visible = false

	if instant:
		if _pivot != null:
			_pivot.rotation.x = 0.0
			_pivot.scale = Vector3.ONE
		return

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_callback(func(): SfxManager.play_sound("paper_fold", 0.06, -4.5)).set_delay(unfold_delay)
	tw.tween_property(_pivot, "rotation:x", 0.0, 0.56).set_delay(unfold_delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_pivot, "scale", Vector3.ONE, 0.56).set_delay(unfold_delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): SfxManager.play_sound("cardboard_pop", 0.07, -4.0)).set_delay(unfold_delay + 0.36)
