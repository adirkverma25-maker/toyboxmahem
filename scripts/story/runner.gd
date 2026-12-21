extends RefCounted
const Save = preload("res://scripts/story/save.gd")
const J = preload("res://scripts/story/journey.gd")
const W = preload("res://scripts/story/world.gd")
const Storm = preload("res://scripts/story/storm.gd")
const Brood = preload("res://scripts/story/brood.gd")
const BOOK = J.BOOK
const Ops = preload("res://scripts/story/operations.gd")
const Field = preload("res://scripts/story/field.gd")
const S = preload("res://scripts/story/scenes.gd")
var field: Field
var field_bar: ProgressBar
var field_wait := 0.0
var sun_progress := 0.0
static var pending := []
static func index_of(value: String) -> int:
	if value == "finale": return 6
	if value == "epilogue": return 7
	return clampi(value.to_int(),0,BOOK.size()-1)

static func label(index: int) -> String:
	return "Prologue" if index==0 else ("Finale" if index==6 else ("Epilogue" if index==7 else "Chapter %d" % index))

var g
var actor: Actor
var episode: int
var data: Dictionary
var route: Array
var beat := 0
var scene := -1
var elapsed := 0.0
var ending := false
var travel := false
var testing := false
var award := 0
var overlay := Control.new()
var heading: Label
var goal: Label
var hint: Label
var speaker: Label
var caption: Label
var caption_time := 0.0
var world: W
var storm: Storm
var brood: Brood
var point: Node3D
var objective_nodes := []
var convoy := []
var escorts := []
var enemies := []
var gun := ""
var waiting := 0.0
var job := 0
var inventory := {}
var offer := 0
var repair_choice := 0
var flight_start := Vector3.ZERO
var fog := {}
var resting := false
## lanterns rising in the epilogue film
var sky := []

## Let the sun move across each chapter. Checkpoint loads resume the same light.
func light_hour() -> float:
	var span: float=[0.0,7.0,2.6,2.0,1.5,3.0,4.0,2.6][episode]
	var base: float=BOOK[episode].hour
	if route.is_empty(): return base
	var fraction := float(beat)/route.size()
	if field:
		var segment: float=(field.stage+field.progress/field.duration)/Ops.LIST[field.id][4].length()
		fraction+=(field_order+segment)/(route.size()*field_count)
	sun_progress=maxf(sun_progress,clampf(fraction,0,1))
	return base+span*sun_progress

var mission_progress := {}
var field_order := 0
var field_count := 1

func start(game,index: int,checkpoint: int,test := false) -> void:
	g=game
	episode=index
	data=Save.fresh() if test else Save.read()
	route=J.route(index)
	testing=test
	beat=clampi(checkpoint,0,route.size()-1)
	travel=not data.cleared.has(index)
	# -1 (chapter select) resumes this chapter where you left it; it used to restart it and save over your place.
	if checkpoint<0: checkpoint=int(data.checkpoint) if index==int(data.chapter) and travel else 0
	# Replays get their own checkpoints so they cannot overwrite first clears.
	if travel: mission_progress=data.operations
	if is_instance_valid(g.loading): g.loading.hide()
	g.start_match("normal","ffa" if index==0 else "training",[{"key":"h:solo","name":"You","team":-1,"shelf":false}])
	actor=g.player.actor
	g.menus.training_mode=false
	g.pickups.hide()
	g.match_.phase="playing"
	g.hud.countdown(null)
	g.hud.announce_t=0
	g.hud.announce_box.hide()
	g.weather.apply(BOOK[index].weather)
	g.ui_layer.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var top := panel_at(0,15)
	heading=UI.label("",UI.BOLD,16,UI.SUN)
	goal=UI.label("",UI.DISPLAY,27)
	hint=UI.label("",UI.BOLD,17,Color("#91efe3"))
	for c in [heading,goal,hint]: top.add_child(c)
	field_bar=ProgressBar.new()
	field_bar.show_percentage=false
	field_bar.custom_minimum_size=Vector2(0,6)
	field_bar.add_theme_stylebox_override("fill",UI.slant(UI.TEAL,0.0))
	field_bar.add_theme_stylebox_override("background",UI.slant(Color("#45475d"),0.0))
	top.add_child(field_bar)
	field_bar.hide()
	var bottom := panel_at(1,-128)
	speaker=UI.label("",UI.BOLD,17,UI.SUN)
	caption=UI.label("",UI.BOLD,21)
	caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	for c in [speaker,caption]: bottom.add_child(c)
	bottom.get_parent().hide()
	for top_bar in [true,false]:
		var bar := ColorRect.new()
		bar.color=Color(0,0,0,0.94)
		overlay.add_child(bar)
		overlay.move_child(bar,0)
		bar.anchor_left=0
		bar.anchor_right=1
		bar.anchor_top=0.0 if top_bar else 0.885
		bar.anchor_bottom=0.115 if top_bar else 1.0
		bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
		bar.hide()
		bars.append(bar)
	reset_world()

func panel_at(y: float, offset: float) -> VBoxContainer:
	var panel := UI.panel(UI.slant(Color(UI.INK,0.93),0.06,2,Color(UI.SUN,0.65),Vector4(24,12,24,12)))
	overlay.add_child(panel)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = y
	panel.anchor_bottom = y
	panel.grow_vertical = Control.GROW_DIRECTION_END if y == 0 else Control.GROW_DIRECTION_BEGIN
	panel.offset_top = offset
	panel.offset_bottom = offset
	panel.offset_left = -365
	panel.offset_right = 365
	var box := UI.vbox(3)
	panel.add_child(box)
	return box

func say(text: String, seconds := 4.8) -> void:
	caption_time=seconds
	speaker.text=text.get_slice("|",0).to_upper()
	caption.text=text.get_slice("|",1)
	speaker.get_parent().get_parent().visible=not text.is_empty()

func close() -> void:
	if not ending: persist()
	if field: field.close()
	g.combat.on_fire=Callable()
	g.combat.story_slash=Callable()
	g.pickups.show()
	g.hud.top_row.show()
	g.hud.mini.show()
	g.r.camera.fov=90
	overlay.queue_free()
	if world:
		world.queue_free()
	if not fog.is_empty():
		for k in fog: g.r.env.environment.set(k,fog[k])
	g.destruction.reset()

func clear_bots() -> void:
	for bot in g.bots:
		bot.actor.despawn()
		bot.actor.model.hide()
		bot.actor.alive=false
		bot.actor.respawn_at=-1
	enemies.clear()

func equip(id: String) -> void:
	gun=id
	actor.slot=0
	actor.weapons=[null,null]
	actor.melee_held=id=="knife"
	actor.melee_id=id if actor.melee_held else ""
	actor.stab_start=-1
	actor.hand=0
	actor.abilities=[]
	actor.gadgets=["",""]
	if actor.melee_held:
		g.player.vm.set_weapon("")
	else:
		if not inventory.has(id):
			inventory[id]=WeaponState.new(id)
		actor.weapons[0]=inventory[id]
		actor.weapon().equip(g.time)
	g.player.on_spawn()
	if episode>0 and (episode!=1 or beat>=3):
		data.active=id

func guns() -> Array:
	var result := ["knife"]
	if episode==1 and beat<3: return result
	for id in data.guns:
		if Cfg.WEAPONS.has(id) and not result.has(id): result.append(id)
	return result

func respawn(p: Vector3) -> void:
	actor.set_class("medium" if episode==0 else "light")
	actor.spawn(p+Vector3.UP*0.45,PI if episode==5 else 0.0,g.time)
	actor.melee_ready_at=0
	actor.team=-1 if episode==0 else 0
	actor.kills=0
	actor.streak=0
	if episode==0:
		equip("atm")
	else:
		var valid := guns()
		equip(data.active if valid.has(data.active) else valid.back())
	g.hud.set_death("","")
	g.hud.show_hud(true)
	g.r.set_viewmodel_visible(true)
	g.hud.top_row.hide()
	g.hud.mini.hide()

func reset_world() -> void:
	if field: field.close()
	field=null
	field_wait=0
	field_bar.hide()
	clear_bots()
	g.combat.clear()
	g.arena_events.reset()
	g.collapse.clear()
	g.debris.clear()
	g.fx.clear()
	g.destruction.reset()
	if world:
		world.get_parent().remove_child(world)
		world.queue_free()
	world=W.new()
	g.r.world.add_child(world)
	brood=Brood.new(g,world)
	if episode==7: brood.ground=J.Lantern.height
	brood.height_fn=ground_y
	brood.structures=episode in [2,3,6,7]
	allies.clear()
	camp_people.clear()
	extra=[]
	extra_key=""
	convo.clear()
	convo_t=0.0
	convo_next=Callable()
	for b in bars: b.hide()
	g.combat.on_fire=brood.fire
	g.combat.story_slash=brood.slash
	convoy.clear()
	escorts.clear()
	objective_nodes.clear()
	point=world.marker(Vector3.ZERO)
	point.hide()
	scene=-1
	elapsed=0
	waiting=0
	active_job=-1
	job_markers.clear()
	inventory.clear()
	repair_choice=0
	say("")
	if episode==0:
		storm=Storm.new(g,world)
		respawn(J.start_at(0))
		battle(8,false)
		say("Emergency band|South road is closing. Stay alive for thirty seconds. Three eliminations for extraction.")
		return
	if episode in [1,4,5]:
		world.terrain(episode==4)
		var env: Environment = g.r.env.environment
		if fog.is_empty():
			for k in ["fog_enabled","fog_density","fog_light_color","fog_depth_begin","fog_depth_end"]:
				fog[k]=env.get(k)
		env.fog_enabled=true
		env.fog_density=1.0
		env.fog_depth_begin=12 if episode==4 else 2
		env.fog_depth_end=89 if episode==4 else 39
		env.fog_light_color=Color("#efcda2" if episode==4 else "#799d93")
	match episode:
		1:
			world.car(W.trail(141,2.5),true)
			world.person("princessPanic",W.trail(5,1))
			world.person("sergeantSnap",W.trail(4,-2))
			if beat>8: world.gate.hide()
		2:
			world.library(J.LIBRARY)
			world.person("sergeantSnap",route[0][2])
			world.person("gearboxGus",route[1][2])
			world.stall(J.SHOP+Vector3(0,0,1.2),"ARMORY","#3c8174")
			world.skiff(J.valley(J.FERRY))
			for i in J.JOBS.size():
				if not data.jobs.has(i): job_markers[i]=world.marker(J.valley(J.JOBS[i][1]))
		3:
			world.canopy(true)
			world.person("dinaMite",Vector3(1,0,4))
			world.stall(SHELTER+Vector3(0,0,-1.7),"SHELTER","#277e67")
			world.person("sergeantSnap",Vector3(-3,0,5))
			for i in 3:
				world.stall(J.STALLS[i],["ORCHARD","BOOKS","FIRST AID"][i],["#cf3549","#4c67b7","#25a481"][i])
				var id: String = ["captainClick","boltBuddy","sparky"][i]
				world.person(id,J.STALLS[i]+Vector3(0,0,2))
			for i in 10:
				var civil := ToyRig.new(Chars.CHARACTERS[Chars.ALL_BOTS[i]])
				world.add_child(civil)
				civil.position=Vector3(-7+i*1.6,0,0)
				world.animators.append(civil)
				civil.set_meta("pace",3.0)
				escorts.append(civil)
		4:
			world.person("duchessDazzle",W.dune(0,-15))
			world.gate=world.group(W.dune(0,-13))
			for i in 9: world.block(Vector3(i*0.48-2,1.7,0),Vector3(0.12,3.6,0.12),world.brass,world.gate)
			if beat>2: world.gate.hide()
		5:
			world.gate.hide()
			for id in ["princessPanic","sergeantSnap","dinaMite","duchessDazzle","boltBuddy"]:
				convoy.append(world.person(id,W.trail(-146-convoy.size(),convoy.size()%2*2-1)))
		7:
			world.person("boltBuddy",J.lantern(Vector3(0,0,3.5)))
			world.person("duchessDazzle",J.lantern(Vector3(-13,0,-2.5)))
			world.person("sergeantSnap",J.lantern(Vector3(1.4,0,-11)))
			world.person("dinaMite",J.lantern(Vector3(2.2,0,-20)))
			world.person("princessPanic",J.lantern(Vector3(1.6,0,20.5)))
			for i in 8:
				var a := TAU*i/8.0
				world.lamp(J.lantern(Vector3(cos(a)*5.5,0,sin(a)*5.5))+Vector3.UP*1.4,"#ffb36b",4.5,0.9)
		6:
			world.person("gearboxGus",Vector3(-9,0,0))
			for k in range(beat,route.size()):
				if route[k][0]=="repair": g.destruction.collapse(route[k][4],0)
	var entry := J.start_at(episode)
	if beat>0:
		entry=route[beat-1][2]+Vector3(0,0,2 if episode!=5 else -2)
	if episode==2 and beat==3: entry=Vector3(-5.3,0.15,-20.5)
	if episode==2 and beat in [4,5]: entry=J.LIBRARY+Vector3(0,0,2.5)
	if episode==3 and beat in [2,4]: entry=SHELTER+Vector3(2,0,0)
	if episode==3 and beat>0:
		for i in beat:
			if route[i][0]=="rescue": world.cast[route[i][4]].position=SHELTER+Vector3(i-2,0,0)
	if episode==4 and beat==1: entry=W.dune(0,15)
	if episode==7: entry=J.lantern(entry)
	respawn(entry)
	if field==null:
		for index in Ops.entries(episode,beat):
			var part := int(mission_progress.get(str(index),0))
			if part>0 and part<Ops.LIST[index][4].length():
				actor.teleport(Ops.location(index,part)+Vector3.UP*0.6)
				break
	if episode==2 and beat==0:
		actor.yaw=-0.38
	if episode in [1,5]:
		var facing := W.trail(entry.z+(-8 if episode==1 else 8))-entry
		actor.yaw=atan2(-facing.x,-facing.z)
	prepare()

func restart() -> void:
	reset_world()

func battle(count: int, duo: bool) -> void:
	var roster := ["nitroNina","turboTim"] if duo else ["blockhead","mechaMax","rexRampage","sparky","gearboxGus","captainClick","boltBuddy","dinaMite"]
	var positions := [Vector3(-5,0,-7),Vector3(6,0,-5),Vector3(-9,0,4),Vector3(10,0,6),Vector3(-6,0,-12),Vector3(4,0,-10),Vector3(-10,0,10),Vector3(11,0,12)]
	for i in count:
		if i>=g.bots.size(): g._make_bot(roster[i],false,g._world_dict(),false)
		var b: Bot = g.bots[i]
		b.passive=false
		b.set_class("heavy" if duo else ("medium" if i%3==1 else "light"))
		b.melee_pref=false
		b.custom={"cls":b.cls,"gun":("foamFury" if i==0 else "walloper") if duo else ("atm" if b.cls=="medium" else "plasti9")}
		b.actor.team=-1 if episode==0 else 1
		var pos: Vector3 = positions[i]
		if episode==3:
			pos=Vector3(-6+3*i,0,-3 if reserve_wave>0 else 2)
			if pos.distance_to(actor.pos)<5: pos.z=6
		if episode==7:
			# round the North Shrine: on the terrace and up the slopes beside it
			pos=J.lantern([Vector3(5,0,-22),Vector3(-5,0,-22),Vector3(4.5,0,-28.5),Vector3(-4.5,0,-28.5),Vector3(8,0,-17),Vector3(-8,0,-17),Vector3(6,0,-31),Vector3(-6,0,-31)][i])

		g._respawn(b.actor,true,{"pos":pos+Vector3.UP*0.4,"yaw":PI})
		b.actor.spawn_protect_until=g.time+0.35
		if episode!=0:
			b.actor.abilities=[]
			b.actor.gadgets=["",""]
		if duo:
			b.actor.health=520
			b.actor.max_health=520
		elif episode!=0:
			b.actor.name="Pod raider %02d" % (i+1)
			b.actor.model.set_team("#f54469")
		enemies.append(b.actor)
	g._refresh_outlines()

func current() -> Array:
	return extra if not extra.is_empty() else route[beat]

func next_field() -> bool:
	var active := Ops.entries(episode,beat)
	for index in active:
		var part := int(mission_progress.get(str(index),0))
		if part>=Ops.LIST[index][4].length(): continue
		field_order=active.find(index)
		field_count=active.size()
		field=Field.new(self,index,part)
		point.visible=field.mode!="F"
		field_bar.show()
		field_bar.value=0
		return true
	return false

func finish_field() -> void:
	var index := field.id
	var part := field.stage+1
	mission_progress[str(index)]=part
	if field.mode=="F" and part==Ops.LIST[index][4].length():
		actor.teleport(J.start_at(episode)+Vector3.UP*0.3)
		actor.yaw=0
		actor.pitch=0
	field.close()
	field=null
	field_bar.hide()
	point.hide()
	g.combat.on_fire=brood.fire
	g.combat.story_slash=brood.slash
	actor.health=actor.max_health
	g.audio.countdown(true)
	if part==Ops.LIST[index][4].length():
		var replay: bool=data.cleared.has(episode)
		if not replay:
			data.rank=int(data.rank)+1
			data.credits=int(data.credits)+12
		say(Ops.LIST[index][6],5)
		goal.text=Ops.LIST[index][2]+"   /   Clear"
		hint.text="Replay complete" if replay else "+12 brass    •    Field rank %d"%data.rank
		field_wait=5
	else:
		goal.text="Checkpoint saved"
		hint.text="Next    /    "+Ops.NAMES[Ops.LIST[index][4][part]]
		field_wait=1.5
		if Ops.LIST[index][4]=="FF":
			field_wait=0
			prepare()
	persist()

func prepare() -> void:
	if not next_extra(true):
		if next_field(): return
		next_extra(false)
	var step := current()
	var kind: String=step[0]
	var key := extra_key if extra_on() else "b%d:%d"%[episode,beat]
	var before: Array=step[4].get("before",[]) if extra_on() else S.BEFORE.get("%d:%d"%[episode,beat],[])
	if episode>0 and beat==0 and not extra_on() and not intro_seen:
		intro_seen=true
		before=S.INTRO.get(episode,[])+before
	if not before.is_empty() and not before_seen.has(key):
		before_seen[key]=true
		point.hide()
		converse(before,prepare)
		return
	refresh_party(step)
	resting=false
	repair_choice=0
	point.show()
	point.position=step[2]
	if episode==2:
		world.ship.visible=beat>=5
		for node in world.hull: node.visible=beat>=10
	if kind in ["search","loot","part","stone"]:
		var chest := world.group(step[2])
		objective_nodes.append(chest)
		world.block(Vector3.UP*0.3,Vector3(1.27,0.6,0.8),world.steel,chest,0.08)
		world.block(Vector3.UP*0.57,Vector3(1.31,0.07,0.86),world.beacon,chest)
		if kind=="loot":
			var model := WeaponModel.build(step[4])
			chest.add_child(model)
			model.position.y=0.94
			model.rotation.y=PI/2
		if kind=="stone":
			world.mesh(Geo.sphere(0.4,6,4),world.beacon,Vector3.UP*1.12,chest)
	if kind in ["battle","duo"]:
		clear_bots()
		brood.clear()
		support_time=0.6
		strike_time=0
		reserve_wave=0
		if kind=="duo":
			strike=world.mesh(Geo.torus(3.5,0.11,6,42),world.ember,Vector3.ZERO)
			strike.rotation.x=PI/2
			strike.hide()
			charge=world.block(Vector3.ZERO,Vector3(0.08,0.08,30),world.beacon)
			charge.hide()
			battle(2,true)
		else:
			reserve_wave=int(step[4])/2
			battle(step[4]-reserve_wave,false)
	if kind=="warden":
		brood.spawn(1,step[2],true)
	if kind=="swarm":
		var kinds: Array=step[4].get("kinds",[]) if step[4] is Dictionary else S.swarm(episode,beat,step[4])
		if kinds.is_empty():
			brood.spawn(step[4],step[2],false)
		else:
			brood.clear()
			brood.spawn_mix(kinds,step[2])
	if kind=="camp": make_camp(step)
	if kind=="patrol":
		patrol_from=actor.pos
		patrol_i=0
		patrol_line=0
	if kind=="jobs" and data.jobs.size()>=4: advance()

func persist() -> void:
	if episode>=int(data.chapter) and not data.cleared.has(episode):
		data.chapter=episode
		data.checkpoint=beat
	Save.write(data)

func advance() -> void:
	if waiting>0 or scene>=0 or talking(): return
	var step := current()
	if step[0]=="gate" or step[0]=="free": world.gate.hide()
	if step[0]=="part": data.flags[step[1]]=true
	if step[0]=="repair": g.destruction.restore_structure(step[4])
	if step[0]=="loot":
		if not data.guns.has(step[4]): data.guns.append(step[4])
		equip(step[4])
		data.active=gun
	if step[0] in ["stone","free","build","scroll"]: data.flags[step[0]]=true
	var lines := talk_lines()
	if lines.is_empty(): say(step[3])
	point.hide()
	for n in objective_nodes: n.queue_free()
	objective_nodes.clear()
	camp_people.clear()
	g.audio.countdown(true)
	waiting=4.0 if step[3].length()>65 else 2.6
	if extra_on(): mission_progress[extra_key]=1
	if not lines.is_empty():
		waiting=0.35
		converse(lines)

func finish() -> void:
	if ending: return
	ending=true
	if not data.cleared.has(episode):
		award=BOOK[episode].COINS
		data.cleared.append(episode)
		if not testing:
			Progress.grant(award)
			Achievements.unlock(BOOK[episode].badge)
	if int(data.chapter)<=episode:
		data.chapter=mini(episode+1,BOOK.size()-1)
		data.checkpoint=0
	Save.write(data)

func cut(id: int) -> void:
	scene=id
	elapsed=0
	for b in bars: b.show()
	clear_bots()
	g.combat.clear()
	g.hud.show_hud(false)
	g.r.set_viewmodel_visible(false)
	hint.text=GInput.action_name("jump")+"    Skip"
	heading.text="FALLEN CITY"
	goal.text=["Over the edge","The crossing","The lights come back","Lanterns over the hills"][id]
	if scene==0:
		actor.teleport(Vector3(0,1,9))
		storm.rescue()
	elif scene==1:
		flight_start=world.ship.position
	elif scene==2:
		g.destruction.reset()
		world.canopy(false)
		for i in 5:
			world.person(["princessPanic","duchessDazzle","dinaMite","sergeantSnap","player"][i],Vector3(i*1.7-3.4,0,4.2))
	else:
		# the festival: everyone on the south terrace, lanterns going up over both hills
		sky.clear()
		for i in 5:
			world.person(["princessPanic","duchessDazzle","dinaMite","sergeantSnap","boltBuddy"][i],J.lantern(Vector3(i*1.6-3.2,0,22)))
		for i in 48:
			var a := i*2.39996
			var r := 2.0+sqrt(float(i))*3.4
			var lamp := world.mesh(Geo.cylinder(0.2,0.15,0.36,8),world.ember,J.lantern(Vector3(cos(a)*r,0,sin(a)*r+6))+Vector3.UP*(0.8+(i%7)*0.5))
			sky.append(lamp)

func film(dt: float) -> void:
	elapsed+=dt
	var cam: Camera3D=g.r.camera
	var text := ""
	match scene:
		0: text=storm.film(elapsed,dt)
		1:
			world.ship.position=flight_start+Vector3(0,elapsed*1.65,-elapsed*3.2)
			world.ship.rotation.z=sin(elapsed*1.2)*0.09
			cam.global_position=world.ship.position+Vector3(11,7,11-elapsed)
			cam.look_at(world.ship.position+Vector3.UP*2)
			text="Panic|The map is changing. That row of lights is the Bedroom market."
		2:
			cam.global_position=Vector3(sin(elapsed*0.35)*6,2+elapsed*0.93,10+elapsed*1.4)
			cam.look_at(Vector3(0,1.1+elapsed*0.24,3))
			text="Panic|There’s something missing." if elapsed<3 else ("Dazzle|What?" if elapsed<5 else "Panic|The sound of everybody arguing about where to put the fountain.")
		3:
			for i in sky.size():
				var lamp: Node3D=sky[i]
				lamp.position+=Vector3(sin(elapsed*0.7+i)*0.15,0.55+(i%5)*0.12,0)*dt
			# over the fountain (clear of the cherry trees), looking up the hill at everyone on the South Shrine
			cam.global_position=Vector3(sin(elapsed*0.3)*1.5,8.5+elapsed*0.25,-1.0+elapsed*0.4)
			cam.look_at(Vector3(0,7.5+elapsed*0.45,21))
			text="Panic|For everyone who didn’t make it back." if elapsed<4 else ("Dazzle|And for everyone who did." if elapsed<8 else "Bolt|Not one landing light in the sky tonight. Only lanterns.")
	say(text)
	if elapsed>=[22.0,8.0,11.0,12.0][scene] or g.input.act_pressed("jump"): finish()

func opener(dt: float) -> void:
	elapsed+=dt
	storm.shower(dt,true)
	heading.text="TOY CITY    /    FREE FOR ALL    /    MEDIUM    +160    /    ATM"
	goal.text="Stay alive    %04.1f s      •      %d / 3 eliminations" % [maxf(0,30-elapsed),actor.kills]
	hint.text="Avoid impact rings. Extraction requires both goals."
	for enemy in enemies:
		if not enemy.alive and enemy.respawn_at<=g.time: g._respawn(enemy)
	if elapsed>=30 and actor.alive:
		if actor.kills>=3:
			cut(0)
		else:
			restart()
			say("Emergency band|Extraction missed. Get three eliminations before time runs out.")

func armory(use: bool,cycle: bool) -> void:
	if cycle: offer=(offer+1)%J.ARMS.size()
	var id: String=J.ARMS.keys()[offer]
	var owned: bool=data.guns.has(id)
	var cost: int=J.ARMS[id]
	goal.text="Armory    /    "+Cfg.WEAPONS[id].name
	hint.text="%s  Next     %s  %s     •     Walk away to leave" % [GInput.action_name("ability1" if GInput.using_pad else "weapon2"),GInput.action_name("inspect"),"Equip" if owned else "Buy for %d brass"%cost]
	if use:
		if not owned:
			if data.credits<cost+(0 if data.flags.has("scroll") else 50):
				say("Gus|Earn brass at the green markers. Save fifty for the Scroll.")
				return
			data.credits-=cost
			data.guns.append(id)
		equip(id)
		persist()
		say("Gus|It’s yours. Keep it with you on the crossing.")

## A job starts at a green beacon. Its second stage stays selected until completion.
var active_job := -1
var sequence := 0
var dial := 0
var job_time := 0.0
var courier: Node3D
const SYMBOLS := ["Moon","Crown","Star","Key"]
const HOPS := [Vector3(0,0,0),Vector3(5,0,3),Vector3(-4,0,5)]
const CODE := [1,3,0]

func begin_job() -> void:
	active_job=job
	sequence=0
	dial=0
	job_time=0
	match job:
		0:
			say("Snap|The coil’s still charged. It hops every time you get close. Grab it three times.")
		1:
			say("Gus|Shove the spindle back to the mill door. It rolls away from you, so get behind it.")
			courier=world.group(point.position)
			world.mesh(Geo.cylinder(0.51,0.51,1.2),world.brass,Vector3.UP*0.52,courier).rotation.z=PI/2
		2:
			say("Archivist|First what a queen wears. Then what unlocks a door. Last, the light that follows you home.")
		3:
			say("Panic|The ink is alive. Cut the hatchlings out before you take it.")
			brood.spawn(7,point.position,false,true)

func work_job(dt: float,use: bool,cycle: bool) -> void:
	var button := GInput.action_name("inspect")
	var at := J.valley(J.JOBS[active_job][1])
	var distance := actor.pos.distance_to(at)
	job_time+=dt
	match active_job:
		0:
			var spot: Vector3=J.valley(J.JOBS[0][1]+HOPS[sequence%3])
			point.position=spot
			goal.text="Grab the runaway coil    /    %d of 3" % sequence
			hint.text="%s  Grab     /     %.0f m" % [button,actor.pos.distance_to(spot)]
			if use and actor.pos.distance_to(spot)<2.2:
				sequence+=1
				g.audio.countdown(true)
			if sequence<3: return
		1:
			var door := Vector3(18.8,0,8.4)
			var p := courier.position
			var gap := Vector2(p.x-actor.pos.x,p.z-actor.pos.z)
			point.position=door
			goal.text="Shove the spindle to the mill door"
			hint.text="Mill    %.0f m     /     Walk into it from behind" % p.distance_to(door)
			if gap.length()>9:
				point.position=p
				hint.text="Return to the spindle    /    %.0f m"%gap.length()
				return
			if gap.length()<1.8 and gap.length()>0.05:
				var push := gap.normalized()*dt*4.6
				courier.position=J.valley(p+Vector3(push.x,0,push.y))
				courier.get_child(0).rotate_y(dt*5)
			if courier.position.distance_to(door)>2.5: return
			courier.queue_free()
		2:
			if cycle: dial=(dial+1)%SYMBOLS.size()
			goal.text="Seal    /    Queen’s headwear · Door opener · Night light"
			hint.text="%s  %s     /     %s  Stamp     /     %d of 3" % [GInput.action_name("ability1" if GInput.using_pad else "weapon2"),SYMBOLS[dial],button,sequence]
			if distance>4:
				hint.text="Return to the seal    /    %.0f m"%distance
				return
			if use:
				if dial==CODE[sequence]:
					sequence+=1
					g.audio.countdown(true)
				else:
					sequence=0
					say("Archivist|Smooth out the wax. Start with the queen.")
			if sequence<3: return
		3:
			brood.update(dt,actor)
			goal.text="Purge the meteor ink"
			hint.text="%d hatchlings left"%brood.units.size()
			if not brood.units.is_empty():
				point.position=brood.units[0].root.position
				return
	active_job=-1
	data.jobs.append(job)
	data.credits+=40
	job_markers[job].hide()
	persist()
	say(J.JOBS[job][2]+"   +40 brass")
	if data.jobs.size()==4:
		advance()
	else:
		point.position=nearest_job()

func nearest_job() -> Vector3:
	var best := INF
	for i in J.JOBS.size():
		if data.jobs.has(i): continue
		var dist := actor.pos.distance_to(J.valley(J.JOBS[i][1]))
		if dist<best:
			best=dist
			job=i
	goal.text="%s    /    %d of 4 recovered" % [J.JOBS[job][0],data.jobs.size()]
	return J.valley(J.JOBS[job][1])

const PIECES := {"store":"Shopfront","apartments":"Window","hotel":"Canopy","townhall":"Clock"}
func interact() -> void:
	var step := current()
	match step[0]:
		"rescue":
			resting=true
			return
		"jobs":
			begin_job()
			return
		"scroll":
			if not data.flags.has("scroll"):
				if data.credits<50 or data.jobs.size()<4: return
				data.credits-=50
		"build":
			for part in route:
				if part[0]=="part" and not data.flags.has(part[1]): return
		"repair":
			if not data.flags.has("scroll") or not data.flags.has("stone"): return
			if PIECES.keys()[repair_choice]!=step[4]:
				say("Gus|Check the shape in the Scroll. Try another piece.")
				return
	advance()
	persist()

var job_markers := {}
const SHELTER := Vector3(-9,0,7)
func walk(dt: float) -> void:
	var camping: bool=current()[0]=="camp"
	for i in convoy.size():
		if camping: break
		var ally: ToyRig=convoy[i]
		var dest := W.trail(clampf(actor.pos.z-2.5-i*1.35,-153,151),1.35 if i%2 else -1.35)
		var gap := ally.position.distance_to(dest)
		ally.set_meta("pace",4.0 if gap>0.2 else 0.0)
		if gap>0.3 and g.time>=float(ally.get_meta("aim_until",0.0)):
			ally.set_meta("face_at",dest+(dest-ally.position))
			ally.set_meta("face_until",g.time+0.2)
		ally.position=ally.position.move_toward(dest,dt*9)
	for i in escorts.size():
		escorts[i].set_meta("face_at",escorts[i].position+Vector3(0,0,signf(cos(g.time*0.8+i))))
		escorts[i].set_meta("face_until",g.time+0.2)
		escorts[i].position.z=sin(g.time*0.8+i)*3

func tick(dt: float) -> void:
	if ending: return
	if not data.cleared.has(episode):
		data.seconds=float(data.seconds)+dt
		if episode==2 and not data.flags.has("scroll"): data.to_scroll=data.seconds
	world.animate(dt,g.time,actor.pos)
	if g.audio.music: g.audio.music.set_story(mood(dt))
	if scene>=0:
		film(dt)
		return
	if talking():
		talk_tick(dt)
		return
	g.hud.top_row.hide()
	g.hud.mini.hide()
	caption_time-=dt
	if caption_time<=0: speaker.get_parent().get_parent().hide()
	if not actor.alive:
		restart()
		say("Radio|Try again. Stay alive for the full thirty seconds." if episode==0 else "Radio|Back at the checkpoint. You’ve still got your gear.")
		return
	if episode==0:
		opener(dt)
		return
	walk(dt)
	follow(dt)
	if field_wait>0:
		field_wait-=dt
		if field_wait<=0: prepare()
		return
	if waiting>0:
		waiting-=dt
		if waiting<=0:
			if extra_on():
				extra=[]
				extra_key=""
				persist()
				prepare()
			elif beat+1<route.size():
				beat+=1
				persist()
				prepare()
			elif episode==2: cut(1)
			elif episode==6: cut(2)
			elif episode==7: cut(3)
			else: finish()
		return
	var use: bool=g.input.act_pressed("inspect")
	var cycle: bool=g.input.act_pressed("weapon2") or g.input.act_pressed("ability1")
	if (not field or not field.atlas) and (g.input.act_pressed("weapon1") or g.input.act_pressed("swap")):
		var options := guns()
		equip(options[(options.find(gun)+1)%options.size()])
		persist()
	if field:
		if field.tick(self,dt,use,cycle):
			finish_field()
		else:
			field_bar.value=100.0*field.progress/field.duration
		return
	var step := current()
	var kind: String=step[0]
	heading.text="%s    /    %02d · %02d     /     %s  Gear    %s" % [BOOK[episode].TITLE.to_upper(),beat+1,route.size(),GInput.action_name("swap" if GInput.using_pad else "weapon1"),gun.to_upper()]
	goal.text=step[1]
	if episode==2:
		heading.text+="    /    %d BRASS"%data.credits
		if active_job>=0:
			work_job(dt,use,cycle)
			return
		if actor.pos.distance_to(J.SHOP)<1.8 and beat>0:
			armory(use,cycle)
			return
	if kind in ["battle","duo"]:
		defend(dt,kind=="duo")
		return
	if kind in ["warden","swarm"]:
		brood.update(dt,actor)
		if brood.units.is_empty():
			advance()
			return
		if kind=="warden" and not brood.anchors.is_empty():
			point.position=brood.anchors[0].gem.global_position
			goal.text="Shatter the crystals    /    %d left"%brood.anchors.size()
			hint.text="Jump the red beams and shockwaves    /    "+bearing(point.position-actor.pos)
			return
		if kind=="warden":
			hint.text="Warden    %d HP     /     %s" % [brood.units[0].hp,"Shell open! Fire!" if brood.open else "Move out of the impact ring"]
		else:
			hint.text="%d %s    /    %s  Attack" % [brood.units.size(),"aliens left" if brood.units[0].has("kind") else "hatchlings",GInput.action_name("fire")]
		var nearest: Vector3=brood.units[0].root.position
		for u in brood.units:
			if actor.pos.distance_to(u.root.position)<actor.pos.distance_to(nearest): nearest=u.root.position
		point.position=nearest
		hint.text+="    /    "+bearing(nearest-actor.pos)
		return
	if kind=="camp":
		camp_tick(dt,use)
		return
	if kind=="patrol":
		patrol_tick(dt)
		return
	var target: Vector3=nearest_job() if kind=="jobs" else step[2]
	var prompt := GInput.action_name("inspect")+"  Interact"
	if kind=="scroll": prompt=GInput.action_name("inspect")+"  Bind   /   50 brass"
	if kind=="repair":
		if cycle: repair_choice=(repair_choice+1)%PIECES.size()
		prompt="Scroll   %s     /    %s  %s     /    %s  Fit" % [PIECES[step[4]],GInput.action_name("ability1" if GInput.using_pad else "weapon2"),PIECES.values()[repair_choice],GInput.action_name("inspect")]
	if kind=="rescue" and resting:
		var npc: ToyRig=world.cast[step[4]]
		target=SHELTER
		prompt="Lead the vendor to shelter"
		if npc.position.distance_to(actor.pos)>12:
			target=npc.position
			prompt="Go back for the vendor"
		else:
			npc.position=npc.position.move_toward(actor.pos,dt*4.6)
			npc.set_meta("pace",4.6)
			if npc.position.distance_to(SHELTER)<3:
				npc.set_meta("pace",0.0)
				advance()
				return
	point.position=target
	var d := target-actor.pos
	hint.text=bearing(d)+"    /    "+(prompt if d.length()<3.7 or resting else "Follow the beacon")
	if use and d.length()<3.7 and not resting: interact()

func bearing(d: Vector3) -> String:
	var angle := wrapf(atan2(-d.x,-d.z)-actor.yaw,-PI,PI)
	var arrow := "↑" if absf(angle)<0.35 else ("←" if angle>0 else "→")
	return "%s  %.0f m" % [arrow,d.length()]

var reserve_wave := 0
var support_time := 0.0
var strike_time := 0.0
var strike: Node3D
var charge: Node3D
var charge_origin := Vector3.ZERO
var charge_direction := Vector3.ZERO

func defend(dt: float,duo: bool) -> void:
	var alive := enemies.filter(func(a): return a.alive)
	var haven := J.lantern(Vector3(0,0,-24)) if episode==7 else SHELTER
	if alive.is_empty() and not duo:
		if reserve_wave>0:
			var n := reserve_wave
			reserve_wave=0
			clear_bots()
			brood.clear()
			brood.spawn_mix(S.boarders(n),current()[2],8.0)
			say("Dina-Mite|The shells are cracking open on the steps! Hold the terrace!" if episode==7 else "Dina-Mite|The shells are opening! Those are the real aliens. Aim for the heads!",4)
			return
		if not brood.units.is_empty():
			brood.update(dt,actor)
			var near: Vector3=brood.units[0].root.position
			for u in brood.units:
				if actor.pos.distance_to(u.root.position)<actor.pos.distance_to(near): near=u.root.position
			point.position=near+Vector3.UP*2
			hint.text="%d aliens left    /    %s    /    %s" % [brood.units.size(),"Heal inside the shrine" if episode==7 else "Heal by the green canopy",bearing(near-actor.pos)]
			if actor.pos.distance_to(haven)<3:
				actor.health=minf(actor.max_health,actor.health+dt*15)
			guard_fire(dt)
			return
	if alive.is_empty():
		if is_instance_valid(strike): strike.hide()
		if is_instance_valid(charge): charge.hide()
		advance()
		return
	var target: Actor=alive.front()
	for other in alive:
		if other.pos.distance_squared_to(actor.pos)<target.pos.distance_squared_to(actor.pos): target=other
	point.position=target.pos+Vector3.UP*2
	if duo:
		twins(dt)
		return
	hint.text="%d raiders left    /    %s" % [alive.size()+reserve_wave,"Regroup inside the shrine to heal" if episode==7 else "Regroup by the green canopy to heal"]
	if actor.pos.distance_to(haven)<3:
		actor.health=minf(actor.max_health,actor.health+dt*15)
	guard_fire(dt)

## Nina marks a blast radius. Tim sweeps the lane he sighted a second earlier.
func twins(dt: float) -> void:
	var nina: Actor=enemies[0]
	var tim: Actor=enemies[1]
	hint.text="Nina    %d HP       /       Tim    %d HP" % [maxi(0,nina.health),maxi(0,tim.health)]
	var prev := strike_time
	strike_time+=dt
	if strike_time>=7: strike_time=0
	if nina.alive and prev<1.3 and strike_time>=1.3:
		strike.position=actor.pos+Vector3.UP*0.12
		strike.show()
	if strike.visible:
		hint.text+="     /     Leave the ring!"
		if not nina.alive: strike.hide()
		elif strike_time>=3.1:
			strike.hide()
			g.fx.explosion(strike.position,Vector3.UP,["#c31d55","#ff9152","#ffcc73"],false)
			g.audio.collapse_land(strike.position)
			if actor.pos.distance_to(strike.position)<3.5:
				g.combat.apply_damage(actor,nina,34,false,actor.pos,"block",Vector3.UP)
	if tim.alive and prev<4 and strike_time>=4:
		charge_origin=tim.chest_pos()
		charge_direction=(actor.chest_pos()-charge_origin).normalized()
		charge.position=charge_origin+charge_direction*15
		charge.look_at(charge_origin)
		charge.show()
	if charge.visible:
		hint.text+="     /     Sidestep!"
		if not tim.alive: charge.hide()
		elif strike_time>=5.4:
			charge.hide()
			g.fx.tracer(charge_origin,charge_origin+charge_direction*30,"#7acfff",0.32,0.28)
			var p := actor.chest_pos()
			var closest := Geometry3D.get_closest_point_to_segment(p,charge_origin,charge_origin+charge_direction*30)
			if p.distance_to(closest)<1.25 and g.phys.los(charge_origin,p,true):
				g.combat.apply_damage(actor,tim,36,false,p,"walloper",charge_direction)


# ------------------------------------------------------------------ extras (scenes.gd)
## An extra step (a camp, a patrol, an alien fight) played before the route's beat. Saved like a mission.
var extra := []
var extra_key := ""
var intro_seen := false
var before_seen := {}

func extra_on() -> bool:
	return not extra.is_empty()

func next_extra(first: bool) -> bool:
	extra=[]
	extra_key=""
	var list := S.extras(episode,beat)
	for i in list.size():
		var payload: Dictionary=list[i][4]
		if bool(payload.get("first",false))!=first: continue
		var k := "x%d.%d.%d" % [episode,beat,i]
		if int(mission_progress.get(k,0))>0: continue
		extra=list[i]
		extra_key=k
		return true
	return false

func talk_lines() -> Array:
	if extra_on(): return current()[4].get("after",[])
	return S.TALKS.get("%d:%d" % [episode,beat],[])

## Ground height (terrain only) for the chapter's map.
func ground_y(x: float, z: float) -> float:
	match episode:
		1,5: return W.height(x-W.WOODS.x,z)
		4: return W.height(x-W.WOODS.x,z,true)
		2: return ArenaValley.height(x,z)
		7: return J.Lantern.height(x,z)
	return 0.0

# ------------------------------------------------------------------ music
var fight_hold := 0.0
## Fight music only while something is trying to pop you; calm for talks, camps, walking and puzzles; quiet
## (just the map's ambience) for the sneak.
func mood(dt: float) -> String:
	if scene>=0 or talking(): return "calm"
	var hot := episode==0
	if field:
		if field.mode=="Q": return "fight" if field.awake else "quiet"
		hot = not field.units.is_empty() or field.mode in ["M","A","G","O","W","Z","X","D","U"]
	elif not route.is_empty():
		var kind: String=current()[0]
		hot = hot or kind in ["battle","duo","warden"] or not brood.units.is_empty() or active_job==3
	if hot: fight_hold=5.0
	else: fight_hold-=dt
	return "fight" if fight_hold>0 else "calm"

# ------------------------------------------------------------------ talk scenes
## A conversation stops the game: letterbox bars, the HUD and your blaster hidden, a stand-in of your toy, and
## the camera cutting over one shoulder to whoever is speaking. Interact / fire = next line, jump = skip.
var convo := []
var convo_t := 0.0
var convo_next := Callable()
var stand_in: ToyRig
var partner: ToyRig
var shot_from := Vector3.ZERO
var shot_to := Vector3.ZERO
var shot_t := 0.0
var bars := []

func talking() -> bool:
	return convo_t>0 or not convo.is_empty()

func converse(lines: Array, then := Callable(), with: ToyRig = null) -> void:
	if lines.is_empty():
		if then.is_valid(): then.call()
		return
	convo=lines.duplicate()
	convo_next=then
	convo_t=0.0
	g.hud.show_hud(false)
	g.r.set_viewmodel_visible(false)
	heading.get_parent().get_parent().hide()
	field_bar.hide()
	for b in bars: b.show()
	if not is_instance_valid(stand_in):
		stand_in=ToyRig.new(Chars.CHARACTERS["player"])
		world.add_child(stand_in)
		world.animators.append(stand_in)
	stand_in.show()
	stand_in.position=actor.pos
	partner=with
	if partner==null:
		var best := 9.0
		for id in world.cast:
			var rig = world.cast[id]
			if id=="player" or not is_instance_valid(rig) or not rig.is_visible_in_tree(): continue
			var d: float=rig.position.distance_to(actor.pos)
			if d<best:
				best=d
				partner=rig
	stand_in.rotation.y=actor.yaw+PI
	if partner: space_out(partner)
	if partner:
		stand_in.set_meta("face_at",partner.position)
		stand_in.set_meta("face_until",g.time+9999.0)
	else:
		stand_in.remove_meta("face_until")
	line()

func line() -> void:
	var text: String=convo.pop_front()
	convo_t=clampf(1.9+text.get_slice("|",1).length()*0.05,2.8,7.5)
	say(text,convo_t+0.3)
	var who := text.get_slice("|",0)
	var rig: ToyRig=null
	if who=="You": rig=stand_in
	elif S.SPEAKERS.has(who) and world.cast.has(S.SPEAKERS[who]):
		var found = world.cast[S.SPEAKERS[who]]
		if is_instance_valid(found) and found.is_visible_in_tree() and found.position.distance_to(stand_in.position)<15: rig=found
	if rig and rig!=stand_in and rig!=partner:
		partner=rig
		space_out(partner)
		stand_in.set_meta("face_at",partner.position)
	# whoever is in the shot looks at you while the line lasts
	for toy in [rig,partner]:
		if toy and toy!=stand_in:
			toy.set_meta("face_at",stand_in.position)
			toy.set_meta("face_until",g.time+convo_t+0.6)
	frame(rig)

## Two toys nose to nose make a shot of one face: keep your stand-in a couple
## of metres from whoever you are talking to (only the stand-in moves, on open ground).
func space_out(other: ToyRig) -> void:
	var d := stand_in.position-other.position
	d.y=0
	if d.length()>=2.4: return
	var away := d.normalized() if d.length()>0.05 else Vector3(sin(actor.yaw),0,cos(actor.yaw))
	for turn in [0.0,0.6,-0.6,1.2,-1.2,PI*0.5,-PI*0.5]:
		var p: Vector3=other.position+away.rotated(Vector3.UP,turn)*2.4
		p.y=ground_y(p.x,p.z)
		if absf(p.y-other.position.y)<0.6 and g.phys.capsule_fits(p+Vector3.UP*0.3,0.3,0.45) and g.phys.los(p+Vector3.UP*1.4,other.position+Vector3.UP*1.4,true):
			stand_in.position=p
			return

func frame(rig: ToyRig) -> void:
	var me := stand_in.position+Vector3.UP*1.45
	if rig==stand_in and partner:
		shoulder(partner.position+Vector3.UP*1.45,me)
	elif rig and rig!=stand_in:
		shoulder(me,rig.position+Vector3.UP*1.45)
	else:
		# the radio, a villager off screen, or you thinking aloud: a slow push in on your toy
		var front := Vector3(sin(stand_in.rotation.y),0,cos(stand_in.rotation.y))
		shot_to=me
		shot_from=me+front*2.4+front.cross(Vector3.UP)*0.7+Vector3.UP*0.3
	# A post or wall in the way: swing round the speaker to the clearest angle
	# instead of pulling the camera into their face.
	var back: Vector3=shot_from-shot_to
	var best := back
	var best_room := -1.0
	for turn in [0.0,0.5,-0.5,1.0,-1.0,1.6,-1.6,2.4,-2.4,PI]:
		var dir: Vector3=back.rotated(Vector3.UP,turn)
		var hit: Dictionary=g.phys.raycast(shot_to,dir.normalized(),dir.length(),true)
		var room: float=dir.length() if hit.is_empty() else hit.dist-0.25
		if room>=dir.length()*0.9:
			best=dir
			best_room=room
			break
		if room>best_room:
			best=dir
			best_room=room
	shot_from=shot_to+best.normalized()*clampf(best_room,0.4,best.length())
	shot_t=0.0

## Over the near toy's shoulder, looking at the far one.
func shoulder(near: Vector3, far: Vector3) -> void:
	var d := far-near
	d.y=0
	d=d.normalized() if d.length()>0.05 else Vector3.FORWARD
	shot_from=near-d*1.35+d.cross(Vector3.UP)*0.8+Vector3.UP*0.2
	shot_to=far+Vector3.DOWN*0.08

func talk_tick(dt: float) -> void:
	var left := dt
	if g.input.act_pressed("jump"):
		convo.clear()
		convo_t=0.0
		left=0.0
	elif g.input.act_pressed("inspect") or g.input.act_pressed("fire"):
		convo_t=0.0
		left=0.0
	while true:
		convo_t-=left
		if convo_t>0: break
		left=-convo_t
		if convo.is_empty():
			end_talk()
			return
		line()
	shot_t+=dt
	var cam: Camera3D=g.r.camera
	var drift: Vector3=(shot_to-shot_from).normalized()*minf(shot_t,8.0)*0.05
	if shot_from.distance_to(shot_to)>0.2:
		cam.global_position=shot_from+drift
		cam.look_at(shot_to)
	cam.fov=52

func end_talk() -> void:
	convo.clear()
	convo_t=0.0
	for b in bars: b.hide()
	if is_instance_valid(stand_in): stand_in.hide()
	g.hud.show_hud(true)
	g.r.set_viewmodel_visible(true)
	g.hud.top_row.hide()
	g.hud.mini.hide()
	heading.get_parent().get_parent().show()
	if field: field_bar.show()
	say("")
	var then := convo_next
	convo_next=Callable()
	if then.is_valid(): then.call()

# ------------------------------------------------------------------ friends
## Toys walking with you. They keep a step behind, stand on whatever is under them, and shoot whatever is
## shooting at you (aliens, field drones, pod raiders).
var allies := []
var guard_al := {}

func refresh_party(step: Array) -> void:
	var ids: Array=S.party(episode,beat).duplicate()
	if step[0]=="patrol":
		for id in step[4].get("with",[]):
			if not ids.has(id): ids.append(id)
	allies.clear()
	for id in ids:
		var rig = world.cast.get(id)
		if not is_instance_valid(rig):
			rig=world.person(id,actor.pos+Vector3(randf_range(-2,2),0,2.5))
		rig.show()
		allies.append({"rig":rig,"cd":randf_range(0.4,1.2),"follow":true})
	if episode==5:
		for rig in convoy: allies.append({"rig":rig,"cd":randf_range(0.4,1.6),"follow":false})

func follow(dt: float) -> void:
	if allies.is_empty(): return
	var camping: bool=current()[0]=="camp"
	var fwd := Vector3(-sin(actor.yaw),0,-cos(actor.yaw))
	var right := Vector3(cos(actor.yaw),0,-sin(actor.yaw))
	var n := 0
	for al in allies:
		var rig: ToyRig=al.rig
		if not is_instance_valid(rig): continue
		if al.follow and not camping:
			var slot: Vector3=actor.pos-fwd*(2.2+1.3*int(n/2))+right*(1.4 if n%2==0 else -1.4)
			n+=1
			var flat := Vector2(slot.x-rig.position.x,slot.z-rig.position.z).length()
			if flat>22 or rig.position.distance_to(actor.pos)>28:
				rig.position=Vector3(slot.x,brood.floor_y(Vector3(slot.x,actor.pos.y,slot.z)),slot.z)
			elif flat>0.7:
				var sp := minf(7.5,2.5+flat*1.5)
				var next: Vector3=rig.position.move_toward(Vector3(slot.x,rig.position.y,slot.z),dt*sp)
				next.y=brood.floor_y(next)
				rig.position=next
				rig.set_meta("pace",sp)
				if g.time>=float(rig.get_meta("aim_until",0.0)):
					rig.set_meta("face_at",slot)
					rig.set_meta("face_until",g.time+0.15)
			else:
				rig.set_meta("pace",0.0)
		if not camping: shoot(al,dt)

func shoot(al: Dictionary, dt: float) -> void:
	al.cd-=dt
	if al.cd>0: return
	var rig: ToyRig=al.rig
	var from: Vector3=rig.position+Vector3.UP*1.3
	var best := 24.0
	var pick = null
	var kind := ""
	var at := Vector3.ZERO
	if not brood.boss:
		for u in brood.units:
			var p: Vector3=u.root.position+Vector3.UP*(Brood.BOXES[u.kind][0][0] if u.has("kind") else 0.44)
			var d := from.distance_to(p)
			if d<best and g.phys.los(from,p,true):
				best=d
				pick=u
				kind="brood"
				at=p
	if field:
		for u in field.units:
			if u.kind=="target" or u.get("sleep",false): continue
			var p: Vector3=u.node.position
			var d := from.distance_to(p)
			if d<best and g.phys.los(from,p,true):
				best=d
				pick=u
				kind="field"
				at=p
	for e in enemies:
		if not e.alive: continue
		var p: Vector3=e.chest_pos()
		var d := from.distance_to(p)
		if d<best and g.phys.los(from,p,true):
			best=d
			pick=e
			kind="bot"
			at=p
	if pick==null:
		al.cd=0.3
		return
	al.cd=float(al.get("every",randf_range(1.0,1.5)))
	var dmg: float=float(al.get("dmg",7.0 if allies.size()>3 else 12.0))
	g.fx.tracer(from,at,"#65ffcb",0.05,0.19)
	g.audio.gunshot("plasti9",from)
	rig.set_meta("face_at",at)
	rig.set_meta("face_until",g.time+0.8)
	rig.set_meta("aim_until",g.time+0.8)
	match kind:
		"brood": brood.hurt(pick,dmg,true)
		"field": field.hit(pick,dmg,true)
		"bot": g.combat.apply_damage(pick,null,dmg,false,at,"plasti9",(at-from).normalized())

## Snap or Dina-Mite covering you in a market / shrine battle.
func guard_fire(dt: float) -> void:
	var guard: ToyRig=world.cast["sergeantSnap" if beat<(4 if episode==3 else 6) else "dinaMite"]
	if guard_al.get("rig")!=guard: guard_al={"rig":guard,"cd":0.6,"follow":false,"dmg":13.0,"every":1.15}
	shoot(guard_al,dt)

# ------------------------------------------------------------------ camps
## A safe place: a fire, everyone sitting round it with something to say (a marker over each toy you haven't
## talked to), full health, calm music. Interact at the fire to move on when you're ready.
var camp_people := []
var camp_fire := Vector3.ZERO

## The nearest place round p with room for a toy (rings out to 4.5 m).
func clear_spot(p: Vector3, room := 0.42) -> Vector3:
	for k in 37:
		var c := p
		if k>0:
			var a := k*2.39996
			c=p+Vector3(cos(a),0,sin(a))*(0.5+0.11*k)
		c.y=brood.floor_y(Vector3(c.x,p.y,c.z))
		if g.phys.capsule_fits(c+Vector3.UP*0.3,room,0.5): return c
	return p

func make_camp(step: Array) -> void:
	var p: Dictionary=step[4]
	var fire: Vector3=clear_spot(step[2],0.7)
	camp_fire=fire
	objective_nodes.append(world.campfire(fire))
	camp_people.clear()
	var chats: Dictionary=p.get("chats",{})
	var ids: Array=chats.keys()
	for i in ids.size():
		var id: String=ids[i]
		var a := TAU*i/float(ids.size())+0.5
		var spot := clear_spot(fire+Vector3(cos(a),0,sin(a))*2.5)
		var rig = world.cast.get(id)
		if not is_instance_valid(rig): rig=world.person(id,spot)
		elif not p.get("stay",false): rig.position=spot
		rig.show()
		rig.set_meta("pace",0.0)
		var mark := world.marker(rig.position+Vector3.UP*2.05)
		objective_nodes.append(mark)
		camp_people.append({"rig":rig,"id":id,"lines":chats[id],"mark":mark,"done":false})
	point.position=fire

func camp_tick(dt: float, use: bool) -> void:
	var step := current()
	var fire: Vector3=camp_fire
	actor.health=minf(actor.max_health,actor.health+dt*30)
	var near := {}
	var best := 2.8
	var left := 0
	for c in camp_people:
		if not is_instance_valid(c.rig): continue
		c.mark.position=c.rig.position+Vector3.UP*2.05
		if not c.done: left+=1
		var d: float=actor.pos.distance_to(c.rig.position)
		if d<best:
			best=d
			near=c
	var key := GInput.action_name("inspect")
	var at_fire := Vector2(actor.pos.x-fire.x,actor.pos.z-fire.z).length()<2.3
	var rest: String=step[4].get("rest","Rest at the fire")
	goal.text=step[1]
	point.position=fire
	if use and at_fire and (near.is_empty() or best>1.6):
		interact()
		return
	if use and not near.is_empty():
		var lines: Array=near.lines if not near.done else [near.lines.back()]
		near.done=true
		near.mark.hide()
		converse(lines,Callable(),near.rig)
		return
	if not near.is_empty():
		hint.text="%s  Talk to %s" % [key,Chars.CHARACTERS[near.id].name]
	elif at_fire:
		hint.text="%s  %s" % [key,rest]
	else:
		hint.text=("%d to talk to    /    " % left if left>0 else "")+rest+"    /    "+bearing(fire-actor.pos)

# ------------------------------------------------------------------ patrols
## Walk somewhere with friends. Aliens jump out partway; the patrol ends when you arrive with all of them down.
var patrol_from := Vector3.ZERO
var patrol_i := 0
var patrol_line := 0
const CONTACT := ["Snap|Contact! Get down!","Panic|They’re coming out of the trees!","Snap|Here they come! Stay together!","Dina-Mite|Company!"]

func patrol_tick(dt: float) -> void:
	var step := current()
	var p: Dictionary=step[4]
	var dest: Vector3=step[2]
	var total := maxf(8.0,Vector2(patrol_from.x-dest.x,patrol_from.z-dest.z).length())
	var left := Vector2(actor.pos.x-dest.x,actor.pos.z-dest.z).length()
	var frac := 1.0-left/total
	var lines: Array=p.get("lines",[])
	var amb: Array=p.get("ambush",[])
	while patrol_line<lines.size() and frac>=float(lines[patrol_line][0]):
		say(lines[patrol_line][1],4.5)
		patrol_line+=1
	if brood.units.is_empty() and patrol_i<amb.size() and frac>=float(amb[patrol_i][0]):
		var ahead := dest-actor.pos
		ahead.y=0
		brood.spawn_mix(amb[patrol_i][1],actor.pos+ahead.normalized()*9.0,7.0)
		say(CONTACT[patrol_i%CONTACT.size()],3)
		patrol_i+=1
		g.audio.countdown(false)
	if not brood.units.is_empty():
		brood.update(dt,actor)
		var near: Vector3=brood.units[0].root.position
		for u in brood.units:
			if actor.pos.distance_to(u.root.position)<actor.pos.distance_to(near): near=u.root.position
		point.position=near+Vector3.UP*1.5
		goal.text=step[1]
		hint.text="%d aliens    /    Fight together    /    %s" % [brood.units.size(),bearing(near-actor.pos)]
		return
	if patrol_i>=amb.size() and left<4.0:
		advance()
		return
	point.position=dest
	goal.text=step[1]
	hint.text=bearing(dest-actor.pos)+"    /    Lead the way"
