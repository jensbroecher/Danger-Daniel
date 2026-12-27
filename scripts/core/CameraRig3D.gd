class_name CameraRig3D
extends Node3D

## 2.5D Diorama Perspective Camera Rig.
## Supports both fixed single-screen classic console rooms (with subtle micro-parallax)
## and smooth clamped horizontal/vertical scrolling rooms.

@export var target: Node3D = null
@export var cam_distance_z: float = 14.8
@export var look_offset_y: float = 2.15
@export var pitch_degrees: float = -3.8

var min_x: float = 0.0
var max_x: float = 0.0
var min_y: float = 0.0
var max_y: float = 0.0
var is_scrolling: bool = false

var _camera: Camera3D
var _shake_strength: float = 0.0
var _shake_duration: float = 0.0
var _shake_timer: float = 0.0


func _ready() -> void:
	_camera = Camera3D.new()
	_camera.name = "DioramaCamera"
	_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	_camera.fov = 40.0
	_camera.near = 0.5
	_camera.far = 140.0
	_camera.current = true
	_camera.position = Vector3(0.0, 0.0, cam_distance_z)
	_camera.rotation_degrees = Vector3(pitch_degrees, 0.0, 0.0)
	add_child(_camera)


func configure_bounds(p_min_x: float, p_max_x: float, p_min_y: float = 0.0, p_max_y: float = 0.0) -> void:
	min_x = p_min_x
	max_x = p_max_x
	min_y = p_min_y
	max_y = p_max_y
	is_scrolling = (max_x > min_x) or (max_y > min_y)
	snap_to_target()


func snap_to_target() -> void:
	position = _compute_desired_pos()


func _compute_desired_pos() -> Vector3:
	if target == null:
		return Vector3((min_x + max_x) * 0.5, look_offset_y + (min_y + max_y) * 0.5, 0.0)
	var tp := target.global_position
	var dx: float = 0.0
	var dy: float = 0.0
	if max_x > min_x:
		dx = clampf(tp.x, min_x, max_x)
	else:
		# Subtle micro-parallax inside fixed single-screen diorama rooms!
		dx = min_x + clampf((tp.x - min_x) * 0.032, -0.28, 0.28)
	if max_y > min_y:
		dy = clampf(tp.y + look_offset_y, min_y + look_offset_y, max_y + look_offset_y)
	else:
		dy = min_y + look_offset_y + clampf((tp.y - min_y) * 0.025, -0.18, 0.18)
	return Vector3(dx, dy, 0.0)


func add_shake(strength: float = 0.16, duration: float = 0.14) -> void:
	_shake_strength = maxf(_shake_strength, strength)
	_shake_duration = maxf(0.05, duration)
	_shake_timer = maxf(_shake_timer, duration)


func _process(delta: float) -> void:
	var desired := _compute_desired_pos()
	var smooth: float = 7.5 if is_scrolling else 5.0
	position = position.lerp(desired, minf(1.0, delta * smooth))

	if _camera != null:
		if _shake_timer > 0.0:
			_shake_timer = maxf(0.0, _shake_timer - delta)
			var decay := _shake_timer / maxf(0.01, _shake_duration)
			var mag := _shake_strength * decay
			_camera.position = Vector3(randf_range(-mag, mag), randf_range(-mag, mag), cam_distance_z)
			if _shake_timer <= 0.0:
				_shake_strength = 0.0
		else:
			_camera.position = Vector3(0.0, 0.0, cam_distance_z)
