class_name Knife
extends Node3D
## First-person knives for Plant & Defuse: six original models, each with its own draw and inspect animation,
## plus a shared slash and stab. Built in code. Blade points +Y, edge -Z, thickness along X, grip at the origin.

const KINDS := ["butterfly", "karambit", "dagger", "xeno", "champion", "overdrive"]
const NAMES := {"butterfly": "Flutterby", "karambit": "Talon", "dagger": "Needle", "xeno": "Hive Fang", "champion": "Victory Lap", "overdrive": "Overdrive"}
const DRAW_TIME := {"butterfly": 1.15, "karambit": 1.0, "dagger": 0.85, "xeno": 1.05, "champion": 1.1, "overdrive": 1.2}
const INSPECT_TIME := {"butterfly": 3.2, "karambit": 2.8, "dagger": 2.6, "xeno": 3.0, "champion": 3.0, "overdrive": 3.4}

var kind := ""
var body := Node3D.new()  # hand + knife together
var prop := Node3D.new()  # the knife alone (tosses, spins)
var p := {}
var draw_t := 9.0
var inspect_t := -1.0
var attack_t := -1.0
var heavy := false
var clock := 0.0
var _side := 1.0
var _hand: Node3D
## which slash of the run is playing (0, 1, 2: the third is each knife's own trick) and when the last one was
var _cut := 0
var _last_cut := -9.0
var still := false


func _init(hand: Node3D) -> void:
	add_child(body)
	body.add_child(hand)
	_hand = hand
	hand.position = Vector3(0, -0.04, 0.01)
	body.add_child(prop)
	visible = false


static func _mat(col: String, metal := 0.0, rough := 0.35, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col)
	m.metallic = metal
	m.roughness = rough
	if glow > 0:
		m.emission_enabled = true
		m.emission = Color(col)
		m.emission_energy_multiplier = glow
	return m


static func _mesh(parent: Node3D, geo: Geo, mat: Material, at := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = geo.to_mesh()
	mi.material_override = mat
	mi.transform = Transform3D(U.euler(rot.x, rot.y, rot.z), at)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## A flat blade: a closed outline in (z, y), extruded along x with a narrower top face for a bevel.
static func _blade(parent: Node3D, pts: Array, thick: float, mat: Material) -> MeshInstance3D:
	var poly := PackedVector2Array(pts)
	var tris := Geometry2D.triangulate_polygon(poly)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mid := Vector2.ZERO
	for q in poly:
		mid += q / poly.size()
	for side in [-1.0, 1.0]:
		for i in range(0, tris.size(), 3):
			var idx := [tris[i], tris[i + 1], tris[i + 2]]
			if side < 0:
				idx.reverse()
			for j in idx:
				var q: Vector2 = mid.lerp(poly[j], 0.82)
				st.add_vertex(Vector3(side * thick / 2, q.y, q.x))
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		for side in [-1.0, 1.0]:
			var ai: Vector2 = mid.lerp(a, 0.82)
			var bi: Vector2 = mid.lerp(b, 0.82)
			var quad := [Vector3(side * thick / 2, ai.y, ai.x), Vector3(side * thick / 2, bi.y, bi.x), Vector3(0, b.y, b.x), Vector3(0, a.y, a.x)]
			for j in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(quad[j])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var two: StandardMaterial3D = mat.duplicate()
	two.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = two
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _pivot(name_: String, parent: Node3D, at := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	p[name_] = n
	return n


func build(k: String) -> void:
	if not KINDS.has(k):
		k = "butterfly"
	if k == kind:
		return
	kind = k
	p = {}
	for c in prop.get_children():
		c.queue_free()
	var steel := _mat("#dfe6ee", 0.9, 0.22)
	var dark := _mat("#23252d", 0.5, 0.4)
	match k:
		"butterfly":
			_blade(prop, [Vector2(-0.013, 0.015), Vector2(-0.016, 0.12), Vector2(0, 0.175), Vector2(0.013, 0.13), Vector2(0.012, 0.015)], 0.006, steel)
			_mesh(prop, Geo.cylinder(0.012, 0.012, 0.028, 12), dark, Vector3(0, 0.012, 0), Vector3(0, 0, PI / 2))
			var pink := _mat("#ff4d8d", 0.6, 0.28)
			for i in 2:
				var h := _pivot("h%d" % i, prop, Vector3(0, 0.012, 0))
				var z := -0.0105 if i == 0 else 0.0105
				_mesh(h, Geo.rounded_box(0.018, 0.145, 0.018, 2, 0.006), pink, Vector3(0, -0.072, z))
				for j in 4:
					_mesh(h, Geo.cylinder(0.0045, 0.0045, 0.022, 8), steel, Vector3(0, -0.03 - j * 0.03, z), Vector3(0, 0, PI / 2))
		"karambit":
			var s := _pivot("spin", prop, Vector3(0, -0.125, 0))
			var inner := Node3D.new()
			inner.position = Vector3(0, 0.125, 0)
			s.add_child(inner)
			_blade(inner, [Vector2(0.014, 0.01), Vector2(0.012, 0.07), Vector2(-0.012, 0.125), Vector2(-0.062, 0.165), Vector2(-0.105, 0.162), Vector2(-0.06, 0.125), Vector2(-0.026, 0.075), Vector2(-0.014, 0.01)], 0.006, _mat("#b388ff", 0.95, 0.18))
			_mesh(inner, Geo.rounded_box(0.022, 0.115, 0.03, 2, 0.009), dark, Vector3(0, -0.047, 0))
			_mesh(inner, Geo.torus(0.022, 0.006, 8, 28), steel, Vector3(0, -0.125, 0), Vector3(0, PI / 2, 0))
		"dagger":
			_blade(prop, [Vector2(-0.015, 0.02), Vector2(-0.019, 0.1), Vector2(0, 0.215), Vector2(0.019, 0.1), Vector2(0.015, 0.02)], 0.008, steel)
			_mesh(prop, Geo.rounded_box(0.02, 0.016, 0.085, 2, 0.006), _mat("#ffd23f", 0.9, 0.25), Vector3(0, 0.014, 0))
			_mesh(prop, Geo.cylinder(0.012, 0.014, 0.1, 14), _mat("#7a1f2b", 0.1, 0.6), Vector3(0, -0.045, 0))
			_mesh(prop, Geo.sphere(0.019, 14, 10), _mat("#ffd23f", 0.9, 0.25), Vector3(0, -0.105, 0))
		"xeno":
			var chitin := _mat("#1c1330", 0.6, 0.3)
			var goo := _mat("#7dff6b", 0.0, 0.3, 2.6)
			p.glow = goo
			_blade(prop, [Vector2(-0.01, 0.015), Vector2(-0.028, 0.07), Vector2(-0.02, 0.14), Vector2(-0.04, 0.215), Vector2(0.004, 0.165), Vector2(0.022, 0.1), Vector2(0.014, 0.015)], 0.01, chitin)
			for j in 4:
				_mesh(prop, Geo.sphere(0.0085 - j * 0.001, 10, 8), goo, Vector3(0, 0.045 + j * 0.04, -0.006))
			_mesh(prop, Geo.capsule(0.017, 0.085, 4, 12), chitin, Vector3(0, -0.047, 0))
			_mesh(prop, Geo.sphere(0.023, 14, 10), goo, Vector3(0, -0.112, 0))
			for j in 3:
				var sp := _pivot("spine%d" % j, prop, Vector3(0, 0.035 + j * 0.04, 0.012))
				_mesh(sp, Geo.cone(0.009, 0.06, 8), chitin, Vector3(0, 0.03, 0))
		"champion":
			var gold := _mat("#ffcf40", 1.0, 0.16, 0.35)
			var white := _mat("#f7f3ea", 0.1, 0.4)
			_blade(prop, [Vector2(-0.016, 0.03), Vector2(-0.024, 0.13), Vector2(-0.012, 0.19), Vector2(0, 0.225), Vector2(0.012, 0.19), Vector2(0.024, 0.13), Vector2(0.016, 0.03)], 0.008, gold)
			for side in [-1.0, 1.0]:
				for j in 5:
					var ang: float = 0.5 + j * 0.34
					_mesh(prop, Geo.sphere(0.011, 8, 6), gold, Vector3(0, 0.055 - cos(ang) * 0.052, side * sin(ang) * 0.058))
			_mesh(prop, Geo.cylinder(0.013, 0.015, 0.105, 16), white, Vector3(0, -0.043, 0))
			_mesh(prop, Geo.torus(0.015, 0.004, 8, 20), gold, Vector3(0, -0.01, 0), Vector3(PI / 2, 0, 0))
			_mesh(prop, Geo.torus(0.015, 0.004, 8, 20), gold, Vector3(0, -0.078, 0), Vector3(PI / 2, 0, 0))
			_mesh(prop, Geo.sphere(0.021, 6, 4), _mat("#e63946", 0.3, 0.1, 1.2), Vector3(0, -0.113, 0))
			var spark := _mat("#fff3b0", 0.0, 0.3, 4.0)
			var orbit := _pivot("orbit", prop, Vector3(0, 0.08, 0))
			for j in 7:
				_mesh(orbit, Geo.sphere(0.0065, 6, 4), spark, Vector3(cos(j * 0.9) * 0.075, (j - 3) * 0.028, sin(j * 0.9) * 0.075))
		"overdrive":
			var shell := _mat("#e9eef6", 0.75, 0.2)
			var core := _mat("#38e8ff", 0.0, 0.2, 3.2)
			p.glow = core
			var line := _pivot("core", prop)
			_mesh(line, Geo.rounded_box(0.005, 0.185, 0.008, 2, 0.002), core, Vector3(0, 0.11, 0))
			for j in 5:
				var sh := _pivot("shard%d" % j, prop, Vector3(0, 0.038 + j * 0.038, 0))
				var w := 0.026 - j * 0.0035
				_blade(sh, [Vector2(-w, -0.017), Vector2(-w * 0.75, 0.018), Vector2(0, 0.027 if j == 4 else 0.015), Vector2(w * 0.75, 0.018), Vector2(w, -0.017), Vector2(0, -0.008)], 0.01, shell)
			_mesh(prop, Geo.rounded_box(0.026, 0.11, 0.034, 2, 0.01), dark, Vector3(0, -0.048, 0))
			_mesh(prop, Geo.torus(0.024, 0.0045, 8, 28), core, Vector3(0, 0.012, 0), Vector3(PI / 2, 0, 0))
			_mesh(prop, Geo.rounded_box(0.028, 0.012, 0.036, 2, 0.005), core, Vector3(0, -0.075, 0))


func draw_out(k: String) -> void:
	build(k)
	draw_t = 0.0
	inspect_t = -1.0
	attack_t = -1.0


func inspect() -> void:
	if draw_t >= DRAW_TIME[kind] and attack_t < 0 and inspect_t < 0:
		inspect_t = 0.0


func attack(is_heavy: bool) -> void:
	heavy = is_heavy
	attack_t = 0.0
	inspect_t = -1.0
	draw_t = 9.0
	_side = -_side
	if not is_heavy:
		_cut = (_cut + 1) % 3 if clock - _last_cut < 0.7 else 0
		_last_cut = clock


static func _ease(x: float) -> float:
	x = clampf(x, 0, 1)
	return x * x * (3 - 2 * x)


static func _span(t: float, a: float, b: float) -> float:
	return _ease((t - a) / (b - a))


func update(dt: float, sway: Vector2, bob: float) -> void:
	clock += dt
	var pos := Vector3(0.21, -0.17, -0.42)
	var rot := Vector3(-0.55, 0.25, -0.22)
	prop.transform = Transform3D.IDENTITY
	var dt_draw: float = DRAW_TIME[kind]
	var d := 1.0
	if draw_t < dt_draw:
		draw_t += dt
		d = clampf(draw_t / dt_draw, 0, 1)
	var raise := _span(d, 0, 0.3)
	pos.y -= (1 - raise) * 0.32
	rot.x -= (1 - raise) * 1.0
	var u := -1.0  # inspect progress 0..1
	if inspect_t >= 0:
		inspect_t += dt
		u = inspect_t / float(INSPECT_TIME[kind])
		if u >= 1:
			inspect_t = -1.0
			u = -1.0
		else:
			# bring it up and in to look at
			var show_ := _span(u, 0, 0.15) * (1 - _span(u, 0.87, 1))
			pos += Vector3(-0.09, 0.055, 0.03) * show_
			rot += Vector3(0.25, -0.35, 0.3) * show_
	_animate(d, u)
	if attack_t >= 0:
		attack_t += dt
		var len_ := 0.8 if heavy else 0.4
		var a := attack_t / len_
		if a >= 1:
			attack_t = -1.0
		elif heavy:
			var wind := _span(a, 0, 0.3) * (1 - _span(a, 0.3, 0.45))
			var jab := _span(a, 0.3, 0.45) * (1 - _span(a, 0.6, 1))
			pos += Vector3(0.03, 0.06, 0.12) * wind + Vector3(-0.15, 0.07, -0.24) * jab
			rot += Vector3(0.5, 0, 0) * wind + Vector3(-0.95, 0.35, 0.1) * jab
		else:
			var cut := _span(a, 0.05, 0.4)
			var out := _span(a, 0, 0.12) * (1 - _span(a, 0.55, 1))
			pos += Vector3(lerpf(0.06, -0.3, cut if _side > 0 else 1 - cut), 0.08 - 0.12 * cut, -0.1) * out
			rot += Vector3(-0.6, 0, lerpf(-0.8, 1.5, cut if _side > 0 else 1 - cut)) * out
			if _cut == 2 and not still:
				_trick(a, out)
	pos += Vector3(sway.x, sway.y + bob + sin(clock * 1.7) * 0.003, 0)
	body.transform = Transform3D(U.euler(rot.x + sway.y * 2, rot.y + sway.x * 2.5, rot.z), pos)
	_reach()


## The forearm runs from the wrist to an elbow low on the right, however the wrist is turned. Fixed to the
## hand, it swung up in front of the camera on every slash.
func _reach() -> void:
	var arm: Node3D = _hand.get_node_or_null("arm")
	if arm == null:
		return
	var held := body.transform * _hand.transform
	var wrist := held * Vector3(0.0, -0.02, 0.06)
	var along := (wrist - Vector3(0.36, -0.62, -0.12)).normalized()
	var x := along.cross(Vector3.BACK).normalized()
	arm.transform = held.affine_inverse() * Transform3D(Basis(x, along, x.cross(along)), wrist - along * 0.25)


## The third slash in a run, one for each knife. a = progress of the slash, out = how far the arm is out.
func _trick(a: float, out: float) -> void:
	var spin := _span(a, 0.04, 0.5)
	match kind:
		"butterfly":  # a handle whips round and snaps shut
			(p.h1 as Node3D).rotation.x = TAU * spin
		"karambit":  # round the finger ring
			(p.spin as Node3D).rotation.x = -TAU * 2 * spin
		"dagger":  # flipped to a reverse grip and back
			prop.rotation.x = -PI * _bell(a, 0.0, 0.22, 0.6)
		"xeno":  # the spines stand up as it bites
			for j in 3:
				(p["spine%d" % j] as Node3D).rotation.x += 0.9 * out
				(p["spine%d" % j] as Node3D).scale = Vector3.ONE * (1 + 0.45 * out)
			(p.glow as StandardMaterial3D).emission_energy_multiplier += 4 * out
		"champion":  # rolled along the blade, streamers out
			prop.rotation.y = TAU * spin
			(p.orbit as Node3D).visible = out > 0.02
			(p.orbit as Node3D).scale = Vector3.ONE * (0.3 + out)
		"overdrive":  # the blade flies apart and pulls itself back together
			for j in 5:
				var ang := j * TAU / 5 + spin * TAU
				(p["shard%d" % j] as Node3D).position = Vector3(cos(ang) * 0.07 * out, 0.038 + j * 0.038 + 0.05 * out, sin(ang) * 0.07 * out)


static func _bell(t: float, a: float, b: float, c: float) -> float:
	return _span(t, a, b) * (1 - _span(t, b, c))


## The part that makes each knife itself. d = draw 0..1 (1 = done), u = inspect 0..1 (-1 = not inspecting).
func _animate(d: float, u: float) -> void:
	match kind:
		"butterfly":
			var h0: Node3D = p.h0
			var h1: Node3D = p.h1
			var a0 := 0.0
			var a1 := 0.0
			if d < 1:
				# closed round the blade, flick one handle over, then snap the other home
				a0 = -PI * (1 - _span(d, 0.28, 0.55)) - TAU * _span(d, 0.55, 0.78)
				a1 = PI * (1 - _span(d, 0.6, 0.92))
			elif u >= 0:
				a0 = -TAU * (_span(u, 0.12, 0.3) + _span(u, 0.55, 0.7) + _span(u, 0.7, 0.84))
				a1 = TAU * (_span(u, 0.26, 0.46) + _span(u, 0.6, 0.78))
				var air := _span(u, 0.42, 0.58)
				prop.position.y = sin(air * PI) * 0.12
				prop.rotation.x = air * TAU
			h0.rotation.x = a0
			h1.rotation.x = a1
		"karambit":
			var s: Node3D = p.spin
			if d < 1:
				s.rotation.x = -TAU * 2 * (1 - pow(1 - clampf((d - 0.15) / 0.85, 0, 1), 3))
			elif u >= 0:
				s.rotation.x = -TAU * 3 * _span(u, 0.1, 0.48) + TAU * 3 * _span(u, 0.56, 0.9)
			else:
				s.rotation.x = 0
		"dagger":
			if d < 1:
				var k := clampf((d - 0.25) / 0.75, 0, 1)
				prop.position.y = sin(k * PI) * 0.17
				prop.rotation.x = -TAU * _ease(k)
			elif u >= 0:
				var k := clampf((u - 0.18) / 0.6, 0, 1)
				prop.position.y = sin(k * PI) * 0.3
				prop.rotation.x = -TAU * 3 * _ease(k)
				prop.rotation.y = TAU * _span(u, 0.78, 0.92)
		"xeno":
			var open := _span(d, 0.45, 0.9)
			var flare := 0.0
			if u >= 0:
				flare = _span(u, 0.2, 0.35) * (1 - _span(u, 0.72, 0.88))
				prop.rotation.y = TAU * _span(u, 0.3, 0.75)
			for j in 3:
				var sp: Node3D = p["spine%d" % j]
				var wave := sin(clock * 3 + j * 1.3) * 0.08
				sp.rotation.x = 0.25 + open * (0.75 + wave) + flare * 0.75
				sp.scale = Vector3.ONE * (0.35 + 0.65 * open + 0.3 * flare)
			(p.glow as StandardMaterial3D).emission_energy_multiplier = 2.2 + sin(clock * 4) * 0.9 + flare * 3 + (1 - d) * 4
		"champion":
			var orbit: Node3D = p.orbit
			var party := 0.0
			if d < 1:
				var k := 1 - pow(1 - clampf((d - 0.2) / 0.8, 0, 1), 3)
				prop.rotation.z = TAU * 2 * k
				party = sin(d * PI)
			elif u >= 0:
				party = _span(u, 0.2, 0.35) * (1 - _span(u, 0.78, 0.92))
				prop.rotation.z = -PI / 2 * party
				prop.rotation.y = TAU * 2 * _span(u, 0.32, 0.78)
				prop.position.y = 0.07 * party
			orbit.visible = party > 0.02
			orbit.rotation.y = clock * 4
			orbit.scale = Vector3.ONE * (0.3 + party)
		"overdrive":
			var apart := 0.0
			var spin := 0.0
			if d < 1:
				apart = 1 - _span(d, 0.25, 0.95)
				spin = apart
			elif u >= 0:
				apart = _span(u, 0.15, 0.35) * (1 - _span(u, 0.7, 0.88))
				spin = _span(u, 0.15, 0.88)
				prop.rotation.y = TAU * _span(u, 0.35, 0.72)
			for j in 5:
				var sh: Node3D = p["shard%d" % j]
				var lag := apart if d >= 1 else clampf(apart * 1.6 - (4 - j) * 0.12, 0, 1)
				var ang := j * TAU / 5 + spin * TAU * 1.5
				sh.position = Vector3(cos(ang) * 0.085 * lag, 0.038 + j * 0.038 + 0.03 * lag, sin(ang) * 0.085 * lag)
				sh.rotation = Vector3(lag * 1.2, ang * lag, lag * 0.8)
			var c: Node3D = p.core
			c.scale = Vector3(1 + apart, 0.15 + 0.85 * _span(d, 0.1, 0.5), 1 + apart)
			(p.glow as StandardMaterial3D).emission_energy_multiplier = 3 + apart * 3 + sin(clock * 6) * 0.6
