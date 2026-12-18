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

var performance: Node3D
var focal: Node3D
var scene_id := -1

func scene(s, episode: int, id: int) -> void:
	scene_id = id
	if performance:
		performance.queue_free()
	performance = Node3D.new()
	s.add_child(performance)
	focal = Node3D.new()
	performance.add_child(focal)
	s.cast.player.rotation.y = 0.45
	s.cast.princessPanic.rotation.y = -0.42
	s.cast.boltBuddy.position = Vector3(0,0,-0.6)
	s.carton.position = Vector3(0,0,-0.8)
	if episode >= 4:
		s.carton.position = Vector3(3.6,0,-3)
	if episode == 2:
		for j in 12:
			var angle := TAU*j/12
			s.block(Vector3(sin(angle),cos(angle),0)*0.8,Vector3(0.48,0.23,0.36),s.gold if j%2 else s.ink,false,focal).rotation.z = -angle
		focal.position = Vector3(0,1.94,-1)
		s.sign_at("TAKE 02" if id==0 else "LIVE",Vector3(0,1.95,-0.75),0.005,performance)
	elif episode == 3:
		if id == 0:
			s.block(Vector3(0,2.6,-0.8),Vector3(0.1,4,0.12),"#ff395c",false,focal)
		else:
			s.carton.position.z = 0
			s.parcel_label.text = "103 NAMES"
	elif episode == 4:
		reel.position = Vector3(0,1.6,-4.5)
		s.sign_at("KEEP ONE",Vector3(0,2.8,-4.1),0.006,performance)
	elif episode == 5:
		s.block(Vector3(0,2.4,-1),Vector3(3.4,0.7,0.3),s.ink,false,focal)
		s.sign_at("102 PACKED" if id == 0 else "1 MODEL",Vector3(0,2.4,-0.8),0.007,focal)
	elif episode == 6:
		s.cast.boltBuddy.position.x = -0.6
		bell.position = Vector3(0.48,0.4,0.15)
		if id == 1:
			s.sign_at("OPEN STAGE",Vector3(0,2.4,-2),0.009,performance)
			for j in 32:
				s.block(Vector3(sin(j*2.1)*3,1.3+cos(j)*1.5,-1.5),Vector3(0.1,0.22,0.04),[s.gold,s.mint,"#ff5995"][j%3],false,focal).rotation.z=j
		elif id in [2,3]:
			for z in [0.65,1.24]:
				s.block(Vector3(0,0.06,z),Vector3(13,0.11,0.12),s.gold,false,performance)
			for j in 3:
				var x := (j-1)*1.43
				s.block(Vector3(x,0.42,0.95),Vector3(1.3,0.6,0.77),["#db3847",s.mint,s.gold][j],false,focal)
				for dx in [-0.38,0.38]:
					s.block(Vector3(x+dx,0.19,1.34),Vector3(0.27,0.27,0.1),s.ink,false,focal)
			s.sign_at("FIRST SERVICE" if id == 2 else "ONE MORE",Vector3(0,2.4,-2),0.008,performance)
		if id in [1,2]:
			var duck := Node3D.new()
			performance.add_child(duck)
			duck.position = Vector3(0,0.8,1)
			s.block(Vector3.ZERO,Vector3(0.42,0.4,0.42),s.gold,false,duck)
			s.block(Vector3(0,0,0.28),Vector3(0.31,0.09,0.17),"#ff7321",false,duck)
			for x in [-0.09,0.09]:
				s.block(Vector3(x,0.09,0.21),Vector3(0.045,0.065,0.03),s.ink,false,duck)

func perform(s, episode: int, time: float) -> void:
	if episode == 2:
		focal.rotation.z = time*1.5
	elif episode == 3 and scene_id == 0:
		focal.position = Vector3(1.1*sin(time),0.95+0.18*sin(time*2),0)
		s.carton.position = focal.position + Vector3(0,0,-0.8)
	elif episode == 3:
		s.cast.boltBuddy.position.y = -0.8+smoothstep(0,2,time)
	elif episode == 4:
		reel.rotation.z = time*0.6
	elif episode == 5:
		focal.position.y = 0.1*sin(time)
	elif episode == 6:
		bell.rotation.z = sin(time*4)*0.15
		if scene_id == 1:
			focal.position.y = 1.4-fmod(time*0.8,2.8)
		elif scene_id in [2,3]:
			focal.position.x = 2.8*sin(0.4*time)
