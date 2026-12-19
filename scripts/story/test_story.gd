extends RefCounted

func run(g, name: String, shots: String) -> void:
	if is_instance_valid(g.loading):
		g.loading.hide()
	var index := preload("res://scripts/story/runner.gd").index_of(name)
	if name in ["menu","lobby"]:
		if name == "menu":
			g.menus.story_menu()
		else:
			g.menus.main()
		for n in 4:
			await g.get_tree().process_frame
		if shots != "":
			g._shot(shots+"/story_"+name+".png")
		g.get_tree().quit()
		return
	g.begin_story(index,-1)
	var story = g.story
	g.pause()
	g.resume()
	if g.state != "playing" or not story.overlay.visible:
		g.get_tree().quit(1)
		return
	if shots != "" and "--boss-view" in OS.get_cmdline_user_args():
		story.finish_scene()
		for j in story.chapter.BEATS.size():
			if story.chapter.BEATS[j].has("boss"):
				story.beat = j
				story.load_beat()
				for frame in 6:
					await g.get_tree().process_frame
				g._shot(shots+"/boss_%d.png" % index)
				break
		g.quit_to_menu()
		g.get_tree().quit()
		return
	if shots != "" and "--gallery" in OS.get_cmdline_user_args():
		for scene in story.chapter.SCENES.size():
			if scene > 0:
				story.beat = story.chapter.BEATS.size()-1
				story.load_beat()
				story.cut(scene)
			story.elapsed = 1.65
			for frame in 4:
				await g.get_tree().process_frame
			g._shot(shots+"/scene_%d_%d.png" % [index,scene])
		g.quit_to_menu()
		g.get_tree().quit()
		return
	var seen := {}
	var restart_ok := true
	var owned: Dictionary = Progress.owned.duplicate()
	var start_kit := Loadout.gun()
	var coins := Progress.coins
	for n in 600:
		await g.get_tree().process_frame
		if not g.story:
			break
		if story.scene >= 0:
			if story.scene == 3:
				story.restart()
				restart_ok = story.scene == 3 and story.step == 2
			var key := "scene_%d_%d" % [index,story.scene]
			if not seen.has(key):
				seen[key] = true
				story.elapsed = 3.6 if story.scene == 0 else 1.7
				for t in 3:
					await g.get_tree().process_frame
				if shots != "":
					g._shot(shots+"/"+key+".png")
			story.finish_scene()
			continue
		if story.waiting > 0:
			story.waiting = 0.001
			continue
		var s: Array = story.current()
		var a: Actor = story.actor
		var p: Vector3 = story.stage.target.global_position
		var key := "%d_%d_%d" % [index,story.beat,story.step]
		if not seen.has(key):
			seen[key] = true
			print("[story] ",key," ",s[0]," ",s[1])
			if shots != "" and story.step == 0:
				for t in 4:
					await g.get_tree().process_frame
				g._shot(shots+"/beat_"+key+".png")
		var dir := a.eye_pos().direction_to(p)
		match s[0]:
			"cloak":
				Abilities.try_cloak(a,g.time,g.player.deps)
				a.teleport(p+Vector3(0,-0.9,0))
				story.tick(0.01)
			"choice":
				var right := "--right" in OS.get_cmdline_user_args()
				a.teleport(p+Vector3(3 if right else -3,-0.85,0))
				g.input._pressed[Binds.kb.inspect[0]] = true
				story.tick(0.01)
				g.input._pressed.erase(Binds.kb.inspect[0])
				print("[story] choice ",story.data.choices)
			"zip":
				if not a.zip:
					g.traversal.attach_from(a,story.step-1,a.pos,g.time)
				for t in 6:
					if a.zip:
						a.move(g.player.intent,0.04,g.time,g.move_events)
						story.tick(0.04)
			"escort":
				a.teleport(p-Vector3.UP)
				story.tick(0.4)
			"supply":
				a.teleport(p-Vector3.UP*0.9)
				story.tick(0.5)
			"rush","hide","vortex","rewind","grapple","winch","burst":
				if s[0] in ["rush","burst"]:
					a.teleport(p-Vector3.UP*0.9)
				if s[0] == "winch":
					var enemy: Actor = g.bots[0].actor
					enemy.spawn_protect_until = 0
					dir = a.eye_pos().direction_to(enemy.chest_pos())
					Abilities.try_winch(a,g.time,g.player.deps,dir)
				elif s[0] == "rewind":
					Abilities.try_rewind(a,g.time,g.player.deps)
				else:
					g.player._use_ability(s[0],g.time,g.player.deps)
				story.tick(0.01)
			"shot","charge":
				if story.boss and not story.boss.vulnerable:
					var before: int = story.hits
					g.combat.fire(a,a.weapon(),a.eye_pos(),dir,a.eye_pos(),0)
					if before != story.hits:
						print("[story] FAIL closed boss")
						g.get_tree().quit(1)
						return
					for t in 20:
						story.tick(0.2)
						if story.boss.vulnerable:
							break
				if story.hits == 0:
					g.combat.fire(a,a.weapon(),a.eye_pos(),-dir,a.eye_pos(),0)
					if story.hits or story.waiting > 0:
						print("[story] FAIL off-target shot")
						g.get_tree().quit(1)
						return
				g.combat.fire(a,a.weapon(),a.eye_pos(),dir,a.eye_pos(),0)
			"walk","dash","knock","melee":
				a.teleport(p+Vector3(0,-0.9,1.1))
				a.yaw = 0
				if s[0] == "dash":
					g.player._use_ability("dash",g.time,g.player.deps)
					a.move(g.player.intent,0.02,g.time,g.move_events)
					story.tick(0.01)
				elif s[0] == "knock":
					g.input._pressed[Binds.kb.inspect[0]] = true
					story.tick(0.01)
					g.input._pressed.erase(Binds.kb.inspect[0])
				elif s[0] == "melee":
					Abilities.try_melee(a,g.time,{"combat":g.combat,"audio":g.audio})
					story.tick(0.01)
			"rise":
				for d in g.combat._deployed:
					if d.kind == "pad" and not a.launched and a.pos.y < d.pos.y+1:
						a.teleport(d.pos)
			"shield":
				a.teleport(p+Vector3(0,-0.9,1))
				g.player._use_ability("shield",g.time,g.player.deps)
			"defend":
				for b in g.bots:
					b.actor.spawn_protect_until = 0
					g.combat.apply_damage(b.actor,a,999,false,b.actor.pos,"atm",Vector3.DOWN)
			_:
				a.teleport(p+Vector3(0,0,1))
				a.gadget_slot = a.gadgets.find(s[0])
				a.gadget_ready_at = 0
				Abilities.try_gadget(a,g.time,g.player.deps)
	var count := 2 + (1 if index == 6 else 0)
	for spec in story.chapter.BEATS:
		count += spec.steps.size()
	var ok: bool = restart_ok and seen.size() == count and story.ending and not g.story and Loadout.gun()==start_kit and coins==Progress.coins and Progress.owned==owned and story.data.cleared.has(index)
	print("[story] ",name," checks=",seen.size()," failures=",0 if ok else 1)
	if g.story:
		g.quit_to_menu()
	g.get_tree().quit(0 if ok else 1)
