class_name LevelDefinition
extends Resource
## One difficulty level: which debris, which mission rules, optional overheating, and the
## presentation/balancing values that differ per level. One .tres per level in data/levels/,
## listed in Levels.PATHS. A new level = new .tres (+ debris definition/model) – no code changes.

## Stable identifier; also the key of this level's highscore list.
@export var id: String = ""
## Shown in the level selection, e.g. "LEVEL 2".
@export var label: String = ""
## Debris name shown to the player, e.g. "ARIANE UPPER STAGE".
@export var title: String = ""
## One or two short sentences for the mission selection and the countdown.
@export_multiline var briefing: String = ""
## Mechanics shown in the mission selection, one per line.
@export_multiline var mechanics: String = ""
## Shown as stars in the mission selection: 1 = easy, 2 = medium, 3 = hard.
@export_range(1, 3, 1) var difficulty: int = 1

@export var debris: DebrisDefinition
@export var rules: GameRules
## Overheating of the debris surface; null = no overheating in this level.
@export var heat: HeatConfig

@export_group("Balancing")
## Multiplies the servicer's distance (camera + laser) from the debris; < 1 for small debris
## so it fills a similar part of the screen. Keep the laser outside the debris' sweep radius.
@export_range(0.2, 2.0, 0.01) var view_distance_scale: float = 1.0
## Multiplies LaserConfig.gameplay_gain for this level (session-length balancing).
@export_range(0.05, 5.0, 0.01) var laser_gain_scale: float = 1.0


## Returns human-readable problems with this level (empty = valid).
func validate() -> PackedStringArray:
	var errors: PackedStringArray = []
	if id.is_empty():
		errors.append("id is empty")
	if debris == null:
		errors.append("debris is not set")
	else:
		for problem: String in debris.validate():
			errors.append("debris: " + problem)
	if rules == null:
		errors.append("rules are not set")
	if heat != null:
		for problem: String in heat.validate():
			errors.append("heat: " + problem)
	if view_distance_scale <= 0.0 or laser_gain_scale <= 0.0:
		errors.append("balancing scales must be > 0")
	return errors
