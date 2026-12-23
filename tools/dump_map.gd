extends Node
## Writes every collider and breakable piece of each map to <out>/<map>.txt, to compare two versions of an arena.
## Run: Godot --headless --path . res://tools/dump_map.tscn -- --out=<dir>


func _ready() -> void:
	var out := "user://"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	for id in Maps.MAP_ORDER:
		var phys := Phys.new()
		add_child(phys)
		var world := Node3D.new()
		add_child(world)
		var d := Destruction.new(phys)
		world.add_child(d)
		phys.set_meta("destruction", d)
		Maps.get_map(id).build.call(world, phys)
		d.build()
		var solid := PackedStringArray()
		for mat in phys._bodies:
			for cs in (phys._bodies[mat] as Node).get_children():
				if cs is CollisionShape3D:
					var sh: Shape3D = cs.shape
					var size := ""
					if sh is BoxShape3D:
						size = str(sh.size.snapped(Vector3.ONE * 0.001))
					elif sh is CylinderShape3D:
						size = "%.3f/%.3f" % [sh.radius, sh.height]
					elif sh is ConvexPolygonShape3D:
						size = str(hash(sh.points))
					elif sh is ConcavePolygonShape3D:
						size = str(hash(sh.get_faces()))
					var t: Transform3D = cs.transform
					solid.append("%s %s %s %s %s" % [mat, sh.get_class(), size, t.origin.snapped(Vector3.ONE * 0.001), t.basis.get_euler().snapped(Vector3.ONE * 0.001)])
		solid.sort()
		var pieces := PackedStringArray()
		for p in d.pieces:
			pieces.append("%d %s %s %s %s %s %s" % [p.id, p.cls, p.group, p.mn.snapped(Vector3.ONE * 0.001), p.mx.snapped(Vector3.ONE * 0.001), p.rests, p.supports])
		var f := FileAccess.open(out + "/" + id + ".txt", FileAccess.WRITE)
		f.store_string("\n".join(solid) + "\n== pieces\n" + "\n".join(pieces) + "\n")
		f.close()
		print("[dump] %s: %d colliders, %d pieces" % [id, solid.size(), pieces.size()])
		world.queue_free()
		phys.queue_free()
		await get_tree().process_frame
	get_tree().quit()
