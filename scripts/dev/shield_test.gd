class_name ShieldTest
## --screen=shieldtest [--shots=<dir>]: the Riot Shield (blocks from the front only, wears down, breaks, refills,
## blasts get round it), the Slipstream's moving bonus, the Toy Knife, throwing knives and the Slugger's slug in flight.
## Prints `[shield] N failures`. Saves nothing.

static var fails := 0


static func ok(cond: bool, what: String) -> void:
	if not cond:
		fails += 1
	print("[shield] %s %s" % ["ok  " if cond else "FAIL", what])


static func _wait(g: Node, secs: float) -> void:
	var t0: float = g.time
	while g.time - t0 < secs:
		await g.get_tree().process_frame


static func _fresh(a: Actor) -> void:
	a.health = a.max_health
	a.shield = 0
	a.spawn_protect_until = 0


static func run(g: Node, shots: String) -> void:
	fails = 0
	await g.get_tree().create_timer(1.0).timeout
	g.start_match("normal", "training")
	while g.match_.phase != "playing":
		await g.get_tree().process_frame
	var me: Actor = g.player.actor
	var dummy: Actor = null
	for o: Actor in g.actors:
		if o != me:
			dummy = o
	for b: Bot in g.bots:
		b.hold_still = true
	g._respawn(me)
	me.set_class("medium")
	me.teleport(Vector3(0, 0.3, 10))
	me.yaw = 0
	me.pitch = 0
	for i in 80:
		dummy.teleport(Vector3(0, 0.3, 6))
		dummy.spawn_protect_until = 0
		await g.get_tree().process_frame
	# --- the Riot Shield
	me.melee_held = true
	me.melee_id = "riotShield"
	me.hand = 0
	g.player._apply_hand()
	ok(me.melee_def().id == "riotShield", "a Medium can hold the Riot Shield")
	var aim: String = Binds.kb["aim"][0]
	g.input._down[aim] = true
	await _wait(g, 0.4)
	ok(me.blocking, "holding aim raises it")
	ok(me.speed_mult(g.time) < 0.9 and me.speed_mult(g.time) > 0.8, "you move a little slower with it up")
	_fresh(me)
	var to_me := (me.pos - dummy.pos).normalized()
	var front: Vector3 = me.pos + me.forward() * 0.4
	g.combat.apply_damage(me, dummy, 40.0, false, front, "atm", to_me)
	ok(is_equal_approx(me.health, me.max_health), "a shot from the front is blocked")
	ok(me.block_left(g.time) < 470, "and wears the shield down (%.0f left)" % me.block_left(g.time))
	var foe_hp: float = dummy.health
	g.combat.apply_damage(me, dummy, 40.0, false, front, "atm", to_me)
	ok(dummy.health < foe_hp, "and half the shot bounces back at the shooter (%.0f)" % (foe_hp - dummy.health))
	g.combat.apply_damage(me, dummy, 40.0, false, me.chest_pos(), "atm", -to_me)
	ok(me.health < me.max_health, "a shot in the back still hurts")
	_fresh(me)
	g.combat.apply_damage(me, dummy, 40.0, false, front, "fragGrenade", to_me)
	ok(me.health < me.max_health, "a grenade blast gets round it")
	_fresh(me)
	for i in 12:
		g.combat.apply_damage(me, dummy, 45.0, false, front, "atm", to_me)
	ok(not me.blocking and g.time < me.block_broken_until, "500 damage breaks it")
	await _wait(g, 0.3)
	ok(not me.blocking, "it stays down while broken, even holding aim")
	if shots != "":
		await RenderingServer.frame_post_draw
		g._shot(shots + "/shield_broken.png")
	await _wait(g, float(Cfg.MELEE.riotShield.block.broken) + 0.3)
	ok(me.blocking, "it comes back up after %.0f s" % float(Cfg.MELEE.riotShield.block.broken))
	await _wait(g, 3.5)
	ok(me.block_left(g.time) > 450, "and refills (%.0f)" % me.block_left(g.time))
	if shots != "":
		await RenderingServer.frame_post_draw
		g._shot(shots + "/shield_up.png")
	g.input._down.erase(aim)
	await _wait(g, 0.3)
	ok(not me.blocking, "letting go lowers it")
	if shots != "":
		await RenderingServer.frame_post_draw
		g._shot(shots + "/shield_down.png")
	var ready := me.melee_ready_at
	g.input._pressed[Binds.kb["fire"][0]] = true
	await _wait(g, 0.1)
	ok(me.melee_ready_at > ready, "fire bashes with it")
	_fresh(dummy)
	for i in 40:
		dummy.teleport(me.pos + Vector3(me.forward().x, 0, me.forward().z).normalized() * 1.6)
		await g.get_tree().process_frame
	var h0 := dummy.health
	g.combat.melee(me)
	ok(is_equal_approx(h0 - dummy.health, 45.0), "a bash does 45 (%.0f)" % (h0 - dummy.health))
	me.melee_held = false
	g.player._apply_hand()
	me.blocking = false
	# --- Slipstream: 40% more while airborne
	for i in 40:
		dummy.teleport(Vector3(0, 0.3, 6))
		await g.get_tree().process_frame
	me.pitch = 0
	var ws := WeaponState.new("slipstream")
	var dmg_at := func(grounded: bool) -> float:
		_fresh(dummy)
		me.grounded = grounded
		var eye := me.eye_pos()
		var d := (dummy.chest_pos() - eye).normalized()
		var before := dummy.health
		g.combat.fire(me, ws, eye, d, eye, 0.0, "full")
		me.grounded = true
		return before - dummy.health
	var flat: float = dmg_at.call(true)
	var air: float = dmg_at.call(false)
	ok(flat > 0 and is_equal_approx(air, flat * 1.4), "Slipstream: %.0f on the ground, %.1f in the air" % [flat, air])
	# --- throwing knives and the slug: real projectiles that land
	for id in ["throwingKnives", "slugger"]:
		_fresh(dummy)
		var ks := WeaponState.new(id)
		var eye := me.eye_pos()
		var d := (dummy.chest_pos() + Vector3(0, 0.15, 0) - eye).normalized()
		g.combat.fire(me, ks, eye, d, eye, 0.0, "full")
		if shots != "":
			await _wait(g, 0.03)
			await RenderingServer.frame_post_draw
			g._shot(shots + "/flight_%s.png" % id)
		await _wait(g, 0.6)
		var lost := dummy.max_health - dummy.health
		var want: float = float(Cfg.WEAPONS[id].damage)
		ok(lost >= want * 0.99 and lost <= want * Cfg.WEAPONS[id].headMult + 1, "%s hits for %.0f at %.0f m" % [id, lost, me.pos.distance_to(dummy.pos)])
	# --- the Toy Knife (Light melee): timed slashes, charge a stab (front 80, back 150 at full charge)
	me.set_class("light")
	me.melee_held = true
	me.melee_id = "knife"
	me.hand = 0
	ok(me.melee_def().id == "knife", "a Light can hold the Toy Knife")
	var kdeps := {"combat": g.combat, "phys": g.phys, "audio": g.audio}
	var put := func(face_away: bool):
		_fresh(dummy)
		me.melee_ready_at = 0.0
		me.teleport(Vector3(0, 0.3, 10))
		me.yaw = 0
		me.pitch = 0
		dummy.teleport(me.pos + me.forward() * Vector3(1, 0, 1) * 1.4)
		dummy.yaw = me.yaw if face_away else me.yaw + PI
		dummy.spawn_protect_until = 0
		await g.get_tree().process_frame
	await put.call(false)
	h0 = dummy.health
	ok(Abilities.try_melee(me, g.time, kdeps) and is_equal_approx(h0 - dummy.health, 30.0), "a knife slash does 30 (%.0f)" % (h0 - dummy.health))
	h0 = dummy.health
	ok(not Abilities.try_melee(me, g.time + 0.199, kdeps) and dummy.health == h0, "knife still on cooldown at 199 ms")
	ok(Abilities.try_melee(me, g.time + 0.2, kdeps) and is_equal_approx(h0 - dummy.health, 30.0), "knife hits again at 200 ms")
	await put.call(false)
	h0 = dummy.health
	Abilities.try_stab(me, g.time, 1.0, kdeps)
	ok(is_equal_approx(h0 - dummy.health, 150.0), "a full stab to the front does 150 (%.0f)" % (h0 - dummy.health))
	await put.call(true)
	h0 = dummy.health
	Abilities.try_stab(me, g.time, 1.0, kdeps)
	ok(is_equal_approx(h0 - dummy.health, 150.0), "and in the back it is the same 150 (%.0f)" % (h0 - dummy.health))
	# --- Roaster: a short stream that sets them burning, and the right click jab
	me.set_class("heavy")
	me.melee_held = false
	me.give_weapon("roaster", 0)
	me.hand = 0
	var rs: WeaponState = me.weapon()
	var kfwd := me.forward() * Vector3(1, 0, 1)
	_fresh(dummy)
	dummy.teleport(me.pos + kfwd.normalized() * 4.0)
	await g.get_tree().process_frame
	var heye := me.eye_pos()
	var hdir := (dummy.chest_pos() - heye).normalized()
	h0 = dummy.health
	g.combat.fire(me, rs, heye, hdir, heye, 0.0, "full")
	ok(h0 - dummy.health > 3.0, "Roaster hits at 4 m (%.1f)" % (h0 - dummy.health))
	ok(dummy.burning_until > g.time, "and sets them burning")
	_fresh(dummy)
	dummy.teleport(me.pos + kfwd.normalized() * 14.0)
	await g.get_tree().process_frame
	h0 = dummy.health
	hdir = (dummy.chest_pos() - heye).normalized()
	g.combat.fire(me, rs, heye, hdir, heye, 0.0, "full")
	ok(is_equal_approx(h0, dummy.health), "but not at 14 m")
	_fresh(dummy)
	dummy.teleport(me.pos + kfwd.normalized() * 1.5)
	dummy.burning_until = 0.0
	g.combat._burns.clear()
	me.melee_ready_at = 0.0
	await g.get_tree().process_frame
	h0 = dummy.health
	ok(Abilities.try_jab(me, g.time, rs.cfg.jab, kdeps) and is_equal_approx(h0 - dummy.health, 40.0), "right click jabs for 40 (%.0f)" % (h0 - dummy.health))
	# --- Twin Tacks (id dualBlades) lunge: grab + stun
	me.set_class("heavy")
	me.melee_held = false
	var nfwd := (me.forward() * Vector3(1, 0, 1)).normalized()
	me.melee_held = true
	me.melee_id = "dualBlades"
	ok(me.melee_def().id == "dualBlades", "a Heavy can hold the Twin Tacks")
	_fresh(dummy)
	dummy.teleport(me.pos + nfwd * 5.0)
	me.lunge_ready_at = 0.0
	me.melee_ready_at = 0.0
	await g.get_tree().process_frame
	h0 = dummy.health
	var lok := Abilities.try_lunge(me, g.time, kdeps)
	ok(lok and is_equal_approx(h0 - dummy.health, 20.0), "the lunge grabs for 20 (%.0f)" % (h0 - dummy.health))
	ok(dummy.stunned_until > g.time + 0.8 and dummy.glitched_until > g.time + 0.8, "and stuns + glitches them for a second")
	ok(not Abilities.try_lunge(me, g.time, kdeps), "then it needs its cooldown")
	# --- Yo-Yo Slinger: hits going out and again coming home
	me.set_class("light")
	me.melee_held = false
	me.give_weapon("yoyo", 0)
	me.hand = 0
	var yo: WeaponState = me.weapon()
	_fresh(dummy)
	dummy.teleport(me.pos + nfwd * 6.0)
	await g.get_tree().process_frame
	var yeye := me.eye_pos()
	var ydir := (dummy.chest_pos() - yeye).normalized()
	g.combat._burns.clear()  # the Roaster check leaves a burn ticking
	h0 = dummy.health
	g.combat.fire(me, yo, yeye, ydir, yeye, 0.0, "full")
	for i in 240:
		await g.get_tree().process_frame
		if not g.combat._projectiles.any(func(q): return q.active and q.visual == "yoyo"):
			break
	ok(is_equal_approx(h0 - dummy.health, 110.0), "the yo-yo hits out and back (%.0f)" % (h0 - dummy.health))
	ok(not g.combat._projectiles.any(func(q): return q.active and q.visual == "yoyo"), "and comes home")
	# --- Clockwork: each crank winds in 10
	var cw := WeaponState.new("clockwork")
	cw.mag = 0
	ok(cw.start_reload(), "Clockwork starts a crank")
	for i in 30:
		cw.update(1.0 / 60.0, 0.0)
	ok(is_equal_approx(cw.mag, 10.0) and not cw.reloading, "one crank is 10 rounds (%.0f)" % cw.mag)
	cw.start_reload()
	cw.start_reload()
	for i in 60:
		cw.update(1.0 / 60.0, 0.0)
	ok(is_equal_approx(cw.mag, 30.0), "a press while cranking queues the next (%.0f)" % cw.mag)
	cw.auto_crank = true
	cw.start_reload()
	for i in 120:
		cw.update(1.0 / 60.0, 0.0)
	ok(is_equal_approx(cw.mag, 60.0), "bots crank to full (%.0f)" % cw.mag)
	var far: float = g.combat._falloff(Cfg.WEAPONS.slugger, 40.0)
	ok(is_equal_approx(far, 0.3), "the slug only does 30%% past 35 m")
	print("[shield] %d failures" % fails)
	g.get_tree().quit()
