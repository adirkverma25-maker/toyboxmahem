class_name MapProps
## Modelled props (assets/lantern/props.glb, built by tools/art/realism) drawn over the arenas' own colliders.

const SHEET := preload("res://assets/lantern/props.glb")

static var _meshes := {}


static func mesh(id: String) -> Mesh:
	if _meshes.is_empty():
		var sheet := SHEET.instantiate()
		for child in sheet.get_children():
			if child is MeshInstance3D:
				_meshes[str(child.name)] = tune(child.mesh)
		sheet.free()
	return _meshes[id]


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
		mat.backlight = Color(0.55, 0.42, 0.46) if mat.resource_name.begins_with("Sakura") else Color(0.34, 0.42, 0.2)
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
