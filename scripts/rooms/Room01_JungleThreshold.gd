extends RoomBase

## STAGE 1-1: JUNGLE THRESHOLD (Single-screen sunlit diorama room)
## Introduces movement, jumping, machete vine slicing, crate breaking, and first spider.


func _init() -> void:
	room_id = "room_01"
	stage_title = "STAGE 1-1: JUNGLE THRESHOLD"
	is_dark_room = false
	cam_min_x = 0.0
	cam_max_x = 0.0
	cam_min_y = 0.0
	cam_max_y = 0.0
	spawn_points = {
		"default": Vector3(-6.2, 0.1, 0.0),
		"left": Vector3(-6.2, 0.1, 0.0),
		"right": Vector3(6.0, 0.1, 0.0),
	}


func build_room() -> void:
	# Open sunlit horizon vista framed by dense left & right jungle clusters!
	add_child(CardboardBuilder.make_horizon_vista(54.0, 0.0, -1.0, 4.0, 28.0))

	# Dense framing jungle clusters (staggered Z planes — zero flicker!)
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_tree_2.png", Vector3(-7.6, 3.4, -4.6), 0.0155, 0.10))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_tree_1.png", Vector3(-5.2, 3.3, -6.2), 0.0145, 0.10))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_tree_1.png", Vector3(6.8, 3.5, -5.0), 0.0155, 0.10))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_tree_2.png", Vector3(4.6, 3.2, -6.6), 0.0140, 0.10))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_hanging_vines.png", Vector3(-2.6, 5.9, -2.1), 0.012, 0.05))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_hanging_vines.png", Vector3(4.6, 5.8, -2.6), 0.012, 0.05))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_rock.png", Vector3(-4.2, 0.65, -1.0), 0.010, 0.10))
	add_child(CardboardBuilder.make_diorama_sprite("res://assets/sprites/diorama_ferns.png", Vector3(0.4, 0.5, -1.2), 0.009, 0.04))

	# Main ground stage deck + left/right wall boundaries
	add_child(CardboardBuilder.make_platform(Vector3(21.0, 2.8, 2.4), Vector3(0.0, -1.4, 0.0), true, false, true))
	add_child(CardboardBuilder.make_wall(Vector3(1.6, 10.0, 2.4), Vector3(-9.8, 3.5, 0.0), false))
	add_child(CardboardBuilder.make_wall(Vector3(1.6, 10.0, 2.4), Vector3(9.8, 3.5, 0.0), false))

	# Low mossy cardboard ruin overhang (1.10m clearance underneath — crouch & crawl through!)
	add_child(CardboardBuilder.make_platform(Vector3(4.6, 0.64, 1.8), Vector3(-1.4, 1.42, 0.0), true, false, true))
	for cx in [-2.6, -1.4, -0.2]:
		spawn_coin(Vector3(cx, 2.45, 0.0), "r1_c_%s" % str(cx))
	# Secret coin tucked inside the crawl tunnel (clean clearance above floor & below overhang)
	spawn_coin(Vector3(-1.4, 0.58, 0.0), "r1_c_crawl")

	# Invisible proximity Thought Zones pop up a paper cloud above Daniel's head!
	add_child(CardboardBuilder.make_thought_zone(Vector3(-5.2, 1.5, 0.0), "{MOVE} move, {JUMP} jump\n{CROUCH} to squeeze under!", Vector3(6.2, 3.8, 2.0)))
	add_child(CardboardBuilder.make_thought_zone(Vector3(3.2, 1.5, 0.0), "{MACHETE} for my machete,\n{CROSSBOW} for the crossbow!", Vector3(5.6, 3.8, 2.0)))

	# Supply crate (placed left of the crawlspace entrance with clean clearance)
	var crate := CardboardCrate.new()
	crate.persist_key = "r1_crate_1"
	crate.coin_count = 2
	crate.position = Vector3(-4.6, 0.0, 0.0)
	add_child(crate)

	# First patrolling jungle spider
	var spider := SpiderEnemy.new()
	spider.position = Vector3(2.6, 0.05, 0.0)
	spider.patrol_half_width = 1.8
	add_child(spider)

	# Blocking VineBarrier guarding the temple doorway (slice with Machete!)
	var vines := VineBarrier.new()
	vines.persist_key = "r1_vines_exit"
	vines.position = Vector3(5.2, 0.0, 0.0)
	add_child(vines)

	# Right temple doorway -> Room 2
	add_child(CardboardBuilder.make_temple_doorway(Vector3(7.6, 0.0, -0.1), 1, "room_02", "left", false, "TEMPLE >>"))

	# Foreground theater proscenium frame
	add_proscenium_frame(-9.6, 9.6, false)
