extends RoomBase

## STAGE 1-2: TEMPLE CANOPY (Single-screen diorama homage to the reference style!)
## Features left & right Mayan-frieze platforms with recessed temple doorways,
## center cardboard plank rope bridge over a spike pit, stepped Mayan pyramid,
## ruined stone archway, rotating cardboard cogs, spider, and temple guardian!


func _init() -> void:
	room_id = "room_02"
	stage_title = "STAGE 1-2: TEMPLE CANOPY"
	is_dark_room = false
	cam_min_x = 0.0
	cam_max_x = 0.0
	cam_min_y = 0.0
	cam_max_y = 0.0
	spawn_points = {
		"default": Vector3(-6.2, 0.1, 0.0),
		"left": Vector3(-6.2, 0.1, 0.0),
		"right": Vector3(6.2, 0.1, 0.0),
	}


func build_room() -> void:
	# Open sunlit horizon sky vista peeking behind the stepped pyramid & canopy!
	add_child(CardboardBuilder.make_horizon_vista(54.0, 0.0, -1.5, -5.0, 28.0))

	# Stepped Mayan Cardboard Pyramid (center-right hero diorama piece!)
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_pyramid.png", Vector3(1.6, 2.75, -5.4), 0.0138, 0.18))

	# Layered jungle cardboard trees & canopy vines (every Z distinct!)
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_tree_1.png", Vector3(-6.8, 3.4, -4.6), 0.015, 0.10))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_tree_2.png", Vector3(-5.0, 3.6, -6.5), 0.0122, 0.09))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_tree_1.png", Vector3(6.8, 3.4, -4.2), 0.0152, 0.10))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_hanging_vines.png", Vector3(0.1, 6.0, -3.1), 0.013, 0.06))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_hanging_vines.png", Vector3(-4.4, 5.7, -2.0), 0.011, 0.05))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_hanging_vines.png", Vector3(5.0, 5.6, -2.4), 0.011, 0.05))

	# Small stage props (boulder + paper ferns behind ground)
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_rock.png", Vector3(-5.2, 0.58, -1.0), 0.0086, 0.10))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_ferns.png", Vector3(3.1, 0.52, -1.05), 0.0085, 0.04))

	# Left & Right Mayan-frieze cardboard platforms with green moss & tape
	add_child(CardboardBuilder.make_platform(Vector3(7.4, 2.8, 2.4), Vector3(-6.1, -1.4, 0.0), true, false, true))
	add_child(CardboardBuilder.make_platform(Vector3(7.4, 2.8, 2.4), Vector3(6.1, -1.4, 0.0), true, false, true))

	# Side boundary walls behind doorways
	add_child(CardboardBuilder.make_wall(Vector3(1.6, 10.0, 2.4), Vector3(-10.1, 3.5, 0.0), false))
	add_child(CardboardBuilder.make_wall(Vector3(1.6, 10.0, 2.4), Vector3(10.1, 3.5, 0.0), false))

	# Center Cardboard Plank Rope Bridge spanning the gap above the spike pit!
	add_child(CardboardBuilder.make_rope_bridge(Vector3(-2.45, -0.05, 0.0), Vector3(2.45, -0.05, 0.0), 8))

	# Recessed cardboard spike pit underneath the bridge
	add_child(CardboardBuilder.make_spike_pit(Vector3(0.0, -2.55, 0.0), 4.9, 1, false))

	# Arc of golden paper coins over the rope bridge
	for i in range(5):
		var t: float = float(i) / 4.0
		var cx: float = lerpf(-2.0, 2.0, t)
		var cy: float = 1.05 + sin(t * PI) * 1.15
		spawn_coin(Vector3(cx, cy, 0.0), "r2_c_%d" % i)

	# Enemies on right platform (spider + Mayan cardboard temple guardian!)
	var spider := SpiderEnemy.new()
	spider.position = Vector3(3.6, 0.05, 0.0)
	spider.patrol_half_width = 1.6
	add_child(spider)

	var guardian := GuardianEnemy.new()
	guardian.position = Vector3(5.4, 0.05, 0.0)
	guardian.patrol_half_width = 1.8
	add_child(guardian)

	# Recessed Left & Right Temple Doorways
	add_child(CardboardBuilder.make_temple_doorway(Vector3(-8.0, 0.0, -0.1), -1, "room_01", "right", false, "<< JUNGLE"))
	add_child(CardboardBuilder.make_temple_doorway(Vector3(8.0, 0.0, -0.1), 1, "room_02b", "left", false, "ASCENT >>"))

	# Foreground proscenium jungle trunks & corner ferns
	add_proscenium_frame(-9.7, 9.7, false)
