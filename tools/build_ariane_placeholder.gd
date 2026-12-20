extends SceneTree
## Generates the primitive Ariane upper-stage placeholder (meshes + collision) as a .tscn.
##   godot --headless --path . -s res://tools/build_ariane_placeholder.gd
## Output: assets/models/ariane_upper_stage_placeholder/ariane_upper_stage_placeholder.tscn
##
## Loosely modelled on an Ariane 4 H10 third stage: Ø 2.6 m tank, ~12.5 m overall with engine
## nozzle and payload adapter. Body frame: long axis = X (+X = payload adapter, −X = engine).
## Two cable raceways and two thruster pods break the rotational symmetry (their side faces
## are what lets laser recoil change the roll rate). All surfaces use heat_surface.gdshader.
## Collision: layer 2 "debris" on one AnimatableBody3D, cylinders/boxes, convex hulls for cones.

const OUTPUT: String = "res://assets/models/ariane_upper_stage_placeholder/ariane_upper_stage_placeholder.tscn"
const SHADER_PATH: String = "res://src/heat/heat_surface.gdshader"
## Rotates a Y-aligned primitive so that its +Y (top) points along +X.
var ALONG_X := Basis(Vector3.BACK, -PI / 2.0)

var _root: Node3D
var _body: AnimatableBody3D
var _shader: Shader


func _initialize() -> void:
	_shader = load(SHADER_PATH) as Shader
	_root = Node3D.new()
	_root.name = "ArianeUpperStagePlaceholder"
	_body = AnimatableBody3D.new()
	_body.name = "Collision"
	_body.collision_layer = 2
	_body.collision_mask = 0
	_body.sync_to_physics = false
	_add(_root, _body)

	var tank := _material(Color(0.72, 0.73, 0.72), 0.25, 0.5)
	var bay := _material(Color(0.24, 0.25, 0.28), 0.5, 0.45)
	var grey := _material(Color(0.58, 0.59, 0.6), 0.4, 0.5)
	var raceway := _material(Color(0.72, 0.72, 0.7), 0.3, 0.6)
	var nozzle := _material(Color(0.16, 0.16, 0.18), 0.85, 0.35)

	_cylinder("Tank", 1.3, 1.3, 8.5, 0.5, tank, false)
	_cylinder("EquipmentBay", 1.32, 1.32, 0.7, 5.1, bay, false)
	_cylinder("PayloadAdapter", 0.55, 1.15, 0.6, 5.75, grey, true)
	_cylinder("AftSkirt", 1.3, 0.95, 0.8, -4.15, grey, true)
	_cylinder("EngineNozzle", 0.18, 0.55, 1.9, -5.5, nozzle, true)
	_box("RacewayTop", Vector3(8.0, 0.22, 0.36), Vector3(0.5, 1.38, 0.0), raceway)
	_box("RacewaySide", Vector3(8.0, 0.36, 0.22), Vector3(0.5, 0.0, -1.38), raceway)
	_box("ThrusterPodBottom", Vector3(0.7, 0.4, 0.45), Vector3(-3.2, -1.45, 0.0), bay)
	_box("ThrusterPodSide", Vector3(0.7, 0.45, 0.4), Vector3(-3.2, 0.0, 1.45), bay)

	var packed := PackedScene.new()
	var error := packed.pack(_root)
	if error == OK:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT.get_base_dir()))
		error = ResourceSaver.save(packed, OUTPUT)
	print("Saved %s" % OUTPUT if error == OK else "Failed: error %d" % error)
	_root.free()
	quit(0 if error == OK else 1)


## Cylinder or cone along X centred at x_center. top_radius is the +X end.
func _cylinder(part: String, top_radius: float, bottom_radius: float, height: float,
		x_center: float, material: ShaderMaterial, convex: bool) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = 32
	mesh.rings = 1
	mesh.material = material
	var transform := Transform3D(ALONG_X, Vector3(x_center, 0.0, 0.0))
	var shape: Shape3D
	if convex:
		shape = mesh.create_convex_shape(true, false)
	else:
		var cylinder := CylinderShape3D.new()
		cylinder.radius = top_radius
		cylinder.height = height
		shape = cylinder
	_part(part, mesh, shape, transform)


func _box(part: String, size: Vector3, center: Vector3, material: ShaderMaterial) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var shape := BoxShape3D.new()
	shape.size = size
	_part(part, mesh, shape, Transform3D(Basis.IDENTITY, center))


func _part(part: String, mesh: Mesh, shape: Shape3D, transform: Transform3D) -> void:
	var visual := MeshInstance3D.new()
	visual.name = part
	visual.mesh = mesh
	visual.transform = transform
	_add(_root, visual)
	var collision := CollisionShape3D.new()
	collision.name = part + "Shape"
	collision.shape = shape
	collision.transform = transform
	_add(_body, collision)


func _material(albedo: Color, metallic: float, roughness: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = _shader
	# Each game instance gets its own copy, so hot-spot uniforms never leak between scenes.
	material.resource_local_to_scene = true
	material.set_shader_parameter("albedo", albedo)
	material.set_shader_parameter("metallic", metallic)
	material.set_shader_parameter("roughness", roughness)
	return material


func _add(parent: Node, child: Node) -> void:
	parent.add_child(child)
	child.owner = _root
