class_name HeatExplosion
extends Node3D
## One-shot explosion effect of overheated debris: fireball, flying fragments and a light flash.
## Built in code (CPU particles work on both the Mobile and the Compatibility renderer).
## Add it to the scene at the explosion point and call play(); emits `finished` and frees itself.

signal finished

## Overall size of the effect (1 = sized for a ~10 m rocket body).
@export var size_scale: float = 1.0

const FIREBALL_LIFETIME_S: float = 1.4
const FRAGMENT_LIFETIME_S: float = 4.0
const FLASH_ENERGY: float = 12.0
const FLASH_DURATION_S: float = 0.9

var _fireball: CPUParticles3D
var _fragments: CPUParticles3D
var _flash: OmniLight3D


func _ready() -> void:
	_fireball = _make_fireball()
	_fragments = _make_fragments()
	_flash = OmniLight3D.new()
	_flash.light_color = Color(1.0, 0.65, 0.3)
	_flash.light_energy = 0.0
	_flash.omni_range = 30.0 * size_scale
	add_child(_fireball)
	add_child(_fragments)
	add_child(_flash)


func play() -> void:
	_fireball.restart()
	_fragments.restart()
	_flash.light_energy = FLASH_ENERGY
	var tween := create_tween()
	tween.tween_property(_flash, "light_energy", 0.0, FLASH_DURATION_S).set_ease(Tween.EASE_OUT)
	get_tree().create_timer(FRAGMENT_LIFETIME_S).timeout.connect(_on_done)


func _on_done() -> void:
	finished.emit()
	queue_free()


func _make_fireball() -> CPUParticles3D:
	var particles := _base_particles(40, FIREBALL_LIFETIME_S)
	var mesh := QuadMesh.new()
	mesh.size = Vector2(2.5, 2.5) * size_scale
	mesh.material = _puff_material()
	particles.mesh = mesh
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 0.8 * size_scale
	particles.initial_velocity_min = 1.5 * size_scale
	particles.initial_velocity_max = 7.0 * size_scale
	particles.damping_min = 3.0
	particles.damping_max = 6.0
	particles.angle_min = -180.0
	particles.angle_max = 180.0
	particles.scale_amount_min = 0.8
	particles.scale_amount_max = 2.2
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.3))
	curve.add_point(Vector2(0.25, 1.0))
	curve.add_point(Vector2(1.0, 1.3))
	particles.scale_amount_curve = curve
	# Hot yellow core -> orange fire -> dark red -> fading grey smoke.
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.92, 0.55, 1.0))
	ramp.set_color(1, Color(0.12, 0.1, 0.1, 0.0))
	ramp.add_point(0.15, Color(1.0, 0.55, 0.12, 0.95))
	ramp.add_point(0.45, Color(0.75, 0.18, 0.04, 0.7))
	ramp.add_point(0.75, Color(0.25, 0.2, 0.2, 0.35))
	particles.color_ramp = ramp
	return particles


func _make_fragments() -> CPUParticles3D:
	var particles := _base_particles(36, FRAGMENT_LIFETIME_S)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.5, 0.12, 0.35) * size_scale
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.8, 0.8, 0.78)
	material.metallic = 0.6
	material.roughness = 0.4
	material.emission_enabled = true
	material.emission = Color(1.0, 0.3, 0.05)
	material.emission_energy_multiplier = 0.25
	mesh.material = material
	particles.mesh = mesh
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 1.5 * size_scale
	particles.initial_velocity_min = 4.0 * size_scale
	particles.initial_velocity_max = 12.0 * size_scale
	particles.angular_velocity_min = -360.0
	particles.angular_velocity_max = 360.0
	particles.particle_flag_rotate_y = true
	particles.scale_amount_min = 0.3
	particles.scale_amount_max = 1.1
	return particles


func _base_particles(amount: int, lifetime: float) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.emitting = false
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = amount
	particles.lifetime = lifetime
	particles.direction = Vector3.UP
	particles.spread = 180.0
	particles.gravity = Vector3.ZERO  # free fall in orbit: no visible gravity
	particles.local_coords = false
	return particles


## Soft round billboard puff, tinted by the particle colour ramp.
func _puff_material() -> StandardMaterial3D:
	var falloff := Gradient.new()
	falloff.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	falloff.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	falloff.add_point(0.45, Color(1.0, 1.0, 1.0, 0.7))
	var texture := GradientTexture2D.new()
	texture.gradient = falloff
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = texture
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.disable_receive_shadows = true
	return material
