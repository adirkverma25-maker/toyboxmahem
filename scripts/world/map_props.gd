class_name MapProps
## Modelled props (assets/lantern/props.glb, built by tools/art/realism) drawn over the arenas' own colliders.

const SHEET := preload("res://assets/lantern/props.glb")

static var _meshes := {}


## "plains/Bush0" comes from the Crossroads kit, a plain name from the first sheet.
static func mesh(id: String) -> Mesh:
	if id.begins_with("plains/"):
		return plains(id.trim_prefix("plains/"))
	if id.begins_with("tree/"):
		return Nature.tree_mesh(id.trim_prefix("tree/"))
	if _meshes.is_empty():
		var sheet := SHEET.instantiate()
		for child in sheet.get_children():
			if child is MeshInstance3D:
				_meshes[str(child.name)] = tune(child.mesh)
		sheet.free()
	return _meshes[id]


static var _plains := {}

static func plains(id: String) -> Mesh:
	if _plains.is_empty():
		var sheet: Node = load("res://assets/crossroads/plains.glb").instantiate()
		for child in sheet.get_children():
			if child is MeshInstance3D:
				_plains[str(child.name)] = tune(child.mesh)
		sheet.free()
	return _plains[id]


## Leaf cards: soft edges through MSAA, and light coming through from behind so the shaded side is not black.
static func tune(m: Mesh) -> Mesh:
	for i in m.get_surface_count():
		var mat := m.surface_get_material(i) as BaseMaterial3D
		if mat == null or mat.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
			continue
		mat.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
		mat.alpha_antialiasing_edge = 0.3
		mat.alpha_scissor_threshold = 0.35
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mat.backlight_enabled = true
		mat.backlight = Color(0.34, 0.42, 0.2)
		if mat.resource_name.begins_with("Sakura"):
			mat.backlight = Color(0.55, 0.42, 0.46)
		elif mat.resource_name.begins_with("Plains"):
			mat.albedo_color = Color(1.45, 1.06, 0.76)
			mat.backlight = Color(0.62, 0.32, 0.10)
	return m


## One MultiMesh per model. colors (optional) tints each copy, used to darken cracked pieces.
static func scatter(parent: Node3D, m: Mesh, at: Array, colors := PackedColorArray()) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	mm.mesh = m
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
		if mm.use_colors:
			mm.set_instance_color(i, colors[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	parent.add_child(node)
	return node
