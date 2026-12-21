extends RefCounted
## One checkpoint of a field mission. The stage owns its scenery and attacks.
const Atlas = preload("res://scripts/story/atlas.gd")
var atlas: Atlas
const Flight = preload("res://scripts/story/crossing.gd")
var flight: Flight
const Ops = preload("res://scripts/story/operations.gd")
const W = preload("res://scripts/story/world.gd")
var g
var world: W
var actor: Actor
var id: int
var stage: int
var mode: String
var root: Node3D
var site: Vector3
var target: Vector3
var device: Node3D
var circle: Node3D
var progress := 0.0
var duration: float
var started := false
var elapsed := 0.0
var battery := 100.0
var carrying := false
var signal_position := Vector3.ZERO
var last_ping := 0.0
var until_spawn := 0.0
var until_impact := 2.0
var wave := 0
var count := 0
var required := 0
var energy := 1
var skill := 0
var cooldown := 0.0
var units := []
var hazards := []
var drops := []
var visitors := []
var templates := {}
var rng := RandomNumberGenerator.new()
var kills := 0
var rank := 0
var status := ""
var pulse := 0.0
var last_lock := -1
const SKILLS := ["Pulse","Patch","Freeze"]
const RULES := {
	"A":"Step back and aim high. Use Patch to repair the generator.",
	"C":"Remember the order. Change symbols and confirm each one.",
	"B":"Lock the needle on the lower arc to restore the circuits.",
	"K":"Find the injured toys. Tap when each heartbeat peaks.",
	"L":"Keep up with the survey light. It pauses if it loses your signal.",
	"V":"Stay in the scan zone and jump over the sweeping red beam.",
	"R":"No enemies, just her signal. Chase the circle and keep up.",
	"E":"Stay with the crawler. Destroy leeches to keep it moving.",
	"D":"Shoot the leeches off the wheel. Touch the base to repair it.",
	"S":"Destroy drones. Walk over the glowing fuel cells they drop.",
	"M":"Nothing to shoot. Run, and stay out of the orange rings.",
	"H":"Destroy gold scouts and retrieve their flight records. Follow each record to the next signal.",
	"P":"Break the nest. Return its living core to the transmitter to seal it.",
	"X":"Stay near the landing light. Clear the lane for the escape pods."
}

func _init(s,index: int,part: int) -> void:
	g=s.g
	world=s.world
	actor=s.actor
	id=index
	stage=part
	mode=Ops.LIST[id][4][stage]
	rank=int(s.data.get("rank",0))
	energy=1+mini(2,rank/8)
	skill=int(s.data.get("skill",0))
	rng.seed=317+id*83+stage
	duration=Ops.duration(id,mode)
	required={"H":3,"P":3,"S":5,"X":3}.get(mode,0)
	site=Ops.location(id,stage)
	target=site
	root=world.group(Vector3.ZERO)
	device=world.group(site,root)
	g.combat.on_fire=fire
	g.combat.story_slash=slash
	if mode=="T":
		if part==0: s.say(Ops.LIST[id][3],6)
		return
	if mode=="F":
		flight=Flight.new(world,root,part)
		actor.teleport(site+Vector3.UP*0.25)
		actor.yaw=0
		actor.pitch=0
		s.point.hide()
		s.say(Flight.CALLS[part],6)
		started=true
		return
	var metal := world.steel
	var light := world.beacon
	if mode=="E":
		world.block(Vector3.UP*0.49,Vector3(1.54,0.55,2.15),metal,device,0.12)
		for x in [-0.8,0.8]:
			world.block(Vector3(x,0.43,0),Vector3(0.26,0.44,2.4),world.coal,device,0.1)
			world.block(Vector3(x,0.68,0),Vector3(0.15,0.07,2.2),light,device)
	for i in 5:
		world.mesh(Geo.cylinder(0.51-i*0.045,0.52-i*0.045,0.16,10),metal if i%2==0 else world.brass,Vector3.UP*(0.12+0.16*i),device)
	world.mesh(Geo.cylinder(0.19,0.22,0.66,10),light,Vector3.UP,device)
	for side in [-1,1]:
		world.block(Vector3(0.31*side,1.06,0),Vector3(0.09,0.78,0.14),metal,device)
	world.mesh(Geo.torus(0.37,0.046,6,24),light,Vector3.UP*1.66,device)
	world.lamp(Vector3.UP*1.5,"#44ebcb",4,1.3,device)
	circle=world.mesh(Geo.torus(1,0.013,4,72),light,site,root)
	circle.rotation.x=PI/2
	circle.scale=Vector3.ONE*radius()
	s.point.position=site
	s.say(Ops.LIST[id][3] if part==0 else "Field radio|"+RULES[mode],6)

func close() -> void:
	if is_instance_valid(atlas): atlas.queue_free()
	if is_instance_valid(root): root.queue_free()

func radius() -> float:
	return {"R":4.2,"E":6.0,"D":3.2,"X":7.0}.get(mode,10.0)

func floor_at(p: Vector3) -> Vector3:
	if mode=="F": p.y=site.y
	elif Ops.LIST[id][0] in [1,5]: p.y=W.height(p.x-W.WOODS.x,p.z)
	elif Ops.LIST[id][0]==4: p.y=W.height(p.x-W.WOODS.x,p.z,true)
	elif Ops.LIST[id][0]==2: p.y=ArenaValley.height(p.x,p.z)
	else: p.y=0
	return p

func model(kind: String) -> Node3D:
	if templates.has(kind):
		var copy: Node3D=templates[kind].duplicate()
		root.add_child(copy)
		copy.show()
		return copy
	var body := world.group(Vector3.ZERO,root)
	var glow := Mats.glow("#ffb122" if kind=="scout" else "#ff2642",2.1)
	var hull := Mats.metal("#a47a31" if kind=="scout" else "#473c5b",0.42)
	var orb := world.mesh(Geo.sphere(0.49,12,8),hull,Vector3.ZERO,body)
	orb.scale=Vector3(1,0.74,1)
	world.mesh(Geo.sphere(0.22,10,6),glow,Vector3(0,0,-0.39),body)
	world.mesh(Geo.torus(0.52,0.035,5,26),glow,Vector3.ZERO,body).rotation.x=PI/2
	for i in (6 if kind=="nest" else 3):
		var wing := world.group(Vector3.ZERO,body)
		wing.rotation.y=i*TAU/(6 if kind=="nest" else 3)
		world.block(Vector3(0.74,0.06,0),Vector3(0.8,0.16,0.32),hull,wing,0.045).rotation.z=0.45
		world.block(Vector3(1.05,0.15,0),Vector3(0.12,0.16,0.3),glow,wing).rotation.z=0.45
	if kind=="pod":
		world.mesh(Geo.cylinder(0.43,0.08,1.1,8),glow,Vector3.DOWN*0.66,body)
		for i in 4:
			world.mesh(Geo.torus(0.42-i*0.08,0.06,6,16),glow,Vector3.UP*(0.5+i*0.35),body).rotation.x=PI/2
	Merge.flatten_by_material(body)
	if kind=="nest": body.scale=Vector3.ONE*1.5
	templates[kind]=body
	body.hide()
	return model(kind)

func descent(angle: float,t: float) -> Vector3:
	var heading := angle+stage*t*0.64
	var radial := Vector3(cos(heading),0,sin(heading))*5.0*(1.0-t*t)
	return site+radial+Vector3.UP*(11.5-10.25*t)

func clear_approach(angle: float) -> bool:
	# Check against the street as it currently stands, including rebuilt walls.
	var eye := site+Vector3.UP*1.05
	for i in 10:
		if not g.phys.los(eye,descent(angle,i*0.1),true): return false
	return true

func spawn(kind: String) -> void:
	var angle := wave*2.4+stage
	wave+=1
	var ring := 7.0 if kind=="nest" else rng.randf_range(9,15)
	var pos := floor_at(target+Vector3(cos(angle),0,sin(angle))*ring)
	if mode in ["H","P"] and kind in ["nest","scout"]:
		pos=Ops.location(id,(count+1)%5)
		if pos.distance_to(site)<6:
			pos=floor_at(site+Vector3(cos(angle),0,sin(angle))*8)
		signal_position=pos
	if kind=="pod":
		for attempt in 16:
			if clear_approach(angle): break
			angle+=TAU/16
		pos=descent(angle,0)-Vector3.UP*1.5
	if mode=="F": pos=site+Vector3(rng.randf_range(-6,6),0,-14)
	var node := model(kind)
	node.position=pos+Vector3.UP*1.5
	units.append({"node":node,"kind":kind,"hp":{"pod":160,"nest":235,"scout":148,"leech":50,"drone":65}[kind],"timer":rng.randf_range(1.5,3.0),"seed":angle,"stuck":0.0})

func hit(u: Dictionary,damage: float) -> void:
	if not units.has(u): return
	var p: Vector3=u.node.position
	u.hp-=damage*(1.0+minf(0.36,rank*0.018))
	g.hud.hit("kill" if u.hp<=0 else "hit")
	g.fx.hit_spark(p,"#ff8241",false,false)
	if u.hp>0: return
	kills+=1
	if u.kind=="pod":
		count+=1
		progress=count
	if kills%4==0: energy=mini(4,energy+1)
	if (mode in ["P","H"] and u.kind in ["scout","nest"]) or (mode=="S" and count+drops.size()<required):
		var base := floor_at(p)
		var cell := world.group(base,root)
		world.mesh(Geo.cylinder(0.21,0.21,0.55,8),world.beacon,Vector3.UP*0.5,cell)
		world.mesh(Geo.torus(0.39,0.035,5,20),world.brass,Vector3.UP*0.5,cell)
		drops.append(cell)
	g.fx.explosion(p,Vector3.UP,["#f22f42","#ffad35","#756e99"],false)
	u.node.queue_free()
	units.erase(u)

func slash(a: Actor,md: Dictionary) -> void:
	if a!=actor: return
	for u in units.duplicate():
		var d: Vector3=u.node.position-a.chest_pos()
		if d.length()<md.range+0.75 and (d.length()<1 or d.normalized().dot(a.forward())>0.35): hit(u,md.damage)

func fire(a,ws,origin,dir,_m,spread) -> void:
	if a!=actor: return
	var nearest := INF
	var unit := {}
	var ray: Vector3=U.cone_direction(dir,deg_to_rad(spread))
	for u in units:
		var p: Vector3=u.node.position
		var t: float = (p-origin).dot(ray)
		if t<=0 or t>=nearest or p.distance_to(origin+ray*t)>(1.15 if u.kind=="nest" else 0.71): continue
		if not g.phys.los(origin,p,true): continue
		nearest=t
		unit=u
	if unit: hit(unit,ws.cfg.damage)

func attack(p: Vector3,large: bool) -> void:
	var dest := floor_at(actor.pos)
	var size := 3.4 if large else 1.65
	var circle_node := world.mesh(Geo.torus(size,0.066,5,32),world.ember,dest+Vector3.UP*0.16,root)
	circle_node.rotation.x=PI/2
	var shot := world.mesh(Geo.sphere(0.52 if large else 0.14,8,5),world.ember,p,root)
	hazards.append({"shot":shot,"origin":p,"ring":circle_node,"dest":dest,"t":0.0,"size":size,"large":large})

func impacts(dt: float) -> void:
	for h in hazards.duplicate():
		h.t+=dt/(1.8 if h.large else 1.2)
		h.shot.position=h.origin.lerp(h.dest,minf(1,h.t))
		h.ring.scale=Vector3.ONE*(1.0+sin(h.t*20)*0.04)
		if h.t<1: continue
		if actor.pos.distance_to(h.dest)<h.size:
			g.combat.apply_damage(actor,null,21 if h.large else 11,false,actor.pos,"block",Vector3.UP)
			g.player.add_trauma(0.18)
		g.fx.explosion(h.dest,Vector3.UP,["#f76c36","#ffbb45","#d4815c"],false)
		h.ring.queue_free()
		h.shot.queue_free()
		hazards.erase(h)

func move_units(dt: float) -> int:
	var attached := 0
	for u in units:
		var node: Node3D=u.node
		if pulse>0 or u.kind=="pod": continue
		var dest := target if u.kind=="leech" else actor.pos
		var offset := dest-node.position
		offset.y=0
		var gap := offset.length()
		var velocity := offset.normalized()
		if u.kind=="leech":
			if gap<1.5:
				attached+=1
				velocity=Vector3.ZERO
			else: velocity*=1.65
		elif u.kind=="nest":
			velocity=Vector3.ZERO
			node.rotation.y+=dt*1.4
		else:
			var speed := 4.2 if u.kind=="scout" else 2.7
			velocity=(velocity if gap>6 else velocity.rotated(Vector3.UP,1.58 if sin(u.seed)>0 else -1.58))*speed
		if mode=="H" and u.kind=="scout" and gap>9:
			var orbit: Vector3=signal_position+Vector3(cos(elapsed),0,sin(elapsed))*2
			velocity=(orbit-node.position).normalized()*2.6
		if mode=="F":
			var orbit := site+Vector3(sin(elapsed*0.82+u.seed)*6,1.5,-9+sin(elapsed)*2)
			velocity=(orbit-node.position).limit_length(4.1)
		if u.kind!="nest": node.rotation.y=atan2(-offset.x,-offset.z)
		var next := floor_at(node.position+velocity*dt)
		next.y+=1.47+sin(elapsed*2.4+u.seed)*0.29
		node.position=next
		u.timer-=dt
		if u.timer<=0 and u.kind!="leech":
			u.timer=3.1 if u.kind=="scout" else 4.7
			if g.phys.los(next,actor.chest_pos(),true):
				attack(next,false)
			else:
				# Reacquire across corners, roofs and tree trunks.
				node.position=actor.pos+Vector3.UP*2.4+actor.forward()*2
	return attached

func power() -> void:
	if cooldown>0 or energy==0: return
	energy-=1
	cooldown=4.0
	g.audio.countdown(true)
	match skill:
		0:
			for u in units.duplicate():
				if actor.pos.distance_to(u.node.position)<12: hit(u,90)
			g.fx.explosion(actor.pos,Vector3.UP,["#53e1de","#4b98ef","#f9ffee"],false)
		1:
			actor.health=minf(actor.max_health,actor.health+66)
			battery=100
		2: pulse=6

func advance_clock(dt: float,near: bool,attached: int) -> void:
	var rate := 1.0
	match mode:
		"R":
			if not near: rate=0
			var lock := int(progress/(5 if twisted else 9))
			if lock!=last_lock:
				last_lock=lock
				target=site if lock==0 else floor_at(site+Vector3(cos(lock*2.4),0,sin(lock*2.4))*(10 if twisted else 7))
		"E":
			if not near or attached>0: rate=0
			var destination := Ops.location(id,stage+1)
			var t := progress/duration
			var zig := 1.0-absf(fmod(t*6,2)-1)
			target=floor_at(site.lerp(destination,zig))
		"D":
			battery=clampf(battery+dt*((7 if near else 0)-attached*5),0,100)
			if battery<=0: rate=0
		"S","H","P":
			progress=duration*count/required
			return
		"X":
			if not near or attached>0: rate=0
			if int((progress+rate*dt)*required/duration)>count:
				count+=1
				var pod := world.group(site,root)
				world.mesh(Geo.cylinder(0.45,0.76,1.8,10),world.steel,Vector3.UP,pod)
				world.mesh(Geo.sphere(0.46,8,6),world.beacon,Vector3.UP*1.9,pod)
				visitors.append(pod)
	progress+=dt*rate

## Each mission has its own threat: nothing to shoot on the radio chase, only the sky in the meteor front.
func waves(dt: float) -> void:
	until_spawn-=dt
	until_impact-=dt
	if mode=="M" and until_impact<=0:
		attack(actor.pos+Vector3(8,24,-5),true)
		until_impact=1.3 if twisted else 2.5
	if mode in ["R","M"] or until_spawn>0 or units.size()>=5: return
	until_spawn=7.0
	if mode in ["H","P"]:
		if drops.is_empty() and not carrying and not units.any(func(u): return u.kind in ["scout","nest"]):
			spawn("scout" if mode=="H" else "nest")
		if mode=="P": spawn("drone")
	elif mode in ["D","E"]:
		spawn("leech")
		if twisted: spawn("leech")
	elif mode=="X":
		spawn("leech")
		spawn("scout")
	else:
		spawn("drone")

## Halfway through, every mission changes the rule you just got used to.
const TWISTS := {
	"R":"You|The signal’s jumping faster. She’s running.",
	"M":"Snap|The whole cloud’s coming down now. Don’t stop moving!",
	"D":"Gus|They’re coming two at a time!",
	"E":"Dina-Mite|The whole swarm’s smelled it. Two at a time!",
	"X":"Bookseller|Gold ones! They’re diving at the pad!",
	"S":"Dazzle|Gold scouts, coming for the fuel.",
	"H":"Courier|They know you’re reading. They’re sending escorts.",
	"P":"Dazzle|The nest is calling for help.",
	"B":"Snap|Polarity flip! The needle’s running backwards.",
	"V":"Dazzle|The beam’s turning the other way, and faster.",
	"L":"Snap|Wind’s up. The lamp’s swinging wide.",
	"K":"Gus|This one’s fading. You’ve got a shorter window.",
	"A":"Snap|They’re launching in pairs!"
}
var twisted := false

func twist(s) -> void:
	if twisted or progress<duration*0.5 or not TWISTS.has(mode): return
	twisted=true
	s.say(TWISTS[mode],4)
	g.audio.countdown(false)
	g.player.add_trauma(0.25)
	until_spawn=0
	if mode=="S":
		spawn("scout")
		spawn("scout")
	if mode=="H": spawn("drone")

func air_raid(s,dt: float) -> bool:
	until_spawn-=dt
	if until_spawn<=0 and count<duration:
		spawn("pod")
		if count%3==0 and units.size()<5: spawn("drone")
		until_spawn=4.5 if twisted else 7.0
		g.audio.countdown(false)
	move_units(dt)
	impacts(dt)
	var aim := site
	var seconds := until_spawn
	for u in units.duplicate():
		if u.kind!="pod": continue
		if pulse<=0: u.stuck+=dt
		var t := clampf(u.stuck/(7.5-stage*0.55),0,1)
		var node: Node3D=u.node
		node.position=descent(u.seed,t)
		node.rotation.y+=dt*3
		if t>=1:
			node.queue_free()
			units.erase(u)
			battery-=25
			g.fx.explosion(node.position,Vector3.UP,["#ff2942","#fe762c","#fff489"],false)
			g.player.add_trauma(0.42)
			if battery<=0:
				g.combat.apply_damage(actor,null,actor.max_health*3,false,actor.pos,"block",Vector3.UP)
			continue
		if aim==site:
			aim=node.position
			seconds=(1-t)*(7.5-stage*0.55)
	s.point.position=aim
	s.goal.text="Generator %d%%    /    %d of %d intercepted"%[battery,count,duration]
	s.hint.text=("Impact in %.1fs    •    "%seconds+s.bearing(aim-actor.pos)) if aim!=site else "Next launch in %.1fs    •    Patch repairs the generator"%seconds
	return count>=duration and actor.alive

func objective() -> Vector3:
	if not drops.is_empty():
		return drops[0].position
	if mode in ["H","P"]:
		for u in units:
			if u.kind in ["nest","scout"]: return u.node.position
	return target

func tick(s,dt: float,use: bool,cycle: bool) -> bool:
	var key := GInput.action_name("inspect")
	var swap := GInput.action_name("ability1" if GInput.using_pad else "weapon2")
	s.heading.text="%s    •    %s Cycle    %s %s ×%d" % [Ops.LIST[id][2].to_upper(),swap,key,SKILLS[skill],energy]
	if mode=="T":
		if not started:
			s.heading.text="THE LANTERN LIBRARY"
			s.goal.text="Find the printing press"
			s.hint.text=s.bearing(site-actor.pos)+"    /    Approach the desk"
			if actor.pos.distance_to(site)>2.6: return false
			started=true
			s.point.hide()
			atlas=Atlas.new(stage)
			s.overlay.add_child(atlas)
			atlas.set_anchors_preset(Control.PRESET_CENTER)
			atlas.offset_left=-325
			atlas.offset_right=325
			atlas.offset_top=-176
			atlas.offset_bottom=176
			s.say("")
		elapsed+=dt
		var complete := atlas.tick(s,dt,use,cycle,key,swap)
		progress=atlas.stroke
		return complete
	if cycle and mode not in LOCAL:
		skill=(skill+1)%3
		s.data.skill=skill
	if mode=="F":
		s.heading.text="THE CROSSING   •   %s Cycle   %s %s ×%d"%[swap,key,SKILLS[skill],energy]
		return flight.tick(self,s,dt,use)
	if not started:
		s.goal.text=Ops.NAMES[mode]
		s.hint.text=s.bearing(site-actor.pos)+"    /    Reach the transmitter"
		if actor.pos.distance_to(site)>5: return false
		started=true
		if mode in LOCAL: local_setup()
		s.say("Field radio|"+RULES[mode],5)
	elapsed+=dt
	cooldown-=dt
	pulse-=dt
	if mode in LOCAL:
		return local_tick(s,dt,use,cycle,key,swap)
	if use: power()
	if mode=="A":
		twist(s)
		return air_raid(s,dt)
	twist(s)
	waves(dt)
	var attached := move_units(dt)
	impacts(dt)
	for pod in visitors.duplicate():
		pod.position.y+=dt*7
		if pod.position.y>32:
			pod.queue_free()
			visitors.erase(pod)
	for cell in drops.duplicate():
		cell.rotation.y+=dt*2
		var pull := 5.0 if cell.position.distance_to(actor.pos)<4 else (0.65 if mode=="S" else 0.24)
		cell.position=cell.position.move_toward(actor.pos,dt*pull)
		if actor.pos.distance_to(cell.position)<1.6:
			drops.erase(cell)
			cell.queue_free()
			g.audio.countdown(true)
			if mode=="P":
				carrying=true
			else:
				count+=1
				if mode=="H": until_spawn=0
	if carrying and actor.pos.distance_to(site)<3:
		carrying=false
		count+=1
		until_spawn=0
		g.audio.countdown(true)
	var near := actor.pos.distance_to(target)<radius()
	advance_clock(dt,near,attached)
	device.position=target
	circle.position=target+Vector3.UP*0.15
	s.point.position=objective()
	if mode in ["R","D","E","M","X"] and not units.is_empty() and elapsed-last_ping>2.5:
		last_ping=elapsed
		var enemy: Vector3=units[0].node.position
		if (enemy-actor.pos).normalized().dot(actor.forward())<0.30:
			g.fx.tracer(enemy,enemy+Vector3.UP*1.5,"#fe5d47",0.09,0.35)
	var amount := "%d / %d" % [count,required] if required>0 else "%d%%" % mini(100,progress*100/duration)
	s.goal.text=Ops.NAMES[mode]+"    "+amount
	status="Watch your back"
	match mode:
		"R": status="Signal locked" if near else "Return to the signal"
		"D": status="Tower %d%%   •   Touch base to repair"%battery
		"E","X": status="Destroy the leeches" if attached else ("Moving" if near else "Return to the circle")
		"S": status="Recover fuel" if drops.size()>0 else "Shoot drones for fuel"
		"M": status="Run! Dodge the orange rings"
		"P": status="Return the core" if carrying else ("Collect the core" if drops else "Break the nest")
		"H": status="Recover the record" if drops else "Track the gold scout"
	s.hint.text=s.bearing(s.point.position-actor.pos)+"    /    "+status+"    /    "+s.gun.to_upper()
	return progress>=duration and actor.alive

## Local tasks interrupt the firefights. No enemies spawn during these stages.
const LOCAL := ["C","B","L","K","V"]
const COLORS := ["#ffaa24","#4ff8c3","#ef4063","#9591ff"]
const MARKS := ["Sun","Wave","Rose","Moon"]
var signals := []
var route_nodes := []
var symbol := 0
var reveal := 0.0
var sequence := []
var cursor := 0
var charge := 0.0
var carrier: Node3D
var grace := 0.0

func local_setup() -> void:
	if mode=="C":
		for i in 4:
			var p := site+Vector3((i-1.5)*0.82,2.45,-0.1)
			var orb := world.mesh(Geo.sphere(0.27,12,8),Mats.glow(COLORS[i],2.0),p,root)
			world.sign_at(MARKS[i],Vector3.UP*0.51,0.004,orb)
			signals.append(orb)
		new_code()
	if mode=="B":
		carrier=world.group(site+Vector3.UP*2.7,root)
		world.mesh(Geo.torus(0.85,0.045,6,48),world.brass,Vector3.ZERO,carrier)
		world.block(Vector3.UP*0.47,Vector3(0.08,0.91,0.08),world.beacon,carrier)
	if mode in ["V","K","L"]:
		for k in 5:
			var p := Ops.location(id,k)
			if mode=="K":
				var survivor := world.group(p,root)
				var rig := ToyRig.new(Chars.CHARACTERS[Chars.ALL_BOTS[(id+k)%Chars.ALL_BOTS.size()]])
				survivor.add_child(rig)
				rig.rotation.z=1.08
				rig.position.y=0.28
				world.block(Vector3.UP*2,Vector3(0.62,0.17,0.14),world.ember,survivor)
				world.block(Vector3.UP*2,Vector3(0.17,0.62,0.14),world.ember,survivor)
				route_nodes.append(survivor)
			else:
				var stake := world.group(p,root)
				world.block(Vector3.UP*0.57,Vector3(0.14,1.16,0.14),world.brass,stake)
				world.mesh(Geo.sphere(0.22,10,6),world.beacon,Vector3.UP*1.18,stake)
				route_nodes.append(stake)
		target=route_nodes[0].position
		if mode=="L":
			carrier=world.group(target,root)
			world.mesh(Geo.sphere(0.28,12,8),world.beacon,Vector3.UP*1.3,carrier)
			world.mesh(Geo.torus(0.43,0.04),world.brass,Vector3.UP*1.3,carrier)
		if mode=="V":
			carrier=world.group(site,root)
			for side in [-1,1]:
				world.block(Vector3(0,0.53,side*4),Vector3(0.15,0.14,8),world.ember,carrier)

func new_code() -> void:
	sequence.clear()
	for k in 3+mini(3,count/2): sequence.append(rng.randi_range(0,3))
	reveal=0
	cursor=0
	symbol=0

func local_tick(s,dt: float,use: bool,cycle: bool,key: String,swap: String) -> bool:
	twist(s)
	var dist := actor.pos.distance_to(target)
	var done := false
	var tip := ""
	s.heading.text=Ops.LIST[id][2].to_upper()+"    /    "+Ops.NAMES[mode].to_upper()
	s.goal.text=Ops.NAMES[mode]
	match mode:
		"C":
			reveal+=dt
			var n := int(reveal/1.25)
			for i in 4: signals[i].scale=Vector3.ONE*(1.3 if n<sequence.size() and sequence[n]==i else 0.55)
			if n<sequence.size():
				s.goal.text="Remember   %d / %d     •     %s" % [n+1,sequence.size(),MARKS[sequence[n]]]
				tip="Watch the lamps in order"
			elif dist>5:
				tip="Return to the lamps"
			else:
				if cycle: symbol=(symbol+1)%4
				s.goal.text="Repeat   %d / %d     •     %s" % [cursor+1,sequence.size(),MARKS[symbol]]
				tip="%s   Change    /    %s   Enter    /    %d of 8 codes" % [swap,key,count]
				if use:
					if sequence[cursor]==symbol:
						cursor+=1
						g.audio.countdown(true)
						if cursor>=sequence.size():
							count+=1
							new_code()
					else:
						reveal=0
						cursor=0
						s.say("Radio|That signal didn’t match. Listen again.",2)
			progress=duration*count/8.0
			done=count>=8
		"B":
			# The spinning needle moves faster after each bank is repaired.
			charge=fposmod(charge+dt*(-1.35 if twisted else 1.0),5.0)
			var value := fmod(charge,5.0)
			carrier.rotation.z=-TAU*value/5.0
			var ready := value>=2.0 and value<=3.0
			s.goal.text="Lock at 40–60%%    /    %d%%    /    %d of 8" % [value*20,count]
			tip="%s   %s"%[key,"Lock now!" if ready else "Follow the needle"]
			if dist>5: tip="Return to the switchboard"
			elif use:
				if ready:
					count+=1
					g.audio.countdown(true)
					charge=3.1
				else:
					charge=0
					s.say("Radio|Wait for the needle to point down.",1.5)
			progress=duration*count/8.0
			done=count>=8
		"K":
			var survivor: Node3D=route_nodes[count]
			if dist<=3.3:
				charge+=dt
				var hit_window := fmod(charge,4.0)
				var opens := 3.1 if twisted else 2.6
				s.goal.text="Pulse %d of 3    /    %d BPM" % [cursor+1,60+int(25*sin(charge))]
				tip=key+("   Stabilize now!" if hit_window>=opens else "   Wait for the pulse")
				if use and hit_window>=opens:
					cursor+=1
					charge=0
					g.audio.countdown(true)
					survivor.get_child(0).rotation.z=1.08*(1.0-cursor/3.0)
					if cursor==3:
						survivor.hide()
						count+=1
						cursor=0
						done=count==3
						if not done: target=route_nodes[count].position
			else: tip="Reach the injured toy    /    %d of 3 safe"%count
			progress=duration*(count*3+cursor)/9.0
		"L":
			var leg := progress/(duration/5.0)
			var i := int(leg)%5
			var start: Vector3=route_nodes[i].position
			var finish: Vector3=route_nodes[(i+1)%5].position
			var mid := start.lerp(finish,fmod(leg,1.0))
			var sideways := (finish-start).normalized().cross(Vector3.UP)
			target=floor_at(mid+sideways*sin(leg*TAU)*(4.5 if twisted else 2.25))
			carrier.position=target
			carrier.rotation.y=elapsed*2
			if dist<4.5: progress+=dt
			s.goal.text="Follow the survey light    /    %d%%"%(progress*100/duration)
			tip="Recording the route" if dist<4.5 else "Return to the beam"
			done=progress>=duration
		"V":
			carrier.position=target
			carrier.rotation.y+=dt*(-2.3 if twisted else 1.55)
			var offset := carrier.to_local(actor.pos)
			grace-=dt
			if absf(offset.x)<0.38 and absf(offset.z)<8 and offset.y<0.48 and grace<=0:
				charge=maxf(0.0,charge-1.25)
				grace=1.2
				g.player.add_trauma(0.13)
			if dist<4.5: charge+=dt
			if charge>=10:
				charge=0
				count+=1
				target=route_nodes[count%5].position
				g.audio.countdown(true)
			progress=duration*(count*10+charge)/30
			s.goal.text="Sweep %d / 3    •    %d%%" % [mini(count+1,3),charge*10]
			tip="Jump the red beam" if dist<4.5 else "Reach the next scanner"
			done=count==3
	s.hint.text=s.bearing(target-actor.pos)+"    /    "+tip
	s.point.position=target
	circle.position=target+Vector3.UP*0.15
	return done
