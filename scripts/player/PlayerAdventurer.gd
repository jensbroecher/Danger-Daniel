class_name PlayerAdventurer
extends CharacterBody3D

## 2.5D Cardboard Cutout Adventurer controller locked to Z = 0.
## Equipped with a Machete, Crossbow (limited recoverable bolts), and Flashlight.

signal hp_changed(hp: int, max_hp: int)
signal bolts_changed(bolts: int, max_bolts: int)
signal coins_changed(coins: int)
signal flashlight_changed(is_on: bool)
signal empty_quiver_triggered()
signal player_died()
signal idol_collected()

const MOVE_SPEED := 7.4
const CRAWL_SPEED := 3.4
const GROUND_ACCEL := 52.0
const GROUND_DECEL := 58.0
const AIR_ACCEL := 38.0
const JUMP_VELOCITY := 12.8
const GRAVITY_UP := 27.0
const GRAVITY_DOWN := 35.0
const COYOTE_TIME := 0.12
const JUMP_BUFFER := 0.12

const STAND_CAPSULE_HEIGHT := 1.48
const STAND_CAPSULE_RADIUS := 0.36
const STAND_CAPSULE_Y := 0.78
const CROUCH_CAPSULE_HEIGHT := 0.76
const CROUCH_CAPSULE_RADIUS := 0.34
const CROUCH_CAPSULE_Y := 0.40

const SLASH_COOLDOWN := 0.30
const SLASH_ACTIVE_TIME := 0.18
const SHOOT_COOLDOWN := 0.28

const PLAYER_LAYER := 2
const WORLD_LAYER := 1
const ENEMY_LAYER := 4
const INTERACTABLE_LAYER := 16

@export var max_hp: int = 5
@export var max_bolts: int = 5

var hp: int = 5
var bolts: int = 5
var coins: int = 0
var has_idol: bool = false
var flashlight_on: bool = false
var facing_dir: int = 1
var controls_enabled: bool = true
var is_crouching: bool = false
var is_sliding: bool = false
var is_in_door_anim: bool = false
var is_hazard_resetting: bool = false
var is_dead: bool = false
var kill_y: float = -12.0
var attached_vine: SwingVine = null
var riding_raft: Node3D = null

var _in_slide_zone_count: int = 0
var _slide_sfx_cd: float = 0.0
var _slide_chip_cd: float = 0.0

var last_safe_position: Vector3 = Vector3.ZERO
var room_spawn_position: Vector3 = Vector3.ZERO
var projectiles_root: Node3D = null

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _was_on_floor: bool = false
var _invuln_timer: float = 0.0
var _slash_cooldown: float = 0.0
var _slash_active: float = 0.0
var _slash_combo_step: int = 0
var _slash_combo_timer: float = 0.0
var _slash_is_up: bool = false
var _hitstop_timer: float = 0.0
var _vine_grab_dist: float = 3.0
var _vine_regrab_timer: float = 0.0
var _vine_swing_sfx_cd: float = 0.0
var _shoot_cooldown: float = 0.0
var _shoot_pose_timer: float = 0.0
var _run_anim_time: float = 0.0
var _step_sound_timer: float = 0.0
var _slashed_this_swing: Dictionary = {}
var _use_mouse_aim: bool = false
var _aim_world_dir: Vector3 = Vector3.RIGHT
var _flip_tween: Tween
var _ko_tween: Tween
var _ko_stars: Node3D = null

var is_thought_visible: bool = false
var active_thought_template: String = ""
var _thought_root: Node3D
var _thought_bg: Sprite3D
var _thought_label: Label3D
var _thought_tween: Tween

var _visual_pivot: Node3D
var _body_standee: Node3D
var _body_front: Sprite3D
var _body_back: Sprite3D
var _machete_node: Node3D
var _slash_arc_node: Sprite3D
var _crossbow_node: Node3D
var _flashlight_pivot: Node3D
var _flashlight_sprite: Node3D
var _spot_light: SpotLight3D
var _light_cone: MeshInstance3D
var _machete_area: Area3D
var _machete_col: CollisionShape3D
var _col_shape: CollisionShape3D
var _capsule: CapsuleShape3D
var _crawl_anim_time: float = 0.0

var _tex_idle: Texture2D
var _tex_run_1: Texture2D
var _tex_run_2: Texture2D
var _tex_jump: Texture2D
var _tex_slash: Texture2D
var _tex_shoot: Texture2D
var _tex_crouch: Texture2D
var _tex_crawl_1: Texture2D
var _tex_crawl_2: Texture2D
var _tex_ko: Texture2D
var _tex_vine_hang: Texture2D
var _tex_slide: Texture2D


func _ready() -> void:
	add_to_group("player")
	add_to_group("input_prompt_listeners")
	collision_layer = PLAYER_LAYER
	collision_mask = WORLD_LAYER | INTERACTABLE_LAYER
	axis_lock_linear_z = true
	floor_snap_length = 0.25

	_col_shape = CollisionShape3D.new()
	_capsule = CapsuleShape3D.new()
	_capsule.radius = STAND_CAPSULE_RADIUS
	_capsule.height = STAND_CAPSULE_HEIGHT
	_col_shape.shape = _capsule
	_col_shape.position = Vector3(0.0, STAND_CAPSULE_Y, 0.0)
	add_child(_col_shape)

	_load_textures()
	_build_visuals()
	_build_machete_hitbox()
	_build_flashlight()
	_build_thought_bubble()
	_emit_all_stats()


func _load_textures() -> void:
	_tex_idle = load("res://assets/sprites/player_idle.png") as Texture2D
	_tex_run_1 = load("res://assets/sprites/player_run_1.png") as Texture2D
	_tex_run_2 = load("res://assets/sprites/player_run_2.png") as Texture2D
	_tex_jump = load("res://assets/sprites/player_jump.png") as Texture2D
	_tex_slash = load("res://assets/sprites/player_slash.png") as Texture2D
	_tex_shoot = load("res://assets/sprites/player_shoot.png") as Texture2D
	_tex_crouch = load("res://assets/sprites/player_crouch.png") as Texture2D
	_tex_crawl_1 = load("res://assets/sprites/player_crawl_1.png") as Texture2D
	_tex_crawl_2 = load("res://assets/sprites/player_crawl_2.png") as Texture2D
	_tex_ko = load("res://assets/sprites/player_ko.png") as Texture2D
	_tex_vine_hang = load("res://assets/sprites/player_vine_hang.png") as Texture2D
	_tex_slide = load("res://assets/sprites/player_slide.png") as Texture2D


func _build_visuals() -> void:
	_visual_pivot = Node3D.new()
	_visual_pivot.name = "VisualPivot"
	add_child(_visual_pivot)

	_body_standee = CardboardBuilder.make_standee(_tex_idle, 0.0080, 0.065, Color(0.66, 0.52, 0.36), true)
	_body_standee.position = Vector3(0.0, 0.94, 0.0)
	_visual_pivot.add_child(_body_standee)
	_body_front = _body_standee.get_node("Front") as Sprite3D
	_body_back = _body_standee.get_node_or_null("Back") as Sprite3D

	# Machete held in front hand during slash
	var machete_tex := load("res://assets/sprites/weapon_machete.png") as Texture2D
	_machete_node = CardboardBuilder.make_standee(machete_tex, 0.0062, 0.03, Color(0.55, 0.45, 0.35), false)
	_machete_node.position = Vector3(0.68, 0.88, 0.10)
	_machete_node.visible = false
	_visual_pivot.add_child(_machete_node)

	# Torn-paper slash swoosh VFX
	_slash_arc_node = Sprite3D.new()
	_slash_arc_node.texture = load("res://assets/sprites/vfx_slash_arc.png") as Texture2D
	_slash_arc_node.pixel_size = 0.0088
	_slash_arc_node.position = Vector3(0.95, 0.90, 0.14)
	_slash_arc_node.shaded = false
	_slash_arc_node.double_sided = true
	_slash_arc_node.visible = false
	_visual_pivot.add_child(_slash_arc_node)

	# Cardboard crossbow held during shot
	var xbow_tex := load("res://assets/sprites/weapon_crossbow.png") as Texture2D
	_crossbow_node = CardboardBuilder.make_standee(xbow_tex, 0.0060, 0.03, Color(0.55, 0.45, 0.35), false)
	_crossbow_node.position = Vector3(0.56, 0.92, 0.12)
	_crossbow_node.visible = false
	_visual_pivot.add_child(_crossbow_node)


func _build_machete_hitbox() -> void:
	_machete_area = Area3D.new()
	_machete_area.name = "MacheteHitbox"
	_machete_area.collision_layer = 0
	_machete_area.collision_mask = ENEMY_LAYER | INTERACTABLE_LAYER
	_machete_area.monitoring = false

	_machete_col = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.55, 1.40, 1.60)
	_machete_col.shape = box
	_machete_col.position = Vector3(0.98, 0.88, 0.0)
	_machete_area.add_child(_machete_col)
	_visual_pivot.add_child(_machete_area)


func _build_flashlight() -> void:
	_flashlight_pivot = Node3D.new()
	_flashlight_pivot.name = "FlashlightPivot"
	_flashlight_pivot.position = Vector3(0.32, 0.96, 0.14)
	add_child(_flashlight_pivot)

	var fl_tex := load("res://assets/sprites/weapon_flashlight.png") as Texture2D
	_flashlight_sprite = CardboardBuilder.make_standee(fl_tex, 0.0052, 0.025, Color(0.55, 0.45, 0.35), false)
	_flashlight_sprite.position = Vector3(0.18, 0.0, 0.02)
	_flashlight_sprite.visible = false
	_flashlight_pivot.add_child(_flashlight_sprite)

	_spot_light = SpotLight3D.new()
	_spot_light.name = "FlashlightSpot"
	_spot_light.light_color = Color(1.0, 0.94, 0.78)
	_spot_light.light_energy = 16.0
	_spot_light.spot_range = 22.0
	_spot_light.spot_angle = 36.0
	_spot_light.spot_angle_attenuation = 0.65
	_spot_light.shadow_enabled = true
	_spot_light.shadow_bias = 0.03
	# Orient Spotlight (-Z forward) toward +X, angled slightly inward (-Z) so it sweeps the backdrop cardboard!
	_spot_light.rotation_degrees = Vector3(-3.0, -82.0, 0.0)
	_spot_light.position = Vector3(0.35, 0.0, 0.14)
	_spot_light.visible = false
	_flashlight_pivot.add_child(_spot_light)

	# Warm subtle personal glow so the explorer stays readable inside dark catacombs
	var fill := OmniLight3D.new()
	fill.name = "FlashlightBounce"
	fill.light_color = Color(1.0, 0.90, 0.70)
	fill.light_energy = 2.2
	fill.omni_range = 4.6
	fill.position = Vector3(0.35, 0.25, 0.95)
	_flashlight_pivot.add_child(fill)

	# Volumetric paper-beam cone
	_light_cone = MeshInstance3D.new()
	_light_cone.name = "FlashlightCone"
	var cone := CylinderMesh.new()
	cone.top_radius = 0.08
	cone.bottom_radius = 2.35
	cone.height = 9.5
	cone.radial_segments = 16
	_light_cone.mesh = cone
	_light_cone.position = Vector3(4.95, 0.0, -0.35)
	_light_cone.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	var cone_mat := StandardMaterial3D.new()
	cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cone_mat.albedo_color = Color(1.0, 0.94, 0.72, 0.065)
	cone_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cone_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_light_cone.material_override = cone_mat
	_light_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light_cone.visible = false
	_flashlight_pivot.add_child(_light_cone)
	_flashlight_pivot.visible = false


func _build_thought_bubble() -> void:
	# Kept outside _visual_pivot so the cloud never mirrors when Daniel turns around!
	_thought_root = Node3D.new()
	_thought_root.name = "ThoughtBubble"
	_thought_root.position = Vector3(0.0, 2.32, 0.42)
	_thought_root.scale = Vector3.ONE * 0.05
	_thought_root.visible = false
	add_child(_thought_root)

	_thought_bg = Sprite3D.new()
	_thought_bg.texture = load("res://assets/sprites/ui_thought_bubble.png") as Texture2D
	_thought_bg.pixel_size = 0.0086
	_thought_bg.shaded = false
	_thought_bg.double_sided = true
	_thought_bg.no_depth_test = true
	_thought_bg.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	_thought_bg.render_priority = 100
	_thought_bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_thought_root.add_child(_thought_bg)

	_thought_label = Label3D.new()
	_thought_label.name = "ThoughtText"
	_thought_label.position = Vector3(0.0, 0.11, 0.05)
	_thought_label.font_size = 28
	_thought_label.pixel_size = 0.0052
	_thought_label.shaded = false
	_thought_label.no_depth_test = true
	_thought_label.outline_render_priority = 101
	_thought_label.render_priority = 102
	_thought_label.modulate = Color(0.20, 0.12, 0.06)
	_thought_label.outline_size = 4
	_thought_label.outline_modulate = Color(0.98, 0.94, 0.84, 0.85)
	_thought_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_thought_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_thought_root.add_child(_thought_label)


func show_thought(template: String) -> void:
	if is_dead or template.is_empty() or _thought_root == null:
		return
	if is_thought_visible and active_thought_template == template:
		return
	active_thought_template = template
	_apply_thought_text(template)
	is_thought_visible = true
	_thought_root.visible = true
	if _thought_tween != null and _thought_tween.is_valid():
		_thought_tween.kill()
	_thought_tween = create_tween()
	_thought_tween.tween_property(_thought_root, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	SfxManager.play_sound("cardboard_pop", 0.08, -12.0)


func hide_thought(template: String = "") -> void:
	if _thought_root == null:
		return
	if not template.is_empty() and template != active_thought_template:
		return
	active_thought_template = ""
	is_thought_visible = false
	if _thought_tween != null and _thought_tween.is_valid():
		_thought_tween.kill()
	if not _thought_root.visible:
		return
	_thought_tween = create_tween()
	_thought_tween.tween_property(_thought_root, "scale", Vector3.ONE * 0.05, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_thought_tween.tween_callback(func():
		if not is_thought_visible and is_instance_valid(_thought_root):
			_thought_root.visible = false
	)


func _apply_thought_text(template: String) -> void:
	var txt := InputPrompts.format_hint(template)
	_thought_label.text = txt
	var max_len := 14
	for ln in txt.split("\n"):
		if ln.length() > max_len:
			max_len = ln.length()
	_thought_bg.scale.x = clampf(float(max_len) / 21.0, 0.96, 1.48)
	_thought_bg.scale.y = 1.0 + (0.14 if txt.split("\n").size() >= 3 else 0.0)


func refresh_input_prompts() -> void:
	if is_thought_visible and not active_thought_template.is_empty():
		_apply_thought_text(active_thought_template)


func _emit_all_stats() -> void:
	hp_changed.emit(hp, max_hp)
	bolts_changed.emit(bolts, max_bolts)
	coins_changed.emit(coins)
	flashlight_changed.emit(flashlight_on)


func reset_stats() -> void:
	if _ko_tween != null and _ko_tween.is_valid():
		_ko_tween.kill()
		_ko_tween = null
	if is_instance_valid(_ko_stars):
		_ko_stars.queue_free()
		_ko_stars = null
	_release_vine(false)
	hide_thought("")
	_in_slide_zone_count = 0
	is_sliding = false
	riding_raft = null
	_vine_regrab_timer = 0.0
	_slash_combo_step = 0
	_slash_combo_timer = 0.0
	_slash_is_up = false
	_hitstop_timer = 0.0
	hp = max_hp
	bolts = max_bolts
	coins = 0
	has_idol = false
	is_dead = false
	is_in_door_anim = false
	is_hazard_resetting = false
	_invuln_timer = 0.0
	velocity = Vector3.ZERO
	controls_enabled = true
	visible = true
	scale = Vector3.ONE
	if _visual_pivot != null:
		_visual_pivot.position = Vector3.ZERO
		_visual_pivot.rotation = Vector3(0.0, 0.0 if facing_dir > 0 else PI, 0.0)
	if _body_front != null:
		_body_front.modulate = Color.WHITE
		if _tex_idle != null:
			_body_front.texture = _tex_idle
	if _body_back != null and _tex_idle != null:
		_body_back.texture = _tex_idle
	set_crouching(false)
	_emit_all_stats()


func enter_slide_zone() -> void:
	_in_slide_zone_count += 1


func exit_slide_zone() -> void:
	_in_slide_zone_count = maxi(0, _in_slide_zone_count - 1)


func _spawn_slide_chip() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var chip := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(randf_range(0.14, 0.24), randf_range(0.10, 0.16))
	chip.mesh = q
	chip.material_override = CardboardMaterials.get_solid_paper_mat(
		Color(0.46, 0.62, 0.34) if randf() < 0.55 else Color(0.76, 0.60, 0.40)
	)
	parent.add_child(chip)
	chip.global_position = global_position + Vector3(-0.35, 0.14, 0.18)
	var tw := chip.create_tween()
	tw.set_parallel(true)
	tw.tween_property(chip, "global_position", chip.global_position + Vector3(randf_range(-1.6, -0.5), randf_range(0.35, 0.95), 0.12), 0.32)
	tw.tween_property(chip, "rotation_degrees", Vector3(0, 0, randf_range(-200, 200)), 0.32)
	tw.tween_property(chip, "scale", Vector3.ZERO, 0.12).set_delay(0.20)
	tw.chain().tween_callback(chip.queue_free)


func can_stand_up() -> bool:
	var space := get_world_3d().direct_space_state
	if space == null:
		return true
	var params := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.32
	params.shape = s
	params.transform = Transform3D(Basis.IDENTITY, global_position + Vector3(0.0, 1.18, 0.0))
	params.collision_mask = WORLD_LAYER | INTERACTABLE_LAYER
	params.collide_with_bodies = true
	params.collide_with_areas = false
	params.exclude = [get_rid()]
	return space.intersect_shape(params, 1).is_empty()


func set_crouching(active: bool) -> void:
	if is_crouching == active:
		return
	is_crouching = active
	if _capsule != null and _col_shape != null:
		if is_crouching:
			_capsule.radius = CROUCH_CAPSULE_RADIUS
			_capsule.height = CROUCH_CAPSULE_HEIGHT
			_col_shape.position.y = CROUCH_CAPSULE_Y
		else:
			_capsule.radius = STAND_CAPSULE_RADIUS
			_capsule.height = STAND_CAPSULE_HEIGHT
			_col_shape.position.y = STAND_CAPSULE_Y
	if _machete_col != null:
		_machete_col.position.y = 0.46 if is_crouching else 0.88
	if _machete_node != null:
		_machete_node.position.y = 0.48 if is_crouching else 0.88
	if _slash_arc_node != null:
		_slash_arc_node.position.y = 0.48 if is_crouching else 0.90
	if _crossbow_node != null:
		_crossbow_node.position.y = 0.50 if is_crouching else 0.92


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled:
		return
	if event is InputEventMouseMotion:
		_use_mouse_aim = true
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_J, KEY_K, KEY_L, KEY_Z, KEY_X, KEY_F]:
			_use_mouse_aim = false
	elif event is InputEventJoypadButton and event.pressed:
		_use_mouse_aim = false
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.3:
		_use_mouse_aim = false
	elif event is InputEventScreenTouch:
		_use_mouse_aim = false
	if event.is_action_pressed("attack_machete"):
		perform_machete_slash()
	elif event.is_action_pressed("shoot_crossbow"):
		var aim_dir := _compute_aim_direction(event is InputEventMouseButton)
		shoot_crossbow(aim_dir)
	elif event.is_action_pressed("toggle_flashlight"):
		toggle_flashlight()


func _process(delta: float) -> void:
	if is_instance_valid(_ko_stars):
		_ko_stars.rotation.y += delta * 4.2


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_invuln_timer = maxf(0.0, _invuln_timer - delta)
	_slash_cooldown = maxf(0.0, _slash_cooldown - delta)
	_slash_combo_timer = maxf(0.0, _slash_combo_timer - delta)
	if _slash_combo_timer <= 0.0 and _slash_active <= 0.0:
		_slash_combo_step = 0
	_vine_regrab_timer = maxf(0.0, _vine_regrab_timer - delta)
	_vine_swing_sfx_cd = maxf(0.0, _vine_swing_sfx_cd - delta)
	_shoot_cooldown = maxf(0.0, _shoot_cooldown - delta)
	_shoot_pose_timer = maxf(0.0, _shoot_pose_timer - delta)

	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - delta)
		return

	# Handle active machete swing window
	if _slash_active > 0.0:
		_slash_active = maxf(0.0, _slash_active - delta)
		_check_machete_hits()
		if _slash_active <= 0.0:
			_machete_area.monitoring = false
			_machete_node.visible = false
			_slash_arc_node.visible = false

	_crossbow_node.visible = _shoot_pose_timer > 0.0

	# Also handle flashlight visibility & aim even while controls are temporarily disabled (e.g. cutscenes)
	_update_flashlight_beam(delta)

	if is_in_door_anim:
		_update_visuals(delta, 1.0 if visible else 0.0)
		return

	if not controls_enabled:
		velocity.x = move_toward(velocity.x, 0.0, GROUND_DECEL * delta)
		velocity.y -= GRAVITY_DOWN * delta
		move_and_slide()
		position.z = 0.0
		_update_visuals(delta, 0.0)
		return

	# --- Swinging Liana Mode ---
	if is_instance_valid(attached_vine):
		var move_dir_v: float = Input.get_axis("move_left", "move_right")
		if absf(move_dir_v) > 0.1:
			set_facing(1 if move_dir_v > 0.0 else -1)
			attached_vine.apply_pump(move_dir_v, delta)
		var climb_dir: float = Input.get_axis("crouch", "aim_up")
		if absf(climb_dir) > 0.1:
			_vine_grab_dist = clampf(_vine_grab_dist - climb_dir * 2.8 * delta, 1.3, attached_vine.vine_length - 0.35)

		if absf(attached_vine.angular_vel) > 1.75 and _vine_swing_sfx_cd <= 0.0:
			_vine_swing_sfx_cd = 0.55
			SfxManager.play_sound("vine_swing", 0.08, -8.0)

		global_position = attached_vine.get_point_at_dist(_vine_grab_dist) - Vector3(0.0, 1.05, 0.0)
		global_position.z = 0.0
		_visual_pivot.rotation.z = attached_vine.angle * 0.65

		if Input.is_action_just_pressed("jump"):
			_release_vine(true)
			return
		_update_visuals(delta, move_dir_v)
		return
	elif is_instance_valid(attached_vine) == false and attached_vine != null:
		attached_vine = null

	_visual_pivot.rotation.z = lerpf(_visual_pivot.rotation.z, 0.0, minf(1.0, delta * 14.0))

	# Crouch / crawl state while grounded (auto-stays crouched under low ceilings!)
	if is_on_floor():
		var want_crouch: bool = Input.is_action_pressed("crouch")
		if want_crouch:
			set_crouching(true)
		elif is_crouching and can_stand_up():
			set_crouching(false)

	# Horizontal input & downhill slope slide mechanics (holding crouch keeps slide speed low!)
	var move_dir: float = Input.get_axis("move_left", "move_right")
	is_sliding = is_on_floor() and _in_slide_zone_count > 0
	if is_sliding:
		set_facing(1)
		var slide_speed := 11.6
		if move_dir < -0.1:
			slide_speed = 7.8
		elif move_dir > 0.1:
			slide_speed = 14.2
		velocity.x = move_toward(velocity.x, slide_speed, 46.0 * delta)
		_slide_sfx_cd -= delta
		if _slide_sfx_cd <= 0.0:
			_slide_sfx_cd = 0.52
			SfxManager.play_sound("slope_slide", 0.08, -6.5)
		_slide_chip_cd -= delta
		if _slide_chip_cd <= 0.0:
			_slide_chip_cd = 0.14
			_spawn_slide_chip()
	elif absf(move_dir) > 0.08:
		var target_speed: float = CRAWL_SPEED if is_crouching else MOVE_SPEED
		var target_face: int = 1 if move_dir > 0.0 else -1
		if target_face != facing_dir:
			set_facing(target_face)
		var accel: float = GROUND_ACCEL if is_on_floor() else AIR_ACCEL
		velocity.x = move_toward(velocity.x, move_dir * target_speed, accel * delta)
	else:
		var decel: float = GROUND_DECEL if is_on_floor() else AIR_ACCEL * 0.65
		velocity.x = move_toward(velocity.x, 0.0, decel * delta)

	# Coyote time & jump buffering
	if is_on_floor():
		_coyote_timer = COYOTE_TIME
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = JUMP_BUFFER
	else:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0 and (not is_crouching or can_stand_up()):
		set_crouching(false)
		velocity.y = JUMP_VELOCITY
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0
		_visual_pivot.scale = Vector3(0.88, 1.14, 1.0)
		SfxManager.play_sound("jump", 0.08, -5.0)

	# Variable jump height cut
	if Input.is_action_just_released("jump") and velocity.y > 2.0:
		velocity.y *= 0.48

	# Gravity
	var grav: float = GRAVITY_UP if velocity.y > 0.0 else GRAVITY_DOWN
	velocity.y = maxf(-24.0, velocity.y - grav * delta)

	move_and_slide()
	position.z = 0.0

	# Grab a nearby swinging liana when airborne
	if not is_on_floor() and not is_crouching and _vine_regrab_timer <= 0.0 and attached_vine == null:
		for node in get_tree().get_nodes_in_group("swing_vines"):
			if node is SwingVine:
				var vine := node as SwingVine
				var grab_d := vine.try_grab(global_position, velocity)
				if grab_d >= 0.0:
					attached_vine = vine
					vine.rider = self
					_vine_grab_dist = grab_d
					velocity = Vector3.ZERO
					SfxManager.play_sound("vine_grab", 0.08, -4.0)
					break

	# Track safe grounded spot for pit respawn
	if is_on_floor() and _is_spot_safe():
		last_safe_position = global_position

	# Landing squash & stretch
	if is_on_floor() and not _was_on_floor:
		_visual_pivot.scale = Vector3(1.13, 0.87, 1.0)
		SfxManager.play_sound("step", 0.12, -1.5)
	_was_on_floor = is_on_floor()

	# Audible step SFX while running or crawling (skip during downhill slide)
	if is_on_floor() and not is_sliding:
		if is_crouching and absf(velocity.x) > 0.35:
			_step_sound_timer -= delta
			if _step_sound_timer <= 0.0:
				_step_sound_timer = 0.34
				SfxManager.play_sound("step", 0.12, -6.5, 1.12)
		elif absf(velocity.x) > 1.8:
			_step_sound_timer -= delta
			if _step_sound_timer <= 0.0:
				_step_sound_timer = 0.26
				SfxManager.play_sound("step", 0.14, -2.5)

	# Deep abyss fall protection (uses room-specific kill_y for vertical shafts!)
	if global_position.y < kill_y:
		take_hazard_damage(1, true)

	_update_visuals(delta, move_dir)


func _is_spot_safe() -> bool:
	# Ensure safe respawn spot isn't hovering directly over a spike hazard
	var space := get_world_3d().direct_space_state
	if space == null:
		return true
	var params := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.4
	params.shape = s
	params.transform = Transform3D(Basis.IDENTITY, global_position + Vector3(0, 0.4, 0))
	params.collision_mask = 8 # Hazards
	params.collide_with_areas = true
	params.collide_with_bodies = false
	return space.intersect_shape(params, 1).is_empty()


func set_facing(new_dir: int) -> void:
	facing_dir = 1 if new_dir >= 0 else -1
	var target_rot_y: float = 0.0 if facing_dir > 0 else PI
	if _flip_tween != null and _flip_tween.is_valid():
		_flip_tween.kill()
	_flip_tween = create_tween()
	_flip_tween.tween_property(_visual_pivot, "rotation:y", target_rot_y, 0.11).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func prepare_folded_pose() -> void:
	if _visual_pivot == null:
		return
	_visual_pivot.rotation.x = deg_to_rad(-88.0)


func hide_for_room_entry() -> void:
	visible = false
	is_in_door_anim = true
	hide_thought("")
	velocity = Vector3.ZERO
	set_crouching(false)
	if _body_front != null:
		_body_front.modulate = Color.WHITE
	if _body_back != null:
		_body_back.modulate = Color(0.66, 0.52, 0.36)
	scale = Vector3.ONE


func play_popup_entrance(delay: float = 0.0, duration: float = 0.42) -> void:
	if _visual_pivot == null:
		return
	is_in_door_anim = false
	scale = Vector3.ONE
	if _body_front != null:
		_body_front.modulate = Color.WHITE
	_visual_pivot.rotation.x = deg_to_rad(-88.0)
	var tw := create_tween()
	if delay > 0.0:
		visible = false
		tw.tween_interval(delay)
		tw.tween_callback(func(): visible = true)
	else:
		visible = true
	tw.tween_property(_visual_pivot, "rotation:x", 0.0, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func play_door_exit(door_pos: Vector3) -> void:
	is_in_door_anim = true
	controls_enabled = false
	set_crouching(false)
	velocity = Vector3.ZERO
	if absf(door_pos.x - global_position.x) > 0.05:
		set_facing(1 if door_pos.x >= global_position.x else -1)

	var step_tw := create_tween()
	step_tw.set_parallel(true)
	step_tw.tween_callback(func(): SfxManager.play_sound("step", 0.08, -2.0, 1.00)).set_delay(0.02)
	step_tw.tween_callback(func(): SfxManager.play_sound("step", 0.08, -5.5, 0.94)).set_delay(0.15)
	step_tw.tween_callback(func(): SfxManager.play_sound("step", 0.08, -9.5, 0.88)).set_delay(0.28)

	var tw := create_tween()
	# Step horizontally to doorway center
	tw.tween_property(self, "global_position", Vector3(door_pos.x, global_position.y, 0.0), 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# Step back into the shadowed archway recess
	var enter_tw := tw.chain()
	enter_tw.set_parallel(true)
	enter_tw.tween_property(self, "global_position", Vector3(door_pos.x, global_position.y, -0.56), 0.26).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	enter_tw.tween_property(self, "scale", Vector3.ONE * 0.86, 0.26).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	if _body_front != null:
		enter_tw.tween_property(_body_front, "modulate", Color(0.22, 0.18, 0.14, 1.0), 0.26)
	await tw.finished


func play_door_enter(door_pos: Vector3, spawn_pos: Vector3, exit_facing: int) -> void:
	is_in_door_anim = true
	controls_enabled = false
	set_crouching(false)
	velocity = Vector3.ZERO
	set_facing(exit_facing)
	_visual_pivot.rotation.x = 0.0
	global_position = Vector3(door_pos.x, spawn_pos.y, -0.56)
	scale = Vector3.ONE * 0.86
	if _body_front != null:
		_body_front.modulate = Color(0.22, 0.18, 0.14, 1.0)
	visible = true

	var step_tw := create_tween()
	step_tw.set_parallel(true)
	step_tw.tween_callback(func(): SfxManager.play_sound("step", 0.08, -9.0, 0.88)).set_delay(0.02)
	step_tw.tween_callback(func(): SfxManager.play_sound("step", 0.08, -5.0, 0.95)).set_delay(0.15)
	step_tw.tween_callback(func(): SfxManager.play_sound("step", 0.08, -2.0, 1.00)).set_delay(0.28)

	var tw := create_tween()
	# Step forward out of the shadowed archway onto the Z = 0 stage plane
	tw.set_parallel(true)
	tw.tween_property(self, "global_position", Vector3(door_pos.x, spawn_pos.y, 0.0), 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if _body_front != null:
		tw.tween_property(_body_front, "modulate", Color.WHITE, 0.22)
	# Walk forward onto spawn point
	var walk_tw := tw.chain()
	walk_tw.tween_property(self, "global_position", Vector3(spawn_pos.x, spawn_pos.y, 0.0), 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tw.finished

	global_position.z = 0.0
	scale = Vector3.ONE
	if _body_front != null:
		_body_front.modulate = Color.WHITE
	last_safe_position = global_position
	is_in_door_anim = false


func _update_visuals(delta: float, move_dir: float) -> void:
	# Smooth squash/stretch recovery
	_visual_pivot.scale = _visual_pivot.scale.lerp(Vector3.ONE, minf(1.0, delta * 14.0))

	# Paper-flash during invulnerability (skip overriding color during doorway shadow fade)
	if not is_in_door_anim:
		if _invuln_timer > 0.0:
			var blink := int(_invuln_timer * 18.0) % 2 == 0
			_body_front.modulate = Color(1.0, 0.55, 0.45) if blink else Color.WHITE
		else:
			_body_front.modulate = Color.WHITE

	# Frame texture selection
	var target_tex := _tex_idle
	var bob_y := 0.0
	if is_instance_valid(attached_vine):
		target_tex = _tex_vine_hang
	elif is_sliding and _tex_slide != null:
		target_tex = _tex_slide
	elif is_crouching:
		if absf(velocity.x) > 0.35 or absf(move_dir) > 0.1:
			_crawl_anim_time += delta * 7.5
			target_tex = _tex_crawl_1 if int(_crawl_anim_time) % 2 == 0 else _tex_crawl_2
			bob_y = absf(sin(_crawl_anim_time * PI * 0.5)) * 0.03
		else:
			_crawl_anim_time = 0.0
			target_tex = _tex_crouch
	elif _slash_active > 0.0:
		target_tex = _tex_slash
	elif _shoot_pose_timer > 0.0:
		target_tex = _tex_shoot
	elif not is_on_floor():
		target_tex = _tex_jump
	elif absf(velocity.x) > 0.8 or absf(move_dir) > 0.1:
		_run_anim_time += delta * 10.5
		target_tex = _tex_run_1 if int(_run_anim_time) % 2 == 0 else _tex_run_2
		bob_y = absf(sin(_run_anim_time * PI * 0.5)) * 0.08
	else:
		_run_anim_time = 0.0

	if _body_front.texture != target_tex:
		_body_front.texture = target_tex
		if _body_back != null:
			_body_back.texture = target_tex
	_body_standee.position.y = 0.94 + bob_y
	if _thought_root != null:
		var target_ty: float = 1.62 if is_crouching else 2.34
		_thought_root.position.y = lerpf(_thought_root.position.y, target_ty, minf(1.0, delta * 12.0))

	# Animate improved 2-hit alternating machete slash arc sweep!
	if _slash_active > 0.0:
		var progress: float = 1.0 - (_slash_active / SLASH_ACTIVE_TIME)
		var eased := 1.0 - pow(1.0 - progress, 2.6)
		if _slash_is_up:
			_machete_node.rotation.z = lerpf(-0.25, 1.85, eased)
			_slash_arc_node.rotation_degrees.z = 78.0
			_slash_arc_node.flip_v = false
		elif _slash_combo_step == 1:
			_machete_node.rotation.z = lerpf(1.65, -1.15, eased)
			_slash_arc_node.rotation_degrees.z = -10.0
			_slash_arc_node.flip_v = false
		else:
			_machete_node.rotation.z = lerpf(-1.10, 1.35, eased)
			_slash_arc_node.rotation_degrees.z = 14.0
			_slash_arc_node.flip_v = true
		_slash_arc_node.modulate = Color(1.0, 0.98, 0.92, 1.0 - progress * 0.72)
		_slash_arc_node.scale = Vector3.ONE * lerpf(0.88, 1.30, eased)


func _compute_aim_direction(from_mouse: bool) -> Vector3:
	if from_mouse:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			var mouse_pos := get_viewport().get_mouse_position()
			var ray_origin := cam.project_ray_origin(mouse_pos)
			var ray_dir := cam.project_ray_normal(mouse_pos)
			var hit = Plane(Vector3.BACK, 0.0).intersects_ray(ray_origin, ray_dir)
			if hit is Vector3:
				var diff: Vector3 = (hit as Vector3) - (global_position + Vector3(0.0, 0.95, 0.0))
				diff.z = 0.0
				if diff.length() > 0.25:
					var aim_face := 1 if diff.x >= 0.0 else -1
					if aim_face != facing_dir:
						set_facing(aim_face)
					var angle := clampf(atan2(diff.y, absf(diff.x)), deg_to_rad(-55.0), deg_to_rad(55.0))
					return Vector3(cos(angle) * float(aim_face), sin(angle), 0.0).normalized()

	# Gamepad Right-Stick directional aiming!
	var rx := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	var ry := -Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	if Vector2(rx, ry).length() > 0.28:
		var stick_face := 1 if rx >= 0.0 else -1
		if absf(rx) > 0.22 and stick_face != facing_dir:
			set_facing(stick_face)
		var s_ang := clampf(atan2(ry, maxf(0.15, absf(rx))), deg_to_rad(-55.0), deg_to_rad(55.0))
		return Vector3(cos(s_ang) * float(facing_dir), sin(s_ang), 0.0).normalized()

	# Keyboard / Touch / neutral Gamepad: auto-target the nearest clear-LoS enemy!
	var muzzle := global_position + Vector3(0.0, 0.52 if is_crouching else 0.94, 0.0)
	var auto_dir := _find_nearest_enemy_aim(muzzle)
	if auto_dir.length_squared() > 0.01:
		return auto_dir

	var v_angle := deg_to_rad(3.0)
	if Input.is_action_pressed("aim_up"):
		v_angle = deg_to_rad(22.0)
	elif Input.is_action_pressed("aim_down") and not is_on_floor():
		v_angle = deg_to_rad(-22.0)
	return Vector3(cos(v_angle) * float(facing_dir), sin(v_angle), 0.0).normalized()


func _has_clear_los(from_pos: Vector3, to_pos: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	if space == null:
		return true
	var qp := PhysicsRayQueryParameters3D.create(from_pos, to_pos, WORLD_LAYER, [get_rid()])
	qp.collide_with_bodies = true
	qp.collide_with_areas = false
	return space.intersect_ray(qp).is_empty()


func _find_nearest_enemy_aim(muzzle: Vector3, max_range: float = 18.0) -> Vector3:
	var best_front: Node3D = null
	var best_front_d := max_range
	var best_back: Node3D = null
	var best_back_d := max_range

	for n in get_tree().get_nodes_in_group("enemies"):
		if not (n is EnemyBase):
			continue
		var e := n as EnemyBase
		if not is_instance_valid(e) or e.is_dead or not e.visible:
			continue
		var target_pt := e.global_position + Vector3(0.0, 0.72, 0.0)
		var diff := target_pt - muzzle
		diff.z = 0.0
		var dist := diff.length()
		if dist < 0.25 or dist > max_range:
			continue
		if not _has_clear_los(muzzle, target_pt):
			continue
		var in_front := (diff.x >= 0.0 and facing_dir > 0) or (diff.x < 0.0 and facing_dir < 0)
		if in_front:
			if dist < best_front_d:
				best_front_d = dist
				best_front = e
		else:
			if dist < best_back_d:
				best_back_d = dist
				best_back = e

	var chosen := best_front
	if chosen == null:
		# Do not turn away from an unactivated GearSwitch puzzle directly in front of Daniel!
		for c in get_parent().get_parent().find_children("*", "GearSwitch", true, false) if get_parent() != null and get_parent().get_parent() != null else []:
			if not (c is GearSwitch):
				continue
			var gs := c as GearSwitch
			if not is_instance_valid(gs) or gs.is_activated:
				continue
			var g_pt := gs.global_position + Vector3(0.0, 0.5, 0.0)
			var g_diff := g_pt - muzzle
			g_diff.z = 0.0
			var g_in_front := (g_diff.x >= 0.0 and facing_dir > 0) or (g_diff.x < 0.0 and facing_dir < 0)
			if g_in_front and g_diff.length() <= max_range and absf(g_diff.y) <= 2.4 and _has_clear_los(muzzle, g_pt):
				return Vector3.ZERO
		chosen = best_back

	if chosen == null:
		return Vector3.ZERO

	var aim_pt := chosen.global_position + Vector3(0.0, 0.72, 0.0)
	var diff := aim_pt - muzzle
	diff.z = 0.0
	var dist := diff.length()
	var aim_face := 1 if diff.x >= 0.0 else -1
	if aim_face != facing_dir:
		set_facing(aim_face)
	var t := dist / CrossbowBolt.SPEED
	var drop := 0.5 * CrossbowBolt.BOLT_GRAVITY * t * t
	return Vector3(diff.x, diff.y + drop, 0.0).normalized()


func perform_machete_slash() -> bool:
	if _slash_cooldown > 0.0 or is_instance_valid(attached_vine):
		return false
	_slash_cooldown = 0.24
	_slash_active = SLASH_ACTIVE_TIME
	_slash_is_up = Input.is_action_pressed("aim_up") and not is_crouching
	if _slash_is_up:
		_slash_combo_step = 1
	else:
		_slash_combo_step = 2 if (_slash_combo_timer > 0.0 and _slash_combo_step == 1) else 1
	_slash_combo_timer = 0.52

	# Position machete & hitbox for upward vs crouched vs standing slash
	var y_off: float = 1.62 if _slash_is_up else (0.46 if is_crouching else 0.88)
	var x_off: float = 0.28 if _slash_is_up else 0.98
	if _machete_col != null:
		_machete_col.position = Vector3(x_off, y_off, 0.0)
	_machete_node.position = Vector3(0.18 if _slash_is_up else 0.68, y_off, 0.10)
	_slash_arc_node.position = Vector3(0.24 if _slash_is_up else 1.02, y_off + (0.08 if _slash_is_up else 0.02), 0.14)

	# Crisp grounded forward step lunge
	if is_on_floor() and not is_crouching and not _slash_is_up:
		velocity.x += float(facing_dir) * 2.2

	_slashed_this_swing.clear()
	_machete_area.monitoring = true
	_machete_node.visible = true
	_slash_arc_node.visible = true
	SfxManager.play_sound("slash", 0.07, -2.5)
	_check_machete_hits()
	return true


func _release_vine(jump_launch: bool) -> void:
	if not is_instance_valid(attached_vine):
		attached_vine = null
		return
	var vine := attached_vine
	var tan_vel := vine.get_tangent_velocity(_vine_grab_dist)
	vine.rider = null
	attached_vine = null
	_vine_regrab_timer = 0.35
	_visual_pivot.rotation.z = 0.0
	if jump_launch:
		velocity.x = clampf(tan_vel.x * 1.35 + float(facing_dir) * 2.2, -11.5, 11.5)
		velocity.y = maxf(10.8, tan_vel.y + 7.6)
		_visual_pivot.scale = Vector3(0.88, 1.14, 1.0)
		SfxManager.play_sound("jump", 0.08, -4.5)


func _spawn_slash_sparks(world_pos: Vector3) -> void:
	var parent := get_parent()
	if parent == null:
		return
	for i in range(5):
		var sp := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(randf_range(0.14, 0.24), randf_range(0.08, 0.16))
		sp.mesh = q
		sp.material_override = CardboardMaterials.get_solid_paper_mat(
			Color(1.0, 0.94, 0.62) if i % 2 == 0 else Color(0.98, 0.95, 0.86),
			0.35,
			Color(1.0, 0.88, 0.45),
			1.2
		)
		parent.add_child(sp)
		sp.global_position = world_pos + Vector3(0.0, 0.0, 0.22)
		var tw := sp.create_tween()
		tw.set_parallel(true)
		var dest := sp.global_position + Vector3(float(facing_dir) * randf_range(0.5, 1.9), randf_range(-0.9, 1.2), 0.15)
		tw.tween_property(sp, "global_position", dest, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(sp, "rotation_degrees", Vector3(0, 0, randf_range(-200, 200)), 0.26)
		tw.tween_property(sp, "scale", Vector3.ZERO, 0.12).set_delay(0.14)
		tw.chain().tween_callback(sp.queue_free)


func _check_machete_hits() -> void:
	var bodies := _machete_area.get_overlapping_bodies()
	for b in bodies:
		_hit_with_machete(b)
	var areas := _machete_area.get_overlapping_areas()
	for a in areas:
		_hit_with_machete(a)


func _hit_with_machete(obj: Node) -> void:
	if obj == null:
		return
	var target: Node = obj
	if not target.has_method("take_damage") and not target.has_method("on_machete_hit"):
		if target.get_parent() != null and (target.get_parent().has_method("take_damage") or target.get_parent().has_method("on_machete_hit")):
			target = target.get_parent()
		else:
			return
	var id := target.get_instance_id()
	if _slashed_this_swing.has(id):
		return
	_slashed_this_swing[id] = true
	if target.has_method("on_machete_hit"):
		target.call("on_machete_hit", float(facing_dir))
	elif target.has_method("take_damage"):
		target.call("take_damage", 1, float(facing_dir), null)

	# Tactile impact polish: sound (metallic ping on dart deflection!), brief hit-stop, camera shake & sparks!
	if target is DartProjectile:
		SfxManager.play_sound("dart_deflect", 0.08, -1.5)
	else:
		SfxManager.play_sound("slash_hit", 0.08, -2.5)
	_hitstop_timer = 0.032
	if target is Node3D:
		_spawn_slash_sparks((target as Node3D).global_position + Vector3(0.0, 0.65, 0.0))
	var root_n := get_parent()
	if root_n != null and root_n.has_node("CameraRig"):
		var cr := root_n.get_node("CameraRig")
		if cr != null and cr.has_method("add_shake"):
			cr.call("add_shake", 0.14, 0.12)


func shoot_crossbow(aim_dir: Vector3 = Vector3.ZERO) -> CrossbowBolt:
	if _shoot_cooldown > 0.0:
		return null
	if bolts <= 0:
		_shoot_cooldown = 0.22
		SfxManager.play_sound("dry_fire", 0.08, -3.0)
		empty_quiver_triggered.emit()
		return null

	_shoot_cooldown = SHOOT_COOLDOWN
	_shoot_pose_timer = 0.24
	bolts -= 1
	bolts_changed.emit(bolts, max_bolts)

	var dir := aim_dir
	if dir.length_squared() < 0.01:
		dir = Vector3(float(facing_dir), 0.05, 0.0).normalized()

	var bolt := CrossbowBolt.new()
	var parent_root: Node = projectiles_root if is_instance_valid(projectiles_root) else get_parent()
	if parent_root != null:
		parent_root.add_child(bolt)
	var muzzle := global_position + Vector3(float(facing_dir) * 0.62, 0.52 if is_crouching else 0.94, 0.0)
	bolt.launch(muzzle, dir, self)
	SfxManager.play_sound("bow_shoot", 0.06, -3.0)
	return bolt


func collect_bolt(amount: int = 1) -> void:
	bolts = mini(max_bolts, bolts + amount)
	bolts_changed.emit(bolts, max_bolts)
	SfxManager.play_sound("bolt_pickup", 0.08, -4.0)


func add_coin(amount: int = 1) -> void:
	coins += amount
	coins_changed.emit(coins)
	SfxManager.play_sound("coin", 0.06, -4.0)


func heal(amount: int = 1) -> void:
	hp = mini(max_hp, hp + amount)
	hp_changed.emit(hp, max_hp)
	SfxManager.play_sound("heart", 0.05, -4.0)


func collect_idol() -> void:
	has_idol = true
	SfxManager.play_sound("idol_fanfare", 0.0, -2.0)
	idol_collected.emit()


func toggle_flashlight() -> void:
	set_flashlight(not flashlight_on)


func set_flashlight(enabled: bool) -> void:
	flashlight_on = enabled
	_flashlight_pivot.visible = enabled
	_flashlight_sprite.visible = enabled
	_spot_light.visible = enabled
	_light_cone.visible = enabled
	var fl_y: float = 0.52 if is_crouching else 0.96
	if enabled:
		_flashlight_pivot.position = Vector3(0.28 * float(facing_dir), fl_y, 0.16)
		_flashlight_pivot.rotation.z = 0.0 if facing_dir > 0 else PI
		_flashlight_sprite.scale.y = 1.0 if facing_dir > 0 else -1.0
	flashlight_changed.emit(flashlight_on)
	SfxManager.play_sound("flashlight_click", 0.06, -3.5)


func _update_flashlight_beam(delta: float) -> void:
	_flashlight_pivot.visible = flashlight_on
	if not flashlight_on:
		return

	var base_x: float = 0.28 * float(facing_dir)
	var fl_y: float = 0.52 if is_crouching else 0.96
	_flashlight_pivot.position = Vector3(base_x, fl_y, 0.16)

	var aim_pitch: float = 0.0
	var ry := -Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	if absf(ry) > 0.28:
		aim_pitch = clampf(ry * deg_to_rad(34.0), deg_to_rad(-34.0), deg_to_rad(34.0))
	elif _use_mouse_aim:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			var ray_o := cam.project_ray_origin(get_viewport().get_mouse_position())
			var ray_d := cam.project_ray_normal(get_viewport().get_mouse_position())
			var hit = Plane(Vector3.BACK, 0.0).intersects_ray(ray_o, ray_d)
			if hit is Vector3:
				var diff: Vector3 = (hit as Vector3) - _flashlight_pivot.global_position
				if absf(diff.x) > 0.25:
					aim_pitch = clampf(atan2(diff.y, absf(diff.x)), deg_to_rad(-34.0), deg_to_rad(34.0))
	elif Input.is_action_pressed("aim_up"):
		aim_pitch = deg_to_rad(22.0)
	elif Input.is_action_pressed("aim_down") and not is_on_floor():
		aim_pitch = deg_to_rad(-22.0)

	var target_z_rot: float = aim_pitch if facing_dir > 0 else (PI - aim_pitch)
	_flashlight_pivot.rotation.z = lerp_angle(_flashlight_pivot.rotation.z, target_z_rot, minf(1.0, delta * 14.0))
	# Keep sprite upright relative to beam
	_flashlight_sprite.scale.y = 1.0 if facing_dir > 0 else -1.0

	# Notify enemies caught inside the flashlight cone!
	var beam_dir := Vector3(cos(target_z_rot), sin(target_z_rot), 0.0).normalized()
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy is Node3D and enemy.has_method("on_illuminated"):
			var to_enemy: Vector3 = ((enemy as Node3D).global_position + Vector3(0, 0.7, 0)) - _flashlight_pivot.global_position
			to_enemy.z = 0.0
			var dist := to_enemy.length()
			if dist > 0.1 and dist < 9.5:
				var dot := beam_dir.dot(to_enemy / dist)
				if dot >= cos(deg_to_rad(26.0)):
					enemy.call("on_illuminated", delta)

	# Notify Solar Prisms and light-activated diorama mechanisms!
	for receptor in get_tree().get_nodes_in_group("light_receptors"):
		if receptor is Node3D and receptor.has_method("on_illuminated"):
			var to_rec: Vector3 = ((receptor as Node3D).global_position + Vector3(0.0, 0.95, 0.0)) - _flashlight_pivot.global_position
			to_rec.z = 0.0
			var rdist := to_rec.length()
			if rdist > 0.1 and rdist < 11.5:
				var rdot := beam_dir.dot(to_rec / rdist)
				if rdot >= cos(deg_to_rad(32.0)):
					receptor.call("on_illuminated", delta)


func take_damage(amount: int = 1, knock_dir_x: float = 0.0) -> void:
	if is_dead or _invuln_timer > 0.0 or not controls_enabled:
		return
	hp = maxi(0, hp - amount)
	_invuln_timer = 1.1
	hp_changed.emit(hp, max_hp)
	if hp <= 0:
		play_ko_animation(knock_dir_x)
		return
	SfxManager.play_sound("hurt", 0.08, -2.5)
	if knock_dir_x != 0.0:
		velocity.x = signf(knock_dir_x) * 6.5
		velocity.y = 6.2


func play_ko_animation(knock_dir_x: float = 0.0) -> void:
	if is_dead:
		return
	is_dead = true
	controls_enabled = false
	is_in_door_anim = false
	_release_vine(false)
	hide_thought("")
	set_crouching(false)
	velocity = Vector3.ZERO

	# Disable weapons & flashlight cleanly
	if _machete_area != null:
		_machete_area.monitoring = false
	if _machete_node != null:
		_machete_node.visible = false
	if _slash_arc_node != null:
		_slash_arc_node.visible = false
	if _crossbow_node != null:
		_crossbow_node.visible = false
	if flashlight_on:
		flashlight_on = false
		_flashlight_pivot.visible = false
		_flashlight_sprite.visible = false
		_spot_light.visible = false
		_light_cone.visible = false
		flashlight_changed.emit(false)

	# Switch standee to dizzy X-eye KO cutout
	if _tex_ko != null:
		if _body_front != null:
			_body_front.texture = _tex_ko
		if _body_back != null:
			_body_back.texture = _tex_ko

	SfxManager.play_sound("player_scream", 0.06, -1.5)
	SfxManager.play_sound("ko_jingle", 0.0, -3.5)

	# Spawn 3 spinning golden paper stars orbiting above the fallen head
	if is_instance_valid(_ko_stars):
		_ko_stars.queue_free()
	_ko_stars = Node3D.new()
	_ko_stars.name = "KoStars"
	_ko_stars.position = Vector3(0.0, 0.92, 0.25)
	var star_mat := CardboardMaterials.get_solid_paper_mat(
		Color(1.0, 0.90, 0.36),
		0.35,
		Color(1.0, 0.85, 0.28),
		1.5
	)
	for i in range(3):
		var ang := (float(i) / 3.0) * TAU
		var star := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.24, 0.24)
		star.mesh = q
		star.material_override = star_mat
		star.position = Vector3(cos(ang) * 0.44, sin(ang * 2.0) * 0.05, sin(ang) * 0.28)
		star.rotation_degrees = Vector3(0.0, 0.0, 45.0)
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_ko_stars.add_child(star)
	add_child(_ko_stars)

	if _ko_tween != null and _ko_tween.is_valid():
		_ko_tween.kill()
	_ko_tween = create_tween()

	# Beat 1 (0.00 -> 0.24s): Red hit-flash, dramatic upward hop & recoil tilt
	var recoil_tilt := deg_to_rad(18.0 if knock_dir_x <= 0.0 else -18.0)
	_ko_tween.set_parallel(true)
	if _body_front != null:
		_body_front.modulate = Color(1.0, 0.42, 0.34)
		_ko_tween.tween_property(_body_front, "modulate", Color.WHITE, 0.22)
	_ko_tween.tween_property(_visual_pivot, "position:y", 0.62, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_ko_tween.tween_property(_visual_pivot, "rotation:z", recoil_tilt, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Beat 2 (0.24 -> 0.78s): Drop to stage & topple flat backward like a paper standee
	var fall_tw := _ko_tween.chain()
	fall_tw.set_parallel(true)
	fall_tw.tween_property(_visual_pivot, "position:y", 0.06, 0.54).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	fall_tw.tween_property(_visual_pivot, "rotation:x", deg_to_rad(-86.0), 0.54).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	fall_tw.tween_callback(func():
		if is_dead:
			SfxManager.play_sound("cardboard_pop", 0.08, -3.5)
	).set_delay(0.26)

	# Beat 3 (0.78 -> 1.32s): Dramatic hold on fallen standee before Game Over popup
	var hold_tw := fall_tw.chain()
	hold_tw.tween_interval(0.54)
	hold_tw.tween_callback(func():
		if is_dead:
			player_died.emit()
	)


func take_hazard_damage(amount: int = 1, reset_to_room_start: bool = true) -> void:
	if is_dead or is_hazard_resetting:
		return
	hp = maxi(0, hp - amount)
	hp_changed.emit(hp, max_hp)
	if hp <= 0:
		if global_position.y < kill_y + 2.0:
			global_position = room_spawn_position + Vector3(0.0, 0.2, 0.0)
			velocity = Vector3.ZERO
		play_ko_animation(0.0)
		return

	# Delayed hit recoil, then reset explorer cleanly to the beginning of the room!
	is_hazard_resetting = true
	controls_enabled = false
	_invuln_timer = 1.6
	_release_vine(false)
	hide_thought("")
	set_crouching(false)
	is_sliding = false
	_in_slide_zone_count = 0
	riding_raft = null
	velocity = Vector3.ZERO
	SfxManager.play_sound("hurt", 0.08, -4.5)
	SfxManager.play_sound("player_scream", 0.06, -1.5)

	if _body_front != null:
		_body_front.modulate = Color(1.0, 0.42, 0.34)
	if _visual_pivot != null:
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(_visual_pivot, "position:y", 0.55, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_visual_pivot, "rotation:z", 0.28, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	await get_tree().create_timer(0.65).timeout
	if not is_instance_valid(self) or is_dead:
		return

	if reset_to_room_start:
		var rms := get_tree().get_nodes_in_group("room_manager")
		if not rms.is_empty():
			var rm := rms[0] as RoomManager
			if rm != null and is_instance_valid(rm.current_room):
				rm.current_room.on_player_hazard_reset()
		global_position = room_spawn_position
		last_safe_position = room_spawn_position
		var cam_parent := get_parent()
		if cam_parent != null and cam_parent.has_node("CameraRig"):
			var cr := cam_parent.get_node("CameraRig")
			if cr != null and cr.has_method("snap_to_target"):
				cr.call("snap_to_target")
		SfxManager.play_sound("cardboard_pop", 0.08, -4.5)

	velocity = Vector3.ZERO
	if _visual_pivot != null:
		_visual_pivot.position = Vector3.ZERO
		_visual_pivot.rotation = Vector3(0.0, 0.0 if facing_dir > 0 else PI, 0.0)
	if _body_front != null:
		_body_front.modulate = Color.WHITE
	is_hazard_resetting = false
	controls_enabled = true
