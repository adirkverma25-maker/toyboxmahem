class_name Barriers
extends Node3D
## Mesh Shield: a hex-wire dome round its owner that eats enemy bullets, darts, claws and splash coming in from
## outside (an enemy who walks inside can still shoot you); the Heavy's Barricade is the flat wall version
## (port of Barriers.ts). Teammates (and the owner) shoot straight through both.

const SHADER := preload("res://shaders/barrier.gdshader")

var list: Array = []
var _quad := QuadMesh.new()
var _dome: ArrayMesh = null


## Unit half-sphere standing on its base: u goes round, v from the ground (1) to the top (0) so the shader's
## hex grid keeps its shape and the rim sits on the ground.
static func _dome_mesh() -> ArrayMesh:
	var segs := 48
	var rings := 16
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rings:
		for i in segs:
			var quad := []
			for c in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var u: float = float(c[0]) / segs
				var lat: float = float(c[1]) / rings * PI / 2
				var p := Vector3(cos(u * TAU) * cos(lat), sin(lat), sin(u * TAU) * cos(lat))
				quad.append([p, Vector2(u, 1.0 - float(c[1]) / rings)])
			for k in [0, 1, 2, 0, 2, 3]:
				st.set_normal(quad[k][0])
				st.set_uv(quad[k][1])
				st.add_vertex(quad[k][0])
	return st.commit()
var on_break := Callable()


## Does this barrier stop shots from `shooter`?
func blocks(b: Dictionary, shooter) -> bool:
	if b.dying > 0 or shooter == null or shooter == b.owner:
		return false
	if shooter.team >= 0:
		return shooter.team != b.team
	return true


## opts (the Heavy's Barricade): kind, width, height, hp, duration, keep (stays up after its owner is popped),
## dome (a radius: a half-sphere standing on `pos` instead of a wall)
func deploy(owner: Actor, pos: Vector3, yaw: float, color: String, now: float, opts := {}) -> Dictionary:
	var kind: String = opts.get("kind", "shield")
	# one of each kind per toy
	for b in list:
		if b.owner == owner and b.dying <= 0 and b.kind == kind:
			b.dying = 0.3
	var cfg: Dictionary = Cfg.ABILITIES.shield.duplicate()
	for k in ["width", "height", "hp", "duration"]:
		if opts.has(k):
			cfg[k] = opts[k]
	var dome: float = float(opts.get("dome", 0.0))
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("uColor", U.col(color))
	mat.set_shader_parameter("uSize", Vector2(cfg.width, cfg.height))
	mat.render_priority = 6
	var mesh := MeshInstance3D.new()
	mesh.mesh = _quad
	if dome > 0:
		if _dome == null:
			_dome = _dome_mesh()
		mesh.mesh = _dome
		# hexes the same size as on a wall, wrapping round without a seam; rim only along the ground
		mat.set_shader_parameter("uSize", Vector2(round(TAU * dome * 3.2) / 3.2, PI * dome / 2.0))
		mat.set_shader_parameter("uDome", true)
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.extra_cull_margin = 4
	var center := Vector3(pos.x, pos.y + cfg.height / 2.0, pos.z) if dome <= 0 else pos
	mesh.transform = Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3(cfg.width, cfg.height, 1)), center)
	add_child(mesh)
	var b := {
		"owner": owner, "team": owner.team, "center": center, "normal": Vector3(-sin(yaw), 0, -cos(yaw)),
		"right": Vector3(cos(yaw), 0, -sin(yaw)), "up": Vector3.UP, "yaw": yaw,
		"halfW": cfg.width / 2.0, "halfH": cfg.height / 2.0,
		"hp": float(cfg.hp), "expireAt": now + cfg.duration, "born": now, "mesh": mesh, "mat": mat, "color": color,
		"flash": 0.0, "dying": 0.0, "kind": kind, "W": float(cfg.width), "H": float(cfg.height), "maxHp": float(cfg.hp),
		"keep": opts.get("keep", false), "dome": dome,
	}
	list.append(b)
	return b


## Ray/segment test. Returns {b, t} for the nearest blocking barrier along unit `d`, or {}.
func trace(o: Vector3, d: Vector3, max_t: float, shooter) -> Dictionary:
	var best := {}
	for b in list:
		if not blocks(b, shooter):
			continue
		if b.dome > 0:
			# half-sphere: the first crossing of its shell above the ground, from either side
			var oc: Vector3 = o - (b.center as Vector3)
			var hb := oc.dot(d)
			var disc: float = hb * hb - (oc.dot(oc) - b.dome * b.dome)
			if disc < 0:
				continue
			var sq := sqrt(disc)
			for tt in [-hb - sq, -hb + sq]:
				if tt < 0 or tt > max_t or (o + d * tt).y < b.center.y - 0.05:
					continue
				if best.is_empty() or tt < best.t:
					best = {"b": b, "t": tt, "n": ((o + d * tt) - (b.center as Vector3)).normalized()}
				break
			continue
		var n: Vector3 = b.normal
		var denom := d.dot(n)
		if absf(denom) < 1e-5:
			continue
		var t := ((b.center as Vector3) - o).dot(n) / denom
		if t < 0 or t > max_t:
			continue
		var p := o + d * t - (b.center as Vector3)
		if absf(p.dot(b.right)) > b.halfW or absf(p.y) > b.halfH:
			continue
		if best.is_empty() or t < best.t:
			best = {"b": b, "t": t, "n": n}
	return best


## Is the straight line between two points cut by a barrier that blocks `shooter`?
func between(a: Vector3, c: Vector3, shooter) -> Dictionary:
	var d := c - a
	var l := d.length()
	if l < 1e-4:
		return {}
	return trace(a, d / l, l, shooter)


func damage(b: Dictionary, amount: float) -> void:
	if b.dying > 0:
		return
	b.hp -= amount
	b.flash = 1.0
	if b.hp <= 0:
		b.dying = 0.35
		if on_break.is_valid():
			on_break.call(b)


func update(dt: float, now: float) -> void:
	for i in range(list.size() - 1, -1, -1):
		var b: Dictionary = list[i]
		var H: float = b.H
		var W: float = b.W
		var m: ShaderMaterial = b.mat
		m.set_shader_parameter("uTime", now)
		b.flash = maxf(0, b.flash - dt * 5)
		m.set_shader_parameter("uFlash", b.flash)
		m.set_shader_parameter("uHealth", maxf(0, b.hp / b.maxHp))
		if b.dying <= 0 and (now >= b.expireAt or (not b.owner.alive and not b.keep)):
			b.dying = 0.35
		if b.dome > 0:
			var r: float = b.dome
			var s := r
			if b.dying > 0:
				b.dying -= dt
				m.set_shader_parameter("uAlpha", maxf(0, b.dying / 0.35))
				s = r * (1.0 + 0.15 * (1 - maxf(0, b.dying / 0.35)))
				if b.dying <= 0:
					(b.mesh as Node).queue_free()
					list.remove_at(i)
					continue
			else:
				var gr := minf(1, (now - b.born) / 0.25)
				m.set_shader_parameter("uAlpha", gr * (0.55 + 0.45 * sin(now * 20) if now > b.expireAt - 1.2 else 1.0))
				s = r * (0.3 + 0.7 * gr)
			(b.mesh as MeshInstance3D).transform = Transform3D(Basis().scaled(Vector3(s, s, s)), b.center)
			continue
		var sy := H
		if b.dying > 0:
			b.dying -= dt
			m.set_shader_parameter("uAlpha", maxf(0, b.dying / 0.35))
			sy = H * (0.6 + 0.4 * maxf(0, b.dying / 0.35))
			if b.dying <= 0:
				(b.mesh as Node).queue_free()
				list.remove_at(i)
				continue
		else:
			var grow := minf(1, (now - b.born) / 0.25)
			m.set_shader_parameter("uAlpha", grow * (0.55 + 0.45 * sin(now * 20) if now > b.expireAt - 1.2 else 1.0))
			sy = H * grow
		(b.mesh as MeshInstance3D).transform = Transform3D(Basis(Vector3.UP, b.yaw).scaled_local(Vector3(W, maxf(0.001, sy), 1)), b.center)


func clear() -> void:
	for b in list:
		(b.mesh as Node).queue_free()
	list = []
