extends RefCounted
## Plays the endgame's scripted beats (chapters 10-13) for test_story.gd: every step's own rules are used, the enemies
## are popped with real damage, targets are broken with real explosions, and each new fight first runs for a while with
## the real bots so both sides have to find each other. --live plays the fights out with a simple shooter instead.
var T
var g
var s
var c
var index := 0
var shots := ""
var used := {}
var fought := {}
var snapped := {}
var films := 0
var kinds := {}
var live := false
var log_ := {}

func _init(test,game,story,ep: int,dir: String) -> void:
	T=test
	g=game
	s=story
	c=s.camp
	index=ep
	shots=dir
	live="--live" in OS.get_cmdline_user_args()

func sim(secs: float) -> void:
	for k in int(secs*30):
		if s.talking() or s.ending: return
		s.actor.health=s.actor.max_health
		g._game_tick(0.0333,0.0333,false)
		s.tick(0.0333)

## A path along the ground's own nav graph.
func walkable(p: Vector3, why: String) -> void:
	var which: int=s.Jn.which_at(p.x,p.z)
	if which<0: return
	var nav: NavGraph=c.site_nav(which)
	T.check(nav.nodes.size()>(60 if s.Jn.SITES[index][which] in ["train","canal"] else 300),"%s has ground to walk on (%d)"%[s.Jn.SITES[index][which],nav.nodes.size()])
	if nav.nodes.size()<60: print("[nav-small] ",nav.nodes.map(func(n): return (n.pos-s.Jn.origin(which)).snapped(Vector3.ONE*0.1)))
	var best := INF
	for n in nav.nodes: best=minf(best,Vector2(n.pos.x-p.x,n.pos.z-p.z).length()+maxf(0.0,absf(n.pos.y-p.y)-2.5))
	T.check(best<3.2,"%s: can walk to %s in %s (%.1f m off)"%[why,p,s.Jn.SITES[index][which],best])

func play(step: Array) -> void:
	var beat: int=s.beat
	var guard := 0
	while s.current()==step and s.beat==beat and s.waiting<=0 and not s.ending:
		guard+=1
		if guard>900 or T.failures>40:
			for u in c.units: prints("   ",u.a.name,u.side,u.a.alive,u.a.health,u.a.pos,u.a.is_protected(g.time))
			T.check(false,"stuck in %d.%d at step %d %s"%[index,beat,c.i,c.steps[c.i].do])
			return
		if s.director.on:
			await film()
			continue
		if s.talking():
			s.tick(999.0)
			continue
		if not c.on:
			s.tick(0.02)
			continue
		var q: Dictionary=c.steps[c.i]
		var key := "%d.%d"%[beat,c.i]
		var fresh := not fought.has(key)
		if fresh:
			fought[key]=true
			kinds[q.do]=int(kinds.get(q.do,0))+1
			for id in payload_ids(step,q): used[id]=true
			prints("[op]",index,key,q.do,q.get("goal",""),"at",s.actor.pos.snapped(Vector3.ONE*0.1))
		s.actor.health=s.actor.max_health
		s.actor.spawn_protect_until=g.time+1.0
		if live and q.do in ["fight","hold","go","snipers","gauntlet","boss","smash","dig","machine","flee"]:
			await shooter(q,key)
			if T.failures>0 and guard>40: return
			continue
		await call("do_"+str(q.do),q,fresh,key)

func payload_ids(step: Array, q: Dictionary) -> Array:
	var ids: Array=step[4].get("arm",[])+q.get("arm",[])+q.get("order",[])
	for k in ["gear","ability"]:
		if step[4].has(k): ids.append(step[4][k])
		if q.has(k): ids.append(q[k])
	return ids

func film() -> void:
	films+=1
	var d=s.director
	var n := films
	T.check(s.overlay.is_visible_in_tree(),"story overlay shows in a cutscene")
	while d.on and films==n:
		var i: int=d.i
		var length: float=d.shots[i].t
		if shots!="":
			for k in 3:
				for m in int(length*0.22/0.05):
					g._world_tick(0.05,false)
					s.tick(0.05)
				if not d.on or d.i!=i: break
			if d.on and d.i==i: await T.capture(g,shots,"cut_%d_%02d_%d"%[index,n,i])
		var cam: Vector3=g.r.camera.global_position
		var ground: float=s.ground_y(cam.x,cam.z) if s.Jn.which_at(cam.x,cam.z)>=0 else -99.0
		T.check(cam.y>ground+0.1,"the camera is above ground in film %d shot %d"%[n,i])
		T.check(d.stage.size()<48,"a film's cast fits (%d)"%d.stage.size())
		var spin := 0
		while d.on and d.i==i and spin<200:
			spin+=1
			s.tick(0.5)
	T.check(not d.on or films==n,"film ends")

func pop(everyone := true) -> void:
	for u in c.foes():
		if not everyone and u.keep: continue
		bare(u.a)
		T.kill(g,u.a)

## no Iron Hide, no raised shield
func bare(a: Actor) -> void:
	a.hide_until=-1.0
	a.blocking=false

func view(id: String, key: String) -> void:
	if shots=="" or snapped.has(key): return
	snapped[key]=true
	var f: Array=c.foes()
	var at: Vector3=s.point.position
	if not f.is_empty():
		at=f[0].a.pos+Vector3.UP
		for u in f: if u.a.pos.distance_to(s.actor.pos)<at.distance_to(s.actor.pos) and g.phys.los(s.actor.eye_pos(),u.a.pos+Vector3.UP,true): at=u.a.pos+Vector3.UP
	for n in 4:
		T.look_at(s,at)
		g._game_tick(0.02,0.02,false)
		s.tick(0.0)
	await T.capture(g,shots,"op_%d_%s_%s"%[index,key,id])

## Let the bots at it: they have to reach you or your friends and shoot.
func skirmish(key: String, secs := 5.0) -> void:
	var start := {}
	for u in c.units: start[u.a]=u.a.pos
	sim(secs)
	var foes: Array=c.foes()
	var moved := 0
	for u in foes: if not start.has(u.a) or u.a.pos.distance_to(start[u.a])>1.5 or u.b.target!=null: moved+=1
	var lowest := 0.0
	for u in c.units: if u.a.alive: lowest=minf(lowest,u.a.pos.y-s.ground_y(u.a.pos.x,u.a.pos.z))
	T.check(lowest>-2.5,"nobody fell through the floor in %s (%.1f)"%[key,lowest])
	log_[key]=[foes.size(),moved]
	if foes.size()>2: T.check(moved>0,"the Recall moves in %s"%key)

func do_fight(q,fresh,key) -> void:
	if fresh:
		sim(1.6)
		T.check(not c.foes().is_empty() or c.popped>0,"somebody turns up to %s"%key)
		for u in c.foes():
			T.check(g.phys.capsule_fits(u.a.pos+Vector3.UP*0.35,0.28,0.4),"a Recall toy stands in the open in %s"%key)
			break
		skirmish(key,4.0)
		await view("fight",key)
	pop()
	sim(0.4)

func do_hold(q,fresh,key) -> void:
	if fresh:
		walkable(q.at,"hold")
		s.actor.teleport(q.at+Vector3.UP*0.4)
		sim(3.0)
		await view("hold",key)
	pop()
	s.actor.teleport(q.at+Vector3.UP*0.3)
	for k in 12:
		if not c.on or c.steps[c.i]!=q: break
		pop()
		s.tick(0.25)

func do_go(q,fresh,key) -> void:
	if fresh:
		walkable(q.at,"go")
		var from: Vector3=s.actor.pos
		for k in 24:
			if not c.on or c.steps[c.i]!=q or s.talking(): return
			var p: Vector3=from.lerp(q.at,(k+1)/24.0)
			p.y=s.brood.floor_y(p) if s.Jn.which_at(p.x,p.z)<0 else maxf(s.ground_y(p.x,p.z),q.at.y if absf(q.at.y-from.y)<1.0 else -99.0)
			s.actor.teleport(p+Vector3.UP*0.3)
			s.tick(0.05)
			if k==12:
				if not c.foes().is_empty(): skirmish(key,2.5)
				await view("go",key)
		T.check(c.st.squad>=q.get("squads",[]).size() if c.on and c.steps[c.i]==q else true,"every squad on the way turned up in %s"%key)
	pop()
	s.tick(0.05)
	if c.on and c.steps[c.i]==q: s.actor.teleport(q.at+Vector3.UP*0.3)
	s.tick(0.05)

func do_flee(q,fresh,key) -> void:
	walkable(q.at,"flee")
	var from: Vector3=s.actor.pos
	var need: float=Vector2(from.x-q.at.x,from.z-q.at.z).length()/6.0
	T.check(need*1.25<float(q.secs),"%s gives time to run (%.0f s needed, %.0f given)"%[key,need,q.secs])
	# sit still once: it buries you and starts the run again
	if index in [10,12]:
		for k in int(q.secs)+2: s.tick(1.0)
		T.check(c.on and c.steps[c.i]==q and c.t<4.0 and s.actor.alive,"too slow starts the run over in %s"%key)
		for x in q.get("falls",[]): T.check(int(g.destruction.structs[x[1]].fallen)>int(x[2]) or c.t>=float(x[0]),"%s stands again for the second try"%x[1])
	for k in 14:
		if not c.on or c.steps[c.i]!=q: return
		var p: Vector3=s.actor.pos.move_toward(q.at,from.distance_to(q.at)/13.0)
		s.actor.teleport(p+Vector3.UP*0.05)
		for n in 4: g._game_tick(0.03,0.03,false)
		s.tick(float(q.secs)*0.055)
		if k==7: await view("flee",key)
	s.actor.teleport(q.at+Vector3.UP*0.3)
	s.tick(0.02)

func do_smash(q,fresh,key) -> void:
	for x in q.targets:
		if fresh:
			var there: bool=g.destruction.structs.has(x.struct) if x.has("struct") else not g.destruction._groups.get(x.group,{"ids":[]}).ids.is_empty()
			T.check(there,"%s is there to break in %s"%[x.get("struct",x.get("group","")),key])
	if fresh:
		s.actor.teleport(s.clear_spot(q.targets[0].at+Vector3(0,0,11))+Vector3.UP*0.3)
		sim(1.5)
		# the gadget you were handed works
		s.actor.gadget_ready_at=0.0
		s.actor.glitched_until=0.0
		T.look_at(s,q.targets[0].at)
		T.give_input(s,"gadget",true)
		g._game_tick(0.03,0.03,false)
		T.give_input(s,"gadget",false)
		for down in [true,false]:
			T.give_input(s,"fire",down)
			g._game_tick(0.03,0.03,false)
			g._game_tick(0.03,0.03,false)
		T.check(s.actor.gadget_ready_at>g.time or g.combat.has_remote(s.actor),"%s goes off with its key in %s"%[s.actor.gadgets[0],key])
		skirmish(key,3.0)
		await view("smash",key)
	pop()
	# your own gadget, thrown at the walls, has to be enough
	for x in q.targets:
		if not c.on or c.steps[c.i]!=q: return
		if c.fallen(x)>=1.0: continue
		var box: AABB=c.struct_box(x.struct) if x.has("struct") else group_box(x.group)
		var n := 0
		while c.on and c.fallen(x)<1.0 and n<40:
			n+=1
			var a := n*2.4
			var p := box.get_center()+Vector3(cos(a)*box.size.x*0.5,0,sin(a)*box.size.z*0.5)
			p.y=box.position.y+1.2
			g.arena_events._blast(p,3.2,0.0,700.0)
		T.check(c.fallen(x)>=1.0,"%s comes down (%d blasts, %.2f)"%[x.get("name",""),n,c.fallen(x)])
		log_["blasts "+str(x.get("name",""))]=n
		sim(0.7)
	if fresh: await view("smashed",key+"b")
	s.tick(0.05)

func group_box(id: String) -> AABB:
	var out := AABB()
	var first := true
	for p in g.destruction._groups[id].ids:
		var x: Dictionary=g.destruction.pieces[p]
		var b := AABB(x.mn,x.mx-x.mn)
		out=b if first else out.merge(b)
		first=false
	return out

func do_dig(q,fresh,key) -> void:
	for p in c.st.piles:
		if fresh: T.check(not g.destruction._groups[p.group].ids.is_empty(),"rubble in %s"%key)
	if fresh:
		s.actor.teleport(s.clear_spot(c.st.piles[0].at+Vector3(1.5,0,3.2))+Vector3.UP*0.3)
		sim(1.5)
		await view("dig",key)
	pop()
	for p in c.st.piles.duplicate():
		if not c.on or c.steps[c.i]!=q: return
		if p.out: continue
		T.check(g.phys.capsule_fits(s.clear_spot(p.at+Vector3(2.4,0,0))+Vector3.UP*0.35,0.3,0.4),"room beside the rubble")
		for id in g.destruction._groups[p.group].ids: g.destruction.break_piece(id,Vector3.UP)
		s.tick(0.05)
	pop()
	s.tick(0.05)

func do_snipers(q,fresh,key) -> void:
	if fresh:
		sim(3.0)
		for u in c.foes(): T.check(u.a.pos.y>s.ground_y(u.a.pos.x,u.a.pos.z)-0.8 and u.b.post,"a lookout keeps its perch in %s (%s)"%[key,u.a.pos])
		await view("snipers",key)
	pop()
	s.tick(0.05)

func do_gauntlet(q,fresh,key) -> void:
	sim(1.2)
	if not c.on or c.steps[c.i]!=q: return
	var n: int=c.st.get("n",0)
	T.check(not s.actor.melee_held or s.actor.melee_def().id==q.order[n],"%s is really in your hand"%q.order[n])
	T.check(s.gun==q.order[n],"the next blaster is in your hand (%s, %s)"%[s.gun,q.order[n]])
	if n in [0,6,14,22]: await view("gauntlet",key+"_%d"%n)
	if n==2 and not snapped.has(key+"fell"):
		# popped in the middle: the count carries on
		snapped[key+"fell"]=true
		s.actor.alive=false
		sim(3.6)
		T.check(s.actor.alive and c.st.n>=2,"back up, still on the same blaster")
		n=c.st.n
		if c.foes().is_empty(): return
	var f: Array=c.foes()
	if f.is_empty(): return
	bare(f[0].a)
	T.kill(g,f[0].a)
	s.tick(0.05)
	T.check(c.steps[c.i]!=q or c.st.get("n",0)==n+1,"one pop, next blaster")

func do_boss(q,fresh,key) -> void:
	if fresh:
		sim(1.0)
		T.check(c.st.boss.size()==q.who.size(),"every captain is here in %s"%key)
		if s.actor.pos.distance_to(c.st.boss[0].a.pos)>16: s.actor.teleport(s.clear_spot(c.st.boss[0].a.pos+Vector3(0,0,9))+Vector3.UP*0.3)
		for k in 9:
			sim(1.0)
			s.actor.health=s.actor.max_health
			if k in [3,6]: await view("boss%d"%k,key+"_%d"%k)
		T.check(c.st.n>0,"the captain uses its moves in %s"%key)
		if q.get("restamp",0.0)>0:
			bare(c.st.boss[0].a)
			T.kill(g,c.st.boss[0].a)
			for k in 40:
				s.tick(0.5)
				if c.st.boss.all(func(u): return u.a.alive): break
			T.check(c.st.boss.all(func(u): return u.a.alive),"the other one stamps it back up")
	for hp in [0.6,0.25]:
		for u in c.st.get("boss",[]):
			if u.a.alive: u.a.health=minf(u.a.health,u.a.max_health*hp)
			u.hp_was=u.a.health
		s.tick(0.05)
	if c.on and c.steps[c.i]==q:
		T.check(c.st.line>=mini(2,q.get("lines",[]).size()),"the captain speaks up in %s"%key)
		pop()
		s.tick(0.05)

func do_machine(q,fresh,key) -> void:
	var from: Vector3=c.machine.position
	var stood := standing()
	for k in 40:
		if c.machine==null: return
		sim(1.0)
		if c.machine==null: return
		s.actor.health=s.actor.max_health
		if not s.actor.alive: sim(3.5)
		if k in [2,8,20]:
			s.actor.teleport(s.clear_spot(c.machine.position+c.machine.basis*Vector3(7,0,-6))+Vector3.UP*0.3)
			await view("machine",key+"_%d"%k)
	T.check(c.machine.position.distance_to(from)>12,"the Stamper drives (%.0f m)"%c.machine.position.distance_to(from))
	T.check(standing()<stood,"it flattens houses (%d of %d still up)"%[standing(),stood])
	# a live shot lands on a plate
	var u: Dictionary=c.st.plates[1]
	var hp: float=u.a.health
	var side: Vector3=c.machine.basis*Vector3(4.5,0,0)
	s.actor.teleport(u.a.pos+side+Vector3.UP*0.2)
	var eye: Vector3=s.actor.eye_pos()
	var d: Vector3=(u.a.pos+Vector3.UP*0.6-eye).normalized()
	s.equip("atm")
	for k in 4: g.combat.fire(s.actor,s.actor.weapon(),eye,d,eye,0.0)
	for k in 20: g._game_tick(0.03,0.03,false)
	T.check(u.a.health<hp,"shots hurt a drive plate")
	for k in 4:
		if not c.on or c.steps[c.i]!=q: return
		T.kill(g,c.st.plates[k].a)
		s.tick(0.1)

func standing() -> int:
	return g.destruction.structs.keys().filter(func(k): return int(g.destruction.structs[k].fallen)>0).size()

func do_choice(q,fresh,key) -> void:
	s.tick(0.05)
	T.check(s.hint.text.contains(q.a[0][0]) and s.hint.text.contains(q.a[1][0]),"both answers show")
	await view("choice",key)
	T.press(s,"inspect")
	T.check(s.data.flags.get(q.flag,false)==true,"the answer is remembered")

func do_talk(_q,_f,_k) -> void: s.tick(0.05)
func do_film(_q,_f,_k) -> void: s.tick(0.05)
func do_travel(_q,_f,_k) -> void: s.tick(0.05)
func do_say(_q,_f,_k) -> void: s.tick(0.05)
func do_arm(_q,_f,_k) -> void: s.tick(0.05)
func do_boom(_q,_f,_k) -> void: s.tick(0.05)
func do_fall(_q,_f,_k) -> void: s.tick(0.05)

# ------------------------------------------------------------------ --live: somebody roughly human plays it
## Walks the nav graph, turns at a human speed, misses some, and takes real damage. Prints how long each step took and
## how often it was popped, which is the only idea of difficulty we get without a person.
var clock := 0.0
func shooter(q: Dictionary, key: String) -> void:
	var t := 0.0
	var falls: int=c.falls
	var hold := false
	var path := []
	var repath := 0.0
	s.actor.spawn_protect_until=0
	while c.on and c.steps[c.i]==q and not s.talking() and t<150:
		t+=0.0333
		if s.actor.alive:
			var foes: Array=c.foes()
			var aim = null
			var best := 42.0
			for u in foes:
				var d: float=u.a.pos.distance_to(s.actor.pos)
				if d<best and g.phys.los(s.actor.eye_pos(),u.a.pos+Vector3.UP*0.9,true):
					best=d
					aim=u.a
			var want: Vector3=s.point.position
			var weapon=s.actor.weapon()
			if q.do in ["smash","dig"] and aim==null and s.actor.pos.distance_to(want)<13:
				if q.do=="smash": g.arena_events._blast(want+Vector3(randf_range(-3,3),0.5,randf_range(-3,3)),2.6,0.0,30.0)
				else: g.arena_events._blast(want,1.2,0.0,20.0)
			if aim!=null:
				var to: Vector3=aim.pos+Vector3.UP*0.9+Vector3(randf()-0.5,randf()-0.5,randf()-0.5)*0.7-s.actor.eye_pos()
				s.actor.yaw=lerp_angle(s.actor.yaw,atan2(-to.x,-to.z),0.22)
				s.actor.pitch=lerpf(s.actor.pitch,asin(clampf(to.normalized().y,-1,1)),0.25)
			hold=aim!=null and not hold if weapon==null or not weapon.cfg.get("auto",false) else aim!=null
			T.give_input(s,"fire",hold)
			if weapon and weapon.mag<=0: T.give_input(s,"reload",true)
			repath-=0.0333
			var goal: Vector3=aim.pos if aim!=null and (weapon==null or best>16) else want
			if repath<=0:
				repath=0.8
				var nav: NavGraph=c.field_world(1).nav
				path=nav.path(nav.nearest(s.actor.pos,false),nav.nearest(goal,false)).map(func(id): return nav.nodes[id].pos if id is int else id)
			while not path.is_empty() and Vector2(path[0].x-s.actor.pos.x,path[0].z-s.actor.pos.z).length()<0.9: path.pop_front()
			var next: Vector3=path[0] if not path.is_empty() else goal
			var way: Vector3=next-s.actor.pos
			way.y=0
			if way.length()>0.4 and (aim==null or weapon==null or best>12): s.actor.pos+=s.actor.cc_move(way.normalized()*5.6*0.0333)
			elif aim!=null: s.actor.pos+=s.actor.cc_move(s.actor.basis_right()*sin(t*1.7)*3.5*0.0333 if s.actor.has_method("basis_right") else Vector3(cos(s.actor.yaw),0,-sin(s.actor.yaw))*sin(t*1.7)*3.5*0.0333)
		g._game_tick(0.0333,0.0333,false)
		s.tick(0.0333)
		T.give_input(s,"reload",false)
	T.give_input(s,"fire",false)
	clock+=t
	if t>=150:
		prints("   me",s.actor.pos,s.actor.alive,s.gun,s.actor.weapon().mag if s.actor.weapon() else 0,"point",s.point.position,"popped",c.popped,"left",c.foes().size())
		for u in c.foes(): prints("   ",u.a.name,u.gun,u.a.pos,u.a.health,u.b.state if "state" in u.b else "",u.b.order,"seen",g.phys.los(s.actor.eye_pos(),u.a.pos+Vector3.UP*0.9,true))
	prints("[live]",index,key,q.do,"%.0f s"%t,"popped %d times"%(c.falls-falls),"kills",s.actor.kills)
	if t>=150:
		prints("[live] too long",key)
		pop()
		if c.on and c.steps[c.i]==q: await call("do_"+str(q.do),q,false,key)

## Nothing is left in the box: every blaster, melee weapon and ability is handed out somewhere in chapters 10-13.
func coverage() -> void:
	var given := {}
	for ep in [10,11,12,13]:
		for step in s.Ends.route(ep):
			if step[0]!="op": continue
			for id in payload_ids(step,{}): given[id]=true
			for q in step[4].script: for id in payload_ids(["","","","",{}],q): given[id]=true
	for id in Cfg.WEAPON_ORDER+Cfg.MELEE.keys()+Cfg.ABILITIES.keys(): T.check(given.has(id),"the endgame hands out "+id)
	prints("[op] never handed out, only at the stall:",Cfg.GADGETS.keys().filter(func(id): return not given.has(id) and not Cfg.GADGETS[id].get("ability",false)))

func report() -> void:
	if index==13: coverage()
	prints("[op] films",films,"steps",kinds,"weapons",used.keys().size())
	prints("[op] numbers",log_)
	if live: prints("[live] total %.0f s"%clock)
