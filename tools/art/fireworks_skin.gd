extends SceneTree
## Bakes assets/skins/fireworks.scn (the Grand Finale finish): two rings of gold stars that wheel round the rocket.
## godot --headless --path . --script res://tools/art/fireworks_skin.gd
func star(st: SurfaceTool, xf: Transform3D, r: float, col: Color) -> void:
	var tips := []
	for i in 10:
		var a := TAU * i / 10.0 + PI / 2
		tips.append(Vector3(cos(a), sin(a), 0) * (r if i % 2 == 0 else r * 0.45))
	for side in [1.0, -1.0]:
		var top := Vector3(0, 0, r * 0.35 * side)
		for i in 10:
			var p: Array = [top, tips[i], tips[(i + 1) % 10]]
			if side > 0: p = [top, tips[(i + 1) % 10], tips[i]]
			var n: Vector3 = -(p[1] - p[0]).cross(p[2] - p[0]).normalized()
			for v in p:
				st.set_color(col)
				st.set_normal((xf.basis * n).normalized())
				st.add_vertex(xf * (v as Vector3))

func _init() -> void:
	var root := Node3D.new()
	root.name = "fireworks"
	var tilt := Basis.from_euler(Vector3(-0.35, 0, -0.12))
	var at := Vector3(0, 0.05, -0.05)
	for ring in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 5:
			var a := TAU * i / 5.0
			var r := 0.068 - ring * 0.012
			var b := Basis(Vector3.UP, a)
			star(st, Transform3D(b, b * Vector3(0, 0, r)), 0.015 if ring == 0 else 0.010, Color("#f2c14e") if i % 2 == 0 or ring == 1 else Color("#f72585"))
		var mi := MeshInstance3D.new()
		mi.name = "Stars%d" % ring
		mi.mesh = st.commit()
		var poses := []
		for f in 49:
			var t := f / 48.0
			var spin := Basis(Vector3.UP, TAU * t * (1 if ring == 0 else -2))
			poses.append(Transform3D(tilt * spin, at + tilt * Vector3(0, (0.055 if ring == 0 else -0.012) + 0.012 * sin(t * TAU), 0)))
		mi.transform = poses[0]
		mi.set_meta("poses", poses)
		root.add_child(mi)
		mi.owner = root
	var pack := PackedScene.new()
	pack.pack(root)
	print("saved ", ResourceSaver.save(pack, "res://assets/skins/fireworks.scn", ResourceSaver.FLAG_COMPRESS))
	quit()
