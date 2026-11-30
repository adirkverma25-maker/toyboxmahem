class_name Building
extends Node3D
## Player building: walls, floors, stairs and roofs snapped to a world grid, made of wood or brick.
## Pieces are static colliders on Phys.WORLD (so they stop toys, bullets and sight lines), start weak and fill up
## while they build, and break when their health runs out. The host (or an offline game) owns them; guests ask
## the host to build ("gbuild") and claim their own hits ("gbdmg"); the host sends "build" / "unbuild" events and
## the whole list every 2 s (see host_session / guest_session).

## grid: cell width (x / z) and storey height
const S := 2.6
const H := 2.2
## roof height above its storey, panel thickness
const ROOF_H := 1.1
const T := 0.2
const KINDS := ["wall", "floor", "stairs", "roof"]
## stairs: this many steps a storey (0.37 m risers, under the toys' 0.56 m auto-step)
const STEPS := 6
const COST := 10
## per material: full health, seconds to finish building (health fills from 10% while it builds), colours
const MAT := {
	"wood": {"hp": 150.0, "build": 1.0, "main": "#c08a52", "edge": "#7a5230"},
	"brick": {"hp": 300.0, "build": 2.0, "main": "#b24a32", "edge": "#6e2c1e"},
}

var phys: Phys
## id -> {id, kind, key, mat, hp, max, born, node, vis, body, owner}
var pieces := {}
var by_key := {}
var next_id := 1
## host: tell the guests (set by HostSession)
var on_placed := Callable()
var on_removed := Callable()
var _meshes := {}
var _mats := {}
var _ghost: MeshInstance3D
var _ghost_ok: StandardMaterial3D
var _ghost_bad: StandardMaterial3D


func _init(p: Phys) -> void:
	phys = p
	name = "Building"
	_ghost = MeshInstance3D.new()
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost.visible = false
	add_child(_ghost)
	_ghost_ok = _ghost_mat("#7dffb0")
	_ghost_bad = _ghost_mat("#ff6b6b")


static func _ghost_mat(c: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(U.col(c), 0.35)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return m


static func key_str(k: Array) -> String:
	return "%s|%d|%d|%d|%d" % [k[0], k[1], k[2], k[3], k[4]]


# ------------------------------------------------------------------ where a piece goes
## The piece of `kind` you'd build now, standing at `feet` and looking along `dir`: [kind, ix, iy, iz, d].
## Walls sit on the grid line just ahead (d 0: along x at z = iz*S, d 1: along z at x = ix*S); floors in the cell
## ahead at your level (or the level you look down at); stairs rise away from you (d = 0 -z, 1 +x, 2 +z, 3 -x);
## roofs cap the cell ahead one storey up.
func target(kind: String, eye: Vector3, dir: Vector3, feet: Vector3) -> Array:
	var flat := Vector3(dir.x, 0, dir.z)
	flat = flat.normalized() if flat.length() > 0.01 else Vector3.FORWARD
	var lvl := floori((feet.y + 0.15) / H)
	var up := 1 if dir.y > 0.55 else 0
	match kind:
		"floor":
			if dir.y < -0.45:
				# looking down: the cell you look at, at the level you look at
				var h := phys.raycast(eye, dir, S * 2.2, true)
				var p: Vector3 = (h.point - dir * 0.05) if not h.is_empty() else eye + dir * S * 1.5
				return ["floor", floori(p.x / S), roundi(p.y / H), floori(p.z / S), 0]
			var q := feet + flat * S * 0.9
			return ["floor", floori(q.x / S), lvl + up, floori(q.z / S), 0]
		"wall":
			# the first grid line at least a body-width ahead (never on top of you)
			if absf(flat.x) > absf(flat.z):
				var ex := ceili((feet.x + 0.55) / S) if flat.x > 0 else floori((feet.x - 0.55) / S)
				return ["wall", ex, lvl + up, floori(feet.z / S), 1]
			var ez := ceili((feet.z + 0.55) / S) if flat.z > 0 else floori((feet.z - 0.55) / S)
			return ["wall", floori(feet.x / S), lvl + up, ez, 0]
		"stairs":
			var q := feet + flat * S * 0.75
			var d := (1 if flat.x > 0 else 3) if absf(flat.x) > absf(flat.z) else (2 if flat.z > 0 else 0)
			return ["stairs", floori(q.x / S), lvl + up, floori(q.z / S), d]
		"roof":
			var q := feet + flat * S * 0.6
			return ["roof", floori(q.x / S), lvl + up, floori(q.z / S), 0]
	return []


## Where a key sits in the world (the mesh / collider of that kind is built around this).
static func piece_xf(k: Array) -> Transform3D:
	var ix: int = k[1]
	var iy: int = k[2]
	var iz: int = k[3]
	var d: int = k[4]
	match String(k[0]):
		"floor":
			return Transform3D(Basis(), Vector3((ix + 0.5) * S, iy * H, (iz + 0.5) * S))
		"wall":
			if d == 0:
				return Transform3D(Basis(), Vector3((ix + 0.5) * S, iy * H + H / 2, iz * S))
			return Transform3D(Basis(Vector3.UP, PI / 2), Vector3(ix * S, iy * H + H / 2, (iz + 0.5) * S))
		"stairs":
			# turned to face its direction; the slope (and its solid wedge) is built into the mesh / shape
			return Transform3D(Basis(Vector3.UP, -PI / 2 * d), Vector3((ix + 0.5) * S, iy * H + H / 2, (iz + 0.5) * S))
		"roof":
			return Transform3D(Basis(), Vector3((ix + 0.5) * S, (iy + 1) * H, (iz + 0.5) * S))
	return Transform3D()


## Free spot, and (for walls) nobody standing in it.
func can_place(k: Array, actors: Array) -> bool:
	if k.is_empty() or by_key.has(key_str(k)):
		return false
	if k[0] != "wall":
		return true
	var xf := piece_xf(k)
	var along: Vector3 = xf.basis.x
	for a in actors:
		if not a.alive:
			continue
		var rel: Vector3 = a.pos - xf.origin
		var across := absf(rel.dot(xf.basis.z))
		var side := absf(rel.dot(along))
		if across < 0.5 and side < S / 2 + 0.3 and a.pos.y < xf.origin.y + H / 2 and a.pos.y + 1.7 > xf.origin.y - H / 2:
			return false
	return true


# ------------------------------------------------------------------ pieces
func place(k: Array, mat: String, by = null, id := -1) -> int:
	var ks := key_str(k)
	if by_key.has(ks):
		return -1
	if id < 0:
		id = next_id
	next_id = maxi(next_id, id + 1)
	var m: Dictionary = MAT[mat]
	var node := Node3D.new()
	node.transform = piece_xf(k)
	add_child(node)
	var vis := MeshInstance3D.new()
	vis.mesh = _mesh(k[0], mat)
	vis.scale = Vector3.ONE * 0.4
	node.add_child(vis)
	var body := StaticBody3D.new()
	body.collision_layer = Phys.WORLD
	body.collision_mask = 0
	body.set_meta("mat", "wood" if mat == "wood" else "cardboard")
	body.set_meta("build_id", id)
	for sp in _shapes(k[0]):
		var cs := CollisionShape3D.new()
		cs.shape = sp[0]
		cs.position = sp[1]
		body.add_child(cs)
	node.add_child(body)
	pieces[id] = {"id": id, "kind": k[0], "key": k.duplicate(), "mat": mat, "hp": m.hp * 0.1, "max": m.hp,
		"born": 0.0, "node": node, "vis": vis, "body": body, "owner": by}
	by_key[ks] = id
	if on_placed.is_valid():
		on_placed.call(id)
	return id


func remove(id: int) -> void:
	if not pieces.has(id):
		return
	var p: Dictionary = pieces[id]
	by_key.erase(key_str(p.key))
	(p.node as Node).queue_free()
	pieces.erase(id)
	if on_removed.is_valid():
		on_removed.call(id)


## Take damage. Returns true when it broke.
func damage(id: int, dmg: float) -> bool:
	if not pieces.has(id) or dmg <= 0:
		return false
	var p: Dictionary = pieces[id]
	p.hp -= dmg
	if p.hp <= 0:
		remove(id)
		return true
	return false


func piece_of(collider) -> int:
	if collider is Node and (collider as Node).has_meta("build_id"):
		var id := int((collider as Node).get_meta("build_id"))
		return id if pieces.has(id) else -1
	return -1


## Pieces caught in a blast: [[id, damage, point]] with falloff from the centre.
func blast(center: Vector3, radius: float, dmg: float) -> Array:
	var out := []
	for id in pieces:
		var c: Vector3 = (pieces[id].node as Node3D).position
		var d := c.distance_to(center)
		if d < radius + S * 0.6:
			out.append([id, dmg * clampf(1.0 - maxf(0, d - S * 0.5) / (radius + 0.5), 0.25, 1.0), c])
	return out


## Building up: health fills from 10% to full over the material's build time, the piece grows into place.
func update(dt: float) -> void:
	for id in pieces:
		var p: Dictionary = pieces[id]
		var bt: float = MAT[p.mat].build
		if p.born < bt:
			p.born += dt
			p.hp = minf(p.max, p.hp + p.max * 0.9 * dt / bt)
			(p.vis as Node3D).scale = Vector3.ONE * lerpf(0.4, 1.0, U.smoothstep(0, 1, clampf(p.born / bt, 0, 1)))


func clear() -> void:
	for id in pieces.keys():
		(pieces[id].node as Node).queue_free()
	pieces.clear()
	by_key.clear()
	next_id = 1
	_ghost.visible = false


## Every piece as [id, kind, ix, iy, iz, d, mat] (host -> guests every 2 s).
func list() -> Array:
	var out := []
	for id in pieces:
		var p: Dictionary = pieces[id]
		out.append([id, p.key[0], p.key[1], p.key[2], p.key[3], p.key[4], p.mat])
	return out


## Guest: make our pieces match the host's list.
func apply_list(arr: Array) -> void:
	var seen := {}
	for e in arr:
		var id := int(e[0])
		seen[id] = true
		if not pieces.has(id):
			place([String(e[1]), int(e[2]), int(e[3]), int(e[4]), int(e[5])], String(e[6]), null, id)
	for id in pieces.keys():
		if not seen.has(id):
			remove(id)


# ------------------------------------------------------------------ preview
func show_ghost(k: Array, ok: bool) -> void:
	if k.is_empty():
		_ghost.visible = false
		return
	_ghost.visible = true
	_ghost.mesh = _mesh(k[0], "wood")
	_ghost.material_override = _ghost_ok if ok else _ghost_bad
	_ghost.transform = piece_xf(k)


func hide_ghost() -> void:
	_ghost.visible = false


# ------------------------------------------------------------------ meshes / shapes
func _mat(c: String) -> StandardMaterial3D:
	if not _mats.has(c):
		_mats[c] = Mats.plastic(c, {"rough": 0.75, "clearcoat": 0.0})
	return _mats[c]


func _mesh(kind: String, mat: String) -> ArrayMesh:
	var mk := kind + "|" + mat
	if _meshes.has(mk):
		return _meshes[mk]
	var main := _mat(MAT[mat].main)
	var edge := _mat(MAT[mat].edge)
	var parts := []  # [Geo, material]
	match kind:
		"wall":
			parts.append([Geo.box(S - 0.1, H - 0.1, T), main])
			for e in [[Vector3(0, H / 2 - 0.05, 0), Vector3(S, 0.1, T + 0.04)], [Vector3(0, -H / 2 + 0.05, 0), Vector3(S, 0.1, T + 0.04)],
					[Vector3(S / 2 - 0.05, 0, 0), Vector3(0.1, H, T + 0.04)], [Vector3(-S / 2 + 0.05, 0, 0), Vector3(0.1, H, T + 0.04)]]:
				parts.append([Geo.box(e[1].x, e[1].y, e[1].z).translate(e[0].x, e[0].y, e[0].z), edge])
			for i in 3:
				var y := -H / 2 + H * (i + 1) / 4.0
				parts.append([Geo.box(S - 0.2, 0.03, T + 0.02).translate(0, y, 0), edge])
		"floor":
			parts.append([Geo.box(S - 0.1, T, S - 0.1), main])
			for e in [[Vector3(0, 0, S / 2 - 0.05), Vector3(S, T + 0.04, 0.1)], [Vector3(0, 0, -S / 2 + 0.05), Vector3(S, T + 0.04, 0.1)],
					[Vector3(S / 2 - 0.05, 0, 0), Vector3(0.1, T + 0.04, S)], [Vector3(-S / 2 + 0.05, 0, 0), Vector3(0.1, T + 0.04, S)]]:
				parts.append([Geo.box(e[1].x, e[1].y, e[1].z).translate(e[0].x, e[0].y, e[0].z), edge])
		"stairs":
			# real steps (each riser well under the auto-step height), rising toward -z, with a lip on every tread
			for i in STEPS:
				var h := (i + 1) * H / STEPS
				var z0 := S / 2 - (i + 1) * S / STEPS
				parts.append([Geo.box(S - 0.1, h, S / STEPS).translate(0, -H / 2 + h / 2, z0 + S / STEPS / 2), main])
				parts.append([Geo.box(S - 0.06, 0.05, 0.06).translate(0, -H / 2 + h + 0.005, z0 + S / STEPS - 0.03), edge])
		"roof":
			var cone := Geo.cone(S / sqrt(2.0), ROOF_H, 4).rotate_basis(Basis(Vector3.UP, PI / 4)).translate(0, ROOF_H / 2, 0)
			parts.append([cone, main])
			parts.append([Geo.box(S, 0.1, S).translate(0, 0.05, 0), edge])
	# one surface per material (two draw calls a piece)
	var by_mat := {}
	for pm in parts:
		if not by_mat.has(pm[1]):
			by_mat[pm[1]] = Geo.new()
		(by_mat[pm[1]] as Geo).merge(pm[0])
	var mesh := ArrayMesh.new()
	for mm in by_mat:
		var m := (by_mat[mm] as Geo).to_mesh(mm)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(0))
		mesh.surface_set_material(mesh.get_surface_count() - 1, mm)
	_meshes[mk] = mesh
	return mesh


## Collision for a piece: [[shape, offset]]. Stairs are a stack of solid step blocks (toys auto-step up them).
static func _shapes(kind: String) -> Array:
	match kind:
		"wall":
			var b := BoxShape3D.new()
			b.size = Vector3(S, H, T)
			return [[b, Vector3.ZERO]]
		"floor":
			var b := BoxShape3D.new()
			b.size = Vector3(S, T, S)
			return [[b, Vector3.ZERO]]
		"stairs":
			var out := []
			for i in STEPS:
				var h := (i + 1) * H / STEPS
				var b := BoxShape3D.new()
				b.size = Vector3(S, h, S / STEPS)
				out.append([b, Vector3(0, -H / 2 + h / 2, S / 2 - (i + 0.5) * S / STEPS)])
			return out
		_:
			var c := ConvexPolygonShape3D.new()
			c.points = PackedVector3Array([Vector3(-S / 2, 0, -S / 2), Vector3(S / 2, 0, -S / 2), Vector3(S / 2, 0, S / 2), Vector3(-S / 2, 0, S / 2), Vector3(0, ROOF_H, 0)])
			return [[c, Vector3.ZERO]]
