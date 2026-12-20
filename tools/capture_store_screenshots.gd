extends SceneTree
## Captures store screenshots from the real game (needs a GPU window, so NOT --headless).
## The window size is the screenshot size; one run per store size:
##
##   godot --path . --resolution 2868x1320 -s res://tools/capture_store_screenshots.gd -- --out=release/ios/screenshots/iphone_6.9in
##   godot --path . --resolution 1376x1032 -s res://tools/capture_store_screenshots.gd -- --out=release/ios/screenshots/ipad_13in --upscale=2
##   godot --path . --resolution 1920x1080 -s res://tools/capture_store_screenshots.gd -- --out=release/android/graphics/screenshots
##   godot --path . --resolution 2048x1000 -s res://tools/capture_store_screenshots.gd -- --feature-graphic=release/android/graphics/feature_graphic_1024x500.png
##   godot --path . --resolution 1260x1000 -s res://tools/capture_store_screenshots.gd -- --cover=release/itch/cover_630x500.png --graphic-size=630x500
##
## tools/capture_store_assets.ps1 runs all of the above. --upscale renders a size that does not
## fit on the monitor (Windows clamps larger windows) at a fraction and scales it up.
## Shots: gameplay with the laser on Envisat, Ariane stage with heat glow, countdown briefing,
## mission selection for both levels. Saved as 24-bit PNG (no alpha – both stores require that).
##
## Touches no saved data: settings are changed in memory only and restored, no mission is
## completed (so no highscore is written).

const SETTLE_FRAMES: int = 10
const MENU_SETTLE_S: float = 1.5
const LEVEL_ENVISAT: int = 0
const LEVEL_ARIANE: int = 1
## Aim offsets from the boresight [rad] tried while looking for a spin-braking hit.
const AIM_CANDIDATES: Array[Vector2] = [
	Vector2(0.03, 0.0), Vector2(-0.03, 0.0), Vector2(0.0, 0.03), Vector2(0.0, -0.03),
	Vector2(0.05, 0.03), Vector2(-0.05, -0.03), Vector2(0.05, -0.03), Vector2(-0.05, 0.03),
	Vector2(0.08, 0.0), Vector2(-0.08, 0.0), Vector2(0.0, 0.06), Vector2(0.0, -0.06),
]

var _out_dir: String = ""
var _feature_graphic_path: String = ""
var _cover_path: String = ""
var _upscale: int = 1
## Final size of the --feature-graphic / --cover image (rendered at the window size, then scaled down).
var _graphic_size: Vector2i = Vector2i(1024, 500)
var _settings: Node
var _saved_aim_method: int = 0
var _saved_graphics: int = 0


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out_dir = arg.trim_prefix("--out=")
		elif arg.begins_with("--feature-graphic="):
			_feature_graphic_path = arg.trim_prefix("--feature-graphic=")
		elif arg.begins_with("--cover="):
			_cover_path = arg.trim_prefix("--cover=")
		elif arg.begins_with("--upscale="):
			_upscale = maxi(1, arg.trim_prefix("--upscale=").to_int())
		elif arg.begins_with("--graphic-size="):
			var parts := arg.trim_prefix("--graphic-size=").split("x")
			_graphic_size = Vector2i(parts[0].to_int(), parts[1].to_int())
	if _out_dir.is_empty() and _feature_graphic_path.is_empty() and _cover_path.is_empty():
		push_error("Pass --out=<dir>, --feature-graphic=<file.png> and/or --cover=<file.png> after '--'.")
		quit(1)
		return
	_run.call_deferred()


func _run() -> void:
	_settings = root.get_node("Settings")
	_saved_aim_method = int(_settings.get("aim_method"))
	_saved_graphics = int(_settings.get("graphics_quality"))
	# Joystick aiming (no sensors on desktop) and the best graphics preset, in memory only.
	_settings.set("aim_method", 0)
	_settings.set("graphics_quality", 2)
	_settings.call("apply_graphics")

	if not _feature_graphic_path.is_empty():
		await _capture_feature_graphic()
	if not _cover_path.is_empty():
		await _capture_cover()
	if not _out_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(_absolute(_out_dir))
		await _capture_gameplay(LEVEL_ENVISAT, "01_envisat_laser", 1.0, true)
		await _capture_gameplay(LEVEL_ARIANE, "02_ariane_overheating", 1.1, false)
		await _capture_briefing(LEVEL_ENVISAT, "03_mission_briefing")
		await _capture_menu(LEVEL_ENVISAT, "04_mission_select_envisat")
		await _capture_menu(LEVEL_ARIANE, "05_mission_select_ariane")

	_settings.set("aim_method", _saved_aim_method)
	_settings.set("graphics_quality", _saved_graphics)
	paused = false
	quit(0)


## Gameplay: wait for GO, fire for fire_s seconds, capture while the beam is on.
## seek_slowdown: walk the aim over AIM_CANDIDATES until the laser brakes the spin (green HUD
## border), which makes the nicer shot; captures anyway if none does.
func _capture_gameplay(level: int, file_name: String, fire_s: float, seek_slowdown: bool) -> void:
	var game := await _open_game(level)
	await _wait_until_running(game)
	await create_timer(0.3).timeout
	Input.action_press(InputActions.FIRE)
	await create_timer(fire_s).timeout
	if seek_slowdown:
		await _seek_slowdown(game)
	_ensure_unpaused(game)
	await _save_shot(file_name)
	Input.action_release(InputActions.FIRE)


func _seek_slowdown(game: Node) -> void:
	for aim: Vector2 in AIM_CANDIDATES:
		if float(game.get("_spin_change")) < 0.0:
			return
		game.set("_aim_angles", aim)
		await create_timer(0.35).timeout


## Countdown with the mission briefing on screen.
func _capture_briefing(level: int, file_name: String) -> void:
	var game := await _open_game(level)
	await create_timer(1.2).timeout
	_ensure_unpaused(game)
	await _save_shot(file_name)


func _capture_menu(level: int, file_name: String) -> void:
	var menu := await _open_menu(level)
	(menu.get_node("%QuitButton") as Control).hide()  # not on iOS, and not useful in a store shot
	await create_timer(MENU_SETTLE_S).timeout
	await _save_shot(file_name)


## Feature graphic / cover: menu backdrop (Earth + Envisat) with only the title, scaled to
## _graphic_size (default 1024 × 500, the Google Play feature graphic).
func _capture_feature_graphic() -> void:
	var menu := await _open_menu(LEVEL_ENVISAT)
	(menu.get_node("%MissionCard") as Control).hide()
	for child: Node in (menu.get_node("%MenuColumn") as Control).get_children():
		if child is Control and child.name not in [&"Title", &"Subtitle"]:
			(child as Control).modulate.a = 0.0  # keep the layout, hide the buttons
	await create_timer(MENU_SETTLE_S).timeout
	var image := await _grab()
	image.resize(_graphic_size.x, _graphic_size.y, Image.INTERPOLATE_LANCZOS)
	_save(image, _absolute(_feature_graphic_path))


## Cover (itch.io): the Ariane stage under laser fire with a glowing hot spot, without the HUD, with the game title on top,
## scaled to _graphic_size.
func _capture_cover() -> void:
	var game := await _open_game(LEVEL_ARIANE)
	await _wait_until_running(game)
	await create_timer(0.3).timeout
	Input.action_press(InputActions.FIRE)
	await create_timer(1.2).timeout  # hot enough to glow, well below the explosion
	(game.get_node("GameHUD") as CanvasLayer).hide()
	var overlay := CanvasLayer.new()
	var title := VBoxContainer.new()
	title.position = Vector2(56.0, 44.0)
	title.add_child(_cover_label("LASER DE-TUMBLING", 86, Color(0.85, 0.97, 1.0)))
	title.add_child(_cover_label("STOP THE TUMBLE  //  WITH LASER RECOIL", 30, Color(0.45, 0.8, 0.95)))
	overlay.add_child(title)
	game.add_child(overlay)
	_ensure_unpaused(game)
	var image := await _grab()
	Input.action_release(InputActions.FIRE)
	image.resize(_graphic_size.x, _graphic_size.y, Image.INTERPOLATE_LANCZOS)
	_save(image, _absolute(_cover_path))


func _cover_label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	label.add_theme_constant_override(&"outline_size", maxi(4, size / 7))
	return label


func _open_menu(level: int) -> Node:
	Levels.select(level)
	paused = false
	change_scene_to_file(ScenePaths.MAIN_MENU)
	return await _settled_scene()


func _open_game(level: int) -> Node:
	Levels.select(level)
	paused = false
	change_scene_to_file(ScenePaths.GAME)
	return await _settled_scene()


func _settled_scene() -> Node:
	for i: int in range(SETTLE_FRAMES):
		await process_frame
	return current_scene


func _wait_until_running(game: Node) -> void:
	var session: GameSession = game.get("_session")
	while session.state != GameSession.State.RUNNING:
		_ensure_unpaused(game)
		await process_frame


## The game pauses itself when the window loses focus (e.g. a click elsewhere) – undo that.
func _ensure_unpaused(game: Node) -> void:
	var session: GameSession = game.get("_session")
	if session.state == GameSession.State.PAUSED:
		game.call("_resume_game")


func _save_shot(file_name: String) -> void:
	var image := await _grab()
	if _upscale > 1:
		image.resize(image.get_width() * _upscale, image.get_height() * _upscale, Image.INTERPOLATE_LANCZOS)
	_save(image, _absolute(_out_dir).path_join(file_name + ".png"))


func _grab() -> Image:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	return image


func _save(image: Image, path: String) -> void:
	var error := image.save_png(path)
	if error != OK:
		push_error("Could not save %s (error %d)" % [path, error])
	else:
		print("Saved %s (%dx%d)" % [path, image.get_width(), image.get_height()])


func _absolute(path: String) -> String:
	if path.is_absolute_path():
		return path
	return ProjectSettings.globalize_path("res://").path_join(path)
