class_name SceneCost
## Dev: what each map asks of the renderer.  -- --map=crossroads --screen=cost --quality=low
static func run(g) -> void:
	var tree: SceneTree = g.get_tree()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--quality="):
			Settings.set_v("quality", a.trim_prefix("--quality="))
			g.r.set_quality(a.trim_prefix("--quality="))
	RenderingServer.render_loop_enabled = false
	g.start_match("normal", "ffa")
	await tree.create_timer(6.0).timeout
	RenderingServer.render_loop_enabled = true
	for i in 4: await tree.process_frame
	var rs := RenderingServer
	var line := func(tag: String) -> void:
		print("[cost] %-12s main %5d draws %5.2f M prims | shadow %5d draws %5.2f M prims | tex %d MB buf %d MB" % [tag,
			rs.viewport_get_render_info(g.get_viewport().get_viewport_rid(), rs.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, rs.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
			rs.viewport_get_render_info(g.get_viewport().get_viewport_rid(), rs.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, rs.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1e6,
			rs.viewport_get_render_info(g.get_viewport().get_viewport_rid(), rs.VIEWPORT_RENDER_INFO_TYPE_SHADOW, rs.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
			rs.viewport_get_render_info(g.get_viewport().get_viewport_rid(), rs.VIEWPORT_RENDER_INFO_TYPE_SHADOW, rs.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1e6,
			rs.get_rendering_info(rs.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576, rs.get_rendering_info(rs.RENDERING_INFO_BUFFER_MEM_USED) / 1048576])
	line.call(g.map.id)
	# what is most of it: hide one kind at a time, biggest first
	var by := {}
	for n in g.find_children("*", "GeometryInstance3D", true, false):
		if not (n as Node3D).is_visible_in_tree(): continue
		var tris := 0
		var mesh: Mesh = null
		var count := 1
		if n is MeshInstance3D: mesh = n.mesh
		elif n is MultiMeshInstance3D and n.multimesh:
			mesh = n.multimesh.mesh
			count = n.multimesh.visible_instance_count if n.multimesh.visible_instance_count >= 0 else n.multimesh.instance_count
		if mesh == null: continue
		for s in mesh.get_surface_count():
			var idx: int = mesh.surface_get_array_index_len(s) if mesh is ArrayMesh else 0
			tris += (idx if idx > 0 else (mesh.surface_get_array_len(s) if mesh is ArrayMesh else mesh.get_faces().size())) / 3
		var p: Node = n
		var path := []
		while p and p != g:
			path.push_front(String(p.name).split("@")[1] if String(p.name).begins_with("@") else String(p.name))
			p = p.get_parent()
		var k: String = "/".join(path.slice(0, 3)) + (" x%d" % count if count > 1 else "") + " " + n.get_class()
		var e: Array = by.get(k, [0, 0])
		by[k] = [e[0] + tris * count, e[1] + 1]
	var ks := by.keys()
	ks.sort_custom(func(a, b): return by[a][0] > by[b][0])
	for k in ks.slice(0, 14): print("[cost]    %8.0f k tris in %4d nodes  %s" % [by[k][0] / 1000.0, by[k][1], k])
	tree.quit()
