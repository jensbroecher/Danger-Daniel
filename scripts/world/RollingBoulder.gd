class_name RollingBoulder
extends Node3D

## Giant corrugated-cardboard Aztec Sun Boulder hazard for Temple Escape.
## Drops from the crumbling temple ceiling, barrels rightward along a
## piecewise-linear ground profile, smashes crates/vines in its path,
## shakes the camera, and slams into the temple exit archway!

signal boulder_dropped()
signal boulder_crashed()

enum State {
	WAITING,
	DROPPING,
	ROLLING,
	CRASHED,
}

@export var start_pos: Vector3 = Vector3(-42.5, 5.6, 0.0)
@export var radius: float = 2.25
@export var hit_radius: float = 1.88
@export var base_speed: float = 6.25
@export var min_chase_speed: float = 5.65
@export var max_chase_speed: float = 7.15
@export var stop_x: float = 34.0
@export var drop_delay: float = 0.25

var ground_profile: Array[Vector2] = [
	Vector2(-46.0, 0.0),
	Vector2(56.0, 0.0),
]

var state: State = State.WAITING
var current_speed: float = 0.0

var _spin_pivot: Node3D
var _standee: Node3D
var _hit_area: Area3D
var _wait_timer: float = 0.0
var _drop_vel_y: float = 0.0
var _rumble_sfx_cd: float = 0.0
var _dust_cd: float = 0.0
var _spin_angle: float = 0.0
var _rush_to_crash: bool = false


func _ready() -> void:
	position = start_pos
	_build_visuals()
	_build_hitbox()
	_wait_timer = drop_delay


func _build_visuals() -> void:
	_spin_pivot = Node3D.new()
	_spin_pivot.name = "SpinPivot"
	add_child(_spin_pivot)

	var tex := load("res://assets/sprites/hazard_rolling_boulder.png") as Texture2D
	_standee = CardboardBuilder.make_standee(tex, 0.0096, 0.44, Color(0.50, 0.38, 0.26), true)
	_spin_pivot.add_child(_standee)


func _build_hitbox() -> void:
	_hit_area = Area3D.new()
	_hit_area.name = "BoulderHitArea"
	_hit_area.collision_layer = 8 # Hazards
	_hit_area.collision_mask = 2 | 4 | 16 # Player, Enemies, Crates/Vines
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = hit_radius
	col.shape = sph
	_hit_area.add_child(col)
	_hit_area.body_entered.connect(_on_body_entered)
	add_child(_hit_area)


func start_drop_immediately() -> void:
	if state == State.WAITING:
		state = State.DROPPING
		_drop_vel_y = -2.0
		SfxManager.play_sound("temple_quake", 0.06, -3.0)


func trigger_crash_sprint() -> void:
	## Called once the player clears the temple exit archway so the boulder
	## slams dramatically into the doorway behind them!
	if state == State.CRASHED:
		return
	if state == State.WAITING:
		state = State.ROLLING
		position.y = _sample_ground_y(position.x) + radius
	elif state == State.DROPPING:
		state = State.ROLLING
		position.y = _sample_ground_y(position.x) + radius
	current_speed = maxf(current_speed, 13.5)
	_rush_to_crash = true


func reset_boulder() -> void:
	state = State.WAITING
	_rush_to_crash = false
	current_speed = 0.0
	_drop_vel_y = 0.0
	_wait_timer = drop_delay
	_rumble_sfx_cd = 0.0
	_dust_cd = 0.0
	_spin_angle = 0.0
	position = start_pos
	if _spin_pivot != null:
		_spin_pivot.rotation = Vector3.ZERO
		_spin_pivot.position = Vector3.ZERO


func _sample_ground_y(x: float) -> float:
	if ground_profile.is_empty():
		return 0.0
	if x <= ground_profile[0].x:
		return ground_profile[0].y
	for i in range(ground_profile.size() - 1):
		var a := ground_profile[i]
		var b := ground_profile[i + 1]
		if x <= b.x:
			var span := maxf(0.001, b.x - a.x)
			var t := clampf((x - a.x) / span, 0.0, 1.0)
			return lerpf(a.y, b.y, t)
	return ground_profile[ground_profile.size() - 1].y


func _find_player() -> PlayerAdventurer:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return null
	return players[0] as PlayerAdventurer


func _shake_camera(strength: float, duration: float) -> void:
	var root_node := get_tree().current_scene
	if root_node != null and root_node.has_node("CameraRig"):
		var cam := root_node.get_node("CameraRig")
		if cam != null and cam.has_method("add_shake"):
			cam.call("add_shake", strength, duration)


func _physics_process(delta: float) -> void:
	var player := _find_player()

	match state:
		State.WAITING:
			# Wait until the room finishes folding in & player controls are active
			var room_ready := true
			var parent_room := get_parent()
			if parent_room is RoomBase and (parent_room as RoomBase).is_folding_in:
				room_ready = false
			if player != null and not player.controls_enabled:
				room_ready = false

			# Subtle menacing ceiling tremble while poised
			if _spin_pivot != null:
				_spin_pivot.position = Vector3(randf_range(-0.04, 0.04), randf_range(-0.03, 0.03), 0.0)

			if room_ready:
				_wait_timer -= delta
				if _wait_timer <= 0.0:
					start_drop_immediately()

		State.DROPPING:
			_drop_vel_y -= 34.0 * delta
			position.y += _drop_vel_y * delta
			var floor_y := _sample_ground_y(position.x) + radius
			if position.y <= floor_y:
				position.y = floor_y
				state = State.ROLLING
				current_speed = base_speed * 0.85
				if _spin_pivot != null:
					_spin_pivot.position = Vector3.ZERO
				SfxManager.play_sound("boulder_crash", 0.05, -2.0)
				_shake_camera(0.32, 0.35)
				_spawn_debris_burst(Vector3(position.x, floor_y - radius + 0.25, 0.25), 8, 1.0)
				boulder_dropped.emit()

		State.ROLLING:
			var target_speed := base_speed
			if _rush_to_crash:
				target_speed = 15.5
			elif player != null and not player.is_dead and not player.is_hazard_resetting:
				var gap := player.global_position.x - global_position.x
				# Downhill boost when rolling on slopes
				var y_here := _sample_ground_y(position.x)
				var y_ahead := _sample_ground_y(position.x + 1.0)
				var slope_bonus := clampf((y_here - y_ahead) * 2.2, 0.0, 0.95)
				if gap > 10.5:
					target_speed = max_chase_speed + slope_bonus
				elif gap < 5.0:
					target_speed = min_chase_speed + slope_bonus * 0.45
				else:
					target_speed = base_speed + slope_bonus * 0.75

			current_speed = move_toward(current_speed, target_speed, delta * (24.0 if _rush_to_crash else 5.5))
			position.x += current_speed * delta
			var ground_y := _sample_ground_y(position.x)
			var bounce := absf(sin(_spin_angle * 4.0)) * 0.075
			position.y = ground_y + radius + bounce
			position.z = 0.0

			# Roll clockwise (-Z) proportional to arc distance traveled
			_spin_angle += (current_speed / maxf(0.5, radius)) * delta
			if _spin_pivot != null:
				_spin_pivot.rotation.z = -_spin_angle

			# Proximity-scaled rumble SFX & camera tremble
			var dist_to_player := absf(player.global_position.x - global_position.x) if player != null else 8.0
			var proximity := clampf(1.0 - dist_to_player / 18.0, 0.15, 1.0)
			if not _rush_to_crash:
				_shake_camera(0.055 * proximity, 0.08)

			_rumble_sfx_cd -= delta
			if _rumble_sfx_cd <= 0.0:
				_rumble_sfx_cd = 0.56
				SfxManager.play_sound("boulder_rumble", 0.08, lerpf(-13.0, -3.5, proximity))

			_dust_cd -= delta
			if _dust_cd <= 0.0:
				_dust_cd = 0.11
				_spawn_dust_puff(Vector3(position.x - radius * 0.45, ground_y + 0.28, 0.30))

			# Check if boulder reaches the temple exit archway!
			if position.x >= stop_x:
				_crash_into_archway()

		State.CRASHED:
			pass


func _crash_into_archway() -> void:
	state = State.CRASHED
	position.x = stop_x
	position.y = _sample_ground_y(stop_x) + radius
	current_speed = 0.0
	SfxManager.play_sound("boulder_crash", 0.04, 0.0)
	_shake_camera(0.42, 0.48)
	_spawn_debris_burst(Vector3(position.x + radius * 0.75, position.y, 0.45), 14, 1.35)

	# Heavy cardboard recoil settle into the doorway
	if _spin_pivot != null:
		var tw := create_tween()
		tw.tween_property(_spin_pivot, "position:x", -0.35, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_spin_pivot, "position:x", 0.0, 0.18).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

	boulder_crashed.emit()


func _on_body_entered(body: Node3D) -> void:
	if state != State.ROLLING and state != State.DROPPING:
		return
	if body is PlayerAdventurer:
		if _rush_to_crash:
			return
		var player := body as PlayerAdventurer
		if not player.is_dead and not player.is_hazard_resetting:
			player.take_hazard_damage(1, true)
	elif body.has_method("on_machete_hit"):
		# Smash right through crates and vine barriers in its path!
		body.call("on_machete_hit", 1.0)
	elif body is EnemyBase:
		(body as EnemyBase).take_damage(99, 1.0, null)


func _spawn_dust_puff(pos: Vector3) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var puff := MeshInstance3D.new()
	var q := QuadMesh.new()
	var sz := randf_range(0.35, 0.65)
	q.size = Vector2(sz, sz)
	puff.mesh = q
	puff.material_override = CardboardMaterials.get_solid_paper_mat(Color(0.76, 0.66, 0.52), 0.95)
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(puff)
	puff.global_position = pos + Vector3(randf_range(-0.3, 0.3), randf_range(0.0, 0.3), 0.0)
	var tw := puff.create_tween()
	tw.set_parallel(true)
	tw.tween_property(puff, "global_position", puff.global_position + Vector3(randf_range(-1.1, -0.3), randf_range(0.5, 1.3), randf_range(0.1, 0.4)), 0.38)
	tw.tween_property(puff, "rotation_degrees:z", randf_range(-120.0, 120.0), 0.38)
	tw.tween_property(puff, "scale", Vector3.ZERO, 0.22).set_delay(0.18)
	tw.chain().tween_callback(puff.queue_free)


func _spawn_debris_burst(origin: Vector3, count: int, force_mult: float) -> void:
	var parent := get_parent()
	if parent == null:
		return
	for i in range(count):
		var chunk := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(randf_range(0.28, 0.56), randf_range(0.24, 0.48))
		chunk.mesh = q
		var col := Color(0.58, 0.46, 0.34) if i % 2 == 0 else Color(0.78, 0.64, 0.46)
		chunk.material_override = CardboardMaterials.get_solid_paper_mat(col, 0.92)
		chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(chunk)
		chunk.global_position = origin + Vector3(randf_range(-0.5, 0.5), randf_range(-0.5, 0.6), 0.0)
		var dest := chunk.global_position + Vector3(
			randf_range(-1.4, 3.2) * force_mult,
			randf_range(-0.6, 2.6) * force_mult,
			randf_range(0.15, 1.1)
		)
		var tw := chunk.create_tween()
		tw.set_parallel(true)
		tw.tween_property(chunk, "global_position", dest, 0.52).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(chunk, "rotation_degrees", Vector3(0.0, randf_range(-160.0, 160.0), randf_range(-260.0, 260.0)), 0.52)
		tw.tween_property(chunk, "scale", Vector3.ZERO, 0.20).set_delay(0.32)
		tw.chain().tween_callback(chunk.queue_free)
