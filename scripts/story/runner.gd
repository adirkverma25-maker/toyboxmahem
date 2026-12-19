extends RefCounted

const Save = preload("res://scripts/story/save.gd")
const Stage = preload("res://scripts/story/stage.gd")
const BOOK := [preload("res://scripts/story/prologue.gd"), preload("res://scripts/story/chapter_one.gd"),
	preload("res://scripts/story/chapter_two.gd"), preload("res://scripts/story/chapter_three.gd"),
	preload("res://scripts/story/chapter_four.gd"), preload("res://scripts/story/chapter_five.gd"),
	preload("res://scripts/story/finale.gd")]
const MAPS := ["bedroom","bedroom","rome","toycity","valley","bedroom","bedroom"]
const HOURS := [21.0,21.2,18.2,0.25,5.7,4.5,6.2]
const Scenery = preload("res://scripts/story/scenery.gd")
var scenery: Scenery
const Showdown = preload("res://scripts/story/showdown.gd")
var boss: Showdown
var mission_time := 0.0
var riding := false
var escort := 0.0
var prompt := ""

static func index_of(value: String) -> int:
	if value == "finale":
		return 6
	return clampi(value.to_int(),0,6)

static func label(index: int) -> String:
	return "Prologue" if index == 0 else ("Finale" if index == 6 else "Chapter %d" % index)

static var pending := []
var g
var episode: int
var chapter
var data: Dictionary
var beat: int
var step := 0
var hits := 0
var scene := -1
var elapsed := 0.0
var line := -1
var stage: Stage
var overlay := Control.new()
var heading: Label
var goal: Label
var caption: Label
var speaker: Label
var hint: Label
var caption_time := 0.0
var waiting := 0.0
var melee_at := 0.0
var award := 0
var ending := false
var testing := false
var actor: Actor

func start(game, index: int, checkpoint: int, test := false) -> void:
	g = game
	testing = test
	episode = index
	chapter = BOOK[index]
	data = Save.read()
	if is_instance_valid(g.loading):
		g.loading.hide()
	beat = clampi(checkpoint, 0, chapter.BEATS.size()-1)
	g.start_match("normal", "training", [{"key":"h:solo","name":"You","team":-1,"shelf":false}])
	actor = g.player.actor
	g.menus.training_mode = false
	g.match_.phase = "playing"
	g.hud.countdown(null)
	g.hud.announce_t = 0
	g.hud.announce_box.hide()
	g.weather.apply(chapter.WEATHER)
	g.combat.on_fire = fire
	g.combat.on_gadget = gadget
	g.combat.on_shield = shield
	g.ui_layer.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top := panel_at(0.0, 22)
	heading = UI.label("", UI.BOLD, 17, UI.SUN)
	goal = UI.label("", UI.DISPLAY, 30)
	hint = UI.label("", UI.BOLD, 17, UI.TEAL)
	for c in [heading, goal, hint]:
		top.add_child(c)
	var bottom := panel_at(1.0, -115)
	speaker = UI.label("", UI.BOLD, 18, UI.SUN)
	caption = UI.label("", UI.BOLD, 24)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for c in [speaker, caption]:
		bottom.add_child(c)
	load_beat()
	if checkpoint < 0:
		cut(0)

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

func close() -> void:
	g.combat.on_fire = Callable()
	g.combat.on_gadget = Callable()
	g.combat.on_shield = Callable()
	g.hud.top_row.show()
	g.hud.mini.show()
	overlay.queue_free()
	stage.queue_free()

func restart() -> void:
	if scene >= 0:
		var id := scene
		var previous_step := step
		load_beat()
		step = previous_step
		cut(id)
	else:
		load_beat()

func load_beat() -> void:
	if stage:
		stage.get_parent().remove_child(stage)
		stage.queue_free()
	g.combat.clear()
	g.arena_events.reset()
	for b in g.bots:
		b.actor.despawn()
		b.actor.alive = false
		b.actor.model.hide()
		b.actor.respawn_at = -1
	var spec: Dictionary = chapter.BEATS[beat]
	stage = Stage.new()
	g.r.world.add_child(stage)
	stage.position = spec.at
	stage.build(episode,beat,spec.get("wall",false))
	if episode >= 2:
		scenery = Scenery.new()
		scenery.build(stage,episode,spec)
		stage.cast.boltBuddy.visible = episode >= 4
	boss = Showdown.new(stage,spec.boss) if spec.has("boss") else null
	stage.scrap.visible = not data.collectibles.has(episode)
	stage.cast.player.hide()
	stage.cast.princessPanic.position = Vector3(4,0,0) if not spec.get("wall",false) else Vector3(2.8,0,-7)
	stage.cast.boltBuddy.position = Vector3(-4,0,0)
	var k: Array = spec.kit
	actor.set_class(k[0])
	actor.spawn(stage.position+Vector3(0,0.2,7),0,g.time)
	actor.melee_held = Cfg.MELEE.has(k[1])
	actor.melee_id = k[1] if actor.melee_held else ""
	actor.weapons[0] = null
	actor.slot = 0
	if not actor.melee_held:
		actor.give_weapon(k[1],0)
	actor.abilities = [k[2]]
	actor.gadgets = [k[3],k[4]]
	actor.burst_readies = [0.0,0.0]
	for ab in ["grapple","winch","vortex","hide","rush","rewind","cloak","burst"]:
		actor.set(ab+"_ready_at",0.0)
	actor.dash_ready_at = 0
	actor.shield_ready_at = 0
	actor.melee_ready_at = 0
	melee_at = 0
	g.player.on_spawn()
	g.player.equip_current(true)
	g.hud.set_death("","")
	step = 0
	waiting = 0
	# Replaying an earlier chapter must not overwrite a later checkpoint.
	if int(data.chapter) <= episode:
		data.chapter = episode
		data.checkpoint = beat
	Save.write(data)
	objective()

func current() -> Array:
	return chapter.BEATS[beat].steps[step]

func objective() -> void:
	hits = 0
	mission_time = 0
	riding = false
	var s := current()
	stage.target.position = s[2]
	if episode == 0 and beat == 1 and step == 4:
		# The lift drops the party on the real north train shelf.
		actor.spawn(Vector3(-20,21.2,-33),-PI/2,g.time)
		g.player.on_spawn()
		stage.target.global_position = Vector3(-12,22,-33)
		stage.carton.global_position = Vector3(-12,21,-33)
	stage.target.show()
	heading.text = "%s    /    %02d    •    %s" % [chapter.TITLE.to_upper(), beat+1, "LOAN KIT   "+Cfg.CLASSES[actor.cls].name.to_upper()]
	goal.text = s[1]
	var action := "fire"
	var verb := "Aim at the gold ring"
	match s[0]:
		"walk", "rise", "defend":
			action = ""
			verb = "Reach the marker" if s[0] == "walk" else ("Step on your pad" if s[0] == "rise" else "Pop both wind-up toys")
		"melee":
			verb = "Move close and swing"
		"knock":
			action = "inspect"
			verb = "Move close and tap twice, then once more"
		"dash", "shield":
			action = "ability1"
			verb = "Use your ability near the ring"
		"shot":
			pass
		"charge":
			verb = "Hold until fully drawn, then release at the ring"
		"zip":
			action = "revive"
			verb = "Face the parcel and grab the cable"
			prepare_zip()
		"escort":
			action = ""
			escort = 0
			verb = "Move with Bolt to the chute"
		"choice":
			action = "inspect"
			verb = "Stand on either pad and confirm"
			scenery.options.show()
			stage.target.hide()
		"supply":
			action = ""
			verb = "Wait beneath the parachute"
		"cloak","grapple","winch","rush","vortex","hide","rewind","burst":
			action = "ability1"
			verb = {"cloak":"Cloak before the red stripe","grapple":"Aim for the wall above the ring","winch":"Aim at the collector","rush":"Rush through the ring","vortex":"Hold at the chair","hide":"Activate Iron Hide","rewind":"Return to your earlier position","burst":"Trigger both pulses by the ring"}[s[0]]
			if s[0] == "winch":
				g.combat.last_winch = null
				spawn_ushers(1)
			if s[0] == "burst":
				spawn_ushers(2)
		_:
			action = "gadget" if actor.gadgets[0] == s[0] else "gadget2"
			verb = "Equip near the ring, then use "+GInput.action_name("fire")
	hint.text = (GInput.action_name(action)+"    " if action != "" else "")+verb
	prompt = hint.text
	if s[0] == "defend" or (s[0] == "motionSensor" and chapter.BEATS[beat].get("wall",false)):
		spawn_ushers(2 if s[0] == "defend" else 1)
	if s[0] == "rise":
		for d in g.combat._deployed:
			if d.kind == "pad":
				stage.target.global_position = d.pos + Vector3.UP*1.6
	if s.size() > 5:
		var center := stage.position + Vector3(s[2].x,0.1,s[2].z)
		g.arena_events.start({"show":s[5],"x":center.x,"y":center.y,"z":center.z,"yaw":0,"seed":7})

func spawn_ushers(count: int) -> void:
	for i in count:
		if i >= g.bots.size():
			g._make_bot(["blockhead","turboTim"][i],false,g._world_dict(),false)
		var bot: Bot = g.bots[i]
		bot.passive = current()[0] == "winch"
		bot.set_class("light")
		bot.custom = {"cls":"light","gun":"plasti9"}
		bot.melee_pref = false
		bot.actor.model.show()
		g._respawn(bot.actor,true,{"pos":stage.position+Vector3(-2+i*4,0.3,-7),"yaw":PI})
		bot.actor.name = "Usher "+str(i+1)
	g._refresh_outlines()

func say(text: String) -> void:
	if text.begins_with("Radio|"):
		text = "Window voices|Left! Our left! The one with the pigeon!" if data.choices.get("channel","open") == "open" else "Bolt|Left at the pigeon. I can hear it complaining."
	speaker.text = text.get_slice("|",0).to_upper()
	caption.text = text.get_slice("|",1)
	caption_time = 3.6
	speaker.get_parent().get_parent().show()

func cut(id: int) -> void:
	scene = id
	if boss:
		boss.body.hide()
		boss.warning.hide()
	elapsed = 0
	line = -1
	stage.target.hide()
	stage.scrap.hide()
	stage.cast.player.show()
	stage.props.hide()
	stage.wheel.hide()
	stage.shoe.visible = episode == 0 and id == 0
	stage.cast.princessPanic.position = Vector3(1.6,0,0)
	stage.cast.boltBuddy.position = Vector3.ZERO
	stage.carton.position = Vector3.ZERO if id == 1 else Vector3(3,0,-3)
	if scenery:
		scenery.options.hide()
		scenery.gate.hide()
		stage.cast.boltBuddy.visible = episode >= 4 or (episode == 3 and id == 1)
		if episode == 6:
			scenery.bell.position = Vector3(0,0.65,0.62)
	if id > 0:
		g.combat.clear()
		g.arena_events.reset()
		for b in g.bots:
			b.actor.model.hide()
	if episode == 1 and id == 1:
		stage.fringe.hide()
		stage.block(Vector3(0,0.35,0.8),Vector3(0.36,0.7,0.18),stage.gold).rotation.z = 0.6
		stage.sign_at("TAKE TWO",Vector3(0,1.25,0),0.005)
	if scenery:
		scenery.scene(stage,episode,id)
	g.hud.show_hud(false)
	g.r.set_viewmodel_visible(false)
	heading.text = "HOLD FOR APPLAUSE    /    "+label(episode).to_upper()
	goal.text = chapter.SCENES[id][0]
	hint.text = GInput.action_name("jump")+"    Skip scene"
	camera(0.0)

func camera(dt: float) -> void:
	elapsed += dt
	var lines: Array = chapter.SCENES[scene]
	var i := int(elapsed/3.4)
	if i >= lines.size()-1:
		finish_scene()
		return
	if i != line:
		line = i
		say(lines[i+1])
		if episode == 0 and ((scene == 0 and i == 5) or (scene == 1 and i in [1,3])):
			g.audio.story_knock()
			speaker.text += "     ▪  ▪  ▬"
	var t := elapsed/(3.4*(lines.size()-1))
	if Settings.get_v("reducedMotion"):
		t = 0.5
	var cam: Camera3D = g.r.camera
	var angle := 1.0 if scene == 0 else -1.0
	cam.global_position = stage.position+Vector3(angle*(1.1-2.2*t),1.7+0.7*t,4.6-0.8*t)
	if scenery:
		scenery.perform(stage,episode,t*12)
		cam.global_position = stage.position+Vector3(angle*sin((t-0.5)*2.4)*1.6,1.55+0.75*t,5.25-t*0.7)
	cam.look_at(stage.position+Vector3(0,1,0))
	if episode == 1 and scene == 0:
		stage.carton.position = Vector3(0,5.0-5.0*smoothstep(0,4,elapsed),-3)
	if episode == 1 and scene == 1:
		stage.cast.princessPanic.arm_l.rotation.x = -1.4*smoothstep(0,3,elapsed)
	stage.cast.player.arm_r.rotation.x = -1.6+sin(elapsed*3)*0.15
	stage.cast.princessPanic.head.rotation.y = sin(elapsed)*0.35
	if episode == 0:
		if scene == 0:
			stage.shoe.rotation.z = -1.3*smoothstep(0.0,3.0,elapsed)
			stage.shoe.position.x = -0.7*smoothstep(0.0,3.0,elapsed)
			stage.cast.boltBuddy.rotation.z = PI*(1-smoothstep(0,3,elapsed))
			stage.cast.boltBuddy.position.y = 1.8*(1-smoothstep(0,3,elapsed))
		else:
			stage.carton.position.z = -6*t
			stage.cast.boltBuddy.position = stage.carton.position-Vector3.UP*0.55
			stage.cast.boltBuddy.visible = t < 0.65

func finish_scene() -> void:
	if ending:
		return
	if scenery and scenery.performance:
		scenery.performance.hide()
	if scene == 3:
		scene = -1
		stage.cast.player.hide()
		g.hud.show_hud(true)
		g.r.set_viewmodel_visible(true)
		caption_time = 0
		step += 1
		objective()
		return
	if scene > 0:
		ending = true
		if not data.cleared.has(episode):
			award = chapter.COINS
			data.cleared.append(episode)
			if not testing:
				Progress.grant(award)
		if int(data.chapter) <= episode:
			data.chapter = mini(episode+1,BOOK.size()-1)
			data.checkpoint = -1
		Save.write(data)
		if not testing:
			Achievements.unlock(["three_knocks","cheap_seats","take_two","express_service","counterweight","every_single_one","house_lights"][episode])
		return
	scene = -1
	if boss:
		boss.body.show()
	stage.cast.player.hide()
	stage.cast.princessPanic.position = Vector3(4,0,0)
	stage.cast.boltBuddy.position = Vector3(-4,0,0)
	stage.cast.boltBuddy.rotation.z = 0
	stage.props.show()
	stage.wheel.show()
	stage.shoe.hide()
	if scenery:
		scenery.gate.visible = current()[0] == "cloak"
		scenery.reel.position = Vector3(-5.55,2,-8)
		scenery.bell.position = Vector3(0,1,-8)
	stage.target.show()
	stage.scrap.visible = not data.collectibles.has(episode)
	g.hud.show_hud(true)
	g.r.set_viewmodel_visible(true)
	caption_time = 0
	objective()

func fire(a, ws, origin, dir, _m, _s) -> void:
	if a != actor or scene >= 0 or waiting > 0 or current()[0] not in ["shot","charge"] or ws.id != chapter.BEATS[beat].kit[1]:
		return
	if boss and not boss.vulnerable:
		return
	if current()[0] == "charge" and ws.last_charge < 0.9:
		say("Panic|Let the spring wind all the way.")
		return
	var delta: Vector3 = stage.target.global_position-origin
	if delta.dot(dir)>0 and delta.cross(dir).length()<0.9 and g.phys.los(origin,stage.target.global_position,true):
		advance()

func gadget(a, id, _o, _d) -> void:
	if id == "bounceBurst":
		id = "burst"
	if a == actor and scene < 0 and waiting <= 0 and current()[0] == id:
		if id == "portal":
			hits = 1 if g.combat.has_portal_mark(a) else 0
		if id == "remoteCharge":
			hits = 1 if _d == Vector3.ZERO else 0
		if actor.pos.distance_to(stage.target.global_position)<5:
			advance()
		else:
			if id == "shield":
				actor.shield_ready_at = g.time+1
			else:
				actor.gadget_ready_at = g.time+1
			say("Panic|Get closer to the gold ring.")

func shield(a, _yaw) -> void:
	gadget(a,"shield",null,null)

func advance() -> void:
	if waiting > 0 or scene >= 0:
		return
	hits += 1
	stage.wheel.rotation.z += TAU/8
	if stage.pads.size() and step in [0,1,3]:
		stage.pads[mini(step,2)].hide()
	if stage.bubbles.size() and step < 2:
		stage.bubbles[step].hide()
	if current()[0] == "airBlaster":
		stage.foam.hide()
	if current()[0] == "knock":
		g.audio.impact("wood",stage.target.global_position,1.6)
	elif hits >= current()[3]:
		g.audio.countdown(true)
	else:
		g.audio.ui_click()
	if hits < current()[3]:
		return
	if current()[0] == "remoteCharge":
		scenery.collapse = 0
		g.audio.collapse_land(stage.target.global_position)
	if current()[0] == "cloak":
		scenery.gate.hide()
	say(current()[4])
	stage.target.hide()
	if current()[0] == "melee":
		stage.fringe.hide()
	waiting = 1.4

func tick(dt: float) -> void:
	if scene >= 0:
		if g.input.act_pressed("jump"):
			finish_scene()
		else:
			camera(dt)
		return
	if scenery:
		scenery.update(dt)
	g.arena_events.update(dt,0,true)
	g.hud.top_row.hide()
	g.hud.mini.hide()
	caption_time -= dt
	speaker.get_parent().get_parent().visible = caption_time > 0
	var on_shelf := episode == 0 and beat == 1 and step == 4
	if on_shelf and actor.pos.y < 20:
		actor.teleport(Vector3(-20,21.2,-33))
	var on_cable: bool = current()[0] == "zip"
	if on_cable and actor.pos.y < 7.5 and actor.zip == null:
		prepare_zip()
	if not actor.alive or (not on_cable and actor.pos.y < stage.position.y-1):
		load_beat()
		say("Panic|Back on your feet. We’ve got this.")
		return
	if waiting > 0:
		waiting -= dt
		if waiting <= 0:
			if episode == 6 and beat == 3 and step == 2:
				cut(3)
			elif step+1 < chapter.BEATS[beat].steps.size():
				step += 1
				objective()
			elif beat+1 < chapter.BEATS.size():
				beat += 1
				load_beat()
			else:
				cut(2 if episode == 6 and data.choices.get("ending") == "train" else 1)
		return
	var diff := stage.target.global_position-actor.eye_pos()
	var distance := diff.length()
	stage.stamp.text = str(int(current()[3])-hits) if current()[3]>1 else "●"
	stage.target.rotation.y = atan2(-diff.x,-diff.z)
	if current()[0] in ["dash","shield","walk","rise","knock","melee"] or Cfg.GADGETS.has(current()[0]):
		var side := actor.forward().cross(diff.normalized()).y
		var cue := "   •   %d m" % ceili(distance)
		if actor.forward().dot(diff.normalized()) < 0.35 and distance > 2:
			cue = "   •   Turn "+("left" if side > 0 else "right")
		hint.text = hint.text.get_slice("   •   ",0)+cue
	stage.scrap.rotation.y += dt
	if stage.scrap.visible and actor.pos.distance_to(stage.scrap.global_position)<1.9:
		data.collectibles.append(episode)
		Save.write(data)
		stage.scrap.hide()
		say("Scrap found|"+chapter.SCRAP)
		caption_time = 7
	for b in g.bots:
		b.actor.respawn_at = -1
		if b.actor.alive and b.actor.pos.y < stage.position.y-1:
			b.actor.teleport(stage.position+Vector3(1,0.3,-7))
	if boss:
		boss.tick(dt,g,actor,current()[0])
		if current()[0] in ["shot","charge"]:
			hint.text = prompt if boss.vulnerable else "Leave the red lane   /   "+boss.readout.text
	mission_time += dt
	match current()[0]:
		"choice":
			choose()
		"zip":
			var cable := step-1
			if actor.zip == null and actor.pos.distance_to(g.traversal.zips[cable].a) > 5 and not riding:
				prepare_zip()
			if actor.zip != null and actor.zip.line == cable:
				riding = true
			if riding and distance < 4:
				actor.end_zip()
				advance()
			elif riding and actor.zip == null:
				prepare_zip()
		"escort":
			if distance < 3.3:
				escort = minf(1.0,escort+dt/8.0)
			var p := Vector3(3*sin(escort*TAU),0,5-12*escort)
			stage.carton.position = p
			stage.target.position = p+Vector3.UP*1.6
			if escort >= 1:
				advance()
		"cloak":
			if actor.pos.z < stage.position.z+0.45 and not actor.cloaked:
				actor.teleport(stage.position+Vector3(0,0.2,5))
				say("Director|Again! The camera caught you.")
			elif distance < 2 and actor.cloaked:
				advance()
		"grapple":
			if actor.grapple != null:
				advance()
		"winch":
			if g.combat.last_winch != null:
				advance()
			elif not g.bots[0].actor.alive:
				spawn_ushers(1)
		"rush":
			if actor.rush_t > 0 and distance < 3:
				advance()
		"vortex":
			if actor.vortex_until > g.time:
				advance()
		"hide":
			if actor.hide_until > g.time:
				advance()
		"rewind":
			if actor.rewind_ready_at > g.time:
				advance()
		"supply":
			if actor.buffs.power > g.time:
				advance()
			elif mission_time > 43:
				objective()
		"dash":
			if actor.dashing and distance < 3:
				advance()
		"melee":
			if actor.melee_ready_at > melee_at:
				melee_at = actor.melee_ready_at
				if distance <= actor.melee_def().range and actor.forward().dot(diff.normalized())>0.6:
					advance()
		"walk":
			if distance < 2:
				advance()
		"knock":
			if distance < 3 and g.input.act_pressed("inspect"):
				advance()
		"rise":
			if actor.pos.y > stage.position.y+4:
				advance()
		"defend":
			if hits < 2-g.bots.filter(func(b): return b.actor.alive).size():
				advance()

func prepare_zip() -> void:
	var cable: Dictionary = g.traversal.zips[step-1]
	riding = false
	actor.end_zip()
	actor.teleport(cable.a + Vector3.UP*0.1)
	actor.yaw = atan2(-cable.d.x,-cable.d.z)
	actor.pitch = 0
	stage.carton.global_position = cable.b+Vector3.UP*0.3
	stage.target.global_position = cable.b+Vector3.UP*1.4

func choose() -> void:
	var options: Array = chapter.BEATS[beat].choice
	var pos := actor.pos-stage.position
	var slot := 0 if pos.x < 0 else 1
	var near := absf(absf(pos.x)-3)<2 and absf(pos.z+3)<1.6
	hint.text = prompt if not near else GInput.action_name("inspect")+"    Confirm "+str(options[slot+1])
	if near and g.input.act_pressed("inspect"):
		data.choices[options[0]] = options[slot+3]
		Save.write(data)
		advance()
