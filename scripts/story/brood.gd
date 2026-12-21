extends RefCounted
const W = preload("res://scripts/story/world.gd")
var units := []
var g
var w
var warning: MeshInstance3D
var target := Vector3.ZERO
var clock := 0.0
var period := 5.0
var village := false
var open := false
var boss := false
var impact := false
var phase := 0

func _init(game,world) -> void:
	g = game
	w = world

func clear() -> void:
	for u in units:
		u.root.queue_free()
	units.clear()
	if is_instance_valid(warning):
		warning.queue_free()
	boss = false
	clock = 0
	phase = 0
	open = false
	impact = false

## Ground height for maps other than the woods / Brookhollow (Lantern Hills sets ArenaLantern.height).
var ground := Callable()

func spawn(count: int, center: Vector3, large: bool, town := false) -> void:
	clear()
	village=town
	boss = large
	if boss:
		warning = w.mesh(Geo.torus(4.4,0.12,6,48),w.ember,center)
		warning.rotation.x = PI/2
	for i in count:
		var p := center if large else W.trail(center.z + (i-count/2.0)*1.4, sin(i*4.2)*3)
		if village or ground.is_valid():
			p=center+Vector3(cos(i*TAU/count),0,sin(i*TAU/count))*(6 if village else 4)
			p.y=ground.call(p.x,p.z) if ground.is_valid() else ArenaValley.height(p.x,p.z)
		var node: Node3D = w.group(p)
		var thorax: Node3D = w.group(Vector3.UP*0.47,node)
		var shell := Mats.metal("#65413c" if large else "#393450",0.32)
		w.mesh(Geo.sphere(0.48,14,9),shell,Vector3(0,0,0.28),thorax).scale=Vector3(1,0.82,1.28)
		w.mesh(Geo.sphere(0.32,12,8),w.coal,Vector3(0,0,-0.28),thorax)
		for x in [-0.21,-0.09,0.09,0.21]:
			w.mesh(Geo.sphere(0.067,8,5),w.ember,Vector3(x,0.04,-0.55),thorax)
		var core: MeshInstance3D = w.mesh(Geo.sphere(0.24,12,8),w.beacon,Vector3(0,0.3,0.07),thorax)
		var legs := []
		for side in [-1,1]:
			for j in 4:
				var limb: Node3D = w.group(Vector3(side*0.17,-0.04,-0.35+j*0.21),thorax)
				limb.rotation.y = side*(1.5-j)*0.37
				w.block(Vector3(side*0.32,0.1,0),Vector3(0.67,0.09,0.09),shell,limb).rotation.z = side*0.34
				w.mesh(Geo.cylinder(0.072,0.008,0.76,6),w.brass,Vector3(side*0.8,-0.1,0),limb).rotation.z=side*0.48
				legs.append(limb)
		node.scale = Vector3.ONE*(4.4 if large else 0.8)
		units.append({"root":node,"body":thorax,"core":core,"legs":legs,"hp":4500.0 if large else 30.0,"delay":0.7+i*0.25,"i":i})

func hurt(u: Dictionary, damage: float) -> void:
	if boss and (not open or not anchors.is_empty()):
		g.audio.impact("metal",u.root.position,0.65)
		return
	u.hp -= damage
	if boss and armor<2 and u.hp<=(2-armor)*1500:
		u.hp=(2-armor)*1500
		raise_shields(u)
		return
	g.hud.hit("kill" if u.hp<=0 else "hit")
	if u.hp <= 0:
		g.fx.explosion(u.root.position+Vector3.UP*0.45,Vector3.UP,["#7647ad","#68d9e8","#ee922b"],true)
		g.audio.punch(true,u.root.position)
		units.erase(u)
		u.root.queue_free()
		if boss: warning.hide()

func slash(a: Actor, md: Dictionary) -> void:
	if a != g.player.actor: return
	for anchor in anchors.duplicate():
		if a.pos.distance_to(anchor.base.position)<md.range+0.9: break_anchor(anchor,md.damage)
	for u in units.duplicate():
		var d: Vector3 = u.root.position-a.pos
		d.y = 0
		if d.length() < md.range+0.42 and (d.length()<0.65 or d.normalized().dot(a.forward())>0.56):
			hurt(u,md.damage)

func fire(a,ws,origin,dir,_m,_spread) -> void:
	if a != g.player.actor or units.is_empty(): return
	var nearest := INF
	if not anchors.is_empty():
		var pick := {}
		for anchor in anchors:
			var point: Vector3=anchor.gem.global_position
			var t: float=(point-origin).dot(dir)
			if t>0 and t<nearest and point.distance_to(origin+dir*t)<0.97 and g.phys.los(origin,point,true):
				nearest=t
				pick=anchor
		if pick: break_anchor(pick,ws.cfg.damage)
		return
	var victim := {}
	for u in units:
		var p: Vector3 = u.root.position+Vector3.UP*(2.3 if boss else 0.44)
		var t: float = (p-origin).dot(dir)
		if t <= 0 or t >= nearest or p.distance_to(origin+t*dir) > (2.45 if boss else 0.65): continue
		if not g.phys.los(origin,p,true): continue
		nearest = t
		victim = u
	if victim: hurt(victim,ws.cfg.damage)

func update(dt: float, a: Actor) -> void:
	clock += dt
	for u in units:
		var node: Node3D = u.root
		var d := a.pos-node.position
		d.y = 0
		node.rotation.y = atan2(-d.x,-d.z)
		for j in 8:
			u.legs[j].rotation.z = sin(g.time*12+PI*(j+j/4))*0.26
		u.body.position.y = 0.47+0.043*sin(g.time*12)
		if boss:
			warden(u,dt,a)
			continue
		if d.length() > 1.08:
			var p: Vector3 = node.position+d.normalized()*dt*(2.35+0.16*u.i)
			p.y = ground.call(p.x,p.z) if ground.is_valid() else (ArenaValley.height(p.x,p.z) if village else W.height(p.x-W.WOODS.x,p.z))
			node.position=p
		u.delay -= dt
		if u.delay <= 0 and d.length()<1.65:
			u.delay=1.7
			g.combat.apply_damage(a,null,9.0,false,a.pos,"block",d.normalized())
			g.player.add_trauma(0.12)

func warden(u: Dictionary,dt: float,a: Actor) -> void:
	if not anchors.is_empty():
		shield_phase(dt,a)
		return
	period=[5.6,4.9,4.2][armor]
	var contact := period*0.57
	if phase == 0 or clock >= period:
		clock = 0
		phase += 1
		target = a.pos
		warning.position = W.dune(target.x-W.WOODS.x,target.z)+Vector3.UP*0.26
		impact = false
	open = clock > contact
	warning.visible = not open
	warning.scale = Vector3.ONE*(1.0+0.05*sin(clock*11))
	u.core.visible = open
	if clock < contact*0.66:
		u.body.position.y += 0.34*sin(PI*clock/contact)
	elif not open:
		var dir: Vector3 = target-u.root.position
		dir.y=0
		if dir.length() > 1.8:
			var p: Vector3 = u.root.position+dir.normalized()*minf(dt*27,dir.length())
			if (p-W.WOODS).length()<23:
				u.root.position=W.dune(p.x-W.WOODS.x,p.z)
	elif not impact:
		impact=true
		g.audio.collapse_land(target)
		g.fx.explosion(target,Vector3.UP,["#f4ce94","#cf8547","#77502b"],false)
		if a.pos.distance_to(target)<4.4:
			g.combat.apply_damage(a,null,47,false,a.pos,"block",Vector3.UP)

## Armor is powered by the buried pylons. The first breach brings a low
## shockwave. The second reverses the sweep and sends a second wave behind it.
var armor := 0
var anchors := []
var wave_nodes := []
var surge := 0.0
var ray_origin := Vector3.ZERO
var sweep: Node3D

func raise_shields(u: Dictionary) -> void:
	armor+=1
	open=false
	warning.hide()
	u.core.hide()
	surge=0
	clock=0
	phase=0
	ray_origin=W.dune(0,0)
	sweep=w.group(ray_origin)
	w.block(Vector3(0,0.46,9.5),Vector3(0.15,0.12,19),w.ember,sweep)
	if armor==2: w.block(Vector3(0,0.46,-9.5),Vector3(0.15,0.12,19),w.ember,sweep)
	for i in 3+armor:
		var angle := (i+0.5)*TAU/(3+armor)
		var p := W.dune(9*cos(angle),9*sin(angle))
		var tower: Node3D=w.group(p)
		for layer in 4:
			w.mesh(Geo.cylinder(0.77,1.08,0.5,7),w.steel,Vector3.UP*(0.23+layer*0.45),tower)
		var gem: Node3D=w.group(Vector3.UP*2.45,tower)
		w.mesh(Geo.cone(0.64,0.86,6),w.beacon,Vector3.UP*0.43,gem)
		w.mesh(Geo.cone(0.64,0.86,6),w.beacon,Vector3.DOWN*0.43,gem).rotation.x=PI
		w.mesh(Geo.torus(0.97,0.065,6,28),w.brass,Vector3.ZERO,gem).rotation.x=1.2
		anchors.append({"base":tower,"gem":gem,"hp":310.0})
	g.audio.collapse_land(ray_origin)

func break_anchor(anchor: Dictionary,damage: float) -> void:
	anchor.hp-=damage
	g.hud.hit("hit")
	g.fx.hit_spark(anchor.gem.global_position,"#67fff3",false,false)
	if anchor.hp>0: return
	g.fx.explosion(anchor.gem.global_position,Vector3.UP,["#1fa3b4","#ffffff","#eba54c"],false)
	anchor.base.queue_free()
	anchors.erase(anchor)
	if anchors.is_empty():
		sweep.queue_free()
		for wave in wave_nodes: wave.node.queue_free()
		wave_nodes.clear()
		clock=0
		phase=0
		g.audio.countdown(true)

func shield_phase(dt: float,a: Actor) -> void:
	var before := surge
	surge+=dt
	sweep.rotation.y=surge*(0.59 if armor==1 else -0.82)
	var p := sweep.to_local(a.pos)
	if absf(p.x)<0.41 and (p.z>0 or armor==2) and absf(p.z)<19 and p.y<0.73 and g.time>=next_burn:
		next_burn=g.time+1.2
		g.combat.apply_damage(a,null,13,false,a.pos,"block",Vector3.UP)
	for anchor in anchors: anchor.gem.rotation.y+=dt*1.8
	if int(before/5.0)!=int(surge/5.0):
		for i in armor:
			var node: Node3D=w.mesh(Geo.torus(1,0.017,4,64),w.ember,ray_origin+Vector3.UP*0.31)
			node.rotation.x=PI/2
			wave_nodes.append({"node":node,"r":-float(i)*8,"hit":false})
	for wave in wave_nodes.duplicate():
		var old: float=wave.r
		wave.r+=dt*5.2
		wave.node.visible=wave.r>0
		wave.node.scale=Vector3.ONE*maxf(0.01,wave.r)
		var dist := Vector2(p.x,p.z).length()
		if not wave.hit and old<dist and wave.r>=dist:
			wave.hit=true
			if p.y<0.64: g.combat.apply_damage(a,null,15,false,a.pos,"block",Vector3.UP)
		if wave.r>=22:
			wave.node.queue_free()
			wave_nodes.erase(wave)

var next_burn := 0.0
