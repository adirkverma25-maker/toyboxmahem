extends Node3D
## One life per seat. The island, loot and circle belong to this round only.
const GUNS=["atm","foamFury","rapidRascal","brickbreaker","ranger","bubbleBlaster","repeater","starlightZapper","slugger","walloper","tumbleweed"]
const POWERS=["dash","shield","cloak","grapple","burst"]
const TOOLS=["fragGrenade","turret","healthInfuser","pyroGrenade","explosiveMine","flashbang","smokeBomb","launchPad"]
const COLORS=["#ffbf36","#64f1ee","#cb9aff","#77ec86"]
const RADII=[105.,64.,41.,24.,12.,4.,0.]
const STEP=36.
var g
var crates:=[]
var starts:=[]
var radius:=105.
var centre:=Vector2.ZERO
var target:=Vector2.ZERO
var final_point:=Vector2.ZERO
var stage:=-1
var elapsed:=0.
var grace:=0.
var remaining:=20
var next_tick:=0.
var wall:MeshInstance3D
var radar:Radar
var chest:Mesh
var marker:Mesh
var opened:=0

func setup(game):
	g=game
	var valid:Array=g.nav.nodes.filter(func(n): return n.open>=6 and absf(n.pos.x)<68 and absf(n.pos.z)<68 and absf(n.pos.y-Maps.Island.height(n.pos.x,n.pos.z))<.32 and g.nav.node_open(n.id))
	# Seed a shuffled five by four grid with the closest open ground.
	for row in 4:
		for col in 5:
			var p:=Vector3(-56+28*col+randf_range(-4,4),0,-53+35*row+randf_range(-5,5))
			var best:=INF
			var spot:=Vector3.ZERO
			for n in valid:
				var d:float=n.pos.distance_squared_to(p)
				if d<best and starts.all(func(v):return v.distance_squared_to(n.pos)>225):
					best=d
					spot=n.pos
			starts.append(spot)
	starts.shuffle()
	var final_spots:Array=valid.filter(func(n):return n.pos.length()<31 and absf(n.pos.y)<.2)
	var pick:Vector3=final_spots.pick_random().pos
	final_point=flat(pick)
	chest=chest_mesh()
	marker=Geo.icosahedron(.28,1).to_mesh(Mats.glow("#ffe68a",1.7))
	valid.shuffle()
	for n in valid:
		if crates.size()>=90: break
		if starts.any(func(s):return s.distance_squared_to(n.pos)<6): continue
		if crates.any(func(c):return c.p.distance_squared_to(n.pos)<105): continue
		add_crate(n.pos)
	var shell:=CylinderMesh.new()
	shell.top_radius=1
	shell.bottom_radius=1
	shell.height=45
	shell.cap_top=false
	shell.cap_bottom=false
	shell.radial_segments=128
	var veil:=StandardMaterial3D.new()
	veil.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	veil.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	veil.cull_mode=BaseMaterial3D.CULL_DISABLED
	veil.albedo_color=Color(.46,.22,.95,.27)
	wall=MeshInstance3D.new()
	wall.mesh=shell
	wall.material_override=veil
	wall.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wall)
	wall.visible=false
	radar=Radar.new()
	radar.run=self
	radar.position=Vector2(20,20)
	radar.clip_contents=true
	radar.mouse_filter=Control.MOUSE_FILTER_IGNORE
	radar.size=Vector2(212,248)
	g.hud.panels.add_child(radar)

func dispose():
	radar.queue_free()
	queue_free()

static func flat(v:Vector3)->Vector2:
	return Vector2(v.x,v.z)

func chest_mesh()->Mesh:
	var mesh:=ArrayMesh.new()
	var brown:=Mats.std("#a65022",.55)
	var gold:=Mats.metal("#ffb534",.38)
	var lit:=Mats.glow("#fff199",1.6)
	var pieces:=[[Vector3(1.55,.88,1.1),Vector3(0,.45,0),brown],[Vector3(1.65,.3,1.18),Vector3(0,1,0),gold],[Vector3(1.61,.075,1.16),Vector3(0,.82,0),lit]]
	for s in [-1,1]:
		pieces.append([Vector3(.15,1.19,1.22),Vector3(s*.55,.6,0),gold])
		pieces.append([Vector3(.25,.32,.11),Vector3(0,.72,s*.58),lit])
	for part in pieces:
		var size_:Vector3=part[0]
		var m:=Geo.rounded_box(size_.x,size_.y,size_.z,2,.035).translate(part[1].x,part[1].y,part[1].z).to_mesh(part[2])
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,m.surface_get_arrays(0))
		mesh.surface_set_material(mesh.get_surface_count()-1,part[2])
	return mesh

func add_crate(pos:Vector3):
	var body:=MeshInstance3D.new()
	body.mesh=chest
	body.position=pos
	add_child(body)
	var gem:=MeshInstance3D.new()
	gem.mesh=marker
	gem.position.y=1.78
	gem.scale.y=1.6
	body.add_child(gem)
	crates.append({"p":pos,"body":body,"gem":gem,"item":"","kind":-1,"taken":false})

func nearest(a:Actor,limit:=3.1)->Dictionary:
	var best:Dictionary={}
	var d:=limit*limit
	for c in crates:
		if c.taken: continue
		var dist:float=a.pos.distance_squared_to(c.p)
		if dist<d and g.phys.los(a.eye_pos(),c.p+Vector3.UP*.7,true):
			best=c
			d=dist
	return best

func prompt(a:Actor)->String:
	var c:=nearest(a)
	if c.is_empty(): return ""
	var key:=GInput.action_name("revive")
	if c.kind<0: return key+"   Open crate"
	var replace:bool=(c.kind==0 and a.weapons[1]!=null) or (c.kind==1 and not a.abilities.is_empty()) or (c.kind==2 and a.gadget!="")
	return key+("   Swap for " if replace else "   Take ")+label(c)

func label(c:Dictionary)->String:
	match c.kind:
		0: return Cfg.WEAPONS[c.item].name
		1: return Cfg.ABILITIES[c.item].name
		2: return Cfg.GADGETS[c.item].name
	return "Med kit + ammo"

func open(c:Dictionary):
	if c.kind>=0: return
	opened+=1
	var roll:=randf()
	c.kind=0 if roll<.48 else (1 if roll<.68 else (2 if roll<.9 else 3))
	c.item=[GUNS,POWERS,TOOLS,["supply"]][c.kind].pick_random()
	c.body.mesh=Geo.box(1.55,.32,1.1).translate(0,.16,0).to_mesh(Mats.std("#684428"))
	c.gem.material_override=Mats.glow(COLORS[c.kind],1.35)
	var nameplate:=Label3D.new()
	nameplate.text=label(c)
	nameplate.font=UI.BOLD
	nameplate.font_size=44
	nameplate.outline_size=10
	nameplate.pixel_size=.009
	nameplate.position.y=2.45
	nameplate.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	nameplate.visibility_range_end=22
	c.body.add_child(nameplate)

func interact(a:Actor)->bool:
	var c:=nearest(a)
	if c.is_empty(): return false
	if c.kind<0:
		open(c)
		g.audio.ui_click()
	else:
		take(a,c)
	return true

func take(a:Actor,c:Dictionary):
	if c.taken or c.kind<0: return
	var bot=g.bot_by_actor.get(a)
	match c.kind:
		0:
			var slot:=1 if a.weapons[1]==null else a.slot
			for i in 2:
				if a.weapons[i] and a.weapons[i].id==c.item: slot=i
			a.weapon().cancel_reload()
			a.give_weapon(c.item,slot)
			a.slot=slot
			a.weapon().equip(g.time,.27)
			if bot: bot.set_model_weapon()
			else:
				g.player.set_hand(0,g.time)
				g.player.equip_current()
		1:
			if a.cloaked: a.end_cloak(g.time)
			a.abilities=[c.item]
		2:
			if not bot: g.player.set_hand(0,g.time)
			a.gadgets=[c.item,""]
			a.gadget_slot=0
		3:
			a.health=minf(a.max_health,a.health+70)
			for gun in a.weapons:
				if gun: gun.reserve=gun.cfg.reserve
	if not bot:
		g.hud.pickup(label(c),COLORS[c.kind])
		g.audio.weapon_switch()
	c.taken=true
	c.body.visible=false

func eliminate(a:Actor):
	a.respawn_at=-1
	if g.match_.places.has(a): return
	g.match_.places[a]=remaining
	remaining-=1

func patrol(a:Actor)->Vector3:
	var best:=INF
	var goal:=Vector3(target.x,0,target.y)
	for c in crates:
		if c.taken or flat(c.p).distance_to(target)>minf(radius,RADII[clampi(stage+1,1,6)]+8): continue
		var d:=a.pos.distance_squared_to(c.p)
		if d<best:
			best=d
			goal=c.p
	return goal

func update(dt:float):
	if g.match_.phase!="playing": return
	elapsed+=dt
	var phase:=mini(5,int(elapsed/STEP))
	if phase!=stage:
		stage=phase
		target=final_point*(1.-RADII[stage+1]/105.)
		g.hud.announce("Circle %d / 6"%(stage+1),"Reach the gold ring before the storm closes.",2.1)
	var t:=clampf((elapsed-STEP*stage-13.)/23.,0,1)
	radius=lerpf(RADII[stage],RADII[stage+1],t)
	centre=final_point*(1.-radius/105.)
	grace=maxf(0.,STEP*stage+13.-elapsed)
	wall.visible=radius>0
	wall.position=Vector3(centre.x,19,centre.y)
	wall.scale=Vector3(maxf(.1,radius),1,maxf(.1,radius))
	g.match_.time_left=maxf(0.,STEP*(stage+1)-elapsed)
	if elapsed>=next_tick:
		next_tick=elapsed+.5
		for a:Actor in g.actors:
			if not a.alive or remaining<=1: continue
			var dist:=flat(a.pos).distance_to(centre)
			if dist>radius or radius<=0:
				var dmg:float=[4,6,9,13,19,30][stage]
				a.last_damage_at=g.time
				a.health=maxf(0.,a.health-dmg)
				if a.is_player: g.player.on_damaged(dmg)
				if a.health<=0: g.combat._eliminate(a,null,"storm",false)
			if a.alive and not a.is_player:
				var c:=nearest(a)
				if not c.is_empty():
					open(c)
					take(a,c)
	radar.queue_redraw()
	if remaining<=1:
		var survivors:Array=g.actors.filter(func(a):return a.alive)
		var winner:Actor=survivors.front() if survivors.size() else g.match_.standings(g.actors)[0]
		g.match_.places[winner]=1
		g.match_._end(winner,"survival",g.time)
		g.on_match_event("end")

class Radar extends Control:
	var run
	func _draw():
		var origin:=Vector2(102,102)
		draw_rect(Rect2(0,0,204,248),Color("#10172aee"))
		draw_rect(Rect2(5,5,194,194),Color("#476960"))
		for d in Maps.Island.DISTRICTS:
			var p:=origin+Vector2(d[1],d[2])*1.29
			draw_circle(p,25,Color("#557a63"))
			draw_string(UI.BOLD,p-Vector2(31,-4),{"Toy City":"City","Carpet Woods":"Woods","Restored Reels":"Reels","Bedroom Brawl":"Bedroom","Lantern Hills":"Lantern"}.get(d[0],d[0]),HORIZONTAL_ALIGNMENT_CENTER,62,11,Color("#fff6d4"))
		draw_line(Vector2(66,6),Vector2(66,198),Color("#302736"),3)
		for i in range(-72,72,3):
			draw_line(origin+Vector2(Maps.Island.river(i),i)*1.29,origin+Vector2(Maps.Island.river(i+3),i+3)*1.29,Color("#68c7ed"),4)
		if run.stage<0: return
		draw_arc(origin+run.centre*1.29,run.radius*1.29,0,TAU,96,Color("#da96ff"),2,true)
		draw_arc(origin+run.target*1.29,maxf(2,RADII[run.stage+1]*1.29),0,TAU,96,UI.SUN,2,true)
		var a:Actor=run.g.player.spectating if run.g.player.spectating else run.g.player.actor
		var here:=Vector2(a.pos.x,a.pos.z)
		for box in run.crates:
			if not box.taken and box.p.distance_to(a.pos)<20: draw_circle(origin+Vector2(box.p.x,box.p.z)*1.29,2.6,UI.SUN)
		var pt:=origin+here*1.29
		var dir:=Vector2(-sin(a.yaw),-cos(a.yaw))
		draw_colored_polygon(PackedVector2Array([pt+dir*10,pt-dir*6+dir.orthogonal()*5,pt-dir*6-dir.orthogonal()*5]),Color.WHITE)
		var danger:bool=here.distance_to(run.centre)>run.radius
		var msg:String="STORM • MOVE IN" if danger else ("CLOSES IN %ds"%ceili(run.grace) if run.grace>0 else "CLOSING")
		draw_rect(Rect2(0,200,204,48),Color("#10172a"))
		draw_string(UI.BOLD,Vector2(10,218),"RING %d    %s"%[run.stage+1,msg],HORIZONTAL_ALIGNMENT_LEFT,190,14,UI.PINK if danger else UI.SUN)
		draw_string(UI.BOLD,Vector2(10,238),"%d m to safety"%ceili(maxf(0,here.distance_to(run.target)-RADII[run.stage+1])),HORIZONTAL_ALIGNMENT_LEFT,190,14,Color.WHITE)
