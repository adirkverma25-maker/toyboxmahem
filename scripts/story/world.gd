extends Node3D
## All story scenery and collision belong to this node, including the off-table terrain.
const WOODS := Vector3(240,0,0)
const MINT := "#6af7da"
const FIRE := "#ff7134"
var brass := Mats.metal("#efac4b")
var steel := Real.mat("metal_plate",{"metal":0.55,"scale":1.3})
var wood := Real.mat("oak_veneer_01",{"scale":3.0})
var coal := Mats.rubber("#1c1a26")
var beacon := Mats.glow(MINT,1.8)
var ember := Mats.glow(FIRE,3.2)
var cast := {}
var animators := []
var gate: Node3D
var ship: Node3D
var hull := []
var lanterns := []
var rng := RandomNumberGenerator.new()
var colliders := StaticBody3D.new()

func _init() -> void:
	rng.seed = 72832
	add_child(colliders)
	colliders.collision_layer = Phys.WORLD

func group(p: Vector3, parent: Node3D = null) -> Node3D:
	var n := Node3D.new()
	(parent if parent else self).add_child(n)
	n.position = p
	return n

func mesh(geo: Geo, mat: Material, p: Vector3, parent: Node3D = null) -> MeshInstance3D:
	var n := geo.mesh_instance(mat,p)
	(parent if parent else self).add_child(n)
	return n

func solid(p: Vector3, size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	colliders.add_child(cs)
	cs.position = p

func block(p: Vector3, size: Vector3, mat: Material, parent: Node3D = null, bevel := 0.0) -> MeshInstance3D:
	var geo := Geo.rounded_box(size.x,size.y,size.z,2,bevel) if bevel > 0 else Geo.box(size.x,size.y,size.z)
	return mesh(geo,mat,p,parent)

func sign_at(text: String, p: Vector3, scale_px := 0.006, parent: Node3D = null) -> Label3D:
	var tag := Label3D.new()
	(parent if parent else self).add_child(tag)
	tag.position = p
	tag.text = text
	tag.font = UI.DISPLAY
	tag.font_size = 58
	tag.pixel_size = scale_px
	tag.outline_size = 10
	tag.modulate = Color("#ffe8ac")
	return tag

func lamp(p: Vector3, tint: String, radius: float, strength: float, parent: Node3D = null) -> OmniLight3D:
	var n := OmniLight3D.new()
	(parent if parent else self).add_child(n)
	n.position = p
	n.light_color = Color(tint)
	n.omni_range = radius
	n.light_energy = strength
	return n

func person(id: String, p: Vector3, parent: Node3D = null) -> ToyRig:
	var rig := ToyRig.new(Chars.CHARACTERS[id])
	(parent if parent else self).add_child(rig)
	rig.position = p
	rig.rotation.y = PI
	cast[id] = rig
	animators.append(rig)
	return rig

func animate(dt: float, time: float, player: Vector3) -> void:
	for toy in animators:
		if not is_instance_valid(toy) or not toy.is_visible_in_tree():
			continue
		var pose := Menus.IDLE_POSE.duplicate()
		pose.speed = toy.get_meta("pace",0.0)
		toy.update(dt,pose,time)
		if toy.get_parent() == self:
			var d: Vector3 = player-toy.position
			toy.rotation.y = atan2(d.x,d.z)+PI
	for n in lanterns:
		n.rotation.y += dt*1.25

func car(p: Vector3, wreck := false) -> Node3D:
	var body := group(p)
	var paint := Mats.metal("#e83457",0.32)
	var ivory := Mats.plastic("#fff2c7")
	block(Vector3(0,0.49,0),Vector3(2.8,0.55,5.1),paint,body,0.16)
	for side in [-1,1]:
		block(Vector3(side*1.31,0.97,0),Vector3(0.18,0.65,3.1),paint,body,0.07)
		block(Vector3(side*1.32,1.32,-0.5),Vector3(0.1,0.94,0.11),steel,body).rotation.x = 0.28
		block(Vector3(side*0.62,1.1,0.74),Vector3(1,1.08,0.34),coal,body,0.15)
		for z in [-1.65,1.65]:
			var axle := group(Vector3(side*1.31,0.52,z),body)
			axle.rotation.z = PI/2
			mesh(Geo.cylinder(0.55,0.55,0.42),coal,Vector3.ZERO,axle)
			mesh(Geo.cylinder(0.33,0.33,0.46),brass,Vector3.ZERO,axle)
		for z in [-1,1]:
			block(Vector3(0,0.92,z*1.88),Vector3(2.68,0.54,1.3),paint,body,0.15)
			block(Vector3(side*0.28,1.196,z*1.9),Vector3(0.34,0.018,1.04),ivory,body)
			block(Vector3(side*0.95,0.86,z*2.54),Vector3(0.46,0.2,0.08),ember if z>0 else beacon,body)
	block(Vector3(0,0.43,-2.57),Vector3(2.36,0.19,0.14),steel,body)
	block(Vector3(0,1.78,-0.36),Vector3(2.7,0.11,0.14),steel,body)
	if wreck:
		body.rotation = Vector3(-0.16,-0.48,0.42)
		lamp(Vector3(0,1.85,1.8),FIRE,10,6,body)
		solid(p+Vector3.UP,Vector3(3,2,4))
	Merge.flatten_by_material(body)
	return body

func marker(p: Vector3) -> Node3D:
	var node := group(p)
	mesh(Geo.torus(0.3,0.045,6,20),beacon,Vector3(0,0.2,0),node).rotation.x=PI/2
	block(Vector3(0,0.55,0),Vector3(0.18,0.18,0.18),beacon,node).rotation.z=PI/4
	lanterns.append(node)
	return node

static func path_x(z: float) -> float:
	return 15*sin(z*0.067)+7*sin(z*0.117)

static func height(x: float, z: float, sand := false) -> float:
	if sand:
		return maxf(0,Vector2(x,z).length()-17)*0.34 + 0.13*sin(0.45*x+0.24*z)
	return 2.4+1.3*sin(z*0.094)+0.42*sin(x*0.19)+0.4*cos(z*0.18+x*0.08)+minf(7,absf(x-path_x(z))*0.15)

static func trail(z: float, dx := 0.0) -> Vector3:
	var x := path_x(z)+dx
	return WOODS+Vector3(x,height(x,z),z)

static func dune(x: float,z: float) -> Vector3:
	return WOODS+Vector3(x,height(x,z,true),z)

func scatter(geo: Geo, mat: Material, transforms: Array) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = geo.to_mesh(mat)
	batch.instance_count = transforms.size()
	for i in transforms.size():
		batch.set_instance_transform(i,transforms[i])
	var holder := MultiMeshInstance3D.new()
	add_child(holder)
	holder.multimesh = batch

func terrain(sand: bool) -> void:
	var length := 50 if sand else 166
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(-length,length+1):
		for x in range(-50,51):
			st.set_uv(Vector2(x,z)*0.2)
			st.add_vertex(WOODS+Vector3(x,height(x,z,sand),z))
	for i in 2*length:
		for j in 100:
			var n := 101*i+j
			for ix in [n,n+1,n+101,n+1,n+102,n+101]:
				st.add_index(ix)
	st.generate_normals()
	var ground := MeshInstance3D.new()
	ground.mesh = st.commit()
	ground.material_override = Real.mat("coast_sand_01",{"scale":4.0}) if sand else Real.mat("knitted_fleece",{"scale":2.3,"tint":"#67966f","grey":true})
	add_child(ground)
	var cs := CollisionShape3D.new()
	cs.shape = ground.mesh.create_trimesh_shape()
	colliders.add_child(cs)
	for side in [-1,1]:
		solid(WOODS+Vector3(48*side,8,0),Vector3(1,30,length*2))
		solid(WOODS+Vector3(0,8,(length-2)*side),Vector3(100,30,1))
	if sand:
		sandpit()
		return
	var trunks := []
	var branches := []
	var needles := []
	var curls := []
	var needles2 := []
	for i in 1450:
		var x := rng.randf_range(-49,49)
		var z := rng.randf_range(-166,166)
		var dist := absf(x-path_x(z))
		if dist < 5.5 or (dist < 12 and absf(z)<5):
			continue
		var p := WOODS+Vector3(x,height(x,z)-0.24,z)
		var h := rng.randf_range(8.0,21.0)
		var lean := Basis(Vector3.FORWARD,rng.randf_range(-0.11,0.11))
		trunks.append(Transform3D(lean.scaled_local(Vector3(h*0.036,h,h*0.036)),p+lean.y*h*0.5))
		if dist<22:
			solid(p+Vector3.UP*2,Vector3(0.64,5,0.64))
		for j in 7:
			var a := j*2.4+x
			var dir := Vector3(cos(a),0.22,sin(a)).normalized()
			var l := h*(0.18-j*0.015)
			var b := p+lean.y*h*(0.31+j*0.09)
			var rot := Basis(Quaternion(Vector3.UP,dir))
			branches.append(Transform3D(rot.scaled_local(Vector3(0.14,l,0.14)),b+dir*l*0.5))
			var foliage := needles if j%2 else needles2
			foliage.append(Transform3D(Basis(Vector3.UP,-a).scaled_local(Vector3(l,0.72*l,l*0.72)),b+dir*l*0.56))
	for i in 24000:
		var z := rng.randf_range(-164,164)
		var dx := rng.randf_range(-17,17)
		var h := rng.randf_range(0.12,0.62) if absf(dx)>2.4 else rng.randf_range(0.025,0.07)
		curls.append(Transform3D(Basis.from_euler(Vector3(0.26,dx,rng.randf_range(-0.55,0.55))).scaled_local(Vector3(0.1,h,0.1)),trail(z,dx)+Vector3.UP*h*0.42))
	scatter(Geo.cylinder(0.24,0.83,1,9),Real.mat("fine_grained_wood",{"tint":"#493d31","scale":3}),trunks)
	scatter(Geo.cylinder(0.12,0.8,1,5),wood,branches)
	scatter(Geo.sphere(1,6,4),Real.mat("leafy_grass",{"tint":"#39795c","scale":1.4}),needles)
	scatter(Geo.sphere(1,7,4),Real.mat("leafy_grass",{"tint":"#759854","scale":1.2}),needles2)
	scatter(Geo.cone(0.37,1,4),Mats.std("#233e23",0.97),curls)
	understory()
	for i in range(-152,155,8):
		var p := trail(i,2.7)
		block(p+Vector3.UP*0.42,Vector3(0.13,1.1,0.13),wood)
		mesh(Geo.sphere(0.14,8,5),beacon,p+Vector3.UP)
	var center := trail(0)
	for side in [-1,1]:
		block(center+Vector3(4*side,2,0),Vector3(0.75,5.4,0.74),wood)
		solid(center+Vector3(4*side,2,0),Vector3(0.75,5.4,0.74))
	block(center+Vector3(0,4.4,0),Vector3(10,1,0.68),wood)
	sign_at("BROOKHOLLOW",center+Vector3(0,4.5,0.36),0.012)
	gate = group(center)
	for i in 17:
		block(Vector3((i-8)*0.44,1.7,0),Vector3(0.35,4.4,0.27),wood,gate)
	for y in [1,3]:
		block(Vector3(0,y,0.16),Vector3(7.4,0.25,0.15),brass,gate)
	Merge.flatten_by_material(gate)
	lamp(center+Vector3(0,4,3),"#ffb455",10,4)

func sandpit() -> void:
	var clay := Real.mat("large_sandstone_blocks_01",{"scale":3.0})
	for i in 22:
		var a := i*TAU/22
		var p := dune(cos(a)*28,sin(a)*28)
		var tower := group(p)
		tower.rotation.y = -a
		block(Vector3(0,2,0),Vector3(3,6,8),clay,tower)
		mesh(Geo.cylinder(2,2.8,9,12),clay,Vector3(0,3,3.6),tower)
		for j in 4:
			block(Vector3(0,5.5,-3+j*2),Vector3(3,1.2,1.2),clay,tower)
		Merge.flatten_by_material(tower)
	for i in 6:
		var a := i*TAU/6
		var p := dune(cos(a)*13,sin(a)*13)+Vector3.UP*1.45
		block(p,Vector3(2.4,3.3,2.4),clay)
		solid(p,Vector3(2.4,3.3,2.4))
		mesh(Geo.torus(1.9,0.15),brass,p+Vector3.UP).rotation.x=PI/2
	var spade := group(dune(21,-10))
	spade.rotation.z=-0.45
	block(Vector3(0,7,0),Vector3(1,17,1),brass,spade)
	block(Vector3(0,1,0),Vector3(7,6,1),Mats.plastic("#e44a27"),spade,0.4)
	mesh(Geo.torus(2,0.6),brass,Vector3(0,17,0),spade)

func library(p: Vector3) -> void:
	var hall := group(p)
	var base := Real.mat("large_sandstone_blocks_01",{"scale":2.0})
	block(Vector3(0,-2.05,0),Vector3(7.1,4,6.4),base,hall)
	solid(p+Vector3(0,-2.05,0),Vector3(7.1,4,6.4))
	block(Vector3(0,-0.05,0),Vector3(7.1,0.1,6.4),wood,hall)
	solid(p+Vector3(0,-0.05,0),Vector3(7.1,0.1,6.4))
	for i in 13:
		var stair := Vector3(0,-0.39-i*0.25,3.4+i*0.4)
		var size := Vector3(4,0.28,0.4)
		block(stair,size,base,hall)
		solid(p+stair,size)
	for x in [-2.44,2.44]:
		block(Vector3(x,1.15,3.2),Vector3(0.17,2.3,0.17),brass,hall)
		mesh(Geo.sphere(0.27,10,8),Mats.glow("#ffc464"),Vector3(x,2.3,3.2),hall)
		lamp(Vector3(x,2.4,3.6),"#ffb543",6,2,hall)
	var wall := Real.mat("white_planks_clean",{"tint":"#63968a","scale":3})
	for side in [-1,1]:
		var offset := Vector3(side*3.45,2,0)
		block(offset,Vector3(0.2,5,6),wall,hall)
		solid(p+offset,Vector3(0.2,5,6))
		block(Vector3(side*1.68,5,0),Vector3(4.2,0.26,7.1),Real.mat("clay_roof_tiles_02"),hall).rotation.z=-side*0.37
		block(Vector3(side*2.95,2,2.96),Vector3(0.54,4.6,0.6),wood,hall)
		for i in 6:
			block(Vector3(side*3,0.25+i*0.58,0),Vector3(0.78,0.11,5.5),wood,hall)
			for j in 28:
				var mat := Mats.plastic(["#963c32","#1c4554","#d49233","#517668","#eee4ba"][rng.randi_range(0,4)])
				block(Vector3(side*3,0.51+i*0.58,j*0.18-2.42),Vector3(0.48,rng.randf_range(0.31,0.48),0.15),mat,hall)
	block(Vector3(0,2,-3),Vector3(7,5,0.24),wall,hall)
	solid(p+Vector3(0,2,-3),Vector3(7,5,0.24))
	block(Vector3(0,3.9,3.16),Vector3(7.9,1.1,0.36),wood,hall)
	sign_at("THE LANTERN LIBRARY",Vector3(0,3.94,3.36),0.009,hall)
	block(Vector3(0,0.56,-0.7),Vector3(3.2,1.17,1.3),wood,hall)
	solid(p+Vector3(0,0.56,-0.7),Vector3(3.2,1.17,1.3))
	mesh(Geo.cylinder(0.15,0.15,1.3),brass,Vector3(0,1.31,-0.7),hall).rotation.z=PI/2
	lamp(Vector3(0,3.4,0),"#ffca80",8,4,hall)
	Merge.flatten_by_material(hall)
	person("boltBuddy",p+Vector3(0,0,-2))

func skiff(p: Vector3) -> void:
	ship = group(p)
	for i in 8:
		block(Vector3(0,i*0.19,0),Vector3(2.2+i*0.37,0.24,6.1+i*0.49),wood,ship,0.08)
	for x in [-2,2]:
		hull.append(mesh(Geo.cylinder(0.72,0.9,3.8),steel,Vector3(x,1,3),ship))
		hull.back().rotation.x=PI/2
	hull.append(block(Vector3(0,4,-1),Vector3(0.25,6,0.25),brass,ship))
	hull.append(block(Vector3(0,5,-1),Vector3(4.8,3.2,0.16),Real.mat("rough_linen",{"tint":"#e4845e"}),ship))

func stall(p: Vector3, title: String, shade: String) -> void:
	var shop := group(p)
	for x in [-2,2]:
		block(Vector3(x,1.5,0),Vector3(0.15,3.2,0.15),wood,shop)
	for i in 9:
		block(Vector3((i-4)*0.54,3,0),Vector3(0.54,0.19,3.5),Mats.plastic(shade if i%2 else "#fff4d9"),shop).rotation.x = 0.18
	block(Vector3(0,0.52,0),Vector3(4,1.05,1.4),wood,shop)
	sign_at(title,Vector3(0,2.55,1.8),0.009,shop)
	for x in range(-3,4):
		mesh(Geo.sphere(0.17,10,6),brass,Vector3(x*0.4,1.18,0.27),shop)
	Merge.flatten_by_material(shop)

func understory() -> void:
	var rocks := []
	var fronds := []
	var caps := []
	var stems := []
	var sparks := []
	for i in 1150:
		var z := rng.randf_range(-158,158)
		var dx := rng.randf_range(2.1,11.0)*(-1 if i%2 else 1)
		var p := trail(z,dx)
		var h := rng.randf_range(0.24,1.1)
		if i%5==0:
			rocks.append(Transform3D(Basis(Vector3.UP,dx).scaled_local(Vector3(1.3,0.74,0.9)*h),p))
		elif i%5==1:
			for j in 4:
				var base := trail(z+rng.randf_range(-0.55,0.55),dx+rng.randf_range(-0.45,0.45))
				var size := rng.randf_range(0.09,0.28)
				var b := Basis.IDENTITY.scaled_local(Vector3.ONE*size)
				stems.append(Transform3D(b,base+Vector3.UP*size*0.65))
				caps.append(Transform3D(b,base+Vector3.UP*size*1.35))
		else:
			for j in 7:
				var a := j*2.4+z
				var rotation := Basis(Vector3.UP,a)*Basis(Vector3.RIGHT,rng.randf_range(0.35,1.45))
				fronds.append(Transform3D(rotation.scaled_local(Vector3(h*0.24,h*0.84,h*0.06)),p+rotation.y*h*0.56))
		if i%2==0:
			sparks.append(Transform3D(Basis.IDENTITY,trail(z,dx*0.7)+Vector3.UP*rng.randf_range(0.4,4.6)))
	scatter(Geo.sphere(1,8,6),Real.mat("rock_04",{"scale":1.2,"tint":"#99aaa1"}),rocks)
	scatter(Geo.sphere(1,5,4),Mats.std("#2a603f",0.93),fronds)
	scatter(Geo.cylinder(0.25,0.35,1.8,6),Mats.std("#d7b285"),stems)
	scatter(Geo.sphere(1,8,5).scale(1,0.58,1),Mats.std("#a94127"),caps)
	scatter(Geo.sphere(0.025,4,3),Mats.glow("#ffdc76",1.8),sparks)
