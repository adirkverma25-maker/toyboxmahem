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
const Jn = preload("res://scripts/story/journeys.gd")
const Acts = preload("res://scripts/story/acts.gd")
const Ends = preload("res://scripts/story/endgame.gd")
var acts := Acts.new(self)
var camp := preload("res://scripts/story/campaign.gd").new(self)
var director := preload("res://scripts/story/director.gd").new(self)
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
	return "Prologue" if index==0 else ("Finale" if index==BOOK.size()-1 else "Chapter %d" % index)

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
	var span: float=[0.0,7.0,2.6,2.0,1.5,3.0,4.0,2.6,7.4,4.2,9.5,3.0,6.0,8.0][episode]
	var base: float=BOOK[episode].hour
	if route.is_empty(): return base
	# the last chapter: dusk in the city, hours under the factory's roof, out at dawn, home in the morning
	if episode==13: return [18.2,18.3,18.6,18.4,16.0,16.0,16.0,16.0,30.4,31.0,33.0,34.0][mini(beat,11)]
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
	Jn.use(index)
	route=J.route(index)
	testing=test
	beat=clampi(checkpoint,0,route.size()-1)
	travel=not data.cleared.has(index)
	# -1 (chapter select) resumes this chapter where you left it; it used to restart it and save over your place.
	if checkpoint<0: checkpoint=int(data.checkpoint) if index==int(data.chapter) and travel else 0
	# Replays get their own checkpoints so they cannot overwrite first clears.
	if travel: mission_progress=data.operations
	# models load now, behind the loading screen, never in the middle of a fight
	StoryProps.warm(["war"] if index>=10 else ["aliens"]+(["reels","snow"] if index==8 else ["snow"] if index==9 else []))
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
	menu_box=panel_at(1,-250)
	menu_box.get_parent().hide()
	fader=ColorRect.new()
	fader.color=Color(0,0,0,0)
	fader.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.add_child(fader)
	fader.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
	prewarm()

## Show every alien and every model of this chapter once, as specks in front of the camera, while the chapter opens:
## the graphics driver builds their shaders now instead of freezing the first fight.
var tray: Node3D
func prewarm() -> void:
	if DisplayServer.get_name()=="headless": return  # nothing is drawn there
	tray=Node3D.new()
	g.r.camera.add_child(tray)
	tray.position=Vector3(0,0,-1.5)
	var items := []
	if brood and episode<10:
		for kind in ["hatchling","stalker","spitter","trooper","brute"]: items.append(brood.alien_model(kind))
	for sheet in StoryProps.loaded():
		if sheet=="aliens": continue
		for m in StoryProps.loaded()[sheet].values():
			var n := MeshInstance3D.new()
			n.mesh=m
			items.append(n)
	if episode>=10:
		for id in camp.RANKS:
			var toy := ToyRig.new(camp.recall_def(id))
			camp.uniform(toy,id)
			items.append(toy)
	for i in items.size():
		var n: Node3D=items[i]
		if n.get_parent(): n.get_parent().remove_child(n)
		tray.add_child(n)
		n.position=Vector3((i%12-5.5)*0.05,(i/12-2)*0.05,0)
		n.scale=Vector3.ONE*0.0015
	# the burst aliens arrive in, out of sight under the ground ahead
	var cam: Transform3D=g.r.camera.global_transform
	g.fx.explosion(cam.origin-cam.basis.z*60+Vector3.DOWN*25,Vector3.UP,["#ff2642","#7647ad","#ffd27a"],false)
	var mine := tray
	var tree: SceneTree=g.get_tree()
	for i in 8: await tree.process_frame
	if is_instance_valid(mine): mine.queue_free()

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
	acts.clear()
	director.stop()
	camp.close()
	if is_instance_valid(tray): tray.free()
	StoryProps.clear()
	acts.r=null  # the two hold each other; let both go
	director.r=null
	if site_mark>=0: g.destruction.trim(site_mark)
	Jn.use(0)
	g.combat.on_fire=Callable()
	g.combat.story_slash=Callable()
	g.pickups.show()
	g.hud.top_row.show()
	g.hud.mini.show()
	g.r.camera.fov=90
	g.r.camera.far=400
	overlay.queue_free()
	if world:
		world.queue_free()
	if not fog.is_empty():
		for k in fog: g.r.env.environment.set(k,fog[k])
	g.destruction.reset()
	Actor.gravity_scale=1.0

var site_mark := -1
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
	actor.melee_held=Cfg.MELEE.has(id)
	if episode>=10:
		# spears, shields and pickaxes belong to other classes: borrow the class, keep the legs and the health
		actor.cls="light"
		for c in Cfg.CLASSES: if (Cfg.CLASSES[c].melees as Array).has(id): actor.cls=c
	actor.melee_id=id if actor.melee_held else ""
	actor.stab_start=-1
	actor.hand=0
	var ab: String=str(data.get("ability",""))
	actor.abilities=[ab] if episode>=2 and ab!="" and Cfg.ABILITIES.has(ab) else []
	actor.gadgets=[str(data.get("gear","")) if episode>=10 else "",""]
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

## Chapters 10 on hand out the whole toy box. You carry a rack of four; each new blaster takes the oldest one's place.
const RACK := 4
func issue(ids: Array) -> void:
	var rack: Array=data.get("rack",[])
	for id in ids:
		rack.erase(id)
		rack.push_front(id)
		if Cfg.WEAPONS.has(id) and not data.guns.has(id): data.guns.append(id)
	while rack.size()>RACK: rack.pop_back()
	data.rack=rack
	if ids.is_empty(): return
	equip(ids[0])
	g.hud.announce(camp.weapon_name(ids[0]),"New in your rack" if ids.size()==1 else "and "+", ".join(ids.slice(1).map(func(x): return camp.weapon_name(x))),2.4)
	g.audio.pickup("weapon")

func gear(id: String) -> void:
	data.gear=id
	actor.gadgets=[id,""]
	actor.gadget_ready_at=g.time
	g.hud.announce(str(Cfg.GADGETS[id].name).to_upper(),"%s takes it out, %s uses it"%[GInput.action_name("gadget"),GInput.action_name("fire")],2.8)

func perk(id: String) -> void:
	data.ability=id
	var owned: Array=data.get("abilities",[])
	if not owned.has(id): owned.append(id)
	data.abilities=owned
	actor.abilities=[id]

func guns() -> Array:
	if episode>=10:
		var rack: Array=data.get("rack",[]).filter(func(x): return Cfg.WEAPONS.has(x) or Cfg.MELEE.has(x))
		return rack if not rack.is_empty() else ["plasti9"]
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
	if episode>=10:
		actor.max_health=camp.toughness()
		actor.health=actor.max_health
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
	acts.clear()
	director.stop()
	camp.reset()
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
	brood.structures=episode in [2,3,6,7] or episode>=8
	allies.clear()
	camp_people.clear()
	menu={}
	kids.clear()
	lamps.clear()
	region=-2
	fade_t=0.0
	paid_kills=0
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
			world.person("gearboxGus",Vector3(-10,0,-3))
			world.stall(J.SHOP+Vector3(0,0,1.2),"ARMORY","#3c8174")
			world.skiff(J.valley(J.FERRY))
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
		8:
			world.person("mechaMax",Vector3(-6,0,8))
			world.person("boltBuddy",Vector3(-4,0,-10.4))
			world.person("sergeantSnap",Vector3(-2.4,0,9.2))
			world.person("princessPanic",Vector3(2.2,0,10.6))
			world.person("duchessDazzle",Vector3(3.6,0,9.6))
		9:
			world.person("gearboxGus",Vector3(0,0,-10.4))
			world.person("nitroNina",Vector3(-11,0,6.4))
			world.person("turboTim",Vector3(-11,0,8.6))
			world.person("sergeantSnap",Vector3(-2.4,0,9.4))
			world.person("princessPanic",Vector3(2.2,0,9.4))
			world.person("duchessDazzle",Vector3(4.0,0,9.0))
			for p in [Vector3(-8,0,-10),Vector3(8,0,-10),Vector3(-8,0,12),Vector3(8,0,12),Vector3(-14,0,0),Vector3(12,0,0)]:
				world.lamp(p+Vector3.UP*3.4,"#ffb36b",12,1.7)
		6:
			world.person("gearboxGus",Vector3(-9,0,0))
			for k in range(beat,route.size()):
				if route[k][0]=="repair": g.destruction.collapse(route[k][4],0)
	if episode>=10:
		if site_mark>=0: g.destruction.trim(site_mark)
		site_mark=g.destruction.pieces.size()
		Jn.EndSites.game=g
		Ends.dress(self)
	if journey_chapter():
		Jn.build(world,episode)
		if episode>=10:
			g.destruction.build_from(site_mark)
			camp.survey()
		make_townsfolk()
	var entry := J.start_at(episode)
	if beat>0:
		entry=route[beat-1][2]+Vector3(0,0,2 if episode!=5 else -2)
		var prev: Array=route[beat-1]
		if prev.size()>4 and prev[4] is Dictionary and prev[4].has("to") and (prev[0]=="return" or int(prev[4].get("site",-1))>=0):
			entry=prev[4].to
	if episode==2 and beat==3: entry=Vector3(-5.3,0.15,-20.5)
	if episode==2 and beat in [4,14]: entry=J.LIBRARY+Vector3(0,0,2.5)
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
	var own: Dictionary=step[4] if step.size()>4 and step[4] is Dictionary else {}
	var before: Array=own.get("before",[]) if extra_on() or episode>=10 else S.BEFORE.get("%d:%d"%[episode,beat],[])
	if episode>0 and beat==0 and not extra_on() and not intro_seen:
		intro_seen=true
		before=(Ends.INTRO if episode>=10 else S.INTRO).get(episode,[])+before
	if journey_chapter() and step.size()>4 and step[4] is Dictionary and step[4].get("arrive",false):
		var site: String=Jn.SITES[episode][maxi(0,Jn.which_at(step[2].x,step[2].z))]
		var mate := companion()
		if not mate.is_empty(): before=Jn.ARRIVE.get(site,Jn.Sites.ARRIVE.get(site,Ends.ARRIVE.get(site,{}))).get(mate.key,[])+before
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
		world.ship.visible=beat>=15
		for node in world.hull: node.visible=beat>=16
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
			if not journey_chapter(): brood.clear()
			brood.spawn_mix(kinds,step[2],float(step[4].get("ring",9.0)) if step[4] is Dictionary else 9.0)
	if kind=="camp": make_camp(step)
	if kind=="patrol":
		patrol_from=actor.pos
		patrol_i=0
		patrol_line=0
	if kind=="jobs" and data.jobs.size()>=4: advance()
	if journey_chapter(): journey_prepare(step)
	acts.prepare(step)
	camp.prepare(step)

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
	goal.text=["Over the edge","The crossing","The lights come back","Lanterns over the hills","The last reel","Lights on"][id]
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
	elif scene==4:
		reel()
	elif scene==5:
		star_night()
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
		4:
			var node: Node3D=sky[1]
			node.position.x=lerpf(5.6,-1.5,clampf(elapsed/8.0,0,1))
			node.position.y=0.4+sin(elapsed*1.3)*0.08
			sky[0].material_override.albedo_color=Color(0.5,0.6,0.85)*(0.9+0.1*sin(elapsed*23))*(1.0 if elapsed<8.0 else maxf(0.0,1.0-(elapsed-8.0)))
			node.visible=elapsed<8.6
			cam.global_position=REEL+Vector3(sin(elapsed*0.4)*0.5,5.8,12.6-elapsed*0.42)
			cam.look_at(REEL+Vector3(0,4.4,0))
			text="Flicker|That’s live. Whatever that is, it’s walking there right now." if elapsed<4 else ("Dazzle|It stopped at our lamp post. It’s… putting it out." if elapsed<8 else "Snap|Get your coats.")
		5:
			sky[0].rotation.y=sin(elapsed*0.6)*0.35
			var up := clampf(elapsed/2.5,0,1)
			sky[0].scale=Vector3.ONE*lerpf(0.05,1.0,up)
			sky[1].light_energy=7.0*up
			for i in range(2,sky.size()):
				var lamp: Node3D=sky[i]
				lamp.visible=elapsed>2.0+i*0.06
				lamp.position+=Vector3(sin(elapsed*0.7+i)*0.15,0.5+(i%5)*0.12,0)*dt*(1.0 if lamp.visible else 0.0)
			cam.global_position=Vector3(sin(elapsed*0.22)*4.0,2.3+elapsed*0.16,15.5+elapsed*0.25)
			cam.look_at(Vector3(0,lerpf(2.2,7.5,clampf((elapsed-1.0)/6.0,0,1)),-4))
			text="Dazzle|There. Brookhollow just answered. And the market. Look!" if elapsed<4.5 else ("Nina|So this is what it looks like from down here." if elapsed<8.5 else ("Panic|The fountain looks good in the middle." if elapsed<12 else ("Dazzle|Say that again. Louder." if elapsed<14 else "Snap|Leave the gate open. Somebody might still be on the road.")))
	say(text)
	if elapsed>=[22.0,8.0,11.0,12.0,10.0,17.5][scene] or g.input.act_pressed("jump"): finish()

## The reel at the end of chapter 8: a screen in front of the temple, and something tall crossing it.
const REEL := Vector3(0,0,-9.5)
func reel() -> void:
	sky.clear()
	for id in ["princessPanic","duchessDazzle","sergeantSnap","boltBuddy","mechaMax"]:
		if world.cast.has(id): world.cast[id].hide()
	var x := -3.6
	for id in ["sergeantSnap","duchessDazzle","princessPanic","boltBuddy"]:
		var rig: ToyRig=world.person(id,REEL+Vector3(x,0,5.2))
		rig.set_meta("face_at",REEL+Vector3(x*0.4,0,0))
		rig.set_meta("face_until",g.time+99.0)
		x+=2.4
	world.block(REEL+Vector3(0,4.4,-0.25),Vector3(12.6,7.2,0.2),world.coal)
	var quad := QuadMesh.new()
	quad.size=Vector2(12,6.7)
	var screen := MeshInstance3D.new()
	screen.mesh=quad
	screen.material_override=Jn.Sites.picture()
	world.add_child(screen)
	screen.position=REEL+Vector3(0,4.4,0)
	sky.append(screen)
	var tall: Node3D=Acts.boss_model(world)
	tall.scale=Vector3(1,1,0.12)
	tall.position=REEL+Vector3(5.6,0.4,0.3)
	sky.append(tall)
	world.lamp(REEL+Vector3(0,4,4),"#9db8ff",13,1.6)

## The last scene: everyone in the plaza, the glass star over the fountain, lanterns answering.
func star_night() -> void:
	sky.clear()
	for id in world.cast: if is_instance_valid(world.cast[id]): world.cast[id].hide()
	var ids := ["turboTim","nitroNina","sergeantSnap","princessPanic","duchessDazzle","player","dinaMite","gearboxGus","sparky"]
	for i in ids.size():
		var a := lerpf(-1.05,1.05,i/float(ids.size()-1))
		var rig: ToyRig=world.person(ids[i],Vector3(sin(a)*8.5,0,3.5+cos(a)*3.6))
		rig.set_meta("face_at",Vector3(sin(a)*3,0,20))
		rig.set_meta("face_until",g.time+99.0)
	var star: Node3D=world.group(Vector3(0,9.5,-3))
	StoryProps.put(star,"snow","Star",Vector3.ZERO,0.0,Vector3.ONE*1.35)
	sky.append(star)
	sky.append(world.lamp(star.position,"#ffe2a0",38,0.0))
	for i in 44:
		var a := i*2.39996
		var d := 9.0+sqrt(float(i))*3.6
		sky.append(world.mesh(Geo.cylinder(0.2,0.15,0.36,8),world.ember,Vector3(cos(a)*d,3.0+(i%7)*1.1,sin(a)*d-8)))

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
				if episode==2 and not (data.flags.has("ink") and data.flags.has("seal")): return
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
	if episode>=10: Jn.EndSites.animate(world,dt)
	if g.audio.music: g.audio.music.set_story(mood(dt))
	if fade_t>0:
		fade_t=maxf(0.0,fade_t-dt)
		fader.color.a=clampf(fade_t/1.0,0.0,1.0)
	if scene>=0:
		film(dt)
		return
	region_tick()
	if brood.kills>paid_kills:
		data.credits=int(data.credits)+3*(brood.kills-paid_kills)
		paid_kills=brood.kills
	if talking():
		talk_tick(dt)
		return
	g.hud.top_row.hide()
	g.hud.mini.hide()
	caption_time-=dt
	if caption_time<=0: speaker.get_parent().get_parent().hide()
	if not actor.alive and camp.caught(dt): return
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
			elif episode==8: cut(4)
			elif episode==9: cut(5)
			else: finish()
		return
	var use: bool=g.input.act_pressed("inspect")
	var cycle: bool=g.input.act_pressed("weapon2") or (g.input.act_pressed("ability1") and actor.abilities.is_empty())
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
	if journey_chapter():
		heading.text+="    /    %d BRASS"%data.credits
	if episode==2 and active_job>=0:
		work_job(dt,use,cycle)
		return
	if journey_chapter() and journey_tick(dt,use): return
	if acts.tick(dt,use,step): return
	if camp.tick(dt,use,step): return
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
	if kind=="scroll": prompt=GInput.action_name("inspect")+"  Bind the Scroll"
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
	if episode>=10:
		var step := current()
		return step[4].get("after",[]) if step.size()>4 and step[4] is Dictionary else []
	return S.TALKS.get("%d:%d" % [episode,beat],[])

## Ground height (terrain only) for the chapter's map.
func ground_y(x: float, z: float) -> float:
	if journey_chapter() and Jn.which_at(x,z)>=0: return Jn.site_height(episode,x,z)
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
		hot = hot or kind in ["battle","duo","warden"] or not brood.units.is_empty() or active_job==3 or (kind=="storm" and storm_phase>0) or (kind=="lamps" and lamps.any(func(l): return l.on))
	if acts.hot() or camp.hot(): hot=true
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
	return convo_t>0 or not convo.is_empty() or not menu.is_empty() or director.on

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
	if rig==null and menu.get("kind","")=="chat" and who==menu.who.name: rig=menu.who.rig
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
	shot_from=near-d*1.5+d.cross(Vector3.UP)*0.95+Vector3.UP*0.2
	shot_to=far+Vector3.DOWN*0.08

func talk_tick(dt: float) -> void:
	if director.on:
		director.tick(dt)
		return
	if not menu.is_empty() and convo.is_empty() and convo_t<=0:
		menu_tick()
		talk_camera(dt)
		return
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
			if not menu.is_empty():
				convo_t=0.0
				if is_instance_valid(menu.get("who",{}).get("rig")): frame(menu.who.rig)
				show_menu()
				break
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
	if journey_chapter() and Jn.which_at(step[2].x,step[2].z)>=0 and not step[0] in ["return","op"]:
		var mate := companion()
		if not mate.is_empty() and not ids.has(mate.char): ids.append(mate.char)
	var kept: Array=allies.filter(func(al): return al.get("kid",false))
	allies.clear()
	for id in ids:
		var rig = world.cast.get(id)
		if not is_instance_valid(rig):
			rig=world.person(id,actor.pos+Vector3(randf_range(-2,2),0,2.5))
		rig.show()
		allies.append({"rig":rig,"cd":randf_range(0.4,1.2),"follow":true})
	allies.append_array(kept)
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
		if not camping and not al.get("kid",false): shoot(al,dt)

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

# ------------------------------------------------------------------ journeys (chapters 2-4)
## Downtime in town: the townsfolk are out (walk up and talk), the armory sells blasters and abilities for
## brass, and you choose who comes with you. The road out of town (a signpost) starts the next journey.
var hub_people := []
var menu := {}
var menu_box: VBoxContainer
var fader: ColorRect
var fade_t := 0.0
var region := -2
var paid_kills := 0
var vent_i := 0
var vent_t := 0.0
var dig_t := 0.0
var beep_t := 0.0
var last_signal := 0.0
var kids := []
var reply_t := -1.0
var storm_t := 0.0
var storm_phase := 0
var bridge: Node3D
var bridge_t := -1.0
var lamps := []
var lamp_t := 0.0
const FOG_KEYS := ["fog_sky_affect","fog_enabled","fog_density","fog_light_color","fog_depth_begin","fog_depth_end"]

func journey_chapter() -> bool:
	return Jn.CHAPTERS.has(episode)

## Put the chapter's townsfolk in the world (hidden until downtime).
func make_townsfolk() -> void:
	hub_people.clear()
	if not journey_chapter(): return
	for spec in Jn.people(episode):
		var key: String=spec[0]
		var char_id: String=spec[1]
		var rig: ToyRig=world.cast.get(char_id)
		var main: bool=(S.SPEAKERS.values().has(char_id) and spec[4]) or is_instance_valid(rig)
		if not is_instance_valid(rig):
			if main or key=="bolt":
				rig=world.person(char_id,spec[3])
			else:
				rig=ToyRig.new(Chars.CHARACTERS[char_id])
				world.add_child(rig)
				world.animators.append(rig)
				rig.hide()
		var mark: Node3D=world.marker(rig.position+Vector3.UP*2.05)
		mark.hide()
		hub_people.append({"key":key,"char":char_id,"name":spec[2],"home":spec[3],"recruit":spec[4],"rig":rig,"mark":mark,"main":main or key=="bolt","heard":0})
	if episode!=2:
		world.stall(Jn.armory(episode)+Vector3(0,0,1.2),"ARMORY" if episode==3 else "SUPPLY","#3c8174")

func person_by_key(key: String) -> Dictionary:
	for h in hub_people:
		if h.key==key: return h
	return {}

func companion() -> Dictionary:
	var h := person_by_key(str(data.get("companion","")))
	if h.is_empty() or not h.recruit:
		for p in hub_people:
			if p.recruit: return p
	return h

func hub_open(step: Array) -> void:
	var p: Dictionary=step[4]
	var stage := int(p.get("stage",1))
	for h in hub_people:
		var spot: Vector3=clear_spot(h.home if not (h.key=="bolt") else h.rig.position)
		if h.key!="bolt": h.rig.position=spot
		h.rig.show()
		h.rig.set_meta("pace",0.0)
		h.mark.visible=int(h.heard)<stage
	if str(p.get("sign",""))!="":
		objective_nodes.append(Jn.signpost(world,step[2]+Vector3(1.4,0,0),p.sign))
	point.position=step[2]
	allies.clear()

func hub_close() -> void:
	for h in hub_people:
		h.mark.hide()
		if not h.main: h.rig.hide()

func hub_tick(dt: float, use: bool) -> void:
	var step := current()
	var p: Dictionary=step[4]
	var stage := int(p.get("stage",1))
	actor.health=minf(actor.max_health,actor.health+dt*30)
	var near := {}
	var best := 2.6
	var unheard := 0
	for h in hub_people:
		if not is_instance_valid(h.rig) or not h.rig.visible: continue
		h.mark.position=h.rig.position+Vector3.UP*2.05
		if int(h.heard)<stage: unheard+=1
		var d: float=actor.pos.distance_to(h.rig.position)
		if d<best:
			best=d
			near=h
	var shop: Vector3=Jn.armory(episode)
	var at_shop := Vector2(actor.pos.x-shop.x,actor.pos.z-shop.z).length()<2.2 and absf(actor.pos.y-shop.y)<2.0
	var leave: Vector3=step[2]
	var leave_d := Vector2(actor.pos.x-leave.x,actor.pos.z-leave.z).length()
	var at_leave := leave_d<2.6 and absf(actor.pos.y-leave.y)<2.5
	var key := GInput.action_name("inspect")
	var going: String=p.get("leave","Set out on the next journey")
	point.position=leave
	goal.text=step[1]
	if use:
		if not near.is_empty() and (not at_leave or best<leave_d):
			open_chat(near)
			return
		if at_shop:
			open_shop()
			return
		if at_leave:
			leave_hub()
			return
	if not near.is_empty():
		hint.text="%s  Talk to %s" % [key,near.name]
	elif at_shop:
		hint.text="%s  Armory    /    %d brass" % [key,int(data.credits)]
	elif at_leave:
		var mate := companion()
		hint.text="%s  %s%s" % [key,going,("    /    with "+mate.name) if int(p.get("site",-1))>=0 and not mate.is_empty() else ""]
	else:
		hint.text=("%d with news    /    " % unheard if unheard>0 else "")+"Armory at the stall    /    "+going+"  "+bearing(leave-actor.pos)

func leave_hub() -> void:
	var p: Dictionary=current()[4]
	hub_close()
	if int(p.get("site",-1))>=0:
		var mate := companion()
		if not mate.is_empty(): data.companion=mate.key
		travel_to(p.to,str(p.get("travel","")))
	advance()

## Teleport somewhere else on the map (an excursion site or back to town) behind a fade from black.
func travel_to(p: Vector3, text: String) -> void:
	brood.clear()
	actor.teleport(p+Vector3.UP*0.4)
	actor.yaw=0.0 if Jn.which_at(p.x,p.z)>=0 else actor.yaw
	actor.pitch=0
	fade_t=1.6
	if text!="": say(text,4.5)
	var mate := companion()
	if not mate.is_empty() and is_instance_valid(mate.rig):
		mate.rig.position=Vector3(p.x+1.4,brood.floor_y(p+Vector3(1.4,0,2.2)),p.z+2.2)
	region_tick()

## Fog follows where you are: each excursion site has its own air; town keeps the chapter's.
func region_tick() -> void:
	if not journey_chapter(): return
	var r := Jn.which_at(actor.pos.x,actor.pos.z)
	if r==region: return
	region=r
	var env: Environment=g.r.env.environment
	if fog.is_empty():
		for k in FOG_KEYS: fog[k]=env.get(k)
		var base: Dictionary=g.weather._base if g.weather else {}
		if base.has("fog"): fog.fog_light_color=base.fog
	# past the end of the fog there is nothing to see, but it was all still being drawn (the other site, the town)
	g.r.camera.far=400.0 if r<0 else float(Jn.FOG[Jn.SITES[episode][r]][1])+8.0
	if r<0:
		if episode==4:
			env.fog_enabled=true
			env.fog_density=1.0
			env.fog_depth_begin=12
			env.fog_depth_end=89
			fog_colour(Color("#efcda2"))
		else:
			for k in fog: env.set(k,fog[k])
			fog_colour(fog.fog_light_color)
		return
	var f: Array=Jn.FOG[Jn.SITES[episode][r]]
	env.fog_sky_affect=1.0 if episode>=10 or Jn.SITES[episode][r]=="sill" else 0.0  # the far end fades into the snow
	env.fog_enabled=true
	env.fog_density=1.0
	env.fog_depth_begin=f[0]
	env.fog_depth_end=f[1]
	fog_colour(Color(f[2]))

## Pull the fog in or out at a site (a gust of snow) without touching its colour.
func region_fog(begin: float, end: float) -> void:
	g.r.env.environment.fog_depth_begin=begin
	g.r.env.environment.fog_depth_end=end

## The weather redraws the fog colour every frame from its own base, so change that too.
func fog_colour(c: Color) -> void:
	g.r.env.environment.fog_light_color=c
	if g.weather and g.weather._base.has("fog"): g.weather._base.fog=c

# ------------------------------------------------------------------ talking to people
func stage_talk(with: ToyRig) -> void:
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
	stand_in.rotation.y=actor.yaw+PI
	partner=with
	if partner:
		space_out(partner)
		stand_in.set_meta("face_at",partner.position)
		stand_in.set_meta("face_until",g.time+9999.0)
		partner.set_meta("face_at",stand_in.position)
		partner.set_meta("face_until",g.time+9999.0)
	else:
		stand_in.remove_meta("face_until")

func open_chat(h: Dictionary) -> void:
	var items := ["What’s new?","Tell me about yourself"]
	var step := current()
	# the last downtime ends with whoever stands at the way out: tell them you're ready
	if step[0]=="hub" and int(step[4].get("site",-1))<0 and h.rig.position.distance_to(step[2])<2.8:
		items.push_front(str(step[4].get("leave","I’m ready")))
	if h.recruit and str(data.get("companion",""))!=h.key and int(current()[4].get("site",-1))>=0:
		items.append("Come with me on the next journey")
	items.append("Goodbye")
	menu={"kind":"chat","who":h,"items":items,"sel":0}
	stage_talk(h.rig)
	frame(h.rig)
	say(h.name+"|"+["Hello again.","You look like you’ve been somewhere.","Need something?","Mind the leeches."][int(h.heard)%4],99)
	show_menu()

func open_shop() -> void:
	var items := []
	var ids := []
	for id in guns():
		if id!="knife": ids.append(["gun",id])
	for id in Jn.GUNS:
		if Cfg.WEAPONS.has(id) and not data.guns.has(id): ids.append(["gun",id])
	for id in Jn.ABILITIES:
		if Cfg.ABILITIES.has(id): ids.append(["ability",id])
	if episode>=10:
		# the endgame stall: everything you own for the rack, every ability and every gadget
		ids.clear()
		for id in Cfg.WEAPON_ORDER: if data.guns.has(id) and not guns().has(id): ids.append(["gun",id])
		for id in Cfg.WEAPON_ORDER: if not data.guns.has(id): ids.append(["gun",id])
		for id in Cfg.MELEE: if not guns().has(id): ids.append(["gun",id])
		for id in Cfg.ABILITIES: ids.append(["ability",id])
		for id in Cfg.GADGETS: if not Cfg.GADGETS[id].get("ability",false): ids.append(["gear",id])
	for entry in ids: items.append(shop_label(entry))
	items.append("Done")
	menu={"kind":"shop","items":items,"ids":ids,"sel":0}
	stage_talk(null)
	frame(null)
	say("Armory|%d brass. Blasters change your gun, abilities go on %s." % [int(data.credits),GInput.action_name("ability1")],99)
	show_menu()

func price(id: String) -> int:
	return Jn.GUNS.get(id,Jn.ABILITIES.get(id,85 if Cfg.WEAPONS.has(id) else 60))

func shop_label(entry: Array) -> String:
	if entry[0]=="gear":
		var worn: String=str(data.get("gear",""))
		return str(Cfg.GADGETS[entry[1]].name)+("    (carried)" if worn==entry[1] else "    (free: carry it)")
	if entry[0]=="gun" and Cfg.MELEE.has(entry[1]):
		return str(Cfg.MELEE[entry[1]].name)+("    (in hand)" if gun==entry[1] else "    (free: carry it)")
	if entry[0]=="gun":
		var id: String=entry[1]
		var name: String=Cfg.WEAPONS[id].name
		if id==gun: return name+"    (in hand)"
		if data.guns.has(id): return name+"    (owned: equip)"
		return "%s    %d brass" % [name,price(id)]
	var aid: String=entry[1]
	var aname: String=Cfg.ABILITIES[aid].name
	var owned: Array=data.get("abilities",[])
	if str(data.get("ability",""))==aid: return aname+"    (equipped)"
	if owned.has(aid): return aname+"    (owned: equip)"
	return "%s    %d brass" % [aname,price(aid)]

func show_menu() -> void:
	if not is_instance_valid(menu_box): return
	for c in menu_box.get_children(): c.queue_free()
	var items: Array=menu.get("items",[])
	var top := clampi(int(menu.sel)-5,0,maxi(0,items.size()-11))
	for i in range(top,mini(items.size(),top+11)):
		var on: bool=i==int(menu.sel)
		menu_box.add_child(UI.label(("▶  " if on else "     ")+items[i],UI.BOLD,19,UI.SUN if on else Color("#e6e3f0")))
	menu_box.add_child(UI.label("%s / %s  Choose     %s  Select     %s  Leave" % [GInput.action_name("weapon1"),GInput.action_name("weapon2"),GInput.action_name("inspect"),GInput.action_name("jump")],UI.BOLD,14,Color("#91efe3")))
	menu_box.get_parent().show()

func hide_menu() -> void:
	if is_instance_valid(menu_box): menu_box.get_parent().hide()

func menu_tick() -> void:
	var items: Array=menu.items
	if g.input.act_pressed("jump"):
		close_menu()
		return
	if g.input.act_pressed("weapon2") or g.input.act_pressed("ability1"):
		menu.sel=(int(menu.sel)+1)%items.size()
		g.audio.ui_hover()
		show_menu()
	elif g.input.act_pressed("weapon1"):
		menu.sel=(int(menu.sel)+items.size()-1)%items.size()
		g.audio.ui_hover()
		show_menu()
	elif g.input.act_pressed("inspect") or g.input.act_pressed("fire"):
		g.audio.ui_click()
		choose(int(menu.sel))

func choose(i: int) -> void:
	var label: String=menu.items[i]
	if menu.kind=="chat":
		var h: Dictionary=menu.who
		var stage := int(current()[4].get("stage",1)) if current()[0]=="hub" else 1
		var c := Jn.chat(episode,h.key,stage)
		var lines: Array=[]
		match label:
			"What’s new?":
				lines=c.news if int(h.heard)<stage else [c.news.back()] if not c.news.is_empty() else []
				h.heard=maxi(int(h.heard),stage)
				h.mark.hide()
			"Tell me about yourself": lines=c.about
			"Come with me on the next journey":
				data.companion=h.key
				persist()
				lines=c.come if not c.come.is_empty() else [h.name+"|Right behind you."]
				menu.items.erase(label)
				menu.sel=0
			_ when current()[0]=="hub" and label==str(current()[4].get("leave","I’m ready")):
				close_menu()
				leave_hub()
				return
			_:
				close_menu()
				return
		if lines.is_empty(): lines=[h.name+"|…"]
		hide_menu()
		convo=lines.duplicate()
		convo_t=0.0
		line()
		return
	# armory
	if i>=menu.ids.size():
		close_menu()
		return
	var entry: Array=menu.ids[i]
	if entry[0]=="gear":
		data.gear=entry[1]
		equip(gun)
		say("Armory|%s. %s takes it out, %s uses it." % [Cfg.GADGETS[entry[1]].name,GInput.action_name("gadget"),GInput.action_name("fire")],99)
	elif entry[0]=="gun":
		var id: String=entry[1]
		if not data.guns.has(id) and Cfg.WEAPONS.has(id):
			var cost: int=price(id)
			if int(data.credits)<cost:
				say("Armory|Not enough brass. %d more." % (cost-int(data.credits)),99)
				return
			data.credits=int(data.credits)-cost
			data.guns.append(id)
			say("Armory|%s is yours." % Cfg.WEAPONS[id].name,99)
		if episode>=10: issue([id])
		equip(id)
	else:
		var aid: String=entry[1]
		var owned: Array=data.get("abilities",[])
		if not owned.has(aid):
			var cost: int=price(aid)
			if int(data.credits)<cost:
				say("Armory|Not enough brass. %d more." % (cost-int(data.credits)),99)
				return
			data.credits=int(data.credits)-cost
			owned.append(aid)
			data.abilities=owned
		data.ability=aid
		actor.abilities=[aid]
		say("Armory|%s ready on %s." % [Cfg.ABILITIES[aid].name,GInput.action_name("ability1")],99)
	persist()
	for k in menu.ids.size(): menu.items[k]=shop_label(menu.ids[k])
	show_menu()

func close_menu() -> void:
	menu={}
	hide_menu()
	if is_instance_valid(partner): partner.remove_meta("face_until")
	end_talk()

## The camera while a menu is up or between its lines.
func talk_camera(dt: float) -> void:
	shot_t+=dt
	var cam: Camera3D=g.r.camera
	var drift: Vector3=(shot_to-shot_from).normalized()*minf(shot_t,8.0)*0.05
	if shot_from.distance_to(shot_to)>0.2:
		cam.global_position=shot_from+drift
		cam.look_at(shot_to)
	cam.fov=52

# ------------------------------------------------------------------ objectives on the journeys
func journey_prepare(step: Array) -> void:
	var p: Dictionary=step[4] if step.size()>4 and step[4] is Dictionary else {}
	match step[0]:
		"hub": hub_open(step)
		"siphon":
			vent_i=0
			vent_t=0.0
			for v in p.vents:
				var pool: Node3D=world.group(v)
				world.mesh(Geo.cylinder(0.7,0.9,0.2,14),Mats.glow("#9dff3a",1.8),Vector3.UP*0.08,pool)
				world.mesh(Geo.torus(0.95,0.05,5,24),world.beacon,Vector3.UP*0.25,pool).rotation.x=PI/2
				objective_nodes.append(pool)
			brood.spawn_mix(p.waves[0],step[2],10.0)
		"detect":
			vent_i=0
			dig_t=0.0
			beep_t=0.0
			last_signal=0.0
			point.hide()
		"whistle":
			for k in kids: if is_instance_valid(k.rig): k.rig.queue_free()
			kids.clear()
			for i in p.spots.size():
				var rig := ToyRig.new(Chars.CHARACTERS["boltBuddy"])
				world.add_child(rig)
				world.animators.append(rig)
				rig.scale=Vector3.ONE*0.6
				rig.position=clear_spot(p.spots[i],0.3)
				kids.append({"rig":rig,"found":false})
			reply_t=-1.0
			point.hide()
		"storm":
			storm_t=float(p.get("every",10.0))
			storm_phase=0
			for s in Jn.SHELTERS:
				var ring: MeshInstance3D=world.mesh(Geo.torus(1.3,0.06,5,24),world.beacon,Jn.at(episode,0,s.x,s.y,0.15))
				ring.rotation.x=PI/2
				objective_nodes.append(ring)
		"anchors":
			bridge=Jn.drawbridge(world,episode,1)
			objective_nodes.append(bridge)
			bridge_t=-1.0
			for a in p.anchors: brood.place("anchor",a)
		"lamps":
			for l in lamps: if is_instance_valid(l.post): l.post.queue_free()
			lamps.clear()
			lamp_t=float(p.get("time",36.0))
			for i in p.lamps.size():
				var at: Vector3=clear_spot(p.lamps[i],0.3)
				var post: Node3D=world.group(at)
				world.block(Vector3(0,1.2,0),Vector3(0.12,2.4,0.12),world.steel,post)
				var bulb: MeshInstance3D=world.mesh(Geo.sphere(0.28,10,7),Mats.glow("#ffd27a",3.0),Vector3(0,2.55,0),post)
				var light: OmniLight3D=world.lamp(Vector3(0,2.5,0),"#ffd27a",7,1.6,post)
				var pod: Node3D=world.group(at+Vector3(0,34+i*3,0))
				world.mesh(Geo.sphere(0.9,12,8),Mats.metal("#2c2740",0.35),Vector3.ZERO,pod)
				world.mesh(Geo.sphere(0.3,8,6),Mats.glow("#ff2642",2.4),Vector3(0,-0.7,0),pod)
				lamps.append({"post":post,"bulb":bulb,"light":light,"pod":pod,"at":at,"on":true,"landed":false,"top":34.0+i*3})
				objective_nodes.append(post)
				objective_nodes.append(pod)

## Returns true when it handled the beat this frame.
func journey_tick(dt: float, use: bool) -> bool:
	var step := current()
	var p: Dictionary=step[4] if step.size()>4 and step[4] is Dictionary else {}
	var key := GInput.action_name("inspect")
	match step[0]:
		"hub":
			hub_tick(dt,use)
		"return":
			point.position=step[2]
			var d: Vector3=step[2]-actor.pos
			hint.text=bearing(d)+"    /    "+("%s  Head home" % key if d.length()<3.2 else "The road home")
			if use and d.length()<3.2:
				data.credits=int(data.credits)+int(p.get("brass",0))
				if p.has("flag"): data.flags[p.flag]=true
				travel_to(p.to,str(p.get("travel","")))
				if p.has("kids"):
					for i in kids.size():
						if is_instance_valid(kids[i].rig): kids[i].rig.position=p.kids+Vector3(i*0.9,0,0)
				allies=allies.filter(func(al): return not al.get("kid",false))
				advance()
				persist()
		"siphon":
			brood.update(dt,actor)
			if vent_i>=p.vents.size():
				if fight_hint(step): return true
				advance()
				return true
			var v: Vector3=p.vents[vent_i]
			point.position=v
			var close := Vector2(actor.pos.x-v.x,actor.pos.z-v.z).length()<2.0
			if close and g.input.act("inspect"):
				vent_t+=dt
				beep_t-=dt
				if beep_t<=0:
					beep_t=0.4
					g.audio.ui_hover()
			else:
				vent_t=maxf(0.0,vent_t-dt*0.5)
			goal.text="%s    /    jar %d of %d" % [step[1],vent_i+1,p.vents.size()]
			var bar := "▮".repeat(int(vent_t/3.0*8))+"▯".repeat(8-int(vent_t/3.0*8))
			hint.text=("Hold %s  Draw ink   %s" % [key,bar]) if close else ("%d aliens    /    " % brood.units.size() if not brood.units.is_empty() else "")+bearing(v-actor.pos)
			if vent_t>=3.0:
				vent_t=0.0
				objective_nodes[vent_i].get_child(0).hide()
				vent_i+=1
				g.audio.pickup("ammo")
				say("You|%s" % ["One jar. The ink is warm.","Two. Something in the shell is stirring.","Three! That’s all of it."][mini(vent_i-1,2)],3)
				if vent_i<p.waves.size(): brood.spawn_mix(p.waves[vent_i],v,9.0)
		"detect":
			brood.update(dt,actor)
			if vent_i>=p.spots.size():
				if fight_hint(step): return true
				advance()
				return true
			var spot: Vector3=p.spots[vent_i]
			var dist := Vector2(actor.pos.x-spot.x,actor.pos.z-spot.z).length()
			var sig := clampf(1.0-dist/34.0,0.0,1.0)
			beep_t-=dt
			if beep_t<=0:
				beep_t=lerpf(1.3,0.1,sig*sig)
				g.audio.ui_hover()
			var trend := "warmer" if sig>last_signal+0.002 else ("colder" if sig<last_signal-0.002 else "steady")
			last_signal=lerpf(last_signal,sig,minf(1.0,dt*3))
			var bars_on := int(round(sig*10))
			goal.text="%s    /    %d of %d" % [step[1],vent_i,p.spots.size()]
			if dist<2.2:
				if g.input.act("inspect"): dig_t+=dt
				else: dig_t=maxf(0.0,dig_t-dt)
				hint.text="Hold %s  Dig   %s" % [key,"▮".repeat(int(dig_t/1.6*8))+"▯".repeat(8-int(dig_t/1.6*8))]
				point.show()
				point.position=spot
			else:
				dig_t=0.0
				point.hide()
				hint.text="Detector  %s%s    /    %s%s" % ["▮".repeat(bars_on),"▯".repeat(10-bars_on),trend,("    /    %d aliens" % brood.units.size()) if not brood.units.is_empty() else ""]
			if dig_t>=1.6:
				dig_t=0.0
				var mound: MeshInstance3D=world.mesh(Geo.sphere(0.7,10,6),Real.mat("coast_sand_01",{"tint":"#9b8360"}),spot)
				mound.scale=Vector3(1,0.4,1)
				objective_nodes.append(mound)
				say(p.finds[vent_i],4.5)
				brood.spawn_mix(p.waves[vent_i],spot,10.0)
				vent_i+=1
				last_signal=0.0
				g.audio.pickup("ammo")
		"whistle":
			brood.update(dt,actor)
			var left := 0
			for k in kids:
				if k.found: continue
				left+=1
				if actor.pos.distance_to(k.rig.position)<2.6:
					k.found=true
					left-=1
					allies.append({"rig":k.rig,"cd":0.0,"follow":true,"kid":true})
					say(["Child|You found me! I was being SO quiet.","Child|Is it supper? It smells like dust.","Child|I knew you’d come. I told the spider you’d come."][mini(kids.filter(func(x): return x.found).size()-1,2)],3.5)
					brood.spawn_mix(p.waves[mini(kids.filter(func(x): return x.found).size()-1,p.waves.size()-1)],actor.pos,9.0)
			if reply_t>=0:
				reply_t-=dt
				if reply_t<0: kid_reply()
			if use and reply_t<0:
				g.audio.pickup("weapon")
				reply_t=0.6
				say("You|*whistles the supper tune*",1.5)
			goal.text="%s    /    %d of %d" % [step[1],kids.size()-left,kids.size()]
			if left==0:
				if fight_hint(step): return true
				advance()
				return true
			hint.text="%s  Whistle    /    Listen for the answer%s" % [key,("    /    %d aliens" % brood.units.size()) if not brood.units.is_empty() else ""]
		"storm":
			storm_tick(dt,step,p)
		"anchors":
			brood.update(dt,actor)
			if bridge_t>=0:
				bridge_t+=dt
				bridge.rotation.x=lerpf(-PI/2,0.0,smoothstep(0.0,1.0,bridge_t/1.5))
				if bridge_t>=1.5:
					var cs := CollisionShape3D.new()
					var box := BoxShape3D.new()
					box.size=Vector3(3.2,0.3,5.6)
					cs.shape=box
					world.colliders.add_child(cs)
					cs.global_transform=bridge.global_transform*Transform3D(Basis(),Vector3(0,0.1,2.8))
					bridge_t=-2.0
					advance()
				return true
			if bridge_t<-1.0: return true
			var anchors: Array=brood.units.filter(func(u): return u.kind=="anchor")
			if anchors.is_empty():
				bridge_t=0.0
				g.audio.collapse_land(bridge.global_position)
				g.player.add_trauma(0.3)
				return true
			point.position=anchors[0].root.position
			hint.text="Shoot the chain anchors    /    %d left    /    %s" % [anchors.size(),bearing(anchors[0].root.position-actor.pos)]
		"lamps":
			lamps_tick(dt,use,step)
		_:
			return false
	return true

## While aliens are left: point at the nearest and say how many. False when they're all down.
func fight_hint(step: Array) -> bool:
	if brood.units.is_empty(): return false
	var near: Vector3=brood.units[0].root.position
	for u in brood.units:
		if actor.pos.distance_to(u.root.position)<actor.pos.distance_to(near): near=u.root.position
	point.show()
	point.position=near+Vector3.UP*1.5
	goal.text=step[1]
	hint.text="%d aliens left    /    %s" % [brood.units.size(),bearing(near-actor.pos)]
	return true

## The nearest child still hiding answers your whistle: a chime from where they are and a caption saying
## roughly where that is.
func kid_reply() -> void:
	var best := {}
	for k in kids:
		if not k.found and (best.is_empty() or actor.pos.distance_to(k.rig.position)<actor.pos.distance_to(best.rig.position)): best=k
	if best.is_empty(): return
	var d: Vector3=best.rig.position-actor.pos
	g.audio.pickup("shield",best.rig.position+Vector3.UP,false)
	var angle := wrapf(atan2(-d.x,-d.z)-actor.yaw,-PI,PI)
	var side := "ahead of you" if absf(angle)<0.5 else ("behind you" if absf(angle)>2.6 else ("to your left" if angle>0 else "to your right"))
	var far := "far off" if d.length()>18 else ("not far" if d.length()>8 else "very close")
	say("Child|*a little whistle answers, %s, %s*" % [far,side],3.5)

## The glass storm: calm, a warning, then a few seconds of flying glass that hurts anyone not under a rock.
func storm_tick(dt: float, step: Array, p: Dictionary) -> void:
	var env: Environment=g.r.env.environment
	storm_t-=dt
	var sheltered := false
	for s in Jn.SHELTERS:
		var at: Vector3=Jn.at(episode,0,s.x,s.y)
		if Vector2(actor.pos.x-at.x,actor.pos.z-at.z).length()<2.2: sheltered=true
	var end: Vector3=step[2]
	point.position=end
	goal.text=step[1]
	match storm_phase:
		0:
			hint.text="Calm    /    %.0f s    /    %s" % [maxf(0,storm_t),bearing(end-actor.pos)]
			if Vector2(actor.pos.x-end.x,actor.pos.z-end.z).length()<3.0:
				env.fog_depth_end=Jn.FOG["glass"][1]
				advance()
				return
			if storm_t<=0:
				storm_phase=1
				storm_t=3.0
				say("Radio|Storm coming! Get under a rock!",2.5)
				g.audio.countdown(false)
		1:
			hint.text="STORM IN %.0f    /    Get under a rock" % ceilf(storm_t)
			env.fog_depth_end=lerpf(10.0,Jn.FOG["glass"][1],storm_t/3.0)
			if storm_t<=0:
				storm_phase=2
				storm_t=5.0
		2:
			env.fog_depth_end=10.0
			g.player.add_trauma(0.06)
			hint.text="GLASS STORM    /    %s" % ("Sheltered" if sheltered else "You’re being cut! Find a rock!")
			if not sheltered:
				g.combat.apply_damage(actor,null,14.0*dt,false,actor.pos,"block",Vector3.UP)
			if storm_t<=0:
				storm_phase=0
				storm_t=float(p.get("every",10.0))
				env.fog_depth_end=Jn.FOG["glass"][1]

## Landing lights: each lamp has a pod coming down on it. Put the lamp out and its pod loses its way; a pod
## that reaches a lit lamp lands and lets out its troops.
func lamps_tick(dt: float, use: bool, step: Array) -> void:
	lamp_t-=dt
	brood.update(dt,actor)
	var lit := 0
	var near := {}
	for l in lamps:
		var pod: Node3D=l.pod
		if l.on and not l.landed:
			lit+=1
			pod.position.y=maxf(l.at.y+2.8,l.at.y+2.8+float(l.top)*maxf(0.0,lamp_t)/float(step[4].get("time",36.0)))
			if lamp_t<=0:
				l.landed=true
				l.on=false
				pod.hide()
				brood.spawn_mix(["trooper","stalker"],l.at,4.0)
				say("Dina-Mite|One’s down by a lamp! Troops coming out!",2.5)
		elif not l.on and is_instance_valid(pod) and pod.visible and not l.landed:
			pod.position+=Vector3(dt*6,dt*9,0)
			if pod.position.y>l.at.y+60: pod.hide()
		if l.on and Vector2(actor.pos.x-l.at.x,actor.pos.z-l.at.z).length()<2.2: near=l
	if use and not near.is_empty():
		near.on=false
		near.bulb.material_override=world.coal
		near.light.hide()
		g.audio.pickup("ammo")
		return
	if lit==0:
		if fight_hint(step): return
		advance()
		return
	var target: Vector3=Vector3.ZERO
	var best := INF
	for l in lamps:
		if l.on and actor.pos.distance_to(l.at)<best:
			best=actor.pos.distance_to(l.at)
			target=l.at
	point.position=target
	goal.text="%s    /    %d lit    /    pods land in %.0f s" % [step[1],lit,maxf(0,lamp_t)]
	hint.text=("%s  Put it out" % GInput.action_name("inspect")) if not near.is_empty() else bearing(target-actor.pos)
