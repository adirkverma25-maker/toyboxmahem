extends RefCounted
## Places in chapters 10-13. Buildings here are the game's own (ArenaToyCity._building and Destruction pieces), so they
## crack, lose storeys and fall like the ones in a match; runner.gd takes the pieces away again when the story closes.
## Two sites move (train, canal): you stand still and the world slides past, which keeps every toy's footing honest.
const DECK := 1.3
const SPEED := 19.0
## half width, half length
const SIZE := {"blocknine":Vector2(27,64),"railyard":Vector2(28,46),"train":Vector2(16,62),"fort":Vector2(28,46),"canal":Vector2(20,60),
	"trench":Vector2(22,92),"viaduct":Vector2(20,72),"yard":Vector2(32,62),"line":Vector2(20,64),"core":Vector2(28,34)}
const ARRIVE_AT := {"blocknine":Vector3(0,0,56),"railyard":Vector3(0,0,40),"train":Vector3(0,DECK,46),"fort":Vector3(0,0,40),"canal":Vector3(0,0.5,30),
	"trench":Vector3(0,0,86),"viaduct":Vector3(0,0,64),"yard":Vector3(0,0,56),"line":Vector3(0,0,58),"core":Vector3(0,0,28)}
static var game

static func local_height(site: String, u: float, v: float) -> float:
	match site:
		"trench":
			var h := 0.18*sin(u*0.31+v*0.11)+0.14*cos(v*0.23)
			# the trench zigzags up the middle; the ground either side is all craters
			var c := 5.0*sin(v*0.085)
			h-=1.75*(1.0-smoothstep(1.5,3.6,absf(u-c)))*smoothstep(-80,-74,v)*(1.0-smoothstep(72,78,v))
			for k in 12:
				var q := Vector2(sin(k*2.4)*14.0,-76.0+k*13.0)
				var r := Vector2(u,v).distance_to(q)
				h-=1.0*maxf(0.0,1.0-pow(r/3.6,2.0))
				h+=0.35*exp(-pow(r-4.2,2.0)/1.2)
			return h
		"viaduct":
			# two cliffs and a long way down between them
			if absf(v)>42.0: return 0.0
			return lerpf(0.0,-15.0,smoothstep(42.0,38.0,absf(v)))
	return 0.0

# ------------------------------------------------------------------ building kit
static func kit() -> Builder:
	var b := Builder.new(Batcher.new(),game.phys)
	b.destruction=game.destruction
	return b

## One of Toy City's buildings, moved and repainted. key = the plan it's drawn from.
static func house(w, id: String, key: String, dx: float, dz: float, roof: float, paint: String, trim: String) -> void:
	var d: Dictionary=ArenaToyCity.BUILDINGS[key].duplicate(true)
	d.x0+=dx
	d.x1+=dx
	d.z0+=dz
	d.z1+=dz
	d.roof=roof
	d.wall=paint
	d.trim=trim
	if d.stairs.axis=="z":
		d.stairs.a+=dx
		d.stairs.s+=dz
	else:
		d.stairs.a+=dz
		d.stairs.s+=dx
	for q in d.doors: q[1]+=dx if q[0] in ["n","s"] else dz
	var root: Node3D=w.group(Vector3.ZERO)
	var b := kit()
	var lights := []
	ArenaToyCity._building(b,root,d,id,lights)
	b.batch.build(root)

static func soft(mn: Vector3, mx: Vector3, mat: Material, group: String, surf := "wood", o := {}) -> void:
	game.destruction.add_piece(mn,mx,mat,"soft",group,surf,o)
static func hard(mn: Vector3, mx: Vector3, mat: Material, group: String, surf := "wood", o := {}) -> void:
	game.destruction.add_piece(mn,mx,mat,"hard",group,surf,o)

## A prop you can bump into.
static func prop(w, id: String, p: Vector3, yaw := 0.0, box := Vector3.ZERO) -> MeshInstance3D:
	if box!=Vector3.ZERO:
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size=box
		cs.shape=shape
		w.colliders.add_child(cs)
		cs.position=p+Vector3.UP*box.y*0.5
		cs.rotation.y=yaw
	return StoryProps.put(w,"war",id,p,yaw)

## Sandbags: a chest-high wall that a few shots chew through.
static func bags(w, p: Vector3, wide: float, along := "x") -> void:
	var m := Real.mat("rough_linen",{"tint":"#d9c294","scale":1.2})
	var n := int(wide/0.9)
	var id := "bags%d_%d"%[int(p.x*10),int(p.z*10)]
	for row in 3:
		for k in n:
			var q := (k-(n-1)*0.5)*0.9+(0.22 if row%2 else -0.22)
			var c := p+(Vector3(q,0.2+row*0.36,0) if along=="x" else Vector3(0,0.2+row*0.36,q))
			var h := Vector3(0.44,0.18,0.32) if along=="x" else Vector3(0.32,0.18,0.44)
			soft(c-h,c+h,m,id,"fabric",{"round":0.16,"rests":row>0})

static func crates(p: Vector3, id: String, n := 3) -> void:
	var m := Real.mat("oak_veneer_01",{"tint":"#c79c6a","scale":1.6})
	for k in n:
		var c: Vector3 = p+[Vector3(0,0.6,0),Vector3(1.3,0.6,0.2),Vector3(0.6,1.8,0.1),Vector3(-0.2,0.6,1.3)][k%4]
		soft(c-Vector3.ONE*0.58,c+Vector3.ONE*0.58,m,"crates"+id,"wood",{"round":0.03,"rests":k==2})

static func floor_plane(w, o: Vector3, size: Vector2, mat: Material, y := 0.0) -> MeshInstance3D:
	var g := Geo.plane(size.x*2,size.y*2,1,1)
	var n: MeshInstance3D=g.mesh_instance(mat,o+Vector3.UP*y)
	n.rotation.x=-PI/2
	w.add_child(n)
	return n

static func edges(w, o: Vector3, s: Vector2) -> void:
	for side in [-1,1]:
		w.solid(o+Vector3(s.x*side,8,0),Vector3(1,40,s.y*2))
		w.solid(o+Vector3(0,8,s.y*side),Vector3(s.x*2,40,1))

## Hills and holes: a mesh over local_height.
static func land(w, site: String, o: Vector3, mat: Material, step := 1.0) -> void:
	var s: Vector2=SIZE[site]
	var nx := int(s.x*2/step)
	var nz := int(s.y*2/step)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in nz+1:
		for i in nx+1:
			var u := -s.x+i*step
			var v := -s.y+k*step
			st.set_uv(Vector2(u,v)*0.2)
			st.add_vertex(o+Vector3(u,local_height(site,u,v),v))
	for k in nz:
		for i in nx:
			var a := (nx+1)*k+i
			for ix in [a,a+1,a+nx+1,a+1,a+nx+2,a+nx+1]: st.add_index(ix)
	st.generate_normals()
	st.generate_tangents()
	var n := MeshInstance3D.new()
	n.mesh=st.commit()
	n.material_override=mat
	w.add_child(n)
	var cs := CollisionShape3D.new()
	cs.shape=n.mesh.create_trimesh_shape()
	w.colliders.add_child(cs)

static func level(w, site: String, o: Vector3, mat: Material) -> void:
	var s: Vector2=SIZE[site]
	floor_plane(w,o,s,mat)
	w.solid(o+Vector3(0,-1,0),Vector3(s.x*2,2,s.y*2))

static func sign_post(w, p: Vector3, text: String) -> void:
	preload("res://scripts/story/sites.gd").Jn_sign(w,p,text)

static func build(w, ep: int, site: String, o: Vector3) -> void:
	edges(w,o,SIZE[site])
	match site:
		"blocknine": blocknine(w,o)
		"railyard": railyard(w,o)
		"train": train(w,o)
		"fort": fort(w,o)
		"canal": canal(w,o)
		"trench": trench(w,o)
		"viaduct": viaduct(w,o)
		"yard": yard(w,o)
		"line": line(w,o)
		"core": core(w,o)

# ------------------------------------------------------------------ chapter 10
static func shop_sign(w, text: String, struct: String, p: Vector3, size: float, yaw: float) -> void:
	var n: Node3D=w.sign_at(text,p,size)
	n.rotation.y=yaw
	game.destruction.attach(n,struct,p.y)

## Block Nine: five buildings on a crooked street, the Recall in every one of them.
static func blocknine(w, o: Vector3) -> void:
	level(w,"blocknine",o,Real.mat("asphalt_02",{"scale":5.0}))
	for side in [-1,1]:
		var walk := Real.mat("concrete_pavers",{"scale":2.4,"tint":"#e6ddd0"})
		w.block(o+Vector3(side*17,0.02,0),Vector3(20,0.05,128),walk)
	for k in 14: w.block(o+Vector3(0,0.012,-60+k*9),Vector3(0.22,0.02,3.6),Mats.plastic("#f2efe6",{"rough":0.8}))
	house(w,"b9_tailor","press",o.x+28.4,o.z+34,7.0,"#c98f63","#f3e6cf")
	house(w,"b9_bank","store",o.x-6.0,o.z+18,9.6,"#8fa7b8","#f5f0e2")
	house(w,"b9_cinema","press",o.x+28.4,o.z-4,9.6,"#a8606a","#ffe2a8")
	house(w,"b9_mill","store",o.x-6.0,o.z-22,12.6,"#b7a36a","#5a3b2a")
	house(w,"b9_depot","press",o.x+28.4,o.z-42,7.0,"#cfd0d2","#b9322c")
	shop_sign(w,"TAILOR","b9_tailor",o+Vector3(-7.75,3.35,34),0.010,PI/2)
	shop_sign(w,"BANK","b9_bank",o+Vector3(7.75,3.35,18),0.010,-PI/2)
	shop_sign(w,"CINEMA","b9_cinema",o+Vector3(-7.75,3.35,-4),0.010,PI/2)
	shop_sign(w,"RECALL DEPOT 9","b9_depot",o+Vector3(-7.75,3.35,-42),0.008,PI/2)
	bags(w,o+Vector3(-3,0,43),4.5)
	bags(w,o+Vector3(3.4,0,24),4.5)
	bags(w,o+Vector3(-3.2,0,9),4.5)
	bags(w,o+Vector3(2.5,0,-14),5.4)
	bags(w,o+Vector3(-2.6,0,-31),5.4)
	for q in [[Vector3(4.4,0,38),"a"],[Vector3(-5.6,0,18),"b"],[Vector3(4.8,0,2),"c"],[Vector3(-5.6,0,-22),"d"],[Vector3(4.6,0,-40),"e"],[Vector3(-4,0,-55),"f"]]: crates(o+q[0],"b9"+q[1])
	for q in [Vector3(12,0,40),Vector3(-13,0,17),Vector3(14,0,-3),Vector3(-15,0,-24),Vector3(13,0,-44)]: prop(w,"YardLamp",o+q)
	for z in [48,6,-34]: prop(w,"Banner",o+Vector3(6.6,0,z),PI/2)
	prop(w,"Mortar",o+Vector3(1.5,0,-52),0.0,Vector3(1.8,1.4,2.2))
	sign_post(w,o+Vector3(2.6,0,57),"TOY CITY")

## A boxcar standing on its wheels at deck height, or on the ground (y=0). Its sides, ends and roof break.
static func boxcar(w, id: String, c: Vector3, length := 13.0, wheels := true, door := true, open := false) -> void:
	var paint := Real.mat("white_planks_clean",{"tint":"#b8453a","scale":2.4})
	var trim := Real.mat("oak_veneer_01",{"tint":"#6a4a38","scale":2.0})
	var y := c.y
	w.solid(c+Vector3(0,-0.15,0),Vector3(4.6,0.3,length))
	w.block(c+Vector3(0,-0.15,0),Vector3(4.6,0.3,length),trim)
	if wheels: prop(w,"Bogies",c+Vector3(0,-y,0))
	var n := int(length/2.1)
	for side in [-1,1]:
		for k in n:
			if door and absi(k*2-(n-1))<=1: continue
			var z0 := c.z-length*0.5+k*length/n
			var x0: float = c.x+side*2.15
			hard(Vector3(x0-0.08,y,z0),Vector3(x0+0.08,y+(1.25 if open else 2.7),z0+length/n),paint,"%s_%d"%[id,side],"wood",{"tile":0.42})
	if open: return
	for k in 4:
		var z0 := c.z-length*0.5+k*length/4
		game.destruction.add_piece(Vector3(c.x-2.3,y+2.7,z0),Vector3(c.x+2.3,y+2.85,z0+length/4),trim,"floor",id+"_roof","wood",{})
	for e in [-1,1]:
		for side in [-1,1]: soft(Vector3(c.x+side*1.85-0.4,y,c.z+e*(length*0.5-0.1)-0.07),Vector3(c.x+side*1.85+0.4,y+(1.25 if open else 2.7),c.z+e*(length*0.5-0.1)+0.07),paint,"%s_end%d"%[id,e])

## The railyard: parked cars make alleys; two signal towers look down all of them.
static func railyard(w, o: Vector3) -> void:
	level(w,"railyard",o,Real.mat("tarred_gravel",{"scale":3.0,"tint":"#b0a698"}))
	var tracks := []
	for x in [-18,-6,6,18]:
		for k in 8: tracks.append(Transform3D(Basis(),o+Vector3(x,0,-42+k*12)))
	MapProps.scatter(w,StoryProps.mesh("war","Track"),tracks)
	var n := 0
	for q in [Vector3(-18,0,22),Vector3(-18,0,-8),Vector3(-6,0,10),Vector3(-6,0,-22),Vector3(6,0,24),Vector3(6,0,-6),Vector3(18,0,8),Vector3(18,0,-24)]:
		boxcar(w,"yardcar%d"%n,o+q+Vector3.UP*DECK,13.0,true,true)
		n+=1
	for q in [[Vector3(-12,0,30),"r1"],[Vector3(0,0,20),"r2"],[Vector3(12,0,14),"r3"],[Vector3(0,0,-4),"r4"],[Vector3(-12,0,-14),"r5"],[Vector3(12,0,-16),"r6"],[Vector3(0,0,-32),"r7"]]: crates(o+q[0],q[1],4)
	for q in TOWERS:
		var timber := Real.mat("oak_veneer_01",{"tint":"#6f553f","scale":2.0})
		var p: Vector3=o+q
		w.solid(p+Vector3(0,6.0,0),Vector3(3.6,0.3,3.6))
		w.block(p+Vector3(0,6.0,0),Vector3(3.6,0.3,3.6),timber)
		w.block(p+Vector3(0,9.0,0),Vector3(4.2,0.2,4.2),Real.mat("clay_roof_tiles_02",{}))
		for a in [-1,1]:
			for b in [-1,1]:
				w.block(p+Vector3(a*1.55,4.5,b*1.55),Vector3(0.24,9,0.24),timber)
				w.solid(p+Vector3(a*1.55,3,b*1.55),Vector3(0.24,6,0.24))
			w.block(p+Vector3(a*1.7,6.9,0),Vector3(0.1,0.12,3.5),timber)
			w.block(p+Vector3(0,6.9,a*1.7),Vector3(3.5,0.12,0.1),timber)
	for q in [Vector3(-24,0,34),Vector3(24,0,34),Vector3(-24,0,-34),Vector3(24,0,-34)]: prop(w,"YardLamp",o+q)
	prop(w,"Banner",o+Vector3(0,0,-42),0.0)
	sign_post(w,o+Vector3(2.6,0,41),"TOY CITY")

const TOWERS := [Vector3(-12,0,-36),Vector3(12,0,-36),Vector3(-24.5,0,4)]

## Six cars and an engine. z = 46 is the guard's van, z = -52 the footplate.
const CARS := [44.0,28.8,13.6,-1.6,-16.8,-32.0]
static func train(w, o: Vector3) -> void:
	var ground := (Real.mat("leafy_grass",{"scale":4.0,"tint":"#b59a68"}) as BaseMaterial3D).duplicate()
	var field := floor_plane(w,o,Vector2(90,120),ground)
	w.solid(o+Vector3(0,-1,0),Vector3(32,2,124))
	var timber := Real.mat("oak_veneer_01",{"tint":"#8a6748","scale":2.0})
	for k in CARS.size():
		var c: Vector3=o+Vector3(0,DECK,CARS[k])
		if k%2==1:
			boxcar(w,"train%d"%k,c,14.0,true,true,true)
			crates(c+Vector3(-1.6,0,-3.0),"t%d"%k,2)
		else:
			# a flat wagon with cargo to hide behind
			w.solid(c+Vector3(0,-0.15,0),Vector3(4.6,0.3,14))
			w.block(c+Vector3(0,-0.15,0),Vector3(4.6,0.3,14),timber)
			prop(w,"Bogies",o+Vector3(0,0,CARS[k]))
			crates(c+Vector3(-1.6,0,3.4),"t%d"%k,2)
			crates(c+Vector3(0.4,0,-3.6),"u%d"%k,2)
			bags(w,c+Vector3(0.6,0,0.2),2.7)
		if k+1<CARS.size():
			var gap := c+Vector3(0,-0.1,-7.6)
			w.solid(gap,Vector3(2.8,0.2,1.8))
			w.block(gap,Vector3(2.8,0.14,1.7),w.steel)
	var e := o+Vector3(0,0,-47.5)
	prop(w,"Engine",e)
	w.solid(e+Vector3(0,1.15,6.4),Vector3(4.0,0.3,3.2))
	w.solid(e+Vector3(0,2.6,-1.6),Vector3(3.6,4.6,12.0))
	w.solid(o+Vector3(0,DECK-0.1,-39.6),Vector3(2.8,0.2,2.0))
	w.block(o+Vector3(0,DECK-0.1,-39.6),Vector3(2.8,0.14,1.9),w.steel)
	# what slides past
	var ties := []
	for k in 13:
		var n := StoryProps.put(w,"war","Track",o+Vector3(0,0,-72+k*12))
		ties.append(n)
	var poles := []
	for k in 6:
		for side in [-1,1]:
			var p := StoryProps.put(w,"war","Pole",o+Vector3(side*7.5,0,-78+k*26+(13 if side>0 else 0)),0.0 if side<0 else PI)
			poles.append(p)
	var rng := RandomNumberGenerator.new()
	rng.seed=77
	var bush := []
	var leaf := Geo.sphere(1,8,6).to_mesh(Mats.plastic("#7f8f4a",{"rough":0.95,"clearcoat":0.0}))
	var stone := Geo.sphere(1,7,5).to_mesh(Real.mat("rock_04",{"scale":1.5,"tint":"#b7a58e"}))
	for k in 5:
		var clump: Node3D=w.group(o+Vector3(0,0,-80+k*40))
		var at := [[],[]]
		for i in 46:
			var x := rng.randf_range(9,60)*(1 if i%2 else -1)
			var s := rng.randf_range(0.5,2.4)
			at[i%2 if i%3 else 1].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(s,s*rng.randf_range(0.6,1.4),s)),Vector3(x,s*0.35,rng.randf_range(-20,20))))
		for v in 2:
			var mm := MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.mesh=[leaf,stone][v]
			mm.instance_count=at[v].size()
			for i in at[v].size(): mm.set_instance_transform(i,at[v][i])
			var h := MultiMeshInstance3D.new()
			h.multimesh=mm
			h.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			clump.add_child(h)
		bush.append(clump)
	w.site.train={"o":o,"field":ground,"loops":[[ties,156.0],[poles,156.0],[bush,200.0]],"speed":SPEED,"uv":0.0}

## Slide the moving sites along. Called every frame, films included.
static func animate(w, dt: float) -> void:
	for key in ["train","canal"]:
		if not w.site.has(key): continue
		var s: Dictionary=w.site[key]
		if absf(game.r.camera.global_position.z-s.o.z)>120.0 or game.r.camera.global_position.x>-200.0: continue
		var step: float=float(s.speed)*minf(dt,0.1)
		for l in s.loops:
			for n in l[0]:
				n.position.z+=step
				if n.position.z>s.o.z+float(l[1])*0.5: n.position.z-=float(l[1])
		s.uv=fmod(s.uv+step,1000.0)
		(s.field as BaseMaterial3D).uv1_offset=Vector3(0,-s.uv/s.get("scale",4.0),0)
	if w.site.has("press"):
		for p in w.site.press:
			p.t+=dt
			var k := fmod(p.t,PRESS_EVERY)
			p.head.position.y=p.y0+(3.1 if k<PRESS_EVERY-0.9 else (3.1*clampf((PRESS_EVERY-0.18-k)/0.72*0.3+0.7,0.0,1.0) if k<PRESS_EVERY-0.18 else 0.0))
			p.ring.visible=k>PRESS_EVERY-1.6

# ------------------------------------------------------------------ chapter 11
## The brick fort the Recall built on the far side of the rug. Every brick of it comes apart.
static func fort(w, o: Vector3) -> void:
	level(w,"fort",o,Real.mat("knitted_fleece",{"tint":"#d98a78","scale":3.0}))
	var cols := ["#c8322b","#e9e6dd","#2b2d33","#d8d5cb"]
	var b := kit()
	# two curtain walls with a gate each, bricks laid in bond
	for wall in [[10.0,4,"fort_outer"],[-12.0,5,"fort_inner"]]:
		var z: float=o.z+wall[0]
		for row in int(wall[1]):
			var y := row*1.0
			for k in 14:
				var x: float=o.x-26+k*4.0-(2.0 if row%2 else 0.0)
				var x1 := minf(x+3.96,o.x+26)
				x=maxf(x,o.x-26)
				if x1-x<0.5: continue
				if row<3 and x1>o.x-3 and x<o.x+3: continue
				b.breakable_brick([x,y,z-0.8],[x1,y+0.98,z+0.8],cols[(k*3+row)%4],"hard",wall[2]+str(k/3),row==int(wall[1])-1,{"rests":row>0})
		for side in [-1,1]:
			# towers beside the gate
			for row in 7: b.breakable_brick([o.x+side*4.6-1.6,row*1.0,z-1.6],[o.x+side*4.6+1.6,row*1.0+0.98,z+1.6],cols[row%2],"hard","%s_t%d"%[wall[2],side],row==6,{"rests":row>0})
	# the gates themselves
	for q in [["gate_outer",10.0],["gate_inner",-12.0]]:
		for k in 4: hard(o+Vector3(-3+k*1.5,0,q[1]-0.2),o+Vector3(-1.5+k*1.5,3.0,q[1]+0.2),Real.mat("oak_veneer_01",{"tint":"#5a3b2a","scale":2.0}),q[0])
	# the keep at the back: a tower of books
	house(w,"fort_keep","townhall",o.x,o.z-14.5,9.0,"#d8d5cb","#b9322c")
	for q in [[Vector3(-8,0,26),4.5],[Vector3(8,0,24),4.5],[Vector3(0,0,18),4.5],[Vector3(-14,0,2),4.5],[Vector3(13,0,-2),4.5],[Vector3(0,0,-4),5.4]]: bags(w,o+q[0],q[1])
	for q in [[Vector3(-18,0,30),"f1"],[Vector3(17,0,32),"f2"],[Vector3(-20,0,18),"f3"],[Vector3(20,0,4),"f4"],[Vector3(-8,0,-5),"f5"],[Vector3(21,0,-18),"f6"],[Vector3(-21,0,-20),"f7"]]: crates(o+q[0],q[1],4)
	for x in [-12,12]:
		prop(w,"Mortar",o+Vector3(x,0,4),0.0,Vector3(1.8,1.4,2.2))
		prop(w,"Banner",o+Vector3(x,0,12.2))
	prop(w,"Cage",o+Vector3(16,0,-26),0.4,Vector3(2.4,2.4,2.4))
	prop(w,"Cage",o+Vector3(-16,0,-27),-0.3,Vector3(2.4,2.4,2.4))
	sign_post(w,o+Vector3(2.6,0,41),"THE RUG")

## The burst pipe: three rafts lashed together, running down the skirting board on the flood.
static func canal(w, o: Vector3) -> void:
	var water := StandardMaterial3D.new()
	water.albedo_color=Color("#5d8ba3")
	water.roughness=0.08
	water.metallic=0.25
	water.normal_enabled=true
	water.normal_texture=Real.tex("rock_04","nor")
	water.normal_scale=0.5
	water.uv1_scale=Vector3(14,26,1)
	floor_plane(w,o,Vector2(20,110),water,-0.35)
	w.solid(o+Vector3(0,-1.6,0),Vector3(40,0.4,120))
	var log_ := Real.mat("oak_veneer_01",{"tint":"#b98d5c","scale":1.6})
	for q in RAFTS:
		var c: Vector3=o+Vector3(q[0].x,0.35,q[0].y)
		w.solid(c,Vector3(q[1].x,0.3,q[1].y))
		StoryProps.put(w,"war","Raft",c+Vector3(0,-0.15,0),0.0,Vector3(q[1].x/6.0,1,q[1].y/12.0))
	for z in [22.5,7.0]:
		w.solid(o+Vector3(0,0.4,z),Vector3(2.6,0.2,4.6))
		w.block(o+Vector3(0,0.42,z),Vector3(2.6,0.14,4.5),log_)
	for q in [[Vector3(-1.8,0.5,33),"c1"],[Vector3(1.2,0.5,14),"c2"],[Vector3(-1.4,0.5,-3),"c3"]]: crates(o+q[0],q[1],3)
	bags(w,o+Vector3(0.4,0.5,27.5),2.7)
	bags(w,o+Vector3(-0.8,0.5,12),2.7)
	bags(w,o+Vector3(0.8,0.5,-8),3.6)
	# the banks: skirting board one side, books and boxes the other
	var board := Real.mat("white_planks_clean",{"tint":"#d8d0c2","scale":6.0})
	w.block(o+Vector3(-17.5,4,0),Vector3(1,14,220),board)
	w.block(o+Vector3(17.5,1.0,0),Vector3(1,4,220),board)
	var bank := []
	var rng := RandomNumberGenerator.new()
	rng.seed=12
	for k in 12:
		var clump: Node3D=w.group(o+Vector3(0,0,-96+k*16))
		var h := rng.randf_range(4,10)
		w.block(Vector3(21,h*0.5,0),Vector3(6,h,rng.randf_range(5,13)),Mats.plastic(["#3f5b78","#8a4b3c","#5d6b45","#7a6a8c"][k%4],{"rough":0.8,"clearcoat":0.0}),clump,0.2)
		w.block(Vector3(-16.8,2.0,0),Vector3(0.4,0.5,1.4),w.brass,clump)
		if k%3==0: w.mesh(Geo.sphere(0.9,10,7),Mats.plastic("#f0c52e"),Vector3(12.5*(1 if k%2 else -1),0.1,4),clump)
		bank.append(clump)
	w.site.canal={"o":o,"field":water,"loops":[[bank,192.0]],"speed":14.0,"uv":0.0,"scale":-9.0}

## [centre (x, z), size (x, z)]: ours in a row, theirs either side
const RAFTS := [[Vector2(0,30),Vector2(6.4,12)],[Vector2(0,15),Vector2(6.4,12)],[Vector2(0,-3),Vector2(6.4,16)],
	[Vector2(-11,18),Vector2(4.4,10)],[Vector2(11,6),Vector2(4.4,10)],[Vector2(-11,-12),Vector2(4.4,10)],[Vector2(11,-20),Vector2(4.4,10)],[Vector2(0,-30),Vector2(9,12)]]

# ------------------------------------------------------------------ chapter 12
## No Toy's Land: 170 metres of mud with somebody else's guns at the far end.
static func trench(w, o: Vector3) -> void:
	land(w,"trench",o,Real.mat("rock_04",{"tint":"#cdb08a","scale":3.0}))
	var concrete := Real.mat("concrete_pavers",{"tint":"#a9a59b","scale":2.0})
	for q in BUNKERS:
		var c: Vector3=o+Vector3(q.x,local_height("trench",q.x,q.y)-0.2,q.y)
		var id := "bunker%d"%int(q.y+100)
		for side in [-1,1]:
			hard(c+Vector3(side*2.4-0.3,0,-2),c+Vector3(side*2.4+0.3,2.4,2),concrete,id,"concrete",{"struct":id,"level":0,"bear":4.0})
		for k in 2: hard(c+Vector3(-2.1+k*2.1,0,-2.2),c+Vector3(0.0+k*2.1,2.4,-1.8),concrete,id,"concrete",{"struct":id,"level":0,"bear":2.1})
		hard(c+Vector3(-2.1,0,1.8),c+Vector3(2.1,1.0,2.2),concrete,id,"concrete",{"struct":id,"level":0,"bear":2.0})
		game.destruction.add_piece(c+Vector3(-3,2.4,-2.5),c+Vector3(3,2.9,2.5),concrete,"struct",id,"concrete",{"struct":id,"level":1})
	var rng := RandomNumberGenerator.new()
	rng.seed=1916
	for k in 26:
		var u := rng.randf_range(-19,19)
		var v := -78.0+k*6.2
		if absf(u-5.0*sin(v*0.085))<4.4: continue
		var p := o+Vector3(u,local_height("trench",u,v),v)
		if k%3==0: bags(w,p,4.5)
		elif k%3==1: prop(w,"Wire",p,rng.randf_range(-0.3,0.3))
		else: prop(w,"Wreck",p,rng.randf()*TAU,Vector3(2.0,1.2,2.0))
	for v in [70,48,22,-4,-30,-58]:
		var u := 5.0*sin(v*0.085)
		var p := o+Vector3(u,local_height("trench",u,v),v)
		w.block(p+Vector3(0,0.03,0),Vector3(2.0,0.08,3.0),w.wood)
		prop(w,"YardLamp",o+Vector3(u+4.6,local_height("trench",u+4.6,v),v))
	for x in [-9,0,9]: prop(w,"Mortar",o+Vector3(x,local_height("trench",x,-84),-84),0.0,Vector3(1.8,1.4,2.2))
	sign_post(w,o+Vector3(3,local_height("trench",3,88),88),"BROOKHOLLOW")

const BUNKERS := [Vector2(-11,44),Vector2(12,18),Vector2(-12,-14),Vector2(11,-46)]

## The supply line's viaduct. Eight spans, each its own structure, so it can come down behind you.
static func viaduct(w, o: Vector3) -> void:
	land(w,"viaduct",o,Real.mat("rock_04",{"tint":"#dcc6a2","scale":3.5}),2.0)
	floor_plane(w,o,Vector2(20,38),w.steel,-14.0).material_override=Mats.metal("#46718a",0.12)
	var brick := Real.mat("large_sandstone_blocks_01",{"scale":2.2,"tint":"#b99a78"})
	var deck := Real.mat("oak_veneer_01",{"tint":"#8a6b4e","scale":2.0})
	for k in 8:
		var id := "span%d"%k
		var z := o.z+37.1-k*10.6
		game.destruction.add_piece(Vector3(o.x-2,-15,z-1.2),Vector3(o.x+2,-1.0,z+1.2),brick,"struct",id,"wood",{"struct":id,"level":0,"tile":0.4})
		game.destruction.add_piece(Vector3(o.x-3.4,-1.0,z-1.8),Vector3(o.x+3.4,-0.45,z+1.8),brick,"struct",id,"wood",{"struct":id,"level":0,"tile":0.4})
		for i in 4: game.destruction.add_piece(Vector3(o.x-4.4+i*2.2,-0.45,z-5.3),Vector3(o.x-2.2+i*2.2,0.0,z+5.3),deck,"struct",id,"wood",{"struct":id,"level":0})
		for side in [-1,1]: game.destruction.add_piece(Vector3(o.x+side*4.3-0.12,0,z-5.3),Vector3(o.x+side*4.3+0.12,0.95,z+5.3),deck,"soft",id+"rail","wood",{"struct":id,"level":0})
		if k in [1,3,5]: bags(w,Vector3(o.x+(1.6 if k%4==1 else -1.6),0,z),2.7)
		if k in [2,4,6]: crates(Vector3(o.x+(2.2 if k%4 else -2.8),0,z+1),"v%d"%k,2)
	var rails := []
	for k in 25: if absi(k-12)>=4: rails.append(Transform3D(Basis(),o+Vector3(0,0,-144+k*12)))
	# the rails over the river belong to the spans and go down with them
	for k in 8:
		var bit := StoryProps.put(w,"war","Track",o+Vector3(0,0,37.1-k*10.6),0.0,Vector3(1,1,10.6/12.0))
		game.destruction.attach(bit,"span%d"%k,-1.0)
	MapProps.scatter(w,StoryProps.mesh("war","Track"),rails)
	for side in [-1,1]: floor_plane(w,o+Vector3(0,-0.02,side*121),Vector2(60,50),Real.mat("rock_04",{"tint":"#dcc6a2","scale":3.5}))
	# solid ground at both ends, and the charges' marks on three of the piers
	for q in [[Vector3(-10,0,54),"w1"],[Vector3(9,0,58),"w2"],[Vector3(-9,0,-54),"w3"],[Vector3(10,0,-58),"w4"]]: crates(o+q[0],q[1],4)
	for q in [Vector3(-6,0,50),Vector3(6,0,50),Vector3(-6,0,-52),Vector3(6,0,-52)]: prop(w,"YardLamp",o+q)
	prop(w,"Banner",o+Vector3(-7,0,-47))
	prop(w,"Banner",o+Vector3(7,0,-47))
	for q in FUEL:
		var c: Vector3=o+q
		game.destruction.add_piece(c+Vector3(-0.8,0,-0.8),c+Vector3(0.8,2.2,0.8),Mats.plastic("#c8322b",{"rough":0.35}),"hard","fuel%d"%int(q.z),"metal",{"round":0.25})
	sign_post(w,o+Vector3(3,0,68),"BROOKHOLLOW")

const FUEL := [Vector3(2.8,0,26),Vector3(-2.8,0,-4),Vector3(2.8,0,-34)]

# ------------------------------------------------------------------ chapter 13
static func chimney(id: String, p: Vector3, h: float) -> void:
	var brick := Real.mat("large_sandstone_blocks_01",{"scale":2.0,"tint":"#a65f4c"})
	var n := int(h/2.2)
	for k in n:
		var r := lerpf(1.7,1.15,float(k)/n)
		for side in 4:
			var d := Vector3(1,0,0).rotated(Vector3.UP,side*PI/2)
			var c := p+d*r*0.75+Vector3.UP*(k*2.2+1.1)
			var half := Vector3(r*0.25+absf(d.z)*r*0.75,1.1,r*0.25+absf(d.x)*r*0.75)
			hard(c-half,c+half,brick,id,"concrete",{"struct":id,"level":k,"bear":r*2.0,"tile":0.5})

## The factory's front yard: gatehouse, two halls, four chimneys and everything that keeps them warm.
static func yard(w, o: Vector3) -> void:
	level(w,"yard",o,Real.mat("asphalt_02",{"scale":4.0,"tint":"#8d8a88"}))
	house(w,"yard_gate","firestation",o.x+8.0,o.z+36,7.0,"#8f8a86","#b9322c")
	house(w,"yard_stores","store",o.x-1.0,o.z+14,9.6,"#7f7a78","#e9e6dd")
	house(w,"yard_paint","press",o.x+22.0,o.z-14,9.6,"#77716f","#b9322c")
	house(w,"yard_offices","store",o.x-1.0,o.z-34,12.6,"#8a8583","#e9e6dd")
	chimney("stack1",o+Vector3(-20,0,6),17.6)
	chimney("stack2",o+Vector3(-24,0,-38),19.8)
	chimney("stack3",o+Vector3(8,0,-14),17.6)
	for q in TANKS:
		var c: Vector3=o+q
		var tank := Mats.metal("#c9cdd2",0.35)
		for k in 3: game.destruction.add_piece(c+Vector3(-1.4,k*1.3,-1.4),c+Vector3(1.4,k*1.3+1.28,1.4),tank if k!=1 else Mats.plastic("#c8322b",{"rough":0.35}),"hard","tank%d"%int(q.z),"metal",{"round":0.35,"rests":k>0})
	for q in [[Vector3(-4,0,44),4.5],[Vector3(5,0,34),4.5],[Vector3(-6,0,22),5.4],[Vector3(3,0,8),4.5],[Vector3(-5,0,-8),5.4],[Vector3(3,0,-24),4.5],[Vector3(-6,0,-38),5.4]]: bags(w,o+q[0],q[1])
	for q in [[Vector3(20,0,44),"y1"],[Vector3(-6,0,32),"y2"],[Vector3(8,0,20),"y3"],[Vector3(-8,0,0),"y4"],[Vector3(6,0,-32),"y5"],[Vector3(-4,0,-50),"y6"]]: crates(o+q[0],q[1],4)
	for q in [Vector3(10,0,50),Vector3(-26,0,20),Vector3(9,0,2),Vector3(-6,0,-24),Vector3(8,0,-46)]:
		prop(w,"YardLamp",o+q)
		w.lamp(o+q+Vector3.UP*4.6,"#ffb46a",13,1.9)
	for z in [52,16,-20,-52]: prop(w,"Banner",o+Vector3(-9 if z%8 else 9,0,z),0.0)
	# the doors to the assembly line
	w.block(o+Vector3(0,3.4,-59.5),Vector3(12,6.8,1.0),Real.mat("metal_plate",{"metal":0.5,"scale":2.0}))
	w.sign_at("ASSEMBLY",o+Vector3(0,5.4,-58.9),0.016)
	w.lamp(o+Vector3(0,5,-55),"#ff6a4a",14,2.4)
	sign_post(w,o+Vector3(3,0,58),"TOY CITY")

const TANKS := [Vector3(4,0,28),Vector3(-9,0,-2),Vector3(5,0,-40)]

## The assembly line: belts that drag you, presses that don't look first.
const BELTS := [[Vector2(-9,0),Vector2(2.6,58),Vector3(0,0,3.6)],[Vector2(0,0),Vector2(2.6,58),Vector3(0,0,-3.6)],[Vector2(9,0),Vector2(2.6,58),Vector3(0,0,3.6)]]
const PRESSES := [Vector3(-9,0,38),Vector3(0,0,30),Vector3(9,0,22),Vector3(-9,0,10),Vector3(0,0,2),Vector3(9,0,-8),Vector3(-9,0,-20),Vector3(0,0,-28),Vector3(9,0,-38)]
const PRESS_EVERY := 4.4
static func line(w, o: Vector3) -> void:
	level(w,"line",o,Real.mat("metal_plate",{"metal":0.35,"scale":2.5,"tint":"#7d7a80"}))
	var wall := Real.mat("large_sandstone_blocks_01",{"scale":2.4,"tint":"#7a5a50"})
	for side in [-1,1]:
		w.block(o+Vector3(side*19.6,6,0),Vector3(0.8,12,128),wall)
		w.block(o+Vector3(0,6,side*63.6),Vector3(40,12,0.8),wall)
	w.block(o+Vector3(0,12.2,0),Vector3(41,0.4,129),Real.mat("tarred_gravel",{"scale":4.0,"tint":"#5a565c"}))
	for k in 9: w.block(o+Vector3(0,11.2,-56+k*14),Vector3(39,0.5,0.5),w.steel)
	var belts := []
	for q in BELTS:
		for k in 10: belts.append(Transform3D(Basis() if q[2].z>0 else Basis(Vector3.UP,PI),o+Vector3(q[0].x,0,-52.2+k*11.6)))
	MapProps.scatter(w,StoryProps.mesh("war","Belt"),belts)
	w.site.press=[]
	for k in PRESSES.size():
		var p: Vector3=o+PRESSES[k]
		StoryProps.put(w,"war","PressFrame",p)
		for side in [-1,1]: w.solid(p+Vector3(side*2.95,3,0),Vector3(0.7,6,2.2))
		var head := StoryProps.put(w,"war","PressHead",p+Vector3.UP*3.3)
		var ring: MeshInstance3D=w.mesh(Geo.torus(1.9,0.08,6,36),w.ember,p+Vector3.UP*0.2)
		ring.rotation.x=PI/2
		ring.hide()
		w.site.press.append({"at":p,"head":head,"ring":ring,"t":k*1.37,"y0":p.y+0.25,"hit":false})
	# half-finished toys, control booths of glass, and things to hide behind
	for q in [[Vector3(-4.5,0,46),"l1"],[Vector3(4.5,0,36),"l2"],[Vector3(-4.5,0,20),"l3"],[Vector3(4.5,0,8),"l4"],[Vector3(-4.5,0,-4),"l5"],[Vector3(4.5,0,-18),"l6"],[Vector3(-4.5,0,-34),"l7"],[Vector3(4.5,0,-48),"l8"],[Vector3(-14.5,0,28),"l9"],[Vector3(14.5,0,-26),"l10"]]: crates(o+q[0]-Vector3(0.5,0,0),q[1],3)
	for q in [Vector3(-15.5,0,2),Vector3(15.5,0,14)]:
		var c: Vector3 = o+q
		for side in [-1,1]:
			game.destruction.add_piece(c+Vector3(side*2.4-0.05,0.9,-3),c+Vector3(side*2.4+0.05,2.8,3),Mats.translucent("#bfe3f5",0.35),"glass","booth%d"%int(q.x),"glass",{})
			hard(c+Vector3(side*2.4-0.15,0,-3),c+Vector3(side*2.4+0.15,0.9,3),wall,"boothw%d"%int(q.x))
		w.block(c+Vector3(0,0.55,0),Vector3(1.4,1.1,3.0),w.steel)
		w.solid(c+Vector3(0,0.55,0),Vector3(1.4,1.1,3.0))
	for k in 6:
		for x in [-12.0,12.0]: w.lamp(o+Vector3(x*(1 if k%2 else -1),7.5,-50+k*20),"#ffb98a" if k%3 else "#ff6a4a",19,2.2)
	for z in [40,0,-40]: prop(w,"Banner",o+Vector3(18.6,0,z),-PI/2)
	w.sign_at("CORE",o+Vector3(0,7.4,-62.9),0.02)

## The core: the furnace every returned toy goes into, a ring of gantries round it, and the roof on six pillars.
static func core(w, o: Vector3) -> void:
	level(w,"core",o,Real.mat("metal_plate",{"metal":0.35,"scale":2.5,"tint":"#6e666a"}))
	var wall := Real.mat("large_sandstone_blocks_01",{"scale":2.4,"tint":"#6a4a42"})
	for side in [-1,1]:
		w.block(o+Vector3(side*27.6,8,0),Vector3(0.8,16,68),wall)
		w.block(o+Vector3(0,8,side*33.6),Vector3(56,16,0.8),wall)
	StoryProps.put(w,"war","Furnace",o+Vector3(0,0,-20))
	w.solid(o+Vector3(0,5,-20),Vector3(9.0,10,9.0))
	w.lamp(o+Vector3(0,3.4,-13.5),"#ff7a34",24,5.0)
	w.lamp(o+Vector3(0,12,-20),"#ff7a34",26,3.0)
	var plate := Real.mat("metal_plate",{"metal":0.4,"scale":1.6,"tint":"#8d8890"})
	# gantries four metres up; every panel of them can be shot out from under you
	for side in [-1,1]:
		for k in 8:
			var z := o.z+20-k*4.6
			game.destruction.add_piece(Vector3(o.x+side*18-2,4.0,z-2.3),Vector3(o.x+side*18+2,4.2,z+2.3),plate,"floor","gantry%d_%d"%[side,k/2],"metal",{})
			if k%2==0: hard(Vector3(o.x+side*20-0.2,0,z-0.2),Vector3(o.x+side*20+0.2,4.0,z+0.2),w.steel,"post%d_%d"%[side,k],"metal")
		var ramp: MeshInstance3D = w.block(o+Vector3(side*18,2.0,26.0),Vector3(3.2,0.25,9.0),plate)
		ramp.rotation.x=0.46
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size=Vector3(3.2,0.25,9.0)
		cs.shape=box
		w.colliders.add_child(cs)
		cs.position=o+Vector3(side*18,2.0,26.0)
		cs.rotation.x=0.46
	for k in PILLARS.size():
		var p: Vector3=o+PILLARS[k]
		var id := "pillar%d"%k
		for row in 5: hard(p+Vector3(-0.9,row*3.0,-0.9),p+Vector3(0.9,row*3.0+3.0,0.9),wall,id,"concrete",{"struct":id,"level":row,"bear":1.8,"tile":0.5})
	for q in [[Vector3(-9,0,14),"k1"],[Vector3(9,0,10),"k2"],[Vector3(-13,0,-6),"k3"],[Vector3(13,0,-10),"k4"],[Vector3(0,0,20),"k5"]]: crates(o+q[0],q[1],4)
	for q in [[Vector3(-4,0,6),4.5],[Vector3(5,0,-2),4.5]]: bags(w,o+q[0],q[1])
	for x in [-24,24]: prop(w,"Cage",o+Vector3(x,0,-26),0.0,Vector3(2.4,2.4,2.4))
	w.lamp(o+Vector3(-16,9,12),"#ffb08a",22,2.2)
	w.lamp(o+Vector3(16,9,12),"#ffb08a",22,2.2)

const PILLARS := [Vector3(-11,0,18),Vector3(11,0,18),Vector3(-11,0,2),Vector3(11,0,2),Vector3(-12,0,-14),Vector3(12,0,-14)]

# ------------------------------------------------------------------ hazards (campaign.gd, every frame while you're there)
static func hazards(c, site: String, o: Vector3, dt: float) -> void:
	var g=c.g
	var me: Actor=c.r.actor
	match site:
		"train":
			if me.alive and me.pos.y<0.7: overboard(c,"Off the train! Grab the ladder!")
		"canal":
			if me.alive and me.pos.y<-0.4: overboard(c,"In the drink! Back on the raft!")
			for u in c.units:
				if u.a.alive and u.a.pos.y<-0.4 and u.keep and not u.b.post: u.a.teleport(c.rally+Vector3(0,0.6,-3))
				elif u.a.alive and u.a.pos.y<-0.4: g.combat.apply_damage(u.a,null,999,false,u.a.pos,"block",Vector3.UP)
		"viaduct":
			if me.alive and me.pos.y<-5.0: overboard(c,"That was the edge. Try the middle.")
			for u in c.units:
				if u.a.alive and u.a.pos.y<-5.0: g.combat.apply_damage(u.a,null,999,false,u.a.pos,"block",Vector3.UP)
		"line":
			var all := [me]
			for u in c.units: all.append(u.a)
			for a in all:
				if not a.alive or not a.grounded: continue
				var u: float=a.pos.x-o.x
				var v: float=a.pos.z-o.z
				for b in BELTS:
					if absf(u-b[0].x)<b[1].x and absf(v-b[0].y)<b[1].y: a.pos+=a.cc_move(b[2]*dt)
			for p in c.r.world.site.press:
				var k := fmod(p.t,PRESS_EVERY)
				if k<1.0: p.hit=false
				if k>PRESS_EVERY-0.2 and not p.hit:
					p.hit=true
					if p.at.distance_to(me.pos)<26: g.audio.collapse_land(p.at)
					g.fx.explosion(p.at+Vector3.UP*0.3,Vector3.UP,["#c9c2b8","#8d8890","#ffb347"],true)
					for a in all:
						if a.alive and absf(a.pos.x-p.at.x)<1.9 and absf(a.pos.z-p.at.z)<1.3 and a.pos.y<2.5 and a.max_health<600.0: g.combat.apply_damage(a,null,85,false,a.pos,"block",Vector3.DOWN)
		"core":
			if me.alive and Vector2(me.pos.x-o.x,me.pos.z-o.z+20).length()<6.4: g.combat.apply_damage(me,null,16.0*dt,false,me.pos,"block",Vector3.UP)

static func overboard(c, text: String) -> void:
	c.g.combat.apply_damage(c.r.actor,null,25,false,c.r.actor.pos,"block",Vector3.UP)
	if not c.r.actor.alive: return
	c.r.actor.teleport(c.rally+Vector3.UP*0.5)
	c.r.fade_t=0.7
	c.r.say("Radio|"+text,2.6)
