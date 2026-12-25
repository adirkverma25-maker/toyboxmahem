class_name StoryProps
## Models for Fallen City (assets/story/*.glb, built in Blender by tools/art/story): the shells' crews, the film
## studio and First Snow. A sheet is loaded the first time something on it is needed, so matches never pay for it.

const SHEETS := {"aliens": "res://assets/story/aliens.glb", "reels": "res://assets/story/reels.glb", "snow": "res://assets/story/snow.glb", "war": "res://assets/story/war.glb"}

## Too small for anyone to miss their shadow.
const SMALL := ["Clapper", "Cases", "Lamphead", "Chair", "Key", "Flame", "Wick", "Star", "Drift0", "Drift1", "Drift2", "RoundWindow", "WindowBay", "Bank"]

static var _meshes := {}


static func mesh(sheet: String, id: String) -> Mesh:
	if not _meshes.has(sheet):
		var found := {}
		var scene: Node = (load(SHEETS[sheet]) as PackedScene).instantiate()
		for child in scene.get_children():
			if child is MeshInstance3D:
				found[str(child.name)] = child.mesh
				_light(child.mesh, sheet)
		scene.free()
		_meshes[sheet] = found
	return _meshes[sheet].get(id)


## Dark hides and dark cloth vanish at night: lift them, with a rim of light so the shape still reads.
static func _light(m: Mesh, sheet: String) -> void:
	for i in m.get_surface_count():
		var mat := m.surface_get_material(i) as BaseMaterial3D
		if not mat or not mat.albedo_texture: continue
		var cloth := mat.resource_name.contains("Cloak") or mat.resource_name.contains("Mantle") or mat.resource_name.contains("LampArms")
		if sheet != "aliens" and not cloth: continue
		mat.albedo_color = Color(1.55, 1.55, 1.55) if cloth else Color(1.12, 1.16, 0.86)
		mat.rim_enabled = true
		mat.rim = 0.55 if cloth else 0.25
		mat.rim_tint = 0.35


static func put(parent: Node3D, sheet: String, id: String, p := Vector3.ZERO, yaw := 0.0, size := Vector3.ONE) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh(sheet, id)
	if n.mesh == null: push_warning("[story] no model %s/%s" % [sheet, id])
	n.lod_bias = 0.75 if sheet == "aliens" or id in ["Lamplighter", "Nutcracker"] else 0.4  # props thin out sooner with distance
	if id in SMALL: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	n.position = p
	n.rotation.y = yaw
	n.scale = size
	return n


## Sheet name -> {model name: mesh} for everything loaded so far.
static func loaded() -> Dictionary:
	return _meshes


## Load sheets ahead of time.
static func warm(sheets: Array) -> void:
	for s in sheets:
		if not _meshes.has(s): mesh(s, {"aliens": "HatchBody", "reels": "Tower", "snow": "Wick", "war": "Cap"}[s])


## Let the sheets go when the story closes.
static func clear() -> void:
	_meshes.clear()
