class_name GameState
extends RefCounted

## Persistent state across room transitions (cleared vines, crates, gear switches, collected coins).

static var cleared_objects: Dictionary = {}


static func reset() -> void:
	cleared_objects.clear()


static func mark_cleared(key: String) -> void:
	if not key.is_empty():
		cleared_objects[key] = true


static func is_cleared(key: String) -> bool:
	return not key.is_empty() and cleared_objects.has(key)


static func clear_flag(key: String) -> void:
	if not key.is_empty():
		cleared_objects.erase(key)
