class_name RomeAmbient
extends Node3D
## Restored Reels background life: a model chariot and its two horses doing laps of the ring road (visual only,
## on a loop round the table edge clear of the buildings), and dust puffs where the wheels run. No hazards.
## Shares the ambient interface: update / block_drop / clear_blocks / start_sounds / stop_sounds.

const HALF := 29.3  # loop half size (the ring road runs 28.4..31.2)
const CORNER := 4.5
const SPEED := 7.0

var ambience_on := false
var reduced := false
var s := 0.0
var _len := 0.0
var rig: Node3D
var legs: Array = []  # [node, phase]
var wheels: Array = []


static func _length() -> float:
	return 4 * 2 * (HALF - CORNER) + TAU * CORNER


## Position + tangent at distance d (clockwise from above, starting on the north side heading +x).
static func _at(d: float) -> Array:
	var straight := 2 * (HALF - CORNER)
	var arc := PI / 2 * CORNER
	d = fposmod(d, _length())
	var h := HALF - CORNER
	var sides := [
		[Vector3(-h, 0, -HALF), Vector3(1, 0, 0), Vector3(h, 0, -h)],
		[Vector3(HALF, 0, -h), Vector3(0, 0, 1), Vector3(h, 0, h)],
		[Vector3(h, 0, HALF), Vector3(-1, 0, 0), Vector3(-h, 0, h)],
		[Vector3(-HALF, 0, h), Vector3(0, 0, -1), Vector3(-h, 0, -h)],
	]
	for i in 4:
		var sd: Array = sides[i]
		if d < straight:
			return [sd[0] + sd[1] * d, sd[1]]
		d -= straight
		if d < arc:
			var a := d / CORNER
			var start_dir: Vector3 = sd[1]
			var out_n := Vector3(start_dir.z, 0, -start_dir.x)
			var rot := Basis(Vector3.UP, -a)
			return [(sd[2] as Vector3) + rot * (out_n * CORNER), (rot * start_dir).normalized()]
		d -= arc
	return [sides[0][0], sides[0][1]]


func _init(_aud = null) -> void:
	name = "Ambient"
	_len = _length()
	rig = Node3D.new()
	add_child(rig)
	var gold := Mats.plastic("#d4a017", {"rough": 0.3, "metal": 0.4})
	var red := Mats.plastic("#9b2226", {"rough": 0.4})
	var wood := Mats.plastic("#7a5230", {"rough": 0.6, "clearcoat": 0.1})
	var horse_m := Mats.plastic("#f1e9db", {"rough": 0.5})
	var horse2 := Mats.plastic("#6b4a2f", {"rough": 0.5})
	# chariot (behind the horses: -z is back)
	var car := Node3D.new()
	car.position = Vector3(0, 0, -2.4)
	rig.add_child(car)
	car.add_child(Geo.box(1.6, 0.12, 1.2).mesh_instance(wood, Vector3(0, 0.75, 0)))
	car.add_child(Geo.cylinder(0.85, 0.85, 1.0, 18, 1, true, -PI / 2, PI).mesh_instance(red, Vector3(0, 1.25, 0.05), Basis(Vector3.UP, PI / 2)))
	car.add_child(Geo.box(1.7, 0.1, 0.1).mesh_instance(gold, Vector3(0, 1.78, 0.5)))
	for sx in [-0.9, 0.9]:
		var w := Geo.torus(0.55, 0.06, 6, 20).mesh_instance(gold, Vector3(sx, 0.6, 0), Basis(Vector3.UP, PI / 2))
		car.add_child(w)
		wheels.append(w)
		for k in 4:
			w.add_child(Geo.box(0.05, 1.05, 0.05).mesh_instance(gold, Vector3.ZERO, Basis(Vector3.BACK, k * PI / 4)))
	car.add_child(Geo.box(0.1, 0.1, 2.0).mesh_instance(wood, Vector3(0, 0.75, 1.4)))
	# a toy charioteer
	car.add_child(Geo.capsule(0.22, 0.5, 3, 8).mesh_instance(Mats.plastic("#e9c46a"), Vector3(0, 1.45, -0.1)))
	car.add_child(Geo.sphere(0.2, 10, 8).mesh_instance(Mats.plastic("#ffd6a5"), Vector3(0, 2.0, -0.1)))
	car.add_child(Geo.box(0.42, 0.12, 0.42).mesh_instance(gold, Vector3(0, 2.18, -0.1)))
	# two horses
	for hx in [-0.5, 0.5]:
		var hm: Material = horse_m if hx < 0 else horse2
		var horse := Node3D.new()
		horse.position = Vector3(hx, 0, 0.2)
		rig.add_child(horse)
		horse.add_child(Geo.capsule(0.3, 0.9, 4, 10).mesh_instance(hm, Vector3(0, 1.15, 0), Basis(Vector3.RIGHT, PI / 2)))
		horse.add_child(Geo.capsule(0.15, 0.5, 3, 8).mesh_instance(hm, Vector3(0, 1.55, 0.7), Basis(Vector3.RIGHT, 0.6)))
		horse.add_child(Geo.box(0.22, 0.24, 0.5).mesh_instance(hm, Vector3(0, 1.8, 1.0)))
		horse.add_child(Geo.box(0.06, 0.3, 0.5).mesh_instance(red, Vector3(0, 1.85, 0.62), Basis(Vector3.RIGHT, 0.5)))
		for leg in [[-0.14, 0.42, 0.0], [0.14, 0.42, PI], [-0.14, -0.42, PI], [0.14, -0.42, 0.0]]:
			var pivot := Node3D.new()
			pivot.position = Vector3(leg[0], 1.0, leg[1])
			horse.add_child(pivot)
			pivot.add_child(Geo.box(0.1, 0.85, 0.1).mesh_instance(hm, Vector3(0, -0.45, 0)))
			legs.append([pivot, leg[2]])


func update(dt: float, _actors := [], _hurt := Callable(), _listener := Vector3.ZERO) -> void:
	var sp := SPEED * (0.5 if reduced else 1.0)
	s = fposmod(s + dt * sp, _len)
	var at := _at(s)
	rig.position = at[0] as Vector3
	var t: Vector3 = at[1]
	rig.rotation = Vector3(0, atan2(t.x, t.z), 0)
	var ph := s * 2.2
	for l in legs:
		(l[0] as Node3D).rotation = Vector3(sin(ph + float(l[1])) * 0.6, 0, 0)
	for w in wheels:
		(w as Node3D).rotate_object_local(Vector3.BACK, dt * sp / 0.55)


func block_drop(_nav = null, _count := 8, _spots = null) -> Array:
	return []


func clear_blocks() -> void:
	pass


func start_sounds() -> void:
	pass


func stop_sounds() -> void:
	pass


func set_reduced_motion(r: bool) -> void:
	reduced = r
