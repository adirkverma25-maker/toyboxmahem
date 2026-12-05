class_name ValleyAmbient
extends Node3D
## Brookhollow background life (visual only, no hazards): toy sheep wandering on the hills, rubber ducks
## bobbing down the brook (they float back to the top when they reach the south edge) and birdsong.
## Shares the ambient interface: update / block_drop / clear_blocks / start_sounds / stop_sounds.

const PASTURES := [Rect2(20.0, 17.0, 11.0, 13.0), Rect2(-31.0, -28.0, 8.0, 14.0)]

var ambience_on := false
var reduced := false
var audio
var sheep: Array = []  # {node, legs, target, speed, wait}
var ducks: Array = []  # {node, z, phase, speed}
var _bird_t := 3.0
var _rng := RandomNumberGenerator.new()


func _init(aud = null) -> void:
	name = "Ambient"
	audio = aud
	_rng.seed = 4242
	var wool := Mats.plastic("#f4f1ea", {"rough": 0.9, "clearcoat": 0.0})
	var face := Mats.plastic("#2b2522", {"rough": 0.6})
	for i in 7:
		var r: Rect2 = PASTURES[i % PASTURES.size()]
		var s := Node3D.new()
		add_child(s)
		var body := Node3D.new()
		body.position = Vector3(0, 0.75, 0)
		s.add_child(body)
		body.add_child(Geo.sphere(0.55, 12, 8).scale(1.0, 0.85, 1.35).mesh_instance(wool))
		for k in 4:
			body.add_child(Geo.sphere(0.3, 8, 6).mesh_instance(wool, Vector3((k % 2) * 0.5 - 0.25, 0.35, (k / 2) * 0.6 - 0.3)))
		body.add_child(Geo.box(0.34, 0.36, 0.42).mesh_instance(face, Vector3(0, 0.12, 0.8)))
		for ex in [-0.2, 0.2]:
			body.add_child(Geo.box(0.22, 0.06, 0.1).mesh_instance(face, Vector3(ex, 0.25, 0.68), Basis(Vector3.BACK, ex)))
		var legs := []
		for lp in [[-0.25, 0.4], [0.25, 0.4], [-0.25, -0.4], [0.25, -0.4]]:
			var pivot := Node3D.new()
			pivot.position = Vector3(lp[0], 0.5, lp[1])
			s.add_child(pivot)
			pivot.add_child(Geo.box(0.12, 0.5, 0.12).mesh_instance(face, Vector3(0, -0.25, 0)))
			legs.append(pivot)
		var p := Vector2(r.position.x + _rng.randf() * r.size.x, r.position.y + _rng.randf() * r.size.y)
		s.position = Vector3(p.x, ArenaValley.height(p.x, p.y), p.y)
		sheep.append({"node": s, "legs": legs, "rect": r, "target": p, "speed": 0.0, "wait": _rng.randf() * 4.0, "phase": _rng.randf() * TAU})
	var duck_m := Mats.plastic("#ffd23f", {"rough": 0.3})
	var beak_m := Mats.plastic("#ff8c1a", {"rough": 0.3})
	for i in 3:
		var d := Node3D.new()
		add_child(d)
		d.add_child(Geo.sphere(0.36, 12, 8).scale(1.0, 0.75, 1.3).mesh_instance(duck_m, Vector3(0, 0.18, 0)))
		d.add_child(Geo.sphere(0.22, 10, 8).mesh_instance(duck_m, Vector3(0, 0.55, 0.3)))
		d.add_child(Geo.box(0.16, 0.06, 0.2).mesh_instance(beak_m, Vector3(0, 0.52, 0.55)))
		ducks.append({"node": d, "z": -30.0 + i * 22.0, "phase": i * 2.1, "speed": 0.9 + i * 0.15})


func update(dt: float, _actors := [], _hurt := Callable(), listener := Vector3.ZERO) -> void:
	var k := 0.5 if reduced else 1.0
	for s in sheep:
		var n: Node3D = s.node
		var pos := Vector2(n.position.x, n.position.z)
		if s.wait > 0.0:
			s.wait -= dt
			s.speed = move_toward(s.speed, 0.0, dt * 2.0)
			if s.wait <= 0.0:
				var r: Rect2 = s.rect
				s.target = Vector2(r.position.x + _rng.randf() * r.size.x, r.position.y + _rng.randf() * r.size.y)
		else:
			var to: Vector2 = (s.target as Vector2) - pos
			if to.length() < 0.3:
				s.wait = 2.0 + _rng.randf() * 6.0
			else:
				s.speed = move_toward(s.speed, 0.8 * k, dt)
				var dir := to.normalized()
				pos += dir * s.speed * dt
				n.rotation.y = lerp_angle(n.rotation.y, atan2(dir.x, dir.y), dt * 3.0)
		n.position = Vector3(pos.x, ArenaValley.height(pos.x, pos.y), pos.y)
		s.phase += dt * s.speed * 7.0
		for i in s.legs.size():
			(s.legs[i] as Node3D).rotation.x = sin(s.phase + (PI if i % 3 == 0 else 0.0)) * 0.5 * clampf(s.speed / 0.8, 0.0, 1.0)
	for d in ducks:
		d.z += dt * d.speed * k
		if d.z > 33.5:
			d.z = -24.0
		d.phase += dt * 2.0
		var z: float = d.z
		var x := ArenaValley.stream_x(z) + sin(d.phase * 0.4) * 0.5
		var nd: Node3D = d.node
		nd.position = Vector3(x, ArenaValley.water_y(z) - 0.08 + sin(d.phase) * 0.03, z)
		var ahead := ArenaValley.stream_x(z + 0.5) - ArenaValley.stream_x(z)
		nd.rotation = Vector3(0, atan2(ahead, 0.5), sin(d.phase * 1.3) * 0.08)
	if ambience_on and audio:
		_bird_t -= dt
		if _bird_t <= 0.0:
			_bird_t = 2.5 + _rng.randf() * 5.0
			var a := _rng.randf() * TAU
			var p := listener + Vector3(cos(a) * 14.0, 6.0, sin(a) * 14.0)
			audio.bird(p)


func block_drop(_nav = null, _count := 8, _spots = null) -> Array:
	return []


func clear_blocks() -> void:
	pass


func start_sounds() -> void:
	ambience_on = true


func stop_sounds() -> void:
	ambience_on = false


func set_reduced_motion(r: bool) -> void:
	reduced = r
