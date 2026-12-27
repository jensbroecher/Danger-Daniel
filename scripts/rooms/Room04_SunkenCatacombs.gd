extends RoomBase

## STAGE 1-4: SUNKEN CATACOMBS (Dark subterranean scrolling cardboard ruins — 44m wide!)
## Low ambient lighting makes the player's dynamic shadow-casting Flashlight shine!
## Spiders recoil & origami bats retreat when swept by the beam.
## Ends at the Sanctum Altar holding the Golden Paper Sun Idol!


func _init() -> void:
	room_id = "room_05"
	stage_title = "STAGE 1-10: SUNKEN CATACOMBS"
	is_dark_room = true
	cam_min_x = -12.0
	cam_max_x = 12.0
	cam_min_y = 0.0
	cam_max_y = 0.0
	spawn_points = {
		"default": Vector3(-18.2, 0.1, 0.0),
		"left": Vector3(-18.2, 0.1, 0.0),
		"right": Vector3(17.5, 0.1, 0.0),
	}


func build_room() -> void:
	# Deep carved umber cardboard cave back wall
	add_child(CardboardBuilder.make_backdrop_wall(56.0, 16.0, -8.2, true, 0.0, 3.2))

	# Outer cave walls (seated cleanly above floor platforms)
	add_child(CardboardBuilder.make_wall(Vector3(1.6, 10.0, 2.4), Vector3(-22.2, 5.02, 0.0), true))
	add_child(CardboardBuilder.make_wall(Vector3(1.6, 10.0, 2.4), Vector3(22.2, 5.02, 0.0), true))

	# Entrance platform & doorway back to Flooded Catacombs
	add_child(CardboardBuilder.make_platform(Vector3(11.6, 2.8, 2.4), Vector3(-17.4, -1.4, 0.0), false, true, true))
	add_child(CardboardBuilder.make_temple_doorway(Vector3(-20.0, 0.0, -0.1), -1, "room_04b", "right", true, "<< FLOODED"))
	add_child(CardboardBuilder.make_glow_mushrooms(Vector3(-17.2, 0.0, -0.35), 0.95))
	add_child(CardboardBuilder.make_thought_zone(Vector3(-16.8, 1.5, 0.0), "Pitch black in here...\nTime for my flashlight ({FLASHLIGHT})!", Vector3(6.4, 3.8, 2.0)))

	# Faint entrance torchlight glow so player always sees their spawn immediately
	var entry_light := OmniLight3D.new()
	entry_light.light_color = Color(1.0, 0.78, 0.46)
	entry_light.light_energy = 1.8
	entry_light.omni_range = 6.5
	entry_light.position = Vector3(-18.2, 2.6, 1.4)
	add_child(entry_light)

	# Cave stepping stone pillars & spike pits
	add_child(CardboardBuilder.make_spike_pit(Vector3(-9.2, -2.55, 0.0), 4.6, 1, true))
	add_child(CardboardBuilder.make_platform(Vector3(4.2, 2.8, 2.2), Vector3(-4.8, -1.4, 0.0), false, true, true))

	var spider_1 := SpiderEnemy.new()
	spider_1.position = Vector3(-4.8, 0.05, 0.0)
	spider_1.patrol_half_width = 1.6
	add_child(spider_1)

	add_child(CardboardBuilder.make_spike_pit(Vector3(-0.3, -2.55, 0.0), 4.6, 1, true))
	# Merged continuous East Sanctum platform (eliminates seam flicker!)
	add_child(CardboardBuilder.make_platform(Vector3(21.2, 2.8, 2.4), Vector3(12.6, -1.4, 0.0), false, true, true))

	# Cave origami bats
	var bat_1 := BatEnemy.new()
	bat_1.position = Vector3(-9.0, 3.2, 0.0)
	add_child(bat_1)
	var bat_2 := BatEnemy.new()
	bat_2.position = Vector3(2.8, 3.6, 0.0)
	add_child(bat_2)

	# Vine barrier hiding a heart + coin cache
	var vines := VineBarrier.new()
	vines.persist_key = "r4_vines_cache"
	vines.position = Vector3(4.4, 0.0, 0.0)
	add_child(vines)

	var heart_crate := CardboardCrate.new()
	heart_crate.persist_key = "r4_heart_crate"
	heart_crate.coin_count = 3
	heart_crate.drop_heart_if_hurt = true
	heart_crate.position = Vector3(6.4, 0.0, 0.0)
	add_child(heart_crate)

	# Spare bolt rack before final Guardian
	var quiver := QuiverRack.new()
	quiver.position = Vector3(8.4, 0.0, 0.0)
	add_child(quiver)

	# Ornate exit doorway leading onward to the Sun Vault Finale!
	add_child(CardboardBuilder.make_temple_doorway(Vector3(19.6, 0.0, -0.1), 1, "room_06", "left", true, "SUN VAULT >>"))

	var final_guardian := GuardianEnemy.new()
	final_guardian.position = Vector3(13.6, 0.05, 0.0)
	final_guardian.patrol_half_width = 1.9
	add_child(final_guardian)

	var totem_cat := DartTotemEnemy.new()
	totem_cat.position = Vector3(11.4, 0.05, 0.0)
	add_child(totem_cat)

	# Subtle dramatic skylight SpotLight3D illuminating the Sun Vault doorway
	var altar_spot := SpotLight3D.new()
	altar_spot.light_color = Color(1.0, 0.90, 0.62)
	altar_spot.light_energy = 7.5
	altar_spot.spot_range = 13.0
	altar_spot.spot_angle = 26.0
	altar_spot.shadow_enabled = true
	altar_spot.position = Vector3(19.2, 7.2, 1.4)
	altar_spot.rotation_degrees = Vector3(-78.0, 0.0, 0.0)
	add_child(altar_spot)

	for cx in [16.4, 17.8]:
		spawn_coin(Vector3(cx, 1.35, 0.0), "r4_altar_c_%s" % str(cx))

	add_cave_proscenium_frame(-21.8, 21.8, 0.35)
