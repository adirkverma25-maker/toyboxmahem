class_name PartyTest
## Dev: the 3.4 gadgets and Fireworks, against a live training match.  -- --map=toycity --screen=partytest

## -- --screen=partyshots --shots=<dir>: what they look like in the hand, thrown and on the floor.
static func photos(g, dir: String) -> void:
	var tree: SceneTree = g.get_tree()
	RenderingServer.render_loop_enabled = false  # drawn only for the photos
	await tree.create_timer(1.0).timeout
	g.start_match("normal", "training")
	while g.match_.phase != "playing":
		await tree.process_frame
	var me: Actor = g.player.actor
	for d in g.actors:
		if d != me: d.teleport(Vector3(30, 0.3, 30))
	var snap := func(name_: String) -> void:
		RenderingServer.render_loop_enabled = true
		for i in 3: await tree.process_frame
		g._shot(dir.path_join(name_ + ".png"))
		RenderingServer.render_loop_enabled = false
	var run_for := func(secs: float) -> void:
		var t0: float = g.time
		while g.time - t0 < secs: await tree.process_frame
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="): only = arg.trim_prefix("--only=")
	me.teleport(Vector3(0, 0.05, 14))
	me.yaw = 0
	me.pitch = 0
	await run_for.call(1.5)
	if only == "burst":
		for shell in [["firework", Cfg.WEAPONS.fireworks, Vector3(0, 4.5, 2)], ["frag", Cfg.GADGETS.fragGrenade, Vector3(0, 0.1, 4)]]:
			g.combat.explode(shell[2], Vector3.UP, {"cfg": shell[1], "color": "#ff3b4e", "shooter": me, "power": 1.0, "life": 0.0}, null)
			for i in 5:
				await run_for.call([0.03, 0.10, 0.12, 0.2, 0.25][i])
				await snap.call("%s_%d" % [shell[0], i])
			await run_for.call(2.0)
		tree.quit()
		return
	if only == "arms":
		for w in [["medium", "pike"], ["heavy", "gumballer"], ["light", "fireworks"]]:
			me.set_class(w[0])
			me.give_weapon(w[1], 0)
			me.melee_held = false
			g.vm.set_weapon(w[1], true)
			me.pitch = -0.02
			await run_for.call(1.2)
			await snap.call("arm_" + w[1])
		me.set_class("medium")
		me.melee_id = "foxLamp"
		me.melee_held = true
		me.hand = 0
		g.vm.hold_melee("foxLamp", true)
		await run_for.call(0.8)
		await snap.call("arm_foxLamp")
		g.combat.throw_gadget(me, "foxFires", me.eye_pos(), me.forward())
		await run_for.call(0.35)
		await snap.call("arm_foxFires")
		await run_for.call(1.5)
		g.combat.throw_gadget(me, "foxBeam", me.eye_pos(), me.forward())
		await run_for.call(0.03)
		await snap.call("arm_foxBeam")
		tree.quit()
		return
	if only == "wear":
		var row: Array = g.actors.filter(func(a): return a != me)
		for i in mini(4, row.size()):
			row[i].teleport(Vector3(-17.4 + i * 0.95, 0.05, 10.6))
			row[i].yaw = PI
			row[i].health = row[i].max_health * [1.0, 0.65, 0.35, 0.08][i]
			row[i].last_damage_at = g.time + 100.0
		for i in 14:
			me.pos = Vector3(-17.0 + (i % 2) * 0.05, 0, 13.4 - i * 0.9)
			me.vel = Vector3(0, 0, -4)
			me.last_footstep_side = i % 2
			g._leave_print(me, false)
			if i < 7:
				me.pos = Vector3(-14.4, 0, 13.4 - i * 0.8)
				g._leave_print(me, true)
		me.teleport(Vector3(-15.8, 0.05, 14))
		me.pitch = -0.22
		await run_for.call(0.3)
		await snap.call("wear")
		tree.quit()
		return
	if not only.begins_with("gadgets"):
		me.set_class("medium")
		me.give_weapon("fireworks", 0)
		g.vm.set_weapon("fireworks", false)
		await run_for.call(0.8)
		var ws: WeaponState = me.weapon()
		await snap.call("fw_idle")
		var key: String = Binds.kb["fire"][0]
		g.input._pressed[key] = true
		g.input._down[key] = true
		await tree.process_frame
		g.input._down.erase(key)
		await run_for.call(0.02)
		await snap.call("fw_throw")
		await run_for.call(0.2)
		await snap.call("fw_dip")
		var waited: float = g.time
		me.pitch = 0.1
		while g.time - waited < 2.0 and g.combat._projectiles.any(func(p): return p.active and p.visual == "firework"): await tree.process_frame
		await snap.call("fw_burst")
		ws.mag = 3
		await run_for.call(0.7)
		await snap.call("fw_three_left")
		ws.mag = 0
		ws.start_reload()
		for k in 5:
			ws.reload_t = float(ws.cfg.reloadTime) * [0.18, 0.34, 0.52, 0.72, 0.9][k]
			await snap.call("fw_reload%d" % k)
	if only != "fireworks" and only != "burst":
		for gid in ["stinkBomb", "sonarBall", "vanishBomb", "bugZapper", "pocketZip", "floatCube"]:
			if only.contains(":") and not only.contains(gid): continue  # --only=gadgets:bugZapper,floatCube
			g.vm.set_item("gadget:" + gid)
			me.gadgets = [gid, ""]
			me.gadget_slot = 0
			me.gadget_ready_at = 0
			me.hand = 1
			await run_for.call(0.3)
			await snap.call("held_" + gid)
			me.hand = 0
			me.pitch = -0.1
			g.combat.throw_gadget(me, gid, me.eye_pos(), Vector3(0, -0.12 if gid == "pocketZip" else -0.3, -1).normalized())
			await run_for.call(0.35 if gid == "sonarBall" else 1.6)
			await snap.call("out_" + gid)
			g.combat.clear()
			me.pitch = 0
	tree.quit()

static func run(g) -> void:
	var tree: SceneTree = g.get_tree()
	await tree.create_timer(1.0).timeout
	g.start_match("normal", "training")
	while g.match_.phase != "playing":
		await tree.process_frame
	var me: Actor = g.player.actor
	var dummies: Array = g.actors.filter(func(a): return a != me)
	var foe: Actor = dummies[0]
	for d in dummies: d.teleport(Vector3(30, 0.3, 30))
	var bad := [0]
	var ok := func(c: bool, text: String) -> void:
		print("[party] %s %s" % ["ok  " if c else "FAIL", text])
		if not c: bad[0] += 1
	# a flat open stretch of street
	var spot := Vector3(0, 0.05, 14)
	var wait := func(secs: float, hold := Vector3.INF) -> void:
		var t0: float = g.time
		while g.time - t0 < secs:
			me.health = maxf(me.health, 1.0)
			if hold != Vector3.INF: foe.teleport(hold)
			await tree.process_frame
	var fresh := func(at: Vector3) -> void:
		if not foe.alive: foe.spawn(at, 0, g.time)
		foe.respawn_at = -1.0
		foe.teleport(at)
		foe.health = foe.max_health
		foe.shield = 0
		foe.spawn_protect_until = 0
		foe.slowed_until = 0
		me.teleport(spot)
		me.yaw = 0
		me.pitch = 0
	# --- counts
	for c in Cfg.CLASS_ORDER:
		ok.call(Cfg.CLASSES[c].gadgets.size() == 10, "%s carries 10 gadgets" % c)
	# --- stink bomb
	await fresh.call(spot + Vector3(0, 0, -6))
	g.combat.throw_gadget(me, "stinkBomb", me.eye_pos(), Vector3(0, -0.3, -1).normalized())
	await wait.call(2.6, spot + Vector3(0, 0, -6))
	ok.call(foe.max_health - foe.health > 25, "stink bomb: %.0f damage in 2.6 s" % (foe.max_health - foe.health))
	var full: float = me.health
	me.teleport(spot + Vector3(0, 0, -6))
	await wait.call(0.8)
	ok.call(me.health >= full, "it leaves its owner alone")
	g.combat.clear()
	# --- sonar ball: seen through a cloak
	await fresh.call(spot + Vector3(0, 0, -9))
	foe.vanish(g.time, 9.0)
	g.combat.throw_gadget(me, "sonarBall", me.eye_pos(), Vector3(0, -0.3, -1).normalized())
	await wait.call(1.2, spot + Vector3(0, 0, -9))
	var seen_: bool = g.combat._marks.any(func(m): return m.actor == foe and m.until > g.time)
	ok.call(seen_ and not foe.cloaked, "sonar ball marks the enemy (%s) and breaks a cloak (%s, revealed %.1f s ago)" % [seen_, not foe.cloaked, g.time - foe.reveal_at])
	g.combat.clear()
	# --- vanish bomb
	await fresh.call(Vector3(30, 0.3, 30))
	var ready: float = me.cloak_ready_at
	g.combat.throw_gadget(me, "vanishBomb", me.eye_pos(), Vector3.DOWN)
	await wait.call(0.6)
	ok.call(me.cloaked and not foe.cloaked, "vanish bomb hides its owner, not the enemy")
	me.reveal_at = g.time
	await wait.call(0.1)
	ok.call(not me.cloaked and me.cloak_ready_at == ready, "attacking ends it and the Cloak ability's recharge is untouched")
	g.combat.throw_gadget(me, "vanishBomb", me.eye_pos(), Vector3.DOWN)
	await wait.call(4.5)
	var still := me.cloaked
	await wait.call(1.3)
	ok.call(still and not me.cloaked, "it lasts 5 seconds")
	# --- bug zapper: a frag thrown at it never lands
	for zap in [false, true]:
		await fresh.call(spot + Vector3(0, 0, -12))
		if zap: g.combat.throw_gadget(me, "bugZapper", me.eye_pos(), Vector3.FORWARD)
		await wait.call(0.3)
		me.health = me.max_health
		var bangs := [0]
		var hear := func(_e: Dictionary) -> void: bangs[0] += 1
		g.events.on("explosion", hear)
		for i in 3:
			g.combat.throw_gadget(foe, "fragGrenade", foe.eye_pos(), Vector3(0, 0.16, 1).normalized())
			await wait.call(0.5)
		await wait.call(1.2)
		ok.call(bangs[0] == (0 if zap else 3), "%s: %d of 3 frags went off" % ["bug zapper" if zap else "no zapper", bangs[0]])
	g.combat.clear()
	# --- pocket zipline
	await fresh.call(Vector3(30, 0.3, 30))
	var before: int = g.traversal.zips.size()
	me.gadgets = ["pocketZip", ""]
	me.gadget_slot = 0
	me.gadget_ready_at = 0
	me.pitch = -1.4
	var deps := {"combat": g.combat, "phys": g.phys, "audio": g.audio}
	ok.call(not Abilities.try_gadget(me, g.time, deps) and me.gadget_ready_at == 0, "aimed at your feet it is not spent")
	me.pitch = -0.1
	var went := Abilities.try_gadget(me, g.time, deps)
	ok.call(went and g.traversal.zips.size() == before + 1, "zipline up")
	if went:
		var hit: Array = g.traversal.nearest_zip(me.eye_pos(), Vector3.FORWARD)
		ok.call(hit[0] == before, "it is in reach from where you stand")
		g.traversal.attach(me, before, hit[1], Vector3.FORWARD, g.time)
		await wait.call(0.8)
		var gone: float = me.pos.distance_to(spot)
		ok.call(gone > 3, "it carries you: %.1f m in 0.8 s" % gone)
		var rider := me.zip != null
		g.combat.clear()
		ok.call(me.zip == null and not g.traversal.zips[before].on, "taken down, it lets its rider go (riding: %s)" % rider)
	# --- gravity cube
	await fresh.call(spot + Vector3(0, 0, -6))
	g.combat.throw_gadget(me, "floatCube", me.eye_pos(), Vector3(0, -0.3, -1).normalized())
	var high := 0.0
	var t1: float = g.time
	while g.time - t1 < 6.5:
		foe.pos.x = spot.x
		foe.pos.z = spot.z - 6
		foe.sync()
		high = maxf(high, foe.pos.y)
		await tree.process_frame
	ok.call(high > 4.5 and high < 7.5, "gravity cube: the dummy floats to %.1f m" % high)
	t1 = g.time
	while g.time - t1 < 4.0:
		foe.pos.x = spot.x
		foe.pos.z = spot.z - 6
		foe.sync()
		await tree.process_frame
	ok.call(foe.pos.y < 1.2 and g.combat._floats.is_empty(), "and comes down when it ends (%.1f m)" % foe.pos.y)
	# --- a match in progress, packed for someone joining
	await fresh.call(Vector3(30, 0.3, 30))
	me.pitch = -0.1
	for gid in ["bugZapper", "pocketZip", "stinkBomb", "floatCube", "sonarBall"]:
		g.combat.throw_gadget(me, gid, me.eye_pos(), Vector3(0, -0.12, -1).normalized())
	await wait.call(1.2)
	var rows: Array = JSON.parse_string(JSON.stringify(g.combat.pack_deployments(g.actors)))
	g.combat.clear()
	g.combat.restore_deployments(rows, g.actors)
	var kinds: Array = g.combat._deployed.map(func(d): return d.kind)
	ok.call(kinds.has("zapper") and kinds.has("zip") and g.combat._fires.size() == 1 and g.combat._floats.size() == 1 and g.combat._sonars.size() == 1, "someone joining sees all of it: %s" % str(rows.map(func(r): return r[0])))
	g.combat.clear()
	# --- 3.6: twelve a class
	for c in Cfg.CLASS_ORDER:
		var n: int = Cfg.CLASSES[c].guns.size() + Cfg.CLASSES[c].melees.size()
		ok.call(n == 12, "%s carries %d weapons" % [c, n])
	# --- Pike
	for far in [6.0, 11.0]:
		await fresh.call(Vector3(spot.x, 0.05, me.pos.z - far) if far < 20 else spot + Vector3(0, 0, -far))
		var bolt := {"n": 0, "dmg": 0.0}
		foe.health = foe.max_health
		me.set_class("medium")
		me.give_weapon("pike", 0)
		var at_ := foe.pos
		var t2: float = g.time
		var shots := 0
		var ws_: WeaponState = me.weapon()
		while g.time - t2 < 2.0:
			if ws_.pull_trigger(g.time, shots == 0, true, false) >= 1: shots += 1
			ws_.update(1.0 / 60.0, g.time)
			foe.pos = at_
			await tree.process_frame
		var to: Vector3 = (foe.chest_pos() + Vector3(0, 5.0 * 0.5 * pow(far / 150.0, 2), 0) - me.eye_pos()).normalized()
		foe.health = foe.max_health
		foe.spawn_protect_until = 0
		g.combat.fire(me, ws_, me.eye_pos(), to, me.eye_pos(), 0.0)
		for q in 40:
			foe.pos = at_
			await tree.process_frame
		ok.call(absf(foe.max_health - foe.health - 45.0) < 0.6, "pike at %.0f m: %.0f damage, %d shots in 2 s" % [far, foe.max_health - foe.health, shots])
		ok.call(shots in [6, 7], "a steady 3 a second")
	# --- Gumballer: comes off the first thing it meets, even a toy
	await fresh.call(spot + Vector3(0, 0, -5))
	me.set_class("heavy")
	me.give_weapon("gumballer", 0)
	var booms := [0, 0.0]
	var ear := func(_e: Dictionary) -> void:
		booms[0] += 1
		booms[1] = g.time
	g.events.on("explosion", ear)
	var shot_at: float = g.time
	g.combat.fire(me, me.weapon(), me.eye_pos(), Vector3(0, -0.5, -1).normalized(), me.eye_pos(), 0.0)
	await wait.call(0.12)
	ok.call(booms[0] == 0, "a gumball that hits the floor does not go off")
	await wait.call(3.0)
	ok.call(booms[0] == 1, "it goes off on the next touch or its fuse, %.2f s after the shot" % (float(booms[1]) - shot_at))
	await fresh.call(spot + Vector3(0, 0, -4))
	booms[0] = 0
	g.combat.fire(me, me.weapon(), me.eye_pos(), (foe.chest_pos() - me.eye_pos()).normalized(), me.eye_pos(), 0.0)
	await wait.call(0.2, spot + Vector3(0, 0, -4))
	ok.call(booms[0] == 0 and foe.max_health - foe.health > 5 and foe.max_health - foe.health < 30, "straight at a toy it thumps (%.0f) and bounces off" % (foe.max_health - foe.health))
	g.combat.clear()
	ok.call(Cfg.WEAPONS.gumballer.explosion.edgeDamage == 97 and Cfg.WEAPONS.gumballer.explosion.maxDamage == 97, "a gumball does its full 97 to the edge")
	# --- the held-aim moves
	var hd := {"combat": g.combat, "phys": g.phys, "audio": g.audio}
	me.set_class("light")
	me.melee_id = "sword"
	me.melee_held = true
	await fresh.call(spot + Vector3(0, 0, -5))
	me.lunge_ready_at = 0
	var from_at := me.pos
	ok.call(Abilities.try_heavy(me, g.time, hd), "the sword lunges")
	ok.call(absf(foe.max_health - foe.health - 90.0) < 0.6, "a lunge does %.0f" % (foe.max_health - foe.health))
	ok.call(not Abilities.try_heavy(me, g.time, hd), "and then recharges")
	await wait.call(0.5)
	ok.call(me.pos.distance_to(from_at) > 3.0, "it carried you %.1f m" % me.pos.distance_to(from_at))
	me.set_class("heavy")
	me.melee_id = "pickaxe"
	me.melee_held = true
	await fresh.call(spot + Vector3(0, 0, -2.5))
	me.lunge_ready_at = 0
	Abilities.try_heavy(me, g.time, hd)
	ok.call(absf(foe.max_health - foe.health - 160.0) < 0.6, "a smash does %.0f" % (foe.max_health - foe.health))
	if g.destruction:
		# a real wall, struck from 2 m off
		var broke := -1
		for q in g.destruction.pieces.duplicate():
			var size: Vector3 = q.mx - q.mn
			if q.cls != "hard" or q.broken or size.y < 1.5 or size.x > 0.6 or q.mn.y > 0.5: continue
			var mid: Vector3 = (q.mn + q.mx) / 2
			me.teleport(Vector3(q.mx.x + 2.0, q.mn.y + 0.05, mid.z))
			me.yaw = PI / 2
			me.pitch = 0
			me.lunge_ready_at = 0
			var were: int = g.destruction.pieces.filter(func(z): return z.broken).size()
			Abilities.try_heavy(me, g.time, hd)
			broke = g.destruction.pieces.filter(func(z): return z.broken).size() - were
			if broke > 0: break
		ok.call(broke > 0, "one smash takes out %d wall pieces" % broke)
	# --- Fox Lamp
	me.set_class("medium")
	me.melee_id = "foxLamp"
	me.melee_held = true
	var fd := {"combat": g.combat, "phys": g.phys, "audio": g.audio}
	await fresh.call(spot + Vector3(0, 0, -2))
	me.melee_ready_at = 0
	Abilities.try_melee(me, g.time, fd)
	var first: float = foe.max_health - foe.health
	await wait.call(0.9, spot + Vector3(0, 0, -2))
	ok.call(absf(first - 26) < 0.6 and absf(foe.max_health - foe.health - 38) < 0.6, "fox lamp: %.0f on the hit, %.0f once the flame goes off" % [first, foe.max_health - foe.health])
	await fresh.call(spot + Vector3(5, 0, -10))
	me.azure_ready_at = 0
	Abilities.try_fox(me, g.time, "azure", fd)
	await wait.call(2.4, spot + Vector3(5, 0, -10))
	ok.call(foe.max_health - foe.health > 30, "foxfires find a toy off to the side: %.0f damage" % (foe.max_health - foe.health))
	ok.call(not Abilities.try_fox(me, g.time, "azure", fd), "and then recharge")
	await fresh.call(spot + Vector3(0, 0, -8))
	me.pitch = -0.02
	Abilities.try_fox(me, g.time, "beam", fd)
	await wait.call(0.8, spot + Vector3(0, 0, -8))
	ok.call(absf(foe.max_health - foe.health - 87) < 1, "firestorm beam at 8 m: %.0f" % (foe.max_health - foe.health))
	await fresh.call(spot + Vector3(0, 0, -7))
	me.storm_ready_at = 0
	var start_: Vector3 = me.pos
	Abilities.try_fox(me, g.time, "dash", fd)
	await wait.call(0.5)
	ok.call(me.pos.distance_to(start_) > 4.0, "a tap dashes %.1f m" % me.pos.distance_to(start_))
	me.melee_held = false
	g.combat.clear()
	# --- fireworks
	var fw: Dictionary = Cfg.WEAPONS.fireworks
	var ws := WeaponState.new("fireworks", "")
	ok.call(ws.mag == 7 and Cfg.WEAPONS.crayonCannon.magSize == 9, "7 in the bag, crayon cannon holds 9")
	ok.call(fw.explosion.radius > Cfg.WEAPONS.mortar.explosion.radius and fw.explosion.radius > Cfg.WEAPONS.crayonCannon.explosion.radius, "widest blast of the three")
	for row in [[0.0, 92.0], [1.5, -1.0], [3.0, -1.0], [4.5, -1.0], [5.95, 65.3]]:
		await fresh.call(spot + Vector3(0, 0, -10))
		foe.max_health = 200.0
		foe.health = 200.0
		await tree.process_frame
		var shell := {"cfg": fw, "color": "#ff3b4e", "shooter": me, "power": 1.0}
		g.combat.explode(foe.chest_pos() + Vector3(row[0] + (0.4 if row[0] > 0 else 0.0), -0.25, 0), Vector3.UP, shell, null)
		var lost: float = 200.0 - foe.health
		ok.call((row[1] < 0 and lost > 64 and lost < 92) or absf(lost - row[1]) < 1.5, "blast at %.1f m: %.1f damage" % [row[0], lost])
	await fresh.call(Vector3(30, 0.3, 30))
	# range: thrown along the street at head height, it bursts on its own by 24 m
	var burst := [Vector3.INF]
	var seen := func(e: Dictionary) -> void: burst[0] = e.pos
	g.events.on("explosion", seen)
	var from := me.eye_pos() + Vector3.UP * 30.0
	g.combat.fire(me, ws, from, Vector3(0, 0.1, -1).normalized(), from, 0.0)
	await wait.call(2.0)
	ok.call(absf(from.distance_to(burst[0]) - 24.0) < 1.6, "it bursts by itself after %.1f m" % from.distance_to(burst[0]))
	# point blank at a wall: it glances off and only goes off once it has flown 3 m
	burst[0] = Vector3.INF
	var floor_: Dictionary = g.phys.raycast(me.eye_pos(), Vector3.DOWN, 5.0)
	var near: Vector3 = floor_.point + Vector3.UP * 0.6
	var born: float = g.time
	var flown := [0.0]
	g.combat.fire(me, ws, near, Vector3(0.2, -1, 0).normalized(), near, 0.0)
	while burst[0] == Vector3.INF and g.time - born < 4.0:
		for p in g.combat._projectiles:
			if p.active and p.visual == "firework": flown[0] = p.traveled
		await tree.process_frame
	ok.call(burst[0] != Vector3.INF and flown[0] >= 2.6, "thrown at the floor it flies %.1f m before it goes off" % flown[0])
	print("[party] %d failures" % bad[0])
	tree.quit(bad[0])
