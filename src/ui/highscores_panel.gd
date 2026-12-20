extends MenuPanel
## Highscores screen: fastest de-tumbling times per level (Highscores autoload).
## The level buttons at the top switch the list.

var _level_buttons: Array[Button] = []

@onready var _levels: HBoxContainer = %LevelButtons
@onready var _list: VBoxContainer = %List
@onready var _empty: Label = %Empty
@onready var _back: Button = %BackButton


func _ready() -> void:
	_back.pressed.connect(close)
	var group := ButtonGroup.new()
	for i: int in range(Levels.count()):
		var level := Levels.get_level(i)
		var button := Button.new()
		button.text = "%s  %s" % [level.label, level.title]
		button.toggle_mode = true
		button.button_group = group
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(0, 54)
		button.pressed.connect(_show_level.bind(i))
		_levels.add_child(button)
		_level_buttons.append(button)


func _on_open() -> void:
	_show_level(Levels.selected_index)


func _show_level(index: int) -> void:
	_level_buttons[index].button_pressed = true
	for child: Node in _list.get_children():
		child.queue_free()
	var entries := Highscores.entries(Levels.get_level(index).id)
	_empty.visible = entries.is_empty()
	for i: int in range(entries.size()):
		var entry := entries[i]
		var row := Label.new()
		row.text = "%2d.   %s     start %.1f °/s     %s" % [
			i + 1,
			TimeFormat.mission_time(float(entry.get("time_s", 0.0))),
			float(entry.get("initial_speed_deg_s", 0.0)),
			Time.get_date_string_from_unix_time(int(entry.get("date_unix", 0))),
		]
		_list.add_child(row)
