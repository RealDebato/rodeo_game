class_name GameOverPanel
extends PanelContainer
## Game-over screen (mission failed, e.g. the debris exploded): reason + RESTART / MAIN MENU.

signal restart_requested
signal menu_requested

@onready var _reason: Label = %Reason
@onready var _time: Label = %TimeValue
@onready var _restart: Button = %RestartButton
@onready var _menu: Button = %MenuButton


func _ready() -> void:
	_restart.pressed.connect(restart_requested.emit)
	_menu.pressed.connect(menu_requested.emit)


## `reason` explains what went wrong; `time_s` is the mission time at the failure.
func show_failure(reason: String, time_s: float) -> void:
	_reason.text = reason
	_time.text = "FAILED AFTER %s" % TimeFormat.mission_time(time_s)
	show()
