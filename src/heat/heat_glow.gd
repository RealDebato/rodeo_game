class_name HeatGlow
extends RefCounted
## Presentation of a HeatField: uploads its voxel heat as a 3D texture (R8, linear filtering)
## to every heat_surface.gdshader material of a debris model, so the surface glows continuously
## where it is hot. Materials without the `heat_volume` uniform (e.g. Envisat) are ignored.
## The texture is re-uploaded only when the field changed (≈ 20 KB per upload for the rocket).

var _materials: Array[ShaderMaterial] = []
var _texture: ImageTexture3D
var _slices: Array[Image] = []


## Collects the heat-capable materials below `model_root` and binds them to `field`'s grid.
func _init(model_root: Node, field: HeatField) -> void:
	_collect(model_root)
	_texture = ImageTexture3D.new()
	_build_slices(field)
	_texture.create(Image.FORMAT_R8, field.dims.x, field.dims.y, field.dims.z, false, _slices)
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter("heat_enabled", true)
		material.set_shader_parameter("heat_volume", _texture)
		material.set_shader_parameter("volume_origin", field.origin)
		material.set_shader_parameter("volume_size", field.extent())
		material.set_shader_parameter("glow_energy", field.config.glow_energy)
		material.set_shader_parameter("scorch_darkening", field.config.scorch_darkening)
		material.set_shader_parameter("warning_heat", field.config.warning_heat)


func has_materials() -> bool:
	return not _materials.is_empty()


## Per frame: `body_to_world` = the debris node's global transform.
func update(field: HeatField, body_to_world: Transform3D) -> void:
	var world_to_body := body_to_world.affine_inverse()
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter("world_to_body", world_to_body)
	if field.dirty:
		field.dirty = false
		_build_slices(field)
		_texture.update(_slices)


## Bounding box of all meshes below `model_root`, in the frame of `frame_node` [m].
static func model_bounds(model_root: Node, frame_node: Node3D) -> AABB:
	var bounds := AABB()
	var first := true
	var to_frame := frame_node.global_transform.affine_inverse()
	for node: Node in model_root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		var box := (to_frame * mesh_instance.global_transform) * mesh_instance.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	return bounds


func _build_slices(field: HeatField) -> void:
	var plane := field.dims.x * field.dims.y
	_slices.resize(field.dims.z)
	for k: int in range(field.dims.z):
		_slices[k] = Image.create_from_data(field.dims.x, field.dims.y, false, Image.FORMAT_R8,
				field.bytes.slice(k * plane, (k + 1) * plane))


func _collect(node: Node) -> void:
	var mesh_instance := node as MeshInstance3D
	if mesh_instance != null:
		_add(mesh_instance.material_override)
		if mesh_instance.mesh != null:
			for surface: int in range(mesh_instance.mesh.get_surface_count()):
				_add(mesh_instance.get_surface_override_material(surface))
				_add(mesh_instance.mesh.surface_get_material(surface))
	for child: Node in node.get_children():
		_collect(child)


func _add(material: Material) -> void:
	var shader_material := material as ShaderMaterial
	if shader_material == null or _materials.has(shader_material) or shader_material.shader == null:
		return
	for uniform: Dictionary in shader_material.shader.get_shader_uniform_list():
		if uniform["name"] == "heat_volume":
			_materials.append(shader_material)
			return
