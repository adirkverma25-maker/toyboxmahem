class_name ArenaRome
## Map 2: RESTORED REELS. A film studio's tabletop scale model of ancient Rome, restored for a sword-and-sandal
## epic: a temple on its podium over the forum, a Colosseum you can walk into, an aqueduct along the west edge,
## two tall insulae (apartment blocks), a basilica, the baths with their dome, a round temple in the gardens and
## a triumphal arch, with a chariot doing laps of the ring road. The studio (cameras, lights, film reels) is
## round the table. Jump pads take you up, ziplines link the high points. Replaced the backyard in 2.0.

const AREA := {"x0": -34.0, "x1": 34.0, "z0": -34.0, "z1": 34.0}

## Hollow buildings (ArenaToyCity._building: doors, a floor per storey, switchback stairs to a roof hatch).
## Stair lanes keep a nav sample column (x/z = -33.2 + 1.6k) inside each 1.8 m lane.
const BUILDINGS := {
	"insula_nw": {"x0": -25.0, "x1": -15.0, "z0": -25.0, "z1": -13.0, "roof": 13.0, "arcade": "e", "depth": 3.0, "wall": "#e2b878", "trim": "#f3e9d6", "win": "", "floor": "#a47a52",
		"stairs": {"axis": "z", "a": -24.4, "bdir": -1, "s": -21.4, "dir0": 1},
		"doors": [["e", -19.0, 3.0, 3.0], ["s", -21.5, 2.0, 2.8]]},
	"insula_sw": {"x0": -25.0, "x1": -16.0, "z0": 12.0, "z1": 24.0, "roof": 16.0, "arcade": "n", "depth": 3.0, "wall": "#cf8462", "trim": "#f3e9d6", "win": "", "floor": "#a47a52",
		"stairs": {"axis": "z", "a": -24.4, "bdir": -1, "s": 16.7, "dir0": 1},
		"doors": [["n", -18.6, 2.4, 2.8], ["e", 20.0, 2.0, 2.8]]},
	"basilica": {"x0": 14.0, "x1": 25.0, "z0": -8.0, "z1": 8.0, "roof": 10.0, "arcade": "w", "depth": 3.0, "wall": "#efe4cf", "trim": "#fbf7ee", "win": "", "floor": "#c9b38f",
		"stairs": {"axis": "z", "a": 24.2, "bdir": 1, "s": 0.8, "dir0": 1},
		"doors": [["w", 0.0, 3.0, 3.0], ["n", 19.5, 2.0, 2.8], ["s", 19.0, 2.0, 2.8]]},
	"baths": {"x0": 12.0, "x1": 24.0, "z0": -26.0, "z1": -15.0, "roof": 8.0, "arcade": "s", "depth": 3.0, "wall": "#d9a07a", "trim": "#f3e9d6", "win": "", "floor": "#b9a58a",
		"stairs": {"axis": "x", "a": -24.6, "bdir": -1, "s": 15.0, "dir0": 1},
		"doors": [["w", -22.0, 2.0, 2.8], ["s", 16.0, 2.2, 2.8], ["s", 21.0, 2.2, 2.8]]},
}

const COLOSSEUM := Vector3(17, 0, 19)
const TEMPLE_ROOF := 8.8  # eaves; the ridge is 11.2

## jump pads: feet on the pad -> landing spot (y snapped to what is below at load)
const PADS := [
	{"pos": Vector3(-7, 0, 4), "to": Vector3(-18, 13, -18.5)},  # forum -> north-west insula
	{"pos": Vector3(7.5, 0, -4), "to": Vector3(20, 10, -3)},  # forum -> basilica
	{"pos": Vector3(-27, 0, -2), "to": Vector3(-31.6, 9.4, -2)},  # gardens -> aqueduct
	{"pos": Vector3(17, 0, 19), "to": Vector3(20.5, 10, 3.5)},  # colosseum arena -> basilica
	{"pos": Vector3(9.5, 0, -21), "to": Vector3(14.0, 8, -18.5)},  # baths street -> baths roof
	{"pos": Vector3(-7.5, 0, 20.5), "to": Vector3(-20, 16, 19)},  # market -> south-west insula
	{"pos": Vector3(-9.5, 0, -16), "to": Vector3(-2.5, 10.5, -19)},  # beside the temple -> temple roof
]
## ziplines: feet positions at each end (rooftop ends a metre above the roof just inside the edge)
const ZIPS := [
	{"a": Vector3(-31.6, 10.4, -9), "b": Vector3(-23.8, 14.0, -14.2)},  # aqueduct <-> north-west insula
	{"a": Vector3(-31.6, 10.4, 7), "b": Vector3(-24.0, 17.2, 14.0)},  # aqueduct <-> south-west insula
	{"a": Vector3(-15.8, 14.0, -19), "b": Vector3(-4.6, 10.6, -19)},  # north-west insula <-> temple roof
	{"a": Vector3(4.6, 10.6, -21), "b": Vector3(12.8, 9.0, -21)},  # temple roof <-> baths
	{"a": Vector3(14.5, 9.0, -15.8), "b": Vector3(16.5, 11.0, -7.2)},  # baths <-> basilica
	{"a": Vector3(19.5, 11.0, 7.2), "b": Vector3(17, 0.6, 15.8)},  # basilica <-> colosseum arena
	{"a": Vector3(-16.5, 17.4, 17.5), "b": Vector3(-5.5, 0.6, 7.5)},  # south-west insula <-> forum
]

const HILL_SITES := [
	{"name": "the Forum", "pos": Vector3(0, 0, 0), "radius": 6.0, "height": 6.0},
	{"name": "the Temple steps", "pos": Vector3(0, 2.4, -16.2), "radius": 3.2, "height": 4.0},
	{"name": "the Basilica roof", "pos": Vector3(19.5, 10, 0), "radius": 4.0, "height": 4.0},
	{"name": "the Colosseum", "pos": Vector3(17, 0, 19), "radius": 4.4, "height": 5.0},
	{"name": "the Insula roof", "pos": Vector3(-20.5, 16, 18.5), "radius": 3.0, "height": 4.0},
	{"name": "the Round Temple", "pos": Vector3(-19.5, 1.0, 0), "radius": 3.2, "height": 4.5},
	{"name": "the Baths roof", "pos": Vector3(15.5, 8, -21), "radius": 3.0, "height": 4.0},
]
## sector order below; Gold = Insula (SW), Laurel = Temple (N), Purple = Colosseum (SE)
const HOMES := [0, 3, 5]


static func sectors() -> Array:
	return [
		Modes.sector(HILL_SITES[4], "I", "Insula"),
		Modes.sector(HILL_SITES[5], "V", "Round Temple"),
		Modes.sector(HILL_SITES[0], "F", "Forum"),
		Modes.sector(HILL_SITES[1], "T", "Temple"),
		Modes.sector(HILL_SITES[2], "B", "Basilica"),
		Modes.sector(HILL_SITES[3], "C", "Colosseum"),
	]


static func E(x: float, y: float, z: float) -> Basis:
	return U.euler(x, y, z)


## Where the lawns are (the same layout as board_texture): the ground height, or NAN.
static func lawn(x: float, z: float) -> float:
	if (x > -12.8 and x < -9.2) or (z > -10.9 and z < -7.7) or (x > 10.3 and x < 13.9 and z < 10.3) or (z > 9.7 and z < 13.9 and x > -12.8 and x < 13.9): return NAN
	for r in [[-9.5, -8.0, 10.6, 10.0], [-7.5, -27.5, 7.5, -10.6], [13.2, -8.8, 25.8, 8.8], [-9.5, 13.6, 7.0, 26.0], [-25.0, -1.0, -12.5, 1.0]]:
		if x > r[0] - 0.2 and x < r[2] + 0.2 and z > r[1] - 0.2 and z < r[3] + 0.2: return NAN
	if Vector2(x + 19.5, z).length() < 5.6 or Vector2(x - COLOSSEUM.x, z - COLOSSEUM.z).length() < 10.4: return NAN
	for b in BUILDINGS.values():
		if x > b.x0 - 1.2 and x < b.x1 + 1.2 and z > b.z0 - 1.2 and z < b.z1 + 1.2: return NAN
	return 0.0


# ------------------------------------------------------------------ ground
## The model's baseboard: painted colours (and the splat for Real.ground: red = cobbles, green = travertine
## paving, blue = grass, black = keep the paint).
static func board_texture(splat := false) -> Texture2D:
	var S := 1024.0
	return Tex.make("rome:board" + (":splat" if splat else ""), 1024, 1024, func(ci: CanvasItem):
		var k := S / 68.0
		var R := func(x0: float, z0: float, x1: float, z1: float, col: Color) -> void:
			ci.draw_rect(Rect2((x0 + 34) * k, (z0 + 34) * k, (x1 - x0) * k, (z1 - z0) * k), col)
		var P := func(x: float, z: float) -> Vector2: return Vector2((x + 34) * k, (z + 34) * k)
		var K := Color.BLACK
		var grass := Color.BLUE if splat else Color("#7fa457")
		var cob := Color.RED if splat else Color("#6d6a66")
		var pave := Color.GREEN if splat else Color("#ddd0b4")
		ci.draw_rect(Rect2(0, 0, S, S), grass)
		# ring road
		R.call(-31.2, -31.2, 31.2, 31.2, cob)
		R.call(-28.4, -28.4, 28.4, 28.4, grass)
		# streets: the cardo west of the forum, the decumanus under the temple, the east street, the south street
		R.call(-12.5, -28.4, -9.5, 28.4, cob)
		R.call(-28.4, -10.6, 28.4, -8.0, cob)
		R.call(10.6, -28.4, 13.6, 10.0, cob)
		R.call(-12.5, 10.0, 13.6, 13.6, cob)
		# kerb lines (paint) along the streets
		if splat:
			for e in [-12.5, -9.5, 10.6, 13.6]:
				R.call(e - 0.06, -28.4, e + 0.06, 28.4, K)
		# forum and temple precinct: travertine paving with a darker border
		R.call(-9.5, -8.0, 10.6, 10.0, pave)
		R.call(-7.5, -27.5, 7.5, -10.6, pave)
		R.call(14.0 - 0.8, -8.8, 25.8, 8.8, pave)
		var border := K if splat else Color("#bba57f")
		for r in [[-9.5, -8.0, 10.6, -7.7], [-9.5, 9.7, 10.6, 10.0], [-9.5, -8.0, -9.2, 10.0], [10.3, -8.0, 10.6, 10.0]]:
			R.call(r[0], r[1], r[2], r[3], border)
		# a compass rose in the middle of the forum (paint)
		ci.draw_arc(P.call(0, 1), 3.9 * k, 0, TAU, 64, border, 3)
		for i in 8:
			var a := float(i) / 8 * TAU
			ci.draw_line(P.call(0, 1), P.call(cos(a) * 3.9, 1 + sin(a) * 3.9), border, 2)
		# market square (paving) and the gardens' gravel walks round the round temple
		R.call(-9.5, 13.6, 7.0, 26.0, pave)
		ci.draw_circle(P.call(-19.5, 0), 5.4 * k, pave)
		R.call(-25.0, -1.0, -12.5, 1.0, pave)
		# colosseum apron
		ci.draw_circle(P.call(COLOSSEUM.x, COLOSSEUM.z), 10.2 * k, pave)
		# pavements round the buildings
		for b in BUILDINGS.values():
			R.call(b.x0 - 1.0, b.z0 - 1.0, b.x1 + 1.0, b.z1 + 1.0, pave)
		# flower beds in the gardens (paint)
		if not splat:
			var r := U.seeded(44)
			for i in 900:
				var px := -27.0 + r.next() * 14.0
				var pz := -12.0 + r.next() * 24.0
				if Vector2(px + 19.5, pz).length() > 5.6 and absf(pz) > 1.2:
					ci.draw_rect(Rect2((px + 34) * k, (pz + 34) * k, 3, 3), [Color("#5f8f3e"), Color("#97c06a"), Color("#d9534f"), Color("#f2c14e")][i % 4])
	, {"placeholder": Color.BLACK if splat else Color("#7fa457")})


## Painted sign (inscriptions, studio signs).
static func sign_mat(txt: String, bg: String, fg: String) -> StandardMaterial3D:
	return ArenaToyCity.sign_mat(txt, bg, fg)


# ------------------------------------------------------------------ pieces
## One segment of a ring (centre c, angles a0..a1 round +y from +x, radii r0..r1, heights y0..y1).
static func _ring_seg(B: Builder, c: Vector3, a0: float, a1: float, r0: float, r1: float, y0: float, y1: float, mat: Material, surf: String) -> void:
	var am := (a0 + a1) / 2
	var dir := Vector3(cos(am), 0, sin(am))
	var w := 2.0 * r1 * sin((a1 - a0) / 2) + 0.06
	var ctr := c + dir * (r0 + r1) / 2 + Vector3(0, (y0 + y1) / 2, 0)
	B.obox([ctr.x, ctr.y, ctr.z], [w, y1 - y0, r1 - r0], Basis(Vector3.UP, atan2(dir.x, dir.z)), mat, surf)


## A box standing at angle a on the ring (radial depth r0..r1, tangential width w).
static func _ring_post(B: Builder, c: Vector3, a: float, r0: float, r1: float, w: float, y0: float, y1: float, mat: Material, surf: String) -> void:
	var dir := Vector3(cos(a), 0, sin(a))
	var ctr := c + dir * (r0 + r1) / 2 + Vector3(0, (y0 + y1) / 2, 0)
	B.obox([ctr.x, ctr.y, ctr.z], [w, y1 - y0, r1 - r0], Basis(Vector3.UP, atan2(dir.x, dir.z)), mat, surf)


## A column with a base and a capital (visual + solid shaft).
static func _column(B: Builder, base: Array, h: float, r: float, mat: Material) -> void:
	B.cyl([base[0], base[1], base[2]], r * 1.3, 0.25, mat, "plastic", 16)
	B.cyl([base[0], base[1] + 0.25, base[2]], r, h - 0.55, mat, "plastic", 14, r * 0.86)
	B.box([base[0] - r * 1.35, base[1] + h - 0.3, base[2] - r * 1.35], [base[0] + r * 1.35, base[1] + h, base[2] + r * 1.35], mat, "plastic")


## Half-round arch filling the gap between two supports (visual slices under a solid band).
static func _arch(B: Builder, axis: String, p0: float, p1: float, c0: float, c1: float, spring: float, top: float, mat: Material) -> void:
	var span := p1 - p0
	var rad := span / 2
	var n := 7
	for i in n:
		var q0 := p0 + span * i / n
		var q1 := p0 + span * (i + 1) / n
		var xm := (q0 + q1) / 2 - (p0 + rad)
		var under := spring + sqrt(maxf(0.0, rad * rad - xm * xm))
		if under >= top - 0.02:
			continue
		if axis == "x":
			B.box([q0, under, c0], [q1, top, c1], mat, "")
		else:
			B.box([c0, under, q0], [c1, top, q1], mat, "")


static func _statue(B: Builder, base: Array, yaw: float, stone: Material, marble: Material) -> void:
	var x: float = base[0]
	var z: float = base[2]
	B.box([x - 0.7, 0, z - 0.7], [x + 0.7, 1.5, z + 0.7], stone, "plastic")
	B.box([x - 0.8, 1.5, z - 0.8], [x + 0.8, 1.65, z + 0.8], marble, "plastic")
	var rot := Basis(Vector3.UP, yaw)
	B.geo(Geo.capsule(0.32, 0.9, 4, 10), marble, [x, 2.45, z])
	B.geo(Geo.sphere(0.27, 12, 10), marble, [x, 3.35, z])
	B.obox([x + (rot * Vector3(0.42, 0, 0)).x, 2.9, z + (rot * Vector3(0.42, 0, 0)).z], [0.16, 0.9, 0.16], rot * Basis(Vector3.BACK, 2.6), marble, "")
	B.obox([x + (rot * Vector3(-0.3, 0, 0.18)).x, 2.0, z + (rot * Vector3(-0.3, 0, 0.18)).z], [0.6, 1.3, 0.12], rot * Basis(Vector3.RIGHT, 0.15), marble, "")
	phys_cyl(B, [x, 1.65, z], 0.38, 2.0)


static func phys_cyl(B: Builder, base: Array, r: float, h: float) -> void:
	B.phys.cylinder(Vector3(base[0], base[1] + h / 2, base[2]), h / 2, r, "plastic")


static func _cypress(B: Builder, base: Array, s: float, _leaf: Material, _trunk: Material) -> void:
	B.model("tree/cypress", Vector3(base[0], base[1], base[2]), base[0] * 1.3 + base[2] * 0.7, s)
	phys_cyl(B, [base[0], base[1] + 0.8 * s, base[2]], 0.5 * s, 3.4 * s)


static func _pine(B: Builder, base: Array, s: float, _leaf: Material, trunk: Material) -> void:
	# umbrella pine: tall bare trunk, a flat wide crown
	B.cyl(base, 0.24 * s, 5.2 * s, trunk, "wood", 10, 0.15 * s)
	B.model("tree/pine", Vector3(base[0], base[1], base[2]), base[0] + base[2] * 2.1, s)


## Gently sloping terracotta eaves round a flat roof (visual).
static func _eaves(B: Builder, d: Dictionary, tiles: Material) -> void:
	var R: float = d.roof
	var o := 0.9
	var drop := 0.45
	var tilt := atan2(drop, o)
	var x0: float = d.x0
	var x1: float = d.x1
	var z0: float = d.z0
	var z1: float = d.z1
	B.obox([(x0 + x1) / 2, R - drop / 2, z0 - o / 2], [x1 - x0 + 2 * o, 0.12, o * 1.1], E(tilt, 0, 0), tiles, "")
	B.obox([(x0 + x1) / 2, R - drop / 2, z1 + o / 2], [x1 - x0 + 2 * o, 0.12, o * 1.1], E(-tilt, 0, 0), tiles, "")
	B.obox([x0 - o / 2, R - drop / 2, (z0 + z1) / 2], [o * 1.1, 0.12, z1 - z0], E(0, 0, -tilt), tiles, "")
	B.obox([x1 + o / 2, R - drop / 2, (z0 + z1) / 2], [o * 1.1, 0.12, z1 - z0], E(0, 0, tilt), tiles, "")


# ------------------------------------------------------------------ build
static func build(root: Node3D, phys: Phys) -> Dictionary:
	var A := AREA
	var M := Mats.env()
	var batch := Batcher.new()
	var B := Builder.new(batch, phys)
	var animated := []
	var marble := Real.mat("marble_01", {"scale": 3.0, "chunk": "#e9dcc2"})
	var white := Real.mat("marble_01", {"scale": 2.0, "tint": "#fffaf0", "chunk": "#f3ecdd"})
	var stone := Real.mat("large_sandstone_blocks_01", {"scale": 3.5, "chunk": "#b9ae98"})
	var tiles := Real.mat("clay_roof_tiles_02", {"scale": 2.5, "chunk": "#c0623b"})
	var sand := Real.mat("coast_sand_01", {"scale": 3.0})
	var bronze := Mats.metal("#9c6b30", 0.4)
	var wood: StandardMaterial3D = M.desk
	var timber: StandardMaterial3D = M.block_wood
	var leaf := Mats.plastic("#3e6b34", {"rough": 0.7, "clearcoat": 0.05})
	leaf.set_meta("flat", true)
	var leaf2 := Mats.plastic("#2f5a2c", {"rough": 0.7, "clearcoat": 0.05})
	leaf2.set_meta("flat", true)
	var trunk := Mats.plastic("#6b4a2f", {"rough": 0.8, "clearcoat": 0.0})
	var fire_glow := Mats.glow("#ffb347", 3.0)
	var water := Nature.water({"deep": "#1b4a52", "sky": "#b9a890", "caustic": 0.5, "clear": 0.52, "chop": 0.26})

	# ---------------------------------------------------------------- THE TABLE + STUDIO
	B.box([-37, -1.5, -37], [37, 0, 37], wood, "wood", {"visual": false})
	var board := Real.ground(board_texture(), board_texture(true), [
		{"id": "cobblestone_floor_01", "scale": 3.0}, {"id": "marble_01", "scale": 4.0}, {"id": "leafy_grass", "scale": 4.0, "tint": "#b4c488"},
	], Rect2(-34, -34, 68, 68))
	root.add_child(Real.ground_mesh(Rect2(-34, -34, 68, 68), 0.005, board))
	B.box([-37, -1.5, -37], [37, -0.02, 37], wood, "")
	for e in [[[-34.6, 0, -34.6], [34.6, 0.5, -34.0]], [[-34.6, 0, 34.0], [34.6, 0.5, 34.6]], [[-34.6, 0, -34.0], [-34.0, 0.5, 34.0]], [[34.0, 0, -34.0], [34.6, 0.5, 34.0]]]:
		B.box(e[0], e[1], M.bed_wood, "wood", {"round": 0.12})
	phys.box(Vector3(0, 20, A.z0 - 0.5), Vector3(36, 21, 0.5), "wood")
	phys.box(Vector3(0, 20, A.z1 + 0.5), Vector3(36, 21, 0.5), "wood")
	phys.box(Vector3(A.x0 - 0.5, 20, 0), Vector3(0.5, 21, 36), "wood")
	phys.box(Vector3(A.x1 + 0.5, 20, 0), Vector3(0.5, 21, 36), "wood")
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			B.box([sx * 33 - 2.5, -46, sz * 33 - 2.5], [sx * 33 + 2.5, -1.5, sz * 33 + 2.5], wood, "", {"cast": false})
	# the studio: dark walls, a wooden floor, film reels on a shelf, a camera on a tripod, lights on stands
	B.box([-160, -47, -160], [160, -46, 160], Real.mat("wood_floor", {"scale": 14.0, "tint": "#b49c86"}), "", {"cast": false})
	var studio_wall := Real.mat("painted_plaster_wall", {"grey": true, "tint": "#5a5550", "scale": 12.0})
	B.box([-160, -46, -121], [160, 90, -120], studio_wall, "", {"cast": false})
	B.box([-160, -46, 120], [160, 90, 121], studio_wall, "", {"cast": false})
	B.box([-121, -46, -120], [-120, 90, 120], studio_wall, "", {"cast": false})
	B.box([120, -46, -120], [121, 90, 120], studio_wall, "", {"cast": false})
	root.add_child(Geo.plane(42, 7).mesh_instance(sign_mat("RESTORED REELS - STAGE 2", "#1d1d1f", "#f2c14e"), Vector3(0, 48, -119.4), Basis()))
	# film reels on the west shelf
	var reel_m := Mats.metal("#c9ccd1", 0.3)
	var film_m := Mats.std("#2a2522", 0.6)
	B.box([-120, 22, -44], [-106, 23.5, 44], wood, "", {"cast": false})
	for i in 9:
		var z := -38.0 + i * 9.5
		for j in (i % 3) + 1:
			B.geo(Geo.cylinder(3.8, 3.8, 0.7, 28), reel_m, [-113, 23.9 + j * 0.8, z], Basis(), null, false)
			B.geo(Geo.cylinder(2.9, 2.9, 0.72, 28), film_m, [-113, 23.9 + j * 0.8, z], Basis(), null, false)
	# clapperboard leaning on the shelf
	var clap := Tex.make("rome:clap", 256, 192, func(ci: CanvasItem):
		ci.draw_rect(Rect2(0, 0, 256, 192), Color("#1d1d1f"))
		for i in 8:
			ci.draw_rect(Rect2(i * 32, 0, 16, 36), Color("#f5f5f5"))
		Tex.text(ci, Tex.FONT_TITLE, "RESTORED REELS", 128, 92, 26, Color("#f5f5f5"))
		Tex.text(ci, Tex.FONT_TITLE, "SCENE 12   TAKE 3", 128, 150, 22, Color("#f2c14e"))
	, {"placeholder": Color("#1d1d1f")})
	B.geo(Geo.box(14, 10.5, 0.5), Mats.textured(clap, 0.5), [-110, 29, 30], E(0, PI / 2, -0.15), null, false)
	# the camera on its tripod at the south-east corner, looking at the model; its reels turn
	var cam_m := Mats.metal("#2b2d33", 0.35)
	var cam := Node3D.new()
	cam.position = Vector3(52, 12, 52)
	cam.rotation = Vector3(-0.35, PI / 4, 0)
	root.add_child(cam)
	cam.add_child(Geo.rounded_box(7, 7, 12, 2, 0.4).mesh_instance(cam_m))
	cam.add_child(Geo.cylinder(2.4, 2.8, 5, 24).mesh_instance(Mats.metal("#15161a", 0.2), Vector3(0, 0, -8), Basis(Vector3.RIGHT, PI / 2)))
	cam.add_child(Geo.circle(2.2, 24).mesh_instance(Mats.glow("#3a4f7a", 0.6), Vector3(0, 0, -10.55), Basis(Vector3.UP, PI), false))
	var reels := []
	for zr in [-2.5, 3.0]:
		var reel := Geo.cylinder(4.2, 4.2, 1.0, 28).mesh_instance(reel_m, Vector3(0, 7.5, zr), Basis(Vector3.BACK, PI / 2))
		cam.add_child(reel)
		reels.append(reel)
	animated.append(func(dt: float, _t: float) -> void:
		for rl in reels:
			(rl as Node3D).rotate_object_local(Vector3.UP, dt * 0.8))
	for i in 3:
		var a := PI / 4 + (i - 1) * 2.1
		B.obox([52 + cos(a) * 7, -18, 52 + sin(a) * 7], [0.8, 58, 0.8], Basis(Vector3(-sin(a), 0, cos(a)), 0.25 if i != 1 else -0.25), cam_m, "")
	# studio lights on stands (the key light the scene is lit by)
	var lamp_head := Mats.metal("#1d1d1f", 0.4)
	for p in [Vector3(-55, 0, -55), Vector3(58, 0, -45), Vector3(-50, 0, 58)]:
		B.cyl([p.x, -46, p.z], 0.6, 70, lamp_head, "", 8)
		var to_c: Vector3 = (-p).normalized()
		B.geo(Geo.cylinder(5, 3.5, 6, 20), lamp_head, [p.x, 26, p.z], Traversal._y_to(Vector3(to_c.x, -0.6, to_c.z).normalized()), null, false)
		B.geo(Geo.circle(4.6, 20), Mats.glow("#fff1d0", 5), [p.x + to_c.x * 3.1, 26 - 1.9, p.z + to_c.z * 3.1], Traversal._y_to(Vector3(to_c.x, -0.6, to_c.z).normalized()) * Basis(Vector3.RIGHT, -PI / 2), null, false)

	# ---------------------------------------------------------------- AQUEDUCT (west edge)
	var ax0 := -32.6
	var ax1 := -30.6
	for i in 15:
		var zc := -30.8 + 4.4 * i
		B.box([ax0, 0, zc - 0.6], [ax1, 6.0, zc + 0.6], stone, "plastic")
		B.box([ax0 - 0.12, 5.8, zc - 0.72], [ax1 + 0.12, 6.05, zc + 0.72], marble, "")
		if i < 14:
			_arch(B, "z", zc + 0.6, zc + 3.8, ax0, ax1, 6.0, 7.6, stone)
	B.box([ax0, 7.6, -31.4], [ax1, 9.0, 31.4], stone, "plastic")
	B.box([ax0 - 0.2, 9.0, -31.6], [ax1 + 0.2, 9.4, 31.6], marble, "plastic")
	B.box([ax0 - 0.2, 9.4, -31.6], [ax0 + 0.1, 10.3, 31.6], stone, "plastic")
	B.box([ax1 - 0.1, 9.4, -31.6], [ax1 + 0.2, 10.3, 31.6], stone, "plastic")
	var channel := Geo.box(1.0, 0.04, 63).mesh_instance(water, Vector3((ax0 + ax1) / 2, 9.43, 0), Basis(), false)
	root.add_child(channel)
	# water tower at the north end
	B.box([-33.4, 0, -33.8], [-29.8, 11.2, -31.6], stone, "plastic")
	B.box([-33.6, 11.2, -34.0], [-29.6, 11.6, -31.4], marble, "plastic")

	# ---------------------------------------------------------------- TEMPLE (north, over the forum)
	B.box([-6, 0, -26], [6, 2.4, -14], marble, "plastic")
	B.box([-6.2, 0, -26.2], [6.2, 0.35, -13.8], stone, "plastic")
	B.wedge([0, 0, -10.4], PI, 3.6, 2.4, 9.0, marble, "plastic")
	for k in 8:
		var zf := -10.4 - k * 0.45
		B.box([-4.5, 0, zf - 0.45], [4.5, (k + 1) * 0.3, zf], white, "")
	# the cella: breakable marble walls with a big door
	var cg := "temple"
	ArenaToyCity._wall(B, "x", -4.4, 4.4, -18.4, -18.0, 2.4, 8.1, [[0.0, 2.4, 4.0]], marble, white, cg)
	ArenaToyCity._wall(B, "x", -4.4, 4.4, -24.9, -24.5, 2.4, 8.1, [], marble, white, cg)
	ArenaToyCity._wall(B, "z", -24.5, -18.4, -4.4, -4.0, 2.4, 8.1, [], marble, white, cg)
	ArenaToyCity._wall(B, "z", -24.5, -18.4, 4.0, 4.4, 2.4, 8.1, [], marble, white, cg)
	B.box([-4.0, 7.7, -24.5], [4.0, 8.1, -18.4], marble, "plastic")
	B.box([-1.0, 2.4, -24.0], [1.0, 3.4, -23.0], stone, "plastic")  # altar
	B.geo(Geo.sphere(0.35, 10, 8), fire_glow, [0, 3.6, -23.5])
	# colonnade: six across the front, the sides and the back
	var cols := []
	for x in [-5.2, -3.12, -1.04, 1.04, 3.12, 5.2]:
		cols.append([x, -14.6])
	for z in [-16.8, -19.0, -21.2, -23.4, -25.4]:
		cols.append([-5.3, z])
		cols.append([5.3, z])
	for x in [-3.12, -1.04, 1.04, 3.12]:
		cols.append([x, -25.4])
	for c in cols:
		_column(B, [c[0], 2.4, c[1]], 5.7, 0.4, white)
	# entablature ring, frieze and the roof
	for e in [[[-6.0, 8.1, -14.9], [6.0, 8.8, -14.0]], [[-6.0, 8.1, -26.0], [6.0, 8.8, -25.0]], [[-6.0, 8.1, -25.0], [-5.0, 8.8, -14.9]], [[5.0, 8.1, -25.0], [6.0, 8.8, -14.9]]]:
		B.box(e[0], e[1], white, "plastic")
	root.add_child(Geo.plane(7.5, 0.55).mesh_instance(sign_mat("S . P . Q . R", "#efe6d4", "#7a5c2e"), Vector3(0, 8.45, -13.98), Basis()))
	B.slab([-6.4, TEMPLE_ROOF, -20], [0, 11.2, -20], 12.8, 0.35, tiles, "plastic")
	B.slab([6.4, TEMPLE_ROOF, -20], [0, 11.2, -20], 12.8, 0.35, tiles, "plastic")
	B.box([-0.35, 11.0, -26.4], [0.35, 11.45, -13.6], marble, "")
	for zp in [-14.0, -26.35]:
		var tri := PackedVector2Array([Vector2(-6.0, TEMPLE_ROOF), Vector2(6.0, TEMPLE_ROOF), Vector2(0, 11.05)])
		B.geo(Geo.extrude(tri, 0.35), white, [0, 0, zp])
		var pts := []
		for p in tri:
			pts.append(Vector3(p.x, p.y, zp))
			pts.append(Vector3(p.x, p.y, zp + 0.35))
		phys.convex(pts, "plastic")
	B.geo(Geo.circle(1.0, 20), Mats.plastic("#c99a3c", {"rough": 0.35, "metal": 0.6}), [0, 9.75, -13.62])
	# braziers at the foot of the steps
	for x in [-5.6, 5.6]:
		B.cyl([x, 0, -9.6], 0.25, 1.2, bronze, "metal", 10)
		B.geo(Geo.cylinder(0.55, 0.3, 0.4, 14), bronze, [x, 1.4, -9.6])
		B.geo(Geo.sphere(0.32, 10, 8), fire_glow, [x, 1.65, -9.6])

	# ---------------------------------------------------------------- FORUM (centre)
	B.cyl([0, 0, 1], 3.1, 0.75, marble, "plastic", 32)
	root.add_child(Geo.circle(2.8, 32).mesh_instance(water, Vector3(0, 0.77, 1), Basis(Vector3.RIGHT, -PI / 2), false))
	B.cyl([0, 0.75, 1], 0.4, 1.9, white, "plastic", 16)
	B.geo(Geo.cylinder(1.2, 0.5, 0.4, 24), white, [0, 2.85, 1])
	B.geo(Geo.sphere(0.35, 12, 10), Mats.plastic("#c99a3c", {"rough": 0.35, "metal": 0.6}), [0, 3.4, 1])
	# the rostra (speakers' platform) with a ramp up the back
	B.box([-8.5, 0, -6.2], [-3.5, 1.6, -4.2], marble, "plastic")
	B.wedge([-6, 0, -8.2], 0, 2.0, 1.6, 3.0, stone, "plastic")
	for x in [-8.2, -3.8]:
		B.geo(Geo.cone(0.4, 1.1, 10), bronze, [x, 1.0, -4.0], E(PI / 2, 0, 0))
	# victory column with a spiral frieze
	B.box([4.8, 0, 2.8], [7.2, 2.0, 5.2], marble, "plastic")
	B.cyl([6, 2.0, 4], 0.8, 10.0, white, "plastic", 20, 0.72)
	var helix := []
	for i in 161:
		var t := float(i) / 160
		var a := t * TAU * 8
		helix.append(Vector3(6 + cos(a) * 0.82, 2.2 + t * 9.6, 4 + sin(a) * 0.82))
	B.geo(Geo.tube(helix, 320, 0.07, 5), marble, [0, 0, 0])
	B.box([5.0, 12.0, 3.0], [7.0, 12.4, 5.0], white, "plastic")
	B.geo(Geo.capsule(0.35, 0.8, 4, 10), bronze, [6, 13.1, 4])
	B.geo(Geo.sphere(0.28, 10, 8), bronze, [6, 13.9, 4])
	for s in [[-8.4, -7.0, 0.6], [9.4, -6.8, -0.6], [-8.4, 8.8, 2.4], [9.4, 8.8, -2.4]]:
		_statue(B, [s[0], 0, s[1]], s[2], stone, white)
	# marble blocks (cover)
	for b in [[-3.6, 6.0], [3.4, -5.6], [-6.6, 2.0], [7.6, 0.6], [2.2, 7.6]]:
		B.breakable_box([b[0] - 0.9, 0, b[1] - 0.5], [b[0] + 0.9, 1.05, b[1] + 0.5], marble, "hard", "forum", "plastic", {"round": 0.05})

	# ---------------------------------------------------------------- BUILDINGS (insulae, basilica, baths)
	var lights := []
	for key in BUILDINGS:
		var d: Dictionary = BUILDINGS[key].duplicate(true)
		d.mats = {
			"wall": Real.mat("plastered_wall", {"grey": true, "tint": d.wall, "scale": 3.0, "vc": true, "chunk": d.wall}),
			"trim": Real.mat("white_plaster_02", {"grey": true, "tint": d.trim, "scale": 2.0, "rough": 0.75, "vc": true}),
			"roof": tiles,
			"stair": timber, "tread": M.bed_wood,
		}
		ArenaToyCity._building(B, root, d, key, lights)
		B.begin(key, d.roof)
		_eaves(B, d, tiles)
		B.end()
	# insula balconies and window shutters (south-west insula, street side)
	var isw: Dictionary = BUILDINGS.insula_sw
	for y in [6.4, 9.6, 12.8]:
		B.begin("insula_sw", y)
		B.box([isw.x0 + 2.0, y - 0.18, isw.z1], [isw.x1 - 2.0, y, isw.z1 + 1.2], timber, "wood")
		B.box([isw.x0 + 2.0, y, isw.z1 + 1.1], [isw.x1 - 2.0, y + 0.85, isw.z1 + 1.2], timber, "")
		B.end()
	# shop counters in the insulae arcades (tabernae)
	for c in [[-17.6, -22.5], [-17.6, -16.0]]:
		B.breakable_box([c[0] - 0.4, 0, c[1] - 1.2], [c[0] + 0.4, 1.0, c[1] + 1.2], timber, "soft", "tabernae", "wood", {"round": 0.05})
	# basilica: marble columns along its arcade and a sign
	var bb: Dictionary = BUILDINGS.basilica
	var bs := Geo.plane(8, 1.2).mesh_instance(sign_mat("BASILICA", "#efe4cf", "#7a5c2e"), Vector3(bb.x0 - 0.13, 4.6, 0), Basis(Vector3.UP, -PI / 2))
	root.add_child(bs)
	B.attach(bs, "basilica")
	# baths: a dome on the roof (solid drum + dome you can stand on)
	var bt: Dictionary = BUILDINGS.baths
	var dc := Vector3(20.0, bt.roof, -18.2)
	B.begin("baths", bt.roof)
	B.cyl([dc.x, dc.y, dc.z], 2.2, 1.2, Real.mat("plastered_wall", {"grey": true, "tint": bt.wall, "scale": 3.0, "vc": true}), "plastic", 24)
	B.geo(Geo.sphere(2.2, 24, 12, 0, TAU, 0, PI / 2), Real.mat("metal_plate", {"grey": true, "tint": "#8fb3a3", "metal": 0.7, "rough": 0.5, "scale": 2.0}), [dc.x, dc.y + 1.2, dc.z])
	var dome_pts := []
	for i in 12:
		var a := float(i) / 12 * TAU
		for ring in [[2.2, 0.0], [1.9, 1.1], [1.1, 1.9]]:
			dome_pts.append(Vector3(dc.x + cos(a) * ring[0], dc.y + 1.2 + ring[1], dc.z + sin(a) * ring[0]))
	dome_pts.append(Vector3(dc.x, dc.y + 3.4, dc.z))
	phys.convex(dome_pts, "metal")
	B.end()
	var ts := Geo.plane(6, 1.1).mesh_instance(sign_mat("THERMAE", "#d9a07a", "#fff3e0"), Vector3((bt.x0 + bt.x1) / 2.0 + 2.0, 4.6, bt.z1 + 0.13), Basis())
	root.add_child(ts)
	B.attach(ts, "baths")

	# ---------------------------------------------------------------- COLOSSEUM (south-east)
	var cc := COLOSSEUM
	var N := 24
	var da := TAU / N
	var gates := [0, 1, 6, 7, 12, 13, 18, 19]
	for i in N:
		var a0 := (i - 0.5) * da
		var a1 := a0 + da
		var gate := gates.has(i)
		var second := gate and gates.has(i - 1)
		if not gate:
			_ring_seg(B, cc, a0, a1, 4.8, 6.0, 0, 1.1, stone, "plastic")
			_ring_seg(B, cc, a0, a1, 6.0, 7.0, 0, 2.2, stone, "plastic")
			_ring_seg(B, cc, a0, a1, 7.0, 7.6, 0, 3.3, stone, "plastic")
			# marble seat edges
			_ring_seg(B, cc, a0, a1, 5.85, 6.05, 1.1, 1.18, marble, "")
			_ring_seg(B, cc, a0, a1, 6.85, 7.05, 2.2, 2.28, marble, "")
		else:
			_ring_seg(B, cc, a0, a1, 4.8, 7.6, 2.6, 3.3, stone, "plastic")
		_ring_seg(B, cc, a0, a1, 7.6, 8.6, 2.6, 3.3, stone, "plastic")
		if not second:
			_ring_post(B, cc, a0, 7.6, 8.6, 0.7, 0, 2.6, stone, "plastic")
		# upper storey: piers, sills and a band with arched windows between
		_ring_post(B, cc, a0, 8.2, 8.6, 0.7, 3.3, 6.6, stone, "plastic")
		_ring_seg(B, cc, a0, a1, 8.2, 8.6, 3.3, 4.2, stone, "plastic")
		_ring_seg(B, cc, a0, a1, 8.2, 8.6, 5.7, 6.6, stone, "plastic")
		_ring_seg(B, cc, a0, a1, 8.15, 8.7, 6.6, 6.85, marble, "")
	var arena := Geo.circle(4.85, 40).mesh_instance(sand, Vector3(cc.x, 0.02, cc.z), Basis(Vector3.RIGHT, -PI / 2), false)
	arena.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(arena)
	# timber barricades in the arena (cover that breaks)
	for p in [[-2.9, 0.8], [2.9, 1.0], [0.0, 3.4]]:
		var bx: float = cc.x + p[0]
		var bz: float = cc.z + p[1]
		B.breakable_box([bx - 1.1, 0, bz - 0.25], [bx + 1.1, 1.2, bz + 0.25], timber, "soft", "arena", "wood")

	# ---------------------------------------------------------------- ROUND TEMPLE + GARDENS (west)
	var tc := Vector3(-19.5, 0, 0)
	B.cyl([tc.x, 0, tc.z], 4.1, 0.5, stone, "plastic", 32)
	B.cyl([tc.x, 0.5, tc.z], 3.6, 0.5, marble, "plastic", 32)
	for i in 12:
		var a := float(i) / 12 * TAU + 0.13
		_column(B, [tc.x + cos(a) * 3.1, 1.0, tc.z + sin(a) * 3.1], 4.2, 0.28, white)
	B.cyl([tc.x, 5.2, tc.z], 3.55, 0.5, white, "plastic", 32)
	B.geo(Geo.cone(3.9, 1.8, 32), tiles, [tc.x, 5.7 + 0.9, tc.z])
	var cone_pts := []
	for i in 16:
		var a := float(i) / 16 * TAU
		cone_pts.append(Vector3(tc.x + cos(a) * 3.9, 5.7, tc.z + sin(a) * 3.9))
	cone_pts.append(Vector3(tc.x, 7.5, tc.z))
	phys.convex(cone_pts, "plastic")
	B.cyl([tc.x, 1.0, tc.z], 0.6, 0.8, stone, "plastic", 16)
	B.geo(Geo.sphere(0.4, 10, 8), fire_glow, [tc.x, 2.0, tc.z])
	lights.append(ArenaBedroom.omni(root, "#ffb347", 4, 9, 1.6, Vector3(tc.x, 2.6, tc.z)))
	for p in [[-25.5, -8.5], [-14, -9], [-25.8, 8.6], [-13.8, 8.0]]:
		_pine(B, [p[0], 0, p[1]], 0.85, leaf, trunk)
	var hedge := Real.mat("leafy_grass", {"scale": 1.5, "tint": "#8fa868", "normal": 1.6, "chunk": "#4a6b35"})
	for h in [[-26.0, -6.0, -24.5, -2.0], [-26.0, 2.0, -24.5, 6.0], [-15.0, -6.0, -13.6, -2.0], [-15.0, 2.0, -13.6, 6.0]]:
		B.breakable_box([h[0], 0, h[1]], [h[2], 1.1, h[3]], hedge, "soft", "hedges", "plastic", {"round": 0.3})
	# cypresses along the table edges
	for i in 9:
		_cypress(B, [-24 + i * 6.0, 0, -32.6], 1.0, leaf2, trunk)
	for i in 6:
		_cypress(B, [32.6, 0, -24 + i * 6.0], 1.0, leaf2, trunk)
	for i in 4:
		_cypress(B, [-24 + i * 5.5, 0, 32.6], 1.0, leaf2, trunk)

	# ---------------------------------------------------------------- TRIUMPHAL ARCH + MARKET (south)
	B.box([-4.2, 0, 11.0], [-1.8, 5.2, 13.4], marble, "plastic")
	B.box([1.8, 0, 11.0], [4.2, 5.2, 13.4], marble, "plastic")
	B.box([-4.2, 5.2, 11.0], [4.2, 7.4, 13.4], white, "plastic")
	_arch(B, "x", -1.8, 1.8, 11.1, 13.3, 3.4, 5.2, marble)
	for zf in [10.98, 13.42]:
		var rot := Basis() if zf > 12 else Basis(Vector3.UP, PI)
		root.add_child(Geo.plane(7.6, 1.2).mesh_instance(sign_mat("RESTORED REELS", "#efe6d4", "#7a5c2e"), Vector3(0, 6.3, zf + (0.01 if zf > 12 else -0.01)), rot))
	for x in [-3.6, -2.4, 2.4, 3.6]:
		for zf2 in [10.8, 13.6]:
			B.cyl([x, 0, zf2], 0.22, 5.2, white, "", 10)
	var stall := func(cx: float, cz: float, col: String) -> void:
		B.breakable_box([cx - 2.0, 0, cz - 0.9], [cx + 2.0, 1.1, cz + 0.9], timber, "soft", "market", "wood", {"round": 0.06})
		for sx in [-1.8, 1.8]:
			B.box([cx + sx - 0.08, 1.1, cz + 0.65], [cx + sx + 0.08, 3.0, cz + 0.81], timber, "")
		B.obox([cx, 3.1, cz + 0.2], [4.4, 0.08, 2.4], E(0.2, 0, 0), Real.mat("rough_linen", {"grey": true, "tint": col, "scale": 1.5}), "")
		for i in 4:
			B.geo(Geo.sphere(0.28, 10, 8).scale(1, 1.4, 1), Mats.plastic("#b5562f", {"rough": 0.6, "clearcoat": 0.0}), [cx - 1.2 + i * 0.8, 1.45, cz])
	stall.call(-6.0, 17.0, "#b03a2e")
	stall.call(3.0, 17.0, "#d9a441")
	stall.call(-6.0, 23.0, "#3d6b8f")
	stall.call(3.0, 23.0, "#6b8e4e")
	# amphora stacks and crates (cover)
	for p in [[-1.4, 20.0], [-11.0, 24.5], [8.6, 14.8]]:
		B.breakable_box([p[0] - 0.8, 0, p[1] - 0.8], [p[0] + 0.8, 1.6, p[1] + 0.8], timber, "soft", "crates", "wood")
	for p in [[-0.4, 22.4], [-9.2, 15.2], [5.6, 25.0]]:
		B.cyl([p[0], 0, p[1]], 0.45, 1.3, Mats.plastic("#b5562f", {"rough": 0.6, "clearcoat": 0.0}), "plastic", 12, 0.2)

	# ---------------------------------------------------------------- finish
	batch.build(root)
	B.build_models(root)
	Nature.grass(root, Rect2(-28.2, -28.2, 56.4, 56.4), 5200, 0.55, lawn, Color(0.62, 0.76, 0.34))
	Nature.beam(root, Vector3(-30, 52, -30), Vector3(-4, 0, 0), 17.0)

	# ---------------------------------------------------------------- LIGHTING (studio key light + fill)
	var sun_dir := Vector3(0.4, -0.82, 0.42).normalized()
	var sun := Lighting.sun(root, "#fff0d8", 4.6, sun_dir, 58)
	var key := ArenaBedroom.omni(root, "#ffe6c0", 30, 95, 1.4, Vector3(-30, 52, -30))
	var fill := ArenaBedroom.omni(root, "#d6e4ff", 10, 70, 1.2, Vector3(28, 30, 26))

	# ---------------------------------------------------------------- GAMEPLAY DATA
	var zones := [
		{"name": "Temple", "min": [-8, -28], "max": [8, -10.5], "ambience": "brick"},
		{"name": "North-West Insula", "min": [-27, -27], "max": [-13, -11], "ambience": "bed"},
		{"name": "South-West Insula", "min": [-27, 10], "max": [-13, 27], "ambience": "bed"},
		{"name": "Round Temple", "min": [-28, -11], "max": [-12.5, 10], "ambience": "dino"},
		{"name": "Basilica", "min": [12, -9], "max": [27, 9], "ambience": "closet"},
		{"name": "Baths", "min": [10, -28], "max": [27, -13], "ambience": "desk"},
		{"name": "Colosseum", "min": [7.5, 9.5], "max": [27, 28.5], "ambience": "garage"},
		{"name": "Market", "min": [-12.5, 10], "max": [7.5, 28], "ambience": "brick"},
		{"name": "Aqueduct", "min": [-34, -34], "max": [-30.0, 34], "ambience": "garage"},
		{"name": "Forum", "min": [-34, -34], "max": [34, 34], "ambience": "rug"},
	]
	var pickup_probes := [
		["health", -2, -8.8, 3], ["health", -10.8, 4, 3], ["health", 12.1, -2, 3], ["health", -20, -11, 3],
		["health", 18, -14, 3], ["health", 0, 15.5, 3], ["health", 17, 19, 3], ["health", -27, 12, 3],
		["shield", -20.5, 19, 19], ["shield", 19.5, 1, 13], ["shield", -31.6, 0, 12], ["turbo", 0, -29.5, 3],
		["infinite", -19.5, 0, 3], ["health", 0, -21, 5], ["health", 17, -20.5, 10], ["shield", -18, -18.5, 16],
		["power", 4.5, -2.5, 3],
	]
	return {
		"root": root, "zones": zones, "pickup_probes": pickup_probes, "animated": animated, "sun": sun, "sun_dir": sun_dir,
		"point_lights": [key, fill] + lights, "loose_bricks": null,
		"bounds": AABB(Vector3(A.x0, 0, A.z0), Vector3(A.x1 - A.x0, 28, A.z1 - A.z0)),
	}
