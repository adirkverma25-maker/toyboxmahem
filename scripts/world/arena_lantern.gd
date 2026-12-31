extends RefCounted
## Lantern Hills. Blender assets are authored in metres with local +Z facing the plaza.
const KIT = preload("res://assets/lantern/festival.glb")
const BUILDINGS := {
	"silk": {"x0":14.0,"x1":25.0,"z0":-8.0,"z1":8.0,"roof":7.2,"arcade":"w","depth":3.0,
		"wall":"#f3dbb5","trim":"#842e21","floor":"#986130",
		"stairs":{"axis":"z","a":24.2,"bdir":1,"s":-3.0,"dir0":1},
		"doors":[["w",0.0,3.0,3.0],["n",19.5,2.0,2.8],["s",19.0,2.0,2.8]]},
	"tea": {"x0":-25.0,"x1":-14.0,"z0":-8.0,"z1":8.0,"roof":7.2,"arcade":"e","depth":3.0,
		"wall":"#f3dbb5","trim":"#344858","floor":"#986130",
		"stairs":{"axis":"z","a":-24.2,"bdir":-1,"s":3.0,"dir0":-1},
		"doors":[["e",0.0,3.0,3.0],["s",-19.5,2.0,2.8],["n",-19.0,2.0,2.8]]}
}
const VIEWS := [
	[Vector3(33.4,1.4,10),Vector3(35,2,-3)],
	[Vector3(-38,2,4),Vector3(-41,2,12)],
	[Vector3(43,10,26),Vector3(29,3,1)],
	[Vector3(34,30,33), Vector3(0,3,0)],
	[Vector3(-4,2.35,5.8), Vector3(2,3,-4)],
	[Vector3(0,5.9,-14), Vector3(0,8.9,-25)],
	[Vector3(10,3.5,-16), Vector3(23,9,-22)],
	[Vector3(-9,2,-6), Vector3(-14,3,2)],
	[Vector3(-9,4,.5), Vector3(3,3,0)],
	[Vector3(4,9.5,16), Vector3(0,8.8,25)],
	[Vector3(-24,8.3,5), Vector3(-19,8,22)],
	[Vector3(0,2,6), Vector3(0,4,-10)]
]
const PADS := [
	{"pos":Vector3(38,0,-5),"to":Vector3(22,7.2,-4)},
	{"pos":Vector3(-38,0,5),"to":Vector3(-22,7.2,4)},
	{"pos":Vector3(-10,0,3),"to":Vector3(-17,7.2,3)},
	{"pos":Vector3(10,0,-3),"to":Vector3(17,7.2,-3)},
	{"pos":Vector3(-13,0,-13),"to":Vector3(-5,6,-22)},
	{"pos":Vector3(13,0,13),"to":Vector3(5,6,22)}
]
const ZIPS := [
	{"a":Vector3(-16,8.2,-6),"b":Vector3(-5,7,-23)},
	{"a":Vector3(16,8.2,6),"b":Vector3(5,7,23)},
	{"a":Vector3(-16,8.2,6),"b":Vector3(-11,1.45,14)},
	{"a":Vector3(16,8.2,-6),"b":Vector3(11,1.45,-14)}
]

static func sites() -> Array:
	var h := []
	for p in [["North Shrine",0,-20],["Tea House",-19,0],["West Pagoda",-23,22],
			["South Shrine",0,20],["Silk Hall",19,0],["East Pagoda",23,-22],["Fountain Court",0,0]]:
		h.append({"name":p[0],"pos":Vector3(p[1],height(p[1],p[2]),p[2]),"radius":4.4,"height":4.5})
	return h

static func sectors() -> Array:
	var h := sites()
	var result := []
	for i in 6:
		result.append(Modes.sector(h[i],"NTWSKE"[i],["North","Tea","West","South","Silk","East"][i]))
	return result

static func height(x: float,z: float) -> float:
	# Long, walkable approaches on both sides of a level shrine terrace.
	if absf(x)>30:
		return -.55*(1-smoothstep(1.8,3.6,absf(absf(x)-34)))
	var r := Vector2(x,absf(z)-25).length()
	return clampf((17.0-r)*0.55,0.0,6.0)

var root: Node3D
var phys: Phys
var b: Builder
var meshes := {}
var draws := {}
var streams := []
var bamboo: MultiMesh
var lights := []
var roof := Mats.std("#28384a",0.56)
var red := Mats.std("#a02e21",0.43)
var wood := Real.mat("fine_grained_wood",{"scale":1.4,"tint":"#90553e"})
var stone := Real.mat("large_sandstone_blocks_01",{"scale":2.0,"tint":"#d0cabe"})
var brass := Mats.metal("#e6aa4a",0.43)

func place(id: String,p: Vector3,yaw := 0.0,s := 1.0) -> void:
	if not draws.has(id): draws[id]=[]
	draws[id].append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*s),p))

func instances() -> void:
	var sheet := KIT.instantiate()
	for child in sheet.get_children():
		if child is MeshInstance3D: meshes[str(child.name)]=MapProps.tune(child.mesh)
	var district := preload("res://assets/lantern/districts.glb").instantiate()
	for id in ["Grove","Fern"]: meshes[id]=MapProps.tune(district.get_node(id).mesh)
	district.free()
	for id in ["Stall","NorenIndigo","NorenMadder"]: meshes[id]=MapProps.mesh(id)
	for id in draws:
		var inst := MultiMeshInstance3D.new()
		inst.name=id
		var mm := MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=meshes[id]
		mm.instance_count=draws[id].size()
		for i in mm.instance_count: mm.set_instance_transform(i,draws[id][i])
		inst.multimesh=mm
		if id=="Grove": bamboo=mm
		root.add_child(inst)
	sheet.free()

func terrain() -> void:
	var grass := Real.mat("leafy_grass",{"scale":3.5,"tint":"#b2c578"})
	var paving := Real.mat("cobblestone_floor_01",{"scale":3.0,"tint":"#ddd2c9"})
	var faces := PackedVector3Array()
	var field := Geo.new()
	var paths := Geo.new()
	for x in range(-45,47):
		for z in range(-34,34):
			var p := Vector2(x+0.5,z+0.5).abs()
			var road := absf(p.x-39)<1.5 or p.length()<9 or p.x<3 or p.y<4 or (absf(p.x-21)<3 and p.y<24) or (absf(p.y-22)<2 and p.x>14)
			var mesh := paths if road else field
			for d in [Vector2i(0,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,1)]:
				var u: int=x+d.x
				var v: int=z+d.y
				var pt := Vector3(u,height(u,v),v)
				mesh.v.append(pt)
				mesh.n.append(Vector3(height(u-1,v)-height(u+1,v),2,height(u,v-1)-height(u,v+1)).normalized())
				mesh.uv.append(Vector2(u,v)/3)
				faces.append(pt)
	faces.reverse()
	phys.trimesh(faces,"stone")
	root.add_child(field.mesh_instance(grass))
	root.add_child(paths.mesh_instance(paving))
	b.box([-45,-2,-34],[47,-.6,34],wood,"")
	for sign_ in [-1,1]:
		phys.box(Vector3(1+46.5*sign_,15,0),Vector3(.5,18,35),"wood")
		phys.box(Vector3(1,15,34.5*sign_),Vector3(47,18,.5),"wood")
		for i in range(-45,47):
			var y := height(i+.5,34)
			b.box([i,-1,33.8*sign_-.2],[i+1,y+.9,33.8*sign_+.2],stone,"stone")
			b.box([i,y+.9,33.8*sign_-.35],[i+1,y+1.08,33.8*sign_+.35],roof,"")
		b.box([1+45.8*sign_-.2,0,-34],[1+45.8*sign_+.2,1,34],stone,"stone")
		b.box([1+45.8*sign_-.35,1,-34],[1+45.8*sign_+.35,1.17,34],roof,"")
	var sky := Weather.painted_sky(Mats.basic("#ffffff",Nature.tex("sky_valley.jpg"),false,true))
	root.add_child(Geo.cylinder(70,70,80,64,1,true).mesh_instance(sky,Vector3(0,20,0),Basis(),false))
	root.add_child(Geo.circle(70,64).mesh_instance(Weather.painted_sky(Mats.basic("#3d73bd",null,false,true)),Vector3(0,60,0),Basis(Vector3.RIGHT,PI/2),false))

func lantern_light(p: Vector3) -> void:
	lights.append(ArenaBedroom.omni(root,"#ff9245",5,6,1.4,p))

func hill(side: int) -> void:
	var center := Vector3(0,6,side*25)
	place("Sanctuary",center,PI if side>0 else 0.0)
	for x in [-2.7,2.7]:
		for z in [-2.7,2.7]: phys.cylinder(center+Vector3(x,1.8,z),1.8,.25,"wood")
		phys.box(center+Vector3(x,.32,0),Vector3(.11,.35,2.7),"wood")
	phys.box(center+Vector3(0,1.5,side*2.7),Vector3(2.7,1.5,.12),"wood")
	phys.box(center+Vector3(0,3.67,0),Vector3(4.8,.18,4.05),"wood")
	lantern_light(center-Vector3(0,-2.2,side*3))
	for z in [10,18]:
		var foot := Vector3(0,height(0,z),side*z)
		place("Torii",foot,PI if side>0 else 0.0)
		for x in [-2.58,2.58]: phys.cylinder(foot+Vector3(x,2.7,0),2.8,.23,"wood")
		phys.box(foot+Vector3(0,5,0),Vector3(3.8,.72,.27),"wood")
	for i in 22:
		var z := 8.25+i*.5
		var y := height(0,z)
		b.box([-2,y-.26,side*z-.25],[2,y+.11,side*z+.25],stone,"")
	for x in [-3.65,3.65]:
		for z in [8,12,16,20,28]:
			var p := Vector3(x,height(x,z),z*side)
			place("Toro",p,0,.8)
			phys.cylinder(p+Vector3.UP,1.1,.28,"stone")
	lantern_light(Vector3(0,3,side*10))
	var tower := Vector3(-side*23,0,side*22)
	place("Pagoda",tower)
	for x in [-2.32,2.32]:
		for z in [-2.32,2.32]: phys.cylinder(tower+Vector3(x,1.8,z),1.8,.24,"wood")
	for i in 5:
		var w := 3.95-.305*i
		phys.box(tower+Vector3.UP*(3.56+3.16*i),Vector3(w,.17,w),"wood")
		if i<4: phys.box(tower+Vector3.UP*(5.14+3.16*i),Vector3(w-1.85,1.55,w-1.85),"wood")

func street(side: int) -> void:
	var key := "silk" if side>0 else "tea"
	ArenaToyCity._building(b,root,BUILDINGS[key],key,lights)
	for y in [3.6,7.2]:
		b.begin(key,y)
		for x in [14,25]:
			b.obox([side*x,y-.17,0],[2.4,.16,17.8],Basis(Vector3.BACK,.27 if x==14 else -.27),roof,"")
			for z in range(-8,9,2):
				b.box([x*side-.11,y-3.55,z-.1],[x*side+.11,y-.15,z+.1],red,"")
		for z in [-8,8]:
			b.box([side*19.5-6,y-.2,z-.66],[side*19.5+6,y+.03,z+.66],roof,"")
		b.end()
	# Lanterns hang on freestanding poles, so collapsing a shop does not leave floating decorations.
	for z in [-8,8]:
		b.cyl([side*12,0,z],.115,5,wood,"wood",8)
	for j in range(-8,8):
		var y := 4+.015*j*j
		var end := 4+.015*(j+1)*(j+1)
		b.slab([side*12,y,j],[side*12,end,j+1],.058,.058,roof,"")
		if j%2==0: place("Chochin",Vector3(side*12,y-.5,j))
	lantern_light(Vector3(side*12,3.4,0))
	for z in [-14.8,14.0]:
		for i in range(5):
			var x: float = (17+i*1.6)*side
			b.breakable_box([x-.8,0,z-.16],[x+.8,1.85,z+.16],stone,"hard","garden")

	for z in [-6,6]:
		for i in 2:
			var x := side*(7.6+i*1.4)
			b.breakable_box([x-.66,0,z-.65],[x+.66,1.22,z+.65],wood,"soft","chests","wood",{"round":.06})

func grove() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed=1647
	for side in [-1,1]:
		for pair in [[6,8],[-6,8],[9,18],[-9,20],[8,27],[-8,28],
				[16,24],[20,29],[28,25],[30,13],[29,3],[30,-6],[27,-12],[16,-11],[-28,29],[-30,18]]:
			var x: float=pair[0]*side
			var z: float=pair[1]*side
			var p := Vector3(x,height(x,z),z)
			var scale := rng.randf_range(.72,1.09)
			place("Sakura%d"%rng.randi_range(0,1),p,rng.randf()*TAU,scale)
			phys.cylinder(p+Vector3.UP*1.48,1.75,.38*scale,"wood")

func fountain() -> void:
	var water: Material = Nature.water({"deep":"#134048","sky":"#c3d3d8","caustic":0.5,"clear":0.6,"chop":0.34})
	var spray := Mats.translucent("#dcebee",.55)
	b.cyl([0,0,0],2.85,.52,stone,"stone",32)
	b.cyl([0,.52,0],2.61,.06,water,"",40)
	for tier in 2:
		var y := .58+tier*1.08
		var r := 1.54-tier*.64
		b.cyl([0,y,0],.36,.74,stone,"stone",16,.24)
		b.cyl([0,y+.74,0],.42,.31,stone,"stone",24,r)
		b.cyl([0,y+1.05,0],r,.06,brass,"",32)
		b.cyl([0,y+1.11,0],r*.95,.045,water,"",32)
		for i in 12:
			var a := TAU*i/12
			var stream := Vector3(cos(a)*r,y+1.12,sin(a)*r)
			for k in 6:
				var p := stream+Vector3(cos(a)*.108*k,-.03*k*k,sin(a)*.108*k)
				var q := stream+Vector3(cos(a)*.108*(k+1),-.03*(k+1)*(k+1),sin(a)*.108*(k+1))
				b.geo(Geo.cylinder(.036,.04,p.distance_to(q),6),spray,[(p.x+q.x)/2,(p.y+q.y)/2,(p.z+q.z)/2],Traversal._y_to((q-p).normalized()))
	b.geo(Geo.sphere(.34,20,12),brass,[0,3.09,0])
	for r in [3.35,6.4,6.6]:
		b.geo(Geo.torus(r,.046,5,80),brass,[0,.04,0],Basis(Vector3.RIGHT,PI/2))

static func build(parent: Node3D,physics: Phys) -> Dictionary:
	var scene = new()
	return scene.assemble(parent,physics)

func assemble(parent: Node3D,physics: Phys) -> Dictionary:
	root=parent
	phys=physics
	var batch := Batcher.new()
	b=Builder.new(batch,phys)
	terrain()
	for side in [-1,1]:
		hill(side)
		street(side)
		river(side)
	grove()
	fountain()
	instances()
	batch.build(root)
	Nature.grass(root,Rect2(-44,-33,90,66),5200,.55,func(x: float,z: float) -> float:
		var p := Vector2(x,z).abs()
		if absf(p.x-39)<1.8 or p.length()<9.4 or p.x<3.4 or p.y<4.4 or (absf(p.x-21)<3.4 and p.y<24.4) or (absf(p.y-22)<2.4 and p.x>13.6) or absf(p.x-34)<3.2: return NAN
		var y := height(x,z)
		return y if absf(y-height(x+.6,z))<.4 and absf(y-height(x,z+.6))<.4 else NAN,Color(.56,.72,.36))
	for s in [-1,1]:
		Nature.mist(root,[Vector3(s*34,.35,-33),Vector3(s*34,.35,0),Vector3(s*34,.35,33)],8.0,"#e6e2dc",.30)
	var direction := Vector3(.67,-.74,.42).normalized()
	var sun := Lighting.sun(root,"#ffe6b9",4.6,direction,73)
	var pickups := [["turbo",4,0,3],["turbo",-4,0,3],["power",0,30,8],["infinite",0,-30,8]]
	for s in [-1,1]:
		pickups.append_array([["shield",s*17,0,9],["health",s*19,2,2.5],["health",s*23,-22*s,2.5],["health",s*5,23*s,8],["health",s*25,19*s,3],["health",s*8,0,2.5]])
	var zones := []
	for side in [-1,1]:
		var x: float=side*39
		zones.append({"name":"Bamboo Wharf" if side>0 else "River Market","min":[x-8,-34],"max":[x+8,34],"ambience":"brook"})
		pickups.append(["health",x,0,3])
	for h in sites():
		var p: Vector3=h.pos
		zones.append({"name":h.name,"min":[p.x-8,p.z-8],"max":[p.x+8,p.z+8],"ambience":"brick"})
	zones.append({"name":"Lantern Hills","min":[-34,-34],"max":[34,34],"ambience":"brook"})
	return {"root":root,"bamboo":bamboo,"streams":streams,"zones":zones,"pickup_probes":pickups,"animated":[],"sun":sun,"sun_dir":direction,
		"point_lights":lights,"loose_bricks":null,"bounds":AABB(Vector3(-45.2,-1,-34),Vector3(92,29,68))}

func river(side: int) -> void:
	var x := 34.0*side
	var water := ShaderMaterial.new()
	water.shader=preload("res://scripts/world/stream.gdshader")
	streams.append([water,side])
	b.box([x-2.72,-.59,-33.8],[x+2.72,-.17,33.8],water,"",{"cast":false})
	for z in [-19,0,19]:
		b.box([x-4,-.34,z-1.5],[x+4,.12,z+1.5],wood,"wood")
		for i in range(-7,8):
			b.box([x+i*.52-.25,.12,z-1.5],[x+i*.52+.25,.16,z+1.5],wood,"")
		for sign_ in [-1,1]:
			var edge: float=z+sign_*1.46
			b.box([x-3.7,.84,edge-.08],[x+3.7,.96,edge+.08],red,"wood")
			for j in range(-3,4,2):
				b.cyl([x+j,.1,edge],.115,1,red,"wood",8)
				b.cyl([x+j,1.1,edge],.135,.12,brass,"",8)
			place("Toro",Vector3(x+side*4,0,edge),0,.67)
		lantern_light(Vector3(x+side*4,1.8,z))
	var pine := Mats.std("#8a5a3c",.64) # debris colour; MapProps draws the pieces
	var fruit := [Mats.std("#ff852e",.42),Mats.std("#dd3750",.38),Mats.std("#99b653",.39)]
	for z in [-21,-10,10,21]:
		var cx := side*42.0
		place("Stall",Vector3(cx,0,z))
		for i in [-1,1]:
			for j in [-1,1]:
				phys.cylinder(Vector3(cx+i*2,1.65,z+j*2.9),1.65,.15,"wood")
			phys.box(Vector3(cx+i*1.45,3.7,z),Vector3(1.6,.115,3.9),"wood",Basis(Vector3.BACK,-.32*i))
			place("Chochin",Vector3(cx-side*2.42,2.56,z+i*2.3))
		for i in range(-2,3):
			var back := cx+side*2
			b.breakable_box([back-.11,0,z+i-.5],[back+.11,3.17,z+i+.5],pine,"soft","shutters","wood",
				{"model":[["Shutter",Transform3D(Basis(),Vector3(back,0,z+i))]]})
		b.breakable_box([cx-.83,0,z-1.48],[cx+.83,1.05,z+1.48],pine,"soft","counters","wood",
			{"model":[["Counter",Transform3D(Basis(),Vector3(cx,0,z))]]})
		# Dyed cloth shop curtains and three trays of fruit. Each tray falls
		# with the counter in the same destruction group.
		place("NorenIndigo" if z*side>0 else "NorenMadder",Vector3(cx-side*2.78,0,z),PI/2)
		for i in 3:
			var mid: float=z+i-.98
			b.breakable_box([cx-.72,1.05,mid-.42],[cx+.72,1.15,mid+.42],brass,"decor","counters","wood",
				{"rests":true,"model":[[["TrayOrange","TrayApple","TrayPear"][i],Transform3D(Basis(),Vector3(cx,1.05,mid))]]})
			for j in 4:
				var px := cx-.5+j*.33
				b.breakable_box([px-.16,1.15,mid-.16],[px+.16,1.47,mid+.16],fruit[i],"decor","counters","wood",
					{"rests":true,"model":[]}) # drawn with its tray
		lantern_light(Vector3(cx-side*1.8,2.7,z))
	var rng := RandomNumberGenerator.new()
	rng.seed=321+side
	for z in range(-32,33,2):
		if abs(z)<=2 or abs(abs(z)-19)<3: continue
		for bank in [30.7,37.2]:
			if abs(z+side*5)<2 and bank>33: continue
			var bx: float = side*bank
			if rng.randf()<.65:
				var scale := rng.randf_range(.77,1.33)
				place("Grove",Vector3(bx,-.13,z),rng.randf()*TAU,scale)
				phys.cylinder(Vector3(bx,1.65,z),1.8,.29,"wood")
			for k in 3:
				var px := bx+rng.randf_range(-.92,.92)
				var pz := z+rng.randf_range(-1,1)
				place("Fern",Vector3(px,height(px,pz),pz),rng.randf()*TAU,rng.randf_range(.54,1.16))
	for z in range(-33,34,3):
		place("Grove",Vector3(side*44.7,0,z),rng.randf()*TAU,1.4)
