extends RefCounted
## Chapter-specific scenery is parented to the active stage. Its gameplay geometry
## disappears with the checkpoint, leaving each multiplayer arena unchanged.
var gate := Node3D.new()
var house := Node3D.new()
var reel := Node3D.new()
var indicators := Node3D.new()
var collapse := -1.0
var bell := Node3D.new()
var options := Node3D.new()

func build(s, episode: int, spec: Dictionary) -> void:
	for child in [gate, house, reel, indicators, bell, options]:
		s.add_child(child)
	options.hide()
	var trim: String = ["","","#fdb957","#67edff","#ffd285","#f9af46","#ff7197"][episode]
	var base: String = ["","","#904339","#1a3862","#286859","#93452c","#472776"][episode]
	s.sign_at(spec["set"],Vector3(0,4.05,-9.6),0.009)
	for side in [-1,1]:
		for j in 4:
			var x: float = side*7.45
			var z := 6-j*4.6
			if episode == 2:
				s.block(Vector3(x,2.6,z),Vector3(0.86,5.2,0.86),"#ffe1b3")
				for y in [0.45,4.85]:
					s.block(Vector3(x,y,z),Vector3(1.45,0.5,1.45),trim)
				s.block(Vector3(x,5.35,z),Vector3(1.1,0.4,4.7),base)
			elif episode == 3:
				s.block(Vector3(x,0.9,z),Vector3(0.36,1.8,0.36),base)
				s.block(Vector3(x,1.9,z),Vector3(0.7,0.22,0.7),trim)
				s.block(Vector3(x,1.1,z),Vector3(0.15,0.12,4.7),"#ffffff")
			elif episode == 4:
				s.block(Vector3(x,1,z),Vector3(0.4,2,0.4),"#8d4b21")
				s.block(Vector3(x,1.5,z),Vector3(0.22,0.34,4.7),"#d89258")
				s.block(Vector3(x,2.1,z),Vector3(0.55,0.55,0.55),trim)
			else:
				s.block(Vector3(x,3,z),Vector3(0.34,6,0.35),base)
				for k in 3:
					s.block(Vector3(x,k*2+0.1,z),Vector3(1.5,0.2,4.7),trim)
					for u in [-1,1]:
						var center := Vector3(x,k*2+0.98,z+u)
						s.block(center,Vector3(1.45,1.54,1.91),"#b98a58" if episode==5 else "#242140")
						s.block(center+Vector3(-side*0.75,0,0),Vector3(0.09,0.45,1.45),trim)
	if episode >= 5:
		s.block(Vector3(0,6.4,0),Vector3(16,0.4,21),base)
		for j in 4:
			s.block(Vector3(0,6.1,6-4*j),Vector3(9,0.12,0.25),trim)
	if episode == 2 or episode == 4:
		reel.position = Vector3(-5.55,2,-8)
		for i in 12:
			var a := TAU*i/12
			s.block(Vector3(cos(a),sin(a),0)*1.75,Vector3(0.4,0.96,0.45),trim,false,reel).rotation.z=a
			if i%2 == 0:
				s.block(Vector3(cos(a),sin(a),0)*0.85,Vector3(1.7,0.18,0.3),base,false,reel).rotation.z=a
	if episode == 2:
		gate.position = Vector3(0,0.12,0)
		s.block(Vector3.ZERO,Vector3(15,0.1,1.2),"#ff2742",false,gate)
		gate.visible = spec["set"] == "FORUM"
	if episode == 4 and spec["set"] == "TOLL HOUSE":
		house.position = Vector3(0,0,-7)
		s.block(Vector3(0,2.1,0),Vector3(5,4.2,2.6),"#e9bd78",false,house)
		for side in [-1,1]:
			s.block(Vector3(side*1.43,4.75,0),Vector3(3.55,0.45,3.5),"#bd413b",false,house).rotation.z = -side*0.5
			s.block(Vector3(side*1.6,2.6,1.36),Vector3(0.9,1.25,0.16),base,false,house)
		s.sign_at("TOLL",Vector3(0,3.45,1.4),0.006,house)
	if episode == 5:
		for j in 14:
			s.block(Vector3(0,0.1,8-j*1.25),Vector3(3.6,0.13,0.65),"#6b5162")
		for x in [-2,2]:
			s.block(Vector3(x,0.16,0),Vector3(0.25,0.3,19),trim)
	if episode == 6:
		for j in 3:
			s.block(Vector3((j-1)*4.3,2,-8.6),Vector3(4,2.6,0.4),base)
			s.sign_at(["TICKET","BELL","HAND"][j],Vector3((j-1)*4.3,2,-8.3),0.007)
		bell.position = Vector3(0,1,-1.3)
		for j in 5:
			var r := 0.55-j*0.065
			bell.add_child(Geo.cylinder(r-0.06,r,0.17,28).mesh_instance(Mats.plastic("#ffd342"),Vector3(0,0.15*j,0)))
		for x in [-0.15,0.15]:
			s.block(Vector3(x,0.35,0.39),Vector3(0.09,0.16,0.09),s.ink,false,bell)
	if spec.has("choice"):
		for i in 2:
			var x := -3 if i == 0 else 3
			s.block(Vector3(x,0.17,-3),Vector3(4,0.26,3),s.mint if i==0 else "#db417a",false,options)
			s.sign_at(spec.choice[i+1],Vector3(x,1.7,-3),0.006,options)

func update(dt: float) -> void:
	reel.rotation.z += dt*0.45
	if collapse >= 0:
		collapse = minf(collapse+dt,1.0)
		house.rotation.x = PI*0.5*collapse*collapse
		house.position.y = -1.15*collapse
