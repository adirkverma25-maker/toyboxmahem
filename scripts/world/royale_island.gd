extends RefCounted
## Crossroads. The railway and river run the full length of the board.
const Lantern=preload("res://scripts/world/arena_lantern.gd")
const DISTRICTS=[
	["Carpet Woods",-48,-46,"dino"],["Brookhollow",0,-48,"brook"],["Lantern Hills",48,-46,"brook"],
	["Restored Reels",-49,0,"brick"],["Toy City",0,0,"garage"],["Bedroom Brawl",49,0,"bed"],
	["Railyard",-48,48,"garage"],["Backlot",0,48,"desk"],["Sandpit",49,48,"rug"]]
const VIEWS=[
	[Vector3(54,57,72),Vector3(-4,1,-8)],
	[Vector3(22,15,-20),Vector3(48,4,-46)],
	[Vector3(-31,16,23),Vector3(-46,2,44)],
	[Vector3(-60,4,-24),Vector3(-43,3,-50)],
	[Vector3(10,8,29),Vector3(46,3,47)]]
const PADS=[{"pos":Vector3(7,0,7),"to":Vector3(18,12,4)},{"pos":Vector3(-7,0,-10),"to":Vector3(-3,9,-18)},{"pos":Vector3(40,0,4),"to":Vector3(49,4,3)}]
const ZIPS=[{"a":Vector3(7,10,-16),"b":Vector3(15,13,-6)},{"a":Vector3(24,13,6),"b":Vector3(46,5,6)}]

static func definition() -> Dictionary:
	return {"id":"island","name":"Crossroads","loading":"Connecting nine districts","build":build,
		"ambient":func(_a,_p,_f,audio): return Wind.new(audio),
		"pads":PADS,"zips":ZIPS,"hillSites":[],"sectors":[],"homes":[],"highY":6.0,"blockDrops":false,
		"sky":{"background":"#96c6df","fog":["#c5d9cb",62.,228.],"env":.55,"exposure":.93,"hemi":["#ffe6bc","#648a72",.92],
		"daylight":{"fog":["#c8dddb",64.,234.],"power":1.04,"sun":"#ffe2af","hemi":["#fff0d5","#6e9881"]}},
		"menuCam":{"r":58.,"h":39.},"views":VIEWS,"ffaIntro":"Last toy standing"}

class Wind extends Node3D:
	var ambience_on:=false
	var audio
	var next:=5.
	func _init(a): audio=a
	func update(dt,_actors,_hurt,listener):
		next-=dt
		if next<0 and ambience_on:
			next=randf_range(6,12)
			audio.bird(listener+Vector3(8,6,4))
	func clear_blocks(): pass
	func block_drop(_n,_c): return []
	func start_sounds(): ambience_on=true
	func stop_sounds(): ambience_on=false
	func set_reduced_motion(_on): pass

static func river(z:float)->float:
	return lerpf(31.5,27.+3.*sin(z*.105),smoothstep(8.,23.,absf(z)))

static func height(x:float,z:float)->float:
	var bank:=absf(x-river(z))
	var hills:=smoothstep(32.,62.,-x)*smoothstep(20.,46.,-z)
	var dunes:=smoothstep(32.,48.,x)*smoothstep(20.,34.,z)
	return hills*(3.+2.*sin(x*.23)*cos(z*.17))+dunes*(1.+sin(x*.2)*sin(z*.3))-.68*(1.-smoothstep(1.8,3.8,bank))

static func terrain(root:Node3D,b:Builder):
	var land:=Geo.new()
	var water:=Geo.new()
	for z in range(-72,72):
		for x in range(-72,72):
			for corner in [Vector2i.ZERO,Vector2i.DOWN,Vector2i.RIGHT,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:
				var u:=x+int(corner.x)
				var v:=z+int(corner.y)
				land.v.append(Vector3(u,height(u,v),v))
				land.n.append(Vector3(height(u-1,v)-height(u+1,v),2,height(u,v-1)-height(u,v+1)).normalized())
				land.uv.append(Vector2(u,v)*.2)
		for c in [Vector2(-1,0),Vector2(-1,1),Vector2(1,0),Vector2(1,0),Vector2(-1,1),Vector2(1,1)]:
			water.v.append(Vector3(river(z+c.y)+c.x*3.35,-.16,z+c.y))
			water.n.append(Vector3.UP)
			water.uv.append(c)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://scripts/world/island.gdshader")
	root.add_child(land.mesh_instance(mat))
	var faces:=land.v.duplicate()
	faces.reverse()
	b.phys.trimesh(faces,"grass")
	root.add_child(water.mesh_instance(Mats.std("#39aaa9",.18)))
	var wood:=Mats.std("#855438")
	for z in [-51,-27,0,26,51]:
		var x:=river(z)
		b.box([x-5,-.45,z-2],[x+5,.12,z+2],wood,"wood")
		for i in range(-9,10):
			b.box([x+i*.51-.24,.12,z-2],[x+i*.51+.24,.16,z+2],wood,"")
		for d in [-1,1]:
			for i in [-4,-2,0,2,4]: b.cyl([x+i,0,z+1.9*d],.13,1.1,wood,"wood",8)
			b.box([x-4,.8,z+1.9*d-.1],[x+4,.93,z+1.9*d+.1],wood,"wood")
	for s in [-1,1]:
		b.phys.box(Vector3(72.5*s,12,0),Vector3(.5,25,73),"wood")
		b.phys.box(Vector3(0,12,72.5*s),Vector3(73,25,.5),"wood")
		b.box([72*s-.3,-4,-72],[72*s+.3,1,72],wood,"wood")
		b.box([-72,-4,72*s-.3],[72,1,72*s+.3],wood,"wood")
	b.box([-72,-6,-72],[72,-1,72],wood,"")
	root.add_child(Geo.cylinder(138,138,135,80,1,true).mesh_instance(Weather.painted_sky(Mats.basic("#ffffff",ArenaValley.backdrop_texture(),false,true)),Vector3(0,27,0),Basis(),false))

static func build(root:Node3D,phys:Phys)->Dictionary:
	var batch:=Batcher.new()
	var b:=Builder.new(batch,phys)
	b.use_models=true
	terrain(root,b)
	var wood:=Real.mat("fine_grained_wood",{"scale":2.,"tint":"#9e7056"})
	var stone:=Real.mat("large_sandstone_blocks_01",{"scale":2.,"tint":"#ffdfab"})
	var light:=Mats.glow("#ffe199",1.4)
	var lights:=[]
	for id in ["store","townhall","firestation","apartments","hotel"]:
		ArenaToyCity._building(b,root,ArenaToyCity.BUILDINGS[id],id,lights)
	var town:=Lantern.new()
	town.b=b
	town.root=root
	town.phys=phys
	town.fountain()
	for x in [-16,0,16]:
		for z in [-58,-39]:
			var cx:float=x+(-2 if z==-39 else 2)
			ArenaValley._cottage(b,{"x0":cx-4,"x1":cx+4,"z0":z-4,"z1":z+4,"ridge":"x","wall":"#ffedcf","roof":"#a34d30","door":["s" if z==-58 else "n",cx]},"brook%d_%d"%[x,z],wood)
	for x in [42,59]:
		var pt:=Vector3(x,0,-52)
		town.place("Pagoda",pt)
		for i in 5:
			var w:=3.95-.305*i
			phys.box(pt+Vector3.UP*(3.56+3.16*i),Vector3(w,.17,w),"wood")
			if i<4: phys.box(pt+Vector3.UP*(5.14+3.16*i),Vector3(w-1.85,1.55,w-1.85),"wood")
		for dx in [-2.32,2.32]:
			for dz in [-2.32,2.32]: phys.cylinder(pt+Vector3(dx,1.8,dz),1.8,.24,"wood")
	for z in [-31,-42,-61]:
		town.place("Torii",Vector3(50,0,z))
		for d in [-1,1]:
			b.cyl([50+d*2.58,0,z],.24,5.5,Mats.std("#b62d22"),"wood",8)
			town.place("Toro",Vector3(50+d*4,0,z))
		phys.box(Vector3(50,5,z),Vector3(3.8,.7,.27),"wood")
	var rng:=RandomNumberGenerator.new()
	rng.seed=466
	for i in 26:
		var p:=Vector3(rng.randf_range(35,68),0,rng.randf_range(-69,-24))
		if absf(p.x-50)<5 or absf(p.z+52)<5: continue
		town.place("Sakura%d"%(i%2),p,i*2.2)
		phys.cylinder(p+Vector3.UP*1.5,1.65,.38,"wood")
	for i in 85:
		var x:=rng.randf_range(-70,-33)
		var z:=rng.randf_range(-70,-23)
		var y:=height(x,z)
		ArenaRome._pine(b,[x,y-.3,z],rng.randf_range(.85,1.85),Mats.std(["#356352","#50763d","#729a4a"][i%3]),wood)
		for j in 3: town.place("Fern",Vector3(x+sin(i+j),y,z+cos(i+j)),j*2.4,1.3)
		if i%4==0:
			b.cyl([x+1,y,z],.13,1.15,wood,"",7)
			b.geo(Geo.sphere(.68,10,6).scale(1,.52,1),Mats.std("#d14a29"),[x+1,y+1.15,z])
	town.instances()
	for i in 12:
		var a:=i*TAU/12
		var c:=Vector3(-49,0,0)
		if i%3!=0:
			for j in 3: ArenaRome._ring_seg(b,c,a,a+TAU/12,9+j*1.3,10.3+j*1.3,0,1.1+j*1.05,stone,"stone")
		ArenaRome._column(b,[-49+cos(a)*15,0,sin(a)*15],6,.68,stone)
	ArenaRome._statue(b,[-49,0,0],0,stone,stone)
	for i in 6:
		var x:float=-65+i*6
		b.box([x,0,18],[x+1,7,20],stone,"stone")
		if i<5: ArenaRome._arch(b,"x",x+1,x+6,18,20,4,7,stone)
	# Oversized bed, studded fort and alphabet blocks.
	for x in [46,58]:
		for z in [-8,8]: b.box([x-.6,0,z-.6],[x+.6,3.4,z+.6],wood,"wood")
	b.box([45,2.8,-9],[59,3.3,9],wood,"wood")
	b.box([45,3.3,-9],[59,4,9],Mats.std("#467cb8"),"plastic",{"round":.33})
	b.box([46,4,-8],[58,4.9,-4],Mats.std("#fff3cc"),"plastic",{"round":.4})
	b.slab([54,0,19],[54,4,9],4,.3,wood,"wood")
	for i in 12:
		var x:=39+int(i/4)*12
		var z:=(-17 if i%4<2 else 16)+i%2*3
		ArenaBedroom._letter_block(b,[x,1.45,z],2.9,["#cc304c","#eeb531","#47a78d"][i%3],"TOYS"[i%4],i*.07)
	for z in [-15,-5,5,15]: b.breakable_brick([64,0,z-3],[67,2.1,z+3],"#e14439","soft","fort")
	var tracks:=[]
	for i in 12: tracks.append(Transform3D(Basis(),Vector3(-28,.04,-66+i*12)))
	for i in 4: tracks.append(Transform3D(Basis(),Vector3(-45,.04,30+i*12)))
	MapProps.scatter(root,StoryProps.mesh("war","Track"),tracks)
	for pt in [Vector3(-28,0,-32),Vector3(-45,0,40)]:
		StoryProps.put(root,"war","Engine",pt)
		phys.box(pt+Vector3(0,2.6,-1.6),Vector3(1.8,2.3,6),"metal")
		phys.box(pt+Vector3(0,.68,6.4),Vector3(2,.68,1.6),"metal")
	for x in [-59,-36]:
		for z in [30,52]:
			b.box([x-3,0,z-7],[x+3,3.6,z+7],Mats.std("#b65239" if x==-59 else "#3f7882"),"metal")
			for i in 9: b.box([x-3.1,.1,z-6+i*1.5],[x+3.1,3.5,z-5.86+i*1.5],wood,"")
	StoryProps.put(root,"reels","Screen",Vector3(0,0,62),PI)
	phys.box(Vector3(0,6,62),Vector3(11,6,.45),"wood")
	for x in [-17,17]:
		StoryProps.put(root,"reels","Tower",Vector3(x,0,49))
		phys.box(Vector3(x,4,49),Vector3(1.55,4,1.55),"metal")
	for z in [36,44,52]:
		for x in [-9,8]: ArenaBedroom._add_car(b,[x,0,z],.28,"#e74946" if z==44 else "#349bb1")
	for i in 12:
		var angle:=i*TAU/12
		var x:=50+cos(angle)*13
		var z:=48+sin(angle)*13
		b.cyl([x,-.3,z],2.55,8,stone,"stone",12,2.05)
		for k in 6:
			var dx:=x+cos(k*TAU/6)*1.7
			var dz:=z+sin(k*TAU/6)*1.7
			b.box([dx-.46,7.7,dz-.46],[dx+.46,8.65,dz+.46],stone,"stone")
	b.obox([50,9,48],[1,18,1],Basis(Vector3.BACK,-.38),wood,"wood")
	b.obox([47,3,48],[6,5,1],Basis(Vector3.BACK,-.38),Mats.plastic("#e44121"),"plastic",.35)
	for i in 55:
		var x:=rng.randf_range(-68,68)
		var z:=rng.randf_range(-68,68)
		if absf(x-river(z))<4.5 or absf(x+28)<3 or maxf(absf(x),absf(z))<26: continue
		if absf(z)<4 or absf(x)<4 or (x>32 and z>25): continue
		if absf(absf(z)-25)<5 or absf(x)>66 or absf(z)>65:
			ArenaToyCity._tree(b,[x,height(x,z),z],1.3,Mats.std("#599043"))
	for i in 18:
		var z:=i*8.-68
		b.model("Lamp",Vector3(-31,0,z))
		if i%3==0: b.breakable_brick([-23,0,z-1],[-20,1.6,z+1],"#ecaa38","soft","freight")
	# Break up the long sight lines at district borders, leaving the bridges clear.
	var shale:=Mats.std("#817969")
	var moss:=Mats.std("#728846")
	for pos in [Vector2(-36,-21),Vector2(-61,-19),Vector2(11,-27),Vector2(-12,-28),Vector2(36,-24),Vector2(37,22),Vector2(-9,29),Vector2(14,28),Vector2(17,-12),Vector2(38,57),Vector2(-53,65)]:
		for i in 3:
			var x:float=pos.x+i*1.65
			var z:float=pos.y+sin(i*4.)
			var h:=1.15+.74*sin(i*1.8)
			ArenaValley._boulder(b,shale if i!=2 else moss,x,z,height(x,z)+h,Vector3(1.58,h*1.25,1.27),i,i*3.1)
	# Layer low poly trees and crags beyond the wooden rim so roads meet a skyline.
	for i in 136:
		var side:=Basis(Vector3.UP,floori(i/34)*PI*.5)
		var at:=side*Vector3(i%34*5.-83.,0.,rng.randf_range(80,87))
		var h:=rng.randf_range(4,11)
		b.geo(Geo.icosahedron(1.,1).scale(9,h,7),shale if i%3==0 else moss,[at.x,-2,at.z])
		for j in 2:
			var size_:=rng.randf_range(2.,4.)
			b.geo(Geo.cylinder(.05,size_,size_*3.,8),Mats.std(["#2b6557","#417363","#608454"][i%3]),[at.x+j*3,h+size_*.55,at.z])
	b.build_models(root)
	b.build_studs(root)
	batch.build(root)
	var sun_dir:=Vector3(.52,-.81,.31).normalized()
	var zones:=[]
	for d in DISTRICTS:
		zones.append({"name":d[0],"min":[d[1]-24,d[2]-24],"max":[d[1]+24,d[2]+24],"ambience":d[3]})
	zones.append({"name":"Crossroads","min":[-73,-73],"max":[73,73],"ambience":"brook"})
	return {"root":root,"zones":zones,"pickup_probes":[],"animated":[],"sun":Lighting.sun(root,"#ffeaca",3.85,sun_dir,115),"sun_dir":sun_dir,"point_lights":lights,"loose_bricks":null,"bounds":AABB(Vector3(-72,-1,-72),Vector3(144,34,144))}
