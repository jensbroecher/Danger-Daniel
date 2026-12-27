class_name InputPrompts
extends RefCounted

## Tracks which input method the player used to start the game (Keyboard, Gamepad,
## or Touch) and formats dynamic key/button/touch hints across HUD, signposts,
## toasts, and world labels. All three input methods always remain active simultaneously!

enum Mode {
	KEYBOARD,
	GAMEPAD,
	TOUCH,
}

static var mode: Mode = Mode.KEYBOARD


static func set_mode(new_mode: int, tree: SceneTree = null) -> void:
	mode = clampi(new_mode, 0, 2) as Mode
	if tree != null:
		for node in tree.get_nodes_in_group("input_prompt_listeners"):
			if is_instance_valid(node) and node.has_method("refresh_input_prompts"):
				node.call("refresh_input_prompts")


static func format_hint(template: String) -> String:
	var out := template
	match mode:
		Mode.GAMEPAD:
			out = out.replace("{MOVE}", "STICK / D-PAD")
			out = out.replace("{JUMP}", "[A]")
			out = out.replace("{CROUCH}", "DOWN")
			out = out.replace("{CLIMB}", "UP/DOWN")
			out = out.replace("{BOOST}", "HOLD RIGHT")
			out = out.replace("{MACHETE}", "[X]")
			out = out.replace("{MACHETE_SHORT}", "X")
			out = out.replace("{CROSSBOW}", "[B]")
			out = out.replace("{FLASHLIGHT}", "[Y]")
			out = out.replace("{FLASHLIGHT_SHORT}", "Y")
			out = out.replace("{RESTART}", "[START]")
			out = out.replace("{START}", "[A] / START")
		Mode.TOUCH:
			out = out.replace("{MOVE}", "◀ / ▶")
			out = out.replace("{JUMP}", "JUMP")
			out = out.replace("{CROUCH}", "DUCK")
			out = out.replace("{CLIMB}", "▲/▼")
			out = out.replace("{BOOST}", "HOLD ▶")
			out = out.replace("{MACHETE}", "SLASH")
			out = out.replace("{MACHETE_SHORT}", "⚔")
			out = out.replace("{CROSSBOW}", "BOLT")
			out = out.replace("{FLASHLIGHT}", "LIGHT")
			out = out.replace("{FLASHLIGHT_SHORT}", "☀")
			out = out.replace("{RESTART}", "RETRY")
			out = out.replace("{START}", "TAP")
			# Avoid redundant verb/button wording in touch mode
			out = out.replace("JUMP JUMP", "TAP JUMP")
			out = out.replace("DUCK  CROUCH", "HOLD DUCK")
			out = out.replace("DUCK CROUCH", "HOLD DUCK")
			out = out.replace("LIGHT FLASHLIGHT", "TAP LIGHT")
			out = out.replace("SLASH MACHETE", "TAP SLASH")
			out = out.replace("BOLT CROSSBOW", "TAP BOLT")
		_:
			out = out.replace("{MOVE}", "A/D")
			out = out.replace("{JUMP}", "SPACE")
			out = out.replace("{CROUCH}", "S / CTRL")
			out = out.replace("{CLIMB}", "W/S")
			out = out.replace("{BOOST}", "HOLD D")
			out = out.replace("{MACHETE}", "[J]")
			out = out.replace("{MACHETE_SHORT}", "J")
			out = out.replace("{CROSSBOW}", "[K]")
			out = out.replace("{FLASHLIGHT}", "[F]")
			out = out.replace("{FLASHLIGHT_SHORT}", "F")
			out = out.replace("{RESTART}", "[R]")
			out = out.replace("{START}", "ENTER")
	return out
