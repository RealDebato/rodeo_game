extends TestCase
## Level catalogue, level data and the end-over-end start tumble of rocket bodies.


func test_all_levels_load_and_are_valid() -> void:
	assert_true(Levels.count() >= 2, "Envisat + Ariane upper stage")
	var ids: Array[String] = []
	for i: int in range(Levels.count()):
		var level := Levels.get_level(i)
		assert_true(level != null, Levels.PATHS[i])
		var problems := level.validate()
		assert_true(problems.is_empty(), "%s: %s" % [level.id, ", ".join(problems)])
		assert_true(not ids.has(level.id), "unique id " + level.id)
		ids.append(level.id)
		assert_true(level.difficulty >= 1 and level.difficulty <= 3, "%s: difficulty 1..3" % level.id)
		assert_true(not level.briefing.is_empty() and not level.mechanics.is_empty(),
				"%s: mission card text" % level.id)
		assert_true(level.debris.model_scene != null, "%s: preview model" % level.id)


func test_difficulty_increases_with_the_level() -> void:
	assert_eq(Levels.get_level(0).difficulty, 1, "level 1 is easy")
	assert_eq(Levels.get_level(1).difficulty, 2, "level 2 is medium")


func test_level_order_and_heat() -> void:
	var first := Levels.get_level(0)
	var second := Levels.get_level(1)
	assert_eq(first.debris.id, "envisat")
	assert_true(first.heat == null, "level 1 has no overheating")
	assert_eq(second.debris.id, "ariane_upper_stage")
	assert_true(second.heat != null, "level 2 has overheating")
	assert_true(second.rules.flat_spin, "rocket body tumbles end over end")


func test_selection_is_clamped() -> void:
	var before := Levels.selected_index
	Levels.select(99)
	assert_eq(Levels.selected_index, Levels.count() - 1)
	Levels.select(-3)
	assert_eq(Levels.selected_index, 0)
	Levels.select(before)


func test_flat_spin_is_perpendicular_to_the_long_axis() -> void:
	var definition := load("res://data/debris/ariane_upper_stage.tres") as DebrisDefinition
	assert_vec_near(InitialStateGenerator.min_inertia_axis(definition), Vector3.RIGHT, 1e-6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	for _i: int in range(20):
		var state := InitialStateGenerator.generate(definition, 45.0, rng, false, true)
		assert_near(rad_to_deg(state.angular_speed()), 45.0, 1e-3)
		var axis := state.rotation_basis() * Vector3.RIGHT
		assert_near(state.angular_momentum.normalized().dot(axis), 0.0, 1e-5, "L ⟂ long axis")
		assert_near(state.angular_velocity_world().normalized().dot(axis), 0.0, 1e-4, "no roll")


func test_flat_spin_also_works_with_random_orientation() -> void:
	var definition := load("res://data/debris/ariane_upper_stage.tres") as DebrisDefinition
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var state := InitialStateGenerator.generate(definition, 45.0, rng, true, true)
	var axis := state.rotation_basis() * Vector3.RIGHT
	assert_near(state.angular_momentum.normalized().dot(axis), 0.0, 1e-5)
