extends RefCounted
## Crossroads: a railway station out on the plains. West of the line is an acre of farm (48 x 84 m), east of it the
## station with its clubhouse, a dry creek and red rocks. Two tracks run north to south between them; trains use the
## eastern one (crossroads_ambient.gd). Models: tools/art/crossroads/plains.py.
const X0 := -60.0
const X1 := 56.0
const Z1 := 42.0
const SIDING := -7.5  # x of the track the freight cars stand on
const LINE := -1.0  # x of the track the trains use
const DECK := 1.3
const POND := Vector4(-49, -24, 6.5, 5)
const WATER := -0.16
const BUILDINGS := {
	"clubhouse": {"x0": 9.0, "x1": 26.0, "z0": -32.0, "z1": -8.0, "roof": 10.2, "arcade": "w", "depth": 3.0,
		"wall": "#dc9a45", "trim": "#6d3a22", "floor": "#a5673a",
		"stairs": {"axis": "z", "a": 25.2, "bdir": 1, "s": -23.0, "dir0": 1},
		"doors": [["w", -20.0, 3.2, 3.0], ["w", -11.5, 1.8, 2.8], ["w", -28.5, 1.8, 2.8], ["n", 17.0, 2.0, 2.8], ["s", 17.0, 2.4, 2.8]]},
}
const VIEWS := [
	[Vector3(30, 26, 40), Vector3(-6, 0, -4)],
	[Vector3(-14, 3.0, 5.5), Vector3(14, 4.5, -18)],
	[Vector3(-57, 4.5, 2), Vector3(-30, 3, 16)],
	[Vector3(-41.5, 1.7, -17.5), Vector3(-50, 1.4, -31)],
	[Vector3(4.8, 2.1, -4), Vector3(4.0, 2.4, -26)],
	[Vector3(12.5, 2.0, -9.8), Vector3(20, 1.2, -27)],
	[Vector3(40, 2.6, 13), Vector3(50, 2, -26)],
	[Vector3(-23, 1.8, 26), Vector3(-30, 2.6, 13)],
	[Vector3(-54, 1.7, 27), Vector3(-44, 1.6, 36)],
	[Vector3(12, 11.9, -10), Vector3(-30, 1, 14)],
	[Vector3(27, 2.2, 4), Vector3(8, 4.6, 14)],
	[Vector3(-34, 1.7, -4), Vector3(-26, 1.5, -30)],
	[Vector3(-31.5, 1.7, 25.5), Vector3(-22, 1.0, 16)],
	[Vector3(-3.6, 1.7, 36), Vector3(-1.0, 0.4, -10)],
	[Vector3(-28.0, 4.2, 2.5), Vector3(-37, 0, -8)],
]
const PADS := [
	{"pos": Vector3(33, 0, -21.5), "to": Vector3(20.5, 10.2, -12)},
	{"pos": Vector3(11.5, 0, 21), "to": Vector3(16, 5.6, 16.7)},
	{"pos": Vector3(-16.5, 0, 21), "to": Vector3(-26.6, 7.9, 19)},
	{"pos": Vector3(-15, 0, -17), "to": Vector3(3.5, 4.75, -24)},
	{"pos": Vector3(-38, 0, -16), "to": Vector3(-25.5, 4.75, -30)},
]
const ZIPS := [
	{"a": Vector3(9.8, 11.4, -14), "b": Vector3(-27.6, 9.5, 14)},
	{"a": Vector3(9.8, 11.4, -28), "b": Vector3(-37, 1.45, -24)},
	{"a": Vector3(18.4, 6.9, 14), "b": Vector3(50, 1.9, -17)},
]
const HOMES := [1, 4, 0]

static func sites() -> Array:
	var h := []
	for p in [["Clubhouse", 16.5, -20], ["Barn", -28, 19], ["Windmill", -38, -27], ["Water Stop", 21, 14],
			["Red Rocks", 49, -20], ["Berry Rows", -48, 12], ["Crossing", 5.5, 0]]:
		h.append({"name": p[0], "pos": Vector3(p[1], height(p[1], p[2]), p[2]), "radius": 4.4, "height": 4.5})
	return h

static func sectors() -> Array:
	var h := sites()
	var out := []
	for i in 6:
		out.append(Modes.sector(h[i], "CBWSRF"[i], ["Club", "Barn", "Mill", "Water", "Rocks", "Berries"][i]))
	return out

static func creek_x(z: float) -> float:
	return 43.0 + 3.0 * sin(z * 0.09)

## What toys walk on. Everything the ground shader and the visual mesh add on top is looks only.
static func height(x: float, z: float) -> float:
	var h := 0.0
	var reach := 1.0 - smoothstep(Z1 + 8, Z1 + 40, absf(z))  # the creek flattens out past the map
	h -= 1.7 * (1.0 - smoothstep(1.6, 5.6, absf(x - creek_x(z)))) * reach
	h -= 0.75 * (1.0 - smoothstep(0.55, 1.0, Vector2((x - POND.x) / POND.z, (z - POND.y) / POND.w).length()))
	h += 2.1 * (1.0 - smoothstep(3.0, 9.0, Vector2(x - 53, z + 24).length()))
	return h

## Low swells of the open plain, outside the fence only.
static func swell(x: float, z: float) -> float:
	var out := maxf(maxf(x - X1 - 3, X0 - 3 - x), absf(z) - Z1 - 3)
	var lift := smoothstep(0.0, 40.0, out) * smoothstep(9.0, 26.0, absf(x + 4.0))
	return lift * (2.6 + 2.2 * sin(x * 0.061 + 1.3) * cos(z * 0.047) + 1.1 * sin(z * 0.11 + x * 0.03))

static func in_rect(x: float, z: float, r: Array, soft := 0.7) -> float:
	return smoothstep(-soft, soft, minf(minf(x - r[0], r[1] - x), minf(z - r[2], r[3] - z)))

const BERRIES := [-57.5, -39.0, 4.0, 24.0]
const WHEAT := [-57.5, -38.0, 27.5, 40.5]
const PUMPKINS := [-34.0, -18.0, -22.0, -8.0]

## r road, g grass, b gravel, a ploughed soil
static func ground_mix(x: float, z: float) -> Color:
	var road := 1.0 - smoothstep(2.2, 3.6, absf(z))
	for r in [[-20.0, -12.5, -40.0, 40.0], [-38.0, -14.0, 5.0, 31.0], [7.0, 29.0, -35.0, -4.0], [10.0, 26.0, 4.0, 24.0], [-34.0, -13.0, -38.0, -24.0]]:
		road = maxf(road, in_rect(x, z, r, 1.6) * 0.62)
	var rail := 1.0 - smoothstep(2.0, 3.3, minf(absf(x - SIDING), absf(x - LINE)))
	var bed := (1.0 - smoothstep(1.4, 3.4, absf(x - creek_x(z)))) * 0.72 * (1.0 - smoothstep(Z1 + 8, Z1 + 30, absf(z)))
	var soil := maxf(in_rect(x, z, BERRIES), maxf(in_rect(x, z, WHEAT), in_rect(x, z, PUMPKINS)))
	var rocky := 1.0 - smoothstep(5.0, 12.0, Vector2(x - 53, z + 24).length())
	return Color(road, 0.56 * (1.0 - soil) * (1.0 - bed) * (1.0 - rocky * 0.8), maxf(rail, maxf(bed, rocky * 0.45)), soil)

var root: Node3D
var phys: Phys
var b: Builder
var lights := []
var warm := []  # lamps that burn all day and are turned up at dusk
var draws := {}
var rng := RandomNumberGenerator.new()
var out := {}
var plank := Real.mat("white_planks_clean", {"tint": "#c4583a", "scale": 2.4})
var gold := Real.mat("white_planks_clean", {"tint": "#dc9a45", "scale": 2.6})
var cream := Real.mat("white_planks_clean", {"tint": "#ecd3a0", "scale": 2.6})
var oak := Real.mat("oak_veneer_01", {"grey": true, "tint": "#7d5033", "scale": 2.0})
var deckwood := Real.mat("wood_floor", {"grey": true, "tint": "#95643c", "scale": 3.4})
var brick := Real.mat("large_sandstone_blocks_01", {"tint": "#d08a58", "scale": 1.7})
var tiles := Real.mat("clay_roof_tiles_02", {"grey": true, "tint": "#b8693f", "scale": 2.0})
var iron := Real.mat("metal_plate", {"tint": "#7a6458", "scale": 1.5})

func place(id: String, x: float, z: float, yaw := 0.0, s := 1.0, y := INF) -> Transform3D:
	if not draws.has(id): draws[id] = []
	var xf := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), Vector3(x, height(x, z) if y == INF else y, z))
	draws[id].append(xf)
	return xf

## A rock toys can climb: the collider is the model's own hull.
func rock(id: String, x: float, z: float, yaw: float, s: float, sink := 0.12) -> void:
	var xf := place(id, x, z, yaw, s, height(x, z) - sink * s)
	var hull: ConvexPolygonShape3D = MapProps.plains(id).create_convex_shape(true, true)
	var pts := []
	for p in hull.points: pts.append(xf * p)
	phys.convex(pts, "stone")

func scatter() -> void:
	for id in draws:
		# a chunk per 40 m, so what is behind you is not drawn
		var chunks := {}
		for xf in draws[id]:
			var k := Vector2i(floori(xf.origin.x / 40.0), floori(xf.origin.z / 42.0))
			if absf(xf.origin.x) > 62 or absf(xf.origin.z) > 44:  # the far country in quarters
				k = Vector2i(9 if xf.origin.x > 0 else -9, 9 if xf.origin.z > 0 else -9)
			if not chunks.has(k): chunks[k] = []
			chunks[k].append(xf)
		for k in chunks:
			var node := MapProps.scatter(root, MapProps.plains(id), chunks[k])
			node.name = "%s_%d_%d" % [id, k.x, k.y]
			# small things, and everything past the fence, cast no shadow; small things vanish far away
			var at := Vector2(k.x + 0.5, k.y + 0.5) * Vector2(40, 42)
			if id in ["Sage", "Rock2", "Bogies", "Track", "Pole", "Bush0", "Bush1"] or id.begins_with("Mesa") or absf(at.x) > 80 or absf(at.y) > 63:
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if id in ["Sage", "Rock2"]:
				node.visibility_range_end = 55.0

# ------------------------------------------------------------------ ground
func noise_texture() -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = 1869
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.018
	n.fractal_octaves = 5
	var img := n.get_seamless_image(256, 256)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func patch(x0: float, x1: float, z0: float, z1: float, step: float, mat: Material, skip_middle := false) -> MeshInstance3D:
	var nx := roundi((x1 - x0) / step)
	var nz := roundi((z1 - z0) / step)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var y := func(x: float, z: float) -> float:
		var hill := swell(x, z)
		var mix := ground_mix(x, z)
		# displacement: clods and hummocks up to 6 cm, flat on roads and rails
		var lump := (sin(x * 1.9 + sin(z * 1.3) * 1.4) * sin(z * 2.3 + x * 0.6)) * 0.045 * (1.0 - mix.r) * (1.0 - clampf(mix.b * 1.4, 0, 1))
		return height(x, z) + hill + lump - (0.10 if skip_middle and hill < 0.05 else 0.02)
	for j in nz + 1:
		for i in nx + 1:
			var x := x0 + i * step
			var z := z0 + j * step
			v.append(Vector3(x, y.call(x, z), z))
			n.append(Vector3(y.call(x - 0.5, z) - y.call(x + 0.5, z), 1.0, y.call(x, z - 0.5) - y.call(x, z + 0.5)).normalized())
			c.append(ground_mix(x, z))
	for j in nz:
		for i in nx:
			var x := x0 + (i + 0.5) * step
			var z := z0 + (j + 0.5) * step
			if skip_middle and x > X0 - 2 + step and x < X1 + 2 - step and absf(z) < Z1 + 2 - step: continue
			var a := j * (nx + 1) + i
			idx.append_array([a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi

func terrain() -> void:
	var noise := noise_texture()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/world/plains_ground.gdshader")
	mat.set_shader_parameter("noise", noise)
	for t in [["sand", "coast_sand_01"], ["grass", "leafy_grass"], ["stone", "tarred_gravel"]]:
		mat.set_shader_parameter(t[0], Real.tex(t[1], "diff"))
		mat.set_shader_parameter(t[0] + "_n", Real.tex(t[1], "nor"))
	mat.set_shader_parameter("rich", Real._hq())
	mat.set_shader_parameter("pond", POND)
	mat.set_shader_parameter("level", WATER)
	out.ground = mat
	for i in 3:
		patch(X0 - 2 + i * 40.0, X0 - 2 + (i + 1) * 40.0, -Z1 - 2, Z1 + 2, 1.0, mat)
	patch(-172, 172, -172, 172, 8.0, mat, true)
	var faces := PackedVector3Array()
	for x in range(int(X0) - 1, int(X1) + 1):
		for z in range(-int(Z1) - 1, int(Z1) + 1):
			for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				faces.append(Vector3(x + d.x, height(x + d.x, z + d.y), z + d.y))
	phys.trimesh(faces, "stone")
	var mid := (X0 + X1) / 2
	for s in [-1, 1]:
		phys.box(Vector3(mid + s * ((X1 - X0) / 2 + 0.5), 14, 0), Vector3(0.5, 18, Z1 + 1), "wood")
		phys.box(Vector3(mid, 14, s * (Z1 + 0.5)), Vector3((X1 - X0) / 2 + 1, 18, 0.5), "wood")
	var sky := Weather.painted_sky(Mats.basic("#ffffff", backdrop_texture(), false, true))
	root.add_child(Geo.cylinder(176, 176, 150, 64, 1, true).mesh_instance(sky, Vector3(0, 46, 0), Basis(), false))
	var lid := Weather.painted_sky(Mats.basic("#efd9ae", null, false, true))
	root.add_child(Geo.circle(180, 48).mesh_instance(lid, Vector3(0, 119, 0), Basis(Vector3.RIGHT, PI / 2), false))
	# the pond
	var water := ShaderMaterial.new()
	water.shader = preload("res://scripts/world/pond.gdshader")
	water.set_shader_parameter("noise", noise)
	var disc := preload("res://scripts/world/pond.gd").new()
	disc.setup(water)
	disc.mesh = Geo.circle(1.0, 40).rotate_basis(Basis(Vector3.RIGHT, -PI / 2)).scale(POND.z * 0.98, 1, POND.w * 0.98).to_mesh(water)
	disc.position = Vector3(POND.x, WATER, POND.y)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(disc)
	out.water = water

## The painted sky: cream haze with three rows of mesas going pale with distance.
static func backdrop_texture() -> Texture2D:
	return Tex.make("crossroads:backdrop", 2048, 512, func(ci: CanvasItem):
		Tex.vgradient(ci, Rect2(0, 0, 2048, 512), [[0.0, Color("#efd9ae")], [0.12, Color("#ecd3a4")], [0.34, Color("#e6c891")], [0.60, Color("#f1ddb2")], [1.0, Color("#efd3a0")]])
		var r := U.seeded(1869)
		for i in 22:
			var cx := r.next() * 2048.0
			var cy := 60.0 + r.next() * 190.0
			for k in 7:
				var rx := 50.0 + r.next() * 90.0
				for w in [-2048, 0, 2048]:
					ci.draw_colored_polygon(Tex.ellipse_points(cx + w + (k - 3) * rx * 0.7, cy + r.next() * 9.0, rx, rx * 0.10), Color(1, 0.96, 0.85, 0.16))
		for row in [[348.0, 46.0, Color("#dcae7c"), 9], [356.0, 34.0, Color("#cf935c"), 13], [366.0, 17.0, Color("#bd7a42"), 21]]:
			var tops := []
			for i in row[3]: tops.append([r.next(), 0.35 + 0.65 * r.next()])
			var pts := PackedVector2Array()
			for s in 513:
				var u: float = float(s % 512) / 512.0 * float(row[3])
				var t: Array = tops[int(u) % int(row[3])]
				var f: float = u - floorf(u)
				# flat tops, steep shoulders, a skirt of rubble
				var half: float = 0.18 + 0.24 * t[0]
				var butte := 1.0 - smoothstep(half * 0.80, half * 0.92, absf(f - 0.5))
				var skirt := 1.0 - smoothstep(half * 0.8, half * 1.7, absf(f - 0.5))
				pts.append(Vector2(s * 4.0, row[0] - row[1] * t[1] * (butte * 0.62 + skirt * 0.38) - 1.5 * sin(u * 9.0)))
			pts.append(Vector2(2048, 512))
			pts.append(Vector2(0, 512))
			ci.draw_colored_polygon(pts, row[2])
		Tex.vgradient(ci, Rect2(0, 340, 2048, 172), [[0.0, Color(0.95, 0.84, 0.63, 0.0)], [0.25, Color(0.93, 0.80, 0.58, 0.75)], [1.0, Color("#e6c48d")]])
	, {"placeholder": Color("#ecd3a0")})

# ------------------------------------------------------------------ railway
func freight(key: String, cz: float, kind: String, paint: Material) -> void:
	var L := 12.0
	var x := SIDING
	b.box([x - 2.3, DECK - 0.3, cz - L / 2], [x + 2.3, DECK, cz + L / 2], oak, "wood")
	place("Bogies", x, cz)
	phys.box(Vector3(x, 0.5, cz), Vector3(1.2, 0.5, L / 2 - 0.6), "wood")
	var tall := 2.8 if kind == "box" else 1.15
	if kind != "flat":
		for side in [-1, 1]:
			for k in 6:
				if k in [2, 3]: continue  # the doorway
				var z0 := cz - L / 2 + k * 2.0
				var px: float = x + side * 2.2
				b.breakable_box([px - 0.09, DECK, z0], [px + 0.09, DECK + tall, z0 + 2.0], paint, "hard", key, "wood", {"struct": key, "level": 0, "bear": 2.0, "tile": 0.42})
		for e in [-1, 1]:
			for k in 2:
				var ez: float = cz + e * (L / 2 - 0.09)
				b.breakable_box([x - 2.1 + k * 2.1, DECK, ez - 0.09], [x + k * 2.1, DECK + tall, ez + 0.09], paint, "hard", key, "wood", {"struct": key, "level": 0, "bear": 2.0, "tile": 0.42})
	if kind == "box":
		for k in 4:
			var z0 := cz - L / 2 - 0.15 + k * (L + 0.3) / 4
			b.breakable_box([x - 2.45, DECK + tall, z0], [x + 2.45, DECK + tall + 0.16, z0 + (L + 0.3) / 4], iron, "floor", key + "-roof", "metal", {"struct": key, "level": 1, "walk": true})
		# a door slid open on each side, and the frame round it
		b.begin(key, DECK + tall)
		for side in [-1, 1]:
			b.box([x + side * 2.36 - 0.05, DECK + 0.05, cz + 2.0], [x + side * 2.36 + 0.05, DECK + tall - 0.05, cz + 5.0], oak, "")
			b.box([x + side * 2.38 - 0.04, DECK + tall - 0.12, cz - 2.2], [x + side * 2.38 + 0.04, DECK + tall, cz + 5.4], iron, "")
		b.end()
		b.breakable_box([x - 1.9, DECK, cz - 5.4], [x - 0.6, DECK + 1.2, cz - 4.1], gold, "soft", key + "-load", "wood", {"round": 0.04})
		b.breakable_box([x + 0.5, DECK, cz + 3.9], [x + 1.8, DECK + 1.2, cz + 5.2], gold, "soft", key + "-load", "wood", {"round": 0.04})
	elif kind == "flat":
		for q in [[-1.2, -4.2], [0.9, -3.4], [-0.9, 4.0], [1.1, 4.6]]:
			bale(x + q[0], cz + q[1], PI / 2, DECK)
	else:
		for q in [[-1.0, -4.0], [1.0, 4.2]]:
			b.breakable_box([x + q[0] - 0.8, DECK, cz + q[1] - 0.8], [x + q[0] + 0.8, DECK + 1.3, cz + q[1] + 0.8], cream, "soft", key + "-load", "wood", {"round": 0.05})
	# walk up from the farm, drop down to the line
	b.slab([x - 6.0, 0, cz], [x - 2.25, DECK, cz], 2.4, 0.14, deckwood, "wood")

func railway() -> void:
	for k in 8:
		place("Track", SIDING, -42 + k * 12)
		place("Track", LINE, -42 + k * 12)
	# beyond the map: rails and ties as one plain mesh
	var ties := Geo.new()
	var tie := Geo.box(2.9, 0.14, 0.3)
	for x in [SIDING, LINE]:
		for s in [-1, 1]:
			for k in 100: ties = merge(ties, tie, Vector3(x, 0.05, s * (48.4 + k * 1.2)))
	root.add_child(ties.mesh_instance(oak, Vector3.ZERO, Basis(), false))
	for x in [SIDING, LINE]:
		for s in [-1, 1]:
			for q in [-0.95, 0.95]:
				b.box([x + q - 0.06, 0.1, minf(s * 48, s * 168)], [x + q + 0.06, 0.32, maxf(s * 48, s * 168)], iron, "", {"cast": false})
	freight("car_a", -30, "box", plank)
	freight("car_b", -15, "flat", oak)
	freight("car_c", 15, "gondola", gold)
	freight("car_d", 30, "box", Real.mat("white_planks_clean", {"tint": "#c96a24", "scale": 2.4}))
	# buffers at the ends of the siding
	for s in [-1, 1]:
		b.box([SIDING - 1.4, 0.7, s * 38.6 - 0.2], [SIDING + 1.4, 1.2, s * 38.6 + 0.2], plank, "wood")
		for q in [-1.0, 1.0]: b.box([SIDING + q - 0.15, 0, s * 38.6 - 0.3], [SIDING + q + 0.15, 1.35, s * 38.6 + 0.3], oak, "wood")
	# the road crosses on planks between the rails
	for x in [SIDING, LINE]:
		for q in [[-2.3, -1.12], [-0.8, 0.8], [1.12, 2.3]]:
			b.box([x + q[0], 0.02, -2.6], [x + q[1], 0.24, 2.6], deckwood, "", {"cast": false})
	for s in [-1, 1]:
		place("Crossbuck", 2.0 if s > 0 else -11.2, s * 3.6, PI / 2 * s)
		phys.cylinder(Vector3(2.0 if s > 0 else -11.2, 1.7, s * 3.6), 1.7, 0.12, "metal")
		place("Semaphore", 1.75, s * 39.0, 0.0 if s > 0 else PI)
	out.lamps = []
	for s in [-1, 1]:
		var at := Vector3(2.0 if s > 0 else -11.2, 2.2, s * 3.6)
		var face := Basis(Vector3.UP, PI / 2 * s)
		for q in [-0.45, 0.45]:
			for back in [0.0, PI]:
				out.lamps.append(Transform3D(face * Basis(Vector3.UP, back), at + face * Vector3(q, 0, -0.10 if back == 0.0 else 0.14)))
	poles(-11.0)

func merge(g: Geo, part: Geo, at: Vector3) -> Geo:
	for i in part.v.size():
		g.v.append(part.v[i] + at)
		g.n.append(part.n[i])
		g.uv.append(part.uv[i])
	return g

func poles(x: float) -> void:
	var tops := []
	for k in range(-11, 12):
		var z := k * 14.0 + 7.0
		place("Pole", x, z)
		if absf(z) < Z1: phys.cylinder(Vector3(x, 3, z), 3, 0.15, "wood")
		tops.append(z)
	var line := PackedVector3Array()
	for i in tops.size() - 1:
		for w in [[-0.95, 6.25], [-0.45, 6.25], [0.45, 6.25], [0.95, 6.25], [-0.95, 5.55], [0.95, 5.55]]:
			for j in 8:
				for t in [j / 8.0, (j + 1) / 8.0]:
					line.append(Vector3(x + w[0], w[1] - 0.55 * 4 * t * (1 - t), lerpf(tops[i], tops[i + 1], t)))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = line
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arr)
	m.surface_set_material(0, Mats.basic("#4a3426"))
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)

# ------------------------------------------------------------------ station
func station() -> void:
	var d: Dictionary = BUILDINGS.clubhouse.duplicate()
	d.mats = {"wall": gold, "shop": Real.mat("white_planks_clean", {"tint": "#c25a38", "scale": 2.6}), "trim": oak, "floor": deckwood,
		"roof": Real.mat("tarred_gravel", {"tint": "#f0c49c", "scale": 3.0}), "stair": deckwood, "tread": oak}
	ArenaToyCity._building(b, root, d, "clubhouse", lights)
	b.begin("clubhouse", 3.6)
	# the porch roof over the platform side
	b.obox([8.1, 3.62, -20], [2.6, 0.14, 24.6], Basis(Vector3.BACK, 0.24), tiles, "")
	for z in range(-31, -8, 4): b.obox([8.35, 3.15, z], [1.4, 0.10, 0.10], Basis(Vector3.BACK, 0.75), oak, "")
	b.end()
	b.begin("clubhouse", 6.9)
	var board := Geo.plane(9.0, 1.7).mesh_instance(sign_mat("CROSSROADS CLUBHOUSE"), Vector3(8.72, 6.9, -20), Basis(Vector3.UP, -PI / 2), false)
	root.add_child(board)
	b.attach(board, "clubhouse")
	b.box([8.74, 5.95, -24.65], [8.98, 7.85, -15.35], oak, "")
	b.end()
	b.begin("clubhouse", 10.2)
	# parapet in runs with gaps to jump from, and the clock turret
	for r in [[9.0, 9.35, -31.8, -29.5], [9.0, 9.35, -26.5, -21.5], [9.0, 9.35, -18.5, -15.5], [9.0, 9.35, -12.5, -8.2], [25.6, 25.95, -31.8, -26.0], [25.6, 25.95, -14.0, -8.2]]:
		b.box([r[0], 10.2, r[2]], [r[1], 11.15, r[3]], gold, "wood")
	for r in [[11.0, 15.0], [19.0, 24.0]]:
		for z in [-31.9, -8.4]: b.box([r[0], 10.2, z], [r[1], 11.15, z + 0.35], gold, "wood")
	b.box([14.2, 10.2, -28.6], [17.8, 13.4, -25.0], plank, "wood")
	b.box([13.9, 13.4, -28.9], [18.1, 13.65, -24.7], oak, "")
	b.geo(Geo.cone(3.1, 2.4, 4), tiles, [16, 14.85, -26.8], Basis(Vector3.UP, PI / 4))
	b.geo(Geo.sphere(0.16, 10, 8), Mats.metal("#e0a850", 0.35), [16, 16.15, -26.8])
	for f in [[Vector3(14.12, 12.1, -26.8), -PI / 2], [Vector3(16, 12.1, -24.92), 0.0], [Vector3(17.88, 12.1, -26.8), PI / 2], [Vector3(16, 12.1, -28.68), PI]]:
		var face := Geo.circle(1.05, 32).mesh_instance(dial_mat(), f[0], Basis(Vector3.UP, f[1]), false)
		root.add_child(face)
		b.attach(face, "clubhouse")
	# the roof terrace: decking, tables under parasols, planters
	b.box([10.0, 10.2, -23.4], [20.4, 10.25, -9.0], deckwood, "", {"tile": 0.3, "cast": false})
	for q in [[13.0, -14.6, "#e0a03c"], [17.6, -19.6, "#c8502c"], [12.8, -21.4, "#c8502c"]]:
		b.cyl([q[0], 10.2, q[1]], 0.05, 2.35, oak, "", 8)
		b.geo(Geo.cone(1.45, 0.55, 8), Mats.fabric(q[2], 7), [q[0], 12.6, q[1]])
	b.end()
	for q in [[13.0, -14.6], [17.6, -19.6], [12.8, -21.4]]:
		b.breakable_box([q[0] - 0.7, 10.25, q[1] - 0.7], [q[0] + 0.7, 11.0, q[1] + 0.7], gold, "soft", "terrace", "wood", {"round": 0.08, "struct": "clubhouse", "level": 3, "rests": true})
	for q in [[18.6, -11.0, 1.2], [22.6, -30.2, 1.3], [11.4, -30.0, 1.1]]:
		b.breakable_box([q[0] - 0.65, 10.2, q[1] - 0.65], [q[0] + 0.65, 10.2 + q[2], q[1] + 0.65], plank, "soft", "terrace", "wood", {"round": 0.05, "struct": "clubhouse", "level": 3, "rests": true})
	clubroom()
	# the platform: low enough to step on anywhere
	b.box([2.5, 0, -36], [7.4, 0.42, -5.6], brick, "stone", {"tile": 0.4})
	b.box([2.42, 0.42, -36.05], [7.45, 0.50, -5.55], deckwood, "wood", {"tile": 0.3})
	b.box([2.42, 0.502, -36.0], [2.8, 0.512, -5.6], Mats.std("#e0a63c", 0.7), "", {"cast": false})
	for z in [-33.0, -27.0, -21.0, -15.0, -9.0]:
		b.box([4.75, 0.5, z - 0.13], [5.01, 4.15, z + 0.13], oak, "wood")
		b.box([4.62, 0.5, z - 0.26], [5.14, 0.95, z + 0.26], brick, "stone")
		for s in [-1, 1]: b.obox([4.88 + s * 0.75, 3.72, z], [1.5, 0.12, 0.12], Basis(Vector3.BACK, s * 0.62), oak, "")
	for s in [-1, 1]:
		b.slab([4.88 + s * 2.35, 4.02, -21], [4.88, 4.72, -21], 27.0, 0.12, tiles, "wood")
	b.box([4.72, 4.64, -34.6], [5.04, 4.80, -7.4], oak, "")
	for z in [-24.0, -18.0]: warm.append(ArenaBedroom.omni(root, "#ffb45e", 4, 8, 1.3, Vector3(4.9, 3.5, z)))
	for z in [-30.0, -12.0]: bench(5.9, z)
	bench(5.9, -21.0)
	place("Clock", 3.6, -7.0, PI / 2, 1.0, 0.5)
	phys.cylinder(Vector3(3.6, 2.2, -7.0), 1.7, 0.16, "metal")
	for q in [[4.0, -26.2, 0.3], [5.9, -8.6, 1.4]]: crate_model("Cart", q[0], q[1], q[2], Vector3(1.3, 1.45, 2.3), 0.5, "carts")
	for q in [[3.4, -34.4], [3.9, -33.6], [6.6, -16.4]]: barrel(q[0], q[1], 0.5)
	for z in [-34.8, -6.6]:
		var stand := Geo.plane(3.6, 0.72).mesh_instance(sign_mat("CROSSROADS"), Vector3(6.95, 2.6, z), Basis(Vector3.UP, -PI / 2), false)
		root.add_child(stand)
		b.box([6.99, 2.18, z - 1.88], [7.07, 3.02, z + 1.88], oak, "")
		for s in [-1, 1]: b.box([6.99, 0.5, z + s * 1.7 - 0.06], [7.11, 2.2, z + s * 1.7 + 0.06], oak, "wood")
	# flowerbeds and trees behind
	for z in [-33.5, -5.5]:
		for x in [12.0, 15.0, 20.5, 23.5]: bush("Bush0" if int(x) % 2 else "Bush1", x, z, 0.8)

func bench(x: float, z: float) -> void:
	crate_model("Bench", x, z, -PI / 2, Vector3(1.8, 0.95, 0.75), 0.5, "benches")

## A breakable prop drawn as one of the kit's models. size is before turning.
func crate_model(id: String, x: float, z: float, yaw: float, size: Vector3, y := INF, group := "props", cls := "soft", surf := "wood") -> void:
	var base := height(x, z) if y == INF else y
	var c := absf(cos(yaw))
	var s := absf(sin(yaw))
	var w := size.x * c + size.z * s
	var d := size.x * s + size.z * c
	b.breakable_box([x - w / 2, base, z - d / 2], [x + w / 2, base + size.y, z + d / 2], oak, cls, group, surf,
		{"model": [["plains/" + id, Transform3D(Basis(Vector3.UP, yaw), Vector3(x, base, z))]]})

func bale(x: float, z: float, yaw := 0.0, y := INF, group := "bales") -> void:
	crate_model("Bale", x, z, yaw, Vector3(1.5, 0.8, 0.78), y, group)

func barrel(x: float, z: float, y := INF) -> void:
	crate_model("Barrel", x, z, rng.randf() * TAU, Vector3(0.55, 1.0, 0.55), y, "barrels")

## A solid bush: stops bullets until it breaks.
func bush(id: String, x: float, z: float, s := 1.0) -> void:
	var y := height(x, z)
	var h := Vector3(0.80, 1.22, 0.76) * s
	b.breakable_box([x - h.x, y, z - h.z], [x + h.x, y + h.y, z + h.z], bush_mat, "soft", "bushes%d_%d" % [floori(x / 30), floori(z / 30)], "wood",
		{"model": [["plains/" + id, Transform3D(Basis(Vector3.UP, 0.0 if id == "BerryBush" else rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, y, z))]]})
var bush_mat := Mats.std("#b35a24", 0.9)

static func sign_mat(text: String) -> StandardMaterial3D:
	return Mats.textured(Tex.make("crossroads:sign:" + text, 1024, 194, func(ci: CanvasItem):
		ci.draw_rect(Rect2(0, 0, 1024, 194), Color("#7c2a17"))
		ci.draw_rect(Rect2(12, 12, 1000, 170), Color("#f1c25a"), false, 7)
		Tex.text(ci, Tex.FONT_TITLE, text, 512, 128, 84 if text.length() > 12 else 118, Color("#f8dfa0"))
	, {"placeholder": Color("#7c2a17")}), 0.55)

static func dial_mat() -> StandardMaterial3D:
	return Mats.textured(Tex.make("crossroads:dial", 256, 256, func(ci: CanvasItem):
		ci.draw_rect(Rect2(0, 0, 256, 256), Color("#f4e6bf"))
		ci.draw_arc(Vector2(128, 128), 118, 0, TAU, 64, Color("#6d3a22"), 14)
		for k in 12:
			var d := Vector2.from_angle(k * PI / 6)
			ci.draw_line(Vector2(128, 128) + d * 84, Vector2(128, 128) + d * 104, Color("#3a2418"), 9 if k % 3 == 0 else 5)
		ci.draw_line(Vector2(128, 128), Vector2(128, 46), Color("#3a2418"), 7)
		ci.draw_line(Vector2(128, 128), Vector2(180, 150), Color("#3a2418"), 9)
	, {"placeholder": Color("#f4e6bf")}), 0.4)

## The clubhouse's ground floor: a bar, a pool table, sofas round a rug, a piano.
func clubroom() -> void:
	var felt := Mats.std("#8f2f1c", 0.95)
	var hide := Real.mat("cotton_jersey", {"tint": "#a5562c", "grey": true, "scale": 1.2})
	var brass := Mats.metal("#e0a850", 0.35)
	var o := {"round": 0.05}
	b.box([12.8, 0.03, -18.2], [19.2, 0.05, -12.2], Real.mat("rough_linen", {"tint": "#b5472a", "scale": 1.6}), "", {"cast": false})
	b.box([13.1, 0.05, -17.9], [18.9, 0.06, -12.5], Real.mat("rough_linen", {"tint": "#e0b060", "scale": 1.6}), "", {"cast": false})
	for q in [[13.2, -16.7, 14.1, -13.9], [17.7, -16.7, 18.6, -13.9]]:
		b.breakable_box([q[0], 0.03, q[1]], [q[2], 0.50, q[3]], hide, "soft", "sofas", "wood", {"round": 0.12})
		var back: float = q[0] if q[0] < 15 else q[2] - 0.28
		b.breakable_box([back, 0.50, q[1]], [back + 0.28, 1.05, q[3]], hide, "soft", "sofas", "wood", {"round": 0.10, "rests": true})
	b.breakable_box([15.2, 0.03, -15.9], [16.6, 0.50, -14.7], oak, "soft", "club-t", "wood", o)
	# pool table
	b.breakable_box([13.8, 0, -25.2], [18.0, 0.82, -23.0], oak, "hard", "club-pool", "wood", {"round": 0.06})
	b.breakable_box([14.0, 0.82, -25.0], [17.8, 0.86, -23.2], felt, "decor", "club-pool", "wood", {"rests": true})
	for r in [[13.8, 18.0, -25.2, -25.0], [13.8, 18.0, -23.2, -23.0], [13.8, 14.0, -25.0, -23.2], [17.8, 18.0, -25.0, -23.2]]:
		b.breakable_box([r[0], 0.82, r[2]], [r[1], 0.95, r[3]], oak, "decor", "club-pool", "wood", {"rests": true})
	var balls := ["#e9b43c", "#a8321e", "#5a2f1c", "#e0752a", "#f4e6bf", "#7c2a17", "#d29a35"]
	for i in 7:
		var p := Vector3(14.7 + fmod(i * 1.37, 2.6), 0.93, -24.7 + fmod(i * 0.83, 1.3))
		b.breakable_box([p.x - 0.07, 0.86, p.z - 0.07], [p.x + 0.07, 1.0, p.z + 0.07], Mats.plastic(balls[i], {"rough": 0.2}), "decor", "club-pool", "plastic", {"rests": true, "round": 0.068})
	# the bar along the north wall, shelves of bottles behind it
	b.breakable_box([19.6, 0, -30.2], [20.3, 1.1, -26.6], oak, "hard", "club-bar", "wood", o)
	b.breakable_box([20.3, 0, -27.3], [24.6, 1.1, -26.6], oak, "hard", "club-bar", "wood", o)
	b.breakable_box([19.5, 1.1, -30.2], [20.4, 1.18, -26.5], brass, "decor", "club-bar", "metal", {"rests": true})
	b.breakable_box([21.0, 0, -31.6], [25.4, 2.4, -31.2], oak, "soft", "club-shelf", "wood")
	for i in 24:
		var x := 21.3 + (i % 12) * 0.33
		var y := 0.95 + (i / 12) * 0.62
		b.box([x, y, -31.18], [x + 0.13, y + 0.36, -31.05], Mats.translucent(["#c8641e", "#e0a83c", "#8a2f1a", "#b98352"][i % 4], 0.8), "", {"round": 0.05, "cast": false})
	for z in [-29.6, -28.4, -27.2]: b.cyl([18.9, 0, z], 0.24, 0.72, plank, "wood", 14, 0.28)
	# piano by the door
	b.breakable_box([12.5, 0, -30.6], [14.9, 1.35, -29.8], oak, "soft", "club-piano", "wood", o)
	b.breakable_box([12.6, 0.78, -29.8], [14.8, 0.90, -29.45], cream, "decor", "club-piano", "wood", {"rests": false})
	for p in [Vector3(16, 2.75, -24.1), Vector3(16, 2.75, -15.2), Vector3(22, 2.75, -28.5)]:
		b.begin("clubhouse", 3.6)
		b.cyl([p.x, 2.95, p.z], 0.02, 0.4, iron, "", 6)
		b.geo(Geo.cylinder(0.10, 0.42, 0.24, 20), brass, [p.x, 2.85, p.z])
		b.geo(Geo.sphere(0.11, 10, 8), Mats.glow("#ffcf80", 2.6), [p.x, 2.70, p.z], Basis(), null, false)
		b.end()
	ArenaBedroom.omni(root, "#ffb45e", 6, 9, 1.3, Vector3(16, 2.5, -19.5))

func water_stop() -> void:
	var p := Vector3(16, 0, 14)
	place("WaterTower", p.x, p.z)
	for x in [-1.9, 1.9]:
		for z in [-1.9, 1.9]: phys.box(p + Vector3(x, 2.7, z), Vector3(0.17, 2.7, 0.17), "wood")
	phys.cylinder(p + Vector3.UP * 5.48, 0.12, 3.35, "wood")
	phys.cylinder(p + Vector3.UP * 7.1, 1.5, 2.08, "wood")
	phys.cone(p + Vector3.UP * 9.4, 0.8, 2.3, "wood")
	# the telegraph office
	ArenaValley._cottage(b, {"x0": 28.0, "x1": 36.0, "z0": 17.0, "z1": 26.0, "wall": "#e6c184", "roof": "#c0683a", "door": ["w", 21.5], "ridge": "z"}, "telegraph", oak, 3.2, 2.0)
	for q in [[21.0, 9.4], [22.4, 9.8], [21.8, 8.4], [11.8, 9.6], [25.6, 18.6], [25.4, 24.4]]: barrel(q[0], q[1])
	for q in [[23.6, 16.6, 1.3], [24.9, 12.2, 1.2], [9.4, 17.0, 1.3], [20.2, 21.6, 1.3], [12.6, 6.4, 1.2]]:
		b.breakable_box([q[0] - 0.65, 0, q[1] - 0.65], [q[0] + 0.65, q[2], q[1] + 0.65], [gold, cream, plank][int(q[0]) % 3], "soft", "crates", "wood", {"round": 0.05})
	crate_model("Wagon", 30.5, 7.6, 0.0, Vector3(1.9, 2.6, 4.0), INF, "wagons")
	crate_model("Wagon", 34.0, -9.0, PI / 2, Vector3(1.9, 2.6, 4.0), INF, "wagons")
	crate_model("Cart", 27.2, -18.0, 0.4, Vector3(1.3, 1.45, 2.3), INF, "carts")

# ------------------------------------------------------------------ the farm
func barn() -> void:
	var x0 := -36.0
	var x1 := -20.0
	var z0 := 10.0
	var z1 := 28.0
	var H := 5.0
	var rise := 3.4
	var key := "barn"
	var red := Real.mat("white_planks_clean", {"tint": "#bf5236", "scale": 2.6})
	b.part = {"struct": key, "level": 0, "group": key + "-shell"}
	ArenaToyCity._wall(b, "x", x0, x1, z0, z0 + 0.4, 0, H, [[-28.0, 3.6, 3.4]], red, cream, key, "")
	ArenaToyCity._wall(b, "x", x0, x1, z1 - 0.4, z1, 0, H, [[-28.0, 3.6, 3.4]], red, cream, key, "")
	ArenaToyCity._wall(b, "z", z0 + 0.4, z1 - 0.4, x0, x0 + 0.4, 0, H, [[20.0, 2.0, 2.8]], red, cream, key, "home")
	ArenaToyCity._wall(b, "z", z0 + 0.4, z1 - 0.4, x1 - 0.4, x1, 0, H, [[21.5, 3.0, 3.2]], red, cream, key, "home")
	b.part = {}
	b.box([x0 + 0.4, 0, z0 + 0.4], [x1 - 0.4, 0.03, z1 - 0.4], deckwood, "", {"tile": 1.0 / 5, "cast": false})
	# hay loft across the north end, a plank ramp up the west wall
	b.box([x0 + 0.4, 2.85, z0 + 0.4], [x1 - 0.4, 3.05, z0 + 6.2], deckwood, "wood", {"tile": 0.2})
	b.slab([x0 + 1.5, 0, z0 + 14.4], [x0 + 1.5, 3.05, z0 + 6.1], 2.0, 0.16, deckwood, "wood")
	for x in [-32.2, -28.0, -23.8]: b.box([x - 0.15, 0, z0 + 6.0], [x + 0.15, 2.85, z0 + 6.3], oak, "wood")
	b.box([x0 + 2.7, 3.05, z0 + 6.05], [x1 - 3.4, 3.75, z0 + 6.17], oak, "wood")
	for q in [[-25.2, 11.5, 0.0], [-23.4, 11.5, 0.0], [-24.3, 12.4, 0.0], [-31.5, 11.6, PI / 2]]: bale(q[0], q[1], q[2], 3.05, "loft")
	b.part = {"struct": key, "level": 1, "group": key + "-roof", "walk": true}
	ArenaValley._gable(b, "z", z0, 0.4, x0, x1, H, rise, red)
	ArenaValley._gable(b, "z", z1 - 0.4, 0.4, x0, x1, H, rise, red)
	ArenaValley._pitched(b, x0, x1, z0, z1, H, rise, "z", tiles, oak)
	for z in [z0 - 0.06, z1 + 0.06]:
		b.box([-29.2, H + 0.5, z - 0.05], [-26.8, H + 2.3, z + 0.05], cream, "")
		for s in [-1, 1]: b.obox([-28, H + 1.4, z + signf(z - 19) * 0.04], [0.16, 2.7, 0.07], Basis(Vector3.BACK, s * 0.92), red, "")
	b.part = {}
	# the big doors stand open
	for z in [z0 - 0.12, z1 + 0.12]:
		for s in [-1, 1]:
			b.box([-28 + s * 2.95 - 1.05, 0.05, z - 0.06], [-28 + s * 2.95 + 1.05, 3.4, z + 0.06], cream, "")
			for q in [-1, 1]: b.obox([-28 + s * 2.95, 1.72, z + signf(z - 19) * 0.06], [0.15, 3.7, 0.06], Basis(Vector3.BACK, q * 0.52), red, "")
	warm.append(ArenaBedroom.omni(root, "#ffb45e", 6, 13, 1.3, Vector3(-28, 3.9, 21)))
	# stalls
	for x in [-24.4, -21.6]: pass
	for z in [18.4, 24.8]:
		b.breakable_box([-24.2, 0.03, z - 0.08], [-20.5, 1.25, z + 0.08], oak, "soft", "stalls", "wood")
	for q in [[-33.6, 26.2, 0.0], [-31.9, 26.2, 0.0], [-32.7, 26.2, 0.0, 0.8], [-22.2, 26.6, 0.0], [-30.8, 18.2, PI / 2], [-25.6, 17.2, 0.0]]:
		bale(q[0], q[1], q[2], q[3] if q.size() > 3 else 0.03, "barnbales")
	barrel(-21.2, 17.4, 0.03)
	barrel(-21.0, 16.5, 0.03)

func farm() -> void:
	barn()
	ArenaValley._cottage(b, {"x0": -31.0, "x1": -20.0, "z0": -36.0, "z1": -28.0, "wall": "#ecd3a0", "roof": "#b85c30", "door": ["s", -25.5], "ridge": "x"}, "farmhouse", oak, 3.0, 2.0)
	# porch
	b.begin("farmhouse", 3.0)
	b.slab([-25.5, 2.65, -25.7], [-25.5, 3.05, -28.0], 9.0, 0.12, tiles, "wood")
	b.end()
	b.box([-30.0, 0, -28.0], [-21.0, 0.18, -25.7], deckwood, "wood", {"tile": 0.3})
	for x in [-29.8, -27.2, -23.8, -21.2]: b.box([x - 0.09, 0.18, -25.95], [x + 0.09, 2.6, -25.77], oak, "wood")
	crate_model("Bench", -28.6, -27.3, 0.0, Vector3(1.8, 0.95, 0.75), 0.18, "benches")
	# windmill
	var m := Vector3(-41, 0, -34)
	place("Windmill", m.x, m.z)
	out.rotor = Transform3D(Basis(), m + Vector3(0, 9.15, -0.48))
	for x in [-1, 1]:
		for z in [-1, 1]:
			var foot := m + Vector3(x * 1.25, 0, z * 1.25)
			var head := m + Vector3(x * 0.3, 8.6, z * 0.3)
			phys.box((foot + head) / 2, Vector3(0.10, foot.distance_to(head) / 2, 0.10), "wood", Traversal._y_to((head - foot).normalized()))
	place("Silo", -16.4, 33.5, -PI / 2)
	phys.cylinder(Vector3(-16.4, 4.6, 33.5), 4.6, 2.2, "metal")
	place("Tractor", -39.0, -9.5, 0.9)
	phys.box(Vector3(-39.0, 0.8, -9.5), Vector3(0.95, 0.8, 1.75), "metal", Basis(Vector3.UP, 0.9))
	phys.box(Vector3(-39.0, 1.3, -9.5) + Basis(Vector3.UP, 0.9) * Vector3(0, 0, 0.7), Vector3(0.9, 0.5, 0.8), "metal", Basis(Vector3.UP, 0.9))
	place("Trough", -17.6, 7.6, 0.0)
	phys.box(Vector3(-17.6, 0.32, 7.6), Vector3(1.18, 0.32, 0.5), "wood")
	place("Trough", -42.6, -18.6, 0.6)
	phys.box(Vector3(-42.6, 0.32, -18.6), Vector3(1.18, 0.32, 0.5), "wood", Basis(Vector3.UP, 0.6))
	# berry bushes in rows, with ways through
	for r in 5:
		var z := 6.0 + r * 4.0
		for k in 9:
			if k == [4, 2, 6, 3, 5][r]: continue
			bush("BerryBush", -56.6 + k * 2.05, z, 1.0)
	# pumpkins
	for r in 6:
		for k in 6:
			if rng.randf() < 0.28: continue
			var x := -33.0 + k * 2.7 + rng.randf_range(-0.5, 0.5)
			var z := -20.8 + r * 2.3
			var s := rng.randf_range(0.8, 1.5)
			b.breakable_box([x - 0.34 * s, 0, z - 0.34 * s], [x + 0.34 * s, 0.50 * s, z + 0.34 * s], pumpkin_mat, "soft", "pumpkins", "plastic",
				{"model": [["plains/Pumpkin", Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, 0, z))]]})
	# scarecrows
	for q in [[-47.5, 34.0, 0.4], [-25.8, -15.3, -0.5]]:
		place("Scarecrow", q[0], q[1], q[2] + PI)
		phys.cylinder(Vector3(q[0], 1.0, q[1]), 1.0, 0.22, "wood")
	# bales out in the open
	for q in [[-45, -8], [-51, -12], [-55, -3.6], [-21.5, -5.2], [-41, 3.8 - 9.0]]:
		round_bale(q[0], q[1], rng.randf() * TAU)
	for q in [[-14.6, 5.4, 0], [-14.6, 6.3, 0], [-14.6, 5.85, 0, 0.8], [-36.8, -5.0, PI / 2], [-37.7, -5.0, PI / 2], [-15.4, -7.4, 0.0], [-15.4, -8.3, 0.0], [-15.4, -7.85, 0.0, 0.8], [-35.0, 34.6, 0.0], [-33.4, 34.6, 0.0], [-34.2, 34.6, 0.0, 0.8], [-26.0, 35.6, PI / 2]]:
		bale(q[0], q[1], q[2], q[3] if q.size() > 3 else INF)
	fences()
var pumpkin_mat := Mats.std("#dd7420", 0.5)

## An oil lantern on a bracket: glows a little by day, properly at dusk (crossroads_ambient.gd turns it up).
var lantern_glass := Mats.glow("#ffb45e", 1.0)
var halo := ShaderMaterial.new()
func lantern(at: Vector3, struct := "") -> void:
	var n := Node3D.new()
	n.position = at
	var frame := Geo.new()
	for q in [[Geo.cylinder(0.10, 0.12, 0.04, 10), Vector3(0, -0.17, 0)], [Geo.cone(0.13, 0.10, 10), Vector3(0, 0.17, 0)], [Geo.torus(0.06, 0.010, 5, 12), Vector3(0, 0.27, 0)]] + range(4).map(func(k): return [Geo.cylinder(0.008, 0.008, 0.28, 5), Vector3(cos(k * PI / 2) * 0.09, 0, sin(k * PI / 2) * 0.09)]):
		frame = merge(frame, q[0], q[1])
	n.add_child(frame.mesh_instance(iron, Vector3.ZERO, Basis(), false))
	n.add_child(Geo.cylinder(0.065, 0.075, 0.24, 10).mesh_instance(lantern_glass, Vector3.ZERO, Basis(), false))
	var card := MeshInstance3D.new()
	card.mesh = QuadMesh.new()
	card.material_override = halo
	card.scale = Vector3.ONE * 2.6
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(card)
	for c in n.get_children(): (c as GeometryInstance3D).visibility_range_end = 70.0
	root.add_child(n)
	if struct != "": b.attach(n, struct)

func lanterns() -> void:
	halo.shader = preload("res://scripts/world/halo.gdshader")
	for z in [-33.0, -27.0, -21.0, -15.0, -9.0]: lantern(Vector3(4.60, 3.0, z))
	b.begin("barn", 2.0)
	for q in [[-31.0, 28.35], [-25.0, 28.35], [-31.0, 9.65], [-25.0, 9.65], [-19.75, 19.4], [-28.0, 19.0]]: lantern(Vector3(q[0], 3.75, q[1]), "barn")
	b.end()
	b.begin("farmhouse", 2.0)
	for x in [-29.8, -21.2]: lantern(Vector3(x, 2.25, -25.6), "farmhouse")
	b.end()
	# the lights that go with them: the porch and crossing ones are only on after dark
	for q in [[Vector3(-25.5, 2.4, -25.0), 9.0], [Vector3(-28.0, 3.4, 29.4), 10.0], [Vector3(3.2, 2.8, 4.4), 10.0]]:
		var l := ArenaBedroom.omni(root, "#ffb45e", 16, q[1], 1.3, q[0])
		l.visible = false
		out.dusk_lights.append(l)
	lantern(Vector3(2.0, 1.75, 3.35))
	out.lantern = lantern_glass
	out.halo = halo
	out.warm_lights = warm.map(func(l): return [l, l.light_energy])

## Sunlight standing in the dust of the barn: one shaft for each opening on the sunny sides, from the opening to the
## floor along the light. The shader turns them with the sun.
func shafts() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var holes := []
	for run in [[10.4, 20.0], [23.0, 27.6]]:  # windows of the east wall, as ArenaToyCity._wall lays them out
		var p0: float = run[0] + (ArenaToyCity.CORNER if run[0] < 11 else 0.0)
		var p1: float = run[1] - (ArenaToyCity.CORNER if run[1] > 27 else 0.0)
		var n := maxi(1, roundi((p1 - p0) / ArenaToyCity.PANEL))
		var step := (p1 - p0) / n
		for i in n:
			var mid: float = p0 + (i + 0.5) * step
			holes.append([Vector3(-20.4, 0.9, mid), Vector3(0, 0, 0.5), 1.3])
	holes.append([Vector3(-20.4, 0.03, 21.5), Vector3(0, 0, 1.5), 3.17])
	holes.append([Vector3(-28.0, 0.03, 27.6), Vector3(1.8, 0, 0), 3.37])
	for h in holes:
		var ring: Array = [h[0] - h[1], h[0] + h[1], h[0] + h[1] + Vector3(0, h[2], 0), h[0] - h[1] + Vector3(0, h[2], 0)]
		for k in 4:
			var a: Vector3 = ring[k]
			var c: Vector3 = ring[(k + 1) % 4]
			for v in [[a, 0], [c, 0], [c, 1], [a, 0], [c, 1], [a, 1]]:
				st.set_uv(Vector2(0.0 if v[0] == a else 1.0, v[1]))
				st.add_vertex(v[0])
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/world/shaft.gdshader")
	mat.set_shader_parameter("noise", noise_texture())
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-37, 0, 9), Vector3(18, 6, 20))
	node.visibility_range_end = 60.0
	root.add_child(node)
	b.begin("barn", 5.0)
	b.attach(node, "barn")
	b.end()
	out.shafts = node

## Hot air over the rails. Every quality gets the mirage (a strip of sky lying on the track in the distance);
## High and Ultra also bend what is behind it, which needs a copy of the whole picture.
func heat() -> void:
	out.heat = []
	var strip := ShaderMaterial.new()
	strip.shader = preload("res://scripts/world/mirage.gdshader")
	for x in [SIDING, LINE]:
		var plane := PlaneMesh.new()
		plane.size = Vector2(3.4, 220)
		var n := MeshInstance3D.new()
		n.mesh = plane
		n.position = Vector3(x, 0.36, 0)
		n.material_override = strip
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(n)
		out.heat.append(n)
	if not str(Settings.get_v("quality")) in ["high", "ultra"]: return
	var air := ShaderMaterial.new()
	air.shader = preload("res://scripts/world/shimmer.gdshader")
	for x in [SIDING - 1.5, LINE + 1.5]:
		var q := QuadMesh.new()
		q.size = Vector2(84, 1.7)
		var n := MeshInstance3D.new()
		n.mesh = q
		n.position = Vector3(x, 0.95, 0)
		n.rotation.y = PI / 2
		n.material_override = air
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(n)
		out.heat.append(n)

## Where boots leave a print: the open ground, not the rails, the creek stones or anything built.
static func soft_ground(at: Vector3) -> bool:
	return absf(at.y - height(at.x, at.z)) < 0.09 and ground_mix(at.x, at.z).b < 0.35

func round_bale(x: float, z: float, yaw: float) -> void:
	place("RoundBale", x, z, yaw)
	phys.cylinder(Vector3(x, 0.85, z), 0.65, 0.85, "wood", Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, PI / 2))

func fence_run(from: Vector2, to: Vector2, solid := true) -> void:
	var n := maxi(1, roundi(from.distance_to(to) / 2.4))
	var along := absf(to.x - from.x) > absf(to.y - from.y)
	for i in n:
		var p := from.lerp(to, (i + 0.5) / n)
		if solid:
			crate_model("Fence", p.x, p.y, 0.0 if along else PI / 2, Vector3(2.4, 1.1, 0.16), INF, "fence%d_%d" % [floori(p.x / 25), floori(p.y / 25)])
		else:
			place("Fence", p.x, p.y, 0.0 if along else PI / 2)

func fences() -> void:
	# the farm's front fence, open at the road and wherever a car's ramp comes down
	for r in [[-41.5, -33.0], [-27.0, -18.0], [-12.0, -4.6], [4.6, 12.0], [18.0, 27.0], [33.0, 41.5]]:
		fence_run(Vector2(-14.0, r[0]), Vector2(-14.0, r[1]))
	fence_run(Vector2(-57.6, -4.4), Vector2(-43.0, -4.4))
	fence_run(Vector2(-38.0, 5.0), Vector2(-38.0, 9.8))
	fence_run(Vector2(-34.0, -23.2), Vector2(-24.4, -23.2))
	# round the map, looks only (the wall behind it is invisible)
	for s in [-1, 1]:
		fence_run(Vector2(X0 + 0.2, s * 41.8), Vector2(-11.6, s * 41.8), false)
		fence_run(Vector2(3.0, s * 41.8), Vector2(38.0, s * 41.8), false)
		fence_run(Vector2(48.5, s * 41.8), Vector2(X1 - 0.2, s * 41.8), false)
	fence_run(Vector2(X0 + 0.2, -41.8), Vector2(X0 + 0.2, 41.8), false)
	fence_run(Vector2(X1 - 0.2, -14.0), Vector2(X1 - 0.2, 41.8), false)

# ------------------------------------------------------------------ open country
func plains() -> void:
	# red rocks: two spires over a climb of boulders
	rock("Spire", 53.4, -33.0, 0.4, 1.0)
	rock("Spire", 51.6, -11.5, 2.6, 0.72)
	for q in [["Rock1", 46.6, -27.2, 0.3, 1.0], ["Rock0", 52.0, -26.8, 1.2, 1.15], ["Rock0", 45.6, -15.6, 2.2, 1.0], ["Rock1", 53.6, -20.4, 0.9, 1.1],
			["Rock0", 48.6, -34.6, 0.1, 1.2], ["Rock0", 33.0, -27.0, 0.7, 1.2], ["Rock1", 36.0, -20.0, 2.0, 1.0], ["Rock0", 31.0, -36.0, 1.0, 1.1],
			["Rock1", 34.0, 12.5, 0.2, 1.0], ["Rock0", 52.0, 12.0, 0.5, 1.2], ["Rock1", 51.0, 24.0, 1.7, 1.1], ["Rock0", 44.6, 33.5, 0.9, 1.1],
			["Rock0", 33.5, 34.0, 2.4, 1.2], ["Rock1", 21.5, 33.0, 0.6, 1.1], ["Rock0", 9.5, 31.0, 1.4, 1.1], ["Rock0", 51.0, 2.8 + 3.0, 0.2, 0.9],
			["Rock1", 43.2, -5.6, 0.4, 0.8], ["Rock0", 45.2, 9.0, 0.2, 0.8], ["Rock1", 12.0, -38.5, 0.4, 1.0]]:
		rock(q[0], q[1], q[2], q[3], q[4])
	for q in [[19.0, 38.0], [29.0, 30.0], [39.0, 26.5], [52.5, 32.0], [53.0, 18.0], [36.4, 5.2], [33.0, -14.5], [38.0, -33.5], [28.4, -31.0], [31.8, -1.0 - 3.6], [51.5, -4.6], [15.0, 28.0], [8.6, 24.5], [22.0, 27.6], [5.6, 14.0], [6.4, 32.0], [40.0, 37.0]]:
		bush("Bush0" if rng.randf() < 0.6 else "Bush1", q[0], q[1], rng.randf_range(0.85, 1.12))
	for q in [[37.4, 32.0, 1], [54.0, 37.0, 0], [6.0, 38.0, 0], [31.5, -39.0, 1], [-57.0, -38.0, 0], [-47.0, -38.5, 1], [-57.5, -14.5, 1], [-35.0, -39.5, 0], [-18.0, -39.5, 1], [-33.5, 39.0, 0], [-19.0, 39.6, 1]]:
		var s := rng.randf_range(0.8, 1.05)
		var p := place("Cottonwood%d" % q[2], q[0], q[1], rng.randf() * TAU, s).origin
		phys.cylinder(p + Vector3.UP * 1.6, 1.8, 0.34 * s, "wood")
	for q in [[27.0, 38.5], [55.0, -2.0], [38.6, -12.6]]:
		var p := place("DeadTree", q[0], q[1], rng.randf() * TAU).origin
		phys.cylinder(p + Vector3.UP * 1.4, 1.5, 0.3, "wood")
	# the road's bridge, high enough to walk under
	var cx := creek_x(0)
	b.slab([cx - 7.4, 0, 0], [cx - 3.6, 0.62, 0], 3.8, 0.2, deckwood, "wood")
	b.box([cx - 3.6, 0.42, -1.9], [cx + 3.6, 0.62, 1.9], deckwood, "wood", {"tile": 0.3})
	b.slab([cx + 7.4, 0, 0], [cx + 3.6, 0.62, 0], 3.8, 0.2, deckwood, "wood")
	for s in [-1, 1]:
		b.box([cx - 3.7, 1.40, s * 1.8 - 0.07], [cx + 3.7, 1.54, s * 1.8 + 0.07], oak, "wood")
		for k in 5: b.box([cx - 3.6 + k * 1.8 - 0.08, 0.4, s * 1.8 - 0.08], [cx - 3.6 + k * 1.8 + 0.08, 1.45, s * 1.8 + 0.08], oak, "wood")
		for q in [-3.3, 3.3]: b.box([cx + q - 0.14, -1.7, s * 1.6 - 0.14], [cx + q + 0.14, 0.42, s * 1.6 + 0.14], oak, "wood")
	# beyond the fence: nothing you can reach
	for i in 190:
		var a := rng.randf() * TAU
		var r := rng.randf_range(64, 150)
		var x := cos(a) * r * 1.05
		var z := sin(a) * r
		if absf(x + 4) < 11 or (x > X0 - 4 and x < X1 + 4 and absf(z) < Z1 + 4): continue
		var id: String = ["Bush0", "Bush0", "Bush1", "Sage", "Sage", "Rock0", "Rock1", "Cottonwood1", "Bush1", "DeadTree" if i % 40 == 9 else "Sage"][i % 10]
		place(id, x, z, rng.randf() * TAU, rng.randf_range(0.9, 1.9) * (1.7 if id.begins_with("Rock") else 1.0), height(x, z) + swell(x, z) - 0.15)
	for q in [["Mesa0", 128, -70, 0.3, 1.1], ["Mesa1", 120, 34, 1.0, 1.0], ["Mesa0", -132, 60, 2.0, 1.2], ["Mesa1", -128, -58, 0.4, 1.2], ["Mesa1", 66, -128, 2.2, 1.0], ["Mesa0", -70, -138, 1.1, 1.0], ["Mesa0", 64, 138, 0.2, 1.0], ["Mesa1", -58, 130, 0.8, 0.9], ["Spire", 84, -40, 1.0, 2.0], ["Spire", 82, 18, 0.2, 1.6], ["Spire", -86, -10, 0.2, 1.8]]:
		place(q[0], q[1], q[2], q[3], q[4], swell(q[1], q[2]) - 1.0)

func grass() -> void:
	var tufts := {}
	var low := str(Settings.get_v("quality")) == "low"
	var add := func(id: String, x: float, z: float, s: float) -> void:
		var k := "%s|%d|%d" % [id, floori(x / 24.0), floori(z / 24.0)]
		if not tufts.has(k): tufts[k] = []
		tufts[k].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.2), s)), Vector3(x, height(x, z) + swell(x, z) - 0.04, z)))
	var clear := [[8.0, 27.0, -33.0, -7.0], [2.0, 8.0, -37.0, -5.0], [-37.0, -19.0, 9.0, 29.0], [-32.0, -19.0, -37.0, -25.0], [27.6, 36.4, 16.6, 26.4]]
	for i in (1500 if low else 5200):
		var x := rng.randf_range(X0 - 14, X1 + 14)
		var z := rng.randf_range(-Z1 - 14, Z1 + 14)
		var m := ground_mix(x, z)
		if m.g < 0.3 or m.r > 0.3 or m.b > 0.25 or m.a > 0.2 or height(x, z) < -0.10: continue
		if clear.any(func(r): return x > r[0] and x < r[1] and z > r[2] and z < r[3]): continue
		# clumps, not a lawn
		if sin(x * 0.31 + sin(z * 0.23) * 2.0) + sin(z * 0.37 - x * 0.12) < rng.randf_range(-1.6, 1.0): continue
		add.call("Grass0" if rng.randf() < 0.5 else "Grass1", x, z, rng.randf_range(0.65, 1.05))
	for x10 in range(int(WHEAT[0] * 2), int(WHEAT[1] * 2)):
		for r in 14:
			var z: float = WHEAT[2] + 0.5 + r * 0.9
			if low and x10 % 2: continue
			if absf(z - 34.0) < 0.8 and x10 / 2.0 > -48.2: continue  # a path in to the scarecrow
			add.call("Wheat", x10 / 2.0 + rng.randf_range(-0.1, 0.1), z + rng.randf_range(-0.12, 0.12), rng.randf_range(0.75, 0.92))
	# reeds round the pond
	for i in 90:
		var a := rng.randf() * TAU
		var q := rng.randf_range(0.86, 1.06)
		add.call("Wheat" if i % 3 == 0 else "Grass0", POND.x + cos(a) * POND.z * q, POND.y + sin(a) * POND.w * q, rng.randf_range(0.8, 1.1))
	var mats := {}
	out.foliage = []
	for k in tufts:
		var id: String = k.get_slice("|", 0)
		var mesh: Mesh = MapProps.plains(id)
		if not mats.has(id):
			var m := ShaderMaterial.new()
			m.shader = preload("res://scripts/world/foliage.gdshader")
			m.set_shader_parameter("leaf", (mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture)
			m.set_shader_parameter("far", 30.0 if low else 52.0)
			mats[id] = m
			out.foliage.append(m)
		var node := MapProps.scatter(root, mesh, tufts[k])
		node.material_override = mats[id]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 72.0
		node.name = k.replace("|", "_")
	for i in 44:
		var x := rng.randf_range(30, X1)
		var z := rng.randf_range(-40, 40)
		if ground_mix(x, z).r > 0.2 or (x < 37 and z > 15 and z < 27): continue
		place("Sage", x, z, rng.randf() * TAU, rng.randf_range(0.6, 1.1))
	for i in 32:
		var z := rng.randf_range(-41, 41)
		var x := creek_x(z) + rng.randf_range(-3.4, 3.4)
		place("Rock2", x, z, rng.randf() * TAU, rng.randf_range(0.18, 0.42))

static func build(parent: Node3D, physics: Phys) -> Dictionary:
	var scene = new()
	return scene.assemble(parent, physics)

func assemble(parent: Node3D, physics: Phys) -> Dictionary:
	root = parent
	phys = physics
	rng.seed = 1869
	var batch := Batcher.new()
	b = Builder.new(batch, phys)
	terrain()
	railway()
	station()
	water_stop()
	farm()
	plains()
	grass()
	out.dusk_lights = []
	lanterns()
	shafts()
	heat()
	out.soft_ground = soft_ground
	out.no_vault = func(at: Vector3) -> bool: return at.x > minf(SIDING, LINE) - 5.0 and at.x < maxf(SIDING, LINE) + 5.0
	scatter()
	batch.build(root)
	var direction := Vector3(-0.62, -0.60, -0.38).normalized()
	var sun := Lighting.sun(root, "#ffd9a0", 4.7, direction, 73)
	# the map is long: split the shadow map so that what is near stays sharp
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = 0.26
	sun.directional_shadow_max_distance = 58.0
	var pickups := [["turbo", 5, 0.5, 3], ["turbo", -17, 0, 3], ["power", 21.5, -11.5, 13], ["power", 53, -25, 5], ["infinite", -28, 13, 6], ["infinite", 43, 20, 0.5],
		["shield", 16, -19, 3], ["shield", -48, 12, 3], ["shield", 32, 21, 3], ["shield", -25.5, -31, 3],
		["health", 5, -20, 2], ["health", 20, 8, 3], ["health", -28, 23, 2.5], ["health", -38, -22, 3], ["health", -48, 20, 3], ["health", 38, -8, 3], ["health", 47, 10, 3], ["health", -7.5, 30, 3], ["health", -7.5, -30, 3], ["health", 16, 36, 3], ["health", -22, -12, 3], ["health", 32, -30, 3]]
	var zones := []
	for z in [["Crossroads Clubhouse", 9, 26, -32, -8, "brick"], ["Station Platform", 1.5, 9, -37, -5, "brick"], ["The Barn", -36, -20, 10, 28, "brick"], ["Farmhouse", -32, -19, -37, -25, "brick"],
			["Berry Rows", -58, -38, 3, 26, "rug"], ["Wheat Field", -59, -36, 26, 42, "rug"], ["Windmill Pond", -58, -35, -42, -15, "brook"], ["Pumpkin Patch", -35, -17, -24, -6, "rug"],
			["Water Stop", 8, 28, 5, 26, "brick"], ["Telegraph Office", 27, 38, 15, 28, "brick"], ["Red Rocks", 44, 56, -42, -8, "rug"], ["Dry Creek", 37, 50, -42, 42, "rug"],
			["The Railway", -12, 1.5, -42, 42, "brick"], ["The Farm", -60, -12, -42, 42, "rug"], ["The Plains", 1, 56, -42, 42, "rug"]]:
		zones.append({"name": z[0], "min": [z[1], z[3]], "max": [z[2], z[4]], "ambience": z[5]})
	var result := {"root": root, "zones": zones, "pickup_probes": pickups, "animated": [], "sun": sun, "sun_dir": direction,
		"point_lights": lights, "loose_bricks": null, "bounds": AABB(Vector3(X0, -2, -Z1), Vector3(X1 - X0, 24, 2 * Z1))}
	result.merge(out)
	return result
