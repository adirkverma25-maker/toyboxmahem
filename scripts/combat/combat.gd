class_name Combat
extends Node3D
## Hitscan, projectiles, explosions, punches and the single authority for damage + eliminations
## (port of src/combat/Combat.ts, solo/host path).
## Events: damage, kill, shot, explosion, hit (see Game for the payload keys).

const PROJ_POOL := {"dart": 140, "bubble": 160, "crayon": 20, "bolt": 120, "arrow": 40, "slug": 40, "bullet": 64, "pebble": 40, "grenade": 24, "mine": 32, "drill": 8, "harpoon": 24, "bigslug": 24, "tknife": 40, "cannonball": 16, "yoyo": 24, "firework": 32, "gumball": 40}
const FIREWORKS := ["#ff3b4e", "#ffd23f", "#3a86ff", "#2dc653", "#c77dff", "#ff8c1a"]
const STUCK := 40
const PAINT := ["#ef476f", "#ffd166", "#06d6a0", "#118ab2", "#8338ec", "#ff8c42"]

var phys: Phys
var fx: Effects
var audio
var events: Emitter
var actors: Callable
var bricks
var now := 0.0
var reduced_motion := false
var barriers: Barriers
## breakable walls and cover (null on maps built without it)
var destruction: Destruction
## where Pocket Ziplines are hung
var traversal: Traversal
## Sonar Balls still pulsing: {pos, owner, next, left, cfg}   Gravity Cubes: {pos, r, top, until, node, owner}
var _sonars: Array = []
var _floats: Array = []
## explosions hit walls and props this much harder than toys (a Crayon Cannon mag takes down a wall)
const BLAST_STRUCT := 6.0
## guest: (id: int, dmg: float, kind: String) its own attack hit a breakable piece (the host applies it)
var on_piece_claim := Callable()
## smoke clouds: {pos, r, until}
var _smokes: Array = []
## the local player's toy (Motion Sensor marks are only drawn for their own team)
var viewer := Callable()
var _marks: Array = []  # {node: Label3D, until}
## online: (shooter, gadget id, origin, dir) for every real (not replayed) gadget throw
var on_gadget := Callable()
## burning patches left by pyro gadgets: {pos, r, dps, until, shooter, auth, tick, wid}
var _fires: Array = []
var _last_spawned := {}
## placed gadgets: {kind, owner, auth, until, node, body, pos, yaw, next_shot, head}
var _deployed: Array = []
## guest: (target: Actor, amount: float) its own Health Infuser healed someone (the host applies it)
var on_heal_claim := Callable()
var _projectiles: Array = []
var _mm := {}  # visual -> MultiMesh
var _buf := {}  # visual -> PackedFloat32Array
var _dirty := {}
var _stuck: MultiMesh
var _stuck_buf := PackedFloat32Array()
var _stuck_life := PackedFloat32Array()
var _stuck_next := 0
## Who decides what a shot does (online play):
##  "full"   - this game applies damage (solo, and the host)
##  "claims" - a guest's own attacks: hits go to the host through `on_claim`, the host applies them
##  "visual" - someone else's shot replayed for the looks: no damage at all
var local_auth := "full"
## guest: the toy whose movement this game runs (gets its own knockback directly)
var local_mover: Actor = null
## guest: (claim: {target, dmg, head, weapon, point, dir, kv}) for every hit its own attacks land
var on_claim := Callable()
## host: (a, v: Vector3, min_vy) -> bool, knockback for a toy moved by a guest's game
var on_remote_kick := Callable()
## host: (actor, to, stun) -> true when that toy is a guest's (sent to them to reel in)
var on_remote_reel := Callable()
## the toy the last Winch Claw caught (null on a miss)
var last_winch: Actor = null
## online: (shooter, ws, origin, dir, muzzle, spread) for every real (not replayed) trigger pull
var on_fire := Callable()
var story_slash := Callable()
## online: (a, yaw) when a Mesh Shield goes up (see Abilities.try_shield)
var on_shield := Callable()
## authority of whatever is being resolved right now
var _auth := "full"
## Sizzler burns: {target, shooter, left, next, started}; ticks run where damage is real (host / offline)
var _burns: Array = []
var _burn_tick := false
var _pending := {}


## Suction-cup arrow, pointing down +Z (cup at the front).
## A barbed harpoon along +Z (tip forward, as projectiles fly): steel shaft, a broad head with two swept-back
## barbs, a line eye at the back.
## A stick rocket, nose +Z: paper tube, cone cap, a guide stick trailing behind.
static func firework_geometry() -> Geo:
	var g := Geo.new()
	var turn := Basis(Vector3.RIGHT, PI / 2)
	for part in [Geo.cylinder(0.055, 0.055, 0.26, 12).rotate_basis(turn), Geo.cone(0.075, 0.13, 12).rotate_basis(turn).translate(0, 0, 0.19),
			Geo.cylinder(0.011, 0.011, 0.62, 6).rotate_basis(turn).translate(0.045, 0, -0.26)]:
		g.v.append_array(part.v)
		g.n.append_array(part.n)
		g.uv.append_array(part.uv)
	return g


static func knife_geometry() -> Geo:
	var g := GunKit.box(0.034, 0.008, 0.15, 0.002).transformed(Transform3D(Basis(), Vector3(0, 0, 0.05)))
	g.merge(Geo.cone(0.017, 0.045, 4).transformed(Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, 0.145))))
	g.merge(GunKit.box(0.024, 0.016, 0.09, 0.004).transformed(Transform3D(Basis(), Vector3(0, 0, -0.07))))
	g.merge(Geo.torus(0.013, 0.004, 6, 12).transformed(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 0, -0.125))))
	return g


static func harpoon_geometry() -> Geo:
	var g := Geo.cylinder(0.018, 0.018, 0.85, 8).rotate_basis(Basis(Vector3.RIGHT, PI / 2))
	g.merge(Geo.cone(0.045, 0.2, 8).rotate_basis(Basis(Vector3.RIGHT, PI / 2)).translate(0, 0, 0.52))
	for s in [-1.0, 1.0]:
		g.merge(Geo.box(0.012, 0.075, 0.13).rotate_basis(Basis(Vector3.RIGHT, -s * 0.5)).translate(0, s * 0.04, 0.38))
	g.merge(Geo.torus(0.03, 0.008, 6, 12).translate(0, 0, -0.44))
	return g


static func arrow_geometry() -> Geo:
	var g := Geo.cylinder(0.028, 0.028, 0.9, 8).rotate_basis(Basis(Vector3.RIGHT, PI / 2))
	g.merge(Geo.cylinder(0.1, 0.035, 0.1, 14).rotate_basis(Basis(Vector3.RIGHT, PI / 2)).translate(0, 0, 0.5))
	for r in [0.0, PI / 2]:
		g.merge(Geo.box(0.16, 0.012, 0.18).rotate_basis(Basis(Vector3.BACK, r)).translate(0, 0, -0.36))
	return g


func _init(p: Phys, effects: Effects, aud, ev: Emitter, actor_list: Callable, loose_bricks) -> void:
	name = "Combat"
	phys = p
	fx = effects
	audio = aud
	events = ev
	actors = actor_list
	bricks = loose_bricks
	barriers = Barriers.new()
	add_child(barriers)
	barriers.on_break = func(b: Dictionary) -> void:
		audio.shield_break(b.center)
		var c := U.col(b.color)
		for i in (40 if b.dome > 0 else 24):
			var p0: Vector3 = (b.center as Vector3) + (b.right as Vector3) * U.rand(-b.halfW, b.halfW)
			p0.y = b.center.y + U.rand(-b.halfH, b.halfH)
			if b.dome > 0:
				var u := Vector3(U.rand(-1, 1), U.rand(0.05, 1), U.rand(-1, 1)).normalized()
				p0 = (b.center as Vector3) + u * float(b.dome)
			fx.glow.emit(p0, Vector3(U.rand(-3, 3), U.rand(-1, 3), U.rand(-3, 3)), c, U.rand(0.1, 0.2), U.rand(0.3, 0.6), {"gravity": 6, "drag": 2})
	var arrow_geo := arrow_geometry()
	var white_std := func(rough: float, emissive := "", ei := 0.0) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.roughness = rough
		m.vertex_color_use_as_albedo = true
		if emissive != "":
			m.emission_enabled = true
			m.emission = U.col(emissive)
			m.emission_energy_multiplier = ei
		return m
	_stuck = _make_mm(arrow_geo.to_mesh(white_std.call(0.5)), STUCK, true)
	_stuck_buf.resize(STUCK * 16)
	_stuck.visible_instance_count = 0
	_stuck_life.resize(STUCK)
	var bubble_mat := StandardMaterial3D.new()
	bubble_mat.vertex_color_use_as_albedo = true
	bubble_mat.roughness = 0.02
	bubble_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bubble_mat.albedo_color = Color(1, 1, 1, 0.5)
	bubble_mat.clearcoat_enabled = true
	bubble_mat.clearcoat = 1
	bubble_mat.rim_enabled = true
	bubble_mat.rim = 1
	bubble_mat.emission_enabled = true
	bubble_mat.emission = U.col("#b388ff")
	bubble_mat.emission_energy_multiplier = 0.4
	bubble_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var bolt_mat := StandardMaterial3D.new()
	bolt_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bolt_mat.vertex_color_use_as_albedo = true
	var meshes := {
		"dart": Geo.capsule(0.045, 0.22, 4, 8).rotate_basis(Basis(Vector3.RIGHT, PI / 2)).to_mesh(white_std.call(0.7, "#ff8a3d", 0.25)),
		"bubble": Geo.sphere(0.15, 14, 10).to_mesh(bubble_mat),
		"crayon": Geo.cylinder(0.12, 0.12, 0.7, 12).rotate_basis(Basis(Vector3.RIGHT, PI / 2)).to_mesh(white_std.call(0.6)),
		"bolt": Geo.capsule(0.05, 0.5, 4, 8).rotate_basis(Basis(Vector3.RIGHT, PI / 2)).to_mesh(bolt_mat),
		"arrow": arrow_geo.to_mesh(white_std.call(0.5, "#ff4d6d", 0.15)),
		# sniper round: a thin bright streak (stretched along its flight)
		"slug": Geo.capsule(0.025, 0.3, 3, 6).rotate_basis(Basis(Vector3.RIGHT, PI / 2)).to_mesh(bolt_mat),
		# turret round: a short glowing tracer
		"bullet": Geo.capsule(0.022, 0.2, 3, 6).rotate_basis(Basis(Vector3.RIGHT, PI / 2)).to_mesh(bolt_mat),
		# slingshot pebble
		"pebble": Geo.icosahedron(0.055, 1).to_mesh(white_std.call(0.8, "#cfc6b4")),
		# gadgets: a round toy grenade and a flat disc mine (its axis follows the surface it sticks to)
		"grenade": Geo.sphere(0.13, 12, 9).to_mesh(white_std.call(0.45)),
		"gumball": Geo.sphere(0.14, 16, 11).to_mesh(white_std.call(0.12)),
		"mine": Geo.cylinder(0.2, 0.22, 0.09, 16).rotate_basis(Basis(Vector3.RIGHT, PI / 2)).to_mesh(white_std.call(0.4)),
		"drill": Geo.cone(0.09, 0.5, 8).rotate_basis(Basis(Vector3.RIGHT, -PI / 2)).to_mesh(white_std.call(0.35)),
		"harpoon": harpoon_geometry().to_mesh(white_std.call(0.3)),
		# Slugger: a fat rounded slug with a warm glow so you can follow the drop
		"bigslug": Geo.capsule(0.07, 0.2, 4, 10).rotate_basis(Basis(Vector3.RIGHT, PI / 2)).to_mesh(white_std.call(0.35, "#ffb347", 0.8)),
		# a spinning throwing knife, tip +Z
		"cannonball": Geo.sphere(0.2, 14, 10).to_mesh(white_std.call(0.4)),
		"yoyo": Geo.cylinder(0.16, 0.16, 0.1, 16).rotate_basis(Basis(Vector3.FORWARD, PI / 2)).to_mesh(white_std.call(0.3)),
		"tknife": knife_geometry().to_mesh(white_std.call(0.25)),
		"firework": firework_geometry().to_mesh(white_std.call(0.5, "#ff7a1a", 0.15)),
	}
	for k in PROJ_POOL:
		_mm[k] = _make_mm(meshes[k], PROJ_POOL[k], k != "bolt" and k != "bubble" and k != "slug" and k != "bullet")
		var b := PackedFloat32Array()
		b.resize(PROJ_POOL[k] * 16)
		_buf[k] = b
		_dirty[k] = false
		for i in PROJ_POOL[k]:
			_projectiles.append({"active": false, "visual": k, "idx": i, "pos": Vector3.ZERO, "prev": Vector3.ZERO, "vel": Vector3.ZERO,
				"offset": Vector3.ZERO, "gravity": 0.0, "drag": 0.0, "radius": 0.1, "life": 0.0, "shooter": null, "cfg": {},
				"traveled": 0.0, "hits": {}, "color": "#fff", "whistle": null, "power": 1.0, "charge": 1.0, "auth": "full",
				"stuck": false, "arm": 0.0, "bounces": 0, "normal": Vector3.UP, "born": 0.0})


func _make_mm(mesh: Mesh, count: int, shadow: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.custom_aabb = AABB(Vector3(-500, -500, -500), Vector3(1000, 1000, 1000))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mm


static func _write(buf: PackedFloat32Array, i: int, xf: Transform3D) -> void:
	var o := i * 16
	var b := xf.basis
	buf[o] = b.x.x
	buf[o + 1] = b.y.x
	buf[o + 2] = b.z.x
	buf[o + 3] = xf.origin.x
	buf[o + 4] = b.x.y
	buf[o + 5] = b.y.y
	buf[o + 6] = b.z.y
	buf[o + 7] = xf.origin.y
	buf[o + 8] = b.x.z
	buf[o + 9] = b.y.z
	buf[o + 10] = b.z.z
	buf[o + 11] = xf.origin.z


static func _hide(buf: PackedFloat32Array, i: int) -> void:
	for k in 12:
		buf[i * 16 + k] = 0


static func _color(buf: PackedFloat32Array, i: int, c: Color) -> void:
	var l := c.srgb_to_linear()
	buf[i * 16 + 12] = l.r
	buf[i * 16 + 13] = l.g
	buf[i * 16 + 14] = l.b
	buf[i * 16 + 15] = 1


## Basis turning +Z toward unit `d`.
static func _face(d: Vector3) -> Basis:
	return Effects.DecalPool._face(d)


## Fire one trigger pull of `ws` from `origin` (eye) toward `dir`. `muzzle` is where visuals start.
## `auth` defaults to `local_auth` (see above).
func fire(shooter: Actor, ws: WeaponState, origin: Vector3, dir: Vector3, muzzle: Vector3, spread_deg: float, auth := "") -> void:
	if auth == "":
		auth = local_auth
	var cfg := ws.cfg
	var power: float = Cfg.PICKUPS.powerMult if shooter.has_buff("power", now) else 1.0
	# Slipstream: hits harder while you're on the move (in the air, sliding or dashing)
	if cfg.has("momentum") and (not shooter.grounded or shooter.sliding or shooter.dashing):
		power *= float(cfg.momentum)
	# bows: damage and arrow speed scale with how long the string was held
	var charge := ws.last_charge if cfg.has("charge") else 1.0
	shooter.shots_fired += int(cfg.pellets)
	shooter.reveal_at = now  # attacking drops cloak
	if auth != "visual" and on_fire.is_valid():
		on_fire.call(shooter, ws, origin, dir, muzzle, spread_deg)
	_auth = auth
	for p in int(cfg.pellets):
		var d := U.cone_direction(dir, deg_to_rad(spread_deg))
		if cfg.projectile.kind == "hitscan":
			_hitscan(shooter, cfg, origin, d, muzzle, power)
		else:
			_spawn_projectile(shooter, cfg, origin, d, muzzle, power, charge, auth)
	_auth = "full"
	_flush_claims()
	events.emit("shot", {"shooter": shooter, "weapon": cfg.id, "pos": origin})


## Someone else's shot, replayed so it looks right (online play). Never hurts anyone.
func replay_shot(shooter: Actor, ws: WeaponState, origin: Vector3, dir: Vector3, muzzle: Vector3, spread_deg: float) -> void:
	fire(shooter, ws, origin, dir, muzzle, spread_deg, "visual")


## Host: apply a hit a guest's own attack landed, as if the host's copy of that shot had hit.
func apply_claim(c: Dictionary, attacker: Actor) -> void:
	_auth = "full"
	var target: Actor = c.target
	apply_damage(target, attacker, c.dmg, c.head, c.point, c.weapon, c.dir)
	var kv: Vector3 = c.kv
	if kv.length_squared() > 0 and target.alive:
		_kick(target, kv.x, kv.y, kv.z, kv.y if kv.y > 0 else 0.0)


## Guest: the host says this toy was popped (the score and respawn come in the snapshot).
func pop_remote(victim: Actor, killer, weapon: String, head: bool) -> void:
	if victim.alive:
		victim.alive = false
		victim.health = 0
		victim.despawn()
		fx.break_apart(victim.pos, victim.def.colors, reduced_motion)
		audio.eliminated(victim.pos + Vector3(0, 1, 0))
	events.emit("kill", {"killer": killer, "victim": victim, "weapon": weapon, "head": head, "time": now})


func _flush_claims() -> void:
	if _pending.is_empty():
		return
	for c in _pending.values():
		if on_claim.is_valid():
			on_claim.call(c)
	_pending.clear()


## Add knockback to a toy. `min_vy` pops the toy up to at least that vertical speed. Whoever runs that
## toy's movement gets it: this game (bots, solo, a guest's own toy), the host's `on_remote_kick` for a
## guest's toy, or the claim sent to the host.
func _kick(a: Actor, vx: float, vy: float, vz: float, min_vy := 0.0) -> void:
	if _auth == "visual":
		return
	if _auth == "claims" and a != local_mover:
		var c = _pending.get(a)
		if c != null:
			var kv: Vector3 = c.kv
			kv.x += vx
			kv.z += vz
			kv.y = maxf(kv.y + vy, min_vy)
			c.kv = kv
		return
	if _auth == "full" and on_remote_kick.is_valid() and on_remote_kick.call(a, Vector3(vx, vy, vz), min_vy):
		return
	a.vel.x += vx
	a.vel.z += vz
	a.vel.y = maxf(a.vel.y + vy, min_vy) if min_vy > 0 else a.vel.y + vy


func _falloff(cfg: Dictionary, dist: float) -> float:
	if dist <= cfg.effectiveRange:
		return 1.0
	if dist >= cfg.falloffEnd:
		return cfg.minDamageMult
	var t: float = (dist - cfg.effectiveRange) / (cfg.falloffEnd - cfg.effectiveRange)
	return 1 + (cfg.minDamageMult - 1) * t


## Nearest character hit along a segment (excluding shooter + already-hit). Returns {actor, t, head} or {}.
func _trace_actors(o: Vector3, d: Vector3, max_t: float, shooter, inflate: float, skip := {}) -> Dictionary:
	var best := {}
	for a in actors.call():
		if not a.alive or a == shooter or skip.has(a.id):
			continue
		if shooter and shooter.team >= 0 and a.team == shooter.team:
			continue  # no friendly fire: shots pass through teammates
		var proj: float = (a.chest_pos() - o).dot(d)
		if proj < -1.5 or proj > max_t + 1.5:
			continue
		var hb: Dictionary = a.def.hitbox
		var th := U.ray_sphere(o, d, a.head_pos(), hb.headR + inflate, max_t)
		var seg: Array = a.body_segment()
		var tb := U.ray_capsule(o, d, seg[0], seg[1], hb.bodyR + inflate, max_t)
		var t := -1.0
		var head := false
		if th >= 0 and (tb < 0 or th <= tb + 0.05):
			t = th
			head = true
		elif tb >= 0:
			t = tb
		if t >= 0 and (best.is_empty() or t < best.t):
			best = {"actor": a, "t": t, "head": head}
	return best


func _hitscan(shooter: Actor, cfg: Dictionary, origin: Vector3, d: Vector3, muzzle: Vector3, power: float) -> void:
	var max_range := float(cfg.get("maxRange", 220.0))
	var world := phys.raycast(origin, d, max_range)
	var wt: float = world.dist if not world.is_empty() else max_range
	var hit := _trace_actors(origin, d, wt, shooter, 0)
	var shield := barriers.trace(origin, d, hit.t if not hit.is_empty() else wt, shooter)
	if not shield.is_empty():
		hit = {}
	var ht: float = hit.t if not hit.is_empty() else wt
	var end: Vector3 = origin + d * (shield.t if not shield.is_empty() else ht)
	var tr: String = cfg.projectile.get("tracer", "pellet")
	var tc: String = cfg.colors.tracer
	if tr == "precision":
		fx.tracer(muzzle, end, tc, 0.06, 0.45)
		fx.tracer(muzzle, end, "#ffffff", 0.02, 0.3)
	elif tr == "heavy":
		fx.tracer(muzzle, end, tc, 0.05, 0.05, minf(0.08, ht / 260))
	elif tr == "ember":
		fx.tracer(muzzle, end, tc, 0.035, 0.06, minf(0.07, ht / 260))
		if randf() < 0.35:
			fx.glow.emit(muzzle.lerp(end, randf() * 0.6), Vector3(U.rand(-0.5, 0.5), U.rand(0.3, 1.2), U.rand(-0.5, 0.5)), U.col(U.pick(["#ff7a1a", "#ffb347", "#ff3b1f"])), U.rand(0.05, 0.1), U.rand(0.15, 0.3), {"gravity": -1})
	elif tr == "flame":
		# a stream of fire: hot sparks all along the way, no line
		for i in 5:
			var along := randf() * minf(ht, 10.0)
			fx.glow.emit(muzzle.lerp(end, along / maxf(muzzle.distance_to(end), 0.1)), d * U.rand(2.0, 5.0) + Vector3(U.rand(-0.6, 0.6), U.rand(0.2, 1.0), U.rand(-0.6, 0.6)), U.col(U.pick(["#ff6b2b", "#ffb347", "#ffd23f", "#d62828"])), U.rand(0.1, 0.22), U.rand(0.2, 0.4), {"gravity": -1.5, "drag": 1})
	elif tr == "buzz":
		fx.tracer(muzzle, end, tc, 0.03, 0.03, minf(0.06, ht / 300))
	else:
		fx.tracer(muzzle, end, tc, 0.045, 0.04, minf(0.09, ht / 240))
	if not shield.is_empty():
		_hit_barrier(shield.b, end, cfg.damage * _falloff(cfg, shield.t) * power)
	elif not hit.is_empty():
		shooter.shots_hit += 1
		var dmg: float = cfg.damage * (cfg.headMult if hit.head else 1.0) * _falloff(cfg, hit.t) * power
		var target: Actor = hit.actor
		apply_damage(target, shooter, dmg, hit.head, end, cfg.id, d)
		if cfg.has("knockback") and target.alive:
			# heavy rounds shove the target back along the shot and pop them off the ground a little
			var k: float = cfg.knockback * _falloff(cfg, hit.t)
			var flat := Vector3(d.x, 0, d.z).normalized()
			_kick(target, flat.x * k, 0, flat.z * k, 3)
	elif not world.is_empty():
		_world_impact(world, cfg, d)
		_hit_piece(world, cfg.damage * _falloff(cfg, world.dist) * power)


## A shot, dart or punch hit a breakable piece.
func _hit_piece(world: Dictionary, dmg: float) -> void:
	if world.is_empty() or destruction == null:
		return
	var id := destruction.piece_of(world.collider)
	if id >= 0:
		_piece_hit(id, dmg, "bullet", world.point, world.normal)


## Damage a piece the way the current shot's authority allows: replays only show chips, a guest's own hits are
## claimed (the host decides), everything else is applied here.
func _piece_hit(id: int, dmg: float, kind: String, point: Vector3, normal: Vector3, by: Actor = null) -> void:
	match _auth:
		"visual":
			destruction.hit_fx(id, point, normal)
		"claims":
			destruction.hit_fx(id, point, normal)
			if on_piece_claim.is_valid():
				on_piece_claim.call(id, dmg, kind)
		_:
			destruction.last_by = by
			destruction.damage(id, dmg, kind, point, normal)


func _hit_barrier(b: Dictionary, point: Vector3, dmg: float) -> void:
	barriers.damage(b, dmg)
	fx.hit_spark(point, "#bdeeff", true, false)
	if randf() < 0.5:
		audio.zap(point)


func _world_impact(hit: Dictionary, cfg: Dictionary, d: Vector3) -> void:
	if hit.dynamic_body:
		(hit.dynamic_body as RigidBody3D).apply_impulse(Vector3(d.x * 0.6, d.y * 0.6 + 0.2, d.z * 0.6), hit.point - (hit.dynamic_body as RigidBody3D).global_position)
	var big: bool = cfg.id in ["thunderspring", "walloper"]
	fx.impact(hit.point, hit.normal, hit.mat, {"big": big})
	if randf() < 0.7 or big:
		audio.impact(hit.mat, hit.point, 1.5 if big else 0.8)


func _spawn_projectile(shooter: Actor, cfg: Dictionary, origin: Vector3, d: Vector3, muzzle: Vector3, power: float, charge := 1.0, auth := "full") -> void:
	var spec: Dictionary = cfg.projectile
	var p = null
	for x in _projectiles:
		if not x.active and x.visual == spec.visual:
			p = x
			break
	if p == null:
		return
	_last_spawned = p
	p.active = true
	p.auth = auth
	p.stuck = false
	p.born = now
	p.pos = origin
	p.prev = origin
	var speed: float = cfg.charge.minSpeed + (cfg.charge.maxSpeed - cfg.charge.minSpeed) * charge if cfg.has("charge") else spec.speed
	p.vel = d * (speed * (U.rand(0.85, 1.1) if spec.visual == "bubble" else 1.0))
	p.charge = charge
	p.offset = muzzle - origin
	p.gravity = spec.gravity
	p.drag = spec.get("drag", 0.0)
	p.radius = spec.radius
	p.life = spec.life
	p.shooter = shooter
	p.cfg = cfg
	p.traveled = 0.0
	p.bounces = 0
	p.hits = {}
	p.back = false
	p.power = power * (pow(charge, cfg.charge.curve) if cfg.has("charge") else 1.0)
	match spec.visual:
		"arrow", "harpoon": p.color = cfg.colors.accent
		"tknife": p.color = "#e8edf3"
		"cannonball": p.color = "#555566"
		"yoyo": p.color = cfg.colors.main
		"crayon": p.color = U.pick(PAINT)
		"firework": p.color = U.pick(FIREWORKS)
		"gumball": p.color = U.pick(["#ff4d6d", "#4cc9f0", "#ffd23f", "#80ed99", "#c77dff", "#ff9f1c"])
		"bubble": p.color = U.pick(["#e0aaff", "#9be7ff", "#ffc6ff", "#caffbf"])
		_: p.color = cfg.colors.tracer
	if spec.visual == "slug":
		# the sniper streak: a bright line from the barrel down the line of fire (the round itself drops a touch)
		var reach := phys.ray_dist(origin, d, 220.0)
		var end := origin + d * (reach if reach != INF else 220.0)
		fx.tracer(muzzle, end, cfg.colors.tracer, 0.05, 0.35)
		fx.tracer(muzzle, end, "#ffffff", 0.018, 0.25)
	var col: String = ("#ff7a1a" if randf() < 0.5 else "#2f6fe0") if spec.visual == "dart" else p.color
	_color(_buf[spec.visual], p.idx, U.col(col))
	var vmm: MultiMesh = _mm[spec.visual]
	vmm.visible_instance_count = maxi(vmm.visible_instance_count, p.idx + 1)
	p.whistle = audio.whistle(origin) if spec.visual == "crayon" else null
	if spec.visual == "yoyo":
		var cord := {"from": shooter, "to": null, "end": origin, "t": 0.0, "life": 9.0, "proj": p, "born": now, "rope": true}
		_chains.append(cord)
		p.rope = cord
	if spec.visual == "harpoon":
		# the line pays out behind it (and reels the toy in on a hit: see _hook)
		var rope := {"from": shooter, "to": null, "end": origin, "t": 0.0, "life": 9.0, "proj": p, "born": now, "rope": true}
		_chains.append(rope)
		p.rope = rope


func update(dt: float) -> void:
	barriers.update(dt, now)
	_update_fires(dt)
	_update_burns(dt)
	_update_deployed(dt)
	_update_smokes(dt)
	_update_sonars()
	_update_alight(dt)
	_update_floats(dt)
	_update_marks()
	_update_chains(dt)
	_update_vortices(dt)
	# arrows stuck in walls fade away
	var stuck_dirty := false
	var stuck_top := 0
	for i in STUCK:
		if _stuck_life[i] <= 0:
			continue
		_stuck_life[i] -= dt
		if _stuck_life[i] <= 0:
			_hide(_stuck_buf, i)
			stuck_dirty = true
		else:
			stuck_top = i + 1
	if stuck_dirty:
		_stuck.buffer = _stuck_buf
		_stuck.visible_instance_count = stuck_top
	var top := {}
	for p in _projectiles:
		if not p.active:
			continue
		var buf: PackedFloat32Array = _buf[p.visual]
		_dirty[p.visual] = true
		_auth = p.auth
		if p.stuck:
			# a mine on the ground / a wall: arm, then go off when an enemy comes close (or when it times out)
			p.life -= dt
			p.arm -= dt
			var boom: bool = p.life <= 0
			if p.cfg.has("remote"):
				if boom:
					# never blown: it fizzles out
					p.stuck = false
					p.active = false
					fx.soft.emit(p.pos, Vector3(0, 0.6, 0), Color("#9a9a9a"), 0.5, 0.8, {"grow": 1.5, "alpha": 0.5})
					_hide(buf, p.idx)
					continue
			elif p.cfg.has("drill"):
				# drilling: sparks, then the blast
				boom = boom or p.arm <= 0
				if p.cfg.drill.get("sparks", true) and randf() < 0.6:
					fx.glow.emit(p.pos + p.normal * 0.1, p.normal * U.rand(1, 3) + Vector3(U.rand(-1.5, 1.5), U.rand(0, 2), U.rand(-1.5, 1.5)), U.col(U.pick(["#ffd23f", "#ffb347", "#ffffff"])), U.rand(0.06, 0.12), U.rand(0.15, 0.3), {"gravity": 8})
			elif p.arm <= 0 and not boom and p.shooter:
				for o in actors.call():
					if o.alive and o != p.shooter and p.shooter.is_enemy(o) and (o.pos + Vector3(0, 0.6, 0)).distance_to(p.pos) < p.cfg.mine.trigger:
						boom = true
						break
			if boom:
				p.stuck = false
				p.active = false
				explode(p.pos, p.normal, p, null)
				_hide(buf, p.idx)
				continue
			var blink := 1.0 if p.arm <= 0 and fmod(now, 1.0) < 0.12 else 0.0
			if p.cfg.has("drill") and not p.cfg.drill.get("sparks", true):
				# a sticky bomb: beeps faster as the fuse runs down
				var rate := 2.0 + (1.0 - clampf(p.arm / float(p.cfg.drill.delay), 0, 1)) * 10.0
				blink = 1.0 if fmod(now * rate, 1.0) < 0.35 else 0.0
			_color(buf, p.idx, U.col(p.color).lerp(Color("#ff4d6d"), blink))
			var spin := Basis(Vector3.FORWARD, now * 25.0) if p.cfg.has("drill") and p.cfg.drill.get("sparks", true) else Basis()
			_write(buf, p.idx, Transform3D(_face(-p.normal if p.cfg.has("drill") else p.normal) * spin, p.pos))
			top[p.visual] = maxi(top.get(p.visual, 0), p.idx + 1)
			continue
		p.prev = p.pos
		var vel: Vector3 = p.vel
		vel.y -= p.gravity * dt
		if p.drag:
			vel *= maxf(0, 1 - p.drag * dt)
		if p.cfg.projectile.has("homing"):
			vel = _hunt(p, vel, dt)
		p.vel = vel
		var step := vel * dt
		var seg_len := step.length()
		p.life -= dt
		var done := false
		var cfg: Dictionary = p.cfg
		if p.visual == "yoyo":
			done = _move_yoyo(p, step)
		elif seg_len > 1e-5:
			var d := step / seg_len
			var prev: Vector3 = p.prev
			var world := phys.raycast(prev, d, seg_len + p.radius)
			var wt: float = world.dist if not world.is_empty() else INF
			var young: bool = p.traveled < float(cfg.projectile.get("minTravel", 0.0))  # a firework that has not armed yet
			var hit := {} if young or cfg.has("mine") or cfg.has("drill") or cfg.has("remote") else _trace_actors(prev, d, minf(seg_len, wt), p.shooter, p.radius, p.hits)
			var shield := barriers.trace(prev, d, minf(minf(seg_len + p.radius, wt), hit.t if not hit.is_empty() else INF), p.shooter)
			if young and not shield.is_empty():
				_bounce(p, prev + d * shield.t, shield.get("n", shield.b.normal), d)
			elif not shield.is_empty():
				var point: Vector3 = prev + d * shield.t
				p.pos = point
				if cfg.has("explosion"):
					var bn: Vector3 = shield.get("n", shield.b.normal)
					var sg := signf(-d.dot(bn))
					explode(point, bn * (sg if sg != 0 else 1.0), p, null)
				else:
					_hit_barrier(shield.b, point, cfg.damage * p.power)
				done = true
			elif not hit.is_empty() and hit.t <= wt and p.bounces == 0 and cfg.projectile.get("bounceFirst", false):
				# a gumball has not bounced yet: it comes off the toy like off a wall, with a thump
				p.bounces = 1
				apply_damage(hit.actor, p.shooter, 15.0 * p.power, false, prev + d * hit.t, cfg.id, d)
				_bounce(p, prev + d * hit.t, Vector3(-d.x, 0.5, -d.z).normalized(), d)
			elif not hit.is_empty() and hit.t <= wt:
				var target: Actor = hit.actor
				p.hits[target.id] = true
				p.shooter.shots_hit += 1
				var point: Vector3 = prev + d * hit.t
				var dist: float = p.traveled + hit.t
				if cfg.has("explosion"):
					apply_damage(target, p.shooter, cfg.damage * p.power, false, point, cfg.id, d)
					explode(point, -d, p, null if cfg.get("gadget", false) else target)  # a grenade's blast also hits the toy it struck
				else:
					var dmg: float = cfg.damage * (cfg.headMult if hit.head else 1.0) * _falloff(cfg, dist) * p.power
					apply_damage(target, p.shooter, dmg, hit.head, point, cfg.id, d)
					if p.visual == "bubble":
						fx.bubble_burst(point, p.color)
					if p.visual == "bolt":
						fx.energy_hit(point, cfg.colors.glow)
					if p.visual == "arrow" and p.charge > 0.85:
						_kick(target, d.x * 2.5, d.y * 2.5, d.z * 2.5)
					if p.visual == "harpoon":
						_rope_done(p, target)
						fx.hit_spark(point, cfg.colors.glow, false, true)
				done = true
			elif not world.is_empty() and (young or p.bounces < int(cfg.projectile.get("bounce", 0))):
				p.bounces += 1
				_bounce(p, world.point, world.normal, d)
			elif not world.is_empty() and cfg.has("remote"):
				# a Remote Charge sticks and waits for its owner's word
				p.pos = world.point + world.normal * 0.05
				p.normal = world.normal
				p.vel = Vector3.ZERO
				p.stuck = true
				p.arm = 0.0
				p.life = cfg.remote.life
				audio.impact("metal", p.pos, 0.7)
			elif not world.is_empty() and (cfg.has("mine") or cfg.has("drill")):
				# a mine sticks where it lands; a drill bites into what it hits
				p.pos = world.point + world.normal * (0.05 if cfg.has("mine") else -0.1)
				p.normal = world.normal
				p.vel = Vector3.ZERO
				p.stuck = true
				p.arm = cfg.drill.delay if cfg.has("drill") else cfg.mine.arm
				p.life = cfg.drill.delay + 0.5 if cfg.has("drill") else cfg.mine.life
				if cfg.has("drill"):
					audio.impact("metal", p.pos, 1.5 if cfg.drill.get("sparks", true) else 0.8)
			elif not world.is_empty():
				p.pos = world.point
				if cfg.has("explosion"):
					explode(world.point, world.normal, p, null)
				elif p.visual == "bubble":
					fx.bubble_burst(world.point, p.color)
					if randf() < 0.4:
						audio.bubble_pop(world.point)
				elif p.visual == "bolt":
					fx.energy_hit(world.point, cfg.colors.glow)
					fx.impacts.add(world.point, world.normal, 0.3, "#3a1b5c", 6, 0.5)
					if randf() < 0.5:
						audio.zap(world.point)
				elif p.visual == "harpoon":
					audio.impact("metal", world.point, 1.1)
					fx.impact(world.point, world.normal, world.mat, {"decal": true})
				elif p.visual == "arrow":
					_stick_arrow(world.point, d, p.color)
					audio.impact(world.mat, world.point, 0.7)
					fx.impact(world.point, world.normal, world.mat, {"decal": false})
				else:
					_world_impact(world, cfg, d)
				if not cfg.has("explosion"):
					_hit_piece(world, cfg.damage * p.power)
				if world.dynamic_body and not cfg.has("explosion"):
					var rb: RigidBody3D = world.dynamic_body
					rb.apply_impulse(Vector3(d.x * 0.4, 0.2, d.z * 0.4), world.point - rb.global_position)
				done = true
			else:
				p.pos += step
				p.traveled += seg_len
				if p.traveled >= float(cfg.projectile.get("maxTravel", INF)):
					p.life = 0.0  # as far as the fuse goes: it bursts where it is
				if p.visual == "firework":
					var tail: Vector3 = p.pos - d * 0.35
					for i in (2 if randf() < 0.5 else 1):
						fx.glow.emit(tail, -d * U.rand(1, 3) + Vector3(U.rand(-0.8, 0.8), U.rand(-0.8, 0.8), U.rand(-0.8, 0.8)), U.col(U.pick(["#fff2b0", "#ffb347", p.color])), U.rand(0.05, 0.13), U.rand(0.15, 0.4), {"gravity": 5, "drag": 1})
		if not done and p.life <= 0:
			if p.visual == "bubble":
				fx.bubble_burst(p.pos, p.color)
			if cfg.has("explosion") and not cfg.has("mine") and not cfg.has("drill") and not cfg.has("remote"):
				explode(p.pos, Vector3.UP, p, null)
			done = true
		if p.whistle:
			p.whistle.move(p.pos)
		if done:
			p.active = false
			if p.visual == "harpoon":
				_rope_done(p, null)
			elif p.visual == "yoyo" and p.get("rope") != null:
				p.rope.proj = null
				p.rope.life = 0.0
				p.rope = null
			if p.whistle:
				p.whistle.stop()
			p.whistle = null
			_hide(buf, p.idx)
			continue
		# visual: converge from muzzle to the true path, stretch along velocity for a motion trail
		p.offset *= maxf(0, 1 - dt * 14)
		var sp := vel.length()
		var stretch := 1.0
		match p.visual:
			"arrow", "harpoon": stretch = 1.0
			"bubble": stretch = 1 + minf(0.4, sp * 0.004)
			"bolt": stretch = 1 + minf(3, sp * 0.02)
			"slug", "bullet": stretch = 1 + minf(6, sp * 0.02)
			"bigslug": stretch = 1 + minf(1.0, sp * 0.006)
			"tknife", "cannonball", "yoyo", "firework", "gumball": stretch = 1.0
			_: stretch = 1 + minf(1.2, sp * 0.008)
		var sz := U.rand(0.9, 1.1) if p.visual == "bubble" else 1.0
		var b := _face(vel / maxf(1e-4, sp)).scaled_local(Vector3(sz, sz, stretch * sz))
		if p.visual == "yoyo":
			b = b * Basis(Vector3.RIGHT, (now - float(p.born)) * 40.0)
		if p.visual == "tknife":
			b = b * Basis(Vector3.RIGHT, (now - float(p.born)) * 28.0)
		_write(buf, p.idx, Transform3D(b, (p.pos as Vector3) + (p.offset as Vector3)))
		top[p.visual] = maxi(top.get(p.visual, 0), p.idx + 1)
	for k in _dirty:
		if _dirty[k]:
			(_mm[k] as MultiMesh).buffer = _buf[k]
			_dirty[k] = false
		# only draw the slots in use (idle pool slots would still cost vertex work)
		(_mm[k] as MultiMesh).visible_instance_count = top.get(k, 0)
	_auth = "full"
	_flush_claims()


## Foxfires: hang in their ring a moment, then turn on the nearest enemy they can see.
func _hunt(p: Dictionary, vel: Vector3, dt: float) -> Vector3:
	if randf() < dt * 45:
		fx.glow.emit(p.pos, Vector3(U.rand(-0.4, 0.4), U.rand(0.2, 1.2), U.rand(-0.4, 0.4)), U.col(p.cfg.projectile.trail), U.rand(0.16, 0.34), U.rand(0.2, 0.45), {"grow": -0.4})
	if now - float(p.born) < 0.22 or p.shooter == null:
		return vel
	var best := float(p.cfg.projectile.homing)
	var at := Vector3.INF
	for a in actors.call():
		if a.alive and p.shooter.is_enemy(a) and not a.cloaked:
			var d: float = a.chest_pos().distance_to(p.pos)
			if d < best and phys.los(p.pos, a.chest_pos(), true):
				best = d
				at = a.chest_pos()
	if at == Vector3.INF:
		return vel
	var want: Vector3 = (at - (p.pos as Vector3)).normalized()
	return vel.normalized().lerp(want, clampf(9.0 * dt, 0, 1)).normalized() * vel.length()


## The Fox Lamp's beam: everyone along the line (not through walls), then their flame goes off a moment later.
func _fox_beam(shooter: Actor, cfg: Dictionary, origin: Vector3, dir: Vector3, auth: String) -> void:
	var reach := minf(float(cfg.beam.range), phys.ray_dist(origin, dir, float(cfg.beam.range), true))
	var from := origin + Vector3(0, -0.25, 0)
	fx.tracer(from, origin + dir * reach, "#4cc9f0", float(cfg.beam.radius) * 0.22, 0.32)
	fx.tracer(from, origin + dir * reach, "#ffffff", float(cfg.beam.radius) * 0.09, 0.26)
	for i in int(reach * 5.0):
		fx.glow.emit(from + dir * (0.8 + i * 0.2), Vector3(U.rand(-1, 1), U.rand(0.4, 2.4), U.rand(-1, 1)), U.col(U.pick(["#4cc9f0", "#4361ee", "#9be7ff"])), U.rand(0.25, 0.6), U.rand(0.3, 0.6), {"grow": -0.5})
	fx.flash_light(origin + dir * minf(3.0, reach), "#4cc9f0", 60, 0.25, 8.0)
	audio.zap(origin)
	_auth = auth
	for a in actors.call():
		if not a.alive or not shooter.is_enemy(a):
			continue
		var c: Vector3 = a.chest_pos()
		var t := clampf((c - origin).dot(dir), 0.0, reach)
		if c.distance_to(origin + dir * t) > float(cfg.beam.radius) + float(a.def.hitbox.bodyR) or not phys.los(origin, c, true):
			continue
		if not barriers.between(origin, c, shooter).is_empty():
			continue
		apply_damage(a, shooter, float(cfg.damage), false, c, cfg.id, dir)
		_light_up(a, shooter)
	_hit_piece(phys.raycast(origin, dir, float(cfg.beam.range)), float(cfg.damage))
	_auth = "full"
	_flush_claims()


## Blue flame on someone the Fox Lamp hit: it goes off a moment later.
var _alight: Array = []
func _light_up(target: Actor, by: Actor) -> void:
	_alight.append({"at": now + float(Cfg.MELEE.foxLamp.after.delay), "target": target, "by": by, "auth": _auth})


func _update_alight(dt: float) -> void:
	if _alight.is_empty():
		return
	for e in _alight:
		if e.target.alive and randf() < dt * 30:
			fx.glow.emit(e.target.chest_pos() + Vector3(U.rand(-0.3, 0.3), U.rand(-0.4, 0.4), U.rand(-0.3, 0.3)), Vector3(0, U.rand(0.8, 1.8), 0), Color("#4cc9f0"), U.rand(0.15, 0.3), 0.35, {"grow": -0.4})
		if now >= e.at and e.target.alive:
			_auth = e.auth
			fx.energy_hit(e.target.chest_pos(), "#4cc9f0")
			apply_damage(e.target, e.by, float(Cfg.MELEE.foxLamp.after.damage), false, e.target.chest_pos(), "foxLamp", Vector3.UP)
	_auth = "full"
	_flush_claims()
	_alight = _alight.filter(func(e): return now < e.at and e.target.alive)


## Glance off a surface and keep most of the speed (fireworks that have not armed yet).
func _bounce(p: Dictionary, at: Vector3, normal: Vector3, d: Vector3) -> void:
	var n := normal if normal.dot(d) < 0 else -normal
	p.traveled += (p.pos as Vector3).distance_to(at)
	p.pos = at + n * (float(p.radius) + 0.02)
	p.vel = (p.vel as Vector3).bounce(n) * 0.62
	audio.impact("plastic", at, 1.3)


## Yo-Yo Slinger: out to `boomerang.range` (or the first wall), then home to the hand. It passes through toys, and
## can hit each one once on the way out and once on the way back. True = it's caught.
func _move_yoyo(p: Dictionary, step: Vector3) -> bool:
	var cfg: Dictionary = p.cfg
	var shooter: Actor = p.shooter
	if shooter == null or not shooter.alive:
		return true
	if p.back:
		var home := shooter.chest_pos() - (p.pos as Vector3)
		if home.length() < maxf(0.8, step.length()):
			return true
		p.vel = home.normalized() * float(cfg.projectile.speed)
		step = home.normalized() * step.length()
	var seg := step.length()
	if seg < 1e-5:
		return false
	var d := step / seg
	var prev: Vector3 = p.pos
	var wt := INF
	if not p.back:
		var world := phys.raycast(prev, d, seg + p.radius)
		if not world.is_empty():
			wt = world.dist
			_hit_piece(world, cfg.damage * p.power)
			audio.impact(world.mat, world.point, 0.6)
	var hit := _trace_actors(prev, d, minf(seg, wt), shooter, p.radius, p.hits)
	var shield := barriers.trace(prev, d, minf(minf(seg + p.radius, wt), hit.t if not hit.is_empty() else INF), shooter)
	if not shield.is_empty():
		_hit_barrier(shield.b, prev + d * shield.t, cfg.damage * p.power)
		wt = 0.0
	elif not hit.is_empty():
		var target: Actor = hit.actor
		p.hits[target.id] = true
		shooter.shots_hit += 1
		apply_damage(target, shooter, cfg.damage * p.power, false, prev + d * hit.t, cfg.id, d)
	if wt == INF:
		p.pos = prev + step
		p.traveled += seg
	if not p.back and (wt != INF or p.traveled >= float(cfg.boomerang.range)):
		p.back = true
		p.hits = {}
	return false


func explode(point: Vector3, normal: Vector3, p: Dictionary, direct) -> void:
	var ex: Dictionary = p.cfg.explosion
	var center := point + normal * 0.25
	var gadget: bool = p.cfg.get("gadget", false)
	var stars: bool = ex.get("stars", false)
	var colors := [p.color, "#fff2b0", "#ffffff", U.pick(FIREWORKS)] if stars else ["#ffb347", "#ff6b2b", "#fff1c1", "#4a4a4a"] if gadget else [p.color, U.pick(PAINT), U.pick(PAINT), "#ffffff"]
	if ex.has("glitch"):
		colors = ["#b388ff", "#4cc9f0", "#ffffff", "#7b2cbf"]
	elif ex.has("flash"):
		colors = ["#ffffff", "#fff8d6", "#ffffff", "#d0d0d0"]
	if ex.has("patch") or ex.has("sonar") or ex.has("vanish") or ex.has("float"):
		colors = [p.cfg.colors.main, p.cfg.colors.glow, p.cfg.colors.accent, p.cfg.colors.main]
	# anything that really blows up looks like it: fire and smoke, as wide as the blast
	var fiery: bool = float(ex.get("maxDamage", 0.0)) > 0 and not ex.has("glitch") and not ex.has("shove")
	var in_air: bool = stars and float(p.get("life", 1.0)) <= 0  # its fuse ran out: there is no surface to mark
	var quiet: bool = ex.has("sonar") or ex.has("vanish") or ex.has("float")  # it opens, it does not blow up
	var foxfire: bool = p.cfg.get("id", "") == "foxFires"
	if foxfire:
		# a lick of blue flame, not a grenade
		fx.energy_hit(center, "#4cc9f0")
		for i in 14:
			fx.glow.emit(center, Vector3(U.rand(-2.2, 2.2), U.rand(0.4, 3.4), U.rand(-2.2, 2.2)), U.col(U.pick(["#4cc9f0", "#4361ee", "#9be7ff", "#ffffff"])), U.rand(0.22, 0.5), U.rand(0.25, 0.55), {"grow": -0.6, "drag": 2.0})
	elif quiet:
		fx.energy_hit(center, p.cfg.colors.glow)
	elif stars:
		fx.star_burst(center, float(ex.radius), p.color, U.pick(FIREWORKS), reduced_motion)
	else:
		fx.explosion(center, normal, colors, reduced_motion, float(ex.radius) * 0.8 if fiery else 0.0)
	if in_air:
		pass
	elif (gadget and not foxfire and not ex.has("glitch") and not ex.has("flash") and float(ex.get("maxDamage", 0.0)) > 0) or stars:
		fx.impacts.add(point, normal, ex.radius * 0.45, "#1b1b1b", 20, 0.8)  # scorch mark
	elif not ex.has("patch") and not gadget:
		fx.paint_splat(point, normal, p.color, 2.6)
	# extra paint splats on nearby surfaces
	for i in (0 if gadget or stars else 5):
		var d := Vector3(U.rand(-1, 1), U.rand(-1, 0.4), U.rand(-1, 1)).normalized()
		var h := phys.raycast(center, d, ex.radius)
		if not h.is_empty():
			fx.paint_splat(h.point, h.normal, U.pick([p.color] + PAINT), U.rand(0.8, 1.6))
	if stars:
		audio.firework(center)
	if quiet or foxfire:
		audio.zap(center)
	else:
		audio.explosion(center)
	if bricks and not quiet:
		bricks.blast(center, ex.radius, 3.2)
	if destruction:
		for e in destruction.blast_hits(center, ex.radius, ex.get("pieceDamage", ex.maxDamage * BLAST_STRUCT) * p.power):
			_piece_hit(e.id, e.dmg, "blast", e.point, e.normal, p.shooter)
	var shooter: Actor = p.shooter
	for a in actors.call():
		if not a.alive or a == direct:
			continue
		if a != shooter and shooter.team >= 0 and a.team == shooter.team:
			continue
		var h: Vector3 = a.chest_pos()
		var dist := h.distance_to(center)
		if dist > ex.radius + 0.4:
			continue
		if not phys.los(center, h, true):
			continue
		var f := 1.0 if ex.get("flat", false) else maxf(0, 1 - maxf(0, dist - 0.4) / ex.radius)
		var wall := barriers.between(center, h, shooter)
		if not wall.is_empty():
			barriers.damage(wall.b, ex.maxDamage * f * p.power * 0.5)
			continue
		var dmg: float = ex.maxDamage * f * p.power
		if ex.has("edgeDamage"):
			# steep: full at the heart, `edgeDamage` at the rim
			dmg = lerpf(ex.edgeDamage, ex.maxDamage, pow(clampf(f, 0.0, 1.0), ex.curve)) * p.power
		if a == shooter:
			dmg *= ex.selfDamageMult
		if dmg < 1:
			continue
		apply_damage(a, shooter, dmg, false, h, p.cfg.id, (h - center).normalized())
		# knockback
		var push := Vector3(h.x - center.x, 0.6, h.z - center.z).normalized() * (6 * f)
		_kick(a, push.x, push.y, push.z)
	if not quiet:
		events.emit("explosion", {"pos": center, "radius": ex.radius})
	if ex.has("shove"):
		_shove(center, ex.radius, ex.shove.push, ex.shove.lift)
	if ex.has("smoke"):
		_smokes.append({"pos": center + Vector3(0, 1.0, 0), "r": float(ex.smoke.radius), "until": now + float(ex.smoke.time)})
	if ex.has("foam"):
		_foam(shooter, ex.foam, center, p.cfg.colors)
	elif float(ex.get("maxDamage", 0.0)) > 0:
		_clear_foam(center, ex.radius)
	if ex.has("flash"):
		_flash_from(center, ex.flash.radius, shooter, "flashbang", true)
	if ex.has("fire"):
		var f: Dictionary = ex.fire
		var ground := phys.raycast(center, Vector3.DOWN, 3.0, true)
		var at: Vector3 = ground.point if not ground.is_empty() else point
		_fires.append({"pos": at, "r": f.radius, "dps": f.dps, "until": now + f.time, "shooter": shooter, "auth": _auth, "tick": 0.0, "wid": p.cfg.id})
		audio.explosion(at)


	if ex.has("patch"):
		var pt: Dictionary = ex.patch
		var under := phys.raycast(center, Vector3.DOWN, 4.0, true)
		_add_patch(shooter, p.cfg.id, under.point if not under.is_empty() else point, now + float(pt.time), _auth)
	if ex.has("sonar"):
		_sonars.append({"pos": center, "owner": shooter, "next": now, "left": int(ex.sonar.pulses), "cfg": ex.sonar})
	if ex.has("vanish"):
		for a in actors.call():
			if a.alive and (a == shooter or (shooter.team >= 0 and a.team == shooter.team)) and a.chest_pos().distance_to(center) < float(ex.vanish.radius):
				a.vanish(now, ex.vanish.time)
		for i in 12:
			fx.soft.emit(center + Vector3(U.rand(-1.5, 1.5), U.rand(0, 1.2), U.rand(-1.5, 1.5)), Vector3(U.rand(-2, 2), U.rand(0.2, 1.2), U.rand(-2, 2)), Color("#e6e9ff"), U.rand(1.2, 2.0), U.rand(0.7, 1.2), {"grow": 1.6, "drag": 2.0, "alpha": 0.6})
	if ex.has("float"):
		var under := phys.raycast(center, Vector3.DOWN, 6.0, true)
		_add_float(shooter, under.point if not under.is_empty() else point, now + float(ex.float.time))


## A cloud of gas that hangs where a Stink Bomb burst. It shares the fire patches' clock.
func _add_patch(owner: Actor, gid: String, at: Vector3, until: float, auth: String) -> void:
	var pt: Dictionary = Cfg.GADGETS[gid].explosion.patch
	_fires.append({"pos": at, "r": pt.radius, "h": pt.height, "gas": Cfg.GADGETS[gid].colors, "puff": 0.0, "dps": pt.dps, "until": until, "shooter": owner, "auth": auth, "tick": 0.0, "wid": gid})


## Sonar Balls: every pulse marks the owner's enemies in reach, through walls, and gives away anyone invisible.
func _update_sonars() -> void:
	if _sonars.is_empty():
		return
	var me: Actor = viewer.call() if viewer.is_valid() else null
	for q in _sonars:
		if now < q.next:
			continue
		var so: Dictionary = q.cfg
		q.next += float(so.every)
		q.left -= 1
		fx.pulse_ring(q.pos, float(so.radius), "#48cae4", 0.7)
		audio.sonar(q.pos)
		var owner: Actor = q.owner
		var mine := me != null and (me == owner or (me.team >= 0 and me.team == owner.team))
		for a in actors.call():
			if a.alive and owner.is_enemy(a) and a.chest_pos().distance_to(q.pos) <= float(so.radius):
				a.reveal_at = now
				if mine:
					_mark(a, float(so.mark))
	_sonars = _sonars.filter(func(q): return q.left > 0 and q.owner != null)


## Gravity Cube: a column where nothing weighs anything. Each game floats the toys it moves; the rest follow.
func _add_float(owner: Actor, at: Vector3, until: float) -> void:
	var cfg: Dictionary = Cfg.GADGETS.floatCube
	var fl: Dictionary = cfg.explosion.float
	var node := Node3D.new()
	node.position = at
	add_child(node)
	var cube := Geo.rounded_box(0.34, 0.34, 0.34, 2, 0.05).mesh_instance(Mats.plastic(cfg.colors.main, {"rough": 0.25, "emissive": cfg.colors.glow, "emissive_intensity": 0.8}), Vector3(0, 0.7, 0))
	node.add_child(cube)
	var field := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = fl.radius
	cyl.bottom_radius = fl.radius
	cyl.height = fl.height
	cyl.cap_top = false
	cyl.cap_bottom = false
	cyl.radial_segments = 40
	cyl.rings = 1
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/fx/float_field.gdshader")
	m.set_shader_parameter("tint", U.col(cfg.colors.glow))
	cyl.material = m
	field.mesh = cyl
	field.position.y = float(fl.height) / 2
	field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(field)
	_floats.append({"pos": at, "r": float(fl.radius), "top": at.y + float(fl.height), "until": until, "node": node, "cube": cube, "mat": m, "owner": owner})


func _update_floats(dt: float) -> void:
	if _floats.is_empty():
		return
	var keep := []
	for z in _floats:
		var left: float = float(z.until) - now
		if left <= 0:
			(z.node as Node).queue_free()
			continue
		keep.append(z)
		var at: Vector3 = z.pos
		(z.cube as Node3D).rotate(Vector3(0.4, 1, 0.2).normalized(), dt * 2.4)
		(z.mat as ShaderMaterial).set_shader_parameter("strength", clampf(left * 1.5, 0, 1))
		if randf() < dt * 26:
			var o := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * float(z.r)
			fx.glow.emit(at + Vector3(o.x, 0.1, o.y), Vector3(0, U.rand(2, 4), 0), Color("#c77dff"), U.rand(0.06, 0.14), U.rand(1.0, 1.8))
		for a in actors.call():
			if a.alive and a.zip == null and a.pos.y > at.y - 1.0 and a.pos.y < float(z.top) + 0.5 and Vector2(a.pos.x - at.x, a.pos.z - at.z).length() < float(z.r):
				a.float_until = now + 0.3
				a.float_top = z.top
		if bricks:
			for b in bricks.bodies:
				if b.global_position.distance_to(at) < float(z.r) and b.global_position.y < float(z.top):
					b.apply_central_impulse(Vector3(0, b.mass * 24.0 * dt, 0))
	_floats = keep


## Bug Zapper: the nearest enemy grenade, mine in flight, rocket, firework or arrow is shot down. Every game does it to
## its own copy, the thrower's included, so it never goes off anywhere.
func _update_zapper(d: Dictionary) -> void:
	var cfg: Dictionary = Cfg.GADGETS.bugZapper
	var head: Vector3 = (d.pos as Vector3) + Vector3(0, 1.0, 0)
	(d.head as Node3D).scale = Vector3.ONE * (1.0 + 0.05 * sin(now * 9.0))
	if now < d.next_shot:
		return
	for p in _projectiles:
		if not p.active or p.stuck or p.shooter == null or not d.owner.is_enemy(p.shooter):
			continue
		if not p.cfg.has("explosion") and not p.visual in ["arrow", "tknife"]:
			continue
		var at: Vector3 = p.pos
		if at.distance_to(head) > float(cfg.range) or not phys.los(head, at, true):
			continue
		p.active = false
		if p.whistle:
			p.whistle.stop()
		p.whistle = null
		_hide(_buf[p.visual], p.idx)
		_dirty[p.visual] = true
		fx.tracer(head, at, cfg.colors.glow, 0.07, 0.16)
		fx.energy_hit(at, cfg.colors.glow)
		audio.zap(at)
		d.next_shot = now + float(cfg.gap)
		d.zaps -= 1
		if d.zaps <= 0:
			_undeploy(d)
		return


## Where a Pocket Zipline fired along `dir` would go: {a, b (feet positions), wall}, empty if it cannot.
func zip_spot(owner: Actor, cfg: Dictionary, origin: Vector3, dir: Vector3) -> Dictionary:
	if traversal == null:
		return {}
	var hit := phys.raycast(origin, dir, float(cfg.range), true)
	if hit.is_empty():
		return {}
	var n: Vector3 = hit.normal
	var wall := n.y < 0.6
	var up := Vector3(0, Traversal.CABLE_UP, 0)
	var b: Vector3 = hit.point if not wall else (hit.point as Vector3) + Vector3(n.x, 0, n.z).normalized() * 0.25 - up
	var a := owner.pos
	var line := (b + up) - (a + up)
	if line.length() < float(cfg.minRange):
		return {}
	# the cable needs a clear run, and room above your head
	if not phys.los(a + Vector3(0, 1.0, 0), a + up, true) or not phys.los(a + up, b + up - line.normalized() * 0.4, true):
		return {}
	return {"a": a, "b": b, "wall": wall}


func _hang_zip(owner: Actor, auth: String, spot: Dictionary, until: float) -> void:
	var cfg: Dictionary = Cfg.GADGETS.pocketZip
	for d in _deployed.duplicate():
		if d.owner == owner and d.kind == "zip":
			_undeploy(d)
	var i := traversal.add_line(spot.a, spot.b, spot.wall, cfg.colors.main)
	_deployed.append({"kind": "zip", "owner": owner, "auth": auth, "until": until, "node": Node3D.new(), "body": null, "pos": spot.a, "to": spot.b, "yaw": 1.0 if spot.wall else 0.0, "next_shot": 0.0, "head": null, "line": i})
	audio.zip_grab((spot.a as Vector3) + Vector3(0, 2, 0))


func _cut_zip(d: Dictionary) -> void:
	for a in actors.call():
		if a.zip != null and int(a.zip.line) == int(d.line):
			a.end_zip()
	traversal.remove_line(d.line)


## Throw / place a gadget (auth as for fire(): "" = this game's own, "visual" = someone else's, replayed).
func throw_gadget(shooter: Actor, gid: String, origin: Vector3, dir: Vector3, auth := "") -> void:
	if not Cfg.GADGETS.has(gid):
		return
	if auth == "":
		auth = local_auth
	var cfg: Dictionary = Cfg.GADGETS[gid]
	if auth != "visual" and on_gadget.is_valid():
		on_gadget.call(shooter, gid, origin, dir)
	shooter.reveal_at = now
	if cfg.has("deploy"):
		_deploy(shooter, gid, origin, dir, auth)
		return
	if cfg.has("heal"):
		heal_burst(shooter, auth)
		return
	if cfg.has("beam"):
		_fox_beam(shooter, cfg, origin, dir, auth)
		return
	if cfg.has("swarm"):
		# a ring of them opens round the lamp, and each finds its own way
		_auth = auth
		var side := dir.cross(Vector3.UP).normalized() if absf(dir.y) < 0.99 else Vector3.RIGHT
		for i in int(cfg.swarm):
			var out := side.rotated(dir, i * TAU / int(cfg.swarm))
			_spawn_projectile(shooter, cfg, origin, (dir + (out + Vector3(0, 0.35, 0)) * 0.42).normalized(), origin + out * 0.5, 1.0, 1.0, auth)
		_auth = "full"
		audio.zap(origin)
		return
	if cfg.has("air"):
		_air_blast(shooter, cfg, origin, dir, auth)
		return
	if cfg.has("remote"):
		# a zero direction = the owner pressed the key again: blow the charge that's out (this goes over the
		# network like a throw, so every game blows its copy)
		if dir.length() < 0.01:
			detonate(shooter)
			return
		detonate(shooter, false)  # only one out: an old one just fizzles
	if cfg.has("mine"):
		# only so many mines out at once: the oldest one goes
		var mine := []
		for x in _projectiles:
			if x.active and x.shooter == shooter and x.cfg.get("id", "") == gid:
				mine.append(x)
		if mine.size() >= int(cfg.mine.max):
			mine.sort_custom(func(a, b): return a.born < b.born)
			var old: Dictionary = mine[0]
			old.active = false
			old.stuck = false
			_hide(_buf[old.visual], old.idx)
			_dirty[old.visual] = true
	_auth = auth
	_spawn_projectile(shooter, cfg, origin, dir, origin, 1.0, 1.0, auth)
	_auth = "full"


## The Remote Charge `owner` has out (null if none).
func remote_of(owner: Actor):
	for x in _projectiles:
		if x.active and x.shooter == owner and x.cfg.has("remote"):
			return x
	return null


func has_remote(owner: Actor) -> bool:
	return remote_of(owner) != null


## Blow `owner`'s Remote Charge where it is (boom = false: just remove it).
func detonate(owner: Actor, boom := true) -> void:
	var p = remote_of(owner)
	if p == null:
		return
	p.active = false
	p.stuck = false
	_hide(_buf[p.visual], p.idx)
	_dirty[p.visual] = true
	if boom:
		_auth = p.auth
		explode(p.pos, p.normal, p, null)
		_auth = "full"
		_flush_claims()


## A blinding pop at `at`: enemies within r who can see it are flashed (a 2-point hit carries it, so it goes
## through claims online like any hit). `need_look`: only if they're facing it.
func _flash_from(at: Vector3, r: float, shooter: Actor, wid: String, need_look: bool) -> void:
	fx.glow.emit(at, Vector3.ZERO, Color.WHITE, 9.0, 0.18)
	fx.flash_light(at, "#ffffff", 140, 0.25, r * 1.5)
	audio.zap(at)
	for a in actors.call():
		if not a.alive or a == shooter or not shooter.is_enemy(a):
			continue
		var eye: Vector3 = a.eye_pos()
		if eye.distance_to(at) > r or not phys.los(at, eye, true):
			continue
		if need_look and a.forward().dot((at - eye).normalized()) < -0.2:
			continue  # looking away
		apply_damage(a, shooter, 2.0, false, eye, wid, (eye - at).normalized())


## Health Infuser: heal the user and teammates close by (guests' heals go to the host as claims).
func heal_burst(healer: Actor, auth := "full") -> void:
	var cfg: Dictionary = Cfg.GADGETS.healthInfuser
	var c := healer.chest_pos()
	for i in 24:
		var a := randf() * TAU
		fx.glow.emit(c + Vector3(cos(a), U.rand(-0.6, 0.6), sin(a)) * U.rand(0.3, 1.2), Vector3(0, U.rand(1, 3), 0), U.col(U.pick(["#7dff6b", "#ffffff", "#2dc653"])), U.rand(0.12, 0.25), U.rand(0.4, 0.8), {"gravity": -1, "drag": 2})
	audio.pickup("health", c, healer.is_player)
	if auth == "visual":
		return
	for a in actors.call():
		if not a.alive:
			continue
		if a != healer and (healer.team < 0 or a.team != healer.team or a.pos.distance_to(healer.pos) > cfg.radius):
			continue
		if auth == "claims":
			if on_heal_claim.is_valid():
				on_heal_claim.call(a, cfg.heal)
		else:
			a.health = minf(a.max_health, a.health + cfg.heal)


## Place a stairs / turret gadget a step in front of where it was thrown from.
func _deploy(owner: Actor, gid: String, origin: Vector3, dir: Vector3, auth: String) -> void:
	var cfg: Dictionary = Cfg.GADGETS[gid]
	if cfg.deploy == "portal":
		_deploy_portal(owner, cfg, origin, dir, auth)
		return
	if cfg.deploy == "zip":
		var spot := zip_spot(owner, cfg, origin, dir)
		if not spot.is_empty():
			_hang_zip(owner, auth, spot, now + cfg.life)
		return
	if cfg.deploy == "barricade":
		# the Heavy's Mesh Shield: a big hex-wire wall a couple of steps ahead, facing where you look
		var fl := Vector3(dir.x, 0, dir.z)
		fl = fl.normalized() if fl.length() > 0.01 else Vector3.FORWARD
		var yaw0 := atan2(-fl.x, -fl.z)
		var p := owner.pos + fl * 2.0
		var g: float = phys.ray_dist(Vector3(p.x, owner.pos.y + 1.2, p.z), Vector3.DOWN, 4, true)
		p.y = owner.pos.y if g == INF else minf(owner.pos.y + 0.6, owner.pos.y + 1.2 - g)
		barriers.deploy(owner, p, yaw0, cfg.colors.accent, now, {"kind": "barricade", "width": cfg.width, "height": cfg.height, "hp": cfg.hp, "duration": cfg.life, "keep": true})
		audio.shield_up(p)
		return
	# one of each per toy: the old one folds away
	for d in _deployed.duplicate():
		if d.owner == owner and d.kind == cfg.deploy:
			_undeploy(d)
	var flat := Vector3(dir.x, 0, dir.z)
	flat = flat.normalized() if flat.length() > 0.01 else Vector3.FORWARD
	var at := origin + flat * 1.6
	var ground := phys.raycast(at + Vector3(0, 0.5, 0), Vector3.DOWN, 6.0, true)
	if not ground.is_empty():
		at = ground.point
	var yaw := atan2(-flat.x, -flat.z)
	var node := Node3D.new()
	node.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	add_child(node)
	var body := StaticBody3D.new()
	body.collision_layer = Phys.WORLD
	body.collision_mask = 0
	body.set_meta("mat", "plastic")
	node.add_child(body)
	var d := {"kind": cfg.deploy, "owner": owner, "auth": auth, "until": now + cfg.life, "node": node, "body": body, "pos": at, "yaw": yaw, "next_shot": now + 0.8, "head": null}
	if cfg.deploy == "pad":
		# flat springy pad: no collider (you stand on the ground under it), launched when you step on
		var base := Mats.plastic(cfg.colors.main, {"rough": 0.4})
		var top := Mats.plastic(cfg.colors.accent, {"rough": 0.3, "emissive": cfg.colors.glow, "emissive_intensity": 0.6})
		node.add_child(Geo.cylinder(0.75, 0.82, 0.1, 22).mesh_instance(base, Vector3(0, 0.05, 0), Basis(), true))
		node.add_child(Geo.cylinder(0.62, 0.62, 0.05, 22).mesh_instance(top, Vector3(0, 0.12, 0), Basis(), false))
		node.add_child(Geo.torus(0.7, 0.03, 6, 26).mesh_instance(top, Vector3(0, 0.1, 0), Basis(Vector3.RIGHT, PI / 2), false))
		body.queue_free()
		d.body = null
		d.cool = {}
	elif cfg.deploy == "sensor":
		var dark2 := Mats.plastic(cfg.colors.main, {"rough": 0.4})
		node.add_child(Geo.cylinder(0.14, 0.2, 0.22, 12).mesh_instance(dark2, Vector3(0, 0.11, 0)))
		node.add_child(Geo.sphere(0.11, 12, 8).mesh_instance(Mats.glow(cfg.colors.glow, 3.0), Vector3(0, 0.3, 0)))
		node.add_child(Geo.torus(float(cfg.range), 0.03, 4, 64).mesh_instance(Mats.glow(cfg.colors.accent, 0.8), Vector3(0, 0.04, 0), Basis(Vector3.RIGHT, PI / 2), false))
		body.queue_free()
		d.body = null
		d.next_shot = now
	elif cfg.deploy == "zapper":
		var case_ := Mats.plastic(cfg.colors.main, {"rough": 0.35})
		var trim := Mats.plastic(cfg.colors.accent, {"rough": 0.3})
		node.add_child(Geo.cylinder(0.24, 0.32, 0.12, 18).mesh_instance(case_, Vector3(0, 0.06, 0)))
		node.add_child(Geo.cylinder(0.05, 0.07, 0.55, 10).mesh_instance(case_, Vector3(0, 0.36, 0)))
		for y in [0.66, 1.34]:
			node.add_child(Geo.cylinder(0.2, 0.2, 0.06, 18).mesh_instance(trim, Vector3(0, y, 0)))
		for k in 8:
			var a := k * TAU / 8
			node.add_child(Geo.cylinder(0.012, 0.012, 0.64, 6).mesh_instance(case_, Vector3(cos(a) * 0.18, 1.0, sin(a) * 0.18)))
		var tube := Node3D.new()
		tube.position = Vector3(0, 1.0, 0)
		tube.add_child(Geo.capsule(0.07, 0.42, 4, 12).mesh_instance(Mats.glow(cfg.colors.glow, 2.6), Vector3.ZERO, Basis(), false))
		node.add_child(tube)
		d.head = tube
		d.zaps = int(cfg.zaps)
		body.queue_free()
		d.body = null
		d.next_shot = now
	else:
		var dark := Mats.plastic(cfg.colors.main, {"rough": 0.4})
		var gold := Mats.plastic(cfg.colors.accent, {"rough": 0.3})
		node.add_child(Geo.cylinder(0.32, 0.4, 0.5, 14).mesh_instance(dark, Vector3(0, 0.25, 0), Basis(), true))
		var head := Node3D.new()
		head.position = Vector3(0, 0.75, 0)
		head.add_child(Geo.rounded_box(0.45, 0.32, 0.5, 2, 0.08).mesh_instance(gold, Vector3.ZERO, Basis(), true))
		head.add_child(Geo.cylinder(0.05, 0.05, 0.5, 8).mesh_instance(dark, Vector3(0, 0, -0.42), Basis(Vector3.RIGHT, PI / 2), true))
		node.add_child(head)
		d.head = head
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(0.7, 1.0, 0.7)
		cs.shape = sh
		cs.position = Vector3(0, 0.5, 0)
		body.add_child(cs)
	_deployed.append(d)
	audio.punch(true, at)


func _undeploy(d: Dictionary) -> void:
	_deployed.erase(d)
	if d.has("exit") and _deployed.has(d.exit):
		_undeploy(d.exit)
	if d.kind == "zip":
		_cut_zip(d)
	fx.reassemble(d.pos + Vector3(0, -0.5, 0), ["#ffd23f", "#3a86ff"])
	(d.node as Node).queue_free()


## Throw every toy within r of `center` up and away (each game moves the toys it runs; the rest follow from
## their owners' states).
func _shove(center: Vector3, r: float, push: float, lift: float) -> void:
	for a in actors.call():
		if not a.alive or a.zip != null or a.chest_pos().distance_to(center) > r + 0.4:
			continue
		var away := Vector3(a.pos.x - center.x, 0, a.pos.z - center.z)
		away = away.normalized() if away.length() > 0.15 else Vector3.ZERO
		a.launch(away * push + Vector3(0, lift, 0))
	audio.jump_pad(center)
	for i in 28:
		var d := Vector3(U.rand(-1, 1), U.rand(-0.3, 1), U.rand(-1, 1)).normalized()
		fx.glow.emit(center, d * r * 3.0, Color("#9dffcb"), U.rand(0.2, 0.45), 0.3)


## The Air Blaster: a cone of wind along `dir`.
func _air_blast(shooter: Actor, cfg: Dictionary, origin: Vector3, dir: Vector3, auth: String) -> void:
	var air: Dictionary = cfg.air
	var reach: float = air.range
	var cos_half := cos(deg_to_rad(air.angleDeg))
	_auth = auth
	for a in actors.call():
		if not a.alive or a == shooter or a.zip != null:
			continue
		var to: Vector3 = a.chest_pos() - origin
		if to.length() > reach or to.normalized().dot(dir) < cos_half or not phys.los(origin, a.chest_pos(), true):
			continue
		var f := 1.0 - 0.5 * to.length() / reach
		if shooter.is_enemy(a):
			apply_damage(a, shooter, float(air.damage), false, a.chest_pos(), cfg.id, dir)
		a.launch(Vector3(dir.x, 0, dir.z).normalized() * float(air.push) * f + Vector3(0, float(air.lift), 0))
	if destruction:
		for at in [2.0, 4.0, 6.0]:
			for e in destruction.blast_hits(origin + dir * at, 1.4, 20.0):
				_piece_hit(e.id, e.dmg, "blast", e.point, e.normal, shooter)
	_auth = "full"
	_flush_claims()
	for at in [2.5, 5.0]:
		_clear_foam(origin + dir * at, 1.8)
	_smokes = _smokes.filter(func(s): return (s.pos as Vector3).distance_to(origin + dir * 4.0) > float(s.r))
	audio.jump_pad(origin)
	for i in 50:
		var d := U.cone_direction(dir, deg_to_rad(air.angleDeg))
		fx.soft.emit(origin + d * 0.8, d * U.rand(12.0, 24.0), Color("#e8f8ff"), U.rand(0.25, 0.6), U.rand(0.25, 0.5), {"grow": 2.0, "drag": 3.0, "alpha": 0.5})


## A solid blob of foam: blocks movement, shots and sight until it dissolves or gets blown apart.
func _foam(owner: Actor, cfg: Dictionary, at: Vector3, colors: Dictionary) -> void:
	var mine := _deployed.filter(func(d): return d.kind == "foam" and d.owner == owner)
	if mine.size() >= int(cfg.max):
		_undeploy(mine[0])
	var r: float = cfg.radius
	var node := Node3D.new()
	node.position = at
	add_child(node)
	var body := StaticBody3D.new()
	body.collision_layer = Phys.WORLD
	body.collision_mask = 0
	body.set_meta("mat", "fabric")
	node.add_child(body)
	var mat := Mats.plastic(colors.accent, {"rough": 0.9, "clearcoat": 0.0})
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(at.snapped(Vector3.ONE * 0.5))  # the same lump in every game
	for i in 7:
		var off := Vector3.ZERO if i == 0 else Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 0.8), rng.randf_range(-1, 1)).normalized() * r * 0.6
		var sr := r * (0.75 if i == 0 else rng.randf_range(0.42, 0.6))
		var cs := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = sr
		cs.shape = sh
		cs.position = off
		body.add_child(cs)
		node.add_child(Geo.sphere(sr, 14, 10).mesh_instance(mat, off))
	node.scale = Vector3.ONE * 0.3
	node.create_tween().tween_property(node, "scale", Vector3.ONE, 0.2)
	_deployed.append({"kind": "foam", "owner": owner, "auth": _auth, "until": now + float(cfg.time), "node": node, "body": body, "pos": at, "yaw": 0.0, "next_shot": 0.0, "head": null})
	audio.spring_wind(at, true)


func _clear_foam(at: Vector3, r: float) -> void:
	for d in _deployed.duplicate():
		if d.kind == "foam" and (d.pos as Vector3).distance_to(at) < r + 0.6:
			_undeploy(d)


## Is there smoke between these two points (or around either end)?
func smoked(a: Vector3, b: Vector3) -> bool:
	for s in _smokes:
		if Geometry3D.get_closest_point_to_segment(s.pos, a, b).distance_to(s.pos) < float(s.r) * 0.85:
			return true
	return false


func _update_smokes(_dt: float) -> void:
	if _smokes.is_empty():
		return
	_smokes = _smokes.filter(func(s): return now < s.until)
	for s in _smokes:
		var r: float = s.r
		for i in 3:
			var off := Vector3(U.rand(-1, 1), U.rand(-0.5, 0.7), U.rand(-1, 1)).limit_length(1.0) * r * 0.75
			fx.soft.emit((s.pos as Vector3) + off, Vector3(U.rand(-0.2, 0.2), U.rand(0.0, 0.3), U.rand(-0.2, 0.2)),
				Color("#b9bfc7"), r * U.rand(0.5, 0.75), U.rand(1.2, 1.8), {"grow": 1.4, "drag": 1.0, "alpha": 0.92})


## Motion Sensor: mark every enemy of the owner's team that's close. The marks show through walls.
func _update_sensor(d: Dictionary) -> void:
	if now < d.next_shot:
		return
	d.next_shot = now + 0.4
	var cfg: Dictionary = Cfg.GADGETS.motionSensor
	var owner: Actor = d.owner
	var me: Actor = viewer.call() if viewer.is_valid() else null
	var mine := me != null and (me == owner or (me.team >= 0 and me.team == owner.team))
	for a in actors.call():
		if not a.alive or not owner.is_enemy(a) or a.pos.distance_to(d.pos) > float(cfg.range):
			continue
		a.reveal_at = now  # cloaks give way to it
		if mine:
			_mark(a)


func _mark(a: Actor, secs := 0.5) -> void:
	var l: Label3D = null
	for m in _marks:
		if m.until <= now or m.actor == a:
			m.until = maxf(m.until, now + secs) if m.actor == a else now + secs
			m.actor = a
			l = m.node
			break
	if l == null:
		l = Label3D.new()
		l.text = "▼"
		l.font_size = 90
		l.pixel_size = 0.006
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.modulate = Color("#ff4d6d")
		l.outline_size = 18
		add_child(l)
		_marks.append({"node": l, "until": now + secs, "actor": a})
	l.visible = true


func _update_marks() -> void:
	for m in _marks:
		var a: Actor = m.actor
		var on: bool = m.until > now and a != null and a.alive
		(m.node as Label3D).visible = on
		if on:
			(m.node as Label3D).position = a.head_pos() + Vector3(0, 0.75, 0)


func rewind_fx(from: Vector3, to: Vector3) -> void:
	for p in [from, to]:
		fx.glow.emit(p + Vector3(0, 1, 0), Vector3(0, 2, 0), Color("#8be9ff"), 1.4, 0.35)
		audio.zap(p)


## Turrets look for the nearest enemy they can see and shoot it; everything folds away when its time is up.
func _update_deployed(_dt: float) -> void:
	for d in _deployed.duplicate():
		if now >= d.until or d.owner == null:
			_undeploy(d)
			continue
		if d.kind == "pad":
			_update_pad(d)
			continue
		if d.kind == "sensor":
			_update_sensor(d)
			continue
		if d.kind == "zapper":
			_update_zapper(d)
			continue
		if d.kind == "zip":
			continue
		if d.kind == "portal":
			_update_portal(d)
			continue
		if d.kind == "pmark":
			(d.node as Node3D).rotation.y += _dt * 1.5
			continue
		if d.kind == "pexit":
			continue
		if d.kind != "turret" or now < d.next_shot:
			continue
		var cfg: Dictionary = Cfg.GADGETS.turret
		var muzzle: Vector3 = (d.pos as Vector3) + Vector3(0, 0.8, 0)
		var best: Actor = null
		var bd: float = cfg.range
		for a in actors.call():
			if not a.alive or a.cloaked or not d.owner.is_enemy(a):
				continue
			var dist := muzzle.distance_to(a.chest_pos())
			if dist < bd and not smoked(muzzle, a.chest_pos()) and phys.los(muzzle + (a.chest_pos() - muzzle).normalized() * 0.6, a.chest_pos(), true):
				bd = dist
				best = a
		if best == null:
			d.next_shot = now + 0.25
			continue
		var to := best.chest_pos() - muzzle
		(d.head as Node3D).rotation = Vector3(atan2(to.y, Vector2(to.x, to.z).length()), atan2(-to.x, -to.z) - float(d.yaw), 0)
		d.next_shot = now + float(cfg.interval)
		var dir := U.cone_direction(to.normalized(), deg_to_rad(cfg.spreadDeg))
		# real rounds: glowing tracer bullets that fly to the target (damage under the owner's authority)
		_spawn_projectile(d.owner, cfg.gun, muzzle + to.normalized() * 0.5, dir, muzzle + to.normalized() * 0.6, 1.0, 1.0, d.auth)
		fx.muzzle(muzzle + to.normalized() * 0.6, to.normalized(), "#ffd23f", 0.8)
		audio.gunshot("rapidRascal", muzzle, false)


## A Sizzler hit up close sets the target alight (once per shot, however many pellets hit).
func _start_burn(target: Actor, attacker: Actor, point: Vector3, weapon := "sizzler") -> void:
	var b: Dictionary = Cfg.WEAPONS[weapon].burn
	if attacker.eye_pos().distance_to(point) > float(b.range):
		return
	for x in _burns:
		if x.target == target and x.shooter == attacker and x.weapon == weapon:
			if b.get("refresh", false):
				x.left = int(b.ticks)  # a flame stream keeps one burn going instead of stacking
				target.burning_until = maxf(target.burning_until, now + float(b.ticks) * float(b.interval))
				return
			if x.started == now:
				return
	_burns.append({"target": target, "shooter": attacker, "weapon": weapon, "left": int(b.ticks), "next": now + float(b.interval), "started": now})
	target.burning_until = maxf(target.burning_until, now + float(b.ticks) * float(b.interval))


func _update_burns(_dt: float) -> void:
	# flames on anyone burning (from the snapshot too, so guests see them)
	for a in actors.call():
		if a.alive and a.burning_until > now and randf() < 0.6:
			var c: Vector3 = a.chest_pos() + Vector3(U.rand(-0.25, 0.25), U.rand(-0.5, 0.4), U.rand(-0.25, 0.25))
			fx.glow.emit(c, Vector3(U.rand(-0.3, 0.3), U.rand(1.2, 2.4), U.rand(-0.3, 0.3)), U.col(U.pick(["#ff6b2b", "#ffb347", "#ffd23f", "#d62828"])), U.rand(0.12, 0.25), U.rand(0.25, 0.45), {"gravity": -2, "drag": 1})
	if _burns.is_empty():
		return
	var keep := []
	for x in _burns:
		var t: Actor = x.target
		if not t.alive or x.left <= 0 or x.shooter == null:
			continue
		var b: Dictionary = Cfg.WEAPONS[x.weapon].burn
		if now >= x.next:
			x.next += float(b.interval)
			x.left -= 1
			_auth = "full"
			_burn_tick = true
			apply_damage(t, x.shooter, float(b.dmg), false, t.chest_pos(), x.weapon, Vector3.UP)
			_burn_tick = false
		if x.left > 0 and t.alive:
			keep.append(x)
	_burns = keep


func has_portal_mark(owner: Actor) -> bool:
	for d in _deployed:
		if d.owner == owner and d.kind == "pmark":
			return true
	return false


## Portal: the first use drops a mark where you aim; the second opens a portal in front of you that sends anyone
## who walks in to the mark.
func _deploy_portal(owner: Actor, cfg: Dictionary, origin: Vector3, dir: Vector3, auth: String) -> void:
	var mark = null
	for d in _deployed:
		if d.owner == owner and d.kind == "pmark":
			mark = d
	var glow := Mats.glow(cfg.colors.glow, 2.2)
	if mark == null:
		var h := phys.raycast(origin, dir, cfg.markRange, true)
		var at: Vector3 = origin + dir * float(cfg.markRange) if h.is_empty() else h.point
		if not h.is_empty() and h.normal.y < 0.5:
			at += h.normal * 0.6  # aimed at a wall: stand just in front of it
		var g := phys.raycast(at + Vector3(0, 0.3, 0), Vector3.DOWN, 40.0, true)
		if not g.is_empty():
			at = g.point
		var node := Node3D.new()
		node.position = at
		add_child(node)
		node.add_child(Geo.torus(0.75, 0.06, 8, 32).mesh_instance(glow, Vector3(0, 0.08, 0), Basis(Vector3.RIGHT, PI / 2), false))
		var beam := Mats.translucent(cfg.colors.glow, 0.35, cfg.colors.glow, 1.5)
		node.add_child(Geo.cylinder(0.05, 0.05, 6.0, 8).mesh_instance(beam, Vector3(0, 3.0, 0), Basis(), false))
		_deployed.append({"kind": "pmark", "owner": owner, "auth": auth, "until": now + cfg.markLife, "node": node, "pos": at, "yaw": 0.0, "next_shot": 0.0, "head": null, "body": null})
		audio.zap(at)
		return
	for d in _deployed.duplicate():
		if d.owner == owner and d.kind == "portal":
			_undeploy(d)
	var flat := Vector3(dir.x, 0, dir.z)
	flat = flat.normalized() if flat.length() > 0.01 else Vector3.FORWARD
	var at := origin + flat * 1.8
	var ground := phys.raycast(at + Vector3(0, 0.5, 0), Vector3.DOWN, 6.0, true)
	if not ground.is_empty():
		at = ground.point
	var yaw := atan2(-flat.x, -flat.z)
	var node := Node3D.new()
	node.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	add_child(node)
	node.add_child(Geo.torus(0.95, 0.09, 10, 36).mesh_instance(glow, Vector3(0, 1.05, 0), Basis(), false))
	var disc := Mats.translucent(cfg.colors.accent, 0.45, cfg.colors.glow, 1.6)
	disc.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.add_child(Geo.circle(0.9, 32).mesh_instance(disc, Vector3(0, 1.05, 0), Basis(), false))
	# the mark becomes the other door: a standing ring facing back toward the portal
	var mnode: Node3D = mark.node
	mnode.rotation = Vector3.ZERO
	var back := Vector3(at.x - mark.pos.x, 0, at.z - mark.pos.z)
	var myaw := atan2(back.x, back.z) if back.length() > 0.01 else yaw
	var ring := Node3D.new()
	ring.rotation.y = myaw
	ring.add_child(Geo.torus(0.95, 0.09, 10, 36).mesh_instance(glow, Vector3(0, 1.05, 0), Basis(), false))
	ring.add_child(Geo.circle(0.9, 32).mesh_instance(disc, Vector3(0, 1.05, 0), Basis(), false))
	mnode.add_child(ring)
	mark.kind = "pexit"
	mark.until = now + cfg.life
	_deployed.append({"kind": "portal", "owner": owner, "auth": auth, "until": now + cfg.life, "node": node, "pos": at, "yaw": yaw,
		"to": mark.pos, "exit": mark, "cool": {}, "inside": {}, "next_shot": 0.0, "head": null, "body": null})
	audio.zap(at)


## Portal: two doors (the one you opened and the mark). Walk into either and you come out of the other. You arrive
## standing in the far door, which won't send you back until you've stepped out of it and walked in again.
func _update_portal(d: Dictionary) -> void:
	var ends := [d.pos as Vector3, d.to as Vector3]
	(d.node as Node3D).get_child(1).rotation.z += 0.05
	for a in actors.call():
		if not a.alive or a.zip != null:
			d.inside.erase(a)
			continue
		var at_end := -1
		for i in 2:
			var e: Vector3 = ends[i]
			var dy: float = a.pos.y - e.y
			if dy >= -0.4 and dy <= 1.0 and Vector2(a.pos.x - e.x, a.pos.z - e.z).length() <= 0.8:
				at_end = i
		if at_end < 0:
			d.inside.erase(a)
			continue
		if int(d.inside.get(a, -1)) == at_end or now < d.cool.get(a, -1.0):
			continue
		var from: Vector3 = ends[at_end]
		var dest: Vector3 = ends[1 - at_end]
		d.cool[a] = now + 0.3
		d.inside[a] = 1 - at_end
		a.teleport(dest + Vector3(0, 0.1, 0))
		audio.zap(from)
		audio.zap(dest)
		for x in [from, dest]:
			fx.glow.emit(x + Vector3(0, 1, 0), Vector3(0, 2, 0), U.col(Cfg.GADGETS.portal.colors.glow), 1.2, 0.35)


## Launch Pad: anyone stepping on it flies up and keeps (a bit more of) their run speed.
func _update_pad(d: Dictionary) -> void:
	var cfg: Dictionary = Cfg.GADGETS.launchPad
	var pos: Vector3 = d.pos
	for a in actors.call():
		if not a.alive or a.zip != null:
			continue
		var dy: float = a.pos.y - pos.y
		if dy < -0.3 or dy > 0.5 or Vector2(a.pos.x - pos.x, a.pos.z - pos.z).length() > 0.8:
			continue
		if now < d.cool.get(a, -1.0) or a.vel.y > 2:
			continue
		d.cool[a] = now + 0.6
		var c: float = cfg.carry
		a.launch(Vector3(a.vel.x * c, cfg.boost, a.vel.z * c))
		audio.jump_pad(pos)
		fx.glow.emit(pos + Vector3(0, 0.2, 0), Vector3(0, 3, 0), U.col(cfg.colors.glow), 0.6, 0.3)


## Burning patches: flames, and damage four times a second to enemies standing in them.
func _update_fires(dt: float) -> void:
	if _fires.is_empty():
		return
	var keep := []
	for z in _fires:
		if now >= z.until or z.shooter == null:
			continue
		keep.append(z)
		var zp: Vector3 = z.pos
		if z.has("gas"):
			_gas_puffs(z, dt)
		else:
			for i in 3:
				var a := randf() * TAU
				var rr := sqrt(randf()) * float(z.r)
				fx.glow.emit(zp + Vector3(cos(a) * rr, 0.15, sin(a) * rr), Vector3(U.rand(-0.3, 0.3), U.rand(1.5, 3.2), U.rand(-0.3, 0.3)), U.col(U.pick(["#ff6b2b", "#ffb347", "#ffd23f", "#d62828"])), U.rand(0.25, 0.5), U.rand(0.3, 0.6), {"gravity": -2, "drag": 1})
			if randf() < 0.3:
				fx.soft.emit(zp + Vector3(U.rand(-1, 1), 0.6, U.rand(-1, 1)), Vector3(0, U.rand(0.8, 1.6), 0), Color(0.25, 0.22, 0.2), U.rand(0.8, 1.4), U.rand(0.8, 1.4), {"grow": 1.5, "drag": 1, "alpha": 0.35})
		z.tick -= dt
		if z.tick > 0:
			continue
		z.tick = 0.25
		var sh: Actor = z.shooter
		_auth = z.auth
		for a in actors.call():
			if not a.alive or a == sh:
				continue
			if sh.team >= 0 and a.team == sh.team:
				continue
			var d := Vector2(a.pos.x - zp.x, a.pos.z - zp.z).length()
			if d > float(z.r) or absf(a.pos.y - zp.y) > float(z.get("h", 1.8)):
				continue
			if z.has("gas") and not phys.los(zp + Vector3(0, 1.0, 0), a.chest_pos(), true):
				continue  # gas does not go through a wall
			apply_damage(a, sh, float(z.dps) * 0.25, false, a.chest_pos(), z.wid, Vector3.UP)
		_auth = "full"
		_flush_claims()
	_fires = keep


## A few big puffs a second, not hundreds of small ones: a cloud is mostly overdraw.
func _gas_puffs(z: Dictionary, dt: float) -> void:
	z.puff -= dt
	if z.puff > 0:
		return
	z.puff = 0.085
	var o := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * float(z.r) * 0.8
	fx.soft.emit((z.pos as Vector3) + Vector3(o.x, U.rand(0.3, 1.9), o.y), Vector3(U.rand(-0.3, 0.3), U.rand(0.05, 0.3), U.rand(-0.3, 0.3)), U.col(U.pick([z.gas.main, z.gas.glow, z.gas.main])), U.rand(1.6, 2.4), U.rand(1.6, 2.4), {"grow": 0.7, "drag": 0.8, "alpha": 0.62})


## Arrows stuck inside `box` (their middle point).
func stuck_in(box: AABB) -> int:
	var c := 0
	for i in STUCK:
		if _stuck_life[i] > 0 and box.has_point(Vector3(_stuck_buf[i * 16 + 3], _stuck_buf[i * 16 + 7], _stuck_buf[i * 16 + 11])):
			c += 1
	return c


## A piece broke (box = its bounds, grown a little): arrows in it go, mines and sticky bombs on it drop (they
## stick again where they land), turrets / launch pads / portals standing on it fold away.
func piece_gone(box: AABB) -> void:
	clear_stuck_in(box)
	for p in _projectiles:
		if p.active and p.stuck and box.has_point(p.pos):
			p.stuck = false
			p.vel = Vector3.ZERO
	for d in _deployed.duplicate():
		if _deployed.has(d) and box.has_point(d.pos + Vector3(0, 0.05, 0)):
			_undeploy(d)


## The wall these arrows were stuck in is gone: drop them.
func clear_stuck_in(box: AABB) -> void:
	var any := false
	for i in STUCK:
		if _stuck_life[i] > 0 and box.has_point(Vector3(_stuck_buf[i * 16 + 3], _stuck_buf[i * 16 + 7], _stuck_buf[i * 16 + 11])):
			_stuck_life[i] = 0
			_hide(_stuck_buf, i)
			any = true
	if any:
		_stuck.buffer = _stuck_buf


func _stick_arrow(point: Vector3, d: Vector3, color: String) -> void:
	var i := _stuck_next
	_stuck_next = (_stuck_next + 1) % STUCK
	_write(_stuck_buf, i, Transform3D(_face(d), point - d * 0.5))
	_color(_stuck_buf, i, U.col(color))
	_stuck.buffer = _stuck_buf
	_stuck_life[i] = 8
	_stuck.visible_instance_count = maxi(_stuck.visible_instance_count, i + 1)


## Melee: swing the class's toy weapon. Everyone whose body is inside the zone in front gets hit (a big,
## forgiving zone: within reach plus their body radius, inside the arc, a wide band up and down).
## Walls and props in the way take a chip too. Returns the toys that got hit.
func melee(attacker: Actor, def := {}) -> Array:
	var md: Dictionary = def if not def.is_empty() else attacker.melee_def()
	if story_slash.is_valid():
		story_slash.call(attacker,md)
	attacker.melee_move = str(md.get("move", ""))
	var eye := attacker.eye_pos()
	var fwd := attacker.forward()
	var flat_f := Vector3(fwd.x, 0, fwd.z).normalized()
	attacker.reveal_at = now
	attacker.spawn_protect_until = minf(attacker.spawn_protect_until, now)
	var half := deg_to_rad(md.arcDeg) / 2.0
	var power: float = Cfg.PICKUPS.powerMult if attacker.has_buff("power", now) else 1.0
	var hits := []
	_auth = local_auth
	for a in actors.call():
		if not a.alive or not attacker.is_enemy(a):
			continue
		var r: float = a.def.hitbox.bodyR
		# test the feet, chest and head: any of them in the zone counts
		var hit_at = null
		for pt in [a.pos + Vector3(0, 0.35, 0), a.chest_pos(), a.head_pos()]:
			var to: Vector3 = pt - eye
			var flat := Vector3(to.x, 0, to.z)
			var dist := flat.length()
			if dist > md.range + r or absf(to.y) > 2.2:
				continue
			# the body's width widens the arc up close
			var allow := half + (atan2(r, maxf(dist, 0.1)) if dist > 0.01 else PI)
			if dist > 0.3 and flat_f.angle_to(flat / dist) > allow:
				continue
			if not phys.los(eye, pt, true):
				continue
			hit_at = pt
			break
		if hit_at == null:
			continue
		var wall := barriers.between(eye, hit_at, attacker)
		if not wall.is_empty():
			_hit_barrier(wall.b, hit_at, md.damage)
			continue
		var push := Vector3(a.pos.x - attacker.pos.x, 0, a.pos.z - attacker.pos.z).normalized()
		apply_damage(a, attacker, md.damage * power, false, hit_at, md.id, push)
		_kick(a, push.x * md.knockback, 0, push.z * md.knockback, 3.0)
		if md.has("after"):
			_light_up(a, attacker)
		fx.hit_spark(hit_at, md.color, false, true)
		hits.append(a)
	attacker.shots_fired += 1
	if md.has("shatter"):
		# the pickaxe's big one: every piece of wall round where it lands goes at once
		var at: Vector3 = md.shatter.at
		if destruction:
			for e in destruction.blast_hits(at, float(md.shatter.radius), 9999.0):
				_piece_hit(e.id, 9999.0, "pick", e.point, e.normal, attacker)
		fx.energy_hit(at, md.color)
		for i in 26:
			var ra := TAU * i / 26.0
			fx.glow.emit(at, Vector3(cos(ra) * 7.0, 0.5, sin(ra) * 7.0), U.col("#ffd9a0"), 0.3, 0.28, {"drag": 4})
	if hits.size():
		attacker.shots_hit += 1
	elif not md.has("shatter"):
		var shield := barriers.trace(eye, fwd, md.range, attacker)
		if not shield.is_empty():
			_hit_barrier(shield.b, eye + fwd * shield.t, md.damage)
		elif md.has("pieceDamage") and destruction:
			var ph := phys.raycast(eye, fwd, md.range)
			var pid := destruction.piece_of(ph.collider) if not ph.is_empty() else -1
			if pid >= 0:
				_piece_hit(pid, md.pieceDamage * power, "pick", ph.point, ph.normal)
			elif not ph.is_empty():
				fx.impact(ph.point, ph.normal, ph.mat, {})
		else:
			_hit_piece(phys.raycast(eye, fwd, md.range), md.damage * power)
	_auth = "full"
	_flush_claims()
	# a quick swoosh of light along the swing
	for i in 8:
		var a2 := lerpf(-half, half, float(i) / 7.0)
		var d := flat_f.rotated(Vector3.UP, a2)
		fx.glow.emit(eye + d * md.range * 0.75 + Vector3(0, -0.25, 0), d * 2.0, U.col(md.color), 0.18, 0.18, {"drag": 4})
	return hits


## Does a raised Riot Shield stop this hit? Front arc only; blasts, fire, burns and crushes go round it.
func _blocks(target: Actor, attacker: Actor, point: Vector3, dir: Vector3, weapon: String) -> bool:
	if Cfg.GADGETS.has(weapon) or weapon in ["burn", "fire", "collapse", "crush", "block", "winch", "reflect"]:
		return false
	var from := attacker.pos - target.pos
	if dir.length_squared() > 1e-6:
		from = -dir
	from.y = 0
	if from.length_squared() < 1e-6:
		return true
	var arc: float = Cfg.MELEE.riotShield.block.arc
	var f := target.forward()
	return Vector3(f.x, 0, f.z).normalized().angle_to(from.normalized()) <= deg_to_rad(arc)


## Twin Tacks (id dualBlades) lunge landing: damage, then the target is stunned + glitched (see apply_damage).
func lunge_hit(attacker: Actor, target: Actor, dir: Vector3) -> void:
	_auth = local_auth
	apply_damage(target, attacker, float(Cfg.MELEE.dualBlades.lunge.damage), false, target.chest_pos(), "lunge", dir)
	fx.hit_spark(target.chest_pos(), "#9ad1ff", false, true)
	_auth = "full"
	_flush_claims()


## Single authority for damage + eliminations.
func apply_damage(target: Actor, attacker, amount: float, head: bool, point: Vector3, weapon: String, dir: Vector3) -> void:
	if not target.alive or amount <= 0:
		return
	if attacker and attacker != target and attacker.team >= 0 and attacker.team == target.team:
		return
	if _auth == "visual":
		fx.hit_spark(point, target.def.colors[0], false, head)
		return
	if _auth == "claims":
		_claim_damage(target, attacker, amount, head, point, weapon, dir)
		return
	if target.is_protected(now):
		fx.hit_spark(point, "#bdeeff", true, false)
		return
	if target.blocking and attacker and attacker != target and weapon != "ironHide" and _blocks(target, attacker, point, dir, weapon):
		# Riot Shield up and facing it: the shield soaks the hit
		target.block_hit(amount, now)
		fx.hit_spark(point, "#9ecbff", true, false)
		if randf() < 0.6:
			audio.impact("metal", point, 0.9)
		events.emit("blocked", {"target": target, "attacker": attacker, "amount": amount})
		# shots bounce back: half of what a blaster hit the shield for goes to whoever fired it
		if Cfg.WEAPONS.has(weapon) and attacker.alive:
			var back := amount * float(Cfg.MELEE.riotShield.block.reflect)
			fx.glow.emit(point, (attacker.chest_pos() - point).normalized() * 6.0, Color("#9ecbff"), 0.35, 0.12)
			apply_damage(attacker, target, back, false, attacker.chest_pos(), "reflect", -dir)
		return
	if target.hide_until > now and attacker and attacker != target and weapon != "ironHide":
		# Iron Hide: it all comes back at them
		fx.hit_spark(point, "#e0e6ee", true, true)
		fx.glow.emit(point, Vector3.ZERO, Color("#ffffff"), 0.5, 0.15)
		audio.impact("metal", point, 1.2)
		events.emit("deflect", {"target": target, "attacker": attacker, "amount": amount})
		apply_damage(attacker, target, amount, head, attacker.chest_pos(), "ironHide", -dir)
		return
	if weapon == "winch" and attacker:
		_reel(target, attacker, dir)
	if weapon == "foxFires" and attacker and attacker != target:
		target.stunned_until = maxf(target.stunned_until, now + float(Cfg.GADGETS.foxFires.stun))
		target.stun_start = now
	if weapon == "lunge" and attacker:
		var lst := float(Cfg.MELEE.dualBlades.lunge.stun)
		target.stunned_until = maxf(target.stunned_until, now + lst)
		target.stun_start = now
		target.glitched_until = maxf(target.glitched_until, now + lst)
	if Cfg.WEAPONS.has(weapon) and Cfg.WEAPONS[weapon].has("hook") and attacker and attacker != target:
		_hook(target, attacker, Cfg.WEAPONS[weapon].hook)
	var shield_dmg := minf(target.shield, amount)
	target.shield -= shield_dmg
	var health_dmg := minf(target.health, amount - shield_dmg)
	target.health -= amount - shield_dmg
	target.last_damage_at = now
	target.last_damage_weapon = weapon
	if Cfg.GADGETS.has(weapon) and Cfg.GADGETS[weapon].has("explosion") and Cfg.GADGETS[weapon].explosion.has("glitch"):
		target.glitched_until = maxf(target.glitched_until, now + float(Cfg.GADGETS[weapon].explosion.glitch))
	if Cfg.GADGETS.has(weapon) and Cfg.GADGETS[weapon].get("explosion", {}).get("patch", {}).get("slow", false):
		target.slowed_until = maxf(target.slowed_until, now + 0.6)
	if Cfg.WEAPONS.has(weapon) and Cfg.WEAPONS[weapon].has("burn") and not _burn_tick and attacker and attacker != target:
		_start_burn(target, attacker, point, weapon)
	if weapon == "flashbang":
		var fl: Dictionary = Cfg.GADGETS.flashbang.explosion.flash
		target.flash_len = float(fl.time)
		target.flashed_until = maxf(target.flashed_until, now + float(fl.time))
	target.recent_damage.append([now, amount])
	target.hit_flinch = minf(1, target.hit_flinch + 0.6)
	if attacker and attacker != target:
		target.last_attacker = attacker
		target.last_attacker_at = now
		attacker.damage_dealt += shield_dmg + health_dmg
		var dealt: Array = target.damagers.get(attacker, [0.0, 0.0])
		target.damagers[attacker] = [dealt[0] + shield_dmg + health_dmg, now]
	var shield_broke := shield_dmg > 0 and target.shield <= 0
	fx.hit_spark(point, target.def.colors[0], shield_dmg > 0 and health_dmg <= 0, head)
	var from_dir: Vector3 = (attacker.eye_pos() - target.eye_pos()).normalized() if attacker else -dir
	events.emit("damage", {"attacker": attacker, "target": target, "amount": shield_dmg + health_dmg, "shieldDmg": shield_dmg,
		"healthDmg": health_dmg, "head": head, "point": point, "weapon": weapon, "fromDir": from_dir, "shieldBroke": shield_broke})
	if attacker and attacker != target:
		events.emit("hit", {"attacker": attacker, "target": target, "head": head, "shield": shield_dmg > 0 and health_dmg <= 0})
	if target.health <= 0:
		_eliminate(target, attacker, weapon, head)


## Guest: one of our own attacks hit someone. Show it right away (spark, hitmarker via the damage event)
## but leave their health alone; the claim goes to the host, which applies it.
func _claim_damage(target: Actor, attacker, amount: float, head: bool, point: Vector3, weapon: String, dir: Vector3) -> void:
	var c = _pending.get(target)
	if c != null:
		c.dmg += amount
		c.head = c.head or head
	else:
		_pending[target] = {"target": target, "dmg": amount, "head": head, "weapon": weapon, "point": point, "dir": dir, "kv": Vector3.ZERO}
	if target == local_mover:
		return  # our own splash: the host's damage event will tell us
	if target.is_protected(now):
		fx.hit_spark(point, "#bdeeff", true, false)
		return
	var shield_dmg := minf(target.shield, amount)
	var health_dmg := minf(target.health, amount - shield_dmg)
	fx.hit_spark(point, target.def.colors[0], shield_dmg > 0 and health_dmg <= 0, head)
	var from_dir: Vector3 = (attacker.eye_pos() - target.eye_pos()).normalized() if attacker else -dir
	events.emit("damage", {"attacker": attacker, "target": target, "amount": shield_dmg + health_dmg, "shieldDmg": shield_dmg,
		"healthDmg": health_dmg, "head": head, "point": point, "weapon": weapon, "fromDir": from_dir, "shieldBroke": false})


func _eliminate(victim: Actor, killer, weapon: String, head: bool) -> void:
	if not victim.alive:
		return  # never double-count
	victim.alive = false
	victim.health = 0
	victim.deaths += 1
	victim.streak = 0
	victim.respawn_at = now + Cfg.COMBAT.respawnTime
	victim.despawn()
	# credit: direct killer, or whoever hurt them last (falling blocks / self splash)
	var credit: Actor = killer if killer and killer != victim else null
	if credit == null and victim.last_attacker and victim.last_attacker != victim and now - victim.last_attacker_at < 5:
		credit = victim.last_attacker
	if credit:
		credit.kills += 1
		credit.streak += 1
		credit.best_streak = maxi(credit.best_streak, credit.streak)
		credit.score_at = now
		if head:
			credit.headshots += 1
	# assists: everyone else who took a real bite out of them in the last few seconds
	var helpers := []
	if credit:
		for o: Actor in victim.damagers:
			var dealt: Array = victim.damagers[o]
			if o == credit or o == victim or dealt[0] < 20.0 or now - dealt[1] > 8.0 or (o.team >= 0 and o.team == victim.team):
				continue
			o.assists += 1
			helpers.append(o)
	victim.damagers = {}
	var pos := victim.pos
	fx.break_apart(pos, victim.def.colors, reduced_motion)
	audio.eliminated(pos + Vector3(0, 1, 0))
	events.emit("kill", {"killer": credit, "victim": victim, "weapon": weapon, "head": head, "time": now, "assists": helpers})


func clear() -> void:
	_smokes.clear()
	for m in _marks:
		(m.node as Node).queue_free()
	_marks.clear()
	barriers.clear()
	_fires.clear()
	_sonars.clear()
	_alight.clear()
	for z in _floats:
		(z.node as Node).queue_free()
	_floats.clear()
	_burns.clear()
	for d in _deployed.duplicate():
		if d.kind == "zip":
			_cut_zip(d)
		(d.node as Node).queue_free()
	_deployed.clear()
	_stuck_life.fill(0)
	for i in STUCK:
		_hide(_stuck_buf, i)
	_stuck.buffer = _stuck_buf
	_stuck.visible_instance_count = 0
	for p in _projectiles:
		p.active = false
		if p.whistle:
			p.whistle.stop()
		p.whistle = null
	for k in _buf:
		var b: PackedFloat32Array = _buf[k]
		for i in PROJ_POOL[k]:
			_hide(b, i)
		(_mm[k] as MultiMesh).buffer = b
		(_mm[k] as MultiMesh).visible_instance_count = 0


# ------------------------------------------------------------------ Heavy abilities
var _chains: Array = []  # chain claw visuals: {from: Actor, to: Actor or null, end: Vector3, t, life}
var _chain_mat: StandardMaterial3D


## Winch Claw: the claw flies along `dir`; the first enemy within range (a little aim forgiveness) is hooked:
## damage, then yanked to a couple of metres in front of us (a kick, so it works on guests' toys too).
## Returns the toy caught, or null.
func winch(attacker: Actor, dir: Vector3, auth := "") -> Actor:
	var cfg: Dictionary = Cfg.ABILITIES.winch
	last_winch = null
	var eye := attacker.eye_pos()
	attacker.reveal_at = now
	attacker.spawn_protect_until = minf(attacker.spawn_protect_until, now)
	var world := phys.raycast(eye, dir, cfg.range, true)
	var wt: float = world.dist if not world.is_empty() else float(cfg.range)
	var hit := _trace_actors(eye, dir, wt, attacker, 0.45)
	# a Mesh Shield dome (or a Barricade) in the way: the claw clangs off it
	var wall := barriers.trace(eye, dir, hit.t if not hit.is_empty() else wt, attacker)
	if not wall.is_empty():
		hit = {}
		wt = wall.t
	var caught: Actor = hit.actor if not hit.is_empty() and attacker.is_enemy(hit.actor) else null
	var end: Vector3 = eye + dir * (hit.t if caught else wt)
	_chains.append({"from": attacker, "to": caught, "end": end, "t": 0.0, "life": 0.45 if caught else 0.3})
	if caught == null:
		return null
	_auth = local_auth if auth == "" else auth  # "visual": someone else's claw, replayed (no damage)
	var point: Vector3 = eye + dir * hit.t
	# the hit reels them in (see _reel); a guest's claw goes to the host as a claim and is reeled there
	apply_damage(caught, attacker, cfg.damage, false, point, "winch", dir)
	fx.hit_spark(point, "#c0c0c0", false, true)
	_auth = "full"
	_flush_claims()
	last_winch = caught
	return caught


## A Winch Claw catch (with full authority): reel the toy in a straight line to a spot just in front of the
## Heavy, then it's stunned + glitched for a moment. A guest's own toy is reeled by its game (host sends it).
func _reel(target: Actor, attacker: Actor, dir: Vector3) -> void:
	var cfg: Dictionary = Cfg.ABILITIES.winch
	var fwd := Vector3(dir.x, 0, dir.z)
	fwd = fwd.normalized() if fwd.length() > 0.01 else attacker.forward()
	var to := attacker.pos + fwd * float(cfg.stop)
	var st: float = cfg.stun
	target.stunned_until = now + st
	target.stun_start = now
	target.glitched_until = maxf(target.glitched_until, now + st)
	if on_remote_reel.is_valid() and on_remote_reel.call(target, to, st, float(cfg.speed)):
		return
	target.start_reel(to, now)


## A harpoon hit (with full authority): a weaker Winch Claw. The toy is reeled `pull` m toward the shooter
## (never nearer than `stop`), no stun, and glitched for a moment. A guest's own toy is reeled by its game.
func _hook(target: Actor, attacker: Actor, hk: Dictionary) -> void:
	target.glitched_until = maxf(target.glitched_until, now + float(hk.glitch))
	var flat := Vector3(attacker.pos.x - target.pos.x, 0, attacker.pos.z - target.pos.z)
	var dist := flat.length()
	var pull := minf(float(hk.pull), dist - float(hk.stop))
	if pull < 0.3:
		return
	var to := target.pos + flat / dist * pull
	if on_remote_reel.is_valid() and on_remote_reel.call(target, to, 0.0, float(hk.speed)):
		return
	target.start_reel(to, now, float(hk.speed))


## The harpoon stopped: its line stays on the toy it hooked while it's reeled in, or whips back on a miss.
func _rope_done(p: Dictionary, target) -> void:
	var rope = p.get("rope")
	if rope == null:
		return
	p.rope = null
	rope.proj = null
	rope.end = p.pos
	rope.to = target
	rope.life = rope.t + (0.32 if target else 0.16)
	rope.back_at = rope.t


## Wrecking Rush, every frame while it runs: walls and props in front break, enemies in front are bowled over
## (once each per rush).
func rush_tick(a: Actor) -> void:
	var cfg: Dictionary = Cfg.ABILITIES.rush
	var fwd := a.rush_dir
	var front := a.pos + Vector3(0, 1.0, 0) + fwd * 0.9
	_auth = local_auth
	if destruction and now >= a.rush_smash_at:
		a.rush_smash_at = now + 0.08
		for e in destruction.blast_hits(front, 1.3, float(cfg.pieceDamage)):
			if not destruction.pieces[e.id].floor:  # through walls, not through the floor you're charging over
				_piece_hit(e.id, e.dmg, "blast", e.point, e.normal)
	for o in actors.call():
		if not o.alive or not a.is_enemy(o) or a.rush_hit.has(o.id):
			continue
		var to: Vector3 = o.pos - a.pos
		if absf(to.y) > 1.6:
			continue
		var flat := Vector3(to.x, 0, to.z)
		if flat.length() > 1.9 or (flat.length() > 0.3 and flat.normalized().dot(fwd) < 0.3):
			continue
		a.rush_hit[o.id] = true
		apply_damage(o, a, cfg.damage, false, o.chest_pos(), "rush", fwd)
		_kick(o, fwd.x * cfg.knockback, 4.0, fwd.z * cfg.knockback, 4.0)
		fx.hit_spark(o.chest_pos(), "#ffd23f", false, true)
		audio.punch(true, o.chest_pos())
	_auth = "full"
	_flush_claims()


## Gravity Vortex (Medium ability): a black hole at `pos` while its owner holds the key. With full authority (host /
## offline) it drags every enemy in range toward the middle (`Actor.pull_*`, refreshed every 0.1 s; a guest's toy
## is told with on_remote_pull); elsewhere it's only the look. Collapses with a small burst.
var _vortices: Array = []
## (actor, pos, on) -> a vortex opened / closed here (online sync)
var on_vortex := Callable()
## host: (actor, to, seconds, speed) -> true when that toy is a guest's (sent to them)
var on_remote_pull := Callable()


func start_vortex(owner: Actor, at: Vector3, auth := "") -> void:
	end_vortex(owner, true)
	if auth == "":
		auth = "full" if local_auth == "full" else "visual"
	var cfg: Dictionary = Cfg.ABILITIES.vortex
	var node := Node3D.new()
	node.position = at
	add_child(node)
	var core := Geo.sphere(0.55, 18, 12).mesh_instance(Mats.basic("#05010f"), Vector3.ZERO, Basis(), false)
	node.add_child(core)
	var m := Mats.glow("#7b61ff", 2.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = 0.55
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 3:
		node.add_child(Geo.torus(0.9 + i * 0.75, 0.05, 6, 36).mesh_instance(m, Vector3(0, -0.15 + i * 0.12, 0), Basis(Vector3.RIGHT, PI / 2 + 0.25 * i), false))
	var light := OmniLight3D.new()
	light.light_color = Color("#7b61ff")
	light.light_energy = 3.0 * Lighting.POINT_SCALE
	light.omni_range = 7.0
	node.add_child(light)
	_vortices.append({"pos": at, "owner": owner, "auth": auth, "born": now, "tick": 0.0, "node": node, "radius": float(cfg.radius)})
	audio.zap(at)
	if auth != "visual" or owner == local_mover:
		if on_vortex.is_valid() and (auth == "full" or owner == local_mover):
			on_vortex.call(owner, at, true)


## Close `owner`'s vortex (if any): with authority, the burst.
func end_vortex(owner: Actor, silent := false) -> void:
	for v in _vortices.duplicate():
		if v.owner != owner:
			continue
		_vortices.erase(v)
		(v.node as Node).queue_free()
		var cfg: Dictionary = Cfg.ABILITIES.vortex
		var burst := {"cfg": {"id": "vortex", "gadget": true, "explosion": cfg.burst}, "color": "#7b61ff", "shooter": owner, "power": 1.0}
		_auth = v.auth
		explode(v.pos, Vector3.UP, burst, null)
		_auth = "full"
		_flush_claims()
		if not silent and on_vortex.is_valid() and (v.auth == "full" or owner == local_mover):
			on_vortex.call(owner, v.pos, false)


func _update_vortices(dt: float) -> void:
	var cfg: Dictionary = Cfg.ABILITIES.vortex
	for v in _vortices.duplicate():
		var node: Node3D = v.node
		var owner: Actor = v.owner
		var grow: float = clampf((now - v.born) / 0.25, 0, 1)
		node.rotate_y(dt * 10.0)
		node.scale = Vector3.ONE * (0.3 + 0.7 * grow) * (1.0 + 0.06 * sin(now * 22))
		for i in 2:
			var a := randf() * TAU
			var r: float = float(v.radius) * randf_range(0.35, 1.0)
			var from: Vector3 = (v.pos as Vector3) + Vector3(cos(a) * r, randf_range(-1.0, 1.4), sin(a) * r)
			fx.glow.emit(from, ((v.pos as Vector3) - from) * 2.4, Color("#9d8cff") if i == 0 else Color("#4cc9f0"), 0.12, 0.38, {"drag": 1})
		# the owner holds it open (the player's key / a bot's timer); popped or out of time = collapse
		if owner == null or not owner.alive or (v.auth == "full" and now >= owner.vortex_until) or now - v.born > float(cfg.maxHold) + 0.4:
			if owner:
				owner.vortex_until = 0.0
			end_vortex(owner)
			continue
		if v.auth != "full":
			continue
		v.tick -= dt
		if v.tick > 0:
			continue
		v.tick = 0.1
		for o in actors.call():
			if not o.alive or not owner.is_enemy(o):
				continue
			var to: Vector3 = (v.pos as Vector3) - o.pos
			var d := Vector2(to.x, to.z).length()
			if d > float(v.radius) or absf(to.y) > 5.0:
				continue
			if not phys.los(v.pos, o.chest_pos(), true):
				continue
			var sp: float = float(cfg.pull) * (0.7 + 0.6 * (1.0 - d / float(v.radius)))
			# glitched while caught in it (no abilities / gadgets, half speed); guests get it through the snapshot
			o.glitched_until = maxf(o.glitched_until, now + float(cfg.glitch))
			if on_remote_pull.is_valid() and on_remote_pull.call(o, v.pos, 0.25, sp):
				continue
			o.pull_to = v.pos
			o.pull_speed = sp
			o.pull_until = now + 0.25


var _rope_m: StandardMaterial3D


func _rope_mat() -> StandardMaterial3D:
	if _rope_m == null:
		_rope_m = Mats.plastic("#f4e9cd", {"rough": 0.8})
	return _rope_m


func _update_chains(dt: float) -> void:
	if _chains.is_empty():
		return
	if _chain_mat == null:
		_chain_mat = Mats.metal("#b8bec6", 0.3)
	for c in _chains.duplicate():
		c.t += dt
		var from: Actor = c.from
		if c.t >= c.life or from == null or not from.alive:
			if c.has("node"):
				(c.node as Node).queue_free()
			_chains.erase(c)
			continue
		if not c.has("node"):
			var mi := MeshInstance3D.new()
			var thick := 0.012 if c.get("rope", false) else 0.05
			mi.mesh = Geo.cylinder(thick, thick, 1.0, 6).to_mesh(_rope_mat() if c.get("rope", false) else _chain_mat)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			var claw := MeshInstance3D.new()
			claw.mesh = Geo.cone(0.18, 0.35, 6).to_mesh(_chain_mat)
			add_child(claw)
			c.node = mi
			c.claw = claw
			c.node.tree_exiting.connect(func(): if is_instance_valid(claw): claw.queue_free())
		var p0 := from.chest_pos() + from.forward() * 0.4
		if c.get("rope", false):
			# from the gun, not the chest
			var fwd3 := Vector3(-sin(from.yaw) * cos(from.pitch), sin(from.pitch), -cos(from.yaw) * cos(from.pitch))
			p0 = from.eye_pos() + fwd3 * 0.7 + Vector3(0, -0.22, 0)
			(c.claw as MeshInstance3D).visible = false
		var to: Actor = c.to
		var p1: Vector3 = to.chest_pos() if to and to.alive else c.end
		# out, then back in on a miss
		var k: float = minf(1.0, c.t / 0.12)
		if c.get("rope", false):
			# a harpoon line: follows the harpoon in flight, then the toy it hooked, or whips back on a miss
			if c.proj != null:
				p1 = (c.proj.pos as Vector3) + (c.proj.offset as Vector3)
				k = 1.0
			elif to:
				k = 1.0
			else:
				k = maxf(0.0, 1.0 - (c.t - float(c.get("back_at", c.t))) / 0.16)
		elif to == null:
			k = minf(1.0, c.t / 0.12) if c.t < 0.15 else maxf(0.0, 1.0 - (c.t - 0.15) / 0.15)
		var tip := p0.lerp(p1, k)
		var len := maxf(0.01, p0.distance_to(tip))
		var mi2: MeshInstance3D = c.node
		mi2.transform = Transform3D(Traversal._y_to((tip - p0) / len).scaled_local(Vector3(1, len, 1)), (p0 + tip) / 2)
		(c.claw as MeshInstance3D).transform = Transform3D(Traversal._y_to((tip - p0) / len), tip)


## One-time catch-up for late guests. Lifetimes are relative to each peer's own simulation clock.
func pack_deployments(actors: Array) -> Array:
	var out := []
	for d in _deployed:
		if d.kind != "pexit":
			out.append([d.kind, actors.find(d.owner), Snapshot.v3(d.pos), d.until - now, d.yaw, Snapshot.v3(d.get("to", d.pos))])
	for b in barriers.list:
		if b.dying <= 0:
			out.append(["wall", actors.find(b.owner), Snapshot.v3(b.center), b.expireAt - now, b.yaw, b.kind, b.color, b.W, b.H, b.hp, b.dome, b.keep])
	for p in _projectiles:
		if p.active and p.cfg.get("gadget", false):
			out.append(["flight", actors.find(p.shooter), Snapshot.v3(p.pos), p.life, p.cfg.id, Snapshot.v3(p.vel), p.stuck, p.get("arm", 0), Snapshot.v3(p.get("normal", Vector3.UP))])
	for s in _smokes:
		out.append(["smoke", 0, Snapshot.v3(s.pos), s.until - now, s.r])
	for fire in _fires:
		out.append(["fire", actors.find(fire.shooter), Snapshot.v3(fire.pos), fire.until - now, fire.r, fire.wid])
	for q in _sonars:
		out.append(["sonar", actors.find(q.owner), Snapshot.v3(q.pos), q.next - now, q.left])
	for z in _floats:
		out.append(["float", actors.find(z.owner), Snapshot.v3(z.pos), z.until - now])
	for v in _vortices:
		out.append(["vortex", actors.find(v.owner), Snapshot.v3(v.pos), now - v.born])
	return out


func restore_deployments(rows: Array, actors: Array) -> void:
	for row in rows:
		var index := int(row[1])
		if index < 0 or index >= actors.size():
			continue
		var owner: Actor = actors[index]
		var at := Snapshot.vec(row[2])
		var left := float(row[3])
		match row[0]:
			"wall":
				if row[10] <= 0:
					at.y -= float(row[8]) / 2
				barriers.deploy(owner, at, row[4], row[6], now, {"kind": row[5], "width": row[7], "height": row[8], "hp": row[9], "duration": left, "dome": row[10], "keep": row[11]})
			"flight":
				var cfg: Dictionary = Cfg.GADGETS[row[4]]
				var vel := Snapshot.vec(row[5])
				_spawn_projectile(owner, cfg, at, vel.normalized(), at, 1, 1, "visual")
				for p in _projectiles:
					if p.active and p.shooter == owner and p.pos == at and p.cfg.id == row[4]:
						p.vel = vel
						p.life = left
						p.stuck = row[6]
						p.arm = row[7]
						p.normal = Snapshot.vec(row[8])
						break
			"smoke":
				_smokes.append({"pos": at, "r": row[4], "until": now + left})
			"fire" when Cfg.GADGETS.get(row[5], {}).get("explosion", {}).has("patch"):
				_add_patch(owner, row[5], at, now + left, "visual")
			"fire":
				_fires.append({"pos": at, "r": row[4], "until": now + left, "dps": 0, "shooter": owner, "auth": "visual", "tick": 0.0, "wid": row[5]})
			"sonar":
				_sonars.append({"pos": at, "owner": owner, "next": now + left, "left": int(row[4]), "cfg": Cfg.GADGETS.sonarBall.explosion.sonar})
			"float":
				_add_float(owner, at, now + left)
			"zip":
				_hang_zip(owner, "visual", {"a": at, "b": Snapshot.vec(row[5]), "wall": row[4] > 0.5}, now + left)
			"vortex":
				start_vortex(owner, at, "visual")
				_vortices.back().born = now - left
			"foam":
				var cfg: Dictionary = Cfg.GADGETS.foamCanister
				_foam(owner, cfg.explosion.foam, at, cfg.colors)
				_deployed.back().until = now + left
			"pmark", "portal":
				var cfg: Dictionary = Cfg.GADGETS.portal
				var dest := Snapshot.vec(row[5])
				_deploy_portal(owner, cfg, dest + Vector3.UP, Vector3.DOWN, "visual")
				var mark: Dictionary = _deployed.back()
				mark.node.position = dest
				mark.pos = dest
				if row[0] == "portal":
					var dir := U.yaw_fwd(row[4])
					_deploy_portal(owner, cfg, at - dir * 1.8, dir, "visual")
					_deployed.back().node.position = at
					_deployed.back().pos = at
					_deployed.back().until = now + left
				mark.until = now + left
			"pad", "sensor", "turret", "zapper":
				var gid: String = {"pad": "launchPad", "sensor": "motionSensor", "turret": "turret", "zapper": "bugZapper"}[row[0]]
				var dir := U.yaw_fwd(row[4])
				_deploy(owner, gid, at - dir * 1.6, dir, "visual")
				var d: Dictionary = _deployed.back()
				d.pos = at
				d.node.position = at
				d.until = now + left
