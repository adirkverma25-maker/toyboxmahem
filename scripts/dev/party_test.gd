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
			g.combat.explode(shell[2], Vector3.UP, {"cfg": shell[1], "color": "#ff3b4e", "shooter": me, "power": 1.0}, null)
			for i in 5:
				await run_for.call([0.03, 0.10, 0.12, 0.2, 0.25][i])
				await snap.call("%s_%d" % [shell[0], i])
			await run_for.call(2.0)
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
		for gid in ["juiceBox", "jellyJar", "jacks", "jackBox", "musicBox", "marbleBomb"]:
			if only.contains(":") and not only.contains(gid): continue  # --only=gadgets:musicBox,marbleBomb
			g.vm.set_item("gadget:" + gid)
			me.gadgets = [gid, ""]
			me.gadget_slot = 0
			me.gadget_ready_at = 0
			me.hand = 1
			await run_for.call(0.3)
			await snap.call("held_" + gid)
			me.hand = 0
			me.pitch = -0.35
			g.combat.throw_gadget(me, gid, me.eye_pos(), Vector3(0, -0.5 if gid != "marbleBomb" else -0.2, -1).normalized())
			await run_for.call(0.75 if gid == "marbleBomb" else 1.1)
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
	# --- juice box
	await fresh.call(Vector3(30, 0.3, 30))
	me.health = 40
	g.combat.throw_gadget(me, "juiceBox", me.eye_pos(), Vector3.FORWARD)
	ok.call(is_equal_approx(me.health, 75.0) and me.speed_mult(g.time) > me.speed_bonus * 1.2, "juice box: 40 -> %.0f, speed x%.2f" % [me.health, me.speed_mult(g.time)])
	me.buffs.turbo = 0.0
	# --- puddles
	for gid in ["jellyJar", "jacks"]:
		await fresh.call(spot + Vector3(0, 0, -5))
		g.combat.throw_gadget(me, gid, me.eye_pos(), Vector3(0, -0.35, -1).normalized())
		await wait.call(1.6, spot + Vector3(0, 0, -5))
		ok.call(foe.health < foe.max_health and foe.speed_mult(g.time) < 0.62 * foe.speed_bonus, "%s: %.0f lost, speed x%.2f" % [gid, foe.max_health - foe.health, foe.speed_mult(g.time)])
		var full: float = me.health
		me.teleport(spot + Vector3(0, 0, -5))
		await wait.call(0.6)
		ok.call(me.health >= full and me.slowed_until < g.time, "%s leaves its owner alone" % gid)
		g.combat.clear()
	# --- jack in the box
	await fresh.call(spot + Vector3(0, 0, -14))
	g.combat.throw_gadget(me, "jackBox", me.eye_pos(), Vector3(0, -0.2, -1).normalized())
	await wait.call(1.8, spot + Vector3(0, 0, -14))
	var box = null
	for p in g.combat._projectiles:
		if p.active and p.stuck: box = p.pos
	ok.call(box != null, "jack-in-the-box is set")
	if box != null:
		me.teleport(spot + Vector3(0, 0, 8))
		foe.teleport(Vector3(box.x + 0.8, 0.1, box.z))
		var high := 0.0
		var t0: float = g.time
		while g.time - t0 < 1.2:
			high = maxf(high, foe.pos.y)
			await tree.process_frame
		ok.call(foe.max_health - foe.health > 40 and high > 2.5, "it springs: %.0f damage, %.1f m up" % [foe.max_health - foe.health, high])
	g.combat.clear()
	# --- music box
	await fresh.call(Vector3(30, 0.3, 30))
	me.health = 50
	me.last_damage_at = g.time + 100.0
	g.combat.throw_gadget(me, "musicBox", me.eye_pos(), Vector3.FORWARD)
	await wait.call(3.1)
	ok.call(me.health > 68 and me.health < 82, "music box: 50 -> %.0f in 3 s" % me.health)
	g.combat.clear()
	me.last_damage_at = -10.0
	# --- marble bomb
	await fresh.call(spot + Vector3(0, 0, -7))
	g.combat.throw_gadget(me, "marbleBomb", me.eye_pos(), Vector3(0, -0.12, -1).normalized())
	var most := 0
	var t1: float = g.time
	while g.time - t1 < 3.4:
		foe.teleport(spot + Vector3(0, 0, -7))
		most = maxi(most, g.combat._projectiles.filter(func(p): return p.active and p.visual == "marble").size())
		await tree.process_frame
	ok.call(most == 6 and foe.max_health - foe.health > 40, "marble bomb: %d marbles, %.0f damage" % [most, foe.max_health - foe.health])
	# --- fireworks
	var fw: Dictionary = Cfg.WEAPONS.fireworks
	var ws := WeaponState.new("fireworks", "")
	ok.call(ws.mag == 7 and Cfg.WEAPONS.crayonCannon.magSize == 9, "7 in the bag, crayon cannon holds 9")
	ok.call(fw.explosion.radius > Cfg.WEAPONS.mortar.explosion.radius and fw.explosion.radius > Cfg.WEAPONS.crayonCannon.explosion.radius, "widest blast of the three")
	for row in [[0.0, 92.0], [1.5, -1.0], [3.0, -1.0], [4.5, -1.0], [5.95, 3.0]]:
		await fresh.call(spot + Vector3(0, 0, -10))
		foe.max_health = 200.0
		foe.health = 200.0
		await tree.process_frame
		var shell := {"cfg": fw, "color": "#ff3b4e", "shooter": me, "power": 1.0}
		g.combat.explode(foe.chest_pos() + Vector3(row[0] + (0.4 if row[0] > 0 else 0.0), -0.25, 0), Vector3.UP, shell, null)
		var lost: float = 200.0 - foe.health
		ok.call((row[1] < 0 and lost > 3 and lost < 92) or absf(lost - row[1]) < 1.5, "blast at %.1f m: %.1f damage" % [row[0], lost])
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
	var hit: Dictionary = g.phys.raycast(me.eye_pos(), Vector3.DOWN, 5.0)
	var near: Vector3 = hit.point + Vector3.UP * 0.6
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
