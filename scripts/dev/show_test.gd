class_name ShowTest
## --screen=showtest --map=<id> --shots=<dir>: photographs every weather and every mid-game event, and prints
## what the events broke and hurt. Saves nothing.


static func run(g: Node, shots: String) -> void:
	await g.get_tree().create_timer(1.0).timeout
	g.start_match("normal", "ffa")
	while g.match_.phase != "playing":
		await g.get_tree().process_frame
	for b in g.bots:
		b.hold_still = true
	var cam := Camera3D.new()
	cam.fov = 70
	cam.far = 400
	g.r.world.add_child(cam)
	var mid: Vector3 = g.arena.bounds.get_center()
	var high: float = minf(14.0, g.arena.bounds.end.y - 4.0)
	cam.look_at_from_position(Vector3(mid.x + 17, high, mid.z + 21), Vector3(mid.x, 1.0, mid.z), Vector3.UP)
	cam.make_current()
	g.hud.show_hud(false)
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	for kind in (Weather.TYPES if only == "" else []):
		g.weather.apply(kind)
		await _wait(g, 4.0)
		await RenderingServer.frame_post_draw
		g._shot(shots + "/%s_%s.png" % [g.map.id, kind])
	g.weather.apply("sunny")
	if only == "day":  # dawn, noon, dusk and midnight
		for h in [6.2, 12.0, 18.6, 0.0]:
			g.weather._fixed_hour = h
			await _wait(g, 2.0)
			await RenderingServer.frame_post_draw
			g._shot(shots + "/%s_hour_%02d.png" % [g.map.id, int(h)])
		g.get_tree().quit()
		return
	for id in (ArenaEvents.IDS if only == "" else [only]):
		var before: int = g.destruction.pieces.filter(func(p): return p.broken).size()
		g.arena_events.forced = id
		g.arena_events._next_at = INF
		var msg: Dictionary = g.arena_events._plan()
		g.arena_events.start(msg)
		var at := Vector3(msg.x, msg.y, msg.z)
		var from := at + Vector3(12, minf(9.0, g.arena.bounds.end.y - at.y - 2.0), 15)
		var room: AABB = g.arena.bounds.grow(-1.5)
		from.x = clampf(from.x, room.position.x, room.end.x)
		from.z = clampf(from.z, room.position.z, room.end.z)
		cam.look_at_from_position(from, at + Vector3.UP * 2.0, Vector3.UP)
		var info: Dictionary = ArenaEvents.INFO[id]
		var mid_t: float = info.warn + (2.0 if id in ["crane", "lowgrav", "blackout"] else (5.0 if id == "marbles" else 4.0))
		await _wait(g, mid_t)
		await RenderingServer.frame_post_draw
		g._shot(shots + "/%s_event_%s.png" % [g.map.id, id])
		if id == "blackout":
			var env: Environment = g.r.env.environment
			print("[showtest] dark: ambient %.2f, sun %.2f, exposure %.2f, lit lamps %s" % [env.ambient_light_energy, g.r.sun.light_energy, env.tonemap_exposure, str(g.r.point_lights.map(func(l): return snappedf(l.light_energy, 0.01)))])
		if id == "supply":
			# walk a toy onto the crate
			await _wait(g, 5.0)
			var crate = g.arena_events.supply_at()
			print("[showtest] crate waiting: %s" % str(crate))
			if crate != null:
				var a: Actor = g.player.actor
				if not a.alive:
					g._respawn(a)
				a.teleport(crate + Vector3(0.6, 0.1, 0))
				await _wait(g, 0.5)
				print("[showtest] supply taken: %s (shield %.0f, gone %s)" % [str(a.buffs.power > g.time), a.shield, str(g.arena_events.supply_at() == null)])
		while g.arena_events._running.size() and id != "supply":
			await g.get_tree().process_frame
		var broke: int = g.destruction.pieces.filter(func(p): return p.broken).size() - before
		print("[showtest] %s done: broke %d pieces, gravity %.2f, popped %d" % [id, broke, Actor.gravity_scale, g.actors.map(func(a): return a.deaths).reduce(func(x, y): return x + y, 0)])
	g.get_tree().quit()


static func _wait(g: Node, secs: float) -> void:
	var t: float = g.time
	while g.time - t < secs:
		await g.get_tree().process_frame
