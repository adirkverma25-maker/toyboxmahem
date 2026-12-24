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
		if is_instance_valid(u.get("lane")): u.lane.queue_free()
	units.clear()
	for s in shots:
		s.node.queue_free()
		if s.has("ring"): s.ring.queue_free()
	shots.clear()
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

func hurt(u: Dictionary, damage: float, quiet := false) -> void:
	if u.has("kind"):
		alien_hurt(u,damage,quiet)
		return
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
	var head := false
	for u in units:
		if u.has("kind"):
			var box: Array = BOXES[u.kind]
			for part in box.size():
				var c: Vector3 = u.root.position+Vector3.UP*box[part][0]
				var tt: float = (c-origin).dot(dir)
				if tt <= 0 or tt >= nearest or c.distance_to(origin+tt*dir) > box[part][1]: continue
				if not g.phys.los(origin,c,true): continue
				nearest = tt
				victim = u
				head = part==1
			continue
		var p: Vector3 = u.root.position+Vector3.UP*(2.3 if boss else 0.44)
		var t: float = (p-origin).dot(dir)
		if t <= 0 or t >= nearest or p.distance_to(origin+t*dir) > (2.45 if boss else 0.65): continue
		if not g.phys.los(origin,p,true): continue
		nearest = t
		victim = u
		head = false
	if victim: hurt(victim,ws.cfg.damage*(2.0 if head else 1.0))

func update(dt: float, a: Actor) -> void:
	clock += dt
	fly(dt,a)
	for u in units.duplicate():
		if u.has("kind"):
			alien(u,dt,a)
			continue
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


# ------------------------------------------------------------------ alien troops
## The shells carry more than hatchlings. Kinds: stalker (fast, leaps), spitter (lobs acid from range),
## trooper (soldier: strafes and fires plasma bursts; the head takes double), brute (armoured front, charges).
## Hatchlings from spawn() have no "kind" key and keep their old code; spawn_mix makes kind "hatchling".
const HP := {"stalker":75.0,"spitter":110.0,"trooper":150.0,"brute":650.0,"hatchling":30.0,"anchor":90.0,"wick":120.0,"lamplighter":4200.0}
## [height of the hit sphere's centre, radius] per part; part 1 is the head (double damage)
const BOXES := {"stalker":[[0.62,0.62]],"spitter":[[0.95,0.8]],"trooper":[[1.15,0.5],[1.86,0.27]],"brute":[[1.45,1.2],[2.55,0.4]],"hatchling":[[0.38,0.6]],"anchor":[[0.0,0.6]],"wick":[[0.0,0.6]],"lamplighter":[[1.5,1.45],[3.35,0.62]]}
const ALIEN := "#2c2740"
## Ground under a point (set by the runner per chapter) and whether to stand on what's there
## (floors, bridges: maps with buildings) rather than on the terrain function alone.
var height_fn := Callable()
var structures := false
var shots := []
## aliens popped (the runner pays brass for them)
var kills := 0

## One unit exactly at p (no spawn search, no puff): the drawbridge's chain anchors.
func place(kind: String, p: Vector3) -> void:
	var node: Node3D = alien_model(kind)
	node.position = p
	units.append({"root":node,"kind":kind,"hp":HP[kind],"max":HP[kind],"cd":9999.0,"state":"move","t":0.0,"i":units.size(),
		"seed":0.0,"dir":Vector3.ZERO,"hit":false,"burst":0,"lane":null,"legs":[]})

func floor_y(p: Vector3) -> float:
	var y: float = height_fn.call(p.x,p.z) if height_fn.is_valid() else p.y
	if structures:
		var r: Dictionary = g.phys.raycast(Vector3(p.x,maxf(y,p.y)+1.1,p.z),Vector3.DOWN,6.0,true)
		if not r.is_empty() and r.dist>0.01: y=maxf(y,r.point.y)
	return y

## Add a group of aliens round a point without clearing the ones already fighting.
func spawn_mix(kinds: Array, center: Vector3, ring := 9.0) -> void:
	village = false
	boss = false
	for i in kinds.size():
		var kind: String = kinds[i]
		var p := center
		for attempt in 12:
			var a := i*2.39996+attempt*0.9
			var r := ring*(0.65+0.12*(attempt%4))
			p = center+Vector3(cos(a)*r,0,sin(a)*r)
			p.y = floor_y(p)
			if g.phys.capsule_fits(p+Vector3.UP*0.3,0.45,0.5): break
		var node: Node3D = alien_model(kind)
		node.position = p
		units.append({"root":node,"kind":kind,"hp":HP[kind],"max":HP[kind],"cd":1.2+i*0.45,"state":"move","t":0.0,"i":i,
			"seed":i*1.7,"dir":Vector3.ZERO,"hit":false,"burst":0,"lane":null,"legs":node.get_meta("legs",[])})
		g.fx.explosion(p+Vector3.UP*0.6,Vector3.UP,["#ff2642","#7647ad","#ffd27a"],false)

func alien_model(kind: String) -> Node3D:
	var node: Node3D = w.group(Vector3.ZERO)
	var shell := Mats.metal(ALIEN,0.35)
	var plate := Mats.metal("#5b4f78",0.45)
	var eye := Mats.glow("#ff2642",2.6)
	var legs := []
	match kind:
		"hatchling":
			return spider(node)
		"anchor":
			# an iron ring bolted to the tower, the bridge chain running from it
			w.mesh(Geo.torus(0.42,0.11,8,18),Mats.metal("#4a4550",0.5),Vector3.ZERO,node)
			w.mesh(Geo.sphere(0.2,10,7),Mats.glow("#ff2642",2.2),Vector3.ZERO,node)
			for k in 4: w.mesh(Geo.torus(0.13,0.04,5,10),Mats.metal("#6a6470",0.4),Vector3(0,-0.45-k*0.22,-0.12-k*0.12),node).rotation.y=k*PI/2
		"stalker":
			var body: Node3D = w.group(Vector3.UP*0.62,node)
			w.mesh(Geo.sphere(0.34,12,8),shell,Vector3.ZERO,body).scale=Vector3(0.8,0.7,1.7)
			w.mesh(Geo.sphere(0.2,10,6),plate,Vector3(0,0.1,-0.58),body)
			for x in [-0.08,0.08]: w.mesh(Geo.sphere(0.045,6,4),eye,Vector3(x,0.15,-0.74),body)
			w.mesh(Geo.cone(0.12,0.7,6),shell,Vector3(0,0.05,0.75),body).rotation.x=PI/2
			for k in 3: w.block(Vector3(0,0.24,-0.2+k*0.25),Vector3(0.05,0.03,0.22),Mats.glow("#ff3df0",2.0),body)
			for side in [-1,1]:
				for z in [-0.3,0.3]:
					var leg: Node3D = w.group(Vector3(side*0.22,0,z),body)
					w.mesh(Geo.cylinder(0.05,0.02,0.75,5),plate,Vector3(side*0.12,-0.3,0),leg).rotation.z=side*0.35
					legs.append(leg)
			node.set_meta("body",body)
		"spitter":
			var body: Node3D = w.group(Vector3.UP*0.95,node)
			w.mesh(Geo.sphere(0.62,14,9),shell,Vector3.ZERO,body).scale=Vector3(1,1.1,1)
			for k in 5:
				var a := k*TAU/5
				w.mesh(Geo.sphere(0.2,8,6),Mats.glow("#9dff3a",2.0),Vector3(cos(a)*0.5,0.25,sin(a)*0.5),body)
			w.mesh(Geo.cylinder(0.16,0.24,0.45,8),plate,Vector3(0,0.0,-0.62),body).rotation.x=PI/2
			w.mesh(Geo.torus(0.17,0.04,5,14),Mats.glow("#9dff3a",2.4),Vector3(0,0,-0.86),body)
			for k in 3:
				var leg: Node3D = w.group(Vector3.ZERO,body)
				leg.rotation.y=k*TAU/3
				w.mesh(Geo.cylinder(0.09,0.04,1.1,6),plate,Vector3(0.55,-0.6,0),leg).rotation.z=0.5
				legs.append(leg)
			node.set_meta("body",body)
		"trooper":
			var body: Node3D = w.group(Vector3.ZERO,node)
			for side in [-1,1]:
				var hip: Node3D = w.group(Vector3(side*0.17,0.86,0),body)
				w.mesh(Geo.cylinder(0.1,0.08,0.5,7),plate,Vector3(0,-0.22,0),hip)
				w.mesh(Geo.cylinder(0.08,0.06,0.5,7),shell,Vector3(0,-0.62,0.04),hip)
				w.block(Vector3(0,-0.86,-0.06),Vector3(0.16,0.08,0.3),plate,hip)
				legs.append(hip)
			w.mesh(Geo.sphere(0.34,12,8),shell,Vector3(0,1.2,0),body).scale=Vector3(1.2,1.25,0.85)
			w.block(Vector3(0,1.25,-0.27),Vector3(0.46,0.42,0.08),plate,body,0.04)
			w.mesh(Geo.sphere(0.07,8,5),Mats.glow("#ff2642",2.2),Vector3(0,1.3,-0.33),body)
			var head: Node3D = w.group(Vector3(0,1.86,0),body)
			w.mesh(Geo.sphere(0.2,12,8),shell,Vector3.ZERO,head).scale=Vector3(0.9,1.3,1.15)
			w.block(Vector3(0,0.03,-0.2),Vector3(0.3,0.07,0.06),eye,head)
			w.mesh(Geo.cone(0.05,0.3,5),plate,Vector3(0,0.3,0.06),head).rotation.x=-0.5
			var arm: Node3D = w.group(Vector3(0.36,1.42,0),body)
			w.mesh(Geo.cylinder(0.07,0.06,0.5,6),shell,Vector3(0,-0.2,0),arm)
			var gun: Node3D = w.group(Vector3(0,-0.38,-0.2),arm)
			w.block(Vector3.ZERO,Vector3(0.12,0.14,0.6),plate,gun,0.03)
			w.mesh(Geo.sphere(0.07,8,5),Mats.glow("#ff7a2a",3.0),Vector3(0,0,-0.32),gun)
			w.mesh(Geo.cylinder(0.06,0.05,0.5,6),shell,Vector3(-0.36,1.2,0),body)
			node.set_meta("arm",arm)
			node.set_meta("body",body)
		"brute":
			var body: Node3D = w.group(Vector3.ZERO,node)
			for side in [-1,1]:
				var hip: Node3D = w.group(Vector3(side*0.42,0.9,0),body)
				w.mesh(Geo.cylinder(0.24,0.2,0.95,8),shell,Vector3(0,-0.45,0),hip)
				legs.append(hip)
			w.mesh(Geo.sphere(0.9,14,10),shell,Vector3(0,1.55,0.1),body).scale=Vector3(1.3,1.0,1.0)
			for k in 3:
				w.block(Vector3(0,1.25+k*0.4,-0.78),Vector3(1.5-k*0.25,0.34,0.16),Mats.metal("#8b6a3f",0.4),body,0.06)
			w.mesh(Geo.sphere(0.32,10,8),shell,Vector3(0,2.5,-0.35),body)
			for x in [-0.12,0.12]: w.mesh(Geo.sphere(0.06,6,4),eye,Vector3(x,2.55,-0.65),body)
			for k in 4: w.mesh(Geo.cone(0.14,0.5,5),plate,Vector3(-0.45+k*0.3,2.35,0.45),body).rotation.x=-0.6
			for side in [-1,1]:
				var arm: Node3D = w.group(Vector3(side*1.15,2.0,-0.1),body)
				w.mesh(Geo.cylinder(0.26,0.32,1.6,8),shell,Vector3(0,-0.75,0),arm)
				w.mesh(Geo.sphere(0.4,10,8),plate,Vector3(0,-1.6,0),arm)
				legs.append(arm)
			# the glowing hump on its back: hit it from behind for full damage
			w.mesh(Geo.sphere(0.3,10,8),Mats.glow("#ff7a2a",2.4),Vector3(0,1.7,0.95),body)
			node.set_meta("body",body)
	node.set_meta("legs",legs)
	return node

## The old eight-legged hatchling, for mixed groups.
func spider(node: Node3D) -> Node3D:
	var thorax: Node3D = w.group(Vector3.UP*0.47,node)
	var shell := Mats.metal("#393450",0.32)
	w.mesh(Geo.sphere(0.48,14,9),shell,Vector3(0,0,0.28),thorax).scale=Vector3(1,0.82,1.28)
	w.mesh(Geo.sphere(0.32,12,8),w.coal,Vector3(0,0,-0.28),thorax)
	for x in [-0.21,-0.09,0.09,0.21]:
		w.mesh(Geo.sphere(0.067,8,5),w.ember,Vector3(x,0.04,-0.55),thorax)
	var legs := []
	for side in [-1,1]:
		for j in 4:
			var limb: Node3D = w.group(Vector3(side*0.17,-0.04,-0.35+j*0.21),thorax)
			limb.rotation.y = side*(1.5-j)*0.37
			w.block(Vector3(side*0.32,0.1,0),Vector3(0.67,0.09,0.09),shell,limb).rotation.z = side*0.34
			legs.append(limb)
	node.scale = Vector3.ONE*0.8
	node.set_meta("body",thorax)
	node.set_meta("legs",legs)
	return node

func alien_hurt(u: Dictionary, damage: float, quiet: bool) -> void:
	if not units.has(u): return
	# the Lamplighter behind its lanterns or hidden in the dark (acts.gd)
	if u.get("shut",false):
		if not quiet: g.audio.impact("metal",u.root.position,0.6)
		return
	# the brute's front plates turn most of a hit from the front (not while it gets its breath back)
	if u.kind=="brute" and u.state!="tired":
		var to_me: Vector3 = g.player.actor.pos-u.root.position
		var fwd := Vector3(-sin(u.root.rotation.y),0,-cos(u.root.rotation.y))
		if to_me.normalized().dot(fwd)>0.35: damage*=0.45
	u.hp -= damage
	if u.has("floor") and float(u.floor)>0: u.hp=maxf(u.hp,float(u.floor))
	if not quiet: g.hud.hit("kill" if u.hp<=0 else "hit")
	g.fx.hit_spark(u.root.position+Vector3.UP*BOXES[u.kind][0][0],"#9dff3a" if u.kind=="spitter" else "#ff8241",false,false)
	if u.hp > 0: return
	if not u.kind in ["anchor","wick"]: kills+=1
	var p: Vector3 = u.root.position+Vector3.UP*BOXES[u.kind][0][0]
	g.fx.explosion(p,Vector3.UP,["#7647ad","#ff2642","#ffd27a"],u.kind=="brute")
	g.audio.punch(true,p)
	if u.kind=="brute":
		g.player.add_trauma(0.5)
		g.audio.collapse_land(p)
	if is_instance_valid(u.get("lane")): u.lane.queue_free()
	units.erase(u)
	u.root.queue_free()

## Walk a step, turning away from walls (a ray at knee height) and standing on whatever is underneath.
func stride(u: Dictionary, wish: Vector3, dt: float) -> void:
	if wish.length()<0.001: return
	var node: Node3D = u.root
	var from: Vector3 = node.position+Vector3.UP*0.6
	var dir := wish.normalized()
	var step := wish.length()*dt
	for turn in [0.0,0.8,-0.8,1.6,-1.6]:
		var d := dir.rotated(Vector3.UP,turn)
		if g.phys.ray_dist(from,d,step+0.45,true)==INF:
			var p: Vector3 = node.position+d*step
			var y := floor_y(p)
			if y-node.position.y<0.75:
				p.y = y
				node.position = p
				return

func alien(u: Dictionary, dt: float, a: Actor) -> void:
	if not units.has(u) or u.kind in ["anchor","wick","lamplighter"]: return
	var node: Node3D = u.root
	var me := a.pos
	var d: Vector3 = me-node.position
	d.y = 0
	var dist := d.length()
	var to := d.normalized() if dist>0.01 else Vector3.FORWARD
	u.t += dt
	u.cd -= dt
	var moving := 0.0
	var body: Node3D = node.get_meta("body")
	var sees: bool = g.phys.los(node.position+Vector3.UP*1.2,a.chest_pos(),true)
	if u.state!="charge" and u.state!="leap":
		node.rotation.y = lerp_angle(node.rotation.y,atan2(-to.x,-to.z),minf(1.0,dt*8))
	match u.kind:
		"hatchling":
			if dist>1.08:
				stride(u,to*(2.35+0.16*u.i),dt)
				moving=1.0
			if u.cd<=0 and dist<1.65:
				u.cd=1.7
				g.combat.apply_damage(a,null,9.0,false,me,"block",to)
				g.player.add_trauma(0.12)
		"stalker":
			match u.state:
				"move":
					var side := to.cross(Vector3.UP)*sin(u.t*2.2+u.seed)*0.8
					stride(u,(to+side).normalized()*5.0,dt)
					moving=1.0
					if u.cd<=0 and dist<7 and sees:
						u.state="crouch"
						u.t=0
				"crouch":
					body.position.y=0.62-0.25*minf(1,u.t/0.45)
					if u.t>=0.45:
						u.state="leap"
						u.t=0
						u.dir=to
						u.hit=false
						g.audio.punch(false,node.position)
				"leap":
					body.position.y=0.62+sin(minf(1,u.t/0.5)*PI)*0.9
					stride(u,u.dir*13.0,dt)
					if not u.hit and node.position.distance_to(me)<1.4:
						u.hit=true
						g.combat.apply_damage(a,null,16,false,me,"block",u.dir)
						g.player.add_trauma(0.25)
					if u.t>=0.5:
						body.position.y=0.62
						u.state="move"
						u.cd=2.2
		"spitter":
			var want := 0.0
			if dist<9: want=-1.0
			elif dist>15 or not sees: want=1.0
			var side := to.cross(Vector3.UP)*(0.6 if sin(u.t*0.7+u.seed)>0 else -0.6)
			stride(u,(to*want+side).normalized()*2.2,dt)
			moving=1.0
			if u.cd<=0 and dist<22 and sees:
				u.cd=3.2
				lob(node.position+Vector3.UP*1.0+to*0.6,me)
		"trooper":
			var want := 0.0
			if dist>15 or not sees: want=1.0
			elif dist<7: want=-0.7
			var side := to.cross(Vector3.UP)*(1.0 if sin(u.t*0.9+u.seed)>0 else -1.0)
			stride(u,(to*want+side*0.8).normalized()*2.6,dt)
			moving=1.0
			var arm: Node3D = node.get_meta("arm")
			arm.rotation.x = lerpf(arm.rotation.x,1.35 if sees and dist<24 else 0.3,minf(1.0,dt*6))
			if u.cd<=0 and sees and dist<26:
				u.burst=int(u.burst)+1
				var muzzle: Vector3 = node.position+Vector3.UP*1.45+node.basis*Vector3(0.36,0,-0.7)
				var spread := Vector3(randf_range(-1,1),randf_range(-0.5,0.5),randf_range(-1,1))*0.07*clampf(dist/10,0.6,2.0)
				bolt(muzzle,((a.chest_pos()-muzzle).normalized()+spread).normalized())
				if u.burst>=3:
					u.burst=0
					u.cd=2.4
				else:
					u.cd=0.17
		"brute":
			match u.state:
				"move","tired":
					if u.state=="tired" and u.t>1.6: u.state="move"
					if dist>2.4:
						stride(u,to*(1.0 if u.state=="tired" else 1.9),dt)
						moving=0.6
					if u.state=="move" and u.cd<=0 and dist>4 and dist<17 and sees:
						u.state="wind"
						u.t=0
						u.dir=to
						var lane: MeshInstance3D = w.block(Vector3.ZERO,Vector3(0.9,0.04,14),w.ember)
						lane.position=node.position+u.dir*7+Vector3.UP*0.08
						lane.rotation.y=atan2(u.dir.x,u.dir.z)
						u.lane=lane
					elif dist<2.6 and u.cd<=0:
						u.cd=2.0
						g.combat.apply_damage(a,null,24,false,me,"block",to)
						g.player.add_trauma(0.35)
						g.fx.explosion(node.position+to*1.2,Vector3.UP,["#c9a473","#8a6d4a","#e8d3a8"],false)
				"wind":
					node.rotation.y = atan2(-u.dir.x,-u.dir.z)
					body.rotation.x = -0.3*minf(1,u.t)
					if u.t>=1.0:
						u.state="charge"
						u.t=0
						u.hit=false
						if is_instance_valid(u.lane): u.lane.queue_free()
						u.lane=null
						g.audio.collapse_land(node.position)
				"charge":
					var before: Vector3 = node.position
					stride(u,u.dir*13.0,dt)
					moving=2.0
					if not u.hit and node.position.distance_to(me)<1.9:
						u.hit=true
						g.combat.apply_damage(a,null,32,false,me,"block",u.dir)
						g.player.add_trauma(0.6)
					if u.t>=1.05 or before.distance_to(node.position)<0.01:
						u.state="tired"
						u.t=0
						u.cd=5.0
						body.rotation.x=0
	# legs swing while walking
	var legs: Array = u.legs
	for j in legs.size():
		var leg: Node3D = legs[j]
		leg.rotation.x = sin(g.time*(9.0 if u.kind!="brute" else 5.0)+PI*j)*0.5*moving
	if u.kind=="spitter": body.scale = Vector3.ONE*(1.0+0.05*sin(g.time*4+u.seed))

## A plasma bolt you can see coming (and step out of).
func bolt(from: Vector3, dir: Vector3) -> void:
	var node: MeshInstance3D = w.mesh(Geo.sphere(0.09,8,5),Mats.glow("#ff7a2a",4.0),from)
	w.block(Vector3(0,0,0.35),Vector3(0.05,0.05,0.7),Mats.glow("#ff2642",3.0),node)
	node.look_at_from_position(from,from+dir)
	shots.append({"node":node,"vel":dir*24.0,"life":1.6,"kind":"bolt"})
	g.audio.gunshot("starlightZapper",from)

## An acid glob arcs onto where you stand; its ring shows where it lands.
func lob(from: Vector3, at: Vector3) -> void:
	var dest := at
	dest.y = floor_y(at)
	var node: MeshInstance3D = w.mesh(Geo.sphere(0.26,8,6),Mats.glow("#9dff3a",2.6),from)
	var ring: MeshInstance3D = w.mesh(Geo.torus(1.8,0.06,5,32),Mats.glow("#9dff3a",2.0),dest+Vector3.UP*0.12)
	ring.rotation.x = PI/2
	shots.append({"node":node,"ring":ring,"from":from,"dest":dest,"t":0.0,"kind":"glob"})

func fly(dt: float, a: Actor) -> void:
	for s in shots.duplicate():
		var node: Node3D = s.node
		if s.kind=="bolt":
			var step: Vector3 = s.vel*dt
			s.life -= dt
			var hit: bool = g.phys.ray_dist(node.position,step.normalized(),step.length(),true)!=INF
			var chest := a.chest_pos()
			var close := Geometry3D.get_closest_point_to_segment(chest,node.position,node.position+step)
			if a.alive and close.distance_to(chest)<0.55:
				g.combat.apply_damage(a,null,7,false,chest,"block",s.vel.normalized())
				hit = true
			node.position += step
			if hit or s.life<=0:
				g.fx.hit_spark(node.position,"#ff7a2a",false,false)
				node.queue_free()
				shots.erase(s)
		else:
			s.t += dt/1.25
			var p: Vector3 = s.from.lerp(s.dest,minf(1,s.t))
			p.y += sin(minf(1,s.t)*PI)*4.0
			node.position = p
			if s.t>=1:
				if a.pos.distance_to(s.dest)<1.8:
					g.combat.apply_damage(a,null,14,false,a.pos,"block",Vector3.UP)
					g.player.add_trauma(0.15)
				g.fx.explosion(s.dest,Vector3.UP,["#9dff3a","#4fbf2a","#e8ffb0"],false)
				s.ring.queue_free()
				node.queue_free()
				shots.erase(s)
