class_name MissionCarousel
extends Node3D
## Main-menu mission selection: the debris models of all levels in a row; the selected one is
## shown large on the right side of the screen and tumbles slowly. Swiping horizontally drags
## the row with the finger; on release it snaps to the nearest mission (or the next one after a
## long or fast swipe). Positions are derived from screen fractions via the camera, so the
## layout adapts to any aspect ratio. Models are centred and scaled to the same preview size.
## Collision bodies are removed from the preview copies (menu only, no physics needed).

signal selection_changed(index: int)

## Screen position of the selected model's centre (fraction of the viewport).
@export var screen_anchor: Vector2 = Vector2(0.66, 0.31)
## Distance of the models from the camera [m].
@export var depth: float = 40.0
## Largest model dimension as a fraction of the visible height at `depth`.
@export_range(0.1, 1.5, 0.01) var size_fraction: float = 0.8
## Start attitude of every preview (Euler angles), chosen so wide parts such as solar arrays
## face the camera instead of being seen edge-on.
@export var preview_rotation_deg: Vector3 = Vector3(-40.0, -25.0, 8.0)
## Distance between neighbouring missions (fraction of the viewport width).
@export_range(0.2, 1.5, 0.01) var step_fraction: float = 0.6
## Neighbours are shown smaller by this factor (depth cue while swiping).
@export_range(0.1, 1.0, 0.01) var neighbour_scale: float = 0.6
## Swipe distance (fraction of the viewport width) or speed [px/s] that switches the mission.
@export var switch_distance_fraction: float = 0.08
@export var switch_speed_px_s: float = 600.0
@export var snap_time_s: float = 0.35
@export var spin_deg_s: float = 5.0
@export var spin_axis: Vector3 = Vector3(0.3, 1.0, 0.45)

var selected: int = 0

var _camera: Camera3D
var _slots: Array[Node3D] = []
var _spinners: Array[Node3D] = []
var _base_scales: PackedFloat32Array = PackedFloat32Array()
## Continuous carousel position in mission units (== selected when at rest).
var _offset: float = 0.0
var _dragging: bool = false
var _drag_start_offset: float = 0.0
var _drag_px: float = 0.0
var _drag_velocity: float = 0.0
var _tween: Tween


## Builds one preview per level. Call once after the node is in the tree.
func setup(camera: Camera3D, levels: Array[LevelDefinition], start_index: int) -> void:
	_camera = camera
	for level: LevelDefinition in levels:
		var slot := Node3D.new()
		var spinner := Node3D.new()
		var model := level.debris.model_scene.instantiate() as Node3D
		add_child(slot)
		slot.add_child(spinner)
		spinner.add_child(model)
		for body: Node in model.find_children("*", "CollisionObject3D", true, false):
			body.queue_free()
		var bounds := HeatGlow.model_bounds(model, spinner)
		model.position = -bounds.get_center()
		var euler := preview_rotation_deg * (PI / 180.0)
		spinner.basis = Basis.from_euler(euler)
		_slots.append(slot)
		_spinners.append(spinner)
		_base_scales.append(1.0 / maxf(bounds.get_longest_axis_size(), 0.01))
	selected = clampi(start_index, 0, levels.size() - 1)
	_offset = selected
	_layout()


func is_dragging() -> bool:
	return _dragging


## Animates to `index` and announces it.
func select(index: int) -> void:
	var target := clampi(index, 0, _slots.size() - 1)
	var changed := target != selected
	selected = target
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "_offset", float(selected), snap_time_s)
	if changed:
		selection_changed.emit(selected)


## Swipe handling. `area` = screen rectangle where a drag may start. Returns true if consumed.
func handle_input(event: InputEvent, area: Rect2) -> bool:
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed and area.has_point(button.position):
			_dragging = true
			_drag_px = 0.0
			_drag_velocity = 0.0
			_drag_start_offset = _offset
			if _tween != null:
				_tween.kill()
			return true
		if not button.pressed and _dragging:
			_dragging = false
			_release()
			return true
		return false
	var motion := event as InputEventMouseMotion
	if motion != null and _dragging:
		_drag_px += motion.relative.x
		_drag_velocity = motion.velocity.x
		var raw := _drag_start_offset - _drag_px / _step_px()
		var last := float(_slots.size() - 1)
		# Rubber band beyond the first / last mission.
		if raw < 0.0:
			raw *= 0.3
		elif raw > last:
			raw = last + (raw - last) * 0.3
		_offset = raw
		return true
	return false


func _process(delta: float) -> void:
	var axis := spin_axis.normalized()
	for spinner: Node3D in _spinners:
		spinner.rotate(axis, deg_to_rad(spin_deg_s) * delta)
	_layout()


func _release() -> void:
	var viewport_width := get_viewport().get_visible_rect().size.x
	var target := roundi(_offset)
	if absf(_drag_px) > viewport_width * switch_distance_fraction or absf(_drag_velocity) > switch_speed_px_s:
		target = selected + (1 if _drag_px < 0.0 else -1)
	select(target)


func _step_px() -> float:
	return maxf(1.0, get_viewport().get_visible_rect().size.x * step_fraction)


func _layout() -> void:
	if _camera == null:
		return
	var viewport := get_viewport().get_visible_rect().size
	var anchor_px := viewport * screen_anchor
	var anchor := _camera.project_position(anchor_px, depth)
	var step := _camera.project_position(anchor_px + Vector2(_step_px(), 0.0), depth) - anchor
	var visible_height := 2.0 * depth * tan(deg_to_rad(_camera.fov) * 0.5)
	var size := visible_height * size_fraction
	for i: int in range(_slots.size()):
		var distance := float(i) - _offset
		_slots[i].global_position = anchor + step * distance
		# Neighbours only appear while swiping / snapping (at rest they would sit behind the menu).
		_slots[i].visible = absf(distance) < 0.995
		var emphasis := lerpf(1.0, neighbour_scale, clampf(absf(distance), 0.0, 1.0))
		_slots[i].scale = Vector3.ONE * (size * _base_scales[i] * emphasis)
