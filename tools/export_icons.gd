extends SceneTree
## Renders every app/store icon from the vector artwork (the same motif as res://icon.svg):
##   godot --headless --path . -s res://tools/export_icons.gd
##
## Outputs (re-run after changing the artwork below or icon.svg):
##   assets/icons/ios_app_icon_1024.png          iOS app icon, full square, NO alpha (Apple
##                                               rejects transparency; iOS rounds the corners)
##   assets/icons/android_main_192.png           legacy Android launcher icon (rounded)
##   assets/icons/android_adaptive_*_432.png     Android adaptive icon layers (background,
##                                               foreground, monochrome for themed icons)
##   release/android/graphics/icon_512.png       Google Play store listing icon (full square;
##                                               Play applies its own corner mask)
## The export presets (export_presets.cfg) reference the assets/icons/ files.
##
## Keep the artwork in sync with icon.svg (128 × 128 user units). The adaptive layers place the
## 128-unit icon in the central 2/3 of the 432 px canvas, which is the part a launcher mask shows.

const ICON_DIR: String = "res://assets/icons"
const STORE_DIR: String = "res://release/android/graphics"

const BACKGROUND_COLOR: String = "#05070d"
const EARTH: String = """
	<circle cx="20" cy="150" r="80" fill="#1d4f91"/>
	<circle cx="20" cy="150" r="80" fill="none" stroke="#6ec6ff" stroke-width="3" opacity="0.6"/>"""
const SATELLITE_AND_LASER: String = """
	<g transform="rotate(-28 78 50)">
		<rect x="62" y="40" width="30" height="20" rx="2" fill="#c8a250"/>
		<rect x="94" y="46" width="26" height="8" fill="#22357a" stroke="#8fb4ff" stroke-width="1"/>
		<rect x="36" y="46" width="24" height="8" fill="#22357a" stroke="#8fb4ff" stroke-width="1"/>
	</g>
	<line x1="10" y1="112" x2="74" y2="54" stroke="#ff3b2f" stroke-width="3" stroke-linecap="round"/>
	<circle cx="74" cy="54" r="5" fill="#ff3b2f" opacity="0.9"/>"""
## Monochrome layer: Android tints it with the user's theme colour; only the alpha matters.
const SATELLITE_AND_LASER_MONO: String = """
	<g transform="rotate(-28 78 50)">
		<rect x="62" y="40" width="30" height="20" rx="2" fill="#ffffff"/>
		<rect x="94" y="46" width="26" height="8" fill="#ffffff"/>
		<rect x="36" y="46" width="24" height="8" fill="#ffffff"/>
	</g>
	<line x1="10" y1="112" x2="74" y2="54" stroke="#ffffff" stroke-width="5" stroke-linecap="round"/>
	<circle cx="74" cy="54" r="6" fill="#ffffff"/>"""

var _failed: bool = false


func _initialize() -> void:
	_make_dir(ICON_DIR)
	_make_dir(STORE_DIR)

	# Full square artwork, 128 units, no rounded corners.
	var full_bleed := '<rect width="128" height="128" fill="%s"/>%s%s' % [BACKGROUND_COLOR, EARTH, SATELLITE_AND_LASER]
	var square_view := "0 0 128 128"
	_render(_svg(square_view, 1024, full_bleed), ICON_DIR + "/ios_app_icon_1024.png", false)
	_render(_svg(square_view, 512, full_bleed), STORE_DIR + "/icon_512.png", false)

	# Legacy launcher icon = the rounded project icon.
	var rounded := '<rect width="128" height="128" rx="24" fill="%s"/>%s%s' % [BACKGROUND_COLOR, EARTH, SATELLITE_AND_LASER]
	_render(_svg(square_view, 192, rounded), ICON_DIR + "/android_main_192.png", true)

	# Adaptive layers: 108 dp canvas, launchers show the central 72 dp -> the 128-unit icon spans
	# the central 2/3, i.e. the view box is 192 units wide, starting at -32.
	var adaptive_view := "-32 -32 192 192"
	var background := '<rect x="-32" y="-32" width="192" height="192" fill="%s"/>%s' % [BACKGROUND_COLOR, EARTH]
	_render(_svg(adaptive_view, 432, background), ICON_DIR + "/android_adaptive_background_432.png", false)
	_render(_svg(adaptive_view, 432, SATELLITE_AND_LASER), ICON_DIR + "/android_adaptive_foreground_432.png", true)
	_render(_svg(adaptive_view, 432, SATELLITE_AND_LASER_MONO), ICON_DIR + "/android_adaptive_monochrome_432.png", true)

	quit(1 if _failed else 0)


func _svg(view_box: String, size_px: int, body: String) -> String:
	return '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="%s">%s</svg>' % [
		size_px, size_px, view_box, body]


func _render(svg: String, path: String, keep_alpha: bool) -> void:
	var image := Image.new()
	var error := image.load_svg_from_string(svg, 1.0)
	if error != OK:
		push_error("Could not rasterize %s (error %d)" % [path, error])
		_failed = true
		return
	if not keep_alpha:
		image.convert(Image.FORMAT_RGB8)
	error = image.save_png(path)
	if error != OK:
		push_error("Could not save %s (error %d)" % [path, error])
		_failed = true
		return
	print("Saved %s (%dx%d%s)" % [path, image.get_width(), image.get_height(), ", alpha" if keep_alpha else ""])


func _make_dir(path: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
