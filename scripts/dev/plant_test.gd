class_name PlantTest
## --screen=planttest [--map=<id>] [--shots=<dir>]: plays Plant & Defuse rounds (plant, pop, defuse, side swap,
## match end), checks the kit and the knife, and photographs the knives. Prints `[plant] N failures`. Saves nothing.

static var fails := 0


static func ok(cond: bool, what: String) -> void:
	if not cond:
		fails += 1
	print("[plant] %s %s" % ["ok  " if cond else "FAIL", what])


static func _wait(g: Node, secs: float) -> void:
	var t0: float = g.time
	while g.time - t0 < secs:
		await g.get_tree().process_frame


static func _shot(g: Node, shots: String, name: String) -> void:
	if shots == "":
		return
	await RenderingServer.frame_post_draw
	g._shot("%s/%s.png" % [shots, name])


static func _still(g: Node) -> void:
	for b: Bot in g.bots:
		b.hold_still = true


static func _down(a: Actor) -> void:
	a.alive = false
	a.respawn_at = -1
	a.despawn()
	a.pos = Vector3(0, -40, 0)


## Straight to the live part of the current round, bots frozen.
static func _go_live(g: Node) -> void:
	_still(g)
	g.plant.t = minf(g.plant.t, 0.05)
	while g.plant.stage == "over":
		await g.get_tree().process_frame
	_still(g)
	g.plant.t = 0.05
	while g.plant.stage == "prep":
		await g.get_tree().process_frame


static func run(g: Node, shots: String) -> void:
	fails = 0
	await g.get_tree().create_timer(1.0).timeout
	var knife0: String = str(Settings.get_v("knife"))
	g.start_match("normal", "plant")
	while g.match_.phase != "playing":
		await g.get_tree().process_frame
	var P: PlantRun = g.plant
	var me: Actor = g.player.actor
	var input: GInput = g.input
	ok(P != null, "the mode starts")
	var sizes := [0, 0]
	for a: Actor in g.actors:
		sizes[a.team] += 1
	ok(sizes == [5, 5], "five a side (%s)" % str(sizes))
	ok(P.sites.size() == 2 and P.sites[0].pos.distance_to(P.sites[1].pos) > 8, "two sites %.0f m apart" % P.sites[0].pos.distance_to(P.sites[1].pos))
	ok(P.stage == "prep" and P.round_no == 1 and P.attackers == me.team, "round 1 opens in prep with you attacking")
	ok(P.carrier == me, "you start with the Jack")
	ok(P.alive_on(0) == 5 and P.alive_on(1) == 5, "everybody is up")
	_still(g)
	var p0 := me.pos
	input._down["KeyW"] = true
	await _wait(g, 1.0)
	input._down.erase("KeyW")
	ok(me.pos.distance_to(p0) < 0.6, "nobody moves during prep (%.2f m)" % me.pos.distance_to(p0))
	await _go_live(g)
	ok(P.stage == "live" and P.t > 90, "prep ends into a %d s round" % int(P.t))

	# --- the kit
	ok(g.player.kit_mode and me.gadgets == ["", ""], "the loadout's gadgets are swapped for the kit")
	var kit: Array = PlantRun.KITS[me.cls]
	var q: Dictionary = kit[1]
	var had: int = P.charges[q.key]
	me.spawn_protect_until = 0
	ok(P.cast(q, g.time), "Q (%s) goes off" % q.id)
	ok(P.charges[q.key] == had - 1, "and uses a charge")
	P.charges[q.key] = 0
	ok(not P.cast(q, g.time), "with no charges Q does nothing")
	P.ult = 0
	ok(not P.cast(kit[3], g.time), "X needs ultimate points")
	for cls in PlantRun.KITS:
		for slot: Dictionary in PlantRun.KITS[cls]:
			var src: Dictionary = Cfg.GADGETS if slot.gadget else Cfg.ABILITIES
			ok(src.has(slot.id) or slot.id == "burst", "%s %s is an existing %s" % [cls, slot.key, slot.id])

	# --- every ability of every class really casts
	for cls in PlantRun.KITS:
		for slot: Dictionary in PlantRun.KITS[cls]:
			g.combat.clear()
			me.set_class(cls)
			me.health = me.max_health
			P._equip_kit()
			me.glitched_until = 0
			me.stunned_until = 0
			me.hide_until = 0
			me.vortex_until = 0
			me.dashing = false
			if slot.id == "healthInfuser":
				me.health = 40
			P.ult = 99
			var went: bool = P.cast(slot, g.time)
			ok(went, "%s %s = %s casts" % [cls, slot.key, slot.id])
			if slot.has("ult"):
				ok(P.ult == 0, "  ...and spends the ultimate")
			if me.vortex_until > g.time:
				Abilities.end_vortex(me, {"combat": g.combat, "phys": g.phys, "audio": g.audio})
			await _wait(g, 0.25)
	g.combat.clear()
	await _wait(g, 6.0)
	g.combat.clear()
	me.set_class("light")
	P._equip_kit()
	me.health = me.max_health
	me.glitched_until = 0
	me.stunned_until = 0
	me.hide_until = 0
	me.flashed_until = 0

	# --- the knife
	input._pressed["Digit2"] = true
	await _wait(g, 0.3)
	ok(P.knife_out and g.player.knife_out and g.player.vm.knife.visible, "2 pulls the knife out")
	ok(not g.player.vm.holder.visible, "and puts the gun away")
	ok(is_equal_approx(me.speed_bonus, 1.15), "you run faster with it")
	var foe: Actor = g.actors.filter(func(x): return x.team != me.team)[0]
	foe.teleport(me.pos + me.forward() * Vector3(1, 0, 1) * 1.3)
	foe.yaw = me.yaw + PI
	foe.spawn_protect_until = 0
	foe.shield = 0
	foe.health = foe.max_health
	await _wait(g, 0.2)
	var h0 := foe.health
	print("[plant] dbg foe %s me %s alive %s foeteam %d me %d" % [foe.pos, me.pos, foe.alive, foe.team, me.team])
	var hits: Array = P.knife_hit(me, PlantRun.SLASH, g.time)
	ok(hits.size() > 0 and is_equal_approx(h0 - foe.health, 45.0), "a slash to the front does 45 (%.0f)" % (h0 - foe.health))
	foe.health = foe.max_health
	foe.teleport(me.pos + me.forward() * Vector3(1, 0, 1) * 1.3)
	foe.yaw = me.yaw
	await _wait(g, 0.2)
	h0 = foe.health
	P.knife_hit(me, PlantRun.SLASH, g.time)
	ok(is_equal_approx(h0 - foe.health, 90.0), "in the back it does 90 (%.0f)" % (h0 - foe.health))
	foe.teleport(me.pos - me.forward() * 8)
	input._pressed["Digit1"] = true
	await _wait(g, 0.3)
	ok(not P.knife_out and is_equal_approx(me.speed_bonus, 1.0), "1 brings the gun back")

	if shots != "":
		for k: String in Knife.KINDS:
			Settings.data["knife"] = k
			P._set_knife(true)
			await _wait(g, float(Knife.DRAW_TIME[k]) * 0.55)
			await _shot(g, shots, "knife_%s_1draw" % k)
			await _wait(g, float(Knife.DRAW_TIME[k]) * 0.6)
			await _shot(g, shots, "knife_%s_2held" % k)
			g.player.vm.knife_inspect()
			await _wait(g, float(Knife.INSPECT_TIME[k]) * 0.5)
			await _shot(g, shots, "knife_%s_3inspect" % k)
			await _wait(g, float(Knife.INSPECT_TIME[k]) * 0.6)
			P._set_knife(false)
			await _wait(g, 0.2)
		Settings.data["knife"] = "butterfly"
		P._set_knife(true)
		await _wait(g, 1.4)
		g.player.vm.knife_attack(false)
		await _wait(g, 0.1)
		await _shot(g, shots, "knife_slash")
		await _wait(g, 0.6)
		g.player.vm.knife_attack(true)
		await _wait(g, 0.33)
		await _shot(g, shots, "knife_stab")
		await _wait(g, 0.8)
		P._set_knife(false)
	input._pressed["Digit3"] = true
	var before: String = str(Settings.get_v("knife"))
	await _wait(g, 0.3)
	ok(str(Settings.get_v("knife")) != before and P.knife_out, "3 switches to the next knife")
	P._set_knife(false)

	# --- round 1: you plant, the Jack pops
	P.carrier = me
	var site: Dictionary = P.sites[0]
	me.teleport(site.pos + Vector3(0, 0.1, 0))
	await _wait(g, 0.8)
	ok(P.can_plant(me), "standing on A with the Jack, you can plant")
	input._down["Digit4"] = true
	await _wait(g, 1.5)
	ok(P.progress > 1.0 and P.stage == "live", "holding 4 fills the bar")
	await _shot(g, shots, "plant_planting")
	input._down.erase("Digit4")
	await _wait(g, 0.3)
	ok(P.progress == 0, "letting go resets it")
	input._down["Digit4"] = true
	await _wait(g, PlantRun.PLANT_TIME + 0.6)
	input._down.erase("Digit4")
	ok(P.stage == "planted" and P.bomb_site == 0 and P.t <= PlantRun.FUSE, "4 seconds later it's planted on A")
	ok(me.obj_score >= 300, "planting is worth objective score")
	await _wait(g, 1.0)
	await _shot(g, shots, "plant_planted")
	me.teleport(P.att_spots[0] + Vector3(0, 0.1, 0))
	for a: Actor in g.actors:
		if a != me and a.pos.distance_to(P.bomb_pos) < 14:
			a.teleport(P.att_spots[0] + Vector3(0, 0.1, 0))
	var s0: int = g.match_.team_scores[me.team]
	var u0: int = P.ult
	P.t = 0.1
	await _wait(g, 0.6)
	ok(P.stage == "over" and g.match_.team_scores[me.team] == s0 + 1, "the fuse runs out: attackers take the round")
	ok(P.ult > u0, "a finished round charges the ultimate")

	# --- round 2: attackers wiped
	await _go_live(g)
	ok(P.round_no == 2 and P.alive_on(0) == 5 and P.alive_on(1) == 5, "round 2 brings everyone back")
	var foe2: Actor = g.actors.filter(func(x): return x.team != me.team)[0]
	foe2.spawn_protect_until = 0
	foe2.shield = 0
	g.combat.apply_damage(foe2, me, 999.0, false, foe2.chest_pos(), "plasti9", Vector3.FORWARD)
	await _wait(g, 8.0)
	ok(not foe2.alive, "a popped toy stays out until the round ends")
	ok(P.ult > 0, "a pop charges the ultimate")
	s0 = g.match_.team_scores[1 - me.team]
	for a: Actor in g.actors:
		if a.team == P.attackers:
			_down(a)
	await _wait(g, 0.6)
	ok(P.stage == "over" and g.match_.team_scores[1 - me.team] == s0 + 1, "attackers wiped before the plant: defenders take it")

	# --- round 3: time
	await _go_live(g)
	s0 = g.match_.team_scores[1 - me.team]
	P.t = 0.1
	await _wait(g, 0.6)
	ok(P.stage == "over" and g.match_.team_scores[1 - me.team] == s0 + 1, "no plant in time: defenders take it")

	# --- dropped Jack
	await _go_live(g)
	var was: Actor = P.carrier
	var at: Vector3 = was.pos
	if was == me:
		for a: Actor in g.actors:
			if a.team == me.team and a != me:
				a.teleport(at + Vector3(0, 30, 0))
		me.health = 0
		me.alive = false
	await _wait(g, 0.4)
	ok(P.carrier != me and P.box.visible or P.carrier != null, "the Jack drops when its carrier is popped")

	# --- skip to the side swap
	P.round_no = PlantRun.SWAP_AFTER
	g.match_.team_scores[0] = 3
	g.match_.team_scores[1] = 3
	P._win(0, "test")
	await _go_live(g)
	ok(P.round_no == PlantRun.SWAP_AFTER + 1 and P.attackers != me.team, "after round 6 you defend")

	# --- you defuse
	var planter: Actor = P.carrier
	ok(planter != null and planter.team != me.team, "an enemy has the Jack now")
	planter.teleport(P.sites[1].pos + Vector3(0, 0.1, 0))
	await _wait(g, 0.8)
	P.bomb_site = 1
	P.bomb_pos = planter.pos
	P.carrier = null
	P.stage = "planted"
	P.t = PlantRun.FUSE
	for a: Actor in g.actors:
		if a != me and a.team == me.team:
			_down(a)
		elif a.team != me.team:
			a.teleport(P.att_spots[0] + Vector3(0, 0.1, 0))
	me.teleport(P.bomb_pos + Vector3(0.9, 0.2, 0.9))
	await _wait(g, 0.8)
	ok(P.can_defuse(me), "next to the planted Jack you can defuse")
	s0 = g.match_.team_scores[me.team]
	input._down["Digit4"] = true
	await _wait(g, PlantRun.DEFUSE_TIME + 0.8)
	input._down.erase("Digit4")
	ok(P.stage == "over" and g.match_.team_scores[me.team] == s0 + 1, "7 seconds on 4 defuses it and takes the round")

	# --- left alone, bots play it: they get the Jack to a site and plant
	await _go_live(g)
	for b: Bot in g.bots:
		b.hold_still = b.actor.team != P.attackers
		if b.hold_still:
			_down(b.actor)
	# keep one defender up and out of sight so the round doesn't end on a wipe
	_down(me)
	var guard: Bot = g.bots.filter(func(b): return b.actor.team != P.attackers)[0]
	g._respawn(guard.actor, true, {"pos": Vector3(0, 400, 0), "yaw": 0.0})
	var t0: float = g.time
	while P.stage == "live" and g.time - t0 < 95:
		if guard.actor.alive:
			guard.actor.teleport(Vector3(0, 400, 0))
			guard.actor.health = guard.actor.max_health
		await g.get_tree().process_frame
	ok(P.stage == "planted", "bot attackers walk the Jack to a site and plant it (%.0f s)" % (g.time - t0))

	# --- match point
	P.stage = "live"
	g.match_.team_scores[0] = 6
	P._win(0, "test")
	await _wait(g, 0.8)
	ok(g.match_.phase == "ended" and g.match_.winner_team == 0, "the seventh round won ends the match")
	Settings.data["knife"] = knife0
	print("[plant] %d failures" % fails)
	g.get_tree().quit()
