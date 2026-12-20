class_name HeatField
extends RefCounted
## Continuous surface heat of the debris, accumulated by the laser. Pure logic: no nodes, no
## rendering (HeatGlow uploads `bytes` as a 3D texture).
##
## Heat lives on a regular voxel grid in the debris body frame (metres from the centre of mass,
## so the heat rotates with the debris) covering the model's bounds. Every tick each voxel
## changes by the brush mask K around the laser hit (HeatConfig.mask_weight):
##   under the mask (K > 0):   dh/dt = K · r_heat        r_heat = 1/time_to_explode_s
##   elsewhere:                dh/dt = −r_cool           r_cool = 1/full_cooldown_s
## The result is the spatial and temporal sum of the deposited heat: a held beam builds one hot
## spot, a moving beam paints a continuous stroke, crossings and repeated passes add up.
## h is clamped to [0, 1]; any voxel reaching 1 means the debris explodes (step() returns true).
## Only "active" voxels (h > 0) are updated, so the cost scales with the heated area.

var config: HeatConfig
## Grid geometry: voxel (i, j, k) has its centre at origin + (i + ½, j + ½, k + ½) · voxel_size.
var origin: Vector3
var dims: Vector3i
var voxel_size: float
## Heat per voxel, index = i + j·dims.x + k·dims.x·dims.y.
var heat: PackedFloat32Array
## Heat quantized to 0..255 in the same layout (R8 texture data for the glow).
var bytes: PackedByteArray
## Set whenever `bytes` changed; the consumer clears it.
var dirty: bool = false

var _active: PackedInt32Array = PackedInt32Array()
var _is_active: PackedByteArray


## `bounds_body` = the debris model's bounding box in the body frame; the grid adds a margin of
## one mask radius so the brush never leaves it.
func _init(p_config: HeatConfig, bounds_body: AABB) -> void:
	config = p_config
	voxel_size = config.voxel_size_m
	var grown := bounds_body.grow(config.mask_radius_m + voxel_size)
	origin = grown.position
	dims = Vector3i(
			maxi(1, ceili(grown.size.x / voxel_size)),
			maxi(1, ceili(grown.size.y / voxel_size)),
			maxi(1, ceili(grown.size.z / voxel_size)))
	var count := dims.x * dims.y * dims.z
	heat.resize(count)
	heat.fill(0.0)
	bytes.resize(count)
	bytes.fill(0)
	_is_active.resize(count)
	_is_active.fill(0)


## Size of the grid in metres (body frame).
func extent() -> Vector3:
	return Vector3(dims) * voxel_size


## Advances the heat by one tick. `irradiated`: the laser hits the debris at `point_body`
## (body frame). Returns true if any voxel reached the explosion threshold.
func step(dt: float, irradiated: bool, point_body: Vector3 = Vector3.ZERO) -> bool:
	var cool := dt / config.full_cooldown_s
	var exploded := false
	if irradiated:
		# Brush voxels: net +K·r_heat. The uniform cooling below subtracts r_cool from every
		# active voxel, so add K·r_heat + r_cool here.
		var gain := dt / config.time_to_explode_s
		var reach := config.mask_radius_m
		var reach_squared := reach * reach
		var lo := _cell(point_body - Vector3.ONE * reach)
		var hi := _cell(point_body + Vector3.ONE * reach)
		for k: int in range(lo.z, hi.z + 1):
			for j: int in range(lo.y, hi.y + 1):
				for i: int in range(lo.x, hi.x + 1):
					var distance_squared := _center(i, j, k).distance_squared_to(point_body)
					if distance_squared >= reach_squared:
						continue
					var weight := config.mask_weight(sqrt(distance_squared))
					if weight <= 0.0:
						continue
					var index := i + j * dims.x + k * dims.x * dims.y
					heat[index] += weight * gain + cool
					if _is_active[index] == 0:
						_is_active[index] = 1
						_active.append(index)
	# Uniform cooling of all active voxels; drop the ones that reached zero.
	var write := 0
	for read: int in range(_active.size()):
		var index := _active[read]
		var h := heat[index] - cool
		if h >= 1.0 - 1e-5:  # tolerance: summed float steps must reach exactly 1.0
			exploded = true
			h = 1.0
		if h <= 0.0:
			heat[index] = 0.0
			bytes[index] = 0
			_is_active[index] = 0
			continue
		heat[index] = h
		bytes[index] = int(h * 255.0 + 0.5)
		_active[write] = index
		write += 1
	if write != _active.size() or not _active.is_empty():
		dirty = true
	_active.resize(write)
	return exploded


## Heat at a body-frame point (nearest voxel; 0 outside the grid).
func heat_at(point_body: Vector3) -> float:
	var cell := Vector3i(((point_body - origin) / voxel_size).floor())
	if cell.x < 0 or cell.y < 0 or cell.z < 0 or cell.x >= dims.x or cell.y >= dims.y or cell.z >= dims.z:
		return 0.0
	return heat[cell.x + cell.y * dims.x + cell.z * dims.x * dims.y]


func max_heat() -> float:
	var result := 0.0
	for index: int in _active:
		result = maxf(result, heat[index])
	return result


## Body-frame centre of the hottest voxel (Vector3.ZERO if nothing is warm).
func hottest_point() -> Vector3:
	var best := -1
	for index: int in _active:
		if best < 0 or heat[index] > heat[best]:
			best = index
	if best < 0:
		return Vector3.ZERO
	var plane := dims.x * dims.y
	return _center(best % dims.x, floori(float(best % plane) / dims.x), floori(float(best) / plane))


## Number of warm voxels.
func active_count() -> int:
	return _active.size()


func _cell(point_body: Vector3) -> Vector3i:
	var cell := Vector3i(((point_body - origin) / voxel_size).floor())
	return cell.clamp(Vector3i.ZERO, dims - Vector3i.ONE)


func _center(i: int, j: int, k: int) -> Vector3:
	return origin + (Vector3(i, j, k) + Vector3(0.5, 0.5, 0.5)) * voxel_size
