class_name ArenaEvents
extends Node3D
## Mid-match events: a wrecking crane, a marble storm, low gravity, a power cut and a supply drop. The host (or
## a solo game) decides what happens and when; one message carries everything, so every game plays the same
## show. Only the host hurts toys and breaks walls.

const IDS := ["crane", "marbles", "lowgrav", "blackout", "supply"]
const INFO := {
	"meteor": {"title":"Meteor incoming!", "sub":"Evacuate the marked tower", "warn":8.0, "time":4.0},
	"crane": {"title": "Wrecking crane!", "sub": "It swings through where the red line is", "warn": 6.0, "time": 4.0},
	"marbles": {"title": "Marble storm!", "sub": "Get out of the red circle", "warn": 6.0, "time": 9.0},
	"lowgrav": {"title": "Low gravity!", "sub": "Jump high for 30 seconds", "warn": 4.0, "time": 30.0},
	"blackout": {"title": "Power cut!", "sub": "Lights out for 20 seconds. Toys glow", "warn": 4.0, "time": 20.0},
	"supply": {"title": "Supply drop!", "sub": "First one there gets full health, shield and a power-up", "warn": 0.0, "time": 45.0},
}
const MARBLES := 18

var g: Node  # Game
var forced := ""  # dev: --events=<id> or all
var _next_at := 0.0
var _last := ""
var _running: Array = []  # {id, t, data...}
var _ring_mat: StandardMaterial3D


func _init(game: Node) -> void:
	g = game
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--events="):
			forced = a.trim_prefix("--events=")


func reset() -> void:
	for e in _running:
		_end(e)
	_running.clear()
	Actor.gravity_scale = 1.0
	_last = ""
	_next_at = 5.0 if forced != "" else randf_range(35.0, 55.0)


## Is there a supply crate waiting, and where (bots walk to it).
func supply_at():
	for e in _running:
		if e.id == "supply" and e.landed:
			return e.at
	return null


## `authority`: this game runs the match. `clock` counts seconds of play.
func update(dt: float, clock: float, authority: bool) -> void:
	if authority and clock >= _next_at:
		_next_at = clock + (16.0 if forced != "" else randf_range(70.0, 100.0))
		var msg := _plan()
		if g.host:
			g.host.match_event(msg)
		start(msg)
	for e in _running.duplicate():
		e.t += dt
		_tick(e, dt, authority)


## Choose an event and where it happens.
func _plan() -> Dictionary:
	var id: String
	var choices := IDS.duplicate()
	var targets := []
	if g.map.id=="toycity" and g.destruction:
		for key in ["press","works"]:
			if g.destruction.structs[key].fallen==999: targets.append(key)
		if not targets.is_empty(): choices.append("meteor")
	if forced == "all":
		id = choices[(choices.find(_last) + 1) % choices.size()]
	elif choices.has(forced):
		id = forced
	else:
		id = U.pick(choices.filter(func(x): return x != _last))
	_last = id
	if id=="meteor":
		var target: String=U.pick(targets)
		var tower: Dictionary=ArenaToyCity.BUILDINGS[target]
		return {"show":id,"target":target,"x":(tower.x0+tower.x1)*.5,"y":tower.roof,"z":0,"yaw":0,"seed":0}
	var living: Array = g.actors.filter(func(a): return a.alive)
	var at: Vector3 = U.pick(living).pos if living.size() else U.pick(g.spawn_points)
	if id == "supply":
		at = U.pick(g.spawn_points)
	elif id == "crane" and g.destruction:
		# swing it through something that can fall apart
		var walls: Array = g.destruction.pieces.filter(func(p): return not p.broken and p.cls in ["hard", "soft"] and p.mx.y - p.mn.y > 0.8)
		if walls.size():
			var p: Dictionary = U.pick(walls)
			at = (p.mn + p.mx) / 2.0
			at.y = clampf(at.y - 0.5, 0.8, 10.0)
	return {"show": id, "x": snappedf(at.x, 0.01), "y": snappedf(at.y, 0.01), "z": snappedf(at.z, 0.01),
		"yaw": snappedf(randf() * TAU, 0.001), "seed": randi() % 100000}


## Run an event from its message (host: its own; guests: the host's).
func snapshot() -> Array:
	var result := []
	for e in _running:
		var data: Dictionary = e.source.duplicate()
		data.elapsed = e.t
		result.append(data)
	return result


func start(msg: Dictionary) -> void:
	var id := str(msg.show)
	if id == "supplytaken":
		for e in _running.duplicate():
			if e.id == "supply":
				_end(e)
				_running.erase(e)
		g.hud.pickup("%s grabbed the supply drop" % str(msg.get("who", "Someone")), "#ffd23f")
		return
	if not INFO.has(id):
		return
	var at := Vector3(float(msg.x), float(msg.y), float(msg.z))
	var e := {"id": id, "source": msg, "t": float(msg.get("elapsed", 0.0)), "at": at, "dir": Vector3(sin(float(msg.yaw)), 0, cos(float(msg.yaw))),
		"nodes": [], "live": false, "landed": false, "hit": {}}
	var rng := RandomNumberGenerator.new()
	rng.seed = int(msg.seed)
	match id:
		"meteor":
			_ring(e,at,6.2)
			_ring(e,Vector3(at.x,0,0),9.8)
			var rock := SphereMesh.new()
			rock.radius=1.45
			rock.height=2.9
			e.rock=_mesh(e,rock,_mat("#ff6425",.15,.55,2.1),at+Vector3.UP*15)
			var flame := CylinderMesh.new()
			flame.top_radius=.08
			flame.bottom_radius=1.23
			flame.height=6
			_mesh(e,flame,_mat("#ffbe38",0,.45,1.7),Vector3.UP*3,e.rock)
		"crane":
			_setup_crane(e)
		"marbles":
			_setup_marbles(e, rng)
		"supply":
			_setup_supply(e)
	_running.append(e)
	var info: Dictionary = INFO[id]
	if id=="meteor":
		var tower_name := "Daily Play" if msg.target=="press" else "Block Works"
		g.hud.announce(info.title,"Evacuate "+tower_name,info.warn)
	else:
		g.hud.announce(info.title, info.sub, 3.0)
	g.audio.announce()
	print("[events] %s at %s" % [id, str(at.snapped(Vector3.ONE * 0.1))])


func _tick(e: Dictionary, dt: float, authority: bool) -> void:
	var info: Dictionary = INFO[e.id]
	var t: float = e.t - info.warn
	if t < 0:
		for n in e.nodes:
			if n.has_meta("warn"):
				n.visible = fmod(e.t, 0.5) < 0.32
		return
	if not e.live:
		e.live = true
		for n in e.nodes:
			if n.has_meta("warn"):
				n.visible = true
		match e.id:
			"lowgrav":
				Actor.gravity_scale = 0.42
			"blackout":
				_lights(e, true)
	match e.id:
		"meteor":
			e.rock.position.y=e.at.y+1.4+13.6*(1.0-minf(t*t,1.0))
			if t>=1.0 and not e.landed:
				e.landed=true
				for node in e.nodes: node.visible=false
				g.fx.explosion(e.at,Vector3.UP,["#ff5322","#ffc434","#fffce1"],Settings.get_v("reducedMotion"))
				g.audio.block_land(e.at)
				if authority:
					_blast(e.at,5.5,85,700)
					# Break load-bearing panels through the regular network queue.
					# Guests replay the same break and ensuing structural collapse.
					var tower: Dictionary=g.destruction.structs[e.source.target]
					g.destruction.last_by=null
					for i in tower.ids:
						if tower.fallen<=1: break
						var panel: Dictionary=g.destruction.pieces[i]
						if panel.level==0 and panel.bear>0 and not panel.broken:
							g.destruction.break_piece(i,Vector3.DOWN)
					print("[events] meteor ",e.source.target," remaining levels ",tower.fallen)
		"crane":
			_tick_crane(e, t, authority)
		"marbles":
			_tick_marbles(e, t, dt, authority)
		"supply":
			_tick_supply(e, t, authority)
	if t >= info.time:
		if e.id == "lowgrav":
			g.hud.pickup("Gravity is back", "#5ff4ff")
		_end(e)
		_running.erase(e)


func _end(e: Dictionary) -> void:
	if e.id == "lowgrav":
		Actor.gravity_scale = 1.0
	elif e.id == "blackout" and e.live:
		_lights(e, false)
	for n in e.nodes:
		if is_instance_valid(n):
			n.queue_free()
	e.nodes.clear()


# ------------------------------------------------------------------ shared bits
func _mesh(e: Dictionary, mesh: Mesh, mat: Material, at: Vector3, parent: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	if parent:
		parent.add_child(mi)
	else:
		add_child(mi)
		e.nodes.append(mi)
	return mi


static func _mat(col: String, metal := 0.0, rough := 0.4, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col)
	m.metallic = metal
	m.roughness = rough
	if glow > 0:
		m.emission_enabled = true
		m.emission = Color(col)
		m.emission_energy_multiplier = glow
	return m


func _ring(e: Dictionary, at: Vector3, radius: float) -> MeshInstance3D:
	if _ring_mat == null:
		_ring_mat = _mat("#ff3b3b", 0.0, 0.6, 2.0)
	var tm := TorusMesh.new()
	tm.inner_radius = radius - 0.18
	tm.outer_radius = radius
	var mi := _mesh(e, tm, _ring_mat, at + Vector3.UP * 0.08)
	mi.set_meta("warn", true)
	return mi


## The floor under a point (searched from above it).
func _floor(p: Vector3) -> Vector3:
	var top := maxf(p.y + 2.0, 3.0)
	var d: float = g.phys.ray_dist(Vector3(p.x, top, p.z), Vector3.DOWN, top + 6.0, true)
	return Vector3(p.x, 0.0 if d == INF else top - d, p.z)


## Damage toys and pieces round a point (host only). Cover between blocks it, as with any blast.
func _blast(at: Vector3, radius: float, damage: float, piece_damage: float) -> void:
	if g.destruction:
		for h in g.destruction.blast_hits(at, radius, piece_damage):
			g.combat._piece_hit(h.id, h.dmg, "blast", h.point, h.normal)
	for a in g.actors:
		if not a.alive:
			continue
		var c: Vector3 = a.chest_pos()
		var d := c.distance_to(at)
		if d > radius or not g.phys.los(at, c, true):
			continue
		g.combat.apply_damage(a, null, damage * (1.0 - 0.5 * d / radius), false, c, "block", (c - at).normalized())
		var push := Vector3(c.x - at.x, 0.0, c.z - at.z).normalized() * 6.0
		g.combat._kick(a, push.x, 4.0, push.z)


# ------------------------------------------------------------------ wrecking crane
const SWING := 1.25  # radians either side


func _setup_crane(e: Dictionary) -> void:
	var at: Vector3 = e.at
	e.length = clampf(g.arena.bounds.end.y - 1.0 - at.y, 6.0, 20.0)
	e.pivot = at + Vector3.UP * e.length
	var ground := _floor(at)
	for i in range(-5, 6):
		var mark := BoxMesh.new()
		mark.size = Vector3(0.35, 0.05, 1.2)
		var n := _mesh(e, mark, _mat("#ff3b3b", 0.0, 0.6, 2.0), _floor(ground + e.dir * i * 2.0) + Vector3.UP * 0.1)
		n.rotation.y = atan2(e.dir.x, e.dir.z)
		n.set_meta("warn", true)
	var sm := SphereMesh.new()
	sm.radius = 1.6
	sm.height = 3.2
	e.ball = _mesh(e, sm, _mat("#3d4048", 0.85, 0.35), _crane_at(e, -SWING))
	var cm := CylinderMesh.new()
	cm.top_radius = 0.1
	cm.bottom_radius = 0.1
	cm.height = 1.0
	e.cable = _mesh(e, cm, _mat("#1d1f24", 0.6, 0.5), e.pivot)
	var beam := BoxMesh.new()
	beam.size = Vector3(1.0, 1.0, 9.0)
	var b := _mesh(e, beam, _mat("#ffc61a", 0.1, 0.4), e.pivot + Vector3.UP * 0.5)
	b.rotation.y = atan2(e.dir.x, e.dir.z)
	_place_cable(e)


func _crane_at(e: Dictionary, a: float) -> Vector3:
	return e.pivot + (e.dir * sin(a) + Vector3.DOWN * cos(a)) * e.length


func _place_cable(e: Dictionary) -> void:
	var to: Vector3 = e.ball.position - e.pivot
	var y := to.normalized()
	var x := y.cross(Vector3(e.dir.z, 0, -e.dir.x)).normalized()
	e.cable.transform = Transform3D(Basis(x, y * to.length(), x.cross(y)), e.pivot + to / 2.0)


func _tick_crane(e: Dictionary, t: float, authority: bool) -> void:
	var a := -SWING * cos(PI * clampf(t / INFO.crane.time, 0.0, 1.0))
	e.ball.position = _crane_at(e, a)
	_place_cable(e)
	var p: Vector3 = e.ball.position
	if not e.hit.has("whoosh") and t > INFO.crane.time * 0.35:
		e.hit["whoosh"] = true
		g.audio.explosion(e.at)
		if g.player:
			g.player.add_trauma(0.35)
	if not authority:
		return
	if g.destruction:
		for id in g.destruction.pieces_in_sphere(p, 1.8):
			if not e.hit.has(id):
				e.hit[id] = true
				var piece: Dictionary = g.destruction.pieces[id]
				g.combat._piece_hit(id, 2000.0, "blast", (piece.mn + piece.mx) / 2.0, -e.dir)
	for toy in g.actors:
		if toy.alive and not e.hit.has(toy) and toy.chest_pos().distance_to(p) < 2.3:
			e.hit[toy] = true
			g.combat.apply_damage(toy, null, 90.0, false, toy.chest_pos(), "block", e.dir)
			g.combat._kick(toy, e.dir.x * 14.0, 8.0, e.dir.z * 14.0)


# ------------------------------------------------------------------ marble storm
func _setup_marbles(e: Dictionary, rng: RandomNumberGenerator) -> void:
	var centre := _floor(e.at)
	_ring(e, centre, 10.0)
	var sm := SphereMesh.new()
	sm.radius = 0.55
	sm.height = 1.1
	var colors := ["#4cc9f0", "#f72585", "#80ed99", "#ffd23f", "#b388ff"]
	var top: float = g.arena.bounds.end.y - 1.0
	e.marbles = []
	for i in MARBLES:
		var ang := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 9.5
		var x := centre.x + cos(ang) * r
		var z := centre.z + sin(ang) * r
		var d: float = g.phys.ray_dist(Vector3(x, top, z), Vector3.DOWN, top + 6.0, true)
		var land := Vector3(x, 0.0 if d == INF else top - d, z)
		var n := _mesh(e, sm, _mat(colors[i % colors.size()], 0.3, 0.08, 0.4), Vector3(x, top, z))
		n.visible = false
		e.marbles.append({"node": n, "land": land, "from": top, "at": i * 0.42, "done": false})


func _tick_marbles(e: Dictionary, t: float, _dt: float, authority: bool) -> void:
	const FALL := 1.0
	for m in e.marbles:
		if m.done or t < m.at:
			continue
		var k: float = (t - m.at) / FALL
		m.node.visible = true
		m.node.position.y = lerpf(m.from, m.land.y + 0.5, minf(1.0, k * k))
		if k >= 1.0:
			m.done = true
			m.node.visible = false
			g.fx.explosion(m.land + Vector3.UP * 0.3, Vector3.UP, ["#ffffff", "#ffd23f", "#4cc9f0", "#f72585"], Settings.get_v("reducedMotion"))
			g.audio.block_land(m.land)
			if authority:
				_blast(m.land + Vector3.UP * 0.4, 2.6, 60.0, 450.0)


# ------------------------------------------------------------------ supply drop
func _setup_supply(e: Dictionary) -> void:
	e.at = _floor(e.at)
	var crate := Node3D.new()
	add_child(crate)
	e.nodes.append(crate)
	var bm := BoxMesh.new()
	bm.size = Vector3(1.1, 0.9, 1.1)
	_mesh(e, bm, _mat("#ffb02e", 0.1, 0.45, 0.25), Vector3(0, 0.45, 0), crate)
	for s in [Vector3(1.14, 0.16, 1.14), Vector3(0.16, 0.94, 1.14)]:
		var band := BoxMesh.new()
		band.size = s
		_mesh(e, band, _mat("#1a1030"), Vector3(0, 0.45, 0), crate)
	var chute := SphereMesh.new()
	chute.radius = 1.5
	chute.height = 1.5
	chute.is_hemisphere = true
	e.chute = _mesh(e, chute, _mat("#ff4d8d", 0.0, 0.7), Vector3(0, 2.6, 0), crate)
	var beam := CylinderMesh.new()
	beam.top_radius = 0.12
	beam.bottom_radius = 0.12
	beam.height = 22.0
	var glow := _mat("#ffd23f", 0.0, 1.0, 2.0)
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color.a = 0.28
	_mesh(e, beam, glow, e.at + Vector3.UP * 11.0)
	e.crate = crate
	e.from = minf(g.arena.bounds.end.y - 2.0, e.at.y + 18.0)
	crate.position = Vector3(e.at.x, e.from, e.at.z)


func _tick_supply(e: Dictionary, t: float, authority: bool) -> void:
	var k := clampf(t / 7.0, 0.0, 1.0)
	e.crate.position.y = lerpf(e.from, e.at.y, k)
	e.crate.rotation.y += 0.01
	if k >= 1.0 and not e.landed:
		e.landed = true
		e.chute.visible = false
		g.audio.block_land(e.at)
	if not e.landed or not authority:
		return
	# the floor it sat on may be gone
	var under := _floor(e.at + Vector3.UP * 0.4)
	if e.at.y - under.y > 0.6:
		e.at = under
		e.from = under.y
	for a in g.actors:
		if a.alive and a.pos.distance_to(e.at) < 1.9:
			var now: float = g.time
			a.health = a.max_health
			a.shield = Cfg.COMBAT.maxShield
			a.buffs.power = now + 20.0
			a.buffs.turbo = now + 20.0
			g.audio.pickup("power", e.at, a.is_player)
			var msg := {"show": "supplytaken", "who": a.name}
			if g.host:
				g.host.match_event(msg)
			start(msg)
			return


# ------------------------------------------------------------------ power cut
func _lights(e: Dictionary, off: bool) -> void:
	var env: Environment = g.r.env.environment
	g.weather.power_cut = off  # sun, sky, ambient and exposure are the weather's to set
	g.weather.relight()
	if off:
		e.was = {"env": env, "reflected": env.reflected_light_source, "points": []}
		# the sky keeps shining off everything however dim the lamps are
		env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		for l in g.r.point_lights:
			if is_instance_valid(l):
				e.was.points.append([l, l.light_energy])
				l.light_energy *= 0.15
		for a in g.actors:
			if a.model:
				var lamp := OmniLight3D.new()
				lamp.light_color = U.col(a.def.accent)
				lamp.light_energy = 7.0
				lamp.omni_range = 4.0
				lamp.position = Vector3(0, 1.1, 0)
				a.model.add_child(lamp)
				e.nodes.append(lamp)
	elif e.has("was"):
		if env == e.was.env:  # not rebuilt meanwhile (a new match or weather does that)
			env.reflected_light_source = e.was.reflected
		for p in e.was.points:
			if is_instance_valid(p[0]):
				p[0].light_energy = p[1]
		e.erase("was")
