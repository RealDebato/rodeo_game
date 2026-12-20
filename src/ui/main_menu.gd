extends Node3D
## Main menu: 3D backdrop (Blue Marble Earth with clouds and atmosphere, starfield), the menu
## column on the left and the mission selection on the right: the selected level's debris
## (MissionCarousel – swipe to switch) above a card with name, difficulty stars, description
## and mechanics. START launches the selected level; HIGHSCORES / OPTIONS / CREDITS open panels.
## Android back: closes an open panel, otherwise quits.

const EARTH_SPIN_DEG_S: float = 1.2
## Earth placement: centre as a fraction of the viewport, distance from the camera, and radius
## as a fraction of the visible height at that distance.
const EARTH_SCREEN_CENTER: Vector2 = Vector2(0.3, 1.08)
const EARTH_DEPTH: float = 300.0
const EARTH_RADIUS_FRACTION: float = 0.4
const EARTH_AXIAL_TILT_DEG: float = 23.4
## Swipes may start right of this fraction of the screen width (left of it is the menu).
const SWIPE_AREA_LEFT: float = 0.4
const DIFFICULTY_NAMES: Array[String] = ["", "EASY", "MEDIUM", "HARD"]

var _open_panel: MenuPanel = null
var _levels: Array[LevelDefinition] = []

@onready var _earth: Node3D = $Earth
@onready var _globe: Node3D = $Earth/Globe
@onready var _atmosphere: MeshInstance3D = $Earth/Atmosphere
@onready var _sun: DirectionalLight3D = $Sun
@onready var _camera: Camera3D = $Camera3D
@onready var _carousel: MissionCarousel = $MissionCarousel
@onready var _menu: Control = %MenuColumn
@onready var _card: Control = %MissionCard
@onready var _level_label: Label = %LevelLabel
@onready var _stars: DifficultyStars = %Stars
@onready var _difficulty_label: Label = %DifficultyLabel
@onready var _title: Label = %MissionTitle
@onready var _description: Label = %MissionDescription
@onready var _mechanics: Label = %MissionMechanics
@onready var _page: Label = %PageLabel
@onready var _previous: Button = %PreviousButton
@onready var _next: Button = %NextButton
@onready var _start: Button = %StartButton
@onready var _highscores: Button = %HighscoresButton
@onready var _options: Button = %OptionsButton
@onready var _credits: Button = %CreditsButton
@onready var _quit: Button = %QuitButton
@onready var _options_panel: MenuPanel = %OptionsPanel
@onready var _highscores_panel: MenuPanel = %HighscoresPanel
@onready var _credits_panel: MenuPanel = %CreditsPanel


func _ready() -> void:
	_sun.look_at_from_position(Vector3(40.0, 20.0, 30.0), Vector3.ZERO)
	var atmosphere_material := _atmosphere.mesh.surface_get_material(0) as ShaderMaterial
	atmosphere_material.set_shader_parameter("sun_direction", _sun.global_transform.basis.z)
	_earth.rotation_degrees.z = EARTH_AXIAL_TILT_DEG
	_place_earth()
	get_viewport().size_changed.connect(_place_earth)

	for i: int in range(Levels.count()):
		_levels.append(Levels.get_level(i))
	_carousel.setup(_camera, _levels, Levels.selected_index)
	_carousel.selection_changed.connect(_on_mission_selected)
	_previous.pressed.connect(func() -> void: _carousel.select(_carousel.selected - 1))
	_next.pressed.connect(func() -> void: _carousel.select(_carousel.selected + 1))
	_show_mission(Levels.selected_index)

	_quit.visible = Platform.can_quit_app()
	_start.pressed.connect(_on_start_pressed)
	_highscores.pressed.connect(_show_panel.bind(_highscores_panel))
	_options.pressed.connect(_show_panel.bind(_options_panel))
	_credits.pressed.connect(_show_panel.bind(_credits_panel))
	_quit.pressed.connect(_quit_app)
	for panel: MenuPanel in [_options_panel, _highscores_panel, _credits_panel]:
		panel.hide()
		panel.closed.connect(_on_panel_closed)


func _process(delta: float) -> void:
	_globe.rotate_y(deg_to_rad(EARTH_SPIN_DEG_S) * delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _open_panel != null:
			_open_panel.close()
		else:
			_quit_app()


func _unhandled_input(event: InputEvent) -> void:
	if _open_panel != null:
		if event.is_action_pressed(&"ui_cancel"):
			_open_panel.close()
		return
	var viewport := get_viewport().get_visible_rect().size
	var swipe_area := Rect2(viewport.x * SWIPE_AREA_LEFT, 0.0, viewport.x * (1.0 - SWIPE_AREA_LEFT), viewport.y)
	if _carousel.handle_input(event, swipe_area):
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_left"):
		_carousel.select(_carousel.selected - 1)
	elif event.is_action_pressed(&"ui_right"):
		_carousel.select(_carousel.selected + 1)


func _on_mission_selected(index: int) -> void:
	Levels.select(index)
	_show_mission(index)


func _show_mission(index: int) -> void:
	var level := _levels[index]
	_level_label.text = level.label
	_stars.stars = level.difficulty
	_difficulty_label.text = DIFFICULTY_NAMES[clampi(level.difficulty, 1, 3)]
	_title.text = level.title
	_description.text = level.briefing
	var lines: PackedStringArray = []
	for line: String in level.mechanics.split("\n", false):
		lines.append("•  " + line)
	_mechanics.text = "\n".join(lines)
	_page.text = "%d / %d" % [index + 1, _levels.size()]
	_previous.disabled = index == 0
	_next.disabled = index == _levels.size() - 1


func _on_start_pressed() -> void:
	Levels.select(_carousel.selected)
	ScenePaths.go_to(get_tree(), ScenePaths.GAME)


func _place_earth() -> void:
	var viewport := get_viewport().get_visible_rect().size
	_earth.global_position = _camera.project_position(viewport * EARTH_SCREEN_CENTER, EARTH_DEPTH)
	var visible_height := 2.0 * EARTH_DEPTH * tan(deg_to_rad(_camera.fov) * 0.5)
	_earth.scale = Vector3.ONE * visible_height * EARTH_RADIUS_FRACTION


func _show_panel(panel: MenuPanel) -> void:
	_open_panel = panel
	_menu.hide()
	_card.hide()
	_carousel.hide()
	panel.open()


func _on_panel_closed() -> void:
	_open_panel = null
	_menu.show()
	_card.show()
	_carousel.show()


func _quit_app() -> void:
	if Platform.can_quit_app():
		Settings.save_settings()
		get_tree().quit()
