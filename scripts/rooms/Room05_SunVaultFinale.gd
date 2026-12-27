extends RoomBase

## STAGE 1-11: THE SUN VAULT (Grand Finale!)
## Unique gimmick: Ancient Flashlight-Charged Solar Prisms!
## Shine Danger Daniel's flashlight on all 3 golden prisms to unfold Origami Pop-Up
## Bridges & Stairs, fire converging sunbeams into the High Sun Altar, and bloom
## open the 4-petal Origami Lotus Seal guarding the Golden Paper Sun Idol.

var prisms: Array[SunPrismSwitch] = []
var pop_platforms: Array[OrigamiPopPlatform] = []
var vault_unlocked: bool = false

var _seal_body: StaticBody3D
var _seal_cols: Array[CollisionShape3D] = []
var _seal_petals: Array[Node3D] = []
var _altar_spot: SpotLight3D
var _altar_gems: Array[MeshInstance3D] = []


func _init() -> void:
	room_id = "room_06"
	stage_title = "STAGE 1-11: THE SUN VAULT"
	is_dark_room = true
	cam_min_x = -12.0
	cam_max_x = 12.0
	cam_min_y = 0.0
	cam_max_y = 6.2
	kill_y = -12.0
	spawn_points = {
		"default": Vector3(-18.4, 0.1, 0.0),
		"left": Vector3(-18.4, 0.1, 0.0),
		"right": Vector3(17.5, 5.2, 0.0),
	}


func build_room() -> void:
	var beam_hub := Vector3(0.0, 8.0, 0.0)

	# Tall dark cardboard vault backdrop with carved Mesoamerican sun-face centerpiece
	add_child(CardboardBuilder.make_backdrop_wall(58.0, 26.0, -8.4, true, 0.0, 5.2))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_face_temple.png", Vector3(0.0, 4.2, -5.8), 0.0155, 0.16, false))

	# Outer vault walls (seated cleanly above West Island Y=0.0 and East Gallery Y=4.8!)
	add_child(CardboardBuilder.make_wall(Vector3(1.6, 18.0, 2.4), Vector3(-22.6, 9.02, 0.0), true))
	add_child(CardboardBuilder.make_wall(Vector3(1.6, 13.2, 2.4), Vector3(22.6, 11.42, 0.0), true))

	# --- WEST ENTRANCE ISLAND (X = -23.6 .. -12.6, Y = 0.0) ---
	add_child(CardboardBuilder.make_platform(Vector3(11.0, 2.8, 2.4), Vector3(-18.1, -1.4, 0.0), false, true, true))
	add_child(CardboardBuilder.make_temple_doorway(Vector3(-20.2, 0.0, -0.1), -1, "room_05", "right", true, "<< CATACOMBS"))
	add_child(CardboardBuilder.make_lantern_post(Vector3(-15.2, 0.0, -0.25), false))
	add_child(CardboardBuilder.make_glow_mushrooms(Vector3(-17.8, 0.0, -0.35), 0.95))
	var q_west := QuiverRack.new()
	q_west.position = Vector3(-16.2, 0.0, 0.0)
	add_child(q_west)
	spawn_heart(Vector3(-14.0, 1.05, 0.0))
	add_child(CardboardBuilder.make_thought_zone(Vector3(-17.0, 1.6, 0.0), "Ancient Sun Prisms!\nShine my flashlight ({FLASHLIGHT}) to unfold the vault!", Vector3(6.8, 4.0, 2.0)))

	# --- WEST CHASM (X = -12.6 .. -2.6) ---
	add_child(CardboardBuilder.make_spike_pit(Vector3(-7.6, -2.55, 0.0), 10.0, 1, true))
	add_child(CardboardBuilder.make_platform(Vector3(1.6, 3.2, 1.8), Vector3(-10.0, -1.2, 0.0), false, true, false))
	var pop_1a := _make_pop_platform(Vector3(-6.4, -0.15, 0.0), Vector3(4.6, 0.42, 2.0), 0.0)
	var prism_1 := _make_prism(Vector3(-10.0, 0.4, 0.0), beam_hub, [pop_1a])
	var bat_1 := BatEnemy.new()
	bat_1.position = Vector3(-6.4, 3.4, 0.0)
	add_child(bat_1)
	spawn_coin(Vector3(-7.2, 1.2, 0.0), "r6_c_w1")
	spawn_coin(Vector3(-5.6, 1.2, 0.0), "r6_c_w2")

	# --- CENTRAL SUN DAIS (X = -2.6 .. +7.4, Y = 0.0) ---
	add_child(CardboardBuilder.make_platform(Vector3(10.0, 2.8, 2.4), Vector3(2.4, -1.4, 0.0), false, true, true))
	var q_mid := QuiverRack.new()
	q_mid.position = Vector3(-1.2, 0.0, 0.0)
	add_child(q_mid)
	var hunter := BlowdartHunterEnemy.new()
	hunter.position = Vector3(1.6, 0.05, 0.0)
	hunter.patrol_half_width = 1.6
	add_child(hunter)
	var guardian := GuardianEnemy.new()
	guardian.position = Vector3(4.4, 0.05, 0.0)
	guardian.patrol_half_width = 1.6
	add_child(guardian)

	# --- EAST CHASM (X = +7.4 .. +14.6) & POP-UP ASCENT ---
	add_child(CardboardBuilder.make_spike_pit(Vector3(11.0, -2.55, 0.0), 7.2, 1, true))
	var pop_2a := _make_pop_platform(Vector3(9.0, 1.55, 0.0), Vector3(3.2, 0.42, 2.0), 0.0)
	var pop_2b := _make_pop_platform(Vector3(12.2, 3.25, 0.0), Vector3(3.2, 0.42, 2.0), 0.16)
	var prism_2 := _make_prism(Vector3(6.2, 0.0, 0.0), beam_hub, [pop_2a, pop_2b])
	spawn_coin(Vector3(9.0, 2.85, 0.0), "r6_c_e1")
	spawn_coin(Vector3(12.2, 4.55, 0.0), "r6_c_e2")

	# --- EAST UPPER SUN GALLERY (X = +14.6 .. +23.6, Y = 4.8) ---
	add_child(CardboardBuilder.make_platform(Vector3(9.0, 7.6, 2.4), Vector3(19.1, 1.0, 0.0), false, true, true))
	var hornet := HornetEnemy.new()
	hornet.position = Vector3(16.0, 7.1, 0.0)
	add_child(hornet)
	var vines := VineBarrier.new()
	vines.persist_key = "r6_vines"
	vines.position = Vector3(17.6, 4.8, 0.0)
	add_child(vines)
	var crate := CardboardCrate.new()
	crate.persist_key = "r6_crate"
	crate.coin_count = 3
	crate.drop_heart_if_hurt = true
	crate.position = Vector3(19.6, 4.8, 0.0)
	add_child(crate)
	add_child(CardboardBuilder.make_lantern_post(Vector3(20.6, 4.8, -0.25), true))

	var pop_3a := _make_pop_platform(Vector3(11.4, 5.55, 0.0), Vector3(3.6, 0.42, 2.0), 0.0)
	var pop_3b := _make_pop_platform(Vector3(6.6, 6.25, 0.0), Vector3(3.6, 0.42, 2.0), 0.16)
	var prism_3 := _make_prism(Vector3(15.6, 4.8, 0.0), beam_hub, [pop_3a, pop_3b])
	spawn_coin(Vector3(11.4, 6.9, 0.0), "r6_c_u1")
	spawn_coin(Vector3(6.6, 7.6, 0.0), "r6_c_u2")

	var _unused_refs := [prism_1, prism_2, prism_3]

	# --- HIGH SUN ALTAR (X = 0.0, Y = 6.8) & BLOOMING 4-PETAL ORIGAMI SEAL ---
	add_child(CardboardBuilder.make_platform(Vector3(6.4, 0.85, 2.4), Vector3(0.0, 6.38, 0.0), false, true, true))

	# 3 front sun-gem indicator pips showing how many prisms are charged
	for gx in [-1.0, 0.0, 1.0]:
		var gem := MeshInstance3D.new()
		var gm := BoxMesh.new()
		gm.size = Vector3(0.32, 0.32, 0.14)
		gem.mesh = gm
		gem.position = Vector3(gx, 6.55, 1.26)
		gem.rotation_degrees = Vector3(0.0, 0.0, 45.0)
		var gmat := StandardMaterial3D.new()
		gmat.albedo_color = Color(0.28, 0.22, 0.14)
		gmat.emission_enabled = true
		gmat.emission = Color(1.0, 0.80, 0.26)
		gmat.emission_energy_multiplier = 0.05
		gmat.roughness = 0.35
		gem.material_override = gmat
		gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(gem)
		_altar_gems.append(gem)

	# Hollow side-wall seal cage blocking premature Idol grab WITHOUT overlapping the Idol's center!
	_seal_body = StaticBody3D.new()
	_seal_body.name = "SunVaultSeal"
	_seal_body.collision_layer = CardboardBuilder.WORLD_LAYER
	_seal_body.collision_mask = 0
	for sx in [-1.35, 1.35]:
		var scol := CollisionShape3D.new()
		var sbox := BoxShape3D.new()
		sbox.size = Vector3(0.35, 3.0, 1.8)
		scol.shape = sbox
		scol.position = Vector3(sx, 8.3, 0.0)
		_seal_body.add_child(scol)
		_seal_cols.append(scol)
	add_child(_seal_body)

	# 4 hinged golden origami lotus petals cradling the Idol
	var petal_mat := CardboardMaterials.get_solid_paper_mat(Color(0.96, 0.78, 0.28), 0.56, Color(0.92, 0.68, 0.18), 0.35)
	var petal_specs := [
		{"pos": Vector3(-1.05, 6.82, 0.0), "rot": Vector3(0.0, 0.0, -22.0), "axis": "z", "open": 78.0, "size": Vector3(0.16, 2.55, 1.48)},
		{"pos": Vector3(1.05, 6.82, 0.0), "rot": Vector3(0.0, 0.0, 22.0), "axis": "z", "open": -78.0, "size": Vector3(0.16, 2.55, 1.48)},
		{"pos": Vector3(0.0, 6.82, -0.75), "rot": Vector3(22.0, 0.0, 0.0), "axis": "x", "open": -78.0, "size": Vector3(1.65, 2.55, 0.16)},
		{"pos": Vector3(0.0, 6.82, 0.75), "rot": Vector3(-22.0, 0.0, 0.0), "axis": "x", "open": 78.0, "size": Vector3(1.65, 2.55, 0.16)},
	]
	for spec in petal_specs:
		var pivot := Node3D.new()
		pivot.position = spec["pos"]
		pivot.rotation_degrees = spec["rot"]
		pivot.set_meta("open_axis", spec["axis"])
		pivot.set_meta("open_deg", spec["open"])
		add_child(pivot)

		var pmi := MeshInstance3D.new()
		var pbm := BoxMesh.new()
		var psz: Vector3 = spec["size"]
		pbm.size = psz
		pmi.mesh = pbm
		pmi.position = Vector3(0.0, psz.y * 0.5, 0.0)
		pmi.material_override = petal_mat
		pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		pivot.add_child(pmi)
		_seal_petals.append(pivot)

	# Overhead skylight spotlight that flares bright gold once all 3 prisms connect!
	_altar_spot = SpotLight3D.new()
	_altar_spot.light_color = Color(1.0, 0.90, 0.56)
	_altar_spot.light_energy = 2.2
	_altar_spot.spot_range = 16.0
	_altar_spot.spot_angle = 28.0
	_altar_spot.shadow_enabled = true
	_altar_spot.position = Vector3(0.0, 14.0, 1.4)
	_altar_spot.rotation_degrees = Vector3(-82.0, 0.0, 0.0)
	add_child(_altar_spot)

	spawn_idol(Vector3(0.0, 8.25, 0.0))

	add_cave_proscenium_frame(-22.2, 22.2, 0.42, 12.2)


func _make_pop_platform(pos: Vector3, size: Vector3, delay: float) -> OrigamiPopPlatform:
	var p := OrigamiPopPlatform.new()
	p.position = pos
	p.platform_size = size
	p.is_dark = false
	p.unfold_delay = delay
	add_child(p)
	pop_platforms.append(p)
	return p


func _make_prism(pos: Vector3, target: Vector3, targets: Array[OrigamiPopPlatform]) -> SunPrismSwitch:
	var pr := SunPrismSwitch.new()
	pr.position = pos
	pr.beam_target = target
	pr.linked_platforms = targets
	pr.prism_charged.connect(_on_prism_charged)
	add_child(pr)
	prisms.append(pr)
	return pr


func _on_prism_charged(_prism: SunPrismSwitch) -> void:
	var count := 0
	for p in prisms:
		if p.is_charged:
			count += 1

	for i in range(_altar_gems.size()):
		var gmat := _altar_gems[i].material_override as StandardMaterial3D
		if gmat != null and i < count:
			gmat.albedo_color = Color(1.0, 0.88, 0.34)
			gmat.emission_energy_multiplier = 3.6

	if count >= prisms.size() and not vault_unlocked:
		_unlock_sun_vault()


func _unlock_sun_vault() -> void:
	vault_unlocked = true
	if is_instance_valid(_seal_body):
		_seal_body.collision_layer = 0
	for c in _seal_cols:
		if is_instance_valid(c):
			c.disabled = true

	SfxManager.play_sound("paper_fold", 0.05, -2.5)
	SfxManager.play_sound("cardboard_pop", 0.06, -2.0)

	var tw := create_tween()
	tw.set_parallel(true)
	for pivot in _seal_petals:
		var axis := str(pivot.get_meta("open_axis"))
		var target_deg := float(pivot.get_meta("open_deg"))
		tw.tween_property(pivot, "rotation_degrees:" + axis, target_deg, 0.78).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _altar_spot != null:
		tw.tween_property(_altar_spot, "light_energy", 11.5, 0.65)

	var hud := get_tree().get_first_node_in_group("hud")
	if hud == null and get_tree().current_scene != null:
		hud = get_tree().current_scene.get_node_or_null("CardboardHud")
	if hud != null and hud.has_method("show_toast"):
		hud.call("show_toast", "THE SUN VAULT OPENS — CLAIM THE GOLDEN IDOL!", 4.0)
