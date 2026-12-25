class_name StoryProps
## Models for Fallen City (assets/story/*.glb, built in Blender by tools/art/story): the shells' crews, the film
## studio and First Snow. A sheet is loaded the first time something on it is needed, so matches never pay for it.

const SHEETS := {"aliens": "res://assets/story/aliens.glb", "reels": "res://assets/story/reels.glb", "snow": "res://assets/story/snow.glb"}

static var _meshes := {}


static func mesh(sheet: String, id: String) -> Mesh:
	if not _meshes.has(sheet):
		var found := {}
		var scene: Node = (load(SHEETS[sheet]) as PackedScene).instantiate()
		for child in scene.get_children():
			if child is MeshInstance3D:
				found[str(child.name)] = child.mesh
		scene.free()
		_meshes[sheet] = found
	return _meshes[sheet][id]


static func put(parent: Node3D, sheet: String, id: String, p := Vector3.ZERO, yaw := 0.0, size := Vector3.ONE) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh(sheet, id)
	parent.add_child(n)
	n.position = p
	n.rotation.y = yaw
	n.scale = size
	return n


## Let the sheets go when the story closes.
static func clear() -> void:
	_meshes.clear()
