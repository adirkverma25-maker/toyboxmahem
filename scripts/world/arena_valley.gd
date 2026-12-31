class_name ArenaValley
## Map 4: BROOKHOLLOW. A hobbyist's model valley on a table: a cottage town on the valley floor, a brook running
## down the middle from the hills at the north end, an old stone arch bridge, a wooden footbridge and stepping
## stones, a water mill with a turning wheel, a chapel with a bell tower, an inn on the square, and rocky tors
## (stone mounds you can climb) up on the hills either side. A painted sky backdrop rings the table.
## Unlike the other maps the ground is real terrain (a height field: Phys.trimesh + a hill mesh).
## Jump pads take you up to the roofs, the tower and the tor tops; ziplines link the high points.

const AREA := {"x0": -34.0, "x1": 34.0, "z0": -34.0, "z1": 34.0}
const CELL := 0.5  # terrain mesh / collider resolution (m)

# ------------------------------------------------------------------ brook
const BED := 1.3  # half width of the flat stream bed
const BANK := 1.5  # bank width each side
const DEPTH := 0.5  # bed depth under the surrounding ground
const WATER := 0.22  # water surface below the surrounding ground

## Hollow two-storey buildings (ArenaToyCity._building). Walls sit between nav grid lines (x/z = -33.2 + 1.6k):
## a wall's near face 0.35 m+ from the nearest column on the inside (min corners at column + 0.35..0.85, max
## corners at column + 0.75..1.25, ground-floor arcade wall too), and each stair lane keeps a nav column inside it.
const BUILDINGS := {
	"inn": {"x0": -13.8, "x1": -4.8, "z0": -13.8, "z1": -4.8, "roof": 7.4, "arcade": "e", "depth": 2.2, "wall": "#f3ead8", "trim": "#5a3d27", "win": "", "floor": "#a47a52",
		"stairs": {"axis": "z", "a": -13.2, "bdir": -1, "s": -12.6, "dir0": 1},
		"doors": [["s", -9.2, 1.8, 2.8], ["e", -9.2, 1.8, 2.8]]},
	"mill": {"x0": 10.2, "x1": 17.4, "z0": 4.2, "z1": 12.4, "roof": 7.2, "arcade": "e", "depth": 1.8, "wall": "#d8d0c0", "trim": "#4a3322", "win": "", "floor": "#9c7a55",
		"stairs": {"axis": "z", "a": 10.8, "bdir": -1, "s": 5.2, "dir0": 1},
		"doors": [["e", 8.4, 1.8, 2.8], ["s", 13.2, 1.6, 2.8]]},
}
## Single-storey cottages with pitched roofs (walls between nav grid lines; doors centred on a nav column).
const COTTAGES := [
	{"x0": -15.2, "x1": -9.6, "z0": -24.8, "z1": -19.2, "ridge": "x", "door": ["s", -12.4], "wall": "#f1e4c8", "roof": "#c0603a"},
	{"x0": -8.8, "x1": -3.2, "z0": 10.4, "z1": 16.0, "ridge": "z", "door": ["n", -6.0], "wall": "#f6d7a7", "roof": "#8c8fa3"},
	{"x0": -8.8, "x1": -3.2, "z0": 21.6, "z1": 27.2, "ridge": "x", "door": ["n", -6.0], "wall": "#e8c4c0", "roof": "#a0522d"},
	{"x0": -16.8, "x1": -11.2, "z0": 24.8, "z1": 30.4, "ridge": "z", "door": ["e", 27.6], "wall": "#d9e4ec", "roof": "#c0603a"},
	{"x0": 10.4, "x1": 16.0, "z0": -13.6, "z1": -8.0, "ridge": "x", "door": ["s", 13.2], "wall": "#f4efe1", "roof": "#6f7487"},
	{"x0": 2.4, "x1": 8.0, "z0": -23.2, "z1": -17.6, "ridge": "z", "door": ["e", -20.4], "wall": "#efe0b5", "roof": "#b5532f"},
	{"x0": 12.0, "x1": 17.6, "z0": 18.4, "z1": 24.0, "ridge": "z", "door": ["w", 21.2], "wall": "#e9d3b8", "roof": "#8c8fa3"},
]
const CHAPEL := {"x0": -16.8, "x1": -11.2, "z0": 8.0, "z1": 17.6}
const TOWER := {"x0": -15.7, "x1": -12.3, "z0": 17.6, "z1": 21.0, "top": 11.0}
const SQUARE := [-13.6, -3.4, -2.0, 6.4]
const BRIDGE_Z := -1.2  # the stone bridge's centre line (a nav row)
const FOOTBRIDGE_Z := -26.8

## Rocky tors: rings of boulders rising in ~1 m tiers to a flat summit (climbable by jumping).
const TORS := [
	{"c": Vector2(-26.0, -6.0), "tiers": 3, "seed": 1.0},
	{"c": Vector2(26.4, 12.0), "tiers": 3, "seed": 2.0},
	{"c": Vector2(12.0, -28.4), "tiers": 2, "seed": 3.0},
	{"c": Vector2(-24.4, 22.0), "tiers": 2, "seed": 4.0},
]

static var _flats: Array = []

## dev: --screen=views --shots=<dir> photographs the map from these [eye, look-at] pairs
const VIEWS := [
	[Vector3(24, 16, 30), Vector3(-4, 0, -4)],
	[Vector3(6, 4.2, -1.2), Vector3(-8, 1.5, 1.4)],
	[Vector3(3, 2.0, 30), Vector3(4, 0, 10)],
	[Vector3(-12, 3, -2), Vector3(-26, 6, -6)],
	[Vector3(-26, 11.5, -6), Vector3(0, 0, 0)],
	[Vector3(3, 2.2, 12), Vector3(10, 1.5, 8)],
	[Vector3(-4, 2.5, 22), Vector3(-14, 6, 16)],
	[Vector3(2, 3, -16), Vector3(-1, 0.5, -27)],
]


static func _ss(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func E(x: float, y: float, z: float) -> Basis:
	return U.euler(x, y, z)


## Centre line of the brook (x at a given z). It runs north (z -34, up in the hills) to south.
static func stream_x(z: float) -> float:
	return 3.0 + 4.0 * sin(0.08 * z + 0.6)


## Footprints the ground is levelled under: [x0, z0, x1, z1].
static func flats() -> Array:
	if _flats.is_empty():
		for d in BUILDINGS.values():
			_flats.append([d.x0, d.z0, d.x1, d.z1])
		for c in COTTAGES:
			_flats.append([c.x0, c.z0, c.x1, c.z1])
		_flats.append([CHAPEL.x0, CHAPEL.z0, CHAPEL.x1, TOWER.z1])
		_flats.append(SQUARE)
	return _flats


## Ground height without the brook: a flat valley floor, hills west and east, the valley head rising north.
static func ground_h(x: float, z: float) -> float:
	var h := _ss(-15.0, -31.0, x) * 6.5 + _ss(17.0, 31.0, x) * 5.5 + _ss(-24.0, -34.0, z) * 3.0
	var hill := clampf(h / 2.5, 0.0, 1.0)
	h += (sin(x * 0.37 + 1.3) * cos(z * 0.31 - 0.7) + 0.6 * sin(z * 0.23 + x * 0.17 + 2.0)) * 0.6 * hill
	var f := 0.0
	for r in flats():
		var dx := maxf(maxf(r[0] - 1.0 - x, x - r[2] - 1.0), 0.0)
		var dz := maxf(maxf(r[1] - 1.0 - z, z - r[3] - 1.0), 0.0)
		f = maxf(f, 1.0 - _ss(0.0, 2.5, sqrt(dx * dx + dz * dz)))
	return lerpf(h, 0.0, f)


## How deep the brook cuts at (x, z) (0 outside the channel).
static func carve(x: float, z: float) -> float:
	var d := absf(x - stream_x(z))
	return DEPTH * (1.0 - _ss(BED, BED + BANK, d))


## The terrain surface.
static func height(x: float, z: float) -> float:
	return ground_h(x, z) - carve(x, z)


## Water surface height along the brook.
static func water_y(z: float) -> float:
	return ground_h(stream_x(z), z) - WATER


## Highest ground round a tor (its tiers count up from there) and its summit height.
static func tor_base(i: int) -> float:
	var t: Dictionary = TORS[i]
	var c: Vector2 = t.c
	var g := height(c.x, c.y)
	for k in 8:
		var a := k * TAU / 8
		g = maxf(g, height(c.x + cos(a) * 3.3, c.y + sin(a) * 3.3))
	return g


static func tor_top(i: int) -> float:
	return tor_base(i) + float(TORS[i].tiers)


# ------------------------------------------------------------------ jump pads, ziplines, objective spots
static func pads() -> Array:
	var T := func(i: int) -> Vector3: return Vector3(TORS[i].c.x, tor_top(i), TORS[i].c.y)
	return [
		{"pos": Vector3(-4.4, 0, 3.6), "to": Vector3(-6.0, 7.4, -9.2)},  # square -> inn roof
		{"pos": Vector3(19.6, height(19.6, 8.4), 8.4), "to": Vector3(15.6, 7.2, 8.4)},  # beside the mill -> mill roof
		{"pos": Vector3(-10.0, 0, 19.6), "to": Vector3(-14.4, TOWER.top, 20.0)},  # chapel -> bell tower
		{"pos": Vector3(-17.2, height(-17.2, -1.2), -1.2), "to": T.call(0)},  # west hill foot -> West Tor
		{"pos": Vector3(13.2, 0, 15.2), "to": T.call(1)},  # below the mill -> East Tor
		{"pos": Vector3(-19.6, height(-19.6, 17.2), 17.2), "to": T.call(3)},  # behind the chapel -> South-West Tor
	]


static func zips() -> Array:
	var tt := func(i: int, dx: float, dz: float) -> Vector3: return Vector3(TORS[i].c.x + dx, tor_top(i) + 1.0, TORS[i].c.y + dz)
	return [
		{"a": Vector3(-13.2, TOWER.top + 1.0, 18.4), "b": Vector3(-3.6, 0.6, 0.4)},  # bell tower (corner nearest the square) <-> square
		{"a": Vector3(-12.4, 8.4, -6.0), "b": tt.call(0, 1.6, 0.0)},  # inn roof <-> West Tor
		{"a": Vector3(-5.8, 8.4, -6.0), "b": Vector3(11.6, 8.2, 5.6)},  # inn roof <-> mill roof (over the brook)
		{"a": Vector3(16.2, 8.2, 11.0), "b": tt.call(1, -1.6, 0.0)},  # mill roof <-> East Tor
		{"a": tt.call(2, 0.0, 1.4), "b": Vector3(6.8, height(6.8, -6.0) + 0.6, -6.0)},  # North Tor <-> east bank
		{"a": tt.call(3, 0.0, -1.4), "b": tt.call(0, 0.0, 1.4)},  # South-West Tor <-> West Tor (along the hills)
	]


static func hill_sites() -> Array:
	return [
		{"name": "the Town Square", "pos": Vector3(-7.6, 0, 1.4), "radius": 5.4, "height": 6.0},
		{"name": "the Old Bridge", "pos": Vector3(stream_x(BRIDGE_Z), -0.5, BRIDGE_Z), "radius": 3.6, "height": 4.6},
		{"name": "the West Tor", "pos": Vector3(TORS[0].c.x, tor_top(0), TORS[0].c.y), "radius": 3.0, "height": 4.0},
		{"name": "the East Tor", "pos": Vector3(TORS[1].c.x, tor_top(1), TORS[1].c.y), "radius": 3.0, "height": 4.0},
		{"name": "the Mill", "pos": Vector3(13.4, 0, 8.2), "radius": 3.2, "height": 3.4},
		{"name": "the Chapel", "pos": Vector3(-14.0, 0, 12.8), "radius": 2.6, "height": 4.0},
		{"name": "the Inn roof", "pos": Vector3(-7.6, 7.4, -9.2), "radius": 2.8, "height": 4.0},
	]


## sector order below; homes: West Tor, East Tor, Chapel
const HOMES := [0, 5, 1]


static func sectors() -> Array:
	var h := hill_sites()
	return [
		Modes.sector(h[2], "W", "West Tor"),
		Modes.sector(h[5], "C", "Chapel"),
		Modes.sector(h[0], "S", "Square"),
		Modes.sector(h[1], "B", "Bridge"),
		Modes.sector(h[4], "M", "Mill"),
		Modes.sector(h[3], "E", "East Tor"),
	]


# ------------------------------------------------------------------ painted ground
## Dirt tracks: polylines [[x, z], ...] and a width.
const PATHS := [
	[[[-3.0, 1.0], [-2.1, -1.2]], 2.6],
	[[[11.9, -1.2], [17.0, -1.6], [22.0, 0.0], [25.4, 4.0], [26.0, 7.6]], 2.4],
	[[[-3.4, -3.4], [-2.6, -10.0], [-2.8, -16.0], [-4.0, -22.0], [-4.6, -26.8]], 2.2],
	[[[2.6, -26.8], [5.0, -24.6], [9.4, -16.0], [10.0, -6.0], [11.9, -1.2]], 2.2],
	[[[-2.4, 6.4], [-1.8, 18.0], [-1.6, 33.0]], 2.2],
	[[[-11.2, 6.4], [-14.0, 8.0]], 2.0],
	[[[-13.6, 0.6], [-17.2, -1.2], [-21.0, -3.0], [-24.0, -4.6]], 2.0],
	[[[11.9, -1.2], [17.2, 2.6], [18.6, 8.4], [18.4, 16.0], [18.0, 26.0], [16.4, 33.0]], 2.2],
	[[[-1.8, 22.8], [3.2, 22.8]], 1.8],
	[[[8.0, 22.8], [12.0, 21.2]], 1.8],
]
const FIELD := [19.2, -26.0, 29.6, -15.2]  # crop field on the east hill


static func _dist_seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return p.distance_to(a + ab * t)


static func _path_w(p: Vector2) -> float:
	var best := 0.0
	for pa in PATHS:
		var pts: Array = pa[0]
		var hw: float = pa[1] / 2.0
		for i in pts.size() - 1:
			if p.x < minf(pts[i][0], pts[i + 1][0]) - hw - 0.5 or p.x > maxf(pts[i][0], pts[i + 1][0]) + hw + 0.5:
				continue
			if p.y < minf(pts[i][1], pts[i + 1][1]) - hw - 0.5 or p.y > maxf(pts[i][1], pts[i + 1][1]) + hw + 0.5:
				continue
			var d := _dist_seg(p, Vector2(pts[i][0], pts[i][1]), Vector2(pts[i + 1][0], pts[i + 1][1]))
			best = maxf(best, 1.0 - _ss(hw - 0.35, hw + 0.15, d))
	return best


## The painted board and its splat (red = cobbles, green = rock, blue = grass, black = paint).
static func ground_textures(hs: PackedFloat32Array, nx: int, nz: int) -> Array:
	if Tex.cache.has("valley:paint"):
		return [Tex.cache["valley:paint"], Tex.cache["valley:splat"]]
	# bilinear lookup in the terrain grid (much cheaper than height())
	var H := func(x: float, z: float) -> float:
		var fx := clampf((x + 34.0) / CELL, 0.0, nx - 0.001)
		var fz := clampf((z + 34.0) / CELL, 0.0, nz - 0.001)
		var i0 := int(fx)
		var j0 := int(fz)
		var tx := fx - i0
		var tz := fz - j0
		var r0 := lerpf(hs[j0 * (nx + 1) + i0], hs[j0 * (nx + 1) + i0 + 1], tx)
		var r1 := lerpf(hs[(j0 + 1) * (nx + 1) + i0], hs[(j0 + 1) * (nx + 1) + i0 + 1], tx)
		return lerpf(r0, r1, tz)
	var N := 256
	var paint := Image.create(N, N, false, Image.FORMAT_RGBA8)
	var splat := Image.create(N, N, false, Image.FORMAT_RGBA8)
	var k := 68.0 / N
	var grass_a := Color("#6f9a48")
	var grass_b := Color("#8db05a")
	var dirt := Color("#9b7a52")
	var bed_c := Color("#6d6a5a")
	for j in N:
		var z := -34.0 + (j + 0.5) * k
		for i in N:
			var x := -34.0 + (i + 0.5) * k
			var p := Vector2(x, z)
			var h: float = H.call(x, z)
			var sx: float = (H.call(x + 0.4, z) - H.call(x - 0.4, z)) / 0.8
			var sz: float = (H.call(x, z + 0.4) - H.call(x, z - 0.4)) / 0.8
			var slope := sqrt(sx * sx + sz * sz)
			var n := 0.5 + 0.5 * sin(x * 0.9 + sin(z * 0.7) * 2.0) * cos(z * 1.1 - x * 0.3)
			var col := grass_a.lerp(grass_b, n * 0.7 + clampf(h / 9.0, 0.0, 0.3))
			var w := Color(0, 0, 0.62 + 0.2 * n)  # grass with some painted variation showing through
			# rock on the steep bits and in the brook bed
			var rock := _ss(0.42, 0.62, slope)
			var sd := absf(x - stream_x(z))
			var wet := 1.0 - _ss(BED - 0.1, BED + 0.7, sd)
			rock = maxf(rock, wet)
			if rock > 0.0:
				w = w.lerp(Color(0, 1, 0), rock)
				col = col.lerp(bed_c, rock)
			# crop field: painted rows (wheat and greens)
			if x > FIELD[0] and x < FIELD[2] and z > FIELD[1] and z < FIELD[3]:
				var row := fposmod(z * 1.25, 2.0) < 1.0
				col = Color("#d9b44a") if row else Color("#7f9f3c")
				col = col.lerp(Color("#a88a3a"), 0.2 * n)
				w = Color(0, 0, 0)
			# dirt tracks
			var pw := _path_w(p)
			if pw > 0.0:
				col = col.lerp(dirt.lerp(Color("#b08f62"), n * 0.5), pw)
				w = w.lerp(Color(0, 0, 0), pw)
			# the square: cobbles
			if x > SQUARE[0] and x < SQUARE[2] and z > SQUARE[1] and z < SQUARE[3]:
				w = Color(1, 0, 0)
				col = Color("#8a8580")
			paint.set_pixel(i, j, col)
			splat.set_pixel(i, j, w)
	return [Tex.from_image("valley:paint", paint), Tex.from_image("valley:splat", splat, false)]


## Sky backdrop round the table: a painted panorama (sky, far mountains, near hills) that wraps round.
static func backdrop_texture() -> Texture2D:
	return Tex.make("valley:backdrop", 2048, 512, func(ci: CanvasItem):
		Tex.vgradient(ci, Rect2(0, 0, 2048, 512), [[0.0, Color("#6fa6d6")], [0.55, Color("#bcd9ee")], [0.72, Color("#e6eef0")], [1.0, Color("#e6eef0")]])
		# clouds
		var r := U.seeded(77)
		for i in 26:
			var cx := r.next() * 2048.0
			var cy := 40.0 + r.next() * 150.0
			for k in 5:
				var rx := 30.0 + r.next() * 50.0
				var pts := Tex.ellipse_points(cx + (k - 2) * rx * 0.8, cy + r.next() * 12.0, rx, rx * 0.45)
				ci.draw_colored_polygon(pts, Color(1, 1, 1, 0.75))
		# mountain ranges (periodic so the picture wraps), far to near
		var ranges := [[300.0, 70.0, Color("#9fb4c8")], [330.0, 55.0, Color("#7f9bb0")], [370.0, 34.0, Color("#6f9367")], [400.0, 22.0, Color("#5d8452")]]
		for ri in ranges.size():
			var base: float = ranges[ri][0]
			var amp: float = ranges[ri][1]
			var pts := PackedVector2Array()
			for s in 129:
				var u := float(s) / 128.0
				var y := base - amp * (0.55 + 0.25 * sin(u * TAU * (3 + ri) + ri * 1.7) + 0.2 * sin(u * TAU * (7 + 2 * ri) + ri) + 0.12 * sin(u * TAU * 17 + ri * 2.3))
				pts.append(Vector2(u * 2048.0, y))
			pts.append(Vector2(2048, 512))
			pts.append(Vector2(0, 512))
			ci.draw_colored_polygon(pts, ranges[ri][2])
			# snow caps on the far range
			if ri == 0:
				for s in 128:
					var p0: Vector2 = pts[s]
					if p0.y < base - amp * 0.95:
						ci.draw_rect(Rect2(p0.x - 4, p0.y, 24, 10), Color(1, 1, 1, 0.8))
	, {"placeholder": Color("#bcd9ee")})


# ------------------------------------------------------------------ pieces
static func water_mat(running := false) -> ShaderMaterial:
	return Nature.water({"deep": "#1d3a33", "sky": "#a9c6dc", "caustic": 0.34, "clear": 0.40, "chop": 0.30,
		"drift": Vector2(0, 1.1) if running else Vector2.ZERO, "foam": 0.85 if running else 0.0})


## A boulder: a lumpy, faceted rock with a flattish top at `top` (convex collider). half = half extents.
static func _boulder(B: Builder, mat: Material, x: float, z: float, top: float, half: Vector3, yaw: float, seed: float) -> void:
	var g := Geo.icosahedron(1.0, 2)
	var rot := Basis(Vector3.UP, yaw)
	var cut := half.y * 0.55
	var pts := {}
	for i in g.v.size():
		var d := g.v[i].normalized()
		var r := 1.0 + 0.16 * sin(d.x * 5.1 + seed) * sin(d.y * 4.3 + seed * 1.7) * sin(d.z * 4.7 + seed * 0.6) + 0.06 * sin(d.x * 11.0 + d.z * 9.0 + seed)
		var p := d * r * half
		if p.y > cut:
			p.y = cut + (p.y - cut) * 0.12
		p = rot * p
		g.v[i] = p
		pts[p.snappedf(0.001)] = true
	g.flat_normals()
	var cy := top - cut - 0.03
	B.geo(g, mat, [x, cy, z])
	var world := []
	for p in pts:
		world.append((p as Vector3) + Vector3(x, cy, z))
	B.phys.convex(world, "plastic")


## A tor: rings of boulders rising in 1 m tiers from the highest ground round it to a flat summit.
static func _tor(B: Builder, i: int, rock: Material, moss: Material) -> void:
	var t: Dictionary = TORS[i]
	var c: Vector2 = t.c
	var g0 := tor_base(i)
	var sd: float = t.seed
	var tiers: int = t.tiers
	var place := func(px: float, pz: float, top: float, hx: float, hz: float, yaw: float, s: float, m: Material) -> void:
		var local := height(px, pz)
		var hy := maxf(0.9, (top - local + 0.35) / 1.55)
		_boulder(B, m, px, pz, top, Vector3(hx, hy, hz), yaw, s)
	if tiers == 3:
		for k in 5:
			var a := k * TAU / 5 + sd
			place.call(c.x + cos(a) * 3.3, c.y + sin(a) * 3.3, g0 + 1.0, 1.9, 1.5, -a, sd * 3 + k, rock if k % 2 == 0 else moss)
		for k in 3:
			var a := k * TAU / 3 + sd + 0.6
			place.call(c.x + cos(a) * 1.7, c.y + sin(a) * 1.7, g0 + 2.0, 1.6, 1.4, -a, sd * 5 + k, rock)
		place.call(c.x, c.y, g0 + 3.0, 2.0, 1.8, sd, sd * 7, rock)
	else:
		for k in 4:
			var a := k * TAU / 4 + sd
			place.call(c.x + cos(a) * 2.4, c.y + sin(a) * 2.4, g0 + 1.0, 1.7, 1.4, -a, sd * 3 + k, moss if k % 2 == 0 else rock)
		place.call(c.x, c.y, g0 + 2.0, 1.8, 1.6, sd, sd * 7, rock)


## A spruce: a short trunk and three stacked cones (trunk is solid).
static func _spruce(B: Builder, x: float, z: float, s: float, _leaf: Material, _trunk: Material) -> void:
	var y := height(x, z) - 0.1
	B.model("tree/spruce", Vector3(x, y, z), x * 1.7 + z * 2.9, s)
	B.phys.cylinder(Vector3(x, y + 2.2 * s, z), 2.2 * s, 0.45 * s, "wood")


## Gable end: a solid triangle in a wall plane. ridge "x": the triangle spans z (at x a..a+WT), else it spans x.
static func _gable(B: Builder, ridge: String, at: float, wt: float, q0: float, q1: float, y0: float, rise: float, mat: Material) -> void:
	var qm := (q0 + q1) / 2.0
	var tri := PackedVector2Array([Vector2(q0, y0), Vector2(q1, y0), Vector2(qm, y0 + rise)])
	var pts := []
	if ridge == "x":
		# triangle in the z/y plane: local x -> world z, extruded along -x from `at + wt`
		for p in tri:
			pts.append(Vector3(at, p.y, p.x))
			pts.append(Vector3(at + wt, p.y, p.x))
		B.hull(Geo.extrude(tri, wt), mat, Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(at + wt, 0, 0)), pts, "wood")
	else:
		for p in tri:
			pts.append(Vector3(p.x, p.y, at))
			pts.append(Vector3(p.x, p.y, at + wt))
		B.hull(Geo.extrude(tri, wt), mat, Transform3D(Basis(), Vector3(0, 0, at)), pts, "wood")


## Pitched roof (two walkable slabs + ridge cap) over [x0..x1] x [z0..z1] from eaves height H rising `rise`.
static func _pitched(B: Builder, x0: float, x1: float, z0: float, z1: float, H: float, rise: float, ridge: String, mat: Material, cap: Material) -> void:
	var ov := 0.45
	if ridge == "x":
		var zm := (z0 + z1) / 2.0
		var k := rise / (zm - z0)
		var xm := (x0 + x1) / 2.0
		var w := x1 - x0 + 2 * ov
		B.slab([xm, H - ov * k, z0 - ov], [xm, H + rise, zm], w, 0.22, mat, "wood")
		B.slab([xm, H - ov * k, z1 + ov], [xm, H + rise, zm], w, 0.22, mat, "wood")
		B.box([x0 - ov, H + rise - 0.1, zm - 0.16], [x1 + ov, H + rise + 0.12, zm + 0.16], cap, "")
	else:
		var xm := (x0 + x1) / 2.0
		var k := rise / (xm - x0)
		var zm := (z0 + z1) / 2.0
		var w := z1 - z0 + 2 * ov
		B.slab([x0 - ov, H - ov * k, zm], [xm, H + rise, zm], w, 0.22, mat, "wood")
		B.slab([x1 + ov, H - ov * k, zm], [xm, H + rise, zm], w, 0.22, mat, "wood")
		B.box([xm - 0.16, H + rise - 0.1, z0 - ov], [xm + 0.16, H + rise + 0.12, z1 + ov], cap, "")


## A cottage you can walk into: breakable walls with windows and a door, a wooden floor, furniture, a pitched
## roof with a chimney.
static func _cottage(B: Builder, c: Dictionary, key: String, timber: Material, H := 3.0, rise := 1.9) -> void:
	var x0: float = c.x0
	var x1: float = c.x1
	var z0: float = c.z0
	var z1: float = c.z1
	var WT := 0.4
	var wall := Real.mat("plastered_wall", {"grey": true, "tint": c.wall, "scale": 3.0, "vc": true, "chunk": c.wall})
	var roof := Real.mat("clay_roof_tiles_02", {"scale": 2.0, "tint": c.roof, "vc": true, "chunk": c.roof})
	var doors := {"n": [], "s": [], "w": [], "e": []}
	if c.has("door"):
		doors[c.door[0]].append([c.door[1], 1.6, 2.4])
	B.part = {"struct": key, "level": 0, "group": key + "-shell"}
	ArenaToyCity._wall(B, "x", x0, x1, z0, z0 + WT, 0, H, doors.n, wall, timber, key, "home")
	ArenaToyCity._wall(B, "x", x0, x1, z1 - WT, z1, 0, H, doors.s, wall, timber, key, "home")
	ArenaToyCity._wall(B, "z", z0 + WT, z1 - WT, x0, x0 + WT, 0, H, doors.w, wall, timber, key, "home")
	ArenaToyCity._wall(B, "z", z0 + WT, z1 - WT, x1 - WT, x1, 0, H, doors.e, wall, timber, key, "home")
	B.part = {}
	B.box([x0 + WT, 0, z0 + WT], [x1 - WT, 0.03, z1 - WT], Real.mat("wood_floor", {"scale": 4.0, "tint": "#c8a67e", "vc": true}), "", {"tile": 1.0 / 6, "cast": false})
	B.part = {"struct": key, "level": 1, "group": key + "-roof", "walk": true}
	var ridge: String = c.ridge
	if ridge == "x":
		_gable(B, "x", x0, WT, z0, z1, H, rise, wall)
		_gable(B, "x", x1 - WT, WT, z0, z1, H, rise, wall)
	else:
		_gable(B, "z", z0, WT, x0, x1, H, rise, wall)
		_gable(B, "z", z1 - WT, WT, x0, x1, H, rise, wall)
	_pitched(B, x0, x1, z0, z1, H, rise, ridge, roof, timber)
	# chimney through one slope near a gable end
	if c.get("chimney", true):
		var stone := Real.mat("large_sandstone_blocks_01", {"scale": 1.5, "tint": "#b9ae98", "vc": true})
		var cx: float = (x1 - 1.3) if ridge == "x" else ((x0 + x1) / 2.0 + 1.0)
		var cz: float = ((z0 + z1) / 2.0 + 1.0) if ridge == "x" else (z1 - 1.3)
		B.box([cx - 0.4, H, cz - 0.4], [cx + 0.4, H + rise + 0.9, cz + 0.4], stone, "plastic")
		B.box([cx - 0.48, H + rise + 0.9, cz - 0.48], [cx + 0.48, H + rise + 1.05, cz + 0.48], stone, "")
	B.part = {}
	if not c.get("furniture", true):
		return
	# furniture: a table and a dresser (soft cover that breaks), against the walls away from the door
	var fm := Mats.plastic("#8b5a2b", {"rough": 0.6, "clearcoat": 0.1})
	var tx := (x0 + x1) / 2.0
	var tz := (z0 + z1) / 2.0
	B.breakable_box([tx - 0.8, 0, tz - 0.5], [tx + 0.8, 0.8, tz + 0.5], fm, "soft", key + "-f", "wood", {"round": 0.05})
	var dside: String = c.door[0] if c.has("door") else "n"
	var opp: String = {"n": "s", "s": "n", "w": "e", "e": "w"}[dside]
	match opp:
		"n": B.breakable_box([x0 + 1.0, 0, z0 + WT], [x0 + 2.6, 1.6, z0 + WT + 0.6], fm, "soft", key + "-f", "wood", {"round": 0.05})
		"s": B.breakable_box([x1 - 2.6, 0, z1 - WT - 0.6], [x1 - 1.0, 1.6, z1 - WT], fm, "soft", key + "-f", "wood", {"round": 0.05})
		"w": B.breakable_box([x0 + WT, 0, z0 + 1.0], [x0 + WT + 0.6, 1.6, z0 + 2.6], fm, "soft", key + "-f", "wood", {"round": 0.05})
		"e": B.breakable_box([x1 - WT - 0.6, 0, z1 - 2.6], [x1 - WT, 1.6, z1 - 1.0], fm, "soft", key + "-f", "wood", {"round": 0.05})


## Low dry-stone wall from a to b (soft cover, in short runs that follow the ground).
static func _stone_wall(B: Builder, a: Vector2, b: Vector2, mat: Material, group: String) -> void:
	var n := maxi(1, ceili(a.distance_to(b) / 2.4))
	for i in n:
		var p0 := a.lerp(b, float(i) / n)
		var p1 := a.lerp(b, float(i + 1) / n)
		var g0 := minf(height(p0.x, p0.y), height(p1.x, p1.y)) - 0.25
		var g1 := maxf(height(p0.x, p0.y), height(p1.x, p1.y)) + 0.85
		var mn := [minf(p0.x, p1.x) - 0.25, g0, minf(p0.y, p1.y) - 0.25]
		var mx := [maxf(p0.x, p1.x) + 0.25, g1, maxf(p0.y, p1.y) + 0.25]
		B.breakable_box(mn, mx, mat, "soft", group, "plastic", {"round": 0.12})


# ------------------------------------------------------------------ build
static func build(root: Node3D, phys: Phys) -> Dictionary:
	var A := AREA
	var M := Mats.env()
	var batch := Batcher.new()
	var B := Builder.new(batch, phys)
	B.use_models = true
	var animated := []
	var lights := []
	var wood: StandardMaterial3D = M.desk
	var timber := Real.mat("fine_grained_wood", {"scale": 1.5, "tint": "#d2ab84", "vc": true, "chunk": "#8b5a2b"})
	var stone := Real.mat("large_sandstone_blocks_01", {"scale": 2.5, "tint": "#cfc6b5", "chunk": "#b9ae98"})
	var rock := Real.mat("rock_04", {"scale": 3.0, "tint": "#c4c0b8", "chunk": "#8d8a84"})
	var moss := Real.mat("rock_04", {"scale": 3.0, "tint": "#9fae86", "chunk": "#7d8a6a"})
	var leaf := Mats.plastic("#2f6b3a", {"rough": 0.75, "clearcoat": 0.05})
	leaf.set_meta("flat", true)
	var leaf2 := Mats.plastic("#3e7d3a", {"rough": 0.75, "clearcoat": 0.05})
	leaf2.set_meta("flat", true)
	var trunk := Mats.plastic("#6b4a2f", {"rough": 0.8, "clearcoat": 0.0})
	var lamp_glow := Mats.glow("#ffcf7a", 3.0)
	var iron := Mats.metal("#2b2d33", 0.45)
	var bronze := Mats.metal("#9c6b30", 0.4)

	# ---------------------------------------------------------------- TERRAIN (mesh + collider)
	var nx := int(round((float(A.x1) - float(A.x0)) / CELL))
	var nz := int(round((float(A.z1) - float(A.z0)) / CELL))
	var hs := PackedFloat32Array()
	hs.resize((nx + 1) * (nz + 1))
	for j in nz + 1:
		for i in nx + 1:
			hs[j * (nx + 1) + i] = height(A.x0 + i * CELL, A.z0 + j * CELL)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	verts.resize(hs.size())
	norms.resize(hs.size())
	uvs.resize(hs.size())
	for j in nz + 1:
		for i in nx + 1:
			var idx := j * (nx + 1) + i
			var hl: float = hs[j * (nx + 1) + maxi(i - 1, 0)]
			var hr: float = hs[j * (nx + 1) + mini(i + 1, nx)]
			var hd: float = hs[maxi(j - 1, 0) * (nx + 1) + i]
			var hu: float = hs[mini(j + 1, nz) * (nx + 1) + i]
			verts[idx] = Vector3(A.x0 + i * CELL, hs[idx], A.z0 + j * CELL)
			norms[idx] = Vector3(hl - hr, 2.0 * CELL, hd - hu).normalized()
			uvs[idx] = Vector2(float(i) / nx, float(j) / nz)
	var index := PackedInt32Array()
	var faces := PackedVector3Array()
	for j in nz:
		for i in nx:
			var a := j * (nx + 1) + i
			var b := a + (nx + 1)  # +z
			var c := a + 1  # +x
			var d := b + 1
			# Godot front faces are clockwise seen from above: (a, c, b) and (c, d, b)
			index.append_array([a, c, b, c, d, b])
			faces.append_array([verts[a], verts[c], verts[b], verts[c], verts[d], verts[b]])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = index
	var tm := ArrayMesh.new()
	tm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var gt := ground_textures(hs, nx, nz)
	tm.surface_set_material(0, Real.ground(gt[0], gt[1], [
		{"id": "cobblestone_floor_01", "scale": 3.0}, {"id": "rock_04", "scale": 4.0, "tint": "#b8b4aa"}, {"id": "leafy_grass", "scale": 4.0, "tint": "#c2cf8e"},
	], Rect2(-34, -34, 68, 68), 0.9, true))
	var terrain := MeshInstance3D.new()
	terrain.name = "Terrain"
	terrain.mesh = tm
	root.add_child(terrain)
	phys.trimesh(faces, "carpet")
	# the diorama's cut edges: soil showing down to the base board
	var soil := Mats.std("#6e5038", 0.95)
	var skirt := Geo.new()
	var edge := func(p0: Vector3, p1: Vector3, out: Vector3) -> void:
		var b0 := Vector3(p0.x, -1.5, p0.z)
		var b1 := Vector3(p1.x, -1.5, p1.z)
		var fn := out
		skirt._tri(p0, b0, b1, fn, fn, fn, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
		skirt._tri(p0, b1, p1, fn, fn, fn, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	for i in nx:
		edge.call(verts[i], verts[i + 1], Vector3.FORWARD)
		edge.call(verts[nz * (nx + 1) + i + 1], verts[nz * (nx + 1) + i], Vector3.BACK)
	for j in nz:
		edge.call(verts[(j + 1) * (nx + 1)], verts[j * (nx + 1)], Vector3.LEFT)
		edge.call(verts[j * (nx + 1) + nx], verts[(j + 1) * (nx + 1) + nx], Vector3.RIGHT)
	# make every skirt triangle face outward (whatever order the edges came in)
	var ti := 0
	while ti + 2 < skirt.v.size():
		var fnv := (skirt.v[ti + 1] - skirt.v[ti]).cross(skirt.v[ti + 2] - skirt.v[ti])
		if fnv.dot(skirt.n[ti]) < 0:
			var tmp := skirt.v[ti + 1]
			skirt.v[ti + 1] = skirt.v[ti + 2]
			skirt.v[ti + 2] = tmp
		ti += 3
	root.add_child(skirt.mesh_instance(soil, Vector3.ZERO, Basis(), false))

	# ---------------------------------------------------------------- THE TABLE + SKY BACKDROP
	B.box([-38, -2.6, -38], [38, -1.5, 38], wood, "wood")
	for e in [[[-34.8, -1.5, -34.8], [34.8, -1.1, -34.2]], [[-34.8, -1.5, 34.2], [34.8, -1.1, 34.8]], [[-34.8, -1.5, -34.2], [-34.2, -1.1, 34.2]], [[34.2, -1.5, -34.2], [34.8, -1.1, 34.2]]]:
		B.box(e[0], e[1], M.bed_wood, "", {"round": 0.1})
	phys.box(Vector3(0, 20, A.z0 - 0.5), Vector3(36, 22, 0.5), "wood")
	phys.box(Vector3(0, 20, A.z1 + 0.5), Vector3(36, 22, 0.5), "wood")
	phys.box(Vector3(A.x0 - 0.5, 20, 0), Vector3(0.5, 22, 36), "wood")
	phys.box(Vector3(A.x1 + 0.5, 20, 0), Vector3(0.5, 22, 36), "wood")
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			B.box([sx * 34 - 2.5, -40, sz * 34 - 2.5], [sx * 34 + 2.5, -2.6, sz * 34 + 2.5], wood, "", {"cast": false})
	B.box([-160, -41, -160], [160, -40, 160], Real.mat("wood_floor", {"scale": 14.0, "tint": "#b49c86"}), "", {"cast": false})
	var drop := Geo.cylinder(70, 70, 80, 64, 1, true)
	var dmi := drop.mesh_instance(Weather.painted_sky(Mats.basic("#ffffff", Nature.tex("sky_valley.jpg"), false, true)), Vector3(0, 20, 0), Basis(), false)
	root.add_child(dmi)
	root.add_child(Geo.circle(70, 64).mesh_instance(Weather.painted_sky(Mats.basic("#3d73bd", null, false, true)), Vector3(0, 60, 0), Basis(Vector3.RIGHT, PI / 2), false))

	# ---------------------------------------------------------------- THE BROOK (water strip that follows the bed)
	var wg := Geo.new()
	var zz: float = A.z0
	var across := [-2.1, -1.0, 0.0, 1.0, 2.1]
	while zz < A.z1 - 0.01:
		var z2 := minf(zz + 0.5, A.z1)
		var xa := stream_x(zz)
		var xb := stream_x(z2)
		var ya := water_y(zz)
		var yb := water_y(z2)
		for q in across.size() - 1:
			var p00 := Vector3(xa + across[q], ya, zz)
			var p01 := Vector3(xa + across[q + 1], ya, zz)
			var p10 := Vector3(xb + across[q], yb, z2)
			var p11 := Vector3(xb + across[q + 1], yb, z2)
			# CCW from above (three.js order): (p00, p10, p01), (p01, p10, p11)
			var u0 := Vector2(q / 4.0, 0)
			var u1 := Vector2((q + 1) / 4.0, 0)
			wg._tri(p00, p10, p01, Vector3.UP, Vector3.UP, Vector3.UP, u0, u0, u1)
			wg._tri(p01, p10, p11, Vector3.UP, Vector3.UP, Vector3.UP, u1, u0, u1)
		zz = z2
	var wmi := wg.mesh_instance(water_mat(true), Vector3.ZERO, Basis(), false)
	wmi.name = "Brook"
	root.add_child(wmi)

	# ---------------------------------------------------------------- OLD STONE BRIDGE (arched, over the brook)
	var bz := BRIDGE_Z
	var bx := stream_x(bz)  # ~4.9
	var a0 := bx - 2.5
	var a1 := bx + 2.5
	var top := 2.4
	var bz0 := bz - 1.6
	var bz1 := bz + 1.6
	B.wedge([a0 - 4.5, 0, bz], PI / 2, 4.5, top, 3.2, stone, "plastic")
	B.wedge([a1 + 4.5, 0, bz], -PI / 2, 4.5, top, 3.2, stone, "plastic")
	B.box([a0, top - 0.4, bz0], [a1, top, bz1], stone, "plastic")
	ArenaRome._arch(B, "x", a0, a1, bz0, bz1, -0.5, top - 0.4, stone)
	for xa2 in [a0 - 0.6, a1]:
		B.box([xa2, -0.6, bz0], [xa2 + 0.6, 0.1, bz1], stone, "plastic")
	# parapets: along the deck and up each ramp
	var ang := atan2(top, 4.5)
	var rl := sqrt(top * top + 4.5 * 4.5)
	for zc in [bz0 + 0.15, bz1 - 0.15]:
		B.box([a0, top, zc - 0.15], [a1, top + 0.8, zc + 0.15], stone, "plastic")
		B.obox([a0 - 2.25, top / 2 + 0.4, zc], [rl, 0.8, 0.3], Basis(Vector3.BACK, ang), stone, "plastic")
		B.obox([a1 + 2.25, top / 2 + 0.4, zc], [rl, 0.8, 0.3], Basis(Vector3.BACK, -ang), stone, "plastic")
	for xl in [a0 - 4.5, a1 + 4.5]:
		for zc2 in [bz0 + 0.15, bz1 - 0.15]:
			B.box([xl - 0.3, 0, zc2 - 0.3], [xl + 0.3, 1.2, zc2 + 0.3], stone, "plastic")
	# lanterns at the ends of the bridge
	for xl2 in [a0 - 4.9, a1 + 4.9]:
		ArenaToyCity._lamp_post(B, [xl2, height(xl2, bz1 + 0.8), bz1 + 0.8], iron, lamp_glow)

	# ---------------------------------------------------------------- WOODEN FOOTBRIDGE (north) + STEPPING STONES (south)
	var fz := FOOTBRIDGE_Z
	var fxs := stream_x(fz)
	var fx0 := fxs - 3.6
	var fx1 := fxs + 3.6
	var fy := maxf(height(fx0, fz), height(fx1, fz)) + 0.3
	B.box([fx0, fy - 0.2, fz - 1.1], [fx1, fy, fz + 1.1], timber, "wood", {"tile": 1.0 / 3})
	for i in 9:
		var px := lerpf(fx0 + 0.2, fx1 - 0.2, float(i) / 8)
		B.box([px - 0.05, fy, fz - 1.1], [px + 0.05, fy + 0.03, fz + 1.1], M.bed_wood, "")
	for zr in [fz - 1.05, fz + 1.05]:
		for px2 in [fx0 + 0.1, fxs, fx1 - 0.1]:
			B.box([px2 - 0.08, fy, zr - 0.08], [px2 + 0.08, fy + 1.05, zr + 0.08], timber, "wood")
		B.box([fx0, fy + 0.9, zr - 0.05], [fx1, fy + 1.0, zr + 0.05], timber, "wood")
	for xb2 in [fx0, fx1]:
		B.box([xb2 - 0.2, height(xb2, fz) - 0.4, fz - 1.1], [xb2 + 0.2, fy - 0.2, fz + 1.1], timber, "")
	var sz := 22.8
	var sxs := stream_x(sz)
	for k in 4:
		var px3 := sxs - 2.1 + k * 1.4
		B.cyl([px3, height(px3, sz) - 0.2, sz + (0.25 if k % 2 == 0 else -0.25)], 0.6, 0.2 - height(px3, sz) + 0.2, rock, "plastic", 10, 0.5)

	# ---------------------------------------------------------------- INN + MILL (two storeys, stairs to the roof)
	var tiles := Real.mat("clay_roof_tiles_02", {"scale": 2.5, "chunk": "#c0623b"})
	for key in BUILDINGS:
		var d: Dictionary = BUILDINGS[key].duplicate(true)
		if key == "mill":
			d.mats = {"wall": Real.mat("large_sandstone_blocks_01", {"scale": 2.5, "tint": d.wall, "vc": true, "chunk": "#b9ae98"}), "trim": timber, "roof": Real.mat("tarred_gravel", {"scale": 4.0}), "stair": timber, "tread": M.bed_wood}
		else:
			d.mats = {"wall": Real.mat("white_plaster_02", {"grey": true, "tint": d.wall, "scale": 2.0, "vc": true, "chunk": d.wall}), "trim": timber, "roof": Real.mat("tarred_gravel", {"scale": 4.0}), "stair": timber, "tread": M.bed_wood}
		ArenaToyCity._building(B, root, d, key, lights)
		B.begin(key, d.roof)
		ArenaRome._eaves(B, d, tiles)
		B.end()
	var inn: Dictionary = BUILDINGS.inn
	var is_ := Geo.plane(5.2, 1.0).mesh_instance(ArenaToyCity.sign_mat("THE BROOK INN", "#3b2a1c", "#f2c14e"), Vector3(-10.4, 4.6, inn.z1 + 0.13), Basis())
	root.add_child(is_)
	B.attach(is_, "inn")
	# inn: tables and benches out on the square side
	for p in [[-11.6, -3.0], [-7.6, -3.0]]:
		B.breakable_box([p[0] - 0.9, 0, p[1] - 0.5], [p[0] + 0.9, 0.85, p[1] + 0.5], timber, "soft", "inn-tables", "wood", {"round": 0.04})
	# mill: the water wheel turning in the brook on the west wall, a flume over it, sacks and crates
	var mill: Dictionary = BUILDINGS.mill
	var wc := Vector3(8.7, 1.9, 8.2)
	var wheel := Node3D.new()
	wheel.name = "MillWheel"
	wheel.position = wc
	root.add_child(wheel)
	var wheel_m := Mats.plastic("#6b4a2f", {"rough": 0.7, "clearcoat": 0.05})
	for sx2 in [-0.28, 0.28]:
		wheel.add_child(Geo.torus(2.3, 0.1, 6, 32).mesh_instance(wheel_m, Vector3(sx2, 0, 0), Basis(Vector3.UP, PI / 2)))
	for k in 12:
		var a := k * TAU / 12
		var paddle := Geo.box(0.7, 0.08, 0.6).mesh_instance(wheel_m, Vector3(0, sin(a) * 2.15, cos(a) * 2.15), Basis(Vector3.RIGHT, -a))
		wheel.add_child(paddle)
		if k % 3 == 0:
			wheel.add_child(Geo.box(0.12, 4.4, 0.12).mesh_instance(wheel_m, Vector3.ZERO, Basis(Vector3.RIGHT, a)))
	wheel.add_child(Geo.cylinder(0.25, 0.25, 1.6, 12).mesh_instance(iron, Vector3(0.6, 0, 0), Basis(Vector3.BACK, PI / 2)))
	animated.append(func(dt: float, _t: float) -> void:
		wheel.rotate_object_local(Vector3.RIGHT, dt * 0.9))
	phys.cylinder(wc, 0.4, 2.3, "wood", Basis(Vector3.BACK, PI / 2))
	B.box([wc.x - 0.5, 4.3, wc.z - 0.4], [mill.x0, 4.6, wc.z + 0.4], timber, "")  # flume from the wall
	for p in [[11.2, 13.8], [16.4, 13.6]]:
		B.breakable_box([p[0] - 0.6, 0, p[1] - 0.6], [p[0] + 0.6, 1.2, p[1] + 0.6], timber, "soft", "mill-crates", "wood")
	for p in [[15.2, 3.4], [16.2, 3.3]]:
		B.cyl([p[0], height(p[0], p[1]) - 0.05, p[1]], 0.45, 0.9, Real.mat("rough_linen", {"grey": true, "tint": "#d9c9a3", "scale": 1.0}), "fabric", 10, 0.35)
	var ms := Geo.plane(4.2, 0.9).mesh_instance(ArenaToyCity.sign_mat("BROOKHOLLOW MILL", "#3b2a1c", "#f5ecd7"), Vector3(mill.x1 - 1.0 - 0.0, 4.6, mill.z1 + 0.13), Basis())
	root.add_child(ms)
	B.attach(ms, "mill")

	# ---------------------------------------------------------------- CHAPEL + BELL TOWER
	var ch := CHAPEL
	var chapel_wall := {"wall": "#ece6da", "roof": "#6f7487", "ridge": "z", "door": ["n", -14.0], "furniture": false, "chimney": false}
	chapel_wall.merge(ch)
	_cottage(B, chapel_wall, "chapel", timber, 4.4, 2.4)
	# pews (soft cover)
	for r in 4:
		var pz := 10.6 + r * 1.6
		for px4 in [[-16.0, -14.6], [-13.4, -12.0]]:
			B.breakable_box([px4[0], 0, pz - 0.3], [px4[1], 0.75, pz + 0.3], timber, "soft", "pews", "wood", {"round": 0.04})
	B.breakable_box([-15.0, 0, 16.0], [-13.0, 1.0, 16.8], Real.mat("white_plaster_02", {"grey": true, "tint": "#f5ecd7", "scale": 1.0}), "soft", "altar", "wood", {"round": 0.04})
	lights.append(ArenaBedroom.omni(root, "#ffe2b0", 5, 9, 1.4, Vector3(-14.0, 3.2, 13.0)))
	var tw := TOWER
	var tstone := Real.mat("large_sandstone_blocks_01", {"scale": 2.5, "tint": "#d9d2c4", "chunk": "#b9ae98"})
	B.box([tw.x0, 0, tw.z0], [tw.x1, 8.0, tw.z1], tstone, "plastic")
	for cx2 in [tw.x0, tw.x1 - 0.6]:
		for cz2 in [tw.z0, tw.z1 - 0.6]:
			B.box([cx2, 8.0, cz2], [cx2 + 0.6, tw.top - 0.4, cz2 + 0.6], tstone, "plastic")
	B.box([tw.x0 - 0.15, tw.top - 0.4, tw.z0 - 0.15], [tw.x1 + 0.15, tw.top, tw.z1 + 0.15], tstone, "plastic")
	var tcx := (float(tw.x0) + float(tw.x1)) / 2.0
	var tcz := (float(tw.z0) + float(tw.z1)) / 2.0
	B.geo(Geo.cylinder(0.35, 0.85, 1.1, 18, 1, true), bronze, [tcx, 9.4, tcz])
	B.geo(Geo.sphere(0.14, 8, 6), bronze, [tcx, 8.75, tcz])
	B.box([tcx - 0.06, 9.9, tcz - 0.06], [tcx + 0.06, tw.top - 0.4, tcz + 0.06], iron, "")
	root.add_child(Geo.circle(0.7, 24).mesh_instance(Mats.plastic("#f5ecd7", {"rough": 0.4}), Vector3(tcx, 6.4, tw.z1 + 0.02), Basis(), false))
	for k in 2:
		var hl2 := 0.55 - k * 0.17
		var hb := Basis(Vector3.BACK, 0.6 + k * 2.0)
		root.add_child(Geo.box(0.06, hl2, 0.03).mesh_instance(iron, Vector3(tcx, 6.4, tw.z1 + 0.05) + hb * Vector3(0, hl2 / 2, 0), hb, false))

	# ---------------------------------------------------------------- COTTAGES
	for i in COTTAGES.size():
		_cottage(B, COTTAGES[i], "cottage%d" % i, timber)

	# ---------------------------------------------------------------- TOWN SQUARE
	var wellc := Vector3(-7.6, 0, 1.4)
	B.cyl([wellc.x, 0, wellc.z], 1.1, 0.9, stone, "plastic", 20)
	root.add_child(Geo.circle(0.85, 20).mesh_instance(water_mat(), Vector3(wellc.x, 0.6, wellc.z), Basis(Vector3.RIGHT, -PI / 2), false))
	for sx3 in [-0.95, 0.95]:
		B.box([wellc.x + sx3 - 0.08, 0.9, wellc.z - 0.08], [wellc.x + sx3 + 0.08, 2.6, wellc.z + 0.08], timber, "")
	B.obox([wellc.x, 2.75, wellc.z - 0.45], [2.4, 0.08, 1.1], E(0.5, 0, 0), tiles, "")
	B.obox([wellc.x, 2.75, wellc.z + 0.45], [2.4, 0.08, 1.1], E(-0.5, 0, 0), tiles, "")
	B.geo(Geo.cylinder(0.18, 0.15, 0.3, 10), wheel_m, [wellc.x + 0.3, 1.35, wellc.z])
	for p in [[-13.0, -2.8], [-2.6, -2.8], [-13.0, 5.8], [-2.6, 5.8]]:
		ArenaToyCity._lamp_post(B, [p[0], 0, p[1]], iron, lamp_glow)
	lights.append(ArenaBedroom.omni(root, "#ffcf7a", 4, 12, 1.5, Vector3(-7.6, 4.0, 1.4)))
	# market: crates, barrels and a hand cart (cover)
	for p in [[-11.6, 0.0], [-5.6, 5.2], [-11.0, 4.4], [-4.4, -1.6]]:
		B.breakable_box([p[0] - 0.6, 0, p[1] - 0.6], [p[0] + 0.6, 1.1, p[1] + 0.6], timber, "soft", "market", "wood")
	for p in [[-12.6, 2.2], [-12.4, -1.8]]:
		B.cyl([p[0], 0, p[1]], 0.5, 1.2, Mats.plastic("#7a5230", {"rough": 0.6}), "wood", 12, 0.45)
	var cart := Vector3(-9.6, 0, 5.0)
	B.breakable_box([cart.x - 1.2, 0.5, cart.z - 0.7], [cart.x + 1.2, 1.3, cart.z + 0.7], timber, "soft", "cart", "wood")
	for sx4 in [-1, 1]:
		B.geo(Geo.torus(0.48, 0.07, 6, 18), wheel_m, [cart.x, 0.5, cart.z + sx4 * 0.78])
	# a flag on a pole in the square's corner
	B.cyl([-13.2, 0, 0.6], 0.07, 6.0, iron, "metal", 8)
	B.geo(Geo.box(1.4, 0.9, 0.04), Mats.plastic("#2a9d8f", {"rough": 0.5}), [-12.45, 5.4, 0.6])

	# ---------------------------------------------------------------- TORS + BOULDERS
	for i in TORS.size():
		_tor(B, i, rock, moss)
	var loose := [
		[-20.0, -16.0, 1.4, 1.2], [-29.4, 2.0, 1.6, 1.3], [-22.4, 9.6, 1.2, 1.0], [-30.4, 14.4, 1.5, 1.2], [-21.6, -26.0, 1.4, 1.2],
		[21.6, -8.4, 1.5, 1.2], [30.4, -4.0, 1.4, 1.2], [21.0, 24.4, 1.3, 1.1], [30.0, 26.0, 1.6, 1.3], [24.0, -28.4, 1.2, 1.0],
		[-7.2, -17.0, 1.1, 0.9], [0.4, 9.6, 1.0, 0.9], [11.0, 16.8, 1.0, 0.9], [-6.0, -30.4, 1.2, 1.0], [9.2, 31.6, 1.2, 1.0],
	]
	for i in loose.size():
		var l: Array = loose[i]
		var lh := height(l[0], l[1])
		_boulder(B, moss if i % 3 == 0 else rock, l[0], l[1], lh + l[3], Vector3(l[2], (l[3] + 0.5) / 1.55, l[2] * 0.85), i * 1.3, 10.0 + i)

	# ---------------------------------------------------------------- DRY-STONE WALLS, HEDGES, HAY
	var wallm := Real.mat("rock_04", {"scale": 1.6, "tint": "#bdb6a8", "chunk": "#9a9386"})
	# (centred between nav grid lines: -32.4 + 1.6k)
	_stone_wall(B, Vector2(-18.0, -16.0), Vector2(-18.0, -3.6), wallm, "walls-w")
	_stone_wall(B, Vector2(-19.6, 4.0), Vector2(-19.6, 12.0), wallm, "walls-w")
	_stone_wall(B, Vector2(5.6, -14.8), Vector2(8.4, -14.8), wallm, "walls-e")
	_stone_wall(B, Vector2(8.0, 28.4), Vector2(15.2, 28.4), wallm, "walls-e")
	_stone_wall(B, Vector2(FIELD[0], -14.8), Vector2(FIELD[2], -14.8), wallm, "walls-field")
	_stone_wall(B, Vector2(18.8, FIELD[1]), Vector2(18.8, -14.8), wallm, "walls-field")
	var hedge := Mats.plastic("#3b6b35", {"rough": 0.8, "clearcoat": 0.0})
	for h in [[-8.4, 17.2, -3.6, 18.4], [0.6, 13.6, 1.8, 17.6], [-15.6, 31.2, -11.2, 32.4]]:
		B.breakable_box([h[0], 0, h[1]], [h[2], 1.1, h[3]], hedge, "soft", "hedges", "plastic", {"round": 0.3})
	var hay := Mats.plastic("#e0c068", {"rough": 0.9, "clearcoat": 0.0})
	for p in [[1.6, 12.0], [7.6, -9.6], [16.8, 30.4], [21.2, -4.4], [22.4, -12.0], [0.6, 25.6]]:
		var hh := height(p[0], p[1])
		B.breakable_box([p[0] - 0.7, hh - 0.1, p[1] - 0.55], [p[0] + 0.7, hh + 1.0, p[1] + 0.55], hay, "soft", "hay", "fabric", {"round": 0.15})

	# ---------------------------------------------------------------- TREES
	var trees := [
		[-30.0, -20.0, 1.2], [-28.0, -14.0, 1.0], [-31.4, -9.6, 1.1], [-22.0, -19.6, 1.0], [-31.0, 8.0, 1.2], [-31.2, 16.0, 1.0],
		[-20.0, 29.0, 1.1], [-30.0, 30.0, 1.3], [-28.0, -28.0, 1.2], [-20.4, -29.6, 1.0], [31.0, -24.0, 1.2], [21.0, -6.4, 0.9],
		[30.6, -6.0, 1.1], [31.0, 3.0, 1.2], [30.4, 20.4, 1.0], [22.4, 30.0, 1.1], [30.6, 30.6, 1.3], [-8.4, -31.0, 1.0],
		[5.6, -31.6, 1.1], [18.4, -31.0, 1.0], [-12.0, 32.0, 1.0], [10.4, 30.4, 0.9], [-26.0, -31.6, 1.0], [26.0, -31.2, 1.1],
	]
	for t in trees:
		_spruce(B, t[0], t[1], t[2], leaf if int(t[0]) % 2 == 0 else leaf2, trunk)
	for t in [[-5.0, 31.6], [15.0, 26.6], [-10.6, -16.8], [14.0, -16.4]]:
		ArenaToyCity._tree(B, [t[0], height(t[0], t[1]) - 0.05, t[1]], 0.8, leaf2)
		ArenaRome.phys_cyl(B, [t[0], height(t[0], t[1]), t[1]], 0.35, 2.4)

	# ---------------------------------------------------------------- finish
	batch.build(root)
	B.build_models(root)
	var splat: Image = (gt[1] as Texture2D).get_image() if DisplayServer.get_name() != "headless" else null
	if splat:
		Nature.grass(root, Rect2(-33.5, -33.5, 67, 67), 5200, 0.62, func(x: float, z: float) -> float:
			var c := splat.get_pixel(clampi(int((x + 34.0) * 256 / 68), 0, 255), clampi(int((z + 34.0) * 256 / 68), 0, 255))
			if c.b < 0.5: return NAN
			for d in BUILDINGS.values():
				if x > d.x0 - 0.5 and x < d.x1 + 0.5 and z > d.z0 - 0.5 and z < d.z1 + 0.5: return NAN
			return height(x, z))
	var fog := []
	for i in 23: fog.append(Vector3(stream_x(-33.0 + i * 3.0), water_y(-33.0 + i * 3.0) + 0.55, -33.0 + i * 3.0))
	Nature.mist(root, fog, 8.0)

	# ---------------------------------------------------------------- LIGHTING (a bright afternoon)
	var sun_dir := Vector3(0.45, -0.78, 0.38).normalized()
	var sun := Lighting.sun(root, "#fff1d6", 4.8, sun_dir, 60)
	var key := ArenaBedroom.omni(root, "#ffe9c8", 26, 95, 1.4, Vector3(-30, 50, -26))
	var fill := ArenaBedroom.omni(root, "#d6e6ff", 10, 70, 1.2, Vector3(28, 30, 26))

	# ---------------------------------------------------------------- GAMEPLAY DATA
	var zones := [
		{"name": "The Brook Inn", "min": [-14, -14], "max": [-4.4, -4.4], "ambience": "bed"},
		{"name": "The Mill", "min": [8.0, 4.0], "max": [17.6, 12.4], "ambience": "desk"},
		{"name": "The Chapel", "min": [-17.0, 7.8], "max": [-11.0, 21.2], "ambience": "closet"},
		{"name": "Town Square", "min": [-14, -4.4], "max": [-2, 7.8], "ambience": "brick"},
		{"name": "Old Bridge", "min": [-2, -3.6], "max": [12, 1.2], "ambience": "brook"},
		{"name": "West Tor", "min": [-31, -11], "max": [-21, -1], "ambience": "dino"},
		{"name": "East Tor", "min": [21, 7], "max": [31.5, 17], "ambience": "dino"},
		{"name": "North Tor", "min": [8, -33], "max": [16, -24], "ambience": "dino"},
		{"name": "South-West Tor", "min": [-29, 17], "max": [-19.5, 27], "ambience": "dino"},
		{"name": "West Hills", "min": [-34, -34], "max": [-18, 34], "ambience": "garage"},
		{"name": "East Hills", "min": [19, -34], "max": [34, 34], "ambience": "garage"},
		{"name": "The Valley", "min": [-34, -34], "max": [34, 34], "ambience": "brook"},
	]
	var P := func(kind: String, x: float, z: float) -> Array: return [kind, x, z, height(x, z) + 2.5]
	var pickup_probes := [
		P.call("health", -10.8, 4.8), P.call("health", 13.6, -4.4), P.call("health", -3.0, -17.0), P.call("health", -1.6, 20.0),
		P.call("health", 16.4, 15.6), P.call("health", -20.4, -12.0), P.call("health", 22.0, -4.0), P.call("health", 0.4, -30.0),
		P.call("health", 24.0, 22.0),
		["shield", TORS[0].c.x, TORS[0].c.y, tor_top(0) + 2.0], ["shield", TORS[1].c.x, TORS[1].c.y, tor_top(1) + 2.0],
		["shield", -7.6, -9.2, 9.0], ["shield", -14.4, 20.0, TOWER.top + 1.5],
		["turbo", stream_x(BRIDGE_Z), BRIDGE_Z, 4.0],
		["infinite", -14.0, 12.4, 2.5],
		["power", TORS[2].c.x, TORS[2].c.y, tor_top(2) + 2.0],
		["health", TORS[3].c.x, TORS[3].c.y, tor_top(3) + 2.0],
	]
	return {
		"root": root, "zones": zones, "pickup_probes": pickup_probes, "animated": animated, "sun": sun, "sun_dir": sun_dir,
		"point_lights": [key, fill] + lights, "loose_bricks": null,
		"bounds": AABB(Vector3(A.x0, -1, A.z0), Vector3(A.x1 - A.x0, 28, A.z1 - A.z0)),
	}
