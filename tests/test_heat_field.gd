extends TestCase
## Overheating: continuous heat field built by a brush mask around the laser hit
## (spatial + temporal sum), cooling of non-irradiated surface, explosion threshold.

## Exactly representable in binary, so summed durations hit the thresholds without rounding.
const DT: float = 0.125
const BOUNDS := AABB(Vector3(-5.0, -1.5, -1.5), Vector3(10.0, 3.0, 3.0))
## Deliberately not on a voxel centre: the explosion time must not depend on the grid.
const SPOT := Vector3(1.07, 0.33, -0.21)


## 2 s heating as designed; 8 s cooling (instead of 10) keeps DT / cooldown exact in binary.
static func _config() -> HeatConfig:
	var config := HeatConfig.new()
	config.time_to_explode_s = 2.0
	config.full_cooldown_s = 8.0
	return config


static func _field() -> HeatField:
	return HeatField.new(_config(), BOUNDS)


## Runs the field for `seconds`; returns true if it exploded (stops at the explosion).
static func _run(field: HeatField, seconds: float, irradiated: bool, point: Vector3) -> bool:
	for _i: int in range(roundi(seconds / DT)):
		if field.step(DT, irradiated, point):
			return true
	return false


func test_default_config_is_valid_and_matches_the_design() -> void:
	var config := load("res://data/heat/default_heat.tres") as HeatConfig
	assert_true(config.validate().is_empty(), ", ".join(config.validate()))
	assert_near(config.time_to_explode_s, 2.0, 1e-6, "2 s of irradiation until explosion")
	assert_near(config.full_cooldown_s, 10.0, 1e-6, "full decay in 10 s")


func test_mask_is_full_in_the_core_and_fades_to_zero() -> void:
	var config := _config()
	assert_near(config.mask_weight(0.0), 1.0, 1e-6)
	assert_near(config.mask_weight(config.core_radius_m), 1.0, 1e-6)
	var middle := config.mask_weight((config.core_radius_m + config.mask_radius_m) * 0.5)
	assert_true(middle > 0.2 and middle < 0.8, str(middle))
	assert_near(config.mask_weight(config.mask_radius_m), 0.0, 1e-6)


func test_held_beam_explodes_after_time_to_explode() -> void:
	var field := _field()
	assert_true(not _run(field, 1.875, true, SPOT), "no explosion before 2 s")
	assert_near(field.max_heat(), 0.9375, 1e-5)
	assert_true(field.step(DT, true, SPOT), "explodes at 2 s")


func test_heat_is_a_continuous_spot_not_a_cell() -> void:
	var field := _field()
	_run(field, 1.0, true, SPOT)
	var config := field.config
	assert_near(field.heat_at(SPOT), 0.5, 1e-5, "full rate at the hit")
	assert_true(field.heat_at(SPOT + Vector3(0.1, 0.0, 0.0)) > 0.45, "neighbourhood heats almost as much")
	var ring := field.heat_at(SPOT + Vector3(0.0, (config.core_radius_m + config.mask_radius_m) * 0.5, 0.0))
	assert_true(ring > 0.0 and ring < 0.45, "falloff ring is partly heated: %s" % ring)
	assert_near(field.heat_at(SPOT + Vector3(1.5, 0.0, 0.0)), 0.0, 1e-6, "far surface stays cold")


func test_moving_beam_paints_a_continuous_stroke() -> void:
	var field := _field()
	# Sweep 2 m in 2 s along X (0.0625 m per tick).
	for i: int in range(16):
		field.step(DT, true, Vector3(-1.0 + 0.125 * i, 0.0, 0.0))
	var samples: Array[float] = []
	for x: float in [-0.8, -0.4, 0.0, 0.4, 0.75]:
		samples.append(field.heat_at(Vector3(x, 0.0, 0.0)))
	for value: float in samples:
		assert_true(value > 0.05, "every point of the stroke is warm: %s" % [samples])
	assert_true(field.max_heat() < 0.5, "a moving beam heats far less than a held one")


func test_repeated_passes_add_up_until_explosion() -> void:
	var field := _field()
	var exploded := false
	var passes := 0
	while not exploded and passes < 40:
		passes += 1
		# Back and forth over the same 3 m line (0.25 m per tick, 1.5 s per pass).
		for i: int in range(12):
			var x := -1.5 + 0.25 * i if passes % 2 == 1 else 1.25 - 0.25 * i
			if field.step(DT, true, Vector3(x, 0.0, 0.0)):
				exploded = true
				break
	assert_true(exploded, "temporal sum: revisiting the same area overheats it")
	assert_true(passes >= 3, "but not on the first passes (took %d)" % passes)


func test_heat_decays_completely_in_full_cooldown_time() -> void:
	var field := _field()
	_run(field, 1.875, true, SPOT)  # 0.9375 of the threshold
	_run(field, 7.375, false, Vector3.ZERO)
	assert_true(field.active_count() > 0, "still warm after 7.375 s")
	_run(field, 0.125, false, Vector3.ZERO)
	assert_true(field.active_count() == 0, "0.9375 of the threshold is gone after 0.9375 × 8 s = 7.5 s")
	assert_near(field.max_heat(), 0.0, 1e-6)


func test_cooled_spot_must_be_heated_again() -> void:
	var field := _field()
	_run(field, 1.5, true, SPOT)  # 0.75
	_run(field, 5.0, false, Vector3.ZERO)  # 0.75 − 5/8 = 0.125
	assert_true(not _run(field, 1.625, true, SPOT), "0.125 + 0.8125 < 1")
	assert_true(_run(field, 0.125, true, SPOT), "0.125 + 0.875 = 1")


func test_hits_outside_the_grid_are_clamped_safely() -> void:
	var field := _field()
	assert_true(not field.step(DT, true, Vector3(100.0, 100.0, 100.0)))
	assert_near(field.max_heat(), 0.0, 1e-6, "too far from any voxel to heat it")


func test_hottest_point_and_texture_bytes() -> void:
	var field := _field()
	_run(field, 1.0, true, SPOT)
	assert_true(field.hottest_point().distance_to(SPOT) < field.config.core_radius_m + 0.01)
	assert_true(field.dirty, "texture data marked for upload")
	var max_byte := 0
	for value: int in field.bytes:
		max_byte = maxi(max_byte, value)
	assert_eq(max_byte, 128, "0.5 heat -> 128/255")
