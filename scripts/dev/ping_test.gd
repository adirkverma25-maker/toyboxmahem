class_name PingTest
## --screen=pingtest [--shots=<dir>]: taps and holds the ping key, gives bot teammates every command and checks
## what they do, then checks assists and the objective score. Prints `[ping] N failures`. Saves nothing.

static var fails := 0


static func ok(cond: bool, what: String) -> void:
	if not cond:
		fails += 1
	print("[ping] %s %s" % ["ok  " if cond else "FAIL", what])


static func _wait(g: Node, secs: float) -> void:
	var t0: float = g.time
	while g.time - t0 < secs:
		await g.get_tree().process_frame


static func _start(g: Node, mode: String) -> void:
	g.start_match("normal", mode)
	while g.match_.phase != "playing":
		await g.get_tree().process_frame
	await _wait(g, 0.5)


static func run(g: Node, shots: String) -> void:
	fails = 0
	await g.get_tree().create_timer(1.0).timeout
	await _start(g, "tdm")
	Engine.time_scale = 1.0
	var me: Actor = g.player.actor
	if not me.alive:
		g._respawn(me)
	var mates: Array = g.bots.filter(func(b): return b.actor.team == me.team)
	var foes: Array = g.bots.filter(func(b): return b.actor.team != me.team)
	ok(mates.size() > 0 and foes.size() > 0, "a team match has %d teammates and %d enemies" % [mates.size(), foes.size()])
	# enemies out of the way, nobody times the match out from under us
	var park := func():
		for b in foes:
			b.hold_still = true
			b.actor.alive = false
			b.actor.respawn_at = -1
			b.actor.despawn()
			b.actor.pos = Vector3(0, -40, 0)
	park.call()
	for b in mates:
		b._idea_at = INF
		if not b.actor.alive:
			g._respawn(b.actor)
	var input: GInput = g.input
	var P: Pings = g.pings

	# --- tap = go there
	input._pressed["Mouse1"] = true
	input._down["Mouse1"] = true
	await g.get_tree().process_frame
	await g.get_tree().process_frame
	input._down.erase("Mouse1")
	await _wait(g, 0.3)
	ok(P.markers.has(me) and P.markers[me].kind == "go", "a tap puts up a go-there marker")
	ok(mates.all(func(b): return b.order.get("kind", "") == "go"), "a tap sends the teammates there")

	# --- hold + tilt left = hold position; the camera doesn't turn meanwhile
	await _wait(g, 0.5)
	var yaw0 := me.yaw
	input._pressed["Mouse1"] = true
	input._down["Mouse1"] = true
	await _wait(g, 0.4)
	ok(P.wheel_open, "holding opens the wheel")
	for i in 12:
		input.mouse_dx = -14.0
		input.mouse_dy = 0.0
		await g.get_tree().process_frame
	ok(P.choice == "hold", "tilting left picks Hold position (got '%s')" % P.choice)
	ok(absf(me.yaw - yaw0) < 0.05, "the camera stays still while the wheel is open")
	if shots != "":
		await RenderingServer.frame_post_draw
		g._shot(shots + "/ping_wheel.png")
	input._down.erase("Mouse1")
	await _wait(g, 0.3)
	ok(not P.wheel_open and not g.player.look_locked, "letting go closes the wheel")
	ok(mates.all(func(b): return b.order.get("kind", "") == "hold"), "letting go gives Hold position, replacing Go there")
	ok(Pings.pick(Vector2(0, -90)) == "follow" and Pings.pick(Vector2(90, 0)) == "rush" and Pings.pick(Vector2(0, 90)) == "stall" and Pings.pick(Vector2(10, 5)) == "", "up follow, right rush, down stall, middle cancels")
	if shots != "":
		await _wait(g, 1.0)
		await RenderingServer.frame_post_draw
		g._shot(shots + "/ping_marker.png")

	# --- hold: they get there, stay there, and it ends after 20 s
	var spot: Vector3 = g.nav.nodes[g.nav.nearest(mates[0].actor.pos, false, 10)].pos
	for b in mates:
		b.give_order("hold", spot, me, g.time)
	await _wait(g, 17.0)
	var near := 0
	for b in mates:
		if b.actor.pos.distance_to(spot) < 8.0:
			near += 1
		print("[ping]      %s is %.1f m from the hold spot" % [b.actor.name, b.actor.pos.distance_to(spot)])
	ok(near * 2 >= mates.size(), "most teammates are holding near the spot (%d/%d)" % [near, mates.size()])
	ok(mates.all(func(b): return b.order.get("kind", "") == "hold"), "still holding at 17 s")
	await _wait(g, 4.0)
	ok(mates.all(func(b): return b.order.get("kind", "") != "hold"), "hold is over after 20 s")

	# --- stick together: closes on you, over after 10 s
	park.call()
	var b0: Bot = mates[0]
	for b in mates:
		if not b.actor.alive:
			g._respawn(b.actor)
		b._idea_at = INF
	var far_id: int = g.nav.random(func(n): return (n.pos as Vector3).distance_to(me.pos) > 12 and (n.pos as Vector3).distance_to(me.pos) < 20 and absf(n.pos.y - me.pos.y) < 0.6)
	if far_id >= 0:
		b0.actor.teleport(g.nav.nodes[far_id].pos)
	var d0 := b0.actor.pos.distance_to(me.pos)
	P.issue(me, "follow", me.pos)
	var best := d0
	for i in 18:
		await _wait(g, 0.5)
		best = minf(best, b0.actor.pos.distance_to(me.pos))
	ok(best < maxf(6.0, d0 - 4.0), "stick together brings a teammate over (%.1f m -> %.1f m)" % [d0, best])
	await _wait(g, 2.0)
	ok(b0.order.get("kind", "") != "follow", "stick together is over after 10 s")

	# --- stall: lasts until 5 s without damage
	park.call()
	if not b0.actor.alive:
		g._respawn(b0.actor)
	b0._idea_at = INF
	await _wait(g, 0.5)
	b0.give_order("stall", b0.actor.pos, me, g.time)
	await _wait(g, 3.5)
	b0.actor.spawn_protect_until = 0
	g.combat.apply_damage(b0.actor, null, 8.0, false, b0.actor.chest_pos(), "block", Vector3.DOWN)
	await _wait(g, 3.5)
	ok(b0.order.get("kind", "") == "stall", "stall keeps going 7 s in, because it was hit at 3.5 s")
	await _wait(g, 2.5)
	ok(b0.order.get("kind", "") != "stall", "stall ends once 5 s pass with no damage")

	# --- bum rush: ignores health and time, ends when popped
	b0.give_order("rush", b0.actor.pos, me, g.time)
	b0.actor.health = 6
	await _wait(g, 13.0)
	park.call()
	ok(b0.order.get("kind", "") == "rush" and b0.state == "rush", "bum rush is still on after 13 s at low health (state %s)" % b0.state)
	b0.actor.spawn_protect_until = 0
	b0.actor.shield = 0
	g.combat.apply_damage(b0.actor, null, 999.0, false, b0.actor.chest_pos(), "block", Vector3.DOWN)
	await _wait(g, 0.3)
	g._respawn(b0.actor)
	ok(b0.order.is_empty(), "bum rush ends when the bot is popped")

	# --- their own ideas, without a ping
	b0.order = {}
	for i in 200:
		b0._idea_at = 0
		b0.actor.last_damage_at = g.time
		b0._own_idea(g.time, 0.15)
		if not b0.order.is_empty():
			break
	ok(b0.order.get("kind", "") == "stall" or b0.cls == "heavy" or b0.actor.melee_held, "a badly hurt bot can decide to stall by itself")

	# --- assists
	var e: Actor = foes[0].actor
	g._respawn(e)
	e.spawn_protect_until = 0
	e.shield = 0
	if not me.alive:
		g._respawn(me)
	if not b0.actor.alive:
		g._respawn(b0.actor)
	var as0 := me.assists
	var k0 := b0.actor.kills
	var mo0 := me.obj_score
	var bo0 := b0.actor.obj_score
	g.combat.apply_damage(e, me, 40.0, false, e.chest_pos(), "plasti9", Vector3.FORWARD)
	g.combat.apply_damage(e, b0.actor, 999.0, false, e.chest_pos(), "plasti9", Vector3.FORWARD)
	await _wait(g, 0.2)
	ok(not e.alive and b0.actor.kills == k0 + 1, "the teammate gets the pop")
	ok(me.assists == as0 + 1 and b0.actor.assists >= 0, "40 damage on a toy a teammate pops is an assist")
	ok(is_equal_approx(me.obj_score - mo0, 50.0) and is_equal_approx(b0.actor.obj_score - bo0, 100.0), "in Team Deathmatch a pop is 100 objective score and an assist 50")
	g._respawn(e)
	e.spawn_protect_until = 0
	e.shield = 0
	as0 = me.assists
	g.combat.apply_damage(e, me, 8.0, false, e.chest_pos(), "plasti9", Vector3.FORWARD)
	g.combat.apply_damage(e, b0.actor, 999.0, false, e.chest_pos(), "plasti9", Vector3.FORWARD)
	await _wait(g, 0.2)
	ok(me.assists == as0, "a scratch (8 damage) is not an assist")
	var packed := Snapshot.pack_actor(me, g.time)
	var copy := Actor.new(me.def, false, g.phys)
	Snapshot.unpack_status_into(packed, copy, g.time)
	ok(copy.assists == me.assists and copy.obj_score == roundf(me.obj_score), "assists and objective score travel in snapshots")
	copy.body.queue_free()
	if shots != "":
		input._down["Tab"] = true
		await _wait(g, 1.0)
		await RenderingServer.frame_post_draw
		g._shot(shots + "/ping_scoreboard.png")
		input._down.erase("Tab")
		g.match_.phase = "ended"
		g.match_.end_reason = "time"
		g.match_.winner_team = me.team
		g.state = "results"
		input.exit_lock()
		g.hud.set_scoreboard(false)
		g.menus.results(g.match_, g.actors, me, {"total": 340, "lines": [["Pops", 120]], "coinsAfter": 4210, "affordable": []})
		g.hud.show_hud(false)
		g.r.set_menu_blur(true)
		await g.get_tree().create_timer(1.2).timeout
		await RenderingServer.frame_post_draw
		g._shot(shots + "/ping_results.png")

	# --- objective score from holding the toy box
	await _start(g, "takeover")
	me = g.player.actor
	for b in g.bots:
		b.hold_still = true
		b.actor.alive = false
		b.actor.respawn_at = -1
		b.actor.despawn()
		b.actor.pos = Vector3(0, -40, 0)
	if not me.alive:
		g._respawn(me)
	ok(me.obj_score == 0 and me.assists == 0, "a new match starts both at zero")
	for i in 120:
		me.teleport(g.match_.hill.pos + Vector3(0, 0.1, 0))
		await g.get_tree().process_frame
	ok(me.obj_score > 3, "standing in the toy box earns objective score (%.0f)" % me.obj_score)

	# --- no teams: a marker only
	await _start(g, "ffa")
	me = g.player.actor
	if not me.alive:
		g._respawn(me)
	await _wait(g, 0.5)
	P.issue(me, "rush", me.pos)
	ok(P.markers.has(me) and g.bots.all(func(b): return b.order.get("kind", "") != "rush" or b.order.leader != me), "in free-for-all a ping is only a marker")
	print("[ping] %d failures" % fails)
	g.get_tree().quit()
