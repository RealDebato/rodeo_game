class_name Levels
extends RefCounted
## Catalogue of the difficulty levels (in order) and the level chosen in the main menu.
## The selection is a static variable, so it survives scene changes and restarts
## (reload_current_scene) without an autoload.

const PATHS: Array[String] = [
	"res://data/levels/level_1_envisat.tres",
	"res://data/levels/level_2_ariane.tres",
]

static var selected_index: int = 0


static func count() -> int:
	return PATHS.size()


static func get_level(index: int) -> LevelDefinition:
	return load(PATHS[clampi(index, 0, PATHS.size() - 1)]) as LevelDefinition


static func select(index: int) -> void:
	selected_index = clampi(index, 0, PATHS.size() - 1)


static func current() -> LevelDefinition:
	return get_level(selected_index)
