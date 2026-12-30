class_name FwPerf
## Dev: what a firework costs.  -- --map=crossroads --screen=fwperf  (headless = script time; with a window = frame time)

static func run(g) -> void:
	var tree: SceneTree = g.get_tree()
	await tree.create_timer(1.0).timeout
	g.start_match("normal", "training")
	while g.match_.phase != "playing": await tree.process_frame
	var me: Actor = g.player.actor
	me.set_class("medium")
	me.give_weapon("fireworks", 0)
	g.vm.set_weapon("fireworks", false)
	me.teleport(Vector3(0, 0.3, 14)); me.yaw = 0; me.pitch = 0.12
	for a in g.actors:
		if a != me: a.teleport(Vector3(30, 0.3, 30))
	for i in 60: await tree.process_frame
	var win := DisplayServer.get_name() != "headless"
	var vp: RID = g.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var measure := func(label: String, n: int) -> void:
		var t0 := Time.get_ticks_usec()
		var gpu := 0.0; var pr := 0.0; var worst := 0
		var last := t0
		for i in n:
			await tree.process_frame
			var t := Time.get_ticks_usec()
			worst = maxi(worst, t - last); last = t
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
			pr += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		print("[fwperf] %-22s frame %7.2f ms  worst %7.2f  gpu %7.2f  script %6.2f  draws %d" % [label, (last - t0) / 1000.0 / n, worst / 1000.0, gpu / n, pr / n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	var n := 14 if win else 60
	await measure.call("idle", n)
	var at: Vector3 = me.eye_pos() + Vector3(0, 1.5, -11)
	var fx = g.fx
	for k in ["real", "real", "stars only", "flip only", "blast only", "particles only", "light only", "scorch only"]:
		var t0 := Time.get_ticks_usec()
		match k:
			"real": g.combat.explode(at, Vector3.UP, {"cfg": Cfg.WEAPONS.fireworks, "color": "#ff3b4e", "shooter": me, "power": 1.0, "life": 0.0}, null)
			"stars only": fx.star_burst(at, 6.0, "#ff3b4e", "#4cc9f0", false)
			"flip only": fx.firework(at, 6.0, "#ff3b4e", "#4cc9f0")
			"blast only": fx.blast(at, 2.5)
			"particles only":
				for i in 34: fx.glow.emit(at, Vector3(U.rand(-1, 1), U.rand(-1, 1), U.rand(-1, 1)).normalized() * 16.0, Color.RED, 0.3, 1.4, {"gravity": 4, "drag": 3.0})
				for i in 70: fx.glow.emit(at, Vector3(U.rand(-1, 1), U.rand(-1, 1), U.rand(-1, 1)).normalized() * 8.0, Color.RED, 0.3, 0.9, {"gravity": 10, "drag": 2.0})
			"light only": fx.flash_light(at, "#ff3b4e", 90, 2.0, 13.0)
			"scorch only": fx.impacts.add(at, Vector3.UP, 2.7, "#1b1b1b", 20, 0.8)
		print("[fwperf] call %s: %.2f ms" % [k, (Time.get_ticks_usec() - t0) / 1000.0])
		await measure.call(k, n)
		await tree.create_timer(2.2).timeout
	for k in 3:
		var t1 := Time.get_ticks_usec(); g.destruction.blast_hits(at, 6.0, 20.0)
		var t2 := Time.get_ticks_usec(); g.fx.impacts.add(at, Vector3.UP, 1.0, "#111111", 1.0)
		var t3 := Time.get_ticks_usec(); g.audio.explosion(at); g.audio.firework(at)
		var t4 := Time.get_ticks_usec(); g.combat.events.emit("explosion", {"pos": at, "radius": 6.0})
		print("[fwperf] blast_hits %.2f bricks %.2f audio %.2f event %.2f" % [(t2-t1)/1000.0, (t3-t2)/1000.0, (t4-t3)/1000.0, (Time.get_ticks_usec()-t4)/1000.0])
	for f in 6:
		var ws: WeaponState = me.weapon()
		var t0 := Time.get_ticks_usec()
		g.combat.fire(me, ws, me.eye_pos(), me.look_dir() if me.has_method("look_dir") else Vector3(0, 0.12, -1).normalized(), me.eye_pos(), 0.0)
		print("[fwperf] throw call %.2f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
		await measure.call("thrown %d" % f, 8 if win else 48)
	tree.quit()
