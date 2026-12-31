class_name Abilities
## The four extra abilities, shared by the player and the bots so both follow the same rules
## (port of src/entities/abilities.ts). Dash lives in Actor.move. deps = {combat, phys, audio}.


static func ability_color(a: Actor) -> String:
	if a.team >= 0:
		return Modes.TEAMS[a.team].color
	return "#ffd23f" if a.is_player else a.def.accent


## Where sounds for this toy come from (null = the listener's own toy).
static func _src(a: Actor):
	return null if a.is_player else a.chest_pos()


## Where a gadget leaves the hand and which way: along your aim with a little loft. [origin, dir]
static func gadget_throw(a: Actor) -> Array:
	var g: Dictionary = Cfg.GADGETS.get(a.gadget, {})
	var fwd := a.forward()
	var dir := fwd if g.get("dart", false) else (fwd + Vector3(0, 0.18 if g.has("mine") else 0.12, 0)).normalized()
	var origin := a.eye_pos() + Vector3(fwd.x, 0, fwd.z).normalized() * 0.35 + Vector3(0, -0.15, 0)
	return [origin, dir]


## Throw / place the gadget along your aim. Returns false while it's recharging.
static func try_gadget(a: Actor, now: float, deps: Dictionary) -> bool:
	if not a.alive or a.gadget == "" or not Cfg.GADGETS.has(a.gadget) or now < a.gadget_ready_at or a.glitched_until > now or a.hide_until > now or a.vortex_until > now:
		return false
	var g: Dictionary = Cfg.GADGETS[a.gadget]
	var cd: float = g.cooldown
	if g.has("remote"):
		if deps.combat.has_remote(a):
			# the charge is out: blow it, from wherever we are; now the full recharge starts
			a.gadget_ready_at = now + cd
			deps.combat.throw_gadget(a, a.gadget, a.eye_pos(), Vector3.ZERO)
			deps.audio.punch(false, _src(a))
			return true
		cd = float(g.remote.ready)  # thrown: it can be blown as soon as it's out
	if g.get("deploy", "") == "portal" and not deps.combat.has_portal_mark(a):
		cd = 1.0  # placing the mark; the full recharge starts when the portal opens
	var th := gadget_throw(a)
	if g.get("deploy", "") == "zip":
		th = [a.eye_pos(), a.forward()]
		if deps.combat.zip_spot(a, g, th[0], th[1]).is_empty():
			return false  # too close, too far or something in the way: keep it
	a.gadget_ready_at = now + cd
	deps.combat.throw_gadget(a, a.gadget, th[0], th[1])
	deps.audio.punch(false, _src(a))
	return true


## Bounce Burst (Medium): throw a pulse that launches every toy it catches.
static func try_burst(a: Actor, now: float, deps: Dictionary, dir: Vector3) -> bool:
	if not a.alive or not a.has("burst") or now < a.burst_ready_at or a.stunned_until > now or a.glitched_until > now or a.hide_until > now:
		return false
	var slot := 0 if a.burst_readies[0] <= a.burst_readies[1] else 1
	a.burst_readies[slot] = now + float(Cfg.ABILITIES.burst.cooldown)
	a.burst_ready_at = minf(a.burst_readies[0], a.burst_readies[1])
	a.reveal_at = now
	deps.combat.throw_gadget(a, "bounceBurst", a.eye_pos() + Vector3(0, -0.15, 0), dir.normalized())
	deps.audio.punch(false, _src(a))
	return true


## Rewind (Light): back to where you were a few seconds ago.
static func try_rewind(a: Actor, now: float, deps: Dictionary) -> bool:
	if not a.alive or not a.has("rewind") or now < a.rewind_ready_at or a.trail.is_empty() or a.zip != null or a.stunned_until > now or a.glitched_until > now or a.hide_until > now:
		return false
	a.rewind_ready_at = now + float(Cfg.ABILITIES.rewind.cooldown)
	var from := a.pos
	var to: Vector3 = a.trail[0][1]
	a.teleport(to + Vector3(0, 0.05, 0))
	a.trail = []
	deps.combat.rewind_fx(from, to)
	return true


## Melee swing (sword / spear). Returns false while the last swing is still going.
static func try_melee(a: Actor, now: float, deps: Dictionary) -> bool:
	if not a.alive or now < a.melee_ready_at or a.grapple != null or a.zip != null or a.hide_until > now or a.stunned_until > now:
		return false
	var md := a.melee_def()
	a.melee_ready_at = now + float(md.get("cooldown", md.swing))
	a.melee_t = md.swing
	var hits: Array = deps.combat.melee(a)
	deps.audio.punch(hits.size() > 0, _src(a))
	return true


## Twin Tacks (id dualBlades) lunge: dash at the nearest enemy in front, grab them (damage + stun, see Combat.lunge_hit).
## Returns false (nothing spent) when nobody is in reach.
static func try_lunge(a: Actor, now: float, deps: Dictionary) -> bool:
	if not a.alive or now < a.lunge_ready_at or a.grapple != null or a.zip != null or a.hide_until > now or a.stunned_until > now:
		return false
	var md := a.melee_def()
	if not md.has("lunge"):
		return false
	var l: Dictionary = md.lunge
	var eye := a.eye_pos()
	var fwd := a.forward()
	var best = null
	var best_d := 1e9
	for o in deps.combat.actors.call():
		if o == a or not o.alive or not a.is_enemy(o):
			continue
		var to: Vector3 = o.chest_pos() - eye
		var dist := to.length()
		if dist > float(l.range) or dist < 0.5 or fwd.angle_to(to) > deg_to_rad(float(l.arc)):
			continue
		if not deps.phys.los(eye, o.chest_pos(), true):
			continue
		if dist < best_d:
			best_d = dist
			best = o
	if best == null:
		return false
	a.lunge_ready_at = now + float(l.cooldown)
	a.melee_ready_at = now + 0.35
	a.melee_t = md.swing
	var flat: Vector3 = Vector3(best.pos.x - a.pos.x, 0, best.pos.z - a.pos.z)
	var dir: Vector3 = flat.normalized() if flat.length() > 0.01 else a.forward()
	a.start_reel(best.pos - dir * float(l.stop), now, float(l.speed))
	deps.combat.lunge_hit(a, best, dir)
	deps.audio.punch(true, _src(a))
	return true


## The held-aim move of a sword (`thrust`) or a pickaxe (`smash`).
static func try_heavy(a: Actor, now: float, deps: Dictionary) -> bool:
	if not a.alive or now < a.lunge_ready_at or a.grapple != null or a.zip != null or a.hide_until > now or a.stunned_until > now:
		return false
	var md := a.melee_def()
	var kind := "thrust" if md.has("thrust") else "smash"
	if not md.has(kind):
		return false
	var h: Dictionary = md[kind]
	a.lunge_ready_at = now + float(h.cooldown)
	a.melee_ready_at = now + 0.45
	a.melee_t = md.swing
	var d := {"id": md.id, "damage": h.damage, "range": h.range, "arcDeg": h.arcDeg, "knockback": h.knockback, "color": "#ffd23f", "move": kind}
	var fwd := a.forward()
	var wall: Dictionary = deps.phys.raycast(a.eye_pos(), fwd, float(h.range) if kind == "smash" else float(h.dash) + 0.8, true)
	if kind == "smash":
		var at: Vector3 = wall.point if not wall.is_empty() else a.eye_pos() + fwd * float(h.range) * 0.8
		d["shatter"] = {"at": at, "radius": h.radius}
	var hits: Array = deps.combat.melee(a, d)
	if kind == "thrust":
		var flat := Vector3(fwd.x, 0, fwd.z).normalized()
		var block: Dictionary = deps.phys.raycast(a.chest_pos(), flat, float(h.dash) + 0.8, true)
		var go := minf(float(h.dash), (float(block.dist) - 0.8) if not block.is_empty() else INF)
		if go > 0.5:
			a.start_reel(a.pos + flat * go, now, float(h.speed))
	deps.audio.punch(hits.size() > 0 or kind == "smash", _src(a))
	return true


## Roaster jab (right click with the flamethrower out): a short melee hit, `jab.damage`, any hold of the trigger aside.
static func try_jab(a: Actor, now: float, jab: Dictionary, deps: Dictionary) -> bool:
	if not a.alive or now < a.melee_ready_at or a.grapple != null or a.zip != null or a.hide_until > now or a.stunned_until > now:
		return false
	a.melee_ready_at = now + float(jab.cooldown)
	var d := {"id": a.weapon().id, "damage": float(jab.damage), "range": jab.range, "arcDeg": jab.arcDeg, "knockback": jab.knockback, "color": "#ffd23f"}
	var hits: Array = deps.combat.melee(a, d)
	deps.audio.punch(hits.size() > 0, _src(a))
	return true


## Fox Lamp: "azure" lets five foxfires go; "dash" and "beam" are the two ways its Firestorm comes out.
static func try_fox(a: Actor, now: float, move: String, deps: Dictionary) -> bool:
	var md := a.melee_def()
	if not a.alive or not md.has("azure") or a.grapple != null or a.zip != null or a.hide_until > now or a.stunned_until > now:
		return false
	if now < (a.azure_ready_at if move == "azure" else a.storm_ready_at):
		return false
	var dir := a.forward()
	if move == "azure":
		a.azure_ready_at = now + float(md.azure.cooldown)
		deps.combat.throw_gadget(a, "foxFires", a.eye_pos(), dir)
	else:
		a.storm_ready_at = now + float(md.storm.cooldown)
		deps.combat.throw_gadget(a, "foxDash" if move == "dash" else "foxBeam", a.eye_pos(), dir)
		if move == "dash":
			var flat := Vector3(dir.x, 0, dir.z).normalized()
			var wall: Dictionary = deps.phys.raycast(a.chest_pos(), flat, float(md.storm.dash) + 0.8, true)
			var go := minf(float(md.storm.dash), (float(wall.dist) - 0.8) if not wall.is_empty() else INF)
			if go > 0.5:
				a.start_reel(a.pos + flat * go, now, float(md.storm.speed))
	a.melee_ready_at = maxf(a.melee_ready_at, now + 0.2)
	a.melee_t = md.swing
	return true


## Toy Knife stab: `frac` (0..1) = how long aim was held out of `stab.charge`; `stab.damage` at full charge, same front or back.
static func try_stab(a: Actor, now: float, frac: float, deps: Dictionary) -> bool:
	if not a.alive or now < a.melee_ready_at or a.grapple != null or a.zip != null or a.hide_until > now or a.stunned_until > now:
		return false
	var md := a.melee_def()
	if not md.has("stab"):
		return false
	var st: Dictionary = md.stab
	var d := {"id": md.id, "damage": float(st.damage) * lerpf(float(st.min), 1.0, clampf(frac, 0, 1)), "range": st.range, "arcDeg": st.arcDeg,
		"knockback": st.knockback, "color": "#ffd23f"}
	a.melee_ready_at = now + float(st.cooldown)
	a.melee_t = md.swing
	var hits: Array = deps.combat.melee(a, d)
	deps.audio.punch(hits.size() > 0, _src(a))
	return true


## Where a Spring Hook fired along `dir` would latch, or null on a miss.
## Hooking the front of a ledge latches onto its top edge so the pull carries you up and over.
static func grapple_point(a: Actor, dir: Vector3, phys: Phys):
	var eye := a.eye_pos()
	var hit := phys.raycast(eye, dir, Cfg.ABILITIES.grapple.range, true)
	if hit.is_empty() or hit.dist < 2.5:
		return null
	var p: Vector3 = hit.point
	var n: Vector3 = hit.normal
	if n.y < -0.5:
		return p + n * 0.6  # underside of something: hang below it
	if n.y < 0.5:
		# wall or ledge face: look for a floor just above and behind the hit
		var into := -Vector3(n.x, 0, n.z).normalized()
		var probe := p + into * 0.7
		probe.y = p.y + 2.4
		var down := phys.raycast(probe, Vector3.DOWN, 2.6, true)
		if not down.is_empty() and down.normal.y > 0.7 and down.point.y > p.y - 0.2:
			return down.point + Vector3(0, 0.4, 0)
		return p + n * 0.5
	return p + Vector3(0, 0.4, 0)


## Spring Hook. Returns the anchor (Vector3), "miss" or false (cooldown).
static func try_grapple(a: Actor, dir: Vector3, now: float, deps: Dictionary):
	if not a.alive or not a.has("grapple") or now < a.grapple_ready_at or a.grapple != null:
		return false
	var anchor = grapple_point(a, dir, deps.phys)
	if anchor == null:
		a.grapple_ready_at = now + Cfg.ABILITIES.grapple.missCooldown
		deps.audio.grapple(_src(a), false)
		return "miss"
	a.start_grapple(anchor, now)
	deps.audio.grapple(_src(a), true)
	return anchor


## Winch Claw (Heavy): chain along `dir`; a caught enemy is reeled in front of you and stunned. A miss is a short cooldown.
static func try_winch(a: Actor, now: float, deps: Dictionary, dir: Vector3) -> bool:
	if not a.alive or not a.has("winch") or now < a.winch_ready_at or a.grapple != null or a.zip != null or a.hide_until > now or a.stunned_until > now:
		return false
	var cfg: Dictionary = Cfg.ABILITIES.winch
	var caught = deps.combat.winch(a, dir)
	a.winch_ready_at = now + (float(cfg.cooldown) if caught else float(cfg.missCooldown))
	deps.audio.grapple(_src(a), caught != null)
	return true


## Wrecking Rush (Heavy): charge the way you face.
static func try_rush(a: Actor, now: float, deps: Dictionary) -> bool:
	if not a.alive or not a.has("rush") or now < a.rush_ready_at or a.grapple != null or a.zip != null or a.rush_t > 0 or a.stunned_until > now or a.hide_until > now:
		return false
	var cfg: Dictionary = Cfg.ABILITIES.rush
	a.rush_ready_at = now + float(cfg.cooldown)
	a.rush_t = float(cfg.duration)
	a.rush_dir = Vector3(-sin(a.yaw), 0, -cos(a.yaw))
	a.rush_hit = {}
	a.rush_smash_at = 0.0
	a.dashing = false
	a.sliding = false
	a.reveal_at = now
	deps.audio.dash(_src(a))
	return true


## Gravity Vortex (Medium): open a black hole where you aim; it stays while the key is held (end_vortex), at most
## `maxHold` s. `hold` < 0 = held by the player; bots pass how long they keep it.
static func try_vortex(a: Actor, now: float, deps: Dictionary, dir: Vector3, hold := -1.0) -> bool:
	if not a.alive or not a.has("vortex") or now < a.vortex_ready_at or a.vortex_until > now or a.stunned_until > now or a.glitched_until > now:
		return false
	var cfg: Dictionary = Cfg.ABILITIES.vortex
	var eye := a.eye_pos()
	var hit: Dictionary = deps.phys.raycast(eye, dir, cfg.range, true)
	var at: Vector3 = eye + dir * float(cfg.range)
	if not hit.is_empty():
		at = (hit.point as Vector3) + (hit.normal as Vector3) * 0.9
	a.vortex_ready_at = now + float(cfg.cooldown)
	a.vortex_until = now + (float(cfg.maxHold) if hold < 0 else minf(hold, float(cfg.maxHold)))
	a.reveal_at = now
	deps.combat.start_vortex(a, at)
	return true


static func end_vortex(a: Actor, deps: Dictionary) -> void:
	if a.vortex_until <= 0:
		return
	a.vortex_until = 0.0
	deps.combat.end_vortex(a)


## Iron Hide (Heavy): a few seconds of bouncing every hit back at its sender (and no attacking yourself).
static func try_hide(a: Actor, now: float, deps: Dictionary) -> bool:
	if not a.alive or not a.has("hide") or now < a.hide_ready_at:
		return false
	var cfg: Dictionary = Cfg.ABILITIES.hide
	a.hide_ready_at = now + float(cfg.cooldown)
	a.hide_until = now + float(cfg.duration)
	deps.audio.shield_up(_src(a))
	return true


## Cloak toggle.
static func try_cloak(a: Actor, now: float, deps: Dictionary) -> bool:
	if not a.alive or (not a.has("cloak") and not a.cloaked):
		return false
	var was := a.cloaked
	if not a.toggle_cloak(now):
		return false
	deps.audio.cloak(not was, _src(a))
	return true


## Mesh Shield: a hex-wire dome goes up round you (on the floor where you stand).
static func try_shield(a: Actor, now: float, deps: Dictionary, yaw = null) -> bool:
	if yaw == null:
		yaw = a.yaw
	if not a.alive or not a.has("shield") or now < a.shield_ready_at:
		return false
	a.shield_ready_at = now + Cfg.ABILITIES.shield.cooldown
	var p := a.pos
	# sit it on the floor under you (mid-jump it still drops to the ground)
	var g: float = deps.phys.ray_dist(Vector3(p.x, a.pos.y + 0.3, p.z), Vector3.DOWN, 6, true)
	p.y = a.pos.y if g == INF else a.pos.y + 0.3 - g
	deps.combat.barriers.deploy(a, p, yaw, ability_color(a), now, {"dome": float(Cfg.ABILITIES.shield.radius)})
	if deps.combat.on_shield.is_valid():
		deps.combat.on_shield.call(a, yaw)
	deps.audio.shield_up(null if a.is_player else p)
	return true
