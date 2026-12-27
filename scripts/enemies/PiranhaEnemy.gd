class_name PiranhaEnemy
extends EnemyBase

## Jumping cardboard cutout piranha lurking beneath opaque flooded catacomb pools.
## Cycles: SUBMERGED -> WARN (die-cut foam ripple + splash chirp) -> LEAPING (splash plume + arc + apex bite snap) -> SUBMERGED.

enum State { SUBMERGED, WARN, LEAPING }

@export var water_surface_y: float = -1.25
@export var jump_height: float = 4.6
@export var cycle_period: float = 2.8
@export var phase_offset: float = 0.0

var state: State = State.SUBMERGED
var _tex_up: Texture2D
var _tex_bite: Texture2D
var _tex_ripple: Texture2D
var _tex_splash: Texture2D
var _timer: float = 0.0
var _leap_vy: float = 0.0
var _snapped_this_leap: bool = false
var _warn_ripple: Sprite3D
var _splash_fx: Sprite3D
var _splash_tween: Tween
var _gravity: float = 24.0


func _init() -> void:
	max_hp = 1
	move_speed = 0.0
	contact_damage = 1
	drop_coins = 1
	dramatic_fall_on_death = false


func _ready() -> void:
	super._ready()
	_tex_up = load("res://assets/sprites/piranha_up.png") as Texture2D
	_tex_bite = load("res://assets/sprites/piranha_bite.png") as Texture2D
	_tex_ripple = load("res://assets/sprites/fx_water_ripple.png") as Texture2D
	_tex_splash = load("res://assets/sprites/fx_water_splash.png") as Texture2D
	_timer = phase_offset

	# Die-cut hand-inked cardboard foam ripple warning right at water_surface_y
	_warn_ripple = Sprite3D.new()
	_warn_ripple.name = "WarnRipple"
	_warn_ripple.texture = _tex_ripple
	_warn_ripple.pixel_size = 0.0068
	_warn_ripple.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_warn_ripple.alpha_scissor_threshold = 0.35
	_warn_ripple.shaded = true
	_warn_ripple.double_sided = true
	_warn_ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_warn_ripple.visible = false
	_warn_ripple.top_level = true
	add_child(_warn_ripple)

	# Die-cut bursting splash plume on breach and dive re-entry
	_splash_fx = Sprite3D.new()
	_splash_fx.name = "SplashPlume"
	_splash_fx.texture = _tex_splash
	_splash_fx.pixel_size = 0.0072
	_splash_fx.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_splash_fx.alpha_scissor_threshold = 0.35
	_splash_fx.shaded = true
	_splash_fx.double_sided = true
	_splash_fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_splash_fx.visible = false
	_splash_fx.top_level = true
	add_child(_splash_fx)

	_enter_submerged()


func _setup_collision_and_visuals() -> void:
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.15, 0.85, 0.95)
	col.shape = box
	col.position = Vector3(0.0, 0.0, 0.0)
	add_child(col)

	_tex_up = load("res://assets/sprites/piranha_up.png") as Texture2D
	_standee = CardboardBuilder.make_standee(_tex_up, 0.0068, 0.055, Color(0.32, 0.42, 0.46), true)
	_standee.position = Vector3.ZERO
	_visual_pivot.add_child(_standee)
	_front_sprite = _standee.get_node("Front") as Sprite3D
	_back_sprite = _standee.get_node_or_null("Back") as Sprite3D


func _setup_hurtbox() -> void:
	super._setup_hurtbox()
	var hcol := _hurtbox.get_child(0) as CollisionShape3D
	if hcol != null:
		hcol.position = Vector3(0.0, 0.0, 0.0)
		var b := hcol.shape as BoxShape3D
		if b != null:
			b.size = Vector3(1.12, 0.86, 1.35)


func _get_hurt_sfx() -> String:
	return "piranha_die"


func _get_death_sfx() -> String:
	return "piranha_die"


func _get_death_vol_db() -> float:
	return 3.0


func _play_piranha_sfx(sid: String, jitter: float, base_db: float, pitch_base: float = 1.0) -> void:
	var listener: Node3D = null
	if is_inside_tree():
		listener = get_tree().get_first_node_in_group("player") as Node3D
		if listener == null:
			listener = get_viewport().get_camera_3d()
	if listener != null:
		var dx := absf(spawn_origin.x - listener.global_position.x)
		if dx > 16.0:
			return
		var atten := 0.0 if dx <= 8.0 else lerpf(0.0, -5.5, clampf((dx - 8.0) / 8.0, 0.0, 1.0))
		SfxManager.play_sound(sid, jitter, base_db + atten, pitch_base)
	else:
		SfxManager.play_sound(sid, jitter, base_db, pitch_base)


func _trigger_splash(scale_mult: float = 1.0) -> void:
	if _splash_fx == null:
		return
	if _splash_tween != null and _splash_tween.is_valid():
		_splash_tween.kill()
	_splash_fx.global_position = Vector3(spawn_origin.x, water_surface_y + 0.12, 0.74)
	_splash_fx.scale = Vector3(0.45 * scale_mult, 0.25 * scale_mult, 1.0)
	_splash_fx.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_splash_fx.visible = true

	_splash_tween = create_tween()
	_splash_tween.tween_property(
		_splash_fx,
		"scale",
		Vector3(1.08 * scale_mult, 1.15 * scale_mult, 1.0),
		0.14
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_splash_tween.parallel().tween_property(
		_splash_fx,
		"global_position:y",
		water_surface_y + 0.62 * scale_mult,
		0.16
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_splash_tween.tween_property(
		_splash_fx,
		"scale",
		Vector3(1.25 * scale_mult, 0.18 * scale_mult, 1.0),
		0.18
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_splash_tween.parallel().tween_property(
		_splash_fx,
		"global_position:y",
		water_surface_y + 0.08,
		0.18
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_splash_tween.tween_callback(func():
		if is_instance_valid(_splash_fx):
			_splash_fx.visible = false
	)


func _die() -> void:
	if _warn_ripple != null:
		_warn_ripple.visible = false
	super._die()


func _enter_submerged() -> void:
	state = State.SUBMERGED
	global_position = Vector3(spawn_origin.x, water_surface_y - 1.5, 0.0)
	if _visual_pivot != null:
		_visual_pivot.visible = false
		_visual_pivot.rotation = Vector3.ZERO
	if _hurtbox != null:
		_hurtbox.monitoring = false
		_hurtbox.monitorable = false
	collision_layer = 0
	if _warn_ripple != null:
		_warn_ripple.visible = false


func _enter_warn() -> void:
	state = State.WARN
	_timer = 0.0
	if _warn_ripple != null:
		_warn_ripple.global_position = Vector3(spawn_origin.x, water_surface_y + 0.16, 0.68)
		_warn_ripple.scale = Vector3(0.45, 0.55, 1.0)
		_warn_ripple.visible = true
	_play_piranha_sfx("water_splash", 0.08, 1.5, 1.32)


func trigger_leap() -> void:
	if is_dead:
		return
	state = State.LEAPING
	_snapped_this_leap = false
	_leap_vy = sqrt(2.0 * _gravity * maxf(1.2, jump_height))
	global_position = Vector3(spawn_origin.x, water_surface_y - 0.15, 0.0)
	if _front_sprite != null and _tex_up != null:
		_front_sprite.texture = _tex_up
	if _back_sprite != null and _tex_up != null:
		_back_sprite.texture = _tex_up
	if _visual_pivot != null:
		_visual_pivot.visible = true
		_visual_pivot.rotation = Vector3(0.0, 0.0, 1.25)
	if _hurtbox != null:
		_hurtbox.monitoring = true
		_hurtbox.monitorable = true
	collision_layer = ENEMY_LAYER
	if _warn_ripple != null:
		_warn_ripple.visible = false
	_trigger_splash(1.15)
	_play_piranha_sfx("piranha_jump", 0.07, 5.5, 1.0)


func _physics_process(delta: float) -> void:
	if is_dead:
		if _warn_ripple != null:
			_warn_ripple.visible = false
		return

	if state == State.SUBMERGED:
		_timer += delta
		var wait_dur := maxf(0.45, cycle_period - 0.40)
		if _timer >= wait_dur:
			_enter_warn()
	elif state == State.WARN:
		_timer += delta
		if _warn_ripple != null:
			var t := clampf(_timer / 0.40, 0.0, 1.0)
			_warn_ripple.scale = Vector3(0.45 + t * 0.72, 0.55 + sin(t * PI) * 0.65, 1.0)
			_warn_ripple.global_position = Vector3(spawn_origin.x, water_surface_y + 0.14 + sin(t * PI) * 0.18, 0.68)
		if _timer >= 0.40:
			trigger_leap()
	elif state == State.LEAPING:
		_leap_vy -= _gravity * delta
		global_position.y += _leap_vy * delta
		global_position.x = spawn_origin.x
		global_position.z = 0.0

		# Tilt upward on ascent, snap jaws wide at apex, tilt nose-down into dive!
		if _visual_pivot != null:
			var target_rot := clampf(_leap_vy / 11.0, -1.35, 1.35)
			_visual_pivot.rotation.z = lerpf(_visual_pivot.rotation.z, target_rot, minf(1.0, delta * 12.0))

		if not _snapped_this_leap and _leap_vy <= 2.2:
			_snapped_this_leap = true
			if _front_sprite != null and _tex_bite != null:
				_front_sprite.texture = _tex_bite
			if _back_sprite != null and _tex_bite != null:
				_back_sprite.texture = _tex_bite
			_play_piranha_sfx("piranha_bite", 0.06, 4.0, 1.0)

		if global_position.y < water_surface_y - 0.35 and _leap_vy < 0.0:
			_trigger_splash(0.92)
			_play_piranha_sfx("water_splash", 0.06, 3.0, 1.12)
			_timer = 0.0
			_enter_submerged()
