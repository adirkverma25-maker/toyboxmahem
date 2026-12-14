class_name Collapse
extends Node3D
## A building coming down (looks only: Destruction has already broken the pieces). The upper storeys drop as
## one mass, crumpling as they go; where they land there's dust, debris and a pile of rubble that stays for
## the rest of the match. `landed` fires with the collapse info so the game can hurt whoever was under it.

const MAX_RUBBLE := 500
const GRAVITY := 14.0

## (info) the mass reached the ground
var landed := Callable()

var _falling: Array = []  # {node, info, t, drop, speed, tilt, dust_at}
var _rubble := MultiMesh.new()
var _rubble_at := 0
var _fx: Effects
var _audio: AudioEngine
var _debris: Debris
var _destruction: Destruction


func _init(d: Destruction, debris: Debris, fx: Effects, audio: AudioEngine) -> void:
	name = "Collapse"
	_destruction = d
	_debris = debris
	_fx = fx
	_audio = audio
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.9
	box.material = mat
	_rubble.transform_format = MultiMesh.TRANSFORM_3D
	_rubble.use_colors = true
	_rubble.mesh = box
	_rubble.instance_count = MAX_RUBBLE
	_rubble.visible_instance_count = 0
	var n := MultiMeshInstance3D.new()
	n.multimesh = _rubble
	n.custom_aabb = AABB(Vector3(-500, -500, -500), Vector3(1000, 1000, 1000))
	add_child(n)


## Start one (Destruction.on_collapse, before the pieces are removed).
func start(info: Dictionary) -> void:
	var b := Batcher.new()
	for id in info.ids:
		_destruction.add_to(b, id)
	var box: AABB = info.box
	var pivot := Node3D.new()
	pivot.position = Vector3(box.get_center().x, box.position.y, box.get_center().z)
	add_child(pivot)
	var mesh := Node3D.new()
	mesh.position = -pivot.position
	pivot.add_child(mesh)
	b.build(mesh)
	var drop := maxf(0.6, box.position.y - float(info.ground))
	_falling.append({"node": pivot, "info": info, "t": 0.0, "drop": drop, "speed": 0.0, "y0": pivot.position.y,
		"tilt": Vector3(U.rand(-0.05, 0.05), 0, U.rand(-0.05, 0.05)), "dust_at": 0.0,
		"colors": _colors(info.ids)})
	if _audio:
		_audio.collapse(box.get_center())


func _colors(ids: PackedInt32Array) -> Array:
	var out := []
	for i in mini(16, ids.size()):
		out.append(Destruction._color_of(_destruction.pieces[ids[randi() % ids.size()]].mat))
	return out


func clear() -> void:
	for f in _falling:
		(f.node as Node).queue_free()
	_falling.clear()
	_rubble.visible_instance_count = 0
	_rubble_at = 0


func _process(dt: float) -> void:
	for i in range(_falling.size() - 1, -1, -1):
		var f: Dictionary = _falling[i]
		f.t += dt
		f.speed += GRAVITY * dt
		var node: Node3D = f.node
		node.position.y -= f.speed * dt
		var done: float = clampf((f.y0 - node.position.y) / f.drop, 0.0, 1.0)
		# it pancakes: each storey folds into the one below
		node.scale.y = lerpf(1.0, 0.25, done)
		node.rotation = (f.tilt as Vector3) * done
		var box: AABB = f.info.box
		if _fx and f.t >= f.dust_at:
			f.dust_at = f.t + 0.07
			_dust(box, node.position.y, 5, 2.4, f.colors)
		if done >= 1.0:
			node.queue_free()
			_falling.remove_at(i)
			_impact(f)


func _impact(f: Dictionary) -> void:
	var box: AABB = f.info.box
	var ground: float = f.info.ground
	if _fx:
		_dust(box, ground + 0.6, 90, 4.5, f.colors)
	if _debris:
		for k in 14:
			var at := Vector3(U.rand(box.position.x, box.end.x), ground + U.rand(0.5, 2.0), U.rand(box.position.z, box.end.z))
			_debris.burst(at - Vector3.ONE * 0.7, at + Vector3.ONE * 0.7, U.pick(f.colors), "hard", Vector3(at.x - box.get_center().x, 0, at.z - box.get_center().z))
	# rubble: chunks scattered over the footprint, heaped toward the middle
	var area := box.size.x * box.size.z
	for k in clampi(int(area * 0.8), 40, 180):
		var u := U.rand(-0.55, 0.55)
		var w := U.rand(-0.55, 0.55)
		var heap := maxf(0.0, 1.0 - (u * u + w * w) * 3.0)
		var s := Vector3(U.rand(0.25, 1.0), U.rand(0.12, 0.35), U.rand(0.25, 0.8))
		var at := Vector3(box.get_center().x + u * box.size.x, ground + s.y * 0.35 + randf() * heap * 0.45, box.get_center().z + w * box.size.z)
		var rot := Basis.from_euler(Vector3(U.rand(-0.35, 0.35), U.rand(0, TAU), U.rand(-0.35, 0.35)))
		_rubble.set_instance_transform(_rubble_at, Transform3D(rot * Basis.from_scale(s), at))
		_rubble.set_instance_color(_rubble_at, (U.pick(f.colors) as Color).darkened(U.rand(0.05, 0.35)))
		_rubble_at = (_rubble_at + 1) % MAX_RUBBLE
		_rubble.visible_instance_count = maxi(_rubble.visible_instance_count, _rubble_at if _rubble_at > 0 else MAX_RUBBLE)
	if _audio:
		_audio.collapse_land(box.get_center())
	if landed.is_valid():
		landed.call(f.info)


func _dust(box: AABB, y: float, n: int, size: float, colors: Array) -> void:
	for i in n:
		# out from the edges of the footprint
		var at := Vector3(U.rand(box.position.x, box.end.x), y + U.rand(-0.3, 1.0), U.rand(box.position.z, box.end.z))
		var out := Vector3(at.x - box.get_center().x, 0, at.z - box.get_center().z).normalized()
		var c: Color = (U.pick(colors) as Color).lerp(Color("#cfc6b8"), 0.75)
		_fx.soft.emit(at, out * U.rand(0.5, 4.0) + Vector3(0, U.rand(0.1, 1.6), 0), c,
			U.rand(0.6, 1.1) * size, U.rand(1.6, 3.2), {"grow": 2.6, "drag": 1.6, "alpha": 0.7})
