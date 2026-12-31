class_name Bench
## Dev: times the game on a real machine and says what costs what. Runs when a file called bench.txt lies next to the
## program (first line: seconds per reading), writes bench_result.txt there and quits.

static func wanted() -> String:
	var p := OS.get_executable_path().get_base_dir().path_join("bench.txt")
	return p if not OS.has_feature("editor") and FileAccess.file_exists(p) else ""


static func run(g, path: String) -> void:
	var tree: SceneTree = g.get_tree()
	var secs := maxf(0.4, float(FileAccess.get_file_as_string(path)))
	DirAccess.remove_absolute(path)
	var out := FileAccess.open(path.get_base_dir().path_join("bench_result.txt"), FileAccess.WRITE)
	var say := func(t: String) -> void:
		print(t)
		out.store_line(t)
		out.flush()
	Engine.set_meta("dev_noinput", true)
	var rs := RenderingServer
	say.call("%s  %s  window %s  v%s" % [rs.get_video_adapter_name(), OS.get_processor_name(), DisplayServer.window_get_size(), ProjectSettings.get_setting("application/config/version")])
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var vp: RID = g.get_viewport().get_viewport_rid()
	var vm: RID = g.r.vm_viewport.get_viewport_rid()
	rs.viewport_set_measure_render_time(vp, true)
	rs.viewport_set_measure_render_time(vm, true)
	var old_q: String = g.r.quality
	var read := func(label: String) -> void:
		for i in 12: await tree.process_frame
		var t0 := Time.get_ticks_usec()
		var last := t0
		var n := 0
		var worst := 0
		var sum := [0.0, 0.0, 0.0, 0.0]
		while Time.get_ticks_usec() - t0 < secs * 1e6:
			await tree.process_frame
			var now := Time.get_ticks_usec()
			worst = maxi(worst, now - last)
			last = now
			n += 1
			sum[0] += rs.viewport_get_measured_render_time_gpu(vp)
			sum[1] += rs.viewport_get_measured_render_time_gpu(vm)
			sum[2] += rs.viewport_get_measured_render_time_cpu(vp) + rs.get_frame_setup_time_cpu()
			sum[3] += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			if g.player:
				g.player.actor.yaw += 0.01
				g.player.actor.health = g.player.actor.max_health
		say.call("  %-22s %6.1f fps  frame %5.1f ms  worst %5.1f | gpu %5.1f  held gun %4.1f | draw cpu %4.1f  scripts %4.1f" % [label, n * 1e6 / (last - t0), (last - t0) / 1000.0 / n, worst / 1000.0, sum[0] / n, sum[1] / n, sum[2] / n, sum[3] / n])
	for look in [["low", "snowy"], ["low", "sunny"], ["medium", "sunny"], ["medium", "snowy"]]:
		g.r.set_quality(look[0])
		g.start_match("normal", "ffa")
		g.weather.apply(look[1])
		while g.match_.phase != "playing": await tree.process_frame
		await tree.create_timer(2.5).timeout
		say.call("%s, %s, %s: %d draws, %d k triangles" % [g.map.id, look[0], look[1], rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
		await read.call("as it is")
		g.weather.visible = false
		await read.call("no weather")
		g.weather.visible = true
		g.hud.visible = false
		await read.call("no hud")
		g.hud.visible = true
		g.r.vm_layer.visible = false
		g.r.vm_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		await read.call("no held gun")
		g.r.vm_layer.visible = true
		g.r.vm_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		g.fx.visible = false
		await read.call("no effects")
		g.fx.visible = true
		(g.arena.root as Node3D).visible = false
		g.destruction.visible = false
		await read.call("no map")
		(g.arena.root as Node3D).visible = true
		g.destruction.visible = true
		var hid := []
		for l in g.find_children("*", "OmniLight3D", true, false):
			if l.visible:
				l.visible = false
				hid.append(l)
		await read.call("no lamps (%d)" % hid.size())
		for l in hid:
			if is_instance_valid(l): l.visible = true
		var keep: float = g.get_viewport().scaling_3d_scale
		g.get_viewport().scaling_3d_scale = 0.5
		await read.call("half resolution")
		g.get_viewport().scaling_3d_scale = keep
		if g.r.sun and g.r.sun.shadow_enabled:
			g.r.sun.shadow_enabled = false
			await read.call("no sun shadow")
			g.r.sun.shadow_enabled = true
		g.fx.star_burst(g.player.actor.eye_pos() + Vector3(0, 1.5, 0) + g.player.actor.forward() * 8.0, 6.0, "#ff3b4e", "#4cc9f0", false)
		await read.call("firework 8 m away")
		g.quit_to_menu()
		for i in 10: await tree.process_frame
	g.r.set_quality(old_q)
	say.call("done")
	out.close()
	tree.quit()
