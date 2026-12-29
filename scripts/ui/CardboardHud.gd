class_name CardboardHud
extends CanvasLayer

## Hand-crafted cardboard HUD overlay inspired by the reference screenshot:
## - Top-left riveted cardboard hearts plaque
## - Coin counter, Crossbow bolt quiver counter (+ mini bolt pips & empty-shake)
## - Machete & Flashlight tool badges
## - Tilted kraft stage banner
## - Corrugated cardboard theater shutter transition panels
## - Contextual toast prompt & Golden Idol victory / Game Over plaques

signal restart_requested()
signal title_start_requested(input_mode: int)
signal debug_jump_requested(room_id: String)

var is_title_active: bool = false
var is_debug_open: bool = false

var _hud_stack: Control
var _touch_root: Control
var _touch_pressed_actions: Dictionary = {}
var _last_touch_ms: int = -10000
var _machete_label: Label
var _flashlight_on_state: bool = false
var _last_overlay_mode: String = ""
var _last_overlay_coins: int = 0
var _title_root: Control
var _title_hero: TextureRect
var _title_card: TextureRect
var _title_main_lbl: Label
var _title_sub_lbl: Label
var _title_btn_plaque: NinePatchRect
var _title_btn: Button
var _title_hint_lbl: Label
var _title_credit_lbl: Label
var _title_time: float = 0.0
var _title_tween: Tween

var _heart_rects: Array[TextureRect] = []
var _bolt_pips: Array[ColorRect] = []
var _coin_label: Label
var _bolt_label: Label
var _bolt_plaque: NinePatchRect
var _stage_label: Label
var _flashlight_icon: TextureRect
var _flashlight_label: Label
var _toast_panel: Control
var _toast_label: Label
var _toast_timer: float = 0.0
var _shutter_left: ColorRect
var _shutter_right: ColorRect
var _iris_rect: ColorRect
var _iris_mat: ShaderMaterial
var _debug_panel: NinePatchRect
var _overlay_panel: Control
var _overlay_title: Label
var _overlay_sub: Label

var _tex_heart_full: Texture2D
var _tex_heart_empty: Texture2D
var _tex_fl_on: Texture2D
var _tex_fl_off: Texture2D


func _ready() -> void:
	layer = 10
	add_to_group("input_prompt_listeners")
	_tex_heart_full = load("res://assets/ui/hud_heart_full.png") as Texture2D
	_tex_heart_empty = load("res://assets/ui/hud_heart_empty.png") as Texture2D
	_tex_fl_on = load("res://assets/ui/hud_icon_flashlight_on.png") as Texture2D
	_tex_fl_off = load("res://assets/ui/hud_icon_flashlight_off.png") as Texture2D

	_build_top_left_hud()
	_build_touch_controls()
	_build_toast()
	_build_overlay_plaque()
	_build_title_overlay()
	_build_shutters()
	_build_debug_menu()
	refresh_input_prompts()


func _make_plaque(size: Vector2) -> NinePatchRect:
	var np := NinePatchRect.new()
	np.texture = load("res://assets/ui/hud_strip.png") as Texture2D
	np.patch_margin_left = 20
	np.patch_margin_right = 20
	np.patch_margin_top = 14
	np.patch_margin_bottom = 20
	np.custom_minimum_size = size
	return np


func _make_ink_label(text: String, font_size: int, color: Color = Color(0.20, 0.13, 0.08)) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.94, 0.86, 0.70, 0.65))
	lbl.add_theme_constant_override("outline_size", 2)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return lbl


func _build_top_left_hud() -> void:
	var stack := VBoxContainer.new()
	stack.position = Vector2(22.0, 18.0)
	stack.add_theme_constant_override("separation", 8)
	_hud_stack = stack
	add_child(stack)

	# 1. Hearts cardboard strip
	var heart_plaque := _make_plaque(Vector2(292.0, 62.0))
	heart_plaque.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	stack.add_child(heart_plaque)

	var heart_row := HBoxContainer.new()
	heart_row.position = Vector2(24.0, 5.0)
	heart_row.add_theme_constant_override("separation", 3)
	heart_plaque.add_child(heart_row)
	for i in range(5):
		var tr := TextureRect.new()
		tr.texture = _tex_heart_full
		tr.custom_minimum_size = Vector2(46.0, 46.0)
		tr.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.pivot_offset = Vector2(23.0, 23.0)
		heart_row.add_child(tr)
		_heart_rects.append(tr)

	# 2. Resources Row (Coins + Crossbow Quiver + Tools)
	var res_row := HBoxContainer.new()
	res_row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	res_row.add_theme_constant_override("separation", 10)
	stack.add_child(res_row)

	# Coin plaque
	var coin_plaque := _make_plaque(Vector2(130.0, 50.0))
	res_row.add_child(coin_plaque)
	var coin_hb := HBoxContainer.new()
	coin_hb.position = Vector2(20.0, 4.0)
	coin_hb.add_theme_constant_override("separation", 6)
	coin_plaque.add_child(coin_hb)
	var coin_icon := TextureRect.new()
	coin_icon.texture = load("res://assets/ui/hud_icon_coin.png") as Texture2D
	coin_icon.custom_minimum_size = Vector2(34.0, 34.0)
	coin_icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	coin_hb.add_child(coin_icon)
	_coin_label = _make_ink_label("x00", 22)
	coin_hb.add_child(_coin_label)

	# Crossbow bolt quiver plaque
	_bolt_plaque = _make_plaque(Vector2(174.0, 50.0))
	_bolt_plaque.pivot_offset = Vector2(87.0, 25.0)
	res_row.add_child(_bolt_plaque)
	var bolt_hb := HBoxContainer.new()
	bolt_hb.position = Vector2(18.0, 4.0)
	bolt_hb.add_theme_constant_override("separation", 6)
	_bolt_plaque.add_child(bolt_hb)
	var bolt_icon := TextureRect.new()
	bolt_icon.texture = load("res://assets/ui/hud_icon_bolt.png") as Texture2D
	bolt_icon.custom_minimum_size = Vector2(32.0, 32.0)
	bolt_icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	bolt_hb.add_child(bolt_icon)
	var bolt_vbox := VBoxContainer.new()
	bolt_vbox.add_theme_constant_override("separation", 1)
	bolt_hb.add_child(bolt_vbox)
	_bolt_label = _make_ink_label("5/5", 18)
	bolt_vbox.add_child(_bolt_label)
	var pips_hb := HBoxContainer.new()
	pips_hb.add_theme_constant_override("separation", 4)
	bolt_vbox.add_child(pips_hb)
	for i in range(5):
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(14.0, 6.0)
		pip.color = Color(0.76, 0.28, 0.22)
		pips_hb.add_child(pip)
		_bolt_pips.append(pip)

	# Tools plaque (Machete + Flashlight)
	var tool_plaque := _make_plaque(Vector2(178.0, 50.0))
	res_row.add_child(tool_plaque)
	var tool_hb := HBoxContainer.new()
	tool_hb.position = Vector2(20.0, 5.0)
	tool_hb.add_theme_constant_override("separation", 9)
	tool_plaque.add_child(tool_hb)

	var mach_icon := TextureRect.new()
	mach_icon.texture = load("res://assets/ui/hud_icon_machete.png") as Texture2D
	mach_icon.custom_minimum_size = Vector2(30.0, 30.0)
	mach_icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	tool_hb.add_child(mach_icon)
	_machete_label = _make_ink_label("J", 16)
	tool_hb.add_child(_machete_label)

	_flashlight_icon = TextureRect.new()
	_flashlight_icon.texture = _tex_fl_off
	_flashlight_icon.custom_minimum_size = Vector2(32.0, 32.0)
	_flashlight_icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	tool_hb.add_child(_flashlight_icon)
	_flashlight_label = _make_ink_label("F", 16)
	tool_hb.add_child(_flashlight_label)

	# 3. Tilted Stage Banner (homage to reference screenshot!)
	var stage_plaque := _make_plaque(Vector2(436.0, 46.0))
	stage_plaque.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	stage_plaque.rotation_degrees = -1.3
	stage_plaque.pivot_offset = Vector2(0.0, 23.0)
	stack.add_child(stage_plaque)
	_stage_label = _make_ink_label("STAGE 1-1: JUNGLE THRESHOLD", 17)
	_stage_label.anchor_left = 0.0
	_stage_label.anchor_top = 0.0
	_stage_label.anchor_right = 1.0
	_stage_label.anchor_bottom = 1.0
	_stage_label.offset_left = 24.0
	_stage_label.offset_right = -24.0
	_stage_label.offset_top = 4.0
	_stage_label.offset_bottom = -8.0
	stage_plaque.add_child(_stage_label)


func _build_toast() -> void:
	_toast_panel = _make_plaque(Vector2(700.0, 62.0))
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.anchor_top = 1.0
	_toast_panel.anchor_bottom = 1.0
	_toast_panel.offset_left = -350.0
	_toast_panel.offset_right = 350.0
	_toast_panel.offset_top = -94.0
	_toast_panel.offset_bottom = -32.0
	_toast_panel.visible = false
	add_child(_toast_panel)

	_toast_label = _make_ink_label("", 17)
	_toast_label.anchor_left = 0.0
	_toast_label.anchor_top = 0.0
	_toast_label.anchor_right = 1.0
	_toast_label.anchor_bottom = 1.0
	_toast_label.offset_left = 26.0
	_toast_label.offset_right = -26.0
	_toast_label.offset_top = 6.0
	_toast_label.offset_bottom = -10.0
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_panel.add_child(_toast_label)


func _build_overlay_plaque() -> void:
	_overlay_panel = _make_plaque(Vector2(640.0, 256.0))
	_overlay_panel.anchor_left = 0.5
	_overlay_panel.anchor_right = 0.5
	_overlay_panel.anchor_top = 0.5
	_overlay_panel.anchor_bottom = 0.5
	_overlay_panel.offset_left = -320.0
	_overlay_panel.offset_right = 320.0
	_overlay_panel.offset_top = -128.0
	_overlay_panel.offset_bottom = 128.0
	_overlay_panel.visible = false
	add_child(_overlay_panel)

	var vb := VBoxContainer.new()
	vb.anchor_left = 0.0
	vb.anchor_top = 0.0
	vb.anchor_right = 1.0
	vb.anchor_bottom = 1.0
	vb.offset_left = 34.0
	vb.offset_right = -34.0
	vb.offset_top = 24.0
	vb.offset_bottom = -28.0
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	_overlay_panel.add_child(vb)

	_overlay_title = _make_ink_label("ANCIENT IDOL UNCOVERED!", 26, Color(0.45, 0.24, 0.08))
	_overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(_overlay_title)

	_overlay_sub = _make_ink_label("Press [R] to Play Again", 17)
	_overlay_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(_overlay_sub)

	var btn := Button.new()
	btn.text = "PLAY AGAIN"
	btn.custom_minimum_size = Vector2(200.0, 44.0)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(func():
		hide_overlay()
		restart_requested.emit()
	)
	vb.add_child(btn)


func _build_shutters() -> void:
	# Crafted dark-cardboard iris wipe transition centered around Daniel
	_iris_rect = ColorRect.new()
	_iris_rect.name = "IrisWipe"
	_iris_rect.anchor_left = 0.0
	_iris_rect.anchor_top = 0.0
	_iris_rect.anchor_right = 1.0
	_iris_rect.anchor_bottom = 1.0
	_iris_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_iris_rect.visible = false

	var sh := Shader.new()
	sh.code = """shader_type canvas_item;

uniform float iris_radius = 1.5;
uniform vec2 iris_center = vec2(0.5, 0.5);
uniform float aspect = 1.7778;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.12);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 d = UV - iris_center;
	d.x *= aspect;
	float dist = length(d);
	float edge = smoothstep(iris_radius - 0.014, iris_radius + 0.012, dist);
	float ring = smoothstep(iris_radius + 0.036, iris_radius + 0.008, dist) * smoothstep(iris_radius - 0.016, iris_radius + 0.008, dist);
	float grain = (hash21(floor(UV * 260.0)) - 0.5) * 0.045;
	vec3 card_col = vec3(0.20, 0.13, 0.08) + vec3(grain);
	vec3 ink_col = vec3(0.08, 0.05, 0.03);
	vec3 col = mix(card_col, ink_col, ring * 0.72);
	float alpha = clamp(edge + ring * 0.45, 0.0, 1.0);
	COLOR = vec4(col, alpha);
}
"""
	_iris_mat = ShaderMaterial.new()
	_iris_mat.shader = sh
	_iris_mat.set_shader_parameter("iris_radius", 1.5)
	_iris_mat.set_shader_parameter("iris_center", Vector2(0.5, 0.5))
	_iris_mat.set_shader_parameter("aspect", 1.7778)
	_iris_rect.material = _iris_mat
	add_child(_iris_rect)


func _build_debug_menu() -> void:
	_debug_panel = _make_plaque(Vector2(576.0, 600.0))
	_debug_panel.name = "DebugRoomMenu"
	_debug_panel.anchor_left = 0.5
	_debug_panel.anchor_right = 0.5
	_debug_panel.anchor_top = 0.5
	_debug_panel.anchor_bottom = 0.5
	_debug_panel.offset_left = -288.0
	_debug_panel.offset_right = 288.0
	_debug_panel.offset_top = -300.0
	_debug_panel.offset_bottom = 300.0
	_debug_panel.visible = false
	add_child(_debug_panel)

	var vb := VBoxContainer.new()
	vb.anchor_left = 0.0
	vb.anchor_top = 0.0
	vb.anchor_right = 1.0
	vb.anchor_bottom = 1.0
	vb.offset_left = 32.0
	vb.offset_right = -32.0
	vb.offset_top = 22.0
	vb.offset_bottom = -28.0
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	_debug_panel.add_child(vb)

	var title := _make_ink_label("DEBUG — JUMP TO STAGE (^)", 22, Color(0.32, 0.16, 0.06))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	vb.add_child(grid)

	var rooms := [
		["room_00", "1-0  Jungle Arrival"],
		["room_01", "1-1  Jungle Threshold"],
		["room_02", "1-2  Temple Canopy"],
		["room_02b", "1-3  Canopy Ascent"],
		["room_02c", "1-4  Canopy Slide"],
		["room_03", "1-5  Echoing Caverns"],
		["room_03b", "1-6  Sunken Well"],
		["room_03c", "1-7  Underground Rapids"],
		["room_04", "1-8  Ancient Aqueduct"],
		["room_04b", "1-9  Flooded Catacombs"],
		["room_05", "1-10 Sunken Catacombs"],
		["room_06", "1-11 The Sun Sanctum"],
		["room_07", "1-12 Temple Escape"],
	]
	for entry in rooms:
		var rid := str(entry[0])
		var rlabel := str(entry[1])
		var btn := Button.new()
		btn.text = rlabel
		btn.custom_minimum_size = Vector2(236.0, 48.0)
		btn.add_theme_font_size_override("font_size", 15)
		btn.pressed.connect(func():
			set_debug_menu_visible(false)
			debug_jump_requested.emit(rid)
		)
		grid.add_child(btn)

	var close_btn := Button.new()
	close_btn.text = "CLOSE (^ / ESC)"
	close_btn.custom_minimum_size = Vector2(200.0, 40.0)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(func(): set_debug_menu_visible(false))
	vb.add_child(close_btn)


func toggle_debug_menu() -> void:
	set_debug_menu_visible(not is_debug_open)


func set_debug_menu_visible(show: bool) -> void:
	is_debug_open = show
	if _debug_panel != null:
		_debug_panel.visible = show


func set_iris_center(uv: Vector2) -> void:
	if _iris_mat == null:
		return
	var clamped := Vector2(clampf(uv.x, 0.12, 0.88), clampf(uv.y, 0.15, 0.85))
	_iris_mat.set_shader_parameter("iris_center", clamped)
	var vp_sz := get_viewport().get_visible_rect().size
	if vp_sz.y > 0.0:
		_iris_mat.set_shader_parameter("aspect", vp_sz.x / vp_sz.y)


func _build_title_overlay() -> void:
	_title_root = Control.new()
	_title_root.name = "TitleOverlay"
	_title_root.anchor_left = 0.0
	_title_root.anchor_top = 0.0
	_title_root.anchor_right = 1.0
	_title_root.anchor_bottom = 1.0
	_title_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_title_root.visible = false
	add_child(_title_root)

	# Larger heroic cardboard cutout of Danger Daniel standing beside the title banner
	_title_hero = TextureRect.new()
	_title_hero.name = "TitleHeroDaniel"
	_title_hero.texture = load("res://assets/ui/title_hero_daniel.png") as Texture2D
	_title_hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_title_hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_title_hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_hero.anchor_left = 0.5
	_title_hero.anchor_right = 0.5
	_title_hero.anchor_top = 0.5
	_title_hero.anchor_bottom = 0.5
	_title_hero.offset_left = -622.0
	_title_hero.offset_right = -212.0
	_title_hero.offset_top = -246.0
	_title_hero.offset_bottom = 248.0
	_title_hero.pivot_offset = Vector2(205.0, 440.0)
	_title_root.add_child(_title_hero)

	# Crafted cardboard title emblem hanging over the sunlit live diorama
	_title_card = TextureRect.new()
	_title_card.name = "TitleBannerCard"
	_title_card.texture = load("res://assets/ui/title_banner.png") as Texture2D
	_title_card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_title_card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_title_card.anchor_left = 0.5
	_title_card.anchor_right = 0.5
	_title_card.anchor_top = 0.5
	_title_card.anchor_bottom = 0.5
	_title_card.offset_left = -201.0
	_title_card.offset_right = 539.0
	_title_card.offset_top = -228.0
	_title_card.offset_bottom = 46.0
	_title_card.pivot_offset = Vector2(370.0, 137.0)
	_title_root.add_child(_title_card)

	_title_main_lbl = Label.new()
	_title_main_lbl.name = "TitleMainLabel"
	_title_main_lbl.text = "DANGER DANIEL"
	_title_main_lbl.position = Vector2(74.0, 80.0)
	_title_main_lbl.size = Vector2(592.0, 102.0)
	_title_main_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_main_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_main_lbl.add_theme_font_size_override("font_size", 54)
	_title_main_lbl.add_theme_color_override("font_color", Color(0.24, 0.13, 0.06))
	_title_main_lbl.add_theme_color_override("font_outline_color", Color(0.98, 0.87, 0.58, 0.92))
	_title_main_lbl.add_theme_constant_override("outline_size", 5)
	_title_main_lbl.add_theme_color_override("font_shadow_color", Color(0.14, 0.08, 0.03, 0.48))
	_title_main_lbl.add_theme_constant_override("shadow_offset_x", 3)
	_title_main_lbl.add_theme_constant_override("shadow_offset_y", 4)
	_title_card.add_child(_title_main_lbl)

	_title_sub_lbl = Label.new()
	_title_sub_lbl.name = "TitleSubLabel"
	_title_sub_lbl.text = "SECRETS OF XOCHITLAN"
	_title_sub_lbl.position = Vector2(110.0, 190.0)
	_title_sub_lbl.size = Vector2(520.0, 44.0)
	_title_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_sub_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_sub_lbl.add_theme_font_size_override("font_size", 22)
	_title_sub_lbl.add_theme_color_override("font_color", Color(0.99, 0.90, 0.64))
	_title_sub_lbl.add_theme_color_override("font_outline_color", Color(0.16, 0.09, 0.04))
	_title_sub_lbl.add_theme_constant_override("outline_size", 4)
	_title_card.add_child(_title_sub_lbl)

	# Crafted start button plaque below the banner
	_title_btn_plaque = _make_plaque(Vector2(380.0, 62.0))
	_title_btn_plaque.name = "TitleStartPlaque"
	_title_btn_plaque.anchor_left = 0.5
	_title_btn_plaque.anchor_right = 0.5
	_title_btn_plaque.anchor_top = 0.5
	_title_btn_plaque.anchor_bottom = 0.5
	_title_btn_plaque.offset_left = -21.0
	_title_btn_plaque.offset_right = 359.0
	_title_btn_plaque.offset_top = 74.0
	_title_btn_plaque.offset_bottom = 136.0
	_title_btn_plaque.pivot_offset = Vector2(190.0, 31.0)
	_title_root.add_child(_title_btn_plaque)

	_title_btn = Button.new()
	_title_btn.name = "StartExpeditionButton"
	_title_btn.text = "START EXPEDITION  •  ENTER"
	_title_btn.flat = true
	_title_btn.anchor_left = 0.0
	_title_btn.anchor_top = 0.0
	_title_btn.anchor_right = 1.0
	_title_btn.anchor_bottom = 1.0
	_title_btn.offset_bottom = -6.0
	_title_btn.add_theme_font_size_override("font_size", 21)
	_title_btn.add_theme_color_override("font_color", Color(0.22, 0.12, 0.06))
	_title_btn.add_theme_color_override("font_hover_color", Color(0.55, 0.24, 0.06))
	_title_btn.add_theme_color_override("font_pressed_color", Color(0.36, 0.14, 0.04))
	_title_btn.add_theme_color_override("font_outline_color", Color(0.97, 0.88, 0.66, 0.8))
	_title_btn.add_theme_constant_override("outline_size", 2)
	_title_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_title_btn.pressed.connect(func():
		if is_title_active:
			var mode := InputPrompts.Mode.TOUCH if (Time.get_ticks_msec() - _last_touch_ms) < 450 else InputPrompts.Mode.KEYBOARD
			title_start_requested.emit(mode)
	)
	_title_btn_plaque.add_child(_title_btn)

	_title_credit_lbl = Label.new()
	_title_credit_lbl.name = "TitleCreditLabel"
	_title_credit_lbl.text = "A Jens Andreas Broecher Game  •  jabro.games"
	_title_credit_lbl.anchor_left = 0.5
	_title_credit_lbl.anchor_right = 0.5
	_title_credit_lbl.anchor_top = 0.5
	_title_credit_lbl.anchor_bottom = 0.5
	_title_credit_lbl.offset_left = -61.0
	_title_credit_lbl.offset_right = 399.0
	_title_credit_lbl.offset_top = 152.0
	_title_credit_lbl.offset_bottom = 178.0
	_title_credit_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_credit_lbl.add_theme_font_size_override("font_size", 13)
	_title_credit_lbl.add_theme_color_override("font_color", Color(0.98, 0.93, 0.80, 0.92))
	_title_credit_lbl.add_theme_color_override("font_outline_color", Color(0.18, 0.11, 0.06, 0.90))
	_title_credit_lbl.add_theme_constant_override("outline_size", 3)
	_title_root.add_child(_title_credit_lbl)

	# Subtle bottom controls strip showing all supported input methods!
	_title_hint_lbl = Label.new()
	_title_hint_lbl.name = "TitleControlsHint"
	_title_hint_lbl.text = "KEYBOARD (ENTER)  •  GAMEPAD ([A] / START)  •  TOUCH (TAP TO PLAY)"
	_title_hint_lbl.anchor_left = 0.5
	_title_hint_lbl.anchor_right = 0.5
	_title_hint_lbl.anchor_top = 1.0
	_title_hint_lbl.anchor_bottom = 1.0
	_title_hint_lbl.offset_left = -460.0
	_title_hint_lbl.offset_right = 460.0
	_title_hint_lbl.offset_top = -46.0
	_title_hint_lbl.offset_bottom = -16.0
	_title_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_hint_lbl.add_theme_font_size_override("font_size", 15)
	_title_hint_lbl.add_theme_color_override("font_color", Color(0.98, 0.93, 0.80))
	_title_hint_lbl.add_theme_color_override("font_outline_color", Color(0.18, 0.11, 0.06, 0.92))
	_title_hint_lbl.add_theme_constant_override("outline_size", 4)
	_title_root.add_child(_title_hint_lbl)


func _build_touch_controls() -> void:
	_touch_root = Control.new()
	_touch_root.name = "TouchControls"
	_touch_root.anchor_left = 0.0
	_touch_root.anchor_top = 0.0
	_touch_root.anchor_right = 1.0
	_touch_root.anchor_bottom = 1.0
	_touch_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_root.visible = false
	add_child(_touch_root)

	# Bottom-left movement / climb / duck pad
	var dpad_base := Vector2(28.0, -206.0)
	_make_touch_pad("TouchLeft", "◀", ["move_left"], 0.0, 1.0, dpad_base + Vector2(0.0, 68.0), Vector2(82.0, 74.0))
	_make_touch_pad("TouchRight", "▶", ["move_right"], 0.0, 1.0, dpad_base + Vector2(102.0, 68.0), Vector2(82.0, 74.0))
	_make_touch_pad("TouchUp", "▲", ["aim_up"], 0.0, 1.0, dpad_base + Vector2(51.0, 0.0), Vector2(82.0, 62.0))
	_make_touch_pad("TouchDown", "▼", ["crouch", "aim_down"], 0.0, 1.0, dpad_base + Vector2(51.0, 134.0), Vector2(82.0, 62.0))

	# Bottom-right action pads
	_make_touch_pad("TouchJump", "JUMP", ["jump"], 1.0, 1.0, Vector2(-118.0, -108.0), Vector2(96.0, 84.0))
	_make_touch_pad("TouchSlash", "SLASH", ["attack_machete"], 1.0, 1.0, Vector2(-224.0, -108.0), Vector2(96.0, 84.0))
	_make_touch_pad("TouchBolt", "BOLT", ["shoot_crossbow"], 1.0, 1.0, Vector2(-170.0, -196.0), Vector2(96.0, 74.0))
	_make_touch_pad("TouchLight", "LIGHT", ["toggle_flashlight"], 1.0, 1.0, Vector2(-276.0, -196.0), Vector2(92.0, 74.0))


func _make_touch_pad(pad_name: String, label_text: String, actions: Array, anchor_x: float, anchor_y: float, offset_xy: Vector2, pad_size: Vector2) -> NinePatchRect:
	var plaque := _make_plaque(pad_size)
	plaque.name = pad_name
	plaque.anchor_left = anchor_x
	plaque.anchor_right = anchor_x
	plaque.anchor_top = anchor_y
	plaque.anchor_bottom = anchor_y
	plaque.offset_left = offset_xy.x
	plaque.offset_top = offset_xy.y
	plaque.offset_right = offset_xy.x + pad_size.x
	plaque.offset_bottom = offset_xy.y + pad_size.y
	plaque.modulate = Color(1.0, 1.0, 1.0, 0.86)
	plaque.mouse_filter = Control.MOUSE_FILTER_STOP
	_touch_root.add_child(plaque)

	var btn := Button.new()
	btn.text = label_text
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.anchor_left = 0.0
	btn.anchor_top = 0.0
	btn.anchor_right = 1.0
	btn.anchor_bottom = 1.0
	btn.offset_bottom = -6.0
	btn.add_theme_font_size_override("font_size", 18)
	btn.add_theme_color_override("font_color", Color(0.20, 0.12, 0.06))
	btn.add_theme_color_override("font_outline_color", Color(0.96, 0.88, 0.68, 0.82))
	btn.add_theme_constant_override("outline_size", 2)
	btn.button_down.connect(func(): _set_touch_actions(actions, true, plaque))
	btn.button_up.connect(func(): _set_touch_actions(actions, false, plaque))
	btn.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventScreenTouch:
			var te := ev as InputEventScreenTouch
			_set_touch_actions(actions, te.pressed, plaque)
	)
	plaque.add_child(btn)
	return plaque


func _set_touch_actions(actions: Array, pressed: bool, plaque: Control) -> void:
	for a in actions:
		var act := str(a)
		if pressed:
			if not _touch_pressed_actions.get(act, false):
				_touch_pressed_actions[act] = true
				Input.action_press(act)
		else:
			if _touch_pressed_actions.get(act, false):
				_touch_pressed_actions[act] = false
				Input.action_release(act)
	if is_instance_valid(plaque):
		plaque.modulate = Color(1.0, 0.94, 0.78, 1.0) if pressed else Color(1.0, 1.0, 1.0, 0.86)


func set_touch_controls_visible(show_pads: bool) -> void:
	if _touch_root == null:
		return
	_touch_root.visible = show_pads
	if not show_pads:
		_release_all_touch_actions()


func _release_all_touch_actions() -> void:
	for act in _touch_pressed_actions.keys():
		if _touch_pressed_actions[act]:
			Input.action_release(str(act))
		_touch_pressed_actions[act] = false


func _exit_tree() -> void:
	_release_all_touch_actions()


func refresh_input_prompts() -> void:
	if _machete_label != null:
		_machete_label.text = InputPrompts.format_hint("{MACHETE_SHORT}")
	if _flashlight_label != null and not _flashlight_on_state:
		_flashlight_label.text = InputPrompts.format_hint("{FLASHLIGHT_SHORT}")
	if _overlay_panel != null and _overlay_panel.visible:
		if _last_overlay_mode == "victory":
			_overlay_sub.text = InputPrompts.format_hint("Escaped the Sun Temple with the Golden Idol!  •  Coins: %d\nPress {RESTART} to Replay") % _last_overlay_coins
		elif _last_overlay_mode == "gameover":
			_overlay_sub.text = InputPrompts.format_hint("Press {RESTART} to Retry the Expedition")
	if not is_title_active:
		set_touch_controls_visible(InputPrompts.mode == InputPrompts.Mode.TOUCH)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		_last_touch_ms = Time.get_ticks_msec()
		if not is_title_active and _touch_root != null and not _touch_root.visible:
			InputPrompts.set_mode(InputPrompts.Mode.TOUCH, get_tree())
			return

	if not is_title_active:
		return

	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		get_viewport().set_input_as_handled()
		title_start_requested.emit(InputPrompts.Mode.TOUCH)
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index in [JOY_BUTTON_A, JOY_BUTTON_START, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y]:
			get_viewport().set_input_as_handled()
			title_start_requested.emit(InputPrompts.Mode.GAMEPAD)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			get_viewport().set_input_as_handled()
			title_start_requested.emit(InputPrompts.Mode.KEYBOARD)


func show_title_screen() -> void:
	if _title_tween != null and _title_tween.is_valid():
		_title_tween.kill()
	is_title_active = true
	_title_time = 0.0
	_title_root.visible = true
	_title_root.modulate = Color.WHITE
	if _title_hero != null:
		_title_hero.offset_left = -622.0
		_title_hero.offset_right = -212.0
		_title_hero.offset_top = -246.0
		_title_hero.offset_bottom = 248.0
		_title_hero.rotation_degrees = 0.0
		_title_hero.modulate = Color.WHITE
	_title_card.offset_left = -201.0
	_title_card.offset_right = 539.0
	_title_card.offset_top = -228.0
	_title_card.offset_bottom = 46.0
	_title_card.rotation_degrees = 0.0
	_title_card.modulate = Color.WHITE
	_title_btn_plaque.offset_left = -21.0
	_title_btn_plaque.offset_right = 359.0
	_title_btn_plaque.offset_top = 74.0
	_title_btn_plaque.offset_bottom = 136.0
	_title_btn_plaque.scale = Vector2.ONE
	_title_btn_plaque.modulate = Color.WHITE
	_title_hint_lbl.modulate = Color.WHITE
	if _title_credit_lbl != null:
		_title_credit_lbl.modulate = Color.WHITE
	if _hud_stack != null:
		_hud_stack.visible = false
		_hud_stack.modulate = Color(1.0, 1.0, 1.0, 0.0)
	set_touch_controls_visible(false)


func dismiss_title_screen() -> void:
	if _title_tween != null and _title_tween.is_valid():
		_title_tween.kill()
	is_title_active = false
	SfxManager.play_sound("paper_fold", 0.06, -4.0)
	SfxManager.play_sound("cardboard_pop", 0.06, -5.0)
	_title_tween = create_tween()
	_title_tween.set_parallel(true)
	if _title_hero != null:
		_title_tween.tween_property(_title_hero, "offset_left", -1072.0, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		_title_tween.tween_property(_title_hero, "offset_right", -662.0, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		_title_tween.tween_property(_title_hero, "rotation_degrees", -12.0, 0.42)
		_title_tween.tween_property(_title_hero, "modulate:a", 0.0, 0.32).set_delay(0.10)
	_title_tween.tween_property(_title_card, "offset_top", -488.0, 0.44).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_title_tween.tween_property(_title_card, "offset_bottom", -214.0, 0.44).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_title_tween.tween_property(_title_card, "rotation_degrees", -4.0, 0.44)
	_title_tween.tween_property(_title_card, "modulate:a", 0.0, 0.34).set_delay(0.10)
	_title_tween.tween_property(_title_btn_plaque, "offset_top", 128.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_title_tween.tween_property(_title_btn_plaque, "offset_bottom", 190.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_title_tween.tween_property(_title_btn_plaque, "modulate:a", 0.0, 0.24)
	_title_tween.tween_property(_title_hint_lbl, "modulate:a", 0.0, 0.22)
	if _title_credit_lbl != null:
		_title_tween.tween_property(_title_credit_lbl, "modulate:a", 0.0, 0.22)
	if _hud_stack != null:
		_hud_stack.visible = true
		_hud_stack.position.y = -26.0
		_hud_stack.modulate = Color(1.0, 1.0, 1.0, 0.0)
		_title_tween.tween_property(_hud_stack, "position:y", 18.0, 0.38).set_delay(0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_title_tween.tween_property(_hud_stack, "modulate:a", 1.0, 0.32).set_delay(0.16)
	_title_tween.chain().tween_callback(func():
		if is_instance_valid(_title_root):
			_title_root.visible = false
	)


func force_hide_title_screen() -> void:
	if _title_tween != null and _title_tween.is_valid():
		_title_tween.kill()
	is_title_active = false
	if is_instance_valid(_title_root):
		_title_root.visible = false
	if _hud_stack != null:
		_hud_stack.visible = true
		_hud_stack.position.y = 18.0
		_hud_stack.modulate = Color.WHITE


func _process(delta: float) -> void:
	if is_title_active:
		_title_time += delta
		if _title_hero != null:
			_title_hero.rotation_degrees = sin(_title_time * 1.15) * 1.6
		if _title_card != null:
			_title_card.rotation_degrees = sin(_title_time * 1.4) * 1.0
		if _title_btn_plaque != null:
			var s := 1.0 + sin(_title_time * 3.2) * 0.035
			_title_btn_plaque.scale = Vector2(s, s)
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false


func set_stage_title(title: String) -> void:
	if _stage_label != null:
		_stage_label.text = title


func update_hp(hp: int, max_hp: int) -> void:
	for i in range(_heart_rects.size()):
		var r := _heart_rects[i]
		r.visible = i < max_hp
		var new_tex := _tex_heart_full if i < hp else _tex_heart_empty
		if r.texture != new_tex:
			r.texture = new_tex
			var tw := create_tween()
			tw.tween_property(r, "scale", Vector2(1.24, 1.24), 0.08)
			tw.tween_property(r, "scale", Vector2.ONE, 0.14)


func update_coins(coins: int) -> void:
	if _coin_label != null:
		_coin_label.text = "x%02d" % coins


func update_bolts(bolts: int, max_bolts: int) -> void:
	if _bolt_label != null:
		_bolt_label.text = "%d/%d" % [bolts, max_bolts]
	for i in range(_bolt_pips.size()):
		var pip := _bolt_pips[i]
		pip.visible = i < max_bolts
		pip.color = Color(0.76, 0.28, 0.22) if i < bolts else Color(0.45, 0.36, 0.28, 0.55)
	if _bolt_plaque != null:
		var tw := create_tween()
		tw.tween_property(_bolt_plaque, "scale", Vector2(1.08, 1.08), 0.06)
		tw.tween_property(_bolt_plaque, "scale", Vector2.ONE, 0.12)


func update_flashlight(is_on: bool) -> void:
	_flashlight_on_state = is_on
	if _flashlight_icon != null:
		_flashlight_icon.texture = _tex_fl_on if is_on else _tex_fl_off
	if _flashlight_label != null:
		_flashlight_label.text = "ON" if is_on else InputPrompts.format_hint("{FLASHLIGHT_SHORT}")
		_flashlight_label.add_theme_color_override(
			"font_color",
			Color(0.84, 0.48, 0.05) if is_on else Color(0.26, 0.18, 0.12)
		)


func flash_empty_quiver() -> void:
	show_toast("NO BOLTS LEFT — RETRIEVE STUCK BOLTS!", 2.2)
	if _bolt_plaque == null:
		return
	var tw := create_tween()
	tw.tween_property(_bolt_plaque, "modulate", Color(1.0, 0.58, 0.50), 0.07)
	tw.tween_property(_bolt_plaque, "rotation_degrees", -6.0, 0.05)
	tw.tween_property(_bolt_plaque, "rotation_degrees", 6.0, 0.06)
	tw.tween_property(_bolt_plaque, "rotation_degrees", 0.0, 0.06)
	tw.tween_property(_bolt_plaque, "modulate", Color.WHITE, 0.16)


func show_toast(msg: String, duration: float = 2.6) -> void:
	if _toast_label == null or _toast_panel == null:
		return
	_toast_label.text = msg
	_toast_panel.visible = true
	_toast_timer = duration


func show_victory(coins: int) -> void:
	_last_overlay_mode = "victory"
	_last_overlay_coins = coins
	_overlay_title.text = "WORLD 1 COMPLETE!"
	_overlay_sub.text = InputPrompts.format_hint("Escaped the Sun Temple with the Golden Idol!  •  Coins: %d\nPress {RESTART} to Replay") % coins
	_pop_overlay()


func show_game_over() -> void:
	_last_overlay_mode = "gameover"
	_overlay_title.text = "ADVENTURER FALLEN"
	_overlay_sub.text = InputPrompts.format_hint("Press {RESTART} to Retry the Expedition")
	_pop_overlay()


func _pop_overlay() -> void:
	_overlay_panel.pivot_offset = _overlay_panel.size * 0.5
	_overlay_panel.scale = Vector2(0.76, 0.76)
	_overlay_panel.visible = true
	var tw := create_tween()
	tw.tween_property(_overlay_panel, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func hide_overlay() -> void:
	_overlay_panel.visible = false


func play_shutter_close() -> void:
	if _iris_rect == null or _iris_mat == null:
		return
	var vp_sz := get_viewport().get_visible_rect().size
	if vp_sz.y > 0.0:
		_iris_mat.set_shader_parameter("aspect", vp_sz.x / vp_sz.y)
	_iris_rect.visible = true
	_iris_mat.set_shader_parameter("iris_radius", 1.45)
	var tw := create_tween()
	tw.tween_method(func(r: float): _iris_mat.set_shader_parameter("iris_radius", r), 1.45, 0.0, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished


func play_shutter_open() -> void:
	if _iris_rect == null or _iris_mat == null:
		return
	var vp_sz := get_viewport().get_visible_rect().size
	if vp_sz.y > 0.0:
		_iris_mat.set_shader_parameter("aspect", vp_sz.x / vp_sz.y)
	_iris_rect.visible = true
	_iris_mat.set_shader_parameter("iris_radius", 0.0)
	var tw := create_tween()
	tw.tween_method(func(r: float): _iris_mat.set_shader_parameter("iris_radius", r), 0.0, 1.45, 0.40).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished
	_iris_rect.visible = false
