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

func spawn(count: int, center: Vector3, large: bool, town := false) -> void:
	clear()
	village=town
	boss = large
	if boss:
		warning = w.mesh(Geo.torus(4.4,0.12,6,48),w.ember,center)
		warning.rotation.x = PI/2
	for i in count:
		var p := center if large else W.trail(center.z + (i-count/2.0)*1.4, sin(i*4.2)*3)
		if village:
			p=center+Vector3(cos(i*TAU/count),0,sin(i*TAU/count))*6
			p.y=ArenaValley.height(p.x,p.z)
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
		units.append({"root":node,"body":thorax,"core":core,"legs":legs,"hp":1500.0 if large else 30.0,"delay":0.7+i*0.25,"i":i})

func hurt(u: Dictionary, damage: float) -> void:
	if boss and not open:
		g.audio.impact("metal",u.root.position,0.65)
		return
	u.hp -= damage
	g.hud.hit("kill" if u.hp<=0 else "hit")
	if u.hp <= 0:
		g.fx.explosion(u.root.position+Vector3.UP*0.45,Vector3.UP,["#7647ad","#68d9e8","#ee922b"],true)
		g.audio.punch(true,u.root.position)
		units.erase(u)
		u.root.queue_free()
		if boss: warning.hide()

func slash(a: Actor, md: Dictionary) -> void:
	if a != g.player.actor: return
	for u in units.duplicate():
		var d: Vector3 = u.root.position-a.pos
		d.y = 0
		if d.length() < md.range+0.42 and (d.length()<0.65 or d.normalized().dot(a.forward())>0.56):
			hurt(u,md.damage)

func fire(a,ws,origin,dir,_m,_spread) -> void:
	if a != g.player.actor or units.is_empty(): return
	var nearest := INF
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
			p.y = ArenaValley.height(p.x,p.z) if village else W.height(p.x-W.WOODS.x,p.z)
			node.position=p
		u.delay -= dt
		if u.delay <= 0 and d.length()<1.65:
			u.delay=1.7
			g.combat.apply_damage(a,null,9.0,false,a.pos,"block",d.normalized())
			g.player.add_trauma(0.12)

func warden(u: Dictionary,dt: float,a: Actor) -> void:
	period = 5.6 if u.hp>950 else (4.9 if u.hp>450 else 4.2)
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
