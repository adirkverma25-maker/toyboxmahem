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
	g.set_process(false)
	g.begin_story(index,0)
	var s = g.story
	s.travel=false
	if index>=2:
		s.data.guns=["plasti9","foamFury"]
		s.equip("plasti9")
	if index==6: s.data.flags={"stone":true,"scroll":true}
	await g.get_tree().physics_frame
	await g.get_tree().physics_frame
	for i in 18:
		g._game_tick(0.033,0.033,false)
		s.tick(0.033)
	print("[story] spawn ",s.actor.pos," hp ",s.actor.health," ground ",s.actor.grounded," enemies ",s.enemies.size())
	if index==1: check(s.actor.melee_def().id=="knife" and not s.actor.weapon(),"knife only")
	if index in [1,4,5]: check(s.actor.pos.y>-3,"terrain")
	if shots!="": await capture(g,shots,"start_"+str(index))
	if index==0:
		check(s.actor.cls=="medium" and s.actor.max_health==160 and s.actor.weapon().cfg.id=="atm","opener kit")
		s.actor.kills=2
		s.tick(30)
		check(s.scene==-1 and s.elapsed==0,"miss quota")
		s.actor.alive=false
		s.tick(0.05)
		check(s.actor.alive and s.actor.kills==0,"death restart")
		for i in 3: kill(g,s.enemies[i])
		s.tick(29.9)
		check(s.scene==-1 and s.actor.kills==3,"early quota")
		s.tick(0.2)
		check(s.scene==0,"rescue")
	for i in 130:
		if s.ending: break
		if s.scene>=0:
			for j in 88:
				g._world_tick(0.25,false)
				s.tick(0.25)
				if shots!="" and ((index==0 and j in [16,25,59,81]) or (index!=0 and j==15)):
					await capture(g,shots,"film_%d_%d"%[index,j])
				if s.ending: break
			break
		if s.waiting>0:
			s.tick(6)
			continue
		var step: Array=s.current()
		print("[story] ",index,".",s.beat," ",step[0])
		s.tick(0.01)
		if shots!="" and ((index==2 and s.beat==3) or (index==4 and s.beat==1) or (index==6 and s.beat==3)):
			if index==2:
				s.actor.teleport(s.J.LIBRARY+Vector3(0,0,11))
				s.actor.yaw=0
				s.actor.pitch=-0.03
			for n in 8: g._game_tick(0.03,0.03,false)
			await capture(g,shots,"event_%d"%index)
		if index==2 and s.beat==3:
			# Walk from the cottage lane up the stairs with the live kinematic capsule.
			s.actor.teleport(Vector3(-5.3,0.15,-20.5))
			for n in 90:
				if s.actor.pos.z<=step[2].z: break
				s.actor.pos+=s.actor.cc_move(Vector3(0,-0.04,-0.15))
			print("[story] library arrival ",s.actor.pos)
			check(s.actor.pos.distance_to(step[2])<1.4,"library walk")
		match step[0]:
			"battle","duo":
				if step[0]=="duo":
					s.tick(1.4)
					check(s.strike.visible,"Nina telegraph")
					s.tick(2.7)
					check(s.charge.visible,"Tim telegraph")
				for enemy in s.enemies: kill(g,enemy)
			"swarm":
				for u in s.brood.units.duplicate():
					if not s.brood.units.has(u): continue
					s.actor.teleport(u.root.position)
					g.combat.melee(s.actor,Cfg.MELEE.knife)
			"warden":
				var unit = s.brood.units.front()
				s.brood.hurt(unit,2000)
				check(unit.hp==1500,"armor")
				s.actor.teleport(s.W.dune(-10,0))
				for j in 35: s.tick(0.1)
				check(s.brood.open,"vulnerability")
				var origin: Vector3=s.actor.eye_pos()
				var ray: Vector3=(unit.root.position+Vector3.UP*2.3-origin).normalized()
				g.combat.fire(s.actor,s.actor.weapon(),origin,ray,origin,0.0)
				check(unit.hp<1500,"live shot damages exposed shell")
				s.brood.hurt(unit,2000)
			"rescue":
				s.actor.teleport(step[2])
				press(s,"inspect")
				for j in 55:
					s.actor.teleport(s.actor.pos.move_toward(s.SHELTER,0.5))
					s.tick(0.1)
					if s.waiting>0: break
			_:
				if step[0]=="repair":
					s.repair_choice=s.PIECES.keys().find(step[4])
				s.actor.teleport(s.point.position)
				press(s,"inspect")
				if step[0]=="jobs":
					match s.active_job:
						0:
							press(s,"inspect")
							check(s.sequence==0,"missed pulse")
							for k in 3:
								s.tick(0.98)
								press(s,"inspect")
						1:
							for k in 28:
								s.actor.teleport(s.actor.pos.move_toward(Vector3(18.8,0,8.4),0.42))
								s.tick(0.1)
						2:
							for k in [1,2,1]:
								for l in k: press(s,"weapon2")
								press(s,"inspect")
						3:
							for u in s.brood.units.duplicate(): s.brood.hurt(u,100)
							s.tick(0.01)
				if step[0]=="jobs" and s.data.jobs.size()==3:
					s.actor.teleport(s.J.SHOP)
					press(s,"inspect")
					check(s.data.guns.has("atm") and s.data.credits==60,"purchase")
		s.tick(0.01)
	check(s.ending,"finished")
	if index==2: check(s.data.flags.has("scroll") and s.data.flags.has("build") and s.data.credits==50,"crafted")
	print("[story] failures=",failures)
	g.get_tree().quit(failures)

var failures := 0
func check(ok: bool,what: String) -> void:
	if not ok:
		failures+=1
		print("FAIL ",what)

func capture(g,shots,id) -> void:
	await g.get_tree().process_frame
	await RenderingServer.frame_post_draw
	g._shot(shots+"/fallen_"+id+".png")

func press(s,action: String) -> void:
	give_input(s,action,true)
	s.tick(0.01)
	give_input(s,action,false)

func give_input(s,action: String,down: bool) -> void:
	var key=Binds.kb[action][0]
	if down: s.g.input._pressed[key]=true
	else: s.g.input._pressed.erase(key)

func kill(g,target: Actor) -> void:
	target.spawn_protect_until=0
	g.combat.apply_damage(target,g.player.actor,3000,false,target.pos,"atm",Vector3.FORWARD)
