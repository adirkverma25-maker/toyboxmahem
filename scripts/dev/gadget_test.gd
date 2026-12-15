class_name GadgetTest
extends RefCounted
## Dev check (--screen=gadgettest --map=toycity): throw each gadget at a dummy in Training and report the
## damage; mines get a dummy walked onto them; one frag at a hard wall panel must break it.

static func run(g) -> void:
	var tree: SceneTree = g.get_tree()
	await tree.create_timer(1.0).timeout
	Binds._defaults()  # the default keys, whatever this PC's player has bound (in memory only)
	g.start_match("normal", "training")
	while g.match_.phase != "playing":
		await tree.process_frame
	var pa: Actor = g.player.actor
	var dummy: Actor = null
	for o in g.actors:
		if o != pa:
			dummy = o
			break
	var bad := 0
	g.bot_by_actor[dummy].hold_still = true  # the dummy only moves when a test moves it
	var shots := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
	# hand slots: 2 / F picks the gadget, fire held aims, release throws and goes back to the weapon; 3, 4 and the wheel
	pa.gadgets = ["fragGrenade", "smokeBomb"]  # both slots filled, whatever this PC's player has bought
	pa.gadget_slot = 0
	pa.gadget_ready_at = 0
	pa.teleport(Vector3(0, 0.3, 14))
	pa.yaw = 0
	pa.pitch = 0.1
	var tap := func(act: String) -> void:
		var k: String = Binds.kb[act][0]
		g.input._pressed[k] = true
		g.input._down[k] = true
	await tree.process_frame
	tap.call("weapon2")
	await tree.process_frame
	var on_gadget: bool = pa.hand == 1
	var fk: String = Binds.kb["fire"][0]
	g.input._pressed[fk] = true
	for i in 20:
		g.input._down[fk] = true
		await tree.process_frame
	var aimed: bool = g.player.gadget_aiming
	if shots != "":
		g._shot(shots.path_join("grenade_aim.png"))
	g.input._down.erase(fk)
	for i in 5:
		await tree.process_frame
	var thrown: bool = pa.gadget_ready_at > g.time and pa.hand == 0
	# the wheel goes weapon -> first gadget -> second gadget -> weapon
	var seen: Array = []
	for i in 3:
		g.input.wheel = 1
		await tree.process_frame
		seen.append(g.player.hand_slot())
	var wheel_ok: bool = seen == [1, 2, 0]
	var press := func(act: String) -> int:
		tap.call(act)
		await tree.process_frame
		g.input._down.erase(Binds.kb[act][0])
		await tree.process_frame
		return g.player.hand_slot()
	# F = first gadget (again: back to the weapon), G = second, 2 / 3 pick them straight
	var keys: Array = [await press.call("gadget"), await press.call("gadget"), await press.call("gadget2"), await press.call("gadget2"),
		await press.call("weapon2"), await press.call("weapon3"), await press.call("weapon1")]
	var keys_ok: bool = keys == [1, 0, 2, 0, 1, 2, 0]
	print("[gadget] slots: 2 -> gadget %s, fire aims %s, release throws + back to weapon %s, wheel %s, F F G G 2 3 1 %s" % [on_gadget, aimed, thrown, seen, keys])
	if not (on_gadget and aimed and thrown and wheel_ok and keys_ok):
		bad += 1
	for gid in Cfg.GADGETS:
		if not Cfg.GADGETS[gid].has("projectile") or Cfg.GADGETS[gid].has("remote") or float(Cfg.GADGETS[gid].explosion.get("maxDamage", 0)) <= 0:
			continue  # placed gadgets, the infuser, the drill and the Remote Charge are checked below
		pa.teleport(Vector3(0, 0.3, 10))
		pa.yaw = 0
		pa.pitch = -0.15
		dummy.teleport(Vector3(0, 0.3, 4))
		dummy.yaw = PI  # facing the thrower
		if not dummy.alive:
			dummy.spawn(Vector3(0, 0.3, 4), PI, g.time)
		dummy.respawn_at = -1.0
		dummy.health = dummy.max_health
		dummy.shield = 0
		dummy.spawn_protect_until = 0
		dummy.flashed_until = 0
		await tree.process_frame
		var hp0: float = dummy.health
		g.combat.throw_gadget(pa, gid, pa.eye_pos(), (Vector3(0, -0.12, -1)).normalized())
		# game time, not frames (headless runs far above 60 fps): mines need to land and arm (0.8 s) first
		var is_mine: bool = Cfg.GADGETS[gid].has("mine")
		var wait: float = 2.9 if Cfg.GADGETS[gid].has("drill") else (2.6 if is_mine else 1.5)
		var gt0: float = g.time
		while g.time - gt0 < wait:
			if is_mine and g.time - gt0 > 1.6:
				dummy.teleport(Vector3(0, 0.3, 6.5))
			else:
				dummy.teleport(Vector3(0, 0.3, 4))
			await tree.process_frame
		var lost: float = hp0 - dummy.health
		print("[gadget] %s: dummy lost %.0f%s%s" % [gid, lost, " (glitched)" if dummy.glitched_until > g.time else "", " (flashed %.1f s)" % (dummy.flashed_until - g.time) if dummy.flashed_until > g.time else ""])
		var glitchy: bool = Cfg.GADGETS[gid].explosion.has("glitch")
		if glitchy:
			print("[gadget] glitched toy's speed x%.2f" % dummy.speed_mult(g.time))
		if lost <= 0 or (glitchy and (dummy.glitched_until <= g.time or dummy.speed_mult(g.time) > 0.51)) or (gid == "flashbang" and dummy.flashed_until <= g.time):
			bad += 1
		dummy.flashed_until = 0
		dummy.glitched_until = 0
		if not dummy.alive:
			dummy.spawn(Vector3(0, 0.3, 4), PI, g.time)  # a real respawn (collider back on)
		dummy.respawn_at = -1.0
	# Remote Charge: thrown, it sticks and waits (no proximity, no timer); F blows it from 30 m away
	pa.gadget_slot = 0
	pa.gadget = "remoteCharge"
	pa.gadget_ready_at = 0
	pa.hand = 0
	pa.teleport(Vector3(8, 0.3, 10))
	pa.yaw = 0
	pa.pitch = -0.15
	if not dummy.alive:
		dummy.spawn(Vector3(8, 0.3, 6.5), PI, g.time)
	dummy.respawn_at = -1.0
	dummy.teleport(Vector3(8, 0.3, 6.5))
	dummy.health = dummy.max_health
	dummy.shield = 0
	dummy.spawn_protect_until = 0
	await tree.process_frame
	Abilities.try_gadget(pa, g.time, {"combat": g.combat, "phys": g.phys, "audio": g.audio})
	var rc_t0: float = g.time
	while g.time - rc_t0 < 3.0:
		await tree.process_frame
	var rcp = g.combat.remote_of(pa)
	var rc_waited: bool = rcp != null and rcp.stuck and dummy.health == dummy.max_health
	var rc_at: Vector3 = rcp.pos if rcp != null else Vector3.ZERO
	dummy.teleport(Vector3(rc_at.x, 0.3, rc_at.z + 0.8))
	pa.teleport(Vector3(8, 0.3, 36))
	dummy.health = dummy.max_health
	await tree.process_frame
	tap.call("gadget")
	for i in 3:
		await tree.process_frame
	var rc_lost: float = dummy.max_health - dummy.health if dummy.alive else dummy.max_health
	var rc_gone: bool = not g.combat.has_remote(pa)
	var rc_cd: float = pa.gadget_ready_at - g.time
	print("[gadget] remoteCharge: stuck and waited 3 s %s, F from 30 m blew it %s (dummy lost %.0f), still in hand-slot 0 %s, recharge %.0f s" % [rc_waited, rc_gone, rc_lost, pa.hand == 0, rc_cd])
	if not rc_waited or not rc_gone or rc_lost <= 0 or pa.hand != 0 or rc_cd < 13:
		bad += 1
	if not dummy.alive:
		dummy.spawn(Vector3(0, 0.3, 4), PI, g.time)
	dummy.respawn_at = -1.0
	# two frags on a hard wall panel
	var D: Destruction = g.destruction
	var panel := -1
	for p in D.pieces:
		if p.cls == "hard" and not p.broken and p.mn.y < 0.5:
			panel = p.id
			break
	if panel >= 0:
		var pc: Dictionary = D.pieces[panel]
		var c: Vector3 = (pc.mn + pc.mx) / 2
		var shell := {"cfg": Cfg.GADGETS.fragGrenade, "color": "#556b2f", "shooter": pa, "power": 1.0}
		g.combat.explode(c + Vector3(0, 0, 0), Vector3.UP, shell, null)
		var after_one: bool = D.is_broken(panel)
		g.combat.explode(c, Vector3.UP, shell, null)
		print("[gadget] frag vs wall: broken after one %s, after two %s" % [after_one, D.is_broken(panel)])
		if not after_one:  # one frag blows a hole in the wall it hits
			bad += 1
	# turret: set it down facing a dummy; count only its own bullets (old fire patches are cleared first)
	g.combat._fires.clear()
	pa.teleport(Vector3(14, 0.3, 12))
	pa.yaw = 0
	pa.pitch = 0
	dummy.health = dummy.max_health
	dummy.shield = 0
	await tree.process_frame
	var tur := [0.0]
	g.events.on("damage", func(e): if e.weapon == "turret": tur[0] += e.amount)
	g.combat.throw_gadget(pa, "turret", pa.eye_pos(), Vector3(0, 0, -1))
	var tt0: float = g.time
	while g.time - tt0 < 4.0:
		dummy.teleport(Vector3(14, 0.3, 3))
		dummy.health = maxf(dummy.health, 50)
		await tree.process_frame
	print("[gadget] turret: its bullets did %.0f in 4 s" % tur[0])
	if tur[0] <= 0:
		bad += 1
	# launch pad: step on it and fly
	pa.teleport(Vector3(-14, 0.3, 12))
	pa.yaw = 0
	await tree.process_frame
	g.combat.throw_gadget(pa, "launchPad", pa.eye_pos(), Vector3(0, 0, -1))
	await tree.process_frame
	var pad_at: Vector3 = g.combat._deployed[g.combat._deployed.size() - 1].pos
	dummy.teleport(pad_at + Vector3(0, 0.05, 0))
	var flew := 0.0
	var pt0: float = g.time
	while g.time - pt0 < 1.2:
		await tree.process_frame
		flew = maxf(flew, dummy.pos.y - pad_at.y)
	print("[gadget] launch pad: flew %.1f m up" % flew)
	if flew < 7.0:
		bad += 1
	# portal: mark a spot, open the portal, walk a toy in: it comes out at the mark
	pa.teleport(Vector3(-8, 0.3, 12))
	pa.yaw = 0
	pa.pitch = 0
	await tree.process_frame
	g.combat.throw_gadget(pa, "portal", pa.eye_pos(), (Vector3(-8, 0.3, -4) - pa.eye_pos()).normalized())
	await tree.process_frame
	g.combat.throw_gadget(pa, "portal", pa.eye_pos(), Vector3(0, 0, -1))
	await tree.process_frame
	var por: Dictionary = {}
	for d in g.combat._deployed:
		if d.kind == "portal" and d.owner == pa:
			por = d
	if por.is_empty():
		print("[gadget] portal: didn't open")
		bad += 1
	else:
		dummy.teleport(por.pos + Vector3(0, 0.05, 0))
		for i in 10:
			await tree.process_frame
		var off: float = dummy.pos.distance_to(por.to)
		print("[gadget] portal: walked in, came out %.1f m from the mark (%.0f m away)" % [off, (por.pos as Vector3).distance_to(por.to)])
		if off > 1.5:
			bad += 1
		# standing in the far door doesn't bounce you back; step out and walk in again: back to the portal
		for i in 10:
			await tree.process_frame
		var stayed: bool = dummy.pos.distance_to(por.to) < 1.5
		dummy.teleport(por.to + Vector3(3, 0.05, 0))
		var ot0: float = g.time
		while g.time - ot0 < 0.5:
			await tree.process_frame
		dummy.teleport(por.to + Vector3(0, 0.05, 0))
		for i in 10:
			await tree.process_frame
		var back: float = dummy.pos.distance_to(por.pos)
		print("[gadget] portal: no bounce back %s, walked into the mark end, came out %.1f m from the portal" % [stayed, back])
		if not stayed or back > 1.5:
			bad += 1
	# the Heavy's Barricade: a wide wall that stops an enemy's darts
	pa.teleport(Vector3(-2, 0.3, 12))
	pa.yaw = 0
	pa.pitch = 0
	await tree.process_frame
	g.combat.throw_gadget(pa, "barricade", pa.eye_pos(), Vector3(0, 0, -1))
	var bar: Dictionary = {}
	for b in g.combat.barriers.list:
		if b.owner == pa and b.kind == "barricade":
			bar = b
	var blocked := false
	if not bar.is_empty():
		blocked = not g.combat.barriers.trace((bar.center as Vector3) + Vector3(0, 0, -6), Vector3(0, 0, 1), 8.0, dummy).is_empty()
	print("[gadget] barricade: up %s, %.1f m wide, %.0f hp, blocks an enemy shot %s" % [not bar.is_empty(), bar.get("W", 0.0), bar.get("hp", 0.0), blocked])
	if bar.is_empty() or not blocked or bar.W < 3.0:
		bad += 1
	g.combat.barriers.clear()
	# Mesh Shield (Medium): a dome round you; an enemy outside can't shoot (or claw) in, one inside can
	pa.cls = "medium"
	pa.abilities = ["shield"]
	pa.shield_ready_at = 0
	pa.teleport(Vector3(-2, 0.3, 12))
	await tree.process_frame
	var sdeps := {"combat": g.combat, "phys": g.phys, "audio": g.audio}
	var sup: bool = Abilities.try_shield(pa, g.time, sdeps)
	var dome: Dictionary = {}
	for b in g.combat.barriers.list:
		if b.owner == pa and b.kind == "shield":
			dome = b
	var chest := pa.chest_pos()
	var from_out: Dictionary = g.combat.barriers.between(chest + Vector3(0, 1.0, -9), chest, dummy)
	var from_side: Dictionary = g.combat.barriers.between(chest + Vector3(8, 0.2, 0), chest, dummy)
	var from_in: Dictionary = g.combat.barriers.between(chest + Vector3(1.2, 0, 0.6), chest, dummy)
	var own_out: Dictionary = g.combat.barriers.between(chest, chest + Vector3(0, 0, -9), pa)
	print("[gadget] mesh shield dome: up %s (radius %.1f), blocks a shot from outside %s / from the side %s, an enemy inside gets through %s, owner shoots out %s" % [sup and not dome.is_empty(), float(dome.get("dome", 0.0)), not from_out.is_empty(), not from_side.is_empty(), from_in.is_empty(), own_out.is_empty()])
	if not sup or dome.is_empty() or from_out.is_empty() or from_side.is_empty() or not from_in.is_empty() or not own_out.is_empty():
		bad += 1
	if shots != "" and not dome.is_empty():
		# from inside, then stepped back out to see the whole dome
		for i in 20:
			await tree.process_frame
		g._shot(shots.path_join("shield_dome_inside.png"))
		pa.teleport(Vector3(-2, 0.3, 20))
		pa.pitch = -0.08
		for i in 20:
			await tree.process_frame
		g._shot(shots.path_join("shield_dome_outside.png"))
	g.combat.barriers.clear()
	# Gravity Vortex (Medium): held open 2 s, drags a toy 6 m away into the middle, bursts when let go
	pa.cls = "medium"
	pa.abilities = ["vortex"]
	pa.vortex_ready_at = 0
	pa.teleport(Vector3(-2.4, 0.3, 23))
	pa.yaw = 0
	pa.pitch = -0.12
	if not dummy.alive:
		dummy.spawn(Vector3(3.6, 0.3, 14), PI, g.time)
	dummy.respawn_at = -1.0
	dummy.teleport(Vector3(3.6, 0.3, 14))
	dummy.health = dummy.max_health
	dummy.shield = 0
	dummy.spawn_protect_until = 0
	await tree.process_frame
	var vhp: float = dummy.health
	var vadeps := {"combat": g.combat, "phys": g.phys, "audio": g.audio}
	var qk: String = Binds.kb["ability1"][0]
	g.input._down[qk] = true  # the player holds the ability key
	var vopen: bool = Abilities.try_vortex(pa, g.time, vadeps, (Vector3(-1.0, 0.0, 14) - pa.eye_pos()).normalized(), 2.0)
	var vpos: Vector3 = g.combat._vortices[0].pos if g.combat._vortices.size() else Vector3.ZERO
	var vt0: float = g.time
	var vclosest := 99.0
	var d0: float = Vector2(dummy.pos.x - vpos.x, dummy.pos.z - vpos.z).length()
	var vglitched := false
	while g.time - vt0 < 2.5:
		await tree.process_frame
		if g.time - vt0 > 0.5 and g.time - vt0 < 1.8 and dummy.glitched_until > g.time:
			vglitched = true
		if g.time - vt0 > 2.0:
			g.input._down.erase(qk)  # let go: it collapses
		vclosest = minf(vclosest, Vector2(dummy.pos.x - vpos.x, dummy.pos.z - vpos.z).length())
	print("[gadget] gravity vortex: opened %s, dragged from %.1f m to %.1f m of the middle, glitched inside %s, burst did %.0f, closed %s" % [vopen, d0, vclosest, vglitched, vhp - dummy.health, g.combat._vortices.is_empty()])
	if not vopen or vclosest > 1.5 or not vglitched or vhp - dummy.health < 40 or not g.combat._vortices.is_empty():
		bad += 1
	pa.cls = "heavy"
	# Winch Claw: hook a toy 12 m away, it lands right in front of you
	pa.cls = "heavy"
	pa.abilities = ["winch"]
	pa.winch_ready_at = 0
	pa.teleport(Vector3(-2.4, 0.3, 23))
	pa.yaw = 0
	pa.pitch = 0
	# other bots the vortex dragged into the middle (and glitched, so they walk off slowly) must not stand in the
	# claw's line: park them off to the side
	for o in g.actors:
		if o != pa and o != dummy and o.alive and absf(o.pos.x + 2.4) < 3.0 and o.pos.z > 8 and o.pos.z < 25:
			o.teleport(Vector3(o.pos.x + (6.0 if o.pos.x > -2.4 else -6.0), o.pos.y + 0.3, o.pos.z))
	dummy.spawn(Vector3(-2.4, 0.3, 11), 0.0, g.time)  # a real respawn: earlier tests popped it (collider off)
	dummy.health = dummy.max_health
	dummy.spawn_protect_until = 0
	await tree.process_frame
	var dhp: float = dummy.health
	var adeps := {"combat": g.combat, "phys": g.phys, "audio": g.audio}
	Abilities.try_winch(pa, g.time, adeps, (dummy.chest_pos() - pa.eye_pos()).normalized())
	var wt0: float = g.time
	var closest := 99.0
	while g.time - wt0 < 1.2:
		await tree.process_frame
		closest = minf(closest, Vector2(dummy.pos.x - pa.pos.x, dummy.pos.z - pa.pos.z).length())

	var land: float = Vector2(dummy.pos.x - pa.pos.x, dummy.pos.z - pa.pos.z).length()
	print("[gadget] winch claw: dummy lost %.0f, pulled from 12 m to %.1f m in front (closest %.1f)" % [dhp - dummy.health, land, closest])
	if dhp - dummy.health <= 0 or closest > 2.4 or closest < 0.8:
		bad += 1
	# stunned + glitched for a second straight after the catch
	dummy.teleport(Vector3(-2.4, 0.3, 11))
	pa.winch_ready_at = 0
	await tree.process_frame
	Abilities.try_winch(pa, g.time, adeps, (dummy.chest_pos() - pa.eye_pos()).normalized())
	var stun_ok: bool = dummy.stunned_until > g.time + 0.8 and dummy.glitched_until > g.time + 0.8
	await tree.create_timer(1.3).timeout
	print("[gadget] winch claw: stunned + glitched for a second %s, free again after %s" % [stun_ok, dummy.stunned_until <= g.time])
	if not stun_ok or dummy.stunned_until > g.time:
		bad += 1
	# Iron Hide: a 153 headshot on the Heavy comes straight back at the shooter
	pa.abilities = ["hide"]
	pa.hide_ready_at = 0
	pa.health = pa.max_health
	pa.shield = 0
	pa.spawn_protect_until = 0
	dummy.health = dummy.max_health
	dummy.shield = 0
	dummy.spawn_protect_until = 0
	Abilities.try_hide(pa, g.time, adeps)
	var shp: float = dummy.health
	g.combat.apply_damage(pa, dummy, 153.0, true, pa.head_pos(), "thunderspring", Vector3(0, 0, 1))
	var can_shoot: bool = Abilities.try_melee(pa, g.time, adeps)
	var back: float = shp - dummy.health if dummy.alive else shp
	print("[gadget] iron hide: heavy lost %.0f, the shooter took %.0f back (popped %s), heavy can swing %s" % [pa.max_health - pa.health, back, not dummy.alive, can_shoot])
	if pa.health < pa.max_health or back < 150 or can_shoot:
		bad += 1
	if not dummy.alive:
		dummy.spawn(Vector3(-2.4, 0.3, 11), PI, g.time)
	dummy.respawn_at = -1.0
	dummy.health = dummy.max_health
	# a bot keeps shooting an Iron-Hidden Heavy until a few hits come back (a burst counts once), then holds fire
	var bot: Bot = g.bot_by_actor[dummy]
	pa.hide_until = g.time + 30.0
	var tt: float = g.time
	bot._learn_iron(pa, tt)
	var need: int = bot._reflect_need
	var early := false
	for k in range(1, need):
		bot._learn_iron(pa, tt + 0.05 * k)  # same burst: no new lesson
	early = bot._holding_fire(pa, tt + 0.1)
	for k in range(1, need):
		bot._learn_iron(pa, tt + 0.5 * k)
	var learned: bool = bot._holding_fire(pa, tt + 0.5 * need)
	var after: bool = bot._holding_fire(pa, pa.hide_until + 0.1)
	# the next Iron Hide from the same Heavy: it catches on one lesson sooner
	bot._reflect_last = -99.0
	bot._learn_iron(pa, tt + 20.0)
	var need2: int = bot._reflect_need
	print("[gadget] bots vs iron hide: needs %d hits, holding after one burst %s, after %d hits %s, after it ends %s, next time needs %d" % [need, early, need, learned, after, need2])
	if (early and need > 1) or not learned or after or need2 > maxi(1, int(bot.diff().ironLearn)):
		bad += 1
	pa.hide_until = 0
	pa.hide_until = 0
	pa.health = pa.max_health
	pa.abilities = ["dash"]
	# Wrecking Rush: charge a toy 5 m ahead
	pa.abilities = ["rush"]
	pa.rush_ready_at = 0
	pa.teleport(Vector3(-2.4, 0.3, 23))
	pa.yaw = 0
	if not dummy.alive:
		dummy.spawn(Vector3(-2.4, 0.3, 18), PI, g.time)
	dummy.respawn_at = -1.0
	dummy.teleport(Vector3(-2.4, 0.3, 18))
	dummy.health = dummy.max_health
	dummy.spawn_protect_until = 0
	await tree.process_frame
	var rhp: float = dummy.health
	Abilities.try_rush(pa, g.time, adeps)
	var rt0: float = g.time
	var moved0: Vector3 = pa.pos
	while g.time - rt0 < 1.2:
		await tree.process_frame
	print("[gadget] wrecking rush: went %.1f m, dummy lost %.0f" % [pa.pos.distance_to(moved0), rhp - dummy.health])
	if rhp - dummy.health < 20 or pa.pos.distance_to(moved0) < 6:
		bad += 1
	pa.abilities = ["dash"]
	# health infuser heals you
	pa.health = 40
	g.combat.throw_gadget(pa, "healthInfuser", pa.eye_pos(), Vector3(0, 0, -1))
	print("[gadget] health infuser: 40 -> %.0f" % pa.health)
	if pa.health <= 40:
		bad += 1
	# pickaxe (Medium melee weapon): two swings break a hard wall panel
	var Dd: Destruction = g.destruction
	var dug := false
	pa.cls = "heavy"
	for p in Dd.pieces:
		if dug:
			break
		if p.cls != "hard" or p.broken or p.mn.y > 0.5 or (p.mx - p.mn).y < 1.5 or (p.mx - p.mn).x < 0.8 or (p.mx - p.mn).z > 0.6:
			continue
		var wc: Vector3 = (p.mn + p.mx) / 2
		for side in [1.0, -1.0]:
			var stand := Vector3(wc.x, p.mn.y + 0.05, wc.z + 1.4 * side)
			var fl: Dictionary = g.phys.raycast(stand + Vector3(0, 1.0, 0), Vector3.DOWN, 1.3, true)
			if fl.is_empty():
				continue
			pa.teleport(Vector3(stand.x, fl.point.y + 0.05, stand.z))
			pa.yaw = 0.0 if side > 0 else PI
			pa.pitch = 0
			dummy.teleport(Vector3(30, 0.3, 30))
			await tree.process_frame
			var h: Dictionary = g.phys.raycast(pa.eye_pos(), pa.forward(), 3.2)
			if h.is_empty() or Dd.piece_of(h.collider) != p.id:
				continue
			dug = true
			g.combat.melee(pa, Cfg.MELEE.pickaxe)
			var after_one: bool = Dd.is_broken(p.id)
			g.combat.melee(pa, Cfg.MELEE.pickaxe)
			print("[gadget] pickaxe: wall broken after one %s, after two %s" % [after_one, Dd.is_broken(p.id)])
			if after_one or not Dd.is_broken(p.id):
				bad += 1
			break
	if not dug:
		print("[gadget] pickaxe: no wall to swing at")
		bad += 1
	bad += await _wave(g, pa, dummy, shots)
	print("[gadget] %d failures" % bad)
	tree.quit(bad)


## Smoke, foam, sensor, air blaster, bounce burst and rewind, in the open square.
static func _wave(g, pa: Actor, dummy: Actor, shots: String) -> int:
	var tree: SceneTree = g.get_tree()
	var bad := 0
	var wait := func(sec: float) -> void:
		var t0: float = g.time
		while g.time - t0 < sec:
			await tree.process_frame
	var reset := func(at: Vector3) -> void:
		g.combat.clear()
		if not dummy.alive:
			dummy.spawn(at, PI, g.time)
		dummy.respawn_at = -1.0
		dummy.teleport(at)
		dummy.health = dummy.max_health
		dummy.shield = 0
		dummy.spawn_protect_until = 0
		pa.health = pa.max_health
		pa.teleport(Vector3(0, 0.3, 14))
		pa.yaw = 0
		pa.pitch = -0.15
	var aim := Vector3(0, -0.12, -1).normalized()
	var snap := func(name: String) -> void:
		if shots != "":
			g._shot(shots.path_join(name + ".png"))
	# smoke: blocks sight
	await reset.call(Vector3(0, 0.3, 4))
	g.combat.throw_gadget(pa, "smokeBomb", pa.eye_pos(), aim)
	await wait.call(3.0)
	var smoked: bool = g.combat.smoked(pa.eye_pos(), dummy.chest_pos())
	snap.call("smoke")
	print("[gadget] smoke: sight blocked %s" % smoked)
	if not smoked:
		bad += 1
	# foam: a solid lump
	await reset.call(Vector3(0, 0.3, -6))
	g.combat.throw_gadget(pa, "foamCanister", pa.eye_pos(), aim)
	await wait.call(2.6)
	var blobs: Array = g.combat._deployed.filter(func(d): return d.kind == "foam")
	var solid := false
	if not blobs.is_empty():
		var at: Vector3 = blobs[0].pos
		var h: Dictionary = g.phys.raycast(at + Vector3(0, 0.3, 3), Vector3.FORWARD, 4.0, true)
		solid = not h.is_empty() and (h.point as Vector3).distance_to(at) < 1.6
		pa.teleport(Vector3(at.x, 0.3, at.z + 5))
		await wait.call(0.2)
		snap.call("foam")
		g.combat._clear_foam(at, 2.0)
	print("[gadget] foam: blob solid %s, cleared %s" % [solid, g.combat._deployed.filter(func(d): return d.kind == "foam").is_empty()])
	if not solid:
		bad += 1
	# motion sensor: marks the dummy
	await reset.call(Vector3(0, 0.3, 6))
	g.combat.throw_gadget(pa, "motionSensor", pa.eye_pos(), Vector3(0, -0.4, -1).normalized())
	await wait.call(1.0)
	var marked: bool = g.combat._marks.any(func(m): return m.actor == dummy and (m.node as Label3D).visible)
	snap.call("sensor")
	print("[gadget] motion sensor: dummy marked %s" % marked)
	if not marked:
		bad += 1
	# air blaster: a toy 5 m ahead goes flying and is scratched
	await reset.call(Vector3(0, 0.3, 9))
	pa.pitch = 0
	await tree.process_frame
	var hp0: float = dummy.health
	g.combat.throw_gadget(pa, "airBlaster", pa.eye_pos(), (dummy.chest_pos() - pa.eye_pos()).normalized())
	var flung: Vector3 = dummy.vel
	print("[gadget] air blaster: dummy thrown %s, lost %.0f" % [flung.y > 2.0 and flung.z < -5.0, hp0 - dummy.health])
	if flung.y <= 2.0 or flung.z >= -5.0 or hp0 <= dummy.health:
		bad += 1
	# bounce burst: at the dummy's feet, throws it up without hurting it
	await reset.call(Vector3(0, 0.3, 4))
	g.combat.throw_gadget(pa, "bounceBurst", pa.eye_pos(), Vector3(0, -0.2, -1).normalized())
	var up := 0.0
	var t1: float = g.time
	while g.time - t1 < 2.0:
		up = maxf(up, dummy.vel.y)
		await tree.process_frame
	print("[gadget] bounce burst: dummy launched at %.1f m/s up, health %.0f/%.0f" % [up, dummy.health, dummy.max_health])
	if up < 5.0 or dummy.health < dummy.max_health:
		bad += 1
	# rewind: stand, move away, snap back
	await reset.call(Vector3(30, 0.3, 30))
	var was: Array = pa.abilities.duplicate()
	pa.abilities = ["rewind"]
	pa.rewind_ready_at = 0
	pa.trail = []
	await wait.call(3.5)
	var home := pa.pos
	pa.teleport(home + Vector3(0, 0, -8))
	await wait.call(1.0)
	var done: bool = Abilities.try_rewind(pa, g.time, {"combat": g.combat, "phys": g.phys, "audio": g.audio})
	print("[gadget] rewind: used %s, back within %.1f m, again at once %s" % [done, pa.pos.distance_to(home), Abilities.try_rewind(pa, g.time, {"combat": g.combat})])
	if not done or pa.pos.distance_to(home) > 1.0:
		bad += 1
	pa.abilities = was
	return bad
