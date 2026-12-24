extends RefCounted
## The jobs in chapters 8 and 9 (route beat kinds). runner.gd calls prepare() when a beat starts, tick() every frame
## (true = this beat is handled here) and clear() whenever the world is rebuilt or the story closes, so nothing
## here (darkness, moon gravity, the boss bar) can leak out of its beat.
##   beams      cross the backlot between sweeping searchlights
##   mirrors    turn four mirrors until the projector's beam reaches the screen
##   takes      three fights on a film set, each with its own rule (blades only, lights out, moon gravity)
##   lineup     four Dazzles, one real: question them, then pick
##   candles    light the candles along a freezing window sill before the cold gets you
##   dolls      collect three keys while nutcrackers creep up whenever you aren't looking
##   lamplighter the last boss, three phases
const Sites = preload("res://scripts/story/sites.gd")

var r  # runner
var kind := ""
var t := 0.0
## the furthest boss phase reached: a restart picks the fight up there
var boss_phase := 0

func _init(runner) -> void:
	r=runner

func clear() -> void:
	kind=""
	Actor.gravity_scale=1.0
	dark(false)
	if is_instance_valid(r.field_bar): r.field_bar.hide()
	brood_unit={}
	wicks.clear()
	doll_list.clear()
	fires.clear()

func dark(on: bool) -> void:
	if r.g and r.g.weather: r.g.weather.power_cut=on

func handles(k: String) -> bool:
	return k in ["beams","mirrors","takes","lineup","candles","dolls","lamplighter"]

## Fight music while something here is after you.
func hot() -> bool:
	match kind:
		"takes": return take_state=="fight"
		"lamplighter": return true
	return false

func prepare(step: Array) -> void:
	kind=step[0] if handles(step[0]) else ""
	if kind=="": return
	t=0.0
	var p: Dictionary=step[4]
	match kind:
		"beams": beams_start(p)
		"mirrors": mirrors_start(p)
		"takes": takes_start(step)
		"lineup": lineup_start(p)
		"candles": candles_start(p)
		"dolls": dolls_start(p)
		"lamplighter": boss_start(step)

func tick(dt: float, use: bool, step: Array) -> bool:
	if not handles(step[0]): return false
	t+=dt
	r.goal.text=step[1]
	match step[0]:
		"beams": beams_tick(dt,step)
		"mirrors": mirrors_tick(dt,use,step)
		"takes": takes_tick(dt,step)
		"lineup": lineup_tick(dt,use,step)
		"candles": candles_tick(dt,step)
		"dolls": dolls_tick(dt,use,step)
		"lamplighter": boss_tick(dt,step)
	return true

func done() -> void:
	clear()
	r.advance()

func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x-b.x,a.z-b.z).length()

func bar(k: float) -> String:
	var n := int(round(clampf(k,0,1)*8))
	return "▮".repeat(n)+"▯".repeat(8-n)

static func haze(tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.albedo_color=tint
	return m

# ------------------------------------------------------------------ searchlights
const SPOT := 2.3
var lights := []
var alert := 0.0
var alarm_cd := 0.0

func beams_start(p: Dictionary) -> void:
	lights.clear()
	alert=0.0
	alarm_cd=0.0
	for i in p.towers.size():
		var from: Vector3=p.towers[i]
		var node: Node3D=r.world.group(Vector3.ZERO)
		r.objective_nodes.append(node)
		var cone := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius=0.22
		cyl.bottom_radius=SPOT
		cyl.height=1.0
		cyl.radial_segments=20
		cyl.rings=1
		cyl.cap_top=false
		cyl.cap_bottom=false
		cone.mesh=cyl
		cone.material_override=haze(Color(1.0,0.93,0.68,0.13))
		cone.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(cone)
		var ring: MeshInstance3D=r.world.mesh(Geo.torus(SPOT,0.07,5,36),Mats.glow("#ffe9a8",2.2),Vector3.ZERO,node)
		ring.rotation.x=PI/2
		var pool: MeshInstance3D=r.world.mesh(Geo.cylinder(SPOT,SPOT,0.02,30),haze(Color(1.0,0.93,0.68,0.3)),Vector3.ZERO,node)
		pool.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var glow: OmniLight3D=r.world.lamp(Vector3.ZERO,"#ffe9a8",6.0,2.0,node)
		r.world.mesh(Geo.sphere(0.45,12,8),Mats.glow("#fff3cc",3.0),from,node)
		lights.append({"from":from,"cone":cone,"ring":ring,"pool":pool,"glow":glow,"path":p.paths[i],"at":Vector3.ZERO})
	beams_move()

## Each light swings between two points at its own steady pace, so it can be learned.
func beams_move() -> void:
	for l in lights:
		var path: Array=l.path
		var k: float=0.5-0.5*cos(t*TAU/float(path[2])+float(path[3]))
		var at: Vector3=(path[0] as Vector3).lerp(path[1],k)
		l.at=at
		l.ring.position=at+Vector3.UP*0.08
		l.pool.position=at+Vector3.UP*0.05
		l.glow.position=at+Vector3.UP*1.3
		var up: Vector3=(l.from as Vector3)-at
		var y := up.normalized()
		var x := y.cross(Vector3.FORWARD).normalized()
		l.cone.transform=Transform3D(Basis(x,up,x.cross(y)),at+up*0.5)

func beams_tick(dt: float, step: Array) -> void:
	beams_move()
	r.brood.update(dt,r.actor)
	alarm_cd-=dt
	var seen := false
	for l in lights:
		if flat(r.actor.pos,l.at)<SPOT and r.g.phys.los(l.from,r.actor.chest_pos(),true): seen=true
	if seen and alarm_cd<=0: alert+=dt/(1.1 if r.actor.crouching else 0.6)
	else: alert=maxf(0.0,alert-dt*0.7)
	if alert>=1.0:
		alert=0.0
		alarm_cd=6.0
		r.g.audio.countdown(false)
		r.say("Usher|INTRUDER ON SET! Places, everybody!",2.5)
		if r.brood.units.size()<5: r.brood.spawn_mix(["trooper","stalker"],r.actor.pos,8.0)
	var end: Vector3=step[2]
	r.point.position=end
	if flat(r.actor.pos,end)<3.0:
		if r.fight_hint(step): return
		done()
		return
	var state := "Stay out of the lights"
	if seen: state="IN THE LIGHT   %s"%bar(alert)
	elif not r.brood.units.is_empty(): state="%d ushers after you"%r.brood.units.size()
	r.hint.text="%s    /    %s"%[state,r.bearing(end-r.actor.pos)]

# ------------------------------------------------------------------ mirrors
var mirrors := []
var source := Vector3.ZERO
var screen := Vector3.ZERO
var links := []
var solved := 0
var best := 0
var burn := -1.0
const BEAM_Y := 1.5

static func heading(d: Vector3) -> int:
	return posmod(int(round(atan2(d.x,-d.z)/(PI/4))),8)

static func aim(i: int) -> Vector3:
	return Vector3(sin(i*PI/4),0,-cos(i*PI/4))

func mirrors_start(p: Dictionary) -> void:
	mirrors.clear()
	links.clear()
	solved=0
	best=0
	burn=-1.0
	source=p.source
	screen=p.screen
	for i in p.mirrors.size():
		var at: Vector3=p.mirrors[i]
		var next: Vector3=p.mirrors[i+1] if i+1<p.mirrors.size() else screen
		var right := heading(next-at)
		var node: Node3D=r.world.group(at)
		r.objective_nodes.append(node)
		r.world.mesh(Geo.cylinder(0.55,0.7,0.25,16),r.world.steel,Vector3.UP*0.12,node)
		r.world.mesh(Geo.cylinder(0.09,0.09,1.0,10),r.world.brass,Vector3.UP*0.6,node)
		var head: Node3D=r.world.group(Vector3.UP*BEAM_Y,node)
		var glass: MeshInstance3D=r.world.mesh(Geo.cylinder(0.62,0.62,0.07,28),Mats.metal("#e8f2ff",0.04),Vector3.ZERO,head)
		glass.rotation.x=PI/2
		r.world.mesh(Geo.torus(0.64,0.07,7,28),r.world.brass,Vector3.ZERO,head)
		# an arrow on the rim shows where the light will go
		var tip: MeshInstance3D=r.world.mesh(Geo.cone(0.13,0.4,8),r.world.beacon,Vector3(0,0,-0.75),head)
		tip.rotation.x=-PI/2
		mirrors.append({"at":at,"head":head,"right":right,"turn":posmod(right+[3,5,2,6][i%4],8)})
	for i in mirrors.size()+1:
		var beam: MeshInstance3D=r.world.mesh(Geo.box(0.12,0.12,1.0),Mats.glow("#fff0b8",4.0),Vector3.ZERO)
		beam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.objective_nodes.append(beam)
		links.append(beam)
	trace()

func link(i: int, a: Vector3, b: Vector3) -> void:
	var beam: MeshInstance3D=links[i]
	beam.show()
	beam.position=(a+b)*0.5+Vector3.UP*BEAM_Y
	beam.rotation=Vector3(0,atan2(b.x-a.x,b.z-a.z),0)
	beam.scale=Vector3(1,1,maxf(0.1,flat(a,b)))

## Follow the light from the projector: how many mirrors in a row send it the right way.
func trace() -> void:
	for l in links: l.hide()
	solved=0
	if mirrors.is_empty(): return
	link(0,source,mirrors[0].at)
	for i in mirrors.size():
		var m: Dictionary=mirrors[i]
		m.head.rotation.y=-int(m.turn)*PI/4
		if solved<i: continue
		if m.turn==m.right:
			link(i+1,m.at,mirrors[i+1].at if i+1<mirrors.size() else screen)
			solved+=1
		else:
			var dir := aim(m.turn)
			var hit: float=r.g.phys.ray_dist(m.at+Vector3.UP*BEAM_Y+dir*0.8,dir,14.0,true)
			link(i+1,m.at,m.at+dir*(14.0 if hit==INF else hit+0.8))

func mirrors_tick(dt: float, use: bool, step: Array) -> void:
	r.brood.update(dt,r.actor)
	var p: Dictionary=step[4]
	if burn>=0:
		burn+=dt
		var picture = r.world.get_node_or_null("picture")
		if picture:
			picture.material_override.albedo_color=Color(1.0,0.93,0.8).lerp(Color(0.05,0.03,0.03),clampf(burn/2.2,0,1))
		if burn>0.5 and burn-dt<=0.5:
			r.g.fx.explosion(screen+Vector3.UP*5,Vector3.UP,["#ff9b3a","#ffd27a","#c33b1d"],true)
			r.g.audio.collapse_land(screen)
		if burn<2.4: return
		if r.fight_hint(step): return
		done()
		return
	var near := {}
	for m in mirrors:
		if flat(r.actor.pos,m.at)<2.2: near=m
	if use and not near.is_empty():
		near.turn=posmod(int(near.turn)+1,8)
		r.g.audio.weapon_switch()
		trace()
		if solved>best:
			best=solved
			r.g.audio.pickup("ammo")
			if solved==mirrors.size():
				burn=0.0
				r.say("You|It’s burning through! Look at the windows go!",3)
			else:
				r.say("You|%s"%["That’s one. The light jumps to the next.","Two. The picture just flickered.","Three. One more and it hits the screen."][mini(solved-1,2)],3)
			if solved-1<p.waves.size() and not p.waves[solved-1].is_empty(): r.brood.spawn_mix(p.waves[solved-1],r.actor.pos,10.0)
			return
	var target: Vector3=mirrors[mini(solved,mirrors.size()-1)].at
	r.point.position=target+Vector3.UP*2.2
	r.goal.text="%s    /    %d of %d"%[step[1],solved,mirrors.size()]
	if not near.is_empty(): r.hint.text="%s  Turn the mirror"%GInput.action_name("inspect")
	else: r.hint.text="%s%s"%[("%d ushers    /    "%r.brood.units.size()) if not r.brood.units.is_empty() else "",r.bearing(target-r.actor.pos)]

# ------------------------------------------------------------------ the three takes
var take := 0
var take_state := ""
var take_t := 0.0
var kept_gun := ""
const TAKES := [["Take one    /    Swords and sandals","Blades only"],["Take two    /    Night scene","Lights out"],["Take three    /    The moon picture","Light gravity"]]

func takes_start(step: Array) -> void:
	take=0
	kept_gun=r.gun if r.gun!="knife" else ""
	call_take(step)

func call_take(step: Array) -> void:
	take_state="clap"
	take_t=3.2
	Actor.gravity_scale=1.0
	dark(false)
	r.actor.health=r.actor.max_health
	r.say(["Loudspeaker|TAKE ONE. SWORDS AND SANDALS. BLASTERS DOWN, PLEASE.","Loudspeaker|TAKE TWO. NIGHT SCENE. KILL THE LIGHTS.","Loudspeaker|TAKE THREE. THE MOON PICTURE. KILL THE WEIGHT."][take],3.2)
	r.g.audio.countdown(false)
	if take==1 and kept_gun!="": r.equip(kept_gun)
	r.point.position=step[2]

func takes_tick(dt: float, step: Array) -> void:
	if take==0 and r.gun!="knife": r.equip("knife")
	r.brood.update(dt,r.actor)
	r.goal.text=TAKES[take][0]
	if take_state=="clap":
		take_t-=dt
		r.hint.text="%s    /    Action in %d"%[TAKES[take][1],int(ceilf(maxf(0,take_t)))]
		if take_t<=0:
			take_state="fight"
			r.g.audio.countdown(true)
			r.g.audio.impact("wood",r.actor.pos,1.0)
			if take==1: dark(true)
			if take==2: Actor.gravity_scale=0.38
			r.brood.spawn_mix(step[4].waves[take],step[2],9.0)
		return
	if not r.brood.units.is_empty():
		var goal: String=r.goal.text
		r.fight_hint(step)
		r.goal.text=goal
		r.hint.text=TAKES[take][1]+"    /    "+r.hint.text
		return
	take+=1
	if take>=TAKES.size():
		take=TAKES.size()-1
		done()
		return
	call_take(step)

# ------------------------------------------------------------------ the line-up
var suspects := []
var sorting := false

func lineup_start(p: Dictionary) -> void:
	suspects.clear()
	sorting=false
	r.allies.clear()
	var real: ToyRig=r.world.cast.get("duchessDazzle")
	if is_instance_valid(real): real.hide()
	var order := range(p.answers.size())
	order.shuffle()
	for i in p.spots.size():
		var who: Dictionary=p.answers[order[i]]
		var rig := ToyRig.new(Chars.CHARACTERS["duchessDazzle"])
		r.world.add_child(rig)
		r.world.animators.append(rig)
		rig.position=r.clear_spot(p.spots[i])
		r.objective_nodes.append(rig)
		var mark: Node3D=r.world.marker(rig.position+Vector3.UP*2.05)
		r.objective_nodes.append(mark)
		suspects.append({"rig":rig,"mark":mark,"lines":who.lines,"real":who.get("real",false),"asked":false,"tell":who.get("tell","")})
	r.point.hide()

func lineup_tick(dt: float, use: bool, step: Array) -> void:
	r.brood.update(dt,r.actor)
	if sorting:
		if r.fight_hint(step): return
		done()
		return
	var near := {}
	var close := 2.6
	var asked := 0
	for s in suspects:
		if s.asked: asked+=1
		var d := flat(r.actor.pos,s.rig.position)
		if d<close:
			close=d
			near=s
	r.point.hide()
	if near.is_empty():
		r.hint.text=("%d aliens    /    "%r.brood.units.size() if not r.brood.units.is_empty() else "")+"Question each one    /    %d of %d asked"%[asked,suspects.size()]
		return
	var again: bool=r.g.input.act_pressed("weapon2")
	r.hint.text="%s  Ask what she remembers"%GInput.action_name("inspect") if not near.asked else "%s  This is the real Dazzle     /     %s  Ask again"%[GInput.action_name("inspect"),GInput.action_name("weapon2")]
	if (use and not near.asked) or again:
		near.asked=true
		near.mark.hide()
		r.world.cast["duchessDazzle"]=near.rig
		r.converse(near.lines,Callable(),near.rig)
	elif use: accuse(near)

func accuse(s: Dictionary) -> void:
	if not s.real:
		r.say("Snap|Wrong one! %s"%s.tell,5)
		unmask(s)
		return
	sorting=true
	for other in suspects.duplicate():
		if other!=s: unmask(other)
	# the real one takes her place among your friends
	var own = null
	for h in r.hub_people:
		if h.key=="dazzle": own=h.rig
	if is_instance_valid(own):
		own.position=s.rig.position
		own.show()
		r.world.cast["duchessDazzle"]=own
	s.rig.hide()
	s.mark.hide()
	r.say("Dazzle|Finally! Do you know how annoying it is to be stood next to yourself? Behind you!",4)

func unmask(s: Dictionary) -> void:
	suspects.erase(s)
	s.rig.hide()
	s.mark.hide()
	r.g.fx.explosion(s.rig.position+Vector3.UP,Vector3.UP,["#7647ad","#ff2642","#2ec4b6"],true)
	r.brood.spawn_mix(["stalker","trooper"],s.rig.position,3.0)

# ------------------------------------------------------------------ candles
var candle_list := []
var cold := 0.0
var hold_t := 0.0
const GUST_EVERY := 9.0
const GUST := 3.0

func candles_start(p: Dictionary) -> void:
	candle_list.clear()
	cold=0.0
	hold_t=0.0
	var wax := Mats.plastic("#f4ead2",{"rough":0.6})
	for at in p.candles:
		var node: Node3D=r.world.group(at)
		r.objective_nodes.append(node)
		r.world.mesh(Geo.cylinder(0.95,1.05,0.18,20),r.world.brass,Vector3.UP*0.09,node)
		r.world.mesh(Geo.cylinder(0.42,0.46,1.5,18),wax,Vector3.UP*0.9,node)
		r.world.mesh(Geo.cylinder(0.04,0.04,0.2,6),r.world.coal,Vector3.UP*1.74,node)
		var flame: MeshInstance3D=r.world.mesh(Geo.cone(0.19,0.6,9),Mats.glow("#ffd27a",3.4),Vector3.UP*2.1,node)
		var light: OmniLight3D=r.world.lamp(Vector3.UP*2.3,"#ffae57",11,2.6,node)
		var ring: MeshInstance3D=r.world.mesh(Geo.torus(4.2,0.05,5,48),r.world.ember,Vector3.UP*0.07,node)
		ring.rotation.x=PI/2
		for n in [flame,light,ring]: n.hide()
		candle_list.append({"at":at,"flame":flame,"light":light,"ring":ring,"lit":false})

func candles_tick(dt: float, step: Array) -> void:
	r.brood.update(dt,r.actor)
	var p: Dictionary=step[4]
	var gust: bool=fmod(t,GUST_EVERY)>GUST_EVERY-GUST
	var warm := false
	var near := {}
	var left := 0
	var target: Vector3=step[2]
	var far := INF
	for c in candle_list:
		var d := flat(r.actor.pos,c.at)
		if c.lit:
			if d<4.2: warm=true
			c.light.light_energy=2.6+0.3*sin(t*11+c.at.z)
			continue
		left+=1
		if d<far:
			far=d
			target=c.at
		if d<2.4: near=c
	cold=clampf(cold+dt*(-32.0 if warm else (11.0 if gust else 5.0)),0,100)
	if cold>=100: r.g.combat.apply_damage(r.actor,null,11.0*dt,false,r.actor.pos,"block",Vector3.UP)
	r.field_bar.show()
	r.field_bar.value=100.0-cold
	r.region_fog(6.0 if gust else 9.0,26.0 if gust else 46.0)
	if gust: r.g.player.add_trauma(0.02)
	r.point.position=target+Vector3.UP*(0.0 if left==0 else 2.6)
	r.goal.text="%s    /    %d of %d"%[step[1],candle_list.size()-left,candle_list.size()]
	if not near.is_empty() and r.g.input.act("inspect"): hold_t+=dt
	else: hold_t=maxf(0.0,hold_t-dt*2)
	if hold_t>=1.2 and not near.is_empty():
		hold_t=0.0
		near.lit=true
		for n in [near.flame,near.light,near.ring]: n.show()
		r.g.audio.pickup("ammo")
		var lit: int=candle_list.size()-left
		if lit<p.waves.size() and not p.waves[lit].is_empty(): r.brood.spawn_mix(p.waves[lit],near.at,8.0)
		return
	var state := "Warm" if warm else ("FREEZING! Find a flame" if cold>=100 else ("Wind’s up! Get to a flame" if gust else "Warmth %d%%"%int(100-cold)))
	if not near.is_empty(): r.hint.text="Hold %s  Light the candle   %s"%[GInput.action_name("inspect"),bar(hold_t/1.2)]
	elif left>0: r.hint.text="%s%s    /    %s"%[state,("    /    %d aliens"%r.brood.units.size()) if not r.brood.units.is_empty() else "",r.bearing(target-r.actor.pos)]
	else:
		if r.fight_hint(step): return
		r.hint.text="%s    /    The old lantern    /    %s"%[state,r.bearing(target-r.actor.pos)]
		if flat(r.actor.pos,step[2])<3.0: done()

# ------------------------------------------------------------------ nutcrackers
## They creep towards you, but never while you can see them. Shots do nothing. The bulbs dip now and then, and
## for that moment nobody is watching.
var doll_list := []
var keys := []
var dip := 0.0

func doll_model() -> Node3D:
	var w = r.world
	var n: Node3D=w.group(Vector3.ZERO)
	var red := Mats.plastic("#b3202c",{"rough":0.4})
	var blue := Mats.plastic("#23356e",{"rough":0.4})
	var skin := Mats.plastic("#e8b98f",{"rough":0.5})
	var white := Mats.plastic("#f3efe4",{"rough":0.8})
	for side in [-1,1]:
		w.mesh(Geo.cylinder(0.13,0.15,0.9,10),blue,Vector3(side*0.19,0.5,0),n)
		w.block(Vector3(side*0.19,0.09,-0.07),Vector3(0.26,0.18,0.44),w.coal,n,0.04)
		w.mesh(Geo.cylinder(0.1,0.1,0.95,9),red,Vector3(side*0.46,1.3,-0.03),n)
		w.mesh(Geo.sphere(0.12,9,6),skin,Vector3(side*0.46,0.8,-0.05),n)
		w.block(Vector3(side*0.42,1.74,0),Vector3(0.34,0.1,0.36),w.brass,n,0.03)
		w.mesh(Geo.sphere(0.055,8,6),Mats.glow("#fff4d0",1.6),Vector3(side*0.11,2.12,-0.235),n)
	w.mesh(Geo.cylinder(0.33,0.36,0.85,14),red,Vector3(0,1.35,0),n)
	w.block(Vector3(0,1.0,0),Vector3(0.76,0.12,0.7),w.brass,n,0.03)
	for k in 3: w.mesh(Geo.sphere(0.045,7,5),w.brass,Vector3(0,1.2+k*0.17,-0.35),n)
	w.mesh(Geo.cylinder(0.25,0.24,0.5,14),skin,Vector3(0,2.05,0),n)
	# the jaw, teeth and beard
	w.block(Vector3(0,1.93,-0.23),Vector3(0.3,0.12,0.06),white,n,0.01)
	w.block(Vector3(0,1.8,-0.21),Vector3(0.32,0.2,0.12),white,n,0.04)
	w.block(Vector3(0,2.02,-0.27),Vector3(0.36,0.05,0.05),w.coal,n)
	w.mesh(Geo.cylinder(0.27,0.29,0.55,16),w.coal,Vector3(0,2.55,0),n)
	w.mesh(Geo.cylinder(0.3,0.3,0.07,16),w.brass,Vector3(0,2.32,0),n)
	return n

func dolls_start(p: Dictionary) -> void:
	doll_list.clear()
	keys.clear()
	dip=0.0
	for at in p.dolls:
		var home: Vector3=r.clear_spot(at)
		var node: Node3D=doll_model()
		node.position=home
		r.objective_nodes.append(node)
		doll_list.append({"root":node,"home":home,"awake":doll_list.size()<2,"tick":0.0})
	for at in p.keys:
		var node: Node3D=r.world.group(at)
		r.objective_nodes.append(node)
		var glass := Mats.glow("#9fe6ff",1.8)
		r.world.block(Vector3(0,0.4,0),Vector3(0.8,0.8,0.8),r.world.wood,node,0.05)
		var key: Node3D=r.world.group(Vector3.UP*1.25,node)
		r.world.mesh(Geo.torus(0.17,0.05,6,18),glass,Vector3(0,0.2,0),key)
		r.world.block(Vector3(0,-0.12,0),Vector3(0.08,0.5,0.08),glass,key)
		r.world.block(Vector3(0.1,-0.3,0),Vector3(0.18,0.07,0.07),glass,key)
		keys.append({"at":at,"node":node,"key":key,"got":false})

func watched(node: Node3D) -> bool:
	var eye: Vector3=r.actor.eye_pos()
	var to: Vector3=node.position+Vector3.UP*1.5-eye
	var side := Vector2(to.x,to.z)
	if side.length()<0.05: return true
	var look := Vector2(-sin(r.actor.yaw),-cos(r.actor.yaw))
	if side.normalized().dot(look)<0.5: return false
	return r.g.phys.los(eye,node.position+Vector3.UP*1.5,true) or r.g.phys.los(eye,node.position+Vector3.UP*2.4,true)

func dolls_tick(dt: float, use: bool, step: Array) -> void:
	var got := 0
	var target := Vector3.ZERO
	var far := INF
	var near := {}
	for k in keys:
		k.key.rotation.y+=dt*1.6
		if k.got:
			got+=1
			continue
		var d := flat(r.actor.pos,k.at)
		if d<far:
			far=d
			target=k.at
		if d<2.3: near=k
	var was := dip>0
	dip=maxf(0.0,dip-dt)
	if fmod(t,11.0)<dt and t>5.0:
		dip=0.7
		r.g.audio.impact("metal",r.actor.pos,0.5)
	if (dip>0)!=was and not Settings.get_v("reducedMotion"): dark(dip>0)
	var closest := INF
	for d in doll_list:
		if not d.awake: continue
		var node: Node3D=d.root
		var gap := flat(r.actor.pos,node.position)
		closest=minf(closest,gap)
		if dip<=0 and watched(node): continue
		var to: Vector3=r.actor.pos-node.position
		to.y=0
		if gap>0.05: node.rotation.y=atan2(-to.x,-to.z)
		if gap>1.0: r.brood.stride({"root":node},to.normalized()*(3.6+0.35*got),dt)
		d.tick-=dt
		if d.tick<=0:
			d.tick=0.42
			r.g.audio.footstep("wood",node.position,0.9)
		if gap<1.15:
			r.g.combat.apply_damage(r.actor,null,28,false,r.actor.pos,"block",to.normalized())
			r.g.player.add_trauma(0.6)
			r.g.audio.punch(true,node.position)
			node.position=d.home
			r.say("You|It was right behind me!",2)
	if use and not near.is_empty():
		near.got=true
		near.key.hide()
		r.g.audio.pickup("weapon")
		got+=1
		if got<=2 and got+1<doll_list.size(): doll_list[got+1].awake=true
		if got>=keys.size():
			done()
			return
		r.say("You|%s"%["One key. …Was that one always facing me?","Two. I can hear wooden feet."][got-1],3)
		return
	r.point.position=target+Vector3.UP*1.8
	r.goal.text="%s    /    %d of %d"%[step[1],got,keys.size()]
	r.hint.text=("%s  Take the key"%GInput.action_name("inspect")) if not near.is_empty() else "They only move when you look away    /    %s%s"%["CLOSE!    /    " if closest<5 else "",r.bearing(target-r.actor.pos)]

# ------------------------------------------------------------------ the Lamplighter
## Phase 1: three little lanterns shield it; break them and it drops, open, for a few seconds.
## Phase 2: it puts the city out and hides in the dark; light three braziers to find it.
## Phase 3: it burns itself for fuel; jump the turning beams and the rings while it stays open.
const BOSS_HP := 4200.0
var brood_unit := {}
var wicks := []
var fires := []
var braziers := []
var centre := Vector3.ZERO
var phase := 0
var open_t := 0.0
var fire_t := 0.0
var wave_t := 0.0
var sweep: Node3D
var sweep_a := 0.0
var burnt := 0.0
var pulses := []

func unit(node: Node3D, k: String, hp: float) -> Dictionary:
	return {"root":node,"kind":k,"hp":hp,"max":hp,"cd":9999.0,"state":"move","t":0.0,"i":0,"seed":0.0,"dir":Vector3.ZERO,"hit":false,"burst":0,"lane":null,"legs":[]}

static func boss_model(w, parent: Node3D = null) -> Node3D:
	var n: Node3D=w.group(Vector3.ZERO,parent)
	var cloak := Real.mat("rough_linen",{"tint":"#1d1a30","scale":1.5})
	var trim := Mats.metal("#8b6a3f",0.35)
	var glow := Mats.glow("#ffb347",3.2)
	w.mesh(Geo.cylinder(0.55,1.55,2.9,18),cloak,Vector3(0,1.1,0),n)
	for k in 9:
		var a := k*TAU/9
		var rag: MeshInstance3D=w.mesh(Geo.cone(0.34,1.2,5),cloak,Vector3(cos(a)*1.25,-0.75,sin(a)*1.25),n)
		rag.rotation.x=PI
	w.mesh(Geo.sphere(0.85,16,10),cloak,Vector3(0,2.5,0),n).scale=Vector3(1.35,0.7,1.0)
	w.mesh(Geo.torus(0.62,0.09,7,26),trim,Vector3(0,2.75,0),n).rotation.x=PI/2
	# a lamp where the head should be
	w.mesh(Geo.sphere(0.4,14,10),glow,Vector3(0,3.35,0),n)
	for k in 6:
		var a := k*TAU/6
		w.block(Vector3(cos(a)*0.44,3.35,sin(a)*0.44),Vector3(0.07,0.95,0.07),trim,n)
	w.mesh(Geo.cone(0.72,0.75,6),trim,Vector3(0,4.15,0),n)
	w.mesh(Geo.cylinder(0.56,0.56,0.1,6),trim,Vector3(0,2.88,0),n)
	for side in [-1,1]:
		var arm: Node3D=w.group(Vector3(side*1.05,2.5,0),n)
		arm.rotation=Vector3(0.75,0,side*0.35)
		w.mesh(Geo.cylinder(0.2,0.13,1.9,9),cloak,Vector3(0,-0.9,0),arm)
		for k in 3: w.mesh(Geo.cone(0.05,0.5,5),trim,Vector3((k-1)*0.1,-2.05,0),arm).rotation.x=PI
	# the long hook it snuffs lamps with
	var pole: Node3D=w.group(Vector3(1.75,1.7,-1.2),n)
	w.mesh(Geo.cylinder(0.06,0.06,5.2,8),trim,Vector3.UP*0.6,pole)
	w.mesh(Geo.torus(0.42,0.06,6,16),trim,Vector3(0,3.4,-0.35),pole).rotation.y=PI/2
	w.lamp(Vector3(0,3.35,0),"#ffb347",13,2.6,n)
	return n

func boss_start(step: Array) -> void:
	r.brood.clear()
	centre=step[2]
	phase=boss_phase
	open_t=0.0
	fire_t=2.0
	wave_t=6.0
	fires.clear()
	wicks.clear()
	braziers.clear()
	pulses.clear()
	sweep=null
	var node := boss_model(r.world)
	node.position=centre+Vector3(0,9,-8)
	brood_unit=unit(node,"lamplighter",BOSS_HP)
	brood_unit.hp=BOSS_HP*(3-phase)/3.0
	r.brood.units.append(brood_unit)
	for at in step[4].braziers:
		var b: Node3D=r.world.group(r.clear_spot(at,0.5))
		r.objective_nodes.append(b)
		r.world.mesh(Geo.cylinder(0.62,0.4,0.5,12),r.world.brass,Vector3.UP*1.0,b)
		r.world.mesh(Geo.cylinder(0.12,0.3,0.8,9),r.world.steel,Vector3.UP*0.4,b)
		r.world.solid(b.position+Vector3.UP*0.6,Vector3(0.7,1.2,0.7))
		var flame: MeshInstance3D=r.world.mesh(Geo.cone(0.4,1.1,9),r.world.ember,Vector3.UP*1.7,b)
		var light: OmniLight3D=r.world.lamp(Vector3.UP*2.2,"#ff9b4a",13,3.0,b)
		braziers.append({"at":b.position,"flame":flame,"light":light,"lit":true})
	r.field_bar.show()
	enter(phase)

func enter(p: int) -> void:
	phase=p
	boss_phase=maxi(boss_phase,p)
	open_t=0.0
	brood_unit.floor=BOSS_HP*(2-p)/3.0
	match p:
		0: make_wicks()
		1:
			r.say("Lamplighter|SUCH A LOT OF WINDOWS. LET ME PUT THEM OUT.",4)
			darken()
		2:
			r.say("Lamplighter|THEN I WILL BURN WHAT IS LEFT OF ME.",4)
			dark(false)
			brood_unit.root.show()
			sweep=r.world.group(centre)
			r.objective_nodes.append(sweep)
			for k in 2:
				var arm: Node3D=r.world.group(Vector3.ZERO,sweep)
				arm.rotation.y=k*PI
				r.world.block(Vector3(0,0.42,10.5),Vector3(0.16,0.13,13),r.world.ember,arm)
			sweep_a=0.0

func make_wicks() -> void:
	for w in wicks: r.brood.units.erase(w)
	wicks.clear()
	for k in 3:
		var node: Node3D=r.world.group(brood_unit.root.position)
		r.world.mesh(Geo.sphere(0.3,12,8),Mats.glow("#ff7a2a",3.0),Vector3.ZERO,node)
		r.world.mesh(Geo.torus(0.4,0.05,6,18),r.world.brass,Vector3.ZERO,node)
		r.world.mesh(Geo.cone(0.35,0.3,6),r.world.brass,Vector3.UP*0.42,node)
		var u := unit(node,"wick",120.0)
		u.i=k
		wicks.append(u)
		r.brood.units.append(u)

func darken() -> void:
	dark(true)
	brood_unit.root.hide()
	for b in braziers:
		b.lit=false
		b.flame.hide()
		b.light.hide()
	hold_t=0.0
	r.g.audio.cloak(true)

func expose(seconds: float) -> void:
	open_t=seconds
	r.g.audio.collapse_land(brood_unit.root.position)
	r.g.player.add_trauma(0.3)

## A ring where the fire will land, about a second of warning.
func drop_fire(at: Vector3) -> void:
	var p := at
	p.y=r.brood.floor_y(Vector3(at.x,r.actor.pos.y,at.z))
	var ring: MeshInstance3D=r.world.mesh(Geo.torus(2.3,0.08,6,36),r.world.ember,p+Vector3.UP*0.12)
	ring.rotation.x=PI/2
	r.objective_nodes.append(ring)
	fires.append({"at":p,"ring":ring,"t":1.15})

func boss_tick(dt: float, step: Array) -> void:
	var u := brood_unit
	r.brood.update(dt,r.actor)
	if u.is_empty() or not r.brood.units.has(u):
		dark(false)
		r.brood.clear()
		done()
		return
	var node: Node3D=u.root
	var me: Vector3=r.actor.pos
	open_t=maxf(0.0,open_t-dt)
	# where it floats: circling the plaza, low when it's open
	var a := t*(0.22 if phase<2 else 0.32)
	var want := centre+Vector3(cos(a)*8.5,0,sin(a)*8.5)
	var ground: float=r.brood.floor_y(Vector3(want.x,centre.y,want.z))
	want.y=minf(ground,centre.y+3.0)+(1.7 if open_t<=0 and phase<2 else 1.0)+sin(t*1.7)*0.18
	if open_t>0:
		want.x=node.position.x
		want.z=node.position.z
	node.position=node.position.lerp(want,minf(1.0,dt*1.6))
	node.rotation.y=lerp_angle(node.rotation.y,atan2(-(me.x-node.position.x),-(me.z-node.position.z)),minf(1.0,dt*3))
	node.rotation.x=lerpf(node.rotation.x,0.35 if open_t>0 and phase<2 else 0.0,minf(1.0,dt*4))
	u.shut=phase<2 and open_t<=0
	r.field_bar.show()
	r.field_bar.value=100.0*u.hp/BOSS_HP
	if u.hp<=float(u.floor)+0.5 and phase<2:
		enter(phase+1)
		return
	# falling fire, everywhere you stand
	fire_t-=dt
	if fire_t<=0 and open_t<=0:
		fire_t=[2.7,3.0,3.1][phase]
		drop_fire(me)
		if phase!=1:
			var lead: Vector3=r.actor.vel*0.8
			drop_fire(me+Vector3(lead.x,0,lead.z).limit_length(6.0)+Vector3(0.1,0,0))
		r.g.audio.whistle(me+Vector3.UP*6)
	for f in fires.duplicate():
		f.t-=dt
		f.ring.scale=Vector3.ONE*(0.55+0.45*clampf(1.0-f.t/1.15,0,1))
		if f.t>0: continue
		r.g.fx.explosion(f.at,Vector3.UP,["#ff9b3a","#ffd27a","#c33b1d"],false)
		r.g.audio.impact("wood",f.at,0.9)
		if flat(me,f.at)<2.3 and absf(me.y-f.at.y)<2.2:
			r.g.combat.apply_damage(r.actor,null,19,false,me,"block",Vector3.UP)
			r.g.player.add_trauma(0.3)
		f.ring.hide()
		fires.erase(f)
	match phase:
		0: phase_lanterns(dt,node)
		1: phase_dark(dt,step)
		2: phase_fire(dt)

func phase_lanterns(dt: float, node: Node3D) -> void:
	var left := 0
	for w in wicks:
		if not r.brood.units.has(w): continue
		left+=1
		var a: float=t*1.1+w.i*TAU/3
		w.root.position=w.root.position.lerp(node.position+Vector3(cos(a)*3.3,1.3+0.4*sin(t*2+w.i),sin(a)*3.3),minf(1.0,dt*6))
	if left==0 and not wicks.is_empty():
		wicks.clear()
		expose(9.0)
		r.say("Nina|It’s down! Now! Everything you’ve got!",3)
	if wicks.is_empty() and open_t<=0: make_wicks()
	if left>0:
		var aim_at: Vector3=node.position
		for w in wicks: if r.brood.units.has(w): aim_at=w.root.position
		r.point.position=aim_at+Vector3.UP*0.8
		r.goal.text="Break its little lanterns    /    %d left"%left
		r.hint.text="Keep moving out of the rings    /    "+r.bearing(aim_at-r.actor.pos)
	else: open_hint()

func open_hint() -> void:
	var at: Vector3=brood_unit.root.position
	r.point.position=at+Vector3.UP*4.8
	r.goal.text="Hit the Lamplighter!"
	r.hint.text=("Open for %.0f s    /    "%open_t if phase<2 else "It can’t hide now    /    ")+r.bearing(at-r.actor.pos)

func phase_dark(dt: float, step: Array) -> void:
	if open_t>0:
		open_hint()
		if open_t-dt<=0: darken()
		return
	wave_t-=dt
	if wave_t<=0:
		wave_t=11.0
		if r.brood.units.size()<4: r.brood.spawn_mix(step[4].wave,r.actor.pos,10.0)
	var near := {}
	var target := centre
	var far := INF
	var lit := 0
	for b in braziers:
		if b.lit:
			lit+=1
			continue
		var d := flat(r.actor.pos,b.at)
		if d<far:
			far=d
			target=b.at
		if d<2.5: near=b
	if not near.is_empty() and r.g.input.act("inspect"): hold_t+=dt
	else: hold_t=maxf(0.0,hold_t-dt*2)
	if hold_t>=1.0 and not near.is_empty():
		hold_t=0.0
		near.lit=true
		near.flame.show()
		near.light.show()
		lit+=1
		r.g.audio.pickup("ammo")
	if lit==braziers.size():
		dark(false)
		brood_unit.root.show()
		expose(10.0)
		r.say("Tim|There! By the light! I told you, not from three at once!",3)
		return
	r.point.position=target+Vector3.UP*2.4
	r.goal.text="It’s hiding in the dark    /    Light the braziers    /    %d of %d"%[lit,braziers.size()]
	r.hint.text="Hold %s  Light it   %s"%[GInput.action_name("inspect"),bar(hold_t)] if not near.is_empty() else r.bearing(target-r.actor.pos)

func phase_fire(dt: float) -> void:
	open_hint()
	sweep_a+=dt*0.62
	sweep.rotation.y=sweep_a
	burnt-=dt
	var p := sweep.to_local(r.actor.pos)
	if absf(p.x)<0.42 and absf(p.z)>4.0 and absf(p.z)<17.0 and p.y<0.72 and burnt<=0:
		burnt=1.1
		r.g.combat.apply_damage(r.actor,null,15,false,r.actor.pos,"block",Vector3.UP)
		r.g.player.add_trauma(0.25)
	wave_t-=dt
	if wave_t<=0:
		wave_t=6.5
		var ring: MeshInstance3D=r.world.mesh(Geo.torus(1,0.02,4,64),r.world.ember,centre+Vector3.UP*0.3)
		ring.rotation.x=PI/2
		r.objective_nodes.append(ring)
		pulses.append({"node":ring,"r":1.0,"hit":false})
	for w in pulses.duplicate():
		var before: float=w.r
		w.r+=dt*5.4
		w.node.scale=Vector3.ONE*w.r
		var d := flat(r.actor.pos,centre)
		if not w.hit and before<d and w.r>=d:
			w.hit=true
			if r.actor.pos.y-centre.y<0.62: r.g.combat.apply_damage(r.actor,null,15,false,r.actor.pos,"block",Vector3.UP)
		if w.r>=22:
			w.node.hide()
			pulses.erase(w)
	r.hint.text="Jump the beams and the rings    /    "+r.bearing(brood_unit.root.position-r.actor.pos)
