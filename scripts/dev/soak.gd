class_name Soak
## Dev: plays like a very busy person, to shake out crashes.
##   -- --map=crossroads --screen=soak [--seconds=300]
## Fires every gun, throws every gadget, changes class, dies, leaves the match and starts another.

static func run(g, secs: float) -> void:
	var tree: SceneTree = g.get_tree()
	var t0 := Time.get_ticks_msec()
	if DisplayServer.get_name() != "headless":
		Settings.set_v("quality", "low")
		g.r.set_quality("low")
		g.r.get_viewport().scaling_3d_scale = 0.5
	var rounds := 0
	var frames := 0
	var most := 0
	var said := 0
	while Time.get_ticks_msec() - t0 < secs * 1000:
		rounds += 1
		g.start_match("normal", ["ffa", "tdm"][rounds % 2])
		while g.match_.phase != "playing": await tree.process_frame
		var end: float = g.time + 40.0
		var next := 0.0
		var i := 0
		while g.time < end and g.state == "playing" and g.player:
			var me: Actor = g.player.actor
			frames += 1
			if frames % 100 == 0: print("[soak] f%d %.0f s, gadget %s" % [frames, (Time.get_ticks_msec() - t0) / 1000.0, me.gadget])
			if me.alive:
				me.yaw += 0.05
				me.pitch = sin(g.time) * 0.3
				var ws: WeaponState = me.weapon()
				if ws and frames % 4 == 0:
					g.combat.fire(me, ws, me.eye_pos(), me.forward(), me.eye_pos(), 0.0)
				if g.time > next:
					next = g.time + 0.7
					i += 1
					var cls: String = ["light", "medium", "heavy"][i % 3]
					var guns: Array = Cfg.CLASSES[cls].guns
					me.set_class(cls)
					me.give_weapon(guns[randi() % guns.size()], 0)
					g.vm.set_weapon(me.weapon().cfg.id, false)
					var gs: Array = Cfg.GADGETS.keys()
					g.combat.throw_gadget(me, gs[randi() % gs.size()], me.eye_pos(), me.forward())
				if frames % 500 == 0:
					g.combat.apply_damage(me, null, 999.0, false, me.chest_pos(), "", Vector3.UP)
			var ab := int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS))
			if ab > most:
				most = ab
				if ab > said + 40:
					said = ab
					print("[soak] %d moving bodies at %.1f s" % [ab, g.time])
			await tree.process_frame
		print("[soak] bodies %d pairs %d islands %d" % [Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS), Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS), Performance.get_monitor(Performance.PHYSICS_3D_ISLAND_COUNT)])
		print("[soak] round %d, %d frames, nodes %d, orphans %d, objects %d, static %d MB, video %d MB" % [rounds, frames, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576])
		g.quit_to_menu()
		for k in 20: await tree.process_frame
	var kinds := {}
	for id in Node.get_orphan_node_ids():
		var n: Node = instance_from_id(id)
		if n == null: continue
		var top := n
		while top.get_parent(): top = top.get_parent()
		var sc: Script = n.get_script()
		var k := "%s %s %s" % [n.get_class(), sc.resource_path.get_file() if sc else "", String(n.name).rstrip("0123456789@") if not String(n.name).begins_with("@") else ""] + " kids:%d" % n.get_child_count()
		kinds[k] = kinds.get(k, 0) + 1
	var ks := kinds.keys()
	ks.sort_custom(func(a, b): return kinds[a] > kinds[b])
	for id in Node.get_orphan_node_ids():
		var n: Node = instance_from_id(id)
		if n and n.get_parent() == null:
			var d := []
			for c in n.get_children().slice(0, 4):
				d.append("%s/%s" % [c.name, (c as MeshInstance3D).mesh.get_class() if c is MeshInstance3D and c.mesh else c.get_class()])
			var sc: Script = n.get_script()
			print("[root] %s %s total %d meta %s: %s %s" % [n.get_class(), sc.resource_path.get_file() if sc else "", n.find_children("*", "", true, false).size(), n.get_meta_list(), n.name, d])
	for k in ks.slice(0, 40): print("[orphan] %4d  %s" % [kinds[k], k])
	print("[soak] done")
	tree.quit()
