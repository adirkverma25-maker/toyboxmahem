extends SceneTree

func _initialize():
	var folder := "res://build/skin-bake/"
	for id in load("res://scripts/weapons/cfg.gd").WEAPON_ORDER:
		if OS.get_cmdline_user_args() and id not in OS.get_cmdline_user_args(): continue
		var f: String = id + ".json"
		var groups = JSON.parse_string(FileAccess.get_file_as_string(folder+f))
		var root := Node3D.new()
		root.name="Finish"
		for key in groups:
			var data=groups[key]
			var mesh:=MeshInstance3D.new()
			root.add_child(mesh)
			mesh.owner=root
			mesh.name=key.replace(".","_")
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var surface:=SurfaceTool.new()
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			var i:=0
			for row in data.colors:
				var c=Color(row[1][0],row[1][1],row[1][2]).linear_to_srgb()
				for n in int(row[0]):
					surface.set_color(c)
					surface.add_vertex(Vector3(data.v[i],data.v[i+1],data.v[i+2]))
					i+=3
			for ix in data.f:surface.add_index(int(ix))
			surface.generate_normals()
			mesh.mesh=surface.commit()
			var keys:Array[Transform3D]=[]
			for t in data.frames:
				keys.append(Transform3D(Vector3(t[0],t[1],t[2]),Vector3(t[3],t[4],t[5]),Vector3(t[6],t[7],t[8]),Vector3(t[9],t[10],t[11])))
			if keys:
				mesh.set_meta("poses",keys)
				mesh.transform=keys[0]
		var result:=PackedScene.new()
		var packed := result.pack(root)
		assert(packed == OK)
		var saved := ResourceSaver.save(result,"res://assets/skins/"+f.get_basename()+".scn",ResourceSaver.FLAG_COMPRESS)
		assert(saved == OK)
		root.free()
	quit()
