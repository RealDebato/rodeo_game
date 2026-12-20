extends Node
## Autoload "Highscores": local highscore lists, one per level (LevelDefinition.id), stored in
## user://highscores.cfg (section "highscores", key = level id).
##
## Files from before the level system stored one list under the key "entries"; its results are
## sorted into the lists named by their "debris_id" (all of them were Envisat = level 1).

signal changed

const FILE_PATH: String = "user://highscores.cfg"
const SECTION: String = "highscores"
const LEGACY_KEY: String = "entries"

## level id -> HighscoreTable
var _tables: Dictionary = {}


func _ready() -> void:
	var file := ConfigFile.new()
	if file.load(FILE_PATH) != OK or not file.has_section(SECTION):
		return
	for key: String in file.get_section_keys(SECTION):
		var data: Variant = file.get_value(SECTION, key, [])
		if not data is Array:
			continue
		if key == LEGACY_KEY:
			for item: Variant in data:
				if item is Dictionary:
					var entry := item as Dictionary
					var table := _table(str(entry.get("debris_id", "envisat")))
					table.from_array(table.to_array() + [entry])
		else:
			var table := _table(key)
			table.from_array(table.to_array() + (data as Array))


## Fastest results of one level first.
func entries(level_id: String) -> Array[Dictionary]:
	return _table(level_id).entries


## Records a completed game of a level. Returns the 0-based rank, or -1 if it did not make the list.
func submit(time_s: float, level_id: String, initial_speed_deg_s: float) -> int:
	var rank := _table(level_id).add(time_s, level_id, initial_speed_deg_s, int(Time.get_unix_time_from_system()))
	if rank >= 0:
		_save()
		changed.emit()
	return rank


func _table(level_id: String) -> HighscoreTable:
	if not _tables.has(level_id):
		_tables[level_id] = HighscoreTable.new()
	return _tables[level_id] as HighscoreTable


func _save() -> void:
	var file := ConfigFile.new()
	for level_id: String in _tables:
		var table := _tables[level_id] as HighscoreTable
		if not table.entries.is_empty():
			file.set_value(SECTION, level_id, table.to_array())
	var error := file.save(FILE_PATH)
	if error != OK:
		push_error("Highscores: could not save %s (error %d)" % [FILE_PATH, error])
