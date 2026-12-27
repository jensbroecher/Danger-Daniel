class_name CardboardMaterials
extends RefCounted

## Cached factory for PBR matte cardboard, corrugated flute edges, temple frieze,
## construction-paper moss, and masking tape StandardMaterial3Ds.

static var _cache: Dictionary = {}
static var _tex_cache: Dictionary = {}


static func _load_tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	var tex: Texture2D = load(path) as Texture2D
	_tex_cache[path] = tex
	return tex


static func clear_cache() -> void:
	_cache.clear()
	_tex_cache.clear()


static func get_cardboard_face_mat(uv_scale: Vector3 = Vector3.ONE, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var tri_scale := Vector3(0.36, 0.36, 0.36)
	var key := "face_%s_%s" % [str(uv_scale), tint.to_html()]
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _load_tex("res://assets/textures/cardboard_face.png")
	mat.albedo_color = tint
	mat.normal_enabled = true
	mat.normal_texture = _load_tex("res://assets/textures/cardboard_face_normal.png")
	mat.normal_scale = 0.72
	mat.roughness = 0.94
	mat.metallic = 0.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = false
	mat.uv1_scale = tri_scale
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache[key] = mat
	return mat


static func get_cardboard_edge_mat(width_meters: float = 2.0, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var u_rep: float = maxf(0.5, snappedf(width_meters * 0.72, 0.25))
	var key := "edge_%.2f_%s" % [u_rep, tint.to_html()]
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _load_tex("res://assets/textures/cardboard_edge.png")
	mat.albedo_color = tint
	mat.normal_enabled = true
	mat.normal_texture = _load_tex("res://assets/textures/cardboard_edge_normal.png")
	mat.normal_scale = 1.05
	mat.roughness = 0.90
	mat.metallic = 0.0
	mat.uv1_scale = Vector3(u_rep, 1.0, 1.0)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache[key] = mat
	return mat


static func get_temple_frieze_mat(uv_scale: Vector3 = Vector3.ONE, dark: bool = false) -> StandardMaterial3D:
	var key := "frieze_%s_%s" % [str(uv_scale), str(dark)]
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	if dark:
		mat.albedo_texture = _load_tex("res://assets/textures/dark_cardboard.png")
		mat.normal_texture = _load_tex("res://assets/textures/dark_cardboard_normal.png")
		mat.normal_scale = 0.85
	else:
		mat.albedo_texture = _load_tex("res://assets/textures/temple_frieze.png")
		mat.normal_texture = _load_tex("res://assets/textures/temple_frieze_normal.png")
		mat.normal_scale = 0.95
	mat.normal_enabled = true
	mat.roughness = 0.93
	mat.metallic = 0.0
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = false
	mat.uv1_scale = Vector3(0.36, 0.36, 0.36)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache[key] = mat
	return mat


static func get_dark_cave_mat(uv_scale: Vector3 = Vector3.ONE) -> StandardMaterial3D:
	return get_temple_frieze_mat(uv_scale, true)


static func get_paper_moss_mat(width_meters: float = 2.0) -> StandardMaterial3D:
	var u_rep: float = maxf(0.5, snappedf(width_meters * 0.42, 0.25))
	var key := "moss_%.2f" % u_rep
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _load_tex("res://assets/textures/paper_moss.png")
	mat.normal_enabled = true
	mat.normal_texture = _load_tex("res://assets/textures/paper_moss_normal.png")
	mat.normal_scale = 0.75
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.4
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.95
	mat.metallic = 0.0
	mat.uv1_scale = Vector3(u_rep, 1.0, 1.0)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache[key] = mat
	return mat


static func get_paper_water_mat(width_meters: float = 4.0) -> StandardMaterial3D:
	var u_rep: float = maxf(0.5, snappedf(width_meters * 0.36, 0.25))
	var key := "water_%.2f" % u_rep
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _load_tex("res://assets/textures/paper_water.png")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.4
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.72
	mat.metallic = 0.05
	mat.uv1_scale = Vector3(u_rep, 1.0, 1.0)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache[key] = mat
	return mat


static func get_opaque_water_mat(is_dark: bool = false) -> StandardMaterial3D:
	var key := "opaque_water_%s" % str(is_dark)
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.05, 0.11, 0.17, 1.0) if is_dark else Color(0.11, 0.24, 0.31, 1.0)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	mat.normal_enabled = true
	mat.normal_texture = _load_tex("res://assets/textures/cardboard_face_normal.png")
	mat.normal_scale = 0.45
	mat.roughness = 0.76
	mat.metallic = 0.04
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = false
	mat.uv1_scale = Vector3(0.28, 0.28, 0.28)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache[key] = mat
	return mat


static func get_masking_tape_mat() -> StandardMaterial3D:
	var key := "masking_tape"
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _load_tex("res://assets/textures/masking_tape.png")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.88
	mat.metallic = 0.0
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache[key] = mat
	return mat


static func get_solid_paper_mat(color: Color, roughness: float = 0.92, emission: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var key := "solid_%s_%.2f_%s_%.2f" % [color.to_html(), roughness, emission.to_html(), emission_energy]
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = 0.0
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = emission_energy
	_cache[key] = mat
	return mat


static func get_portal_depth_mat(is_dark: bool = false) -> ShaderMaterial:
	var key := "portal_depth_%s" % str(is_dark)
	if _cache.has(key):
		return _cache[key]
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_back;

uniform vec3 base_tint : source_color = vec3(0.11, 0.08, 0.05);
uniform vec3 glow_tint : source_color = vec3(0.46, 0.30, 0.14);
uniform float depth_strength = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec3 v_ts = normalize(vec3(
		dot(VIEW, TANGENT),
		dot(VIEW, BINORMAL),
		max(dot(VIEW, NORMAL), 0.22)
	));
	vec2 view_dir = v_ts.xy / v_ts.z;

	vec2 uv0 = (UV - 0.5) * vec2(1.0, 1.38);
	// Deep mysterious background glow at vanishing point
	float breath = 0.88 + 0.12 * sin(TIME * 1.45);
	vec2 core_uv = uv0 - view_dir * 0.28 * depth_strength;
	float core_dist = length(core_uv * vec2(1.25, 0.92));
	float core_glow = exp(-core_dist * 3.1) * breath;
	vec3 col = mix(base_tint * 0.24, glow_tint * 0.88, core_glow);

	// 6 receding layered stone/cardboard archway corridor frames
	for (int i = 6; i >= 1; i--) {
		float d = float(i) * 0.24;
		float fog = exp(-d * 1.15);
		vec2 p = (uv0 - view_dir * d * 0.28 * depth_strength) * (1.0 + d * 0.85);

		// Rectangular temple archway opening with stone lintel
		float half_w = 0.42;
		float half_h = 0.60;
		float inside_x = step(abs(p.x), half_w);
		float inside_y = step(-half_h, p.y) * step(p.y, half_h);
		float inside = inside_x * inside_y;

		// Outer stepped frame silhouette surrounding the opening
		float frame_outer = step(abs(p.x), half_w + 0.22) * step(-half_h - 0.08, p.y) * step(p.y, half_h + 0.22);
		float arch_wall = frame_outer * (1.0 - inside);

		// Subtle carved-paper rim highlight along inner opening cut
		float rim_x = smoothstep(half_w - 0.028, half_w, abs(p.x)) * step(abs(p.x), half_w + 0.028) * inside_y;
		float rim_top = smoothstep(half_h - 0.032, half_h, p.y) * step(p.y, half_h + 0.032) * inside_x;
		float rim = clamp(rim_x + rim_top, 0.0, 1.0);

		// Faint perspective floor band inside the doorway
		float floor_band = smoothstep(-half_h + 0.22, -half_h, p.y) * inside_x;
		float arch_shade = mix(0.28, 1.0, fog) * (0.92 + 0.08 * sin(TIME * 1.1 + float(i) * 0.9));

		vec3 frame_col = mix(base_tint * 0.42, base_tint * 1.95 + glow_tint * 0.22, fog) * arch_shade;
		col = mix(col, frame_col, arch_wall * 0.94);
		col += glow_tint * rim * fog * 0.48;
		col = mix(col, mix(base_tint * 0.65, glow_tint * 0.35, fog), floor_band * 0.26 * fog);
	}

	// Subtle rising paper-dust motes drifting inside the portal depth
	float motes = 0.0;
	for (int m = 0; m < 4; m++) {
		float fm = float(m);
		float mx = sin(TIME * (0.35 + fm * 0.09) + fm * 2.1) * 0.26;
		float my = fract((TIME * (0.06 + fm * 0.018)) + fm * 0.27) * 1.15 - 0.55;
		vec2 mp = uv0 - view_dir * (0.14 + fm * 0.08) - vec2(mx, my);
		float md = length(mp);
		motes += smoothstep(0.030, 0.005, md) * (0.35 + 0.15 * fm);
	}
	col += glow_tint * motes * 0.52;

	// Subtle matte kraft-paper grain
	float grain = (hash21(floor(UV * 190.0)) - 0.5) * 0.045;
	col = max(col + vec3(grain), vec3(0.0));

	// Edge vignette blending smoothly into the physical stone corridor walls
	float vx = smoothstep(0.0, 0.18, UV.x) * smoothstep(1.0, 0.82, UV.x);
	float vy = smoothstep(0.0, 0.14, UV.y) * smoothstep(1.0, 0.84, UV.y);
	float vig = mix(0.28, 1.0, vx * vy);
	col *= vig;

	ALBEDO = col;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	if is_dark:
		mat.set_shader_parameter("base_tint", Color(0.06, 0.09, 0.13))
		mat.set_shader_parameter("glow_tint", Color(0.18, 0.42, 0.48))
	else:
		mat.set_shader_parameter("base_tint", Color(0.16, 0.10, 0.06))
		mat.set_shader_parameter("glow_tint", Color(0.62, 0.38, 0.16))
	mat.set_shader_parameter("depth_strength", 1.0)
	_cache[key] = mat
	return mat
