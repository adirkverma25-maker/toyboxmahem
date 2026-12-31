class_name Nature
## Shared realism pieces for the tabletop maps (3.7): needle trees, short grass, moving water, mist, baked skies and
## the marks on used plastic. Cards and skies come from tools/art/foliage/bake.py.

const DIR := "res://assets/foliage/"
static var _mats := {}
static var _meshes := {}


static func tex(id: String) -> Texture2D:
	return load(DIR + id)


static func low() -> bool:
	return str(Settings.get_v("quality")) == "low"


# ------------------------------------------------------------------ trees
static func leaf_mat(id: String) -> ShaderMaterial:
	if not _mats.has(id):
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/world/tree.gdshader")
		m.set_shader_parameter("leaf", tex(id + ".png"))
		_mats[id] = m
	return _mats[id]


## One branch: a card that leaves the trunk at `from`, heads along `dir` and droops by `droop`. inner / outer = how
## light it is at the trunk and the tip.
static func _branch(st: SurfaceTool, from: Vector3, dir: Vector3, length: float, width: float, droop: float, inner: float, outer: float, twist := 0.0) -> void:
	var side := dir.cross(Vector3.UP)
	if side.length() < 0.05: side = Vector3.RIGHT
	side = side.normalized().rotated(dir.normalized(), twist)
	var rows := []
	for k in 3:
		var t := k / 2.0
		var c := from + dir * length * t + Vector3.DOWN * droop * t * t
		rows.append([c - side * width * 0.5, c + side * width * 0.5, 1.0 - t, lerpf(inner, outer, t), t])
	var n := (Vector3.UP * 0.8 + dir).normalized()
	for k in 2:
		for q in [[k, 0], [k + 1, 0], [k + 1, 1], [k, 0], [k + 1, 1], [k, 1]]:
			var r: Array = rows[q[0]]
			st.set_color(Color(r[3], r[4], 0))
			st.set_normal(n)
			st.set_uv(Vector2(q[1], r[2]))
			st.add_vertex(r[q[1]])


## kind: spruce (about 5.4 m), cypress (5.5 m), pine (a bare trunk with a flat crown, 6.3 m).
static func tree_mesh(kind: String) -> ArrayMesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var r := RandomNumberGenerator.new()
	r.seed = 41
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trunk: Geo
	var core: Geo
	match kind:
		"spruce":
			for w in 13:
				var t := w / 12.0
				var y := lerpf(0.75, 5.0, t)
				var reach := lerpf(1.75, 0.34, pow(t, 0.86))
				for i in 7:
					var a := TAU * i / 7.0 + w * 1.3 + r.randf_range(-0.2, 0.2)
					var l := reach * r.randf_range(0.86, 1.12)
					_branch(st, Vector3(0, y, 0), Vector3(cos(a), lerpf(0.02, 0.75, t), sin(a)).normalized(), l, l * 1.05, l * 0.26, 0.15, 0.75 + 0.35 * t)
			for i in 3: _branch(st, Vector3(0, 4.8, 0), Vector3(0.02, 1, 0.02), 0.8, 0.4, 0.0, 0.7, 1.0, i * PI / 3)
			trunk = Geo.cylinder(0.04, 0.2, 5.0, 8).translate(0, 2.5, 0)
			core = Geo.cone(0.72, 3.9, 9).translate(0, 2.75, 0)
		"cypress":
			for w in 11:
				var t := w / 10.0
				var y := lerpf(0.45, 4.5, t)
				var wide := 0.50 * sin(PI * clampf(0.20 + t * 0.78, 0, 1)) + 0.08
				for i in 8:
					var a := TAU * i / 8.0 + w * 0.9 + r.randf_range(-0.2, 0.2)
					var o := Vector3(cos(a), 0, sin(a))
					_branch(st, Vector3(0, y, 0) + o * wide * 0.55, (Vector3.UP + o * 0.24).normalized(), r.randf_range(1.0, 1.3), 0.72, 0.0, 0.35, 1.0)
			trunk = Geo.cylinder(0.1, 0.16, 1.0, 8).translate(0, 0.5, 0)
			core = Geo.sphere(0.5, 10, 8).scale(0.86, 4.3, 0.86).translate(0, 2.85, 0)
		_:
			for i in 120:
				var q := sqrt((i + 0.5) / 120.0)
				var a := i * 2.39996
				var o := Vector3(cos(a), 0, sin(a))
				var from := o * q * 1.9 + Vector3(0, 5.15 + (1.0 - q * q) * 0.75, 0)
				_branch(st, from, (o * (0.35 + q) + Vector3.UP * (1.1 - q * 0.7)).normalized(), r.randf_range(0.8, 1.1), 0.95, 0.12, 0.35, 0.8 + 0.3 * (1.0 - q), r.randf_range(-0.5, 0.5))
			trunk = Geo.cylinder(0.16, 0.26, 5.4, 9).translate(0, 2.7, 0)
			core = Geo.sphere(1.0, 14, 8).scale(1.8, 0.34, 1.8).translate(0, 5.5, 0)
	var mesh := st.commit()
	mesh.surface_set_material(0, leaf_mat(kind))
	var bark := Real.mat("wood_table_001", {"grey": false, "tint": "#d6b999", "scale": 1.2, "rough": 1.0})
	for part in [[trunk, bark], [core, Mats.std("#1d2f14" if kind != "pine" else "#4a6a30", 1.0)]]:
		var m: Mesh = (part[0] as Geo).to_mesh(part[1])
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(0))
		mesh.surface_set_material(mesh.get_surface_count() - 1, part[1])
	_meshes[kind] = mesh
	return mesh


## Every tree of one kind in one draw. at: Array of Transform3D.
static func trees(root: Node3D, kind: String, at: Array) -> void:
	if at.is_empty(): return
	var n := MapProps.scatter(root, tree_mesh(kind), at)
	n.name = "Trees_" + kind


# ------------------------------------------------------------------ grass
## Short tufts over the map, never tall enough to hide a toy. allowed(x, z) -> height, or NAN where nothing grows.
static func grass(root: Node3D, rect: Rect2, count: int, tall: float, allowed: Callable, tint := Color(0.52, 0.74, 0.34)) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 77
	if low(): count /= 3
	var tufts := {}
	for i in count:
		var x := r.randf_range(rect.position.x, rect.end.x)
		var z := r.randf_range(rect.position.y, rect.end.y)
		if sin(x * 0.55 + sin(z * 0.4) * 2.0) + sin(z * 0.6 - x * 0.2) < r.randf_range(-1.8, 0.7): continue
		var y: float = allowed.call(x, z)
		if is_nan(y): continue
		var k := "Grass%d|%d|%d" % [i % 2, floori(x / 18.0), floori(z / 18.0)]
		if not tufts.has(k): tufts[k] = []
		var s := tall * r.randf_range(0.7, 1.15)
		tufts[k].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s * 1.25, s, s * 1.25)), Vector3(x, y - 0.02, z)))
	for k in tufts:
		var id: String = k.get_slice("|", 0)
		var mesh: Mesh = MapProps.plains(id)
		var key := "%s|%s|%s" % [id, tint.to_html(), low()]
		if not _mats.has(key):
			var m := ShaderMaterial.new()
			m.shader = preload("res://scripts/world/foliage.gdshader")
			m.set_shader_parameter("leaf", (mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture)
			m.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
			m.set_shader_parameter("through", Color(tint.r * 0.7, tint.g * 0.8, tint.b * 0.3))
			m.set_shader_parameter("far", 24.0 if low() else 40.0)
			m.set_shader_parameter("gust", 0.5)
			_mats[key] = m
		var node := MapProps.scatter(root, mesh, tufts[k])
		node.material_override = _mats[key]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 40.0 if low() else 56.0


# ------------------------------------------------------------------ water, mist, light
## opts: deep, sky (colours), drift (m/s, Vector2), foam 0..1, caustic 0..1, clear 0..1 (how much shows through)
static func water(opts := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/world/pond.gdshader")
	m.set_shader_parameter("noise", tex("noise.png"))
	for k in opts:
		m.set_shader_parameter(k, U.col(opts[k]) if opts[k] is String else opts[k])
	return m


static func mist(root: Node3D, at: Array, wide: float, tint := "#dbe5ea", thick := 0.34) -> void:
	if low() or at.size() < 2: return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in at.size() - 1:
		var a: Vector3 = at[i]
		var b: Vector3 = at[i + 1]
		var side := (b - a).cross(Vector3.UP).normalized() * wide * 0.5
		for q in [[a - side, 0.0], [b - side, 0.0], [b + side, 1.0], [a - side, 0.0], [b + side, 1.0], [a + side, 1.0]]:
			st.set_uv(Vector2(q[1], 0))
			st.add_vertex(q[0])
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/world/mist.gdshader")
	m.set_shader_parameter("noise", tex("noise.png"))
	m.set_shader_parameter("tint", U.col(tint))
	m.set_shader_parameter("thick", thick)
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(n)


## A stage light's beam from `from` down to `to`.
static func beam(root: Node3D, from: Vector3, to: Vector3, wide: float, strength := 0.16) -> void:
	if low(): return
	var g := Geo.cylinder(1.2, wide, from.distance_to(to), 28, 1, true)
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/world/stage_beam.gdshader")
	m.set_shader_parameter("noise", tex("noise.png"))
	m.set_shader_parameter("strength", strength)
	root.add_child(g.mesh_instance(m, (from + to) / 2, Traversal._y_to((from - to).normalized()), false))


## The marks of use over a held blaster's own materials (its skin stays as it is).
static func used(model: Node) -> void:
	if low(): return
	if not _mats.has("used"):
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/fx/used.gdshader")
		m.set_shader_parameter("marks", tex("plastic_rough.png"))
		m.set_shader_parameter("noise", tex("noise.png"))
		_mats["used"] = m
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.material_overlay != null or mi.mesh == null: continue
		var mat := mi.material_override if mi.material_override else mi.mesh.surface_get_material(0)
		if mat is StandardMaterial3D and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not mat.emission_enabled:
			mi.material_overlay = _mats["used"]
