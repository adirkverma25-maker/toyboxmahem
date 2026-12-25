extends RefCounted
## The endgame (chapters 10-13): toy against toy. A route beat of kind "op" is a script, a list of steps played in
## order: walk somewhere, win a fight, take ground, bring a building down, dig someone out, a boss, a film...
## The fighters are the game's own bots (Bot / Actor) with real blasters, so every weapon, gadget and wall works as it
## does in a match. Excursion sites get their own nav graph the first time somebody has to fight there.
## Steps are dictionaries: {"do": kind, "goal": text, ...}. See STEPS at the bottom of this comment.
##   go      at, r, squads [[fraction, count, guns]], say [[fraction, line]], falls [[fraction, struct, level]]
##   fight   n (toys to pop), up (most at once), guns, near (spawn round these points)
##   hold    at, r, secs, up, guns                      stand in the ring until it's yours
##   smash   targets [{struct|group, at, name}]         bring them down (gadgets recharge fast)
##   dig     spots [[at, toy id, line]]                 break the rubble off a friend
##   snipers posts [at], guns                           toys that stay on their perch
##   gauntlet order [weapon ids], up, guns              every pop hands you the next blaster
##   boss    who [{name, char, gun, hp}], moves, lines [[hp fraction, line]], adds, restamp
##   machine path [at], falls [[path index, struct]], plates, hp
##   flee    at, secs, falls [[time, struct, level]]    get out while it all comes down
##   travel at, text                                 the next place, no way home in between
##   film shots / talk lines / say text / boom at,r / fall struct,level / choice q,a / arm ids
const Jn = preload("res://scripts/story/journeys.gd")
const Ends = preload("res://scripts/story/endsites.gd")
const RED := "#c8322b"
const WHITE := "#e9e6dd"

## A game bot that can also be told to keep its post (a sniper on a crane has nowhere to walk to).
class Trooper extends Bot:
	var post := false
	func update(dt: float, now: float) -> void:
		super.update(dt,now)
		if post:
			intent.wish=Vector3.ZERO
			intent.jump=false
			intent.dash=false
			_stuck_count=0
			_unstick_until=0.0

var r
var g
var on := false
var steps := []
var i := 0
var st := {}
var payload := {}
var rally := Vector3.ZERO
var t := 0.0
## {a, b, side, char, dead, wait, post}
var units := []
var pool := {}
var worlds := {}
var navs := {}
## beat -> [step, toys popped in it]: dying never sends you further back than the step you were on
var saved := {}
var popped := 0
var down_t := -1.0
var falls := 0
var hidden := []
var marks := []
var nodes := []
var barrage_t := 0.0
var signal_t := 0.0
var signals := []
var order_t := 0.0
var last_kills := 0
var from_kills := 0
var spawn_t := 0.0
var idx := 0
var machine: Node3D
var ambient_t := 0.0

func _init(runner) -> void:
	r=runner

func reset() -> void:
	on=false
	dismiss(-1)
	units.clear()
	worlds.clear()
	for k in navs: navs[k].dropped=true
	navs.clear()
	survey_n+=1
	tidy()
	for s in signals: if is_instance_valid(s): s.queue_free()
	signals.clear()
	hidden.clear()
	down_t=-1.0
	steps=[]

func close() -> void:
	reset()
	pool.clear()
	r=null
	g=null

func tidy() -> void:
	for m in marks:
		if is_instance_valid(m.node): m.node.queue_free()
	marks.clear()
	for n in nodes: if is_instance_valid(n): n.queue_free()
	nodes.clear()
	machine=null

func hot() -> bool:
	return on and (units.any(func(u): return u.side==1 and u.a.alive) or payload.has("barrage"))

# ------------------------------------------------------------------ the beat
func prepare(step: Array) -> void:
	g=r.g
	if step[0]!="op":
		if on:
			on=false
			dismiss(-1)
			tidy()
		unhide()
		return
	payload=step[4]
	on=true
	rally=r.actor.pos
	last_kills=r.actor.kills
	from_kills=r.actor.kills
	hide_cast()
	if payload.has("arm"): r.issue(payload.arm)
	if payload.has("gear"): r.gear(payload.gear)
	if payload.has("ability"): r.perk(payload.ability)
	var ids: Array=payload.get("allies",[]).duplicate()
	if Jn.which_at(r.actor.pos.x,r.actor.pos.z)>=0:
		var mate: Dictionary=r.companion()
		if not mate.is_empty() and not ids.has(mate.char): ids.append(mate.char)
	dismiss(-1)
	for id in ids: ally(id)
	steps=payload.script
	var k := "%d:%d"%[r.episode,r.beat]
	i=clampi(int(saved.get(k,[0,0])[0]),0,steps.size()-1)
	# picking up in the middle: start from the last place the script had taken you
	for n in range(i-1,-1,-1):
		if steps[n].do in ["go","flee","hold","travel"]:
			rally=steps[n].at
			if flat(rally,r.actor.pos)>12: r.actor.teleport(r.clear_spot(rally)+Vector3.UP*0.4)
			break
	barrage_t=4.0
	signal_t=6.0
	begin()

func begin() -> void:
	tidy()
	t=0.0
	st={}
	popped=0
	tries=0
	r.actor.max_health=toughness()
	r.actor.health=r.actor.max_health
	var s: Dictionary=steps[i]
	var k := "%d:%d"%[r.episode,r.beat]
	if saved.has(k) and int(saved[k][0])==i: popped=int(saved[k][1])
	saved[k]=[i,popped]
	spawn_t=0.4
	restock()
	r.point.show()
	r.field_bar.hide()
	if s.has("arm"): r.issue(s.arm)
	if s.has("gear"): r.gear(s.gear)
	match s.do:
		"film":
			dismiss(1)
			r.director.play(s.shots,next)
		"talk": r.converse(s.lines,next)
		"say":
			r.say(s.text,s.get("secs",5.0))
			next()
		"arm": next()
		"travel":
			dismiss(-1)
			r.travel_to(s.at,s.get("text",""))
			rally=s.at
			for u in payload.get("allies",[]): ally(u)
			next()
		"boom":
			boom(s.at,s.get("r",4.0),s.get("dmg",0.0),s.get("piece",1500.0))
			next()
		"fall":
			g.destruction.collapse(s.struct,int(s.get("level",0)))
			next()
		"go","flee":
			st={"from":r.actor.pos,"squad":0,"line":0,"fall":0}
			r.point.position=s.at
		"fight","gauntlet": pass
		"hold":
			st={"secs":0.0}
			var ring: MeshInstance3D=r.world.mesh(Geo.torus(float(s.r),0.09,6,56),r.world.beacon,s.at+Vector3.UP*0.12)
			ring.rotation.x=PI/2
			nodes.append(ring)
		"dig": dig_start(s)
		"snipers":
			for p in s.posts:
				var u := muster(1,["captainClick","turboTim","boltBuddy"][units.size()%3],pick(s.guns),p,{"hp":70.0,"post":true})
				u.keep=true
		"boss": boss_start(s)
		"machine": machine_start(s)
		"choice": r.say(s.q,99)

## Every step starts with full pockets, and every pop is worth half a magazine: long fights never leave you dry.
## Up against a crowd: more to lose than in a match, and a bit more each time you go down on the same step.
func toughness() -> float:
	return 260.0+30.0*mini(tries,4)

var tries := 0
func restock() -> void:
	for id in r.inventory: r.inventory[id].reserve=int(r.inventory[id].cfg.reserve)

func next() -> void:
	if not on: return
	i+=1
	if i>=steps.size():
		i=steps.size()-1
		finish()
		return
	begin()

func finish() -> void:
	saved.erase("%d:%d"%[r.episode,r.beat])
	on=false
	dismiss(1)
	tidy()
	r.field_bar.hide()
	r.data.credits=int(r.data.credits)+int(payload.get("brass",0))
	if payload.has("flag"): r.data.flags[payload.flag]=true
	r.persist()
	r.advance()

func tick(dt: float, use: bool, step: Array) -> bool:
	if step[0]!="op": return false
	if not on: return true
	t+=dt
	var s: Dictionary=steps[i]
	r.goal.text=s.get("goal",step[1])
	watch(dt)
	hazards(dt,s)
	match s.do:
		"go": go_tick(dt,s)
		"flee": flee_tick(dt,s)
		"fight": fight_tick(dt,s)
		"hold": hold_tick(dt,s)
		"smash": smash_tick(dt,s)
		"dig": dig_tick(dt,s)
		"snipers":
			if not left_hint("snipers",0): next()
		"gauntlet": gauntlet_tick(dt,s)
		"boss": boss_tick(dt,s)
		"machine": machine_tick(dt,s)
		"choice":
			r.point.hide()
			r.hint.text="%s  %s        %s  %s"%[GInput.action_name("inspect"),s.a[0][0],GInput.action_name("ability1" if GInput.using_pad else "weapon2"),s.a[1][0]]
			var other: bool=g.input.act_pressed("weapon2") or (GInput.using_pad and g.input.act_pressed("ability1"))
			if use or other:
				r.data.flags[s.flag]=use
				r.say("")
				next()
	return true

# ------------------------------------------------------------------ toys
func hide_cast() -> void:
	unhide()
	for id in r.world.cast:
		var rig=r.world.cast[id]
		if is_instance_valid(rig) and rig.visible:
			hidden.append(rig)
			rig.hide()

func unhide() -> void:
	for rig in hidden: if is_instance_valid(rig): rig.show()
	hidden.clear()

## The Recall's own paint: factory white, red trim, a cap with the stamp on it.
static func recall_def(id: String) -> Dictionary:
	var d: Dictionary=Chars.CHARACTERS[id].duplicate(true)
	d.base=d.get("base",id)
	d.id="recall_"+id
	d.name="Recall"
	d.recolor={"#5b7a3a":WHITE,"#3e5527":RED,"#c9b27c":"#2b2d33","#b8c4d6":"#e4e6e8","#3a86ff":RED,"#4a4e69":"#d9dadd","#ffb703":RED,"#22223b":"#2b2d33",
		"#d6342c":WHITE,"#f2c12e":RED,"#1f6fd1":"#cfd2d6","#e63946":WHITE,"#ffffff":RED if d.base=="turboTim" else "#ffffff","#1d3557":"#2b2d33","#3fae49":"#e2e1da","#f4c27a":RED,"#f77f00":"#2b2d33","#2d6a4f":"#2b2d33"}
	d.colors=[WHITE,RED,"#2b2d33","#ffffff"]
	d.accent=RED
	return d

const CAP := {"captainClick":0.29,"boltBuddy":0.40,"mechaMax":0.41,"blockhead":0.42,"turboTim":0.33,"rexRampage":0.42}
const RANKS := ["blockhead","captainClick","mechaMax","boltBuddy","turboTim","rexRampage"]

static func uniform(rig: ToyRig, base: String) -> void:
	var cap := StoryProps.put(rig.head,"war","Cap",Vector3(0,CAP.get(base,0.35),0),PI)
	cap.lod_bias=0.5

func recruit(side: int, id: String) -> Actor:
	var k := "%d:%s"%[side,id]
	if not pool.has(k): pool[k]=[]
	for a in pool[k]:
		if not units.any(func(u): return u.a==a): return a
	var def: Dictionary=recall_def(id) if side==1 else Chars.CHARACTERS[id]
	var a := Actor.new(def,false,g.phys)
	var rig := ToyRig.new(def)
	a.model=rig
	g.r.world.add_child(rig)
	if side==1: uniform(rig,id)
	var bot := Trooper.new(a,Bot.PERSONALITIES[id],field_world(side))
	a.abilities=[]
	g.actors.append(a)
	g.bots.append(bot)
	g.bot_by_actor[a]=bot
	pool[k].append(a)
	return a

## Put a toy on the field. o: hp, name, post, gadget, ability.
func muster(side: int, id: String, gun: String, p: Vector3, o := {}) -> Dictionary:
	var a := recruit(side,id)
	var b: Trooper=g.bot_by_actor[a]
	var cls := Cfg.class_of_gun(gun)
	b.personality=Bot.evened(Bot.PERSONALITIES[id])
	b.passive=false
	b.hold_still=false
	b.post=o.get("post",false)
	b.set_class(cls)
	b.melee_pref=Cfg.MELEE.has(gun)
	b.custom={"cls":cls,"gun":gun}
	b.w=field_world(side)
	a.team=side
	var look: Vector3=r.actor.pos-p
	g._respawn(a,true,{"pos":p+Vector3.UP*0.25,"yaw":atan2(-look.x,-look.z)})
	a.spawn_protect_until=g.time+0.5
	a.max_health=float(o.get("hp",100.0 if side==1 else 170.0))
	a.health=a.max_health
	a.abilities=[o.ability] if o.has("ability") else []
	a.gadgets=[o.get("gadget",""),""]
	a.name=o.get("name",a.def.name if side==0 else "Recall")
	var u := {"a":a,"b":b,"side":side,"char":id,"gun":gun,"dead":false,"wait":0.0,"keep":false,"o":o}
	units.append(u)
	g._refresh_outlines()
	return u

const ALLY_GUNS := {"sergeantSnap":"repeater","princessPanic":"foamFury","duchessDazzle":"ranger","dinaMite":"crayonCannon","gearboxGus":"walloper","nitroNina":"rapidRascal","turboTim":"jackBlaster",
	"boltBuddy":"starlightZapper","captainClick":"popcornPopper","mechaMax":"clockwork","sparky":"atm","brickette":"brickbreaker","rexRampage":"sizzler","blockhead":"slugger"}

func ally(id: String) -> void:
	muster(0,id,payload.get("ally_guns",{}).get(id,ALLY_GUNS.get(id,"atm")),near_player(units.size()))

func near_player(n: int) -> Vector3:
	var a := n*2.4+0.6
	return r.clear_spot(r.actor.pos+Vector3(cos(a),0,sin(a))*2.6)

## Take toys off the field: side 1 = the Recall, 0 = friends, -1 = everyone.
func dismiss(side: int) -> void:
	for u in units.duplicate():
		if side>=0 and u.side!=side: continue
		u.a.despawn()
		u.a.alive=false
		u.a.respawn_at=-1
		if u.a.model: u.a.model.hide()
		units.erase(u)

func pick(list: Array) -> String:
	return list[randi()%list.size()]

func foes() -> Array:
	return units.filter(func(u): return u.side==1 and u.a.alive)

# ------------------------------------------------------------------ ground to fight on
func site_nav(which: int) -> NavGraph:
	if navs.has(which) and navs[which].ready: return navs[which]
	# not finished in the background: do it now
	if navs.has(which): navs[which].dropped=true
	navs[which]=new_nav(which)
	navs[which].build(site_box(which),site_key(which),1.6)
	return navs[which]

func new_nav(which: int) -> NavGraph:
	var nav := NavGraph.new(r.g.phys)
	nav.home=Jn.arrive(r.episode,which)
	# breakable walls count as doors that aren't open yet
	nav.destruction=r.g.destruction
	for k in range(maxi(0,r.site_mark),site_pieces):
		var p: Dictionary=r.g.destruction.pieces[k]
		if not p.broken and not p.floor and p.body and p.mx.y-p.mn.y>0.7: nav.skip.append((p.body as StaticBody3D).get_rid())
	return nav

## Kept on disk like the maps' own graphs, so each site is only worked out once per computer.
var site_pieces := 0
func site_key(which: int) -> String:
	for k in range(maxi(0,r.site_mark),site_pieces):
		if r.g.destruction.pieces[k].broken: return ""  # half knocked down: not worth keeping
	return "story-%s-%d-%d"%[Jn.SITES[r.episode][which],r.site_mark,site_pieces]

func site_box(which: int) -> AABB:
	var rect: Array=Jn.rects[which]
	return AABB(rect[0]+Vector3(-rect[1],-6,-rect[2]),Vector3(rect[1]*2,26 if Jn.SITES[r.episode][which] in ["blocknine","yard"] else 13,rect[2]*2))

## Work out where toys can walk at every site of the chapter while you play the first beats, a few milliseconds a frame.
var survey_n := 0
func survey() -> void:
	site_pieces=r.g.destruction.pieces.size()
	survey_n+=1
	var mine := survey_n
	for n in 4: await r.g.get_tree().physics_frame
	# one of each Recall toy, built now and kept backstage, so the first squad doesn't cost a frame
	for id in RANKS:
		if mine!=survey_n or r==null or r.episode<10: return
		g=r.g
		if not pool.has("1:"+id):
			var spare := recruit(1,id)
			spare.despawn()
			spare.alive=false
			spare.respawn_at=-1
			spare.model.hide()
		await r.g.get_tree().process_frame
	for which in Jn.rects.size():
		if mine!=survey_n or r==null or r.episode<10: return
		if navs.has(which): continue
		var nav := new_nav(which)
		nav.slice_ms=3
		navs[which]=nav
		await nav.build(site_box(which),site_key(which),1.6)

func field_world(side: int) -> Dictionary:
	var reg: int=Jn.which_at(r.actor.pos.x,r.actor.pos.z)
	var k := reg*2+side
	if worlds.has(k): return worlds[k]
	var w: Dictionary=g._world_dict()
	# crowds that shoot straight aren't fun; friends that can't aren't either
	w.difficulty="normal" if side==0 else "easy"
	w.team_mode=false
	if reg>=0:
		var rect: Array=Jn.rects[reg]
		w.nav=site_nav(reg)
		w.spawn_points=[]
		w.zones=[{"name":"here","min":[rect[0].x-rect[1],rect[0].z-rect[2]],"max":[rect[0].x+rect[1],rect[0].z+rect[2]]}]
	worlds[k]=w
	return w

## Somewhere a toy can walk from, lo..hi metres off, out of sight if there is such a place.
func spot(lo: float, hi: float, near := []) -> Vector3:
	var nav: NavGraph=field_world(1).nav
	var me: Vector3=r.actor.pos
	var eye: Vector3=r.actor.eye_pos()
	var best: Vector3=me+Vector3(0,0,-lo)
	if nav.nodes.is_empty(): return best
	var list := []
	for k in 70:
		var n: Dictionary=nav.nodes[randi()%nav.nodes.size()]
		var p: Vector3=n.pos
		var d := p.distance_to(me)
		if n.open<4 or not nav.node_open(n.id) or absf(p.y-me.y)>5.0: continue
		if not near.is_empty():
			var c := INF
			for q in near: c=minf(c,(q as Vector3).distance_to(p))
			if c>7.0 or d<7.0: continue
		elif d<lo or d>hi: continue
		var v := randf()*4.0-absf(d-(lo+hi)*0.5)*0.15
		if not g.phys.los(eye,p+Vector3.UP*1.4,true): v+=6.0
		list.append([v,n.id])
	if list.is_empty(): return best
	list.sort_custom(func(a,b): return a[0]>b[0])
	# the best one that isn't shut behind a wall nobody has knocked down yet
	var goal: int=nav.nearest(me,false)
	for k in mini(5,list.size()):
		if goal<0 or not nav.path(list[k][1],goal).is_empty(): return nav.nodes[list[k][1]].pos
	return nav.nodes[list[0][1]].pos

func squad(n: int, guns: Array, near := [], o := {}) -> void:
	for k in n:
		var opt := o.duplicate()
		# one in four carries something that takes walls down
		if not opt.has("gadget") and randi()%4==0: opt.gadget=pick(["fragGrenade","stickyBomb","bottleRocket","pyroGrenade"])
		muster(1,RANKS[(units.size()+k)%RANKS.size()],pick(guns),spot(14,30,near),opt)

# ------------------------------------------------------------------ every frame
func watch(dt: float) -> void:
	if g.destruction.broken_n!=walls_down:
		walls_down=g.destruction.broken_n
		for k in navs: navs[k].open_piece(-1)
	var me: Actor=r.actor
	if me.kills>last_kills:
		r.data.credits=int(r.data.credits)+3*(me.kills-last_kills)
		me.health=minf(me.max_health,me.health+20.0*(me.kills-last_kills))  # a pop patches you up a little
		last_kills=me.kills
		var held=me.weapon()
		if held: held.reserve=mini(int(held.cfg.reserve),int(held.reserve)+ceili(float(held.cfg.magSize)*0.5))
	var y0: float=r.ground_y(me.pos.x,me.pos.z)
	for u in units.duplicate():
		var a: Actor=u.a
		if a.alive:
			if a.pos.y<y0-9.0: a.teleport(near_player(units.find(u)))
			continue
		if not u.dead:
			u.dead=true
			u.wait=7.0
			if u.side==1:
				popped+=1
				saved["%d:%d"%[r.episode,r.beat]]=[i,popped]
		u.wait-=dt
		if u.side==0 and u.wait<=0:
			units.erase(u)
			muster(0,u.char,u.gun,near_player(randi()%6),u.o)
		elif u.side==1 and not u.keep and u.wait<=5.0:
			a.respawn_at=-1
			if a.model: a.model.hide()
			units.erase(u)
	order_t-=dt
	if order_t>0: return
	order_t=2.0
	# nobody should have to go looking for the last one: a toy you haven't seen for a while turns up nearer
	for u in units:
		if u.side==0 or not u.a.alive or u.b.post or u.char=="plate": continue
		if u.a.pos.distance_to(me.pos)<26 and g.phys.los(me.eye_pos(),u.a.pos+Vector3.UP,true): u.lost=0.0
		else: u.lost=float(u.get("lost",0.0))+2.0
		if u.lost>=(10.0 if foes().size()<=2 else 18.0):
			u.lost=0.0
			u.a.teleport(spot(9,20)+Vector3.UP*0.2)
	for u in units:
		if not u.a.alive or u.b.post: continue
		var far: float=u.a.pos.distance_to(me.pos)
		if u.side==0:
			if far>38: u.a.teleport(near_player(units.find(u)))
			elif far>15 and u.b.order.is_empty(): u.b.give_order("follow",me.pos,me,g.time)
		elif u.b.order.is_empty() and u.b.target==null:
			u.b.give_order("rush" if (u.a.id%2)==0 else "go",me.pos,u.a,g.time)

## You were popped. Three seconds on the floor, then back up at the last place you reached; the fight carries on.
func caught(dt: float) -> bool:
	if not on: return false
	if down_t<0:
		down_t=3.0
		falls+=1
		tries+=1
		r.say("Radio|"+["You’re down! Hang on, we’re coming to get you!","Somebody pick them up! Move!","Not today. Up you get!"][falls%3],3.0)
	down_t-=dt
	watch(dt)
	if down_t>0: return true
	down_t=-1.0
	var yaw: float=r.actor.yaw
	r.respawn(rally)
	restock()
	r.actor.yaw=yaw
	r.actor.spawn_protect_until=g.time+3.0
	last_kills=r.actor.kills
	if st.has("kills"): st.kills=r.actor.kills  # the count starts over with every respawn
	r.fade_t=0.8
	return true

func hazards(dt: float, s: Dictionary) -> void:
	for m in marks.duplicate():
		m.t-=dt
		m.node.scale=Vector3.ONE*(1.0+0.06*sin(m.t*16))
		if m.has("shell"):
			m.shell.position=m.at+Vector3(0,maxf(0.0,m.t)*26.0,0)
		if m.t<=0:
			marks.erase(m)
			m.node.queue_free()
			boom(m.at,m.r,m.dmg,m.piece)
	var gap: float=s.get("barrage",payload.get("barrage",0.0))
	if gap>0:
		barrage_t-=dt
		if barrage_t<=0:
			barrage_t=gap*randf_range(0.7,1.3)
			var lead: Vector3=r.actor.vel*0.8
			var off := Vector3(randf_range(-9,9),0,randf_range(-9,9)) if randi()%3>0 else lead
			mark(ground(r.actor.pos+off),3.0,24.0,1100.0,1.7)
	gap=payload.get("signals",0.0)
	if gap>0:
		signal_t-=dt
		if signal_t<=0:
			signal_t=gap
			if r.actor.pos.z<rally_centre().z-22.0: return
			var n := StoryProps.put(r.world,"war","Signal",Vector3(Jn.rects[Jn.which_at(rally.x,rally.z)][0].x,0,maxf(r.actor.pos.z-70.0,rally_centre().z-36.0)))
			signals.append(n)
			r.say("Radio|Low bridge! DUCK!",2.2)
			g.audio.countdown(false)
		for n in signals.duplicate():
			var before: float=n.position.z
			n.position.z+=Ends.SPEED*dt
			if before<r.actor.pos.z and n.position.z>=r.actor.pos.z and not r.actor.crouching and not r.actor.sliding and r.actor.pos.y>Ends.DECK-0.3:
				g.combat.apply_damage(r.actor,null,38,false,r.actor.head_pos(),"block",Vector3.BACK)
				r.actor.launch(Vector3(0,3,7))
				g.player.add_trauma(0.7)
			if n.position.z>r.actor.pos.z+45:
				signals.erase(n)
				n.queue_free()
	var reg: int=Jn.which_at(r.actor.pos.x,r.actor.pos.z)
	if reg>=0:
		var site: String=Jn.SITES[r.episode][reg]
		Ends.hazards(self,site,Jn.rects[reg][0],dt)

func rally_centre() -> Vector3:
	return Jn.rects[maxi(0,Jn.which_at(rally.x,rally.z))][0]

func ground(p: Vector3) -> Vector3:
	return Vector3(p.x,r.brood.floor_y(p),p.z)

## Something is about to land here.
func mark(at: Vector3, rad: float, dmg: float, piece: float, fuse: float, shell := true) -> void:
	var ring: MeshInstance3D=r.world.mesh(Geo.torus(rad,0.09,6,40),r.world.ember,at+Vector3.UP*0.12)
	ring.rotation.x=PI/2
	var m := {"node":ring,"at":at,"r":rad,"dmg":dmg,"piece":piece,"t":fuse}
	if shell:
		var body := StoryProps.put(ring,"war","Shell",Vector3.ZERO)
		body.top_level=true
		m.shell=body
		body.position=at+Vector3.UP*fuse*26.0
	marks.append(m)

func boom(at: Vector3, rad: float, dmg: float, piece: float) -> void:
	g.fx.explosion(at+Vector3.UP*0.4,Vector3.UP,["#ffb347","#ff6b2b","#fff1c1","#4a4a4a"],false)
	g.audio.explosion(at)
	g.arena_events._blast(at+Vector3.UP*0.5,rad,dmg,piece)
	var d: float=at.distance_to(r.actor.pos)
	if d<26: g.player.add_trauma(clampf(0.55-d*0.02,0.05,0.5))

func left_hint(what: String, more: int) -> bool:
	var alive := foes()
	if alive.is_empty() and more<=0: return false
	var near: Vector3=r.actor.pos
	var best := INF
	for u in alive:
		var d: float=u.a.pos.distance_to(r.actor.pos)
		if d<best:
			best=d
			near=u.a.pos
	r.point.visible=best<INF
	r.point.position=near+Vector3.UP*2.0
	r.hint.text="%d %s left"%[alive.size()+more,what]+("    /    "+r.bearing(near-r.actor.pos) if best<INF else "")
	return true

## Keep up to `up` of them on the field while there are more to come.
func feed(dt: float, s: Dictionary, more: int) -> void:
	spawn_t-=dt
	if spawn_t>0 or more<=0: return
	var alive := foes().size()
	if alive<int(s.get("up",5)):
		squad(1 if alive>1 else mini(more,3),s.get("guns",["atm"]),s.get("near",[]),{"hp":float(s.get("hp",100.0))})
		spawn_t=0.9

func bar_at(k: float) -> void:
	r.field_bar.show()
	r.field_bar.value=100.0*clampf(k,0,1)

# ------------------------------------------------------------------ steps
func go_tick(dt: float, s: Dictionary) -> void:
	var me: Vector3=r.actor.pos
	var total := maxf(6.0,flat(st.from,s.at))
	var d := flat(me,s.at)
	var k := 1.0-d/total
	var squads: Array=s.get("squads",[])
	while st.squad<squads.size() and k>=float(squads[st.squad][0]):
		var q: Array=squads[st.squad]
		squad(int(q[1]),q[2],q[3] if q.size()>3 else [])
		st.squad+=1
	var lines: Array=s.get("say",[])
	while st.line<lines.size() and k>=float(lines[st.line][0]):
		r.say(lines[st.line][1],4.5)
		st.line+=1
	var down: Array=s.get("falls",[])
	while st.fall<down.size() and k>=float(down[st.fall][0]):
		g.destruction.collapse(down[st.fall][1],int(down[st.fall][2]))
		g.player.add_trauma(0.5)
		st.fall+=1
	var must: bool=s.get("clear",true)
	if d<float(s.get("r",3.5)) and absf(me.y-s.at.y)<3.0 and (not must or foes().is_empty()):
		rally=s.at
		next()
		return
	if must and d<9.0 and not foes().is_empty():
		left_hint("in the way",0)
		return
	r.point.show()
	r.point.position=s.at
	r.hint.text=r.bearing(s.at-me)+("    /    %d Recall"%foes().size() if not foes().is_empty() else "")

func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x-b.x,a.z-b.z).length()

func flee_tick(_dt: float, s: Dictionary) -> void:
	var left := float(s.secs)-t
	var down: Array=s.get("falls",[])
	while st.fall<down.size() and t>=float(down[st.fall][0]):
		g.destruction.collapse(down[st.fall][1],int(down[st.fall][2]))
		g.player.add_trauma(0.6)
		st.fall+=1
	r.point.show()
	r.point.position=s.at
	bar_at(left/float(s.secs))
	r.hint.text="RUN    /    %.0f s    /    %s"%[maxf(0,left),r.bearing(s.at-r.actor.pos)]
	if flat(r.actor.pos,s.at)<float(s.get("r",4.0)):
		rally=s.at
		next()
	elif left<=0:
		# buried: start the run again from where it began
		boom(r.actor.pos,3.0,0.0,0.0)
		st.fails=int(st.get("fails",0))+1
		if st.fails>=3:
			# third time: somebody drags you the last of the way
			r.actor.teleport(s.at+Vector3.UP*0.4)
			r.fade_t=1.4
			r.say("Radio|Got you! Got you. Come on.",3.5)
			while st.fall<down.size():
				g.destruction.collapse(down[st.fall][1],int(down[st.fall][2]))
				st.fall+=1
			rally=s.at
			next()
			return
		# what you were running over has to be there again
		for q in down: g.destruction.restore_structure(q[1])
		r.actor.teleport(st.from+Vector3.UP*0.4)
		r.fade_t=1.2
		r.say("Radio|Too slow! Go again! Don’t stop for anything!",3.5)
		t=0.0
		st.fall=0

func fight_tick(dt: float, s: Dictionary) -> void:
	var more := int(s.n)-popped-foes().size()
	feed(dt,s,more)
	bar_at(float(popped)/float(s.n))
	if popped>=int(s.n):
		next()
		return
	left_hint("Recall",maxi(0,more))

func hold_tick(dt: float, s: Dictionary) -> void:
	feed(dt,s,99)
	var inside := flat(r.actor.pos,s.at)<float(s.r) and absf(r.actor.pos.y-s.at.y)<3.5
	var rivals := foes().filter(func(u): return flat(u.a.pos,s.at)<float(s.r) and absf(u.a.pos.y-s.at.y)<3.5).size()
	if inside and rivals==0: st.secs+=dt
	bar_at(st.secs/float(s.secs))
	r.point.show()
	r.point.position=s.at
	if inside: rally=s.at
	r.hint.text=("CONTESTED    /    clear the ring" if rivals>0 else "HOLDING    /    %.0f s"%maxf(0,float(s.secs)-st.secs)) if inside else "Get in the ring    /    "+r.bearing(s.at-r.actor.pos)
	if st.secs>=float(s.secs):
		dismiss(1)
		g.audio.countdown(true)
		next()

func fallen(q: Dictionary) -> float:
	if q.has("struct"):
		if not g.destruction.structs.has(q.struct): return 1.0
		var d: Dictionary=g.destruction.structs[q.struct]
		if int(d.fallen)<900: return 1.0
		var best := 0.0
		for lv in d.total: best=maxf(best,(1.0-float(d.left[lv])/maxf(0.1,float(d.total[lv])))/0.5)
		return minf(0.99,best)
	var ids: Array=g.destruction._groups.get(q.group,{"ids":[]}).ids
	if ids.is_empty(): return 1.0
	return minf(1.0,ids.filter(func(id): return g.destruction.is_broken(id)).size()/(ids.size()*float(q.get("need",0.6))))

func smash_tick(dt: float, s: Dictionary) -> void:
	feed(dt,s,int(s.get("n",0))-popped-foes().size())
	# demolition day: your gadget is ready again almost at once
	r.actor.gadget_ready_at=minf(r.actor.gadget_ready_at,g.time+3.0)
	var left := []
	var sum := 0.0
	for q in s.targets:
		var k := fallen(q)
		sum+=k
		if k<1.0: left.append(q)
	bar_at(sum/s.targets.size())
	if left.is_empty():
		next()
		return
	var near: Dictionary=left[0]
	for q in left: if flat(q.at,r.actor.pos)<flat(near.at,r.actor.pos): near=q
	r.point.show()
	r.point.position=near.at
	r.hint.text="%s    /    %d to bring down    /    %d%%    /    %s"%[near.get("name","Target"),left.size(),int(fallen(near)*100),r.bearing(near.at-r.actor.pos)]

## Rubble with somebody under it.
func dig_start(s: Dictionary) -> void:
	st={"found":0,"piles":[]}
	var from: int=g.destruction.pieces.size()
	var mats := [Real.mat("plastered_wall",{"grey":true,"tint":"#cbb79a","scale":2.0,"vc":true}),Real.mat("rock_04",{"tint":"#9a9086","scale":2.0})]
	for k in s.spots.size():
		var at: Vector3=ground(s.spots[k][0])
		var group := "dig%d_%d_%d"%[r.beat,i,k]
		var rng := RandomNumberGenerator.new()
		rng.seed=hash(group)
		for n in 9:
			var c: Vector3=at+Vector3(rng.randf_range(-1.1,1.1),0.32+0.5*(n/4),rng.randf_range(-1.1,1.1))
			var h := Vector3(rng.randf_range(0.4,0.75),rng.randf_range(0.25,0.4),rng.randf_range(0.35,0.7))
			g.destruction.add_piece(c-h,c+h,mats[n%2],"soft",group,"wood",{"round":0.05})
		var rig := ToyRig.new(Chars.CHARACTERS[s.spots[k][1]])
		r.world.add_child(rig)
		r.world.animators.append(rig)
		rig.position=at
		rig.hide()
		nodes.append(rig)
		st.piles.append({"at":at,"group":group,"rig":rig,"out":false,"line":s.spots[k][2]})
	g.destruction.build_from(from)

func dig_tick(dt: float, s: Dictionary) -> void:
	feed(dt,s,int(s.get("n",0))-popped-foes().size())
	var near := {}
	for p in st.piles:
		if p.out: continue
		if fallen({"group":p.group,"need":0.65})>=1.0:
			p.out=true
			st.found+=1
			for id in g.destruction._groups[p.group].ids: g.destruction.break_piece(id,Vector3.UP)
			p.rig.show()
			g.fx.reassemble(p.at,p.rig.def.colors)
			g.audio.countdown(true)
			r.say(p.line,4.0)
			continue
		if near.is_empty() or flat(p.at,r.actor.pos)<flat(near.at,r.actor.pos): near=p
	if near.is_empty():
		if left_hint("Recall",0): return
		next()
		return
	r.point.show()
	r.point.position=near.at+Vector3.UP
	bar_at(float(st.found)/st.piles.size())
	r.hint.text="Break the rubble off them    /    %d of %d out    /    %s"%[st.found,st.piles.size(),r.bearing(near.at-r.actor.pos)]

func gauntlet_tick(dt: float, s: Dictionary) -> void:
	var order: Array=s.order
	var n: int=clampi(st.get("n",popped),0,order.size())
	if not st.has("n"):
		st.n=n
		st.kills=r.actor.kills
		st.held=0.0
		if n<order.size(): r.equip(order[n])
	feed(dt,s,99)
	# not every blaster suits everybody: after a while the next one comes over anyway
	st.held+=dt
	if r.actor.kills>int(st.kills) or st.held>32.0:
		st.kills=r.actor.kills
		st.held=0.0
		st.n+=1
		n=st.n
		popped=n
		saved["%d:%d"%[r.episode,r.beat]]=[i,n]
		if n>=order.size():
			dismiss(1)
			g.audio.countdown(true)
			next()
			return
		r.equip(order[n])
		g.audio.pickup("weapon")
		g.hud.announce(weapon_name(order[n]),"%d of %d"%[n+1,order.size()],1.3)
	elif r.actor.alive and r.gun!=order[n]: r.equip(order[n])
	left_hint("",0)
	bar_at(float(n)/order.size())
	r.hint.text="%s    /    %d of %d    /    Pop a toy to get the next one"%[weapon_name(order[n]),n+1,order.size()]

static func weapon_name(id: String) -> String:
	return Cfg.WEAPONS[id].name if Cfg.WEAPONS.has(id) else str(Cfg.MELEE[id].name).to_upper()

# ------------------------------------------------------------------ captains
func boss_start(s: Dictionary) -> void:
	st={"boss":[],"move":4.0,"n":0,"line":0,"wave":[],"back":0.0}
	for k in s.who.size():
		var w: Dictionary=s.who[k]
		var u := muster(1,w.char,w.gun,w.get("at",spot(9,20)),{"hp":float(w.hp),"name":w.name,"ability":w.get("ability","dash")})
		u.keep=true
		u.a.model.torso.scale=Vector3.ONE*1.22
		st.boss.append(u)
	var lane: MeshInstance3D=r.world.block(Vector3.ZERO,Vector3(0.12,0.06,30),r.world.beacon)
	lane.hide()
	nodes.append(lane)
	st.lane=lane

## Friends help with captains and machines, but the job is yours: most of what they do to one doesn't count.
func yours(list: Array, share: float) -> void:
	for u in list:
		var a: Actor=u.a
		if not a.alive: continue
		var was: float=u.get("hp_was",a.health)
		if a.health<was and a.last_attacker and a.last_attacker!=r.actor: a.health+=(was-a.health)*(1.0-share)
		u.hp_was=a.health

func boss_tick(dt: float, s: Dictionary) -> void:
	yours(st.boss,0.45)
	var alive: Array=st.boss.filter(func(u): return u.a.alive)
	var hp := 0.0
	var most := 0.0
	for u in st.boss:
		most+=u.a.max_health
		hp+=maxf(0.0,u.a.health) if u.a.alive else 0.0
	bar_at(hp/most)
	if alive.is_empty():
		for u in st.boss: u.a.model.torso.scale=Vector3.ONE
		dismiss(1)
		next()
		return
	if alive.size()<st.boss.size() and s.get("restamp",0.0)>0:
		# the other one stamps their partner APPROVED unless you finish both
		st.back+=dt
		if st.back>=float(s.restamp):
			st.back=0.0
			for u in st.boss:
				if u.a.alive: continue
				units.erase(u)
				var nu := muster(1,u.char,u.gun,alive[0].a.pos+Vector3(1.2,0,0),u.o)
				nu.keep=true
				nu.a.health=nu.a.max_health*0.5
				nu.a.model.torso.scale=Vector3.ONE*1.22
				st.boss[st.boss.find(u)]=nu
			r.say("%s|APPROVED! Back to work!"%alive[0].a.name,3.0)
			return
	var lines: Array=s.get("lines",[])
	if st.line<lines.size() and hp/most<=float(lines[st.line][0]):
		r.say(lines[st.line][1],4.5)
		st.line+=1
		squad(int(s.get("adds",3)),s.get("guns",["plasti9","atm"]))
	var boss: Actor=alive[0].a
	st.move-=dt
	if st.move<=0:
		st.move=5.5 if hp/most>0.4 else 4.0
		cast(s.moves[st.n%s.moves.size()],alive[st.n%alive.size()].a)
		st.n+=1
	moves_tick(dt)
	r.point.show()
	r.point.position=boss.pos+Vector3.UP*2.4
	r.hint.text="    /    ".join(alive.map(func(u): return "%s  %d"%[u.a.name,int(u.a.health)]))+("    /    Finish the other one! %.0f"%(float(s.restamp)-st.back) if alive.size()<st.boss.size() and s.get("restamp",0.0)>0 else "")+"    /    "+r.bearing(boss.pos-r.actor.pos)

func cast(kind: String, who: Actor) -> void:
	var me: Vector3=r.actor.pos
	match kind:
		"mail":  # three parcels, one after the other, where you're going to be
			for k in 3: mark(ground(me+r.actor.vel*0.35*k+Vector3(randf_range(-2,2),0,randf_range(-2,2))*k),2.8,26.0,1300.0,1.3+0.45*k)
		"lane":  # a line sighted a second before the shot
			var from := who.chest_pos()
			st.shot={"t":1.2,"from":from,"dir":(r.actor.chest_pos()-from).normalized(),"who":who}
			st.lane.position=from+st.shot.dir*15
			st.lane.look_at(from)
			st.lane.show()
			g.audio.countdown(false)
		"quake":  # a ring along the floor: jump it
			var ring: MeshInstance3D=r.world.mesh(Geo.torus(1,0.02,4,64),r.world.ember,ground(who.pos)+Vector3.UP*0.25)
			ring.rotation.x=PI/2
			nodes.append(ring)
			st.wave.append({"node":ring,"r":0.5,"hit":false})
			g.audio.collapse_land(who.pos)
			g.player.add_trauma(0.3)
		"call": squad(2,["plasti9","rapidRascal","atm"])
		"wreck":  # they don't care what they knock down
			for k in 4: mark(ground(who.pos+Vector3(randf_range(-9,9),0,randf_range(-9,9))),4.0,20.0,3000.0,1.2+0.3*k)

func moves_tick(dt: float) -> void:
	if st.has("shot"):
		st.shot.t-=dt
		if st.shot.t<=0:
			st.lane.hide()
			var f: Vector3=st.shot.from
			var e: Vector3=f+st.shot.dir*30
			g.fx.tracer(f,e,"#ff5a4a",0.34,0.3)
			g.audio.gunshot("walloper",f)
			var p: Vector3=r.actor.chest_pos()
			if p.distance_to(Geometry3D.get_closest_point_to_segment(p,f,e))<1.1 and g.phys.los(f,p,true): g.combat.apply_damage(r.actor,st.shot.who,34,false,p,"walloper",st.shot.dir)
			st.erase("shot")
	for w in st.get("wave",[]).duplicate():
		var old: float=w.r
		w.r+=dt*9.0
		w.node.scale=Vector3(w.r,w.r,1.0)
		var d := flat(r.actor.pos,w.node.position)
		if not w.hit and old<d and w.r>=d:
			w.hit=true
			if r.actor.pos.y-w.node.position.y<0.35: g.combat.apply_damage(r.actor,null,20,false,r.actor.pos,"block",Vector3.UP)
		if w.r>24:
			w.node.queue_free()
			st.wave.erase(w)

# ------------------------------------------------------------------ the Stamper
## A press on tracks that drives through the village. Its four drive plates are the only soft part.
const PLATES := [Vector3(-2.15,1.0,1.7),Vector3(2.15,1.0,1.7),Vector3(-2.15,1.0,-1.7),Vector3(2.15,1.0,-1.7)]

func plate(hp: float) -> Dictionary:
	var def: Dictionary=Chars.CHARACTERS["blockhead"].duplicate(true)
	def.name="Drive plate"
	def.colors=["#ffb347","#ff6b2b","#2b2d33","#c8322b"]
	def.hitbox={"headY":-4.0,"headR":0.01,"bodyBottom":-0.3,"bodyTop":1.5,"bodyR":0.8}
	var a := Actor.new(def,false,g.phys)
	var rig := ToyRig.new(def)
	for m in rig._meshes(): m.layers=0
	rig.eyes=[]
	var face := StoryProps.put(rig,"war","Plate",Vector3(0,0.7,0))
	face.name="face"
	a.model=rig
	g.r.world.add_child(rig)
	var bot := Trooper.new(a,Bot.PERSONALITIES["blockhead"],field_world(1))
	bot.passive=true
	bot.hold_still=true
	g.actors.append(a)
	g.bots.append(bot)
	g.bot_by_actor[a]=bot
	a.team=1
	a.spawn(machine.position,0.0,g.time)
	a.spawn_protect_until=0.0
	a.max_health=hp
	a.health=hp
	a.name="Drive plate"
	var u := {"a":a,"b":bot,"side":1,"char":"plate","gun":"","dead":false,"wait":0.0,"keep":true,"o":{}}
	units.append(u)
	return u

func machine_start(s: Dictionary) -> void:
	st={"leg":0,"stall":0.0,"fall":0,"slam":3.0,"up":0.0,"plates":[],"fire":5.0,"wave":[]}
	machine=r.world.group(ground(s.path[0]))
	nodes.append(machine)
	StoryProps.put(machine,"war","Stamper")
	st.head=StoryProps.put(machine,"war","StamperHead",Vector3(0,3.4,-2.6))
	for k in 4: st.plates.append(plate(float(s.get("hp",420.0))))

func machine_tick(dt: float, s: Dictionary) -> void:
	var path: Array=s.path
	yours(st.plates,0.2)
	var alive: Array=st.plates.filter(func(u): return u.a.alive)
	bar_at(float(alive.size())/4.0)
	if alive.size()<int(st.get("last",4)):
		st.stall=3.5
		boom(machine.position+Vector3.UP*2,4.0,0.0,900.0)
		r.say(["","Dina-Mite|Three down! One more!","Dina-Mite|Two gone! Mind the hammer!","Dina-Mite|That’s one! It hates that!"][alive.size()],3.5)
	st.last=alive.size()
	if alive.is_empty():
		for k in 5: boom(machine.position+Vector3(randf_range(-3,3),k*0.8,randf_range(-3,3)),5.0,0.0,1500.0)
		dismiss(1)
		next()
		return
	st.stall-=dt
	var to: Vector3=path[mini(st.leg+1,path.size()-1)]-machine.position
	to.y=0
	if st.stall<=0:
		if to.length()<0.6:
			st.leg=(st.leg+1) if st.leg+2<path.size() else 0
			if st.leg==0: path.reverse()
		else:
			var step := to.normalized()*dt*(1.7+0.45*(4-alive.size()))
			machine.position=ground(machine.position+step)
			machine.rotation.y=lerp_angle(machine.rotation.y,atan2(-to.x,-to.z),minf(1.0,dt*1.2))
			st.up+=dt
	# whatever it drives into comes down
	for name_ in g.destruction.structs:
		var d: Dictionary=g.destruction.structs[name_]
		if int(d.fallen)==0: continue
		var box: AABB=struct_box(name_)
		if box.grow(1.4).has_point(Vector3(machine.position.x,box.get_center().y,machine.position.z)):
			g.destruction.collapse(name_,0)
			g.player.add_trauma(0.6)
			r.say("Radio|There goes another one! Stop that thing!",3.0)
	for u in alive:
		var k: int=st.plates.find(u)
		u.a.teleport(machine.position+machine.basis*PLATES[k])
		u.a.vel=Vector3.ZERO
		u.a.yaw=machine.rotation.y+(-PI/2 if PLATES[k].x>0 else PI/2)
	# the hammer
	st.slam-=dt
	var head: Node3D=st.head
	head.position.y=3.4+(0.9 if st.slam>0.35 else lerpf(-2.2,0.9,maxf(0.0,st.slam)/0.35))
	if st.slam<=0:
		st.slam=3.4 if alive.size()>2 else 2.4
		var hit: Vector3=machine.position+machine.basis*Vector3(0,0,-2.6)
		boom(hit,3.4,34.0,2500.0)
		if alive.size()<=2: cast("quake",alive[0].a)
	moves_tick(dt)
	st.fire-=dt
	if st.fire<=0:
		st.fire=6.0
		cast("mail",alive[0].a)
	var away: Vector3=r.actor.pos-machine.position
	away.y=0
	if away.length()<2.6 and r.actor.pos.y-machine.position.y<3.5:
		r.actor.launch(away.normalized()*9.0+Vector3.UP*5.0)
		g.combat.apply_damage(r.actor,null,12,false,r.actor.pos,"block",Vector3.UP)
	feed(dt,s,int(s.get("n",0))-popped-foes().size()+alive.size())
	var near: Actor=alive[0].a
	for u in alive: if u.a.pos.distance_to(r.actor.pos)<near.pos.distance_to(r.actor.pos): near=u.a
	r.point.show()
	r.point.position=near.pos+Vector3.UP*2.2
	r.hint.text="The Stamper    /    %d drive plates left    /    %d HP    /    Hit it from the side    /    %s"%[alive.size(),int(near.health),r.bearing(near.pos-r.actor.pos)]

var walls_down := 0
var boxes := {}
func struct_box(id: String) -> AABB:
	if boxes.has(id): return boxes[id]
	var out := AABB()
	var first := true
	for p in g.destruction.structs[id].ids:
		var q: Dictionary=g.destruction.pieces[p]
		var b := AABB(q.mn,q.mx-q.mn)
		out=b if first else out.merge(b)
		first=false
	boxes[id]=out
	return out
