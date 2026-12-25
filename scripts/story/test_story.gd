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
	if index==7: check(s.actor.pos.y>-0.5 and s.actor.grounded,"standing on Lantern Hills")
	if index>0 and index!=3: check(s.talking(),"chapter opens with a talk scene")  # 3 opens with the crossing
	# story toys turn to face you (a rig's front is +Z)
	for id in s.world.cast:
		var rig = s.world.cast[id]
		if id=="player" or not is_instance_valid(rig) or not rig.is_visible_in_tree() or rig.get_parent()!=s.world: continue
		var to: Vector3=s.actor.pos-rig.position
		to.y=0
		if to.length()<0.5 or to.length()>30: continue
		var front := Vector3(sin(rig.rotation.y),0,cos(rig.rotation.y))
		check(front.dot(to.normalized())>0.8,"%s faces you" % id)
		break
	if shots!="": await capture(g,shots,"start_"+str(index))
	if index==0:
		check(s.actor.cls=="medium" and s.actor.max_health==160 and s.actor.weapon().cfg.id=="atm","opener kit")
		s.actor.kills=2
		s.tick(30)
		check(s.scene==-1 and s.elapsed==0,"miss quota")
		s.actor.alive=false
		s.tick(0.05)
		check(s.actor.alive and s.actor.kills==0,"death restart")
		s.data.seconds=0.0 # Exclude the two deliberately failed attempts from the pace report.
		for i in 3: kill(g,s.enemies[i])
		s.tick(29.9)
		check(s.scene==-1 and s.actor.kills==3,"early quota")
		s.tick(0.2)
		check(s.scene==0,"rescue")
	var end = preload("res://scripts/story/test_endgame.gd").new(self,g,s,index,shots)
	for i in 400:
		if s.ending: break
		if not s.menu.is_empty():
			press(s,"jump")
			check(s.menu.is_empty(),"menu closes")
			continue
		if s.director.on:
			await end.film()
			continue
		if s.talking():
			talks+=1
			check(s.overlay.is_visible_in_tree(),"story overlay shows in talk scenes")
			s.tick(0.01)
			if s.convo_t>0: check(s.caption.is_visible_in_tree() and s.caption.text!="","talk caption shows")
			if shots!="" and talks in [2,4]:
				for n in 3: s.tick(0.03)
				await capture(g,shots,"talk_%d_%d"%[index,talks])
			s.tick(999.0)
			check(not s.talking() or s.director.on,"talk scene ends")
			continue
		if s.scene>=0:
			check(s.overlay.is_visible_in_tree(),"story overlay shows in films")
			for j in 88:
				g._world_tick(0.25,false)
				s.tick(0.25)
				if shots!="" and ((index==0 and j in [16,25,59,81]) or (index!=0 and j==15) or (index==7 and j==30) or (index==8 and j in [6,28]) or (index==9 and j in [8,30,54])):
					await capture(g,shots,"film_%d_%d"%[index,j])
				if s.ending: break
			break
		if s.field_wait>0:
			s.tick(s.field_wait+0.01)
			continue
		if s.field:
			var active = s.field
			if shots!="" and active.mode=="A" and active.stage==0:
				s.actor.teleport(active.site+Vector3(0,0,4))
				s.tick(0.02)
				for n in 12:
					var look: Vector3=active.units[0].node.position-s.actor.pos-Vector3.UP*1.5
					s.actor.yaw=atan2(-look.x,-look.z)
					s.actor.pitch=asin(look.normalized().y)
					g._game_tick(0.04,0.04,false)
					s.tick(0.04)
				await capture(g,shots,"raid")
			if active.mode=="T" and active.stage==1 and not tested_press_restart:
				tested_press_restart=true
				s.actor.teleport(active.site)
				s.tick(0.0)
				var old_press = active.atlas
				s.restart()
				check(old_press.is_queued_for_deletion(),"close old printing panel on restart")
				check(s.field and s.field.mode=="T" and s.field.stage==1,"resume at second plate")
				continue
			if shots!="" and active.mode=="T" and active.stage==0:
				s.actor.teleport(active.site)
				s.tick(0.02)
				await capture(g,shots,"atlas")
			if shots!="" and active.mode=="G" and not photographed_raid:
				photographed_raid=true
				s.actor.teleport(active.site+Vector3(0,0.2,6))
				s.actor.yaw=0
				s.actor.pitch=-0.12
				for n in 40:
					g._game_tick(0.05,0.05,false)
					s.tick(0.05)
				await capture(g,shots,"raid_pump")
			if shots!="" and active.stage==0 and not photographed:
				s.actor.teleport(active.site+Vector3(0,0,4.0))
				s.actor.yaw=0
				for n in 15:
					if not active.units.is_empty():
						var look: Vector3=active.units[0].node.position-s.actor.pos
						s.actor.yaw=atan2(-look.x,-look.z)
					g._game_tick(0.04,0.04,false)
					s.tick(0.04)
				await capture(g,shots,"mission_%d"%index)
				photographed=true
			play_stage(s,active)
			if s.field==active or failures>0: break
			continue
		if s.waiting>0:
			s.tick(s.waiting+0.001)
			continue
		var step: Array=s.current()
		print("[story] ",index,".",s.beat," ",step[0])
		check(s.overlay.is_visible_in_tree() and s.goal.is_visible_in_tree(),"objective header shows")
		s.tick(0.01)
		if shots!="" and ((index==2 and s.beat==3) or (index==4 and s.beat==1) or (index==6 and s.beat==3)):
			if index==2:
				s.actor.teleport(s.J.LIBRARY+Vector3(0,0,11))
				s.actor.yaw=0
				s.actor.pitch=-0.03
			if index==4:
				g.fx.clear()
				s.actor.teleport(s.W.dune(0,14))
				s.actor.yaw=0
				s.actor.pitch=0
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
			"hub":
				await play_hub(g,s,step,index,shots)
			"op":
				await end.play(step)
				if failures>5: break
			"return":
				s.actor.teleport(step[2]+Vector3.UP*0.3)
				press(s,"inspect")
				check(s.Jn.which_at(s.actor.pos.x,s.actor.pos.z)<0,"home from the excursion")
			"siphon":
				for v in step[4].vents:
					for u in s.brood.units.duplicate(): s.brood.hurt(u,99999)
					s.actor.teleport(v+Vector3.UP*0.3)
					hold(s,"inspect",3.4)
				check(s.vent_i==3,"three jars of ink")
				for k in 30:
					if s.current()!=step or s.waiting>0 or s.talking(): break
					for u in s.brood.units.duplicate(): s.brood.hurt(u,99999)
					s.tick(0.05)
				aliens+=1
			"detect":
				s.tick(0.6)
				check(s.hint.text.begins_with("Detector"),"detector reading")
				for spot in step[4].spots:
					for u in s.brood.units.duplicate(): s.brood.hurt(u,99999)
					s.actor.teleport(spot+Vector3.UP*0.3)
					hold(s,"inspect",1.9)
				check(s.vent_i==3,"three digs")
				for k in 30:
					if s.current()!=step or s.waiting>0 or s.talking(): break
					for u in s.brood.units.duplicate(): s.brood.hurt(u,99999)
					s.tick(0.05)
				aliens+=1
			"whistle":
				press(s,"inspect")
				s.tick(0.7)
				check(s.caption.text.contains("whistle answers"),"a child answers the whistle")
				for k in s.kids:
					for u in s.brood.units.duplicate(): s.brood.hurt(u,99999)
					s.actor.teleport(k.rig.position+Vector3(0,0.3,1.2))
					s.tick(0.05)
				check(s.kids.all(func(k): return k.found),"found the children")
				for k in 30:
					if s.current()!=step or s.waiting>0 or s.talking(): break
					for u in s.brood.units.duplicate(): s.brood.hurt(u,99999)
					s.tick(0.05)
			"storm":
				var open: Vector3=s.Jn.at(4,0,10,20,0.3)
				s.actor.teleport(open)
				for k in 80:
					if s.storm_phase==2: break
					s.tick(0.25)
				s.actor.spawn_protect_until=0
				var hp: float=s.actor.health
				s.tick(0.5)
				check(s.actor.health<hp,"glass storm cuts you in the open")
				var rock: Vector2=s.Jn.SHELTERS[0]
				s.actor.teleport(s.Jn.at(4,0,rock.x,rock.y,0.3))
				s.actor.health=s.actor.max_health
				s.tick(0.5)
				check(s.actor.health>=s.actor.max_health-0.01,"shelter keeps the glass off")
				for k in 60:
					if s.storm_phase==0: break
					s.tick(0.25)
				s.actor.teleport(step[2]+Vector3.UP*0.3)
				s.tick(0.05)
				check(s.waiting>0 or s.current()!=step or s.talking(),"crossed the flats")
			"anchors":
				check(s.bridge.rotation.x<-1.4,"drawbridge up")
				for u in s.brood.units.duplicate():
					if u.kind=="anchor": s.brood.hurt(u,99999)
				for k in 30: s.tick(0.1)
				check(absf(s.bridge.rotation.x)<0.05,"drawbridge down")
				s.actor.teleport(s.bridge.global_position+Vector3(0,0.6,2.2))
				for k in 12: g._game_tick(0.05,0.05,false)
				print("[story] on the drawbridge ",s.actor.pos," bridge ",s.bridge.global_position)
				check(s.actor.pos.y>s.bridge.global_position.y-0.3,"the drawbridge holds you over the moat")
			"lamps":
				for l in s.lamps:
					s.actor.teleport(l.at+Vector3(0,0.3,1.0))
					press(s,"inspect")
				check(s.lamps.all(func(l): return not l.on and not l.landed),"lamps out")
				for k in 30:
					if s.current()!=step or s.waiting>0 or s.talking(): break
					for u in s.brood.units.duplicate(): s.brood.hurt(u,99999)
					s.tick(0.05)
			"beams","mirrors","takes","lineup","candles","dolls","lamplighter":
				await play_act(g,s,step,index,shots)
			"battle","duo":
				if step[0]=="duo":
					s.tick(1.4)
					check(s.strike.visible,"Nina telegraph")
					s.tick(2.7)
					check(s.charge.visible,"Tim telegraph")
				for enemy in s.enemies: kill(g,enemy)
				s.tick(0.05)
				for u in s.brood.units.duplicate(): s.brood.hurt(u,99999)
			"swarm":
				var kinds := {}
				for u in s.brood.units: kinds[u.get("kind","hatchling")]=true
				print("[story] aliens ",kinds.keys())
				if shots!="" and not s.brood.units.is_empty() and s.brood.units[0].has("kind"):
					var c: Vector3=s.brood.units[0].root.position
					s.actor.teleport(c+Vector3(0,0.3,7))
					for n in 25:
						var look: Vector3=s.brood.units[0].root.position+Vector3.UP*1.2-s.actor.eye_pos()
						s.actor.yaw=atan2(-look.x,-look.z)
						s.actor.pitch=asin(clampf(look.normalized().y,-1,1))
						s.actor.health=s.actor.max_health
						g._game_tick(0.03,0.03,false)
						s.tick(0.03)
					await capture(g,shots,"aliens_%d_%d"%[index,s.beat])
				for k in 30:
					if s.brood.units.is_empty(): break
					for u in s.brood.units.duplicate():
						if k==0 and u.has("kind"):
							check(s.g.phys.capsule_fits(u.root.position+Vector3.UP*0.3,0.3,0.4),"alien spawned in the open")
						s.actor.teleport(u.root.position+Vector3(0,0.2,1.5))
						s.brood.hurt(u,99999)
					s.tick(0.05)
				aliens+=1
			"patrol":
				print("[story] patrol with ",step[4].get("with",[])," to ",step[2])
				for k in 400:
					if s.waiting>0 or s.talking() or s.current()!=step: break
					for u in s.brood.units.duplicate(): s.brood.hurt(u,99999)
					var p: Vector3=s.actor.pos.move_toward(step[2],2.5)
					p.y=s.ground_y(p.x,p.z)+0.3
					s.actor.teleport(p)
					s.tick(0.1)
				check(s.patrol_i>0,"patrol ambushed")
				patrols+=1
			"camp":
				camps+=1
				for c in s.camp_people:
					check(s.g.phys.capsule_fits(c.rig.position+Vector3.UP*0.3,0.3,0.45),"camp spot for %s is clear" % c.id)
				check(s.g.phys.capsule_fits(s.camp_fire+Vector3.UP*0.3,0.3,0.45),"campfire is clear")
				print("[story] camp fire ",s.camp_fire," (asked for ",step[2],")")
				if shots!="":
					var eye: Vector3=s.camp_fire+Vector3(0,0,5.5)
					eye.y=maxf(s.camp_fire.y,s.ground_y(eye.x,eye.z))+0.3
					s.actor.teleport(eye)
					s.actor.yaw=0
					s.actor.pitch=-0.15
					for n in 6:
						g._game_tick(0.03,0.03,false)
						s.tick(0.03)
					await capture(g,shots,"camp_%d_%d"%[index,s.beat])
				if not s.camp_people.is_empty():
					var friend = s.camp_people[0]
					s.actor.teleport(friend.rig.position+(s.camp_fire-friend.rig.position).normalized()*1.0+Vector3.UP*0.2)
					press(s,"inspect")
					check(s.talking() and friend.done,"camp chat")
					s.tick(999.0)
				s.actor.teleport(s.camp_fire+Vector3.UP*0.3)
				press(s,"inspect")
				check(s.waiting>0 or s.talking(),"rest at the fire")
			"warden":
				var unit = s.brood.units.front()
				s.brood.hurt(unit,2000)
				check(unit.hp==4500,"armor")
				s.actor.teleport(s.W.dune(-10,0))
				for j in 35: s.tick(0.1)
				check(s.brood.open,"vulnerability")
				var origin: Vector3=s.actor.eye_pos()
				var ray: Vector3=(unit.root.position+Vector3.UP*2.3-origin).normalized()
				g.combat.fire(s.actor,s.actor.weapon(),origin,ray,origin,0.0)
				check(unit.hp<4500,"live shot damages exposed shell")
				for armor in [1,2]:
					s.brood.hurt(unit,3000)
					check(s.brood.anchors.size()==3+armor,"armor pylons")
					s.tick(0.12)
					if shots!="" and armor==1:
						s.actor.teleport(s.W.dune(0,17))
						s.actor.yaw=0
						for n in 6: g._game_tick(0.03,0.03,false)
						await capture(g,shots,"shields")
					for anchor in s.brood.anchors.duplicate():
						var p: Vector3=anchor.base.position
						s.actor.teleport(p+Vector3(0,0,2))
						origin=s.actor.eye_pos()
						ray=(anchor.gem.global_position-origin).normalized()
						for shot in 8: s.brood.fire(s.actor,s.actor.weapon(),origin,ray,origin,0.0)
					check(s.brood.anchors.is_empty(),"broken anchors")
					s.actor.teleport(s.W.dune(-10,0))
					s.tick(0.01)
					s.actor.teleport(s.W.dune(8,0))
					for n in 31: s.tick(0.1)
					check(s.brood.open,"Warden reopened")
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
							s.actor.teleport(s.J.SHOP)
							press(s,"inspect")
							check(s.sequence==0,"coil out of reach")
							for k in 3:
								s.tick(0.01)
								s.actor.teleport(s.point.position)
								press(s,"inspect")
						1:
							for k in 300:
								if s.active_job!=1: break
								var at: Vector3=s.courier.position
								var away: Vector3=(at-Vector3(18.8,at.y,8.4)).normalized()
								s.actor.teleport(at+away*1.2)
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
					check(s.data.guns.has("atm") and s.data.credits==60+12*s.data.rank,"purchase")
		s.tick(0.01)
	check(s.ending,"finished")
	if index==2: check(s.data.flags.has("ink") and s.data.flags.has("seal") and s.data.flags.has("scroll") and s.data.flags.has("build"),"crafted")
	if index in [2,3,4,8,9,10,11,12]: check(hubs==3,"three downtimes")
	check(Actor.gravity_scale==1.0 and not g.weather.power_cut,"no act leaks out of its beat")
	if index>=10: end.report()
	print("[campaign-clock] ",index," ",s.data.seconds," ",s.data.to_scroll)
	print("[story] talks %d camps %d patrols %d alien fights %d" % [talks,camps,patrols,aliens])
	print("[story] failures=",failures)
	g.get_tree().quit(failures)

var tested_press_restart := false
var hubs := 0

## Downtime: talk to someone (and ask them along), buy at the armory, then take the road out.
func play_hub(g,s,step,index,shots) -> void:
	hubs+=1
	var going := int(step[4].get("site",-1))>=0
	for h in s.hub_people:
		check(s.g.phys.capsule_fits(h.rig.position+Vector3.UP*0.3,0.3,0.45),"%s stands in the open" % h.name)
		check(h.rig.visible,"%s is out" % h.name)
	var mate = null
	for h in s.hub_people:
		if h.recruit and h.key!=str(s.data.get("companion","")): mate=h
	var talker = mate if mate and going else s.hub_people[s.hub_people.size()-1]
	s.actor.teleport(talker.rig.position+Vector3(0,0.3,1.4))
	press(s,"inspect")
	check(s.menu.get("kind","")=="chat","talk to "+talker.name)
	if shots!="" and hubs==1:
		for n in 6: s.tick(0.03)
		await capture(g,shots,"chat_%d"%index)
	press(s,"inspect")  # What's new?
	check(s.talking() and not s.convo.is_empty() or s.caption.visible,"they answer")
	await_lines(s)
	check(not s.menu.is_empty(),"back to the questions")
	if mate and going:
		s.menu.sel=s.menu.items.find("Come with me on the next journey")
		press(s,"inspect")
		check(str(s.data.companion)==talker.key,"%s comes along" % talker.name)
		await_lines(s)
	if not s.menu.is_empty(): press(s,"jump")
	check(s.menu.is_empty() and not s.talking(),"chat over")
	# the armory: buy a blaster and an ability
	s.data.credits=int(s.data.credits)+400
	var shop: Vector3=s.Jn.armory(index)
	s.actor.teleport(Vector3(shop.x,s.ground_y(shop.x,shop.z)+0.3,shop.z+0.4))
	press(s,"inspect")
	check(s.menu.get("kind","")=="shop","armory opens")
	if s.menu.get("kind","")=="shop":
		if shots!="" and hubs==1:
			for n in 6: s.tick(0.03)
			await capture(g,shots,"armory_%d"%index)
		var want: String={2:"atm",3:"ranger",4:"repeater",8:"sizzler",9:"thunderspring",10:"clockwork",11:"sizzler",12:"harpoon",13:"tumbleweed"}[index]
		if index>=10 and s.guns().has(want): want=s.menu.ids[0][1]
		s.menu.sel=s.menu.ids.find(["gun",want])
		press(s,"inspect")
		check(s.data.guns.has(want) and s.gun==want,"bought "+want)
		var ab: String={2:"dash",3:"grapple",4:"rewind",8:"burst",9:"dash",10:"dash",11:"grapple",12:"rewind",13:"burst"}[index]
		s.menu.sel=s.menu.ids.find(["ability",ab])
		press(s,"inspect")
		check(s.actor.abilities==[ab],"ability "+ab)
		press(s,"jump")
		check(s.menu.is_empty(),"armory closed")
	s.equip("plasti9")
	if shots!="" and hubs==1:
		s.actor.teleport(step[2]+Vector3(0,0.3,6))
		s.actor.yaw=0
		s.actor.pitch=-0.05
		for n in 8:
			g._game_tick(0.03,0.03,false)
			s.tick(0.03)
		await capture(g,shots,"town_%d"%index)
	# the road out
	s.actor.teleport(step[2]+Vector3.UP*0.3)
	press(s,"inspect")
	if s.menu.get("kind","")=="chat":
		check(not going and s.menu.items[0]==str(step[4].get("leave","")),"ready line first")
		press(s,"inspect")
	if going:
		var site: String=s.Jn.SITES[index][int(step[4].site)]
		check(s.Jn.which_at(s.actor.pos.x,s.actor.pos.z)==int(step[4].site),"travelled to "+site)
		for n in 20: g._game_tick(0.03,0.03,false)
		print("[story] arrived at ",site," ",s.actor.pos," grounded ",s.actor.grounded)
		check(s.actor.grounded and absf(s.actor.pos.y-s.ground_y(s.actor.pos.x,s.actor.pos.z))<0.6,"standing at the "+site)
		if shots!="":
			s.actor.yaw=0
			s.actor.pitch=-0.05
			for n in 8: g._game_tick(0.03,0.03,false)
			await capture(g,shots,"site_"+site)
	else:
		check(s.waiting>0 or (s.talking() and s.menu.is_empty()) or s.current()!=step,"downtime over")

func pop_all(s) -> void:
	for u in s.brood.units.duplicate():
		if u.kind!="lamplighter" and u.kind!="wick": s.brood.hurt(u,99999)

func look_at(s,p: Vector3) -> void:
	var d: Vector3=p-s.actor.eye_pos()
	s.actor.yaw=atan2(-d.x,-d.z)
	s.actor.pitch=asin(clampf(d.normalized().y,-1,1))

func snap(g,s,shots,id: String,from: Vector3,at: Vector3) -> void:
	if shots=="": return
	s.actor.teleport(from)
	for n in 6:
		look_at(s,at)
		s.actor.health=s.actor.max_health
		g._game_tick(0.02,0.02,false)
	look_at(s,at)
	g._game_tick(0.01,0.01,false)
	await capture(g,shots,id)

## Flood the floor of an excursion site from where you arrive, one toy-width at a time: true if you can walk to p.
var walked := {}
func reaches(s,index,which: int,p: Vector3) -> bool:
	var key := "%d:%d"%[index,which]
	var o: Vector3=s.Jn.origin(which)
	if not walked.has(key):
		var seen := {}
		var first: Vector3=s.Jn.arrive(index,which)-o
		var todo := [Vector2i(roundi(first.x),roundi(first.z))]
		seen[todo[0]]=true
		while not todo.is_empty():
			var c: Vector2i=todo.pop_back()
			for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
				var n: Vector2i=c+d
				if seen.has(n) or absi(n.x)>31 or absi(n.y)>31: continue
				if not s.g.phys.capsule_fits(o+Vector3(n.x,s.Jn.local_height(s.Jn.SITES[index][which],n.x,n.y)+0.3,n.y),0.34,0.45): continue
				seen[n]=true
				todo.append(n)
		walked[key]=seen
	var q := p-o
	for x in range(-2,3):
		for z in range(-2,3):
			if walked[key].has(Vector2i(roundi(q.x)+x,roundi(q.z)+z)): return true
	return false

## Chapters 8 and 9: every job, its fail state and its way through.
func play_act(g,s,step,index,shots) -> void:
	var a = s.acts
	var Jn = s.Jn
	var over := func(): return s.waiting>0 or s.talking() or s.current()!=step
	match step[0]:
		"beams":
			for m in s.route[s.beat+1][4].mirrors+[step[2],s.route[s.beat+2][2]]: check(reaches(s,8,0,m),"walk the backlot to %s"%m)
			await snap(g,s,shots,"beams",Jn.at(8,0,0,27,0.3),Jn.at(8,0,0,8,2.5))
			s.tick(0.01)
			s.actor.teleport(a.lights[0].at+Vector3.UP*0.3)
			for k in 14:
				s.actor.teleport(a.lights[0].at+Vector3.UP*0.3)
				s.tick(0.1)
			check(not s.brood.units.is_empty(),"standing in a searchlight raises the alarm")
			pop_all(s)
			# there is a way through without being seen: wait for each light to swing off, then go
			var hid := 0
			for l in a.lights:
				if not s.g.phys.los(l.from,Jn.at(8,0,-5,20.8,1.2),true): hid+=1
			check(hid>0,"the painted flats hide you from a tower")
			s.actor.teleport(step[2]+Vector3.UP*0.3)
			s.tick(0.05)
			check(over.call(),"crossed the backlot")
		"mirrors":
			for m in a.mirrors: check(s.g.phys.capsule_fits(m.at+Vector3(1.4,0.3,0),0.3,0.4),"room to stand at a mirror")
			check(a.solved==0,"mirrors start wrong")
			for i in a.mirrors.size():
				var m = a.mirrors[i]
				var next: Vector3=a.mirrors[i+1].at if i+1<a.mirrors.size() else a.screen
				var way: Vector3=(next-m.at)
				way.y=0
				check(s.g.phys.ray_dist(m.at+Vector3.UP*1.5+way.normalized()*0.8,way.normalized(),way.length()-1.8,true)==INF,"beam %d has a clear path"%i)
				if i==2: await snap(g,s,shots,"mirrors",Jn.at(8,0,-2,1.5,0.3),Jn.at(8,0,0,-20,4))
				for k in 8:
					if m.turn==m.right: break
					s.actor.teleport(m.at+Vector3(1.2,0.3,0))
					press(s,"inspect")
				check(a.solved==i+1,"mirror %d passes the light on"%(i+1))
				check(not s.brood.units.is_empty(),"ushers answer mirror %d"%(i+1))
				pop_all(s)
			for k in 60:
				if over.call(): break
				pop_all(s)
				s.tick(0.1)
			aliens+=1
			check(over.call(),"the screen burns")
		"takes":
			for m in [step[2],s.route[s.beat+1][2],s.route[s.beat+2][2]]: check(reaches(s,8,1,m),"walk the soundstage to %s"%m)
			s.equip("plasti9")
			a.kept_gun="plasti9"
			for i in 3:
				check(a.take==i and a.take_state=="clap","take %d is called"%(i+1))
				for k in 40:
					if a.take_state=="fight": break
					s.tick(0.1)
				if i==0: check(s.gun=="knife","blades only")
				if i==1: check(s.gun=="plasti9" and g.weather.power_cut,"your blaster back, lights out")
				if i==2: check(Actor.gravity_scale<0.5 and not g.weather.power_cut,"moon gravity")
				await snap(g,s,shots,"take_%d"%(i+1),Jn.at(8,1,0,14,0.3),Jn.at(8,1,0,-4,1.5))
				for k in 30:
					if s.brood.units.is_empty(): break
					pop_all(s)
				s.tick(0.05)
			aliens+=3
			check(over.call(),"all three takes")
		"lineup":
			check(a.suspects.size()==4,"four Dazzles")
			await snap(g,s,shots,"lineup",Vector3(-3.6,0.3,-4.0),Vector3(-3.6,1.2,-10))
			var fake = null
			for x in a.suspects:
				check(s.g.phys.capsule_fits(x.rig.position+Vector3.UP*0.3,0.3,0.45),"a Dazzle stands in the open")
				if not x.real: fake=x
			for x in a.suspects.duplicate():
				s.actor.teleport(x.rig.position+Vector3(0,0.3,1.5))
				press(s,"inspect")
				check(s.talking() and x.asked,"each one answers")
				await_lines(s)
			s.actor.teleport(fake.rig.position+Vector3(0,0.3,1.5))
			press(s,"inspect")
			check(a.suspects.size()==3 and not s.brood.units.is_empty() and not a.sorting,"a wrong guess lets one loose")
			pop_all(s)
			for x in a.suspects.duplicate():
				if x.real:
					s.actor.teleport(x.rig.position+Vector3(0,0.3,1.5))
					press(s,"inspect")
			check(a.sorting and s.brood.units.size()==4,"the fakes turn")
			for k in 30:
				if over.call(): break
				pop_all(s)
				s.tick(0.05)
			check(s.world.cast.duchessDazzle.visible,"the real Dazzle is back")
			aliens+=1
		"candles":
			for c in a.candle_list: check(reaches(s,9,0,c.at),"walk the sill to %s"%c.at)
			check(reaches(s,9,0,step[2]) and reaches(s,9,0,s.route[s.beat+2][2]),"walk to the lantern and home")
			s.actor.teleport(Jn.at(9,0,2,26,0.3))
			s.actor.spawn_protect_until=0
			for k in 250:
				if a.cold>=100: break
				s.tick(0.1)
			var hp: float=s.actor.health
			s.tick(0.5)
			check(a.cold>=100 and s.actor.health<hp,"the cold hurts")
			for i in a.candle_list.size():
				var c = a.candle_list[i]
				check(s.g.phys.capsule_fits(c.at+Vector3(0,0.3,1.8),0.3,0.4),"room at candle %d"%(i+1))
				if i==3: await snap(g,s,shots,"candles",Jn.at(9,0,2,14,0.3),Jn.at(9,0,-2,-12,2))
				s.actor.teleport(c.at+Vector3(0,0.3,1.8))
				s.actor.health=s.actor.max_health
				hold(s,"inspect",1.4)
				check(c.lit,"candle %d lit"%(i+1))
				if i==0:
					for k in 50: s.tick(0.1)
					check(a.cold<1,"a candle warms you")
				pop_all(s)
			s.tick(0.05)
			s.actor.teleport(step[2]+Vector3.UP*0.3)
			s.tick(0.05)
			aliens+=1
			check(over.call(),"reached the old lantern")
		"dolls":
			for k in a.keys: check(reaches(s,9,1,k.at),"walk the attic to %s"%k.at)
			check(reaches(s,9,1,s.route[s.beat+1][2]) and reaches(s,9,1,s.route[s.beat+2][2]),"walk to the chest and home")
			print("[story] attic floor open ",walked["9:1"].size())
			var d = a.doll_list[0]
			s.actor.teleport(d.root.position+Vector3(0,0.3,5))
			look_at(s,d.root.position+Vector3.UP*1.5)
			a.t=1.0
			var at: Vector3=d.root.position
			for k in 10: s.tick(0.05)
			check(d.root.position.distance_to(at)<0.01,"a nutcracker holds still while you watch")
			await snap(g,s,shots,"dolls",d.root.position+Vector3(0.6,0.3,3.4),d.root.position+Vector3.UP*1.4)
			a.t=1.0
			s.actor.yaw+=PI
			for k in 10: s.tick(0.05)
			check(d.root.position.distance_to(at)>0.8,"it creeps up when you look away")
			s.actor.spawn_protect_until=0
			var hp: float=s.actor.health
			for k in 60:
				s.tick(0.05)
				if s.actor.health<hp: break
			check(s.actor.health<hp and d.root.position.distance_to(d.home)<0.5,"it hits you and goes back to its place")
			for k in a.keys.duplicate():
				check(s.g.phys.capsule_fits(k.at+Vector3(0,0.3,1.3),0.3,0.4),"room at a key")
				s.actor.teleport(k.at+Vector3(0,0.3,1.3))
				s.actor.health=s.actor.max_health
				press(s,"inspect")
				if shots!="" and k==a.keys[0]: await snap(g,s,shots,"attic",Jn.at(9,1,0,22,0.3),Jn.at(9,1,0,-10,2))
			check(over.call(),"three keys")
		"lamplighter":
			await play_boss(g,s,step,shots,over)

func play_boss(g,s,step,shots,over) -> void:
	var a = s.acts
	var boss = a.brood_unit
	for k in 30: s.tick(0.05)
	check(a.wicks.size()==3 and boss.shut,"three lanterns shield it")
	var hp: float=boss.hp
	s.brood.hurt(boss,500)
	check(boss.hp==hp,"shots bounce off while they burn")
	await snap(g,s,shots,"boss_1",Vector3(0,0.3,13),boss.root.position+Vector3.UP*1.6)
	# its fire: a ring where you stand, then a hit if you stay
	s.actor.spawn_protect_until=0
	s.actor.health=s.actor.max_health
	for k in 120:
		s.tick(0.05)
		if s.actor.health<s.actor.max_health: break
	check(s.actor.health<s.actor.max_health,"standing in the fire ring hurts")
	s.actor.health=s.actor.max_health
	for w in a.wicks.duplicate(): s.brood.hurt(w,500)
	s.tick(0.02)
	check(a.open_t>0,"it drops when the lanterns break")
	s.tick(0.02)
	# a real shot from the ground reaches it
	s.actor.teleport(Vector3(boss.root.position.x,0.3,boss.root.position.z+6))
	hp=boss.hp
	var origin: Vector3=s.actor.eye_pos()
	var ray: Vector3=(boss.root.position+Vector3.UP*1.5-origin).normalized()
	s.brood.fire(s.actor,s.actor.weapon(),origin,ray,origin,0.0)
	check(boss.hp<hp,"a live shot lands")
	# let it close again, unbeaten: the lanterns come back
	for k in 200:
		if a.open_t<=0: break
		s.actor.health=s.actor.max_health
		s.tick(0.05)
	s.tick(0.05)
	check(a.wicks.size()==3,"the lanterns come back")
	for w in a.wicks.duplicate(): s.brood.hurt(w,500)
	s.tick(0.05)
	s.tick(0.02)
	s.brood.hurt(boss,99999)
	check(absf(boss.hp-a.BOSS_HP*2/3)<1,"one phase at a time")
	s.actor.health=s.actor.max_health
	s.tick(0.02)
	check(a.phase==1 and g.weather.power_cut and not boss.root.visible,"it hides in the dark")
	# popped here: you come back to this phase
	s.actor.alive=false
	s.tick(0.02)
	for k in 6:
		if s.talking(): s.tick(999.0)
	s.tick(0.02)
	a=s.acts
	boss=a.brood_unit
	check(a.phase==1 and not boss.is_empty(),"a restart keeps the phase")
	for b in a.braziers:
		check(s.g.phys.capsule_fits(b.at+Vector3(0,0.3,1.4),0.3,0.4),"room at a brazier")
		s.actor.teleport(b.at+Vector3(0,0.3,1.4))
		s.actor.health=s.actor.max_health
		if b==a.braziers[1]: await snap(g,s,shots,"boss_2",Vector3(0,0.3,14),Vector3(-5,1.5,0))
		s.actor.teleport(b.at+Vector3(0,0.3,1.4))
		hold(s,"inspect",1.3)
		check(b.lit,"brazier lit")
		pop_all(s)
	check(a.open_t>0 and boss.root.visible and not g.weather.power_cut,"three lights find it")
	s.tick(0.02)
	s.brood.hurt(boss,99999)
	s.tick(0.02)
	check(a.phase==2 and not boss.shut,"last phase, always open")
	for k in 60:
		s.actor.health=s.actor.max_health
		s.tick(0.05)
	await snap(g,s,shots,"boss_3",Vector3(-3,0.3,14),boss.root.position+Vector3.UP*1.4)
	# stand still on the beams' path: they burn you
	s.actor.teleport(a.centre+Vector3(0,0.3,9))
	s.actor.spawn_protect_until=0
	s.actor.health=s.actor.max_health
	var burnt := false
	for k in 160:
		s.actor.pos=a.centre+Vector3(0,0.05,9)
		s.tick(0.05)
		if a.burnt>0: burnt=true
		s.actor.health=s.actor.max_health
	check(burnt,"the beams sweep the plaza")
	s.brood.hurt(boss,99999)
	s.tick(0.05)
	check(over.call(),"the Lamplighter is out")

## Let a chat's lines play out until its question menu is back.
func await_lines(s) -> void:
	for n in 12:
		if s.convo.is_empty() and s.convo_t<=0: break
		s.tick(999.0)

func hold(s,action: String,seconds: float) -> void:
	var key=Binds.kb[action][0]
	s.g.input._down[key]=true
	var t := 0.0
	while t<seconds:
		s.tick(0.1)
		t+=0.1
	s.g.input._down.erase(key)
var talks := 0
var camps := 0
var patrols := 0
var aliens := 0
var shot_leech := false
var photographed_raid := false
var photographed := false
var failures := 0

## Deterministic field bot. Travel uses a direct line, and shots are resolved
## without recoil or occlusion. The combat clock and objective rules stay live.
func play_stage(s,f) -> void:
	var dt := 0.5
	var old_count: int = f.count
	var delay := 0.0
	for n in 1200:
		var dest: Vector3=f.objective() if f.started else f.site
		if f.mode=="F": dest=f.site+Vector3(f.flight.lane/6.1,0,0)
		if f.mode in ["P","H"] and f.started:
			dest=f.objective()
			dest.y=f.floor_at(dest).y
		s.actor.teleport(s.actor.pos.move_toward(dest,dt*4.6))
		s.actor.health=s.actor.max_health
		delay-=dt
		if f.started and delay<=0 and f.units.size()>0 and f.units[0].node.position.distance_to(s.actor.pos)<14:
			if f.mode=="A" and f.units[0].kind=="pod":
				# Exercise actual warhead hit detection and any blocked approaches.
				var eye: Vector3=s.actor.chest_pos()
				var ray: Vector3=(f.units[0].node.position-eye).normalized()
				f.fire(s.actor,{"cfg":{"damage":40}},eye,ray,null,0)
			else:
				f.hit(f.units[0],40)
			delay=0.5
		if old_count!=f.count:
			old_count=f.count
			delay=1.0
		if f.mode=="G" and f.started:
			for u in f.units:
				if u.kind=="leech" and not s.g.phys.capsule_fits(u.node.position-Vector3.UP*0.3,0.25,0.1):
					check(false,"leech inside a wall at %s" % u.node.position)
			if not shot_leech:
				for u in f.units:
					if u.kind!="leech" or Vector2(u.node.position.x-f.site.x,u.node.position.z-f.site.z).length()>2.0: continue
					var eye: Vector3=f.site+Vector3(0,1.6,4.0)
					var hp: float=u.hp
					f.fire(s.actor,{"cfg":{"damage":10}},eye,(u.node.position-eye).normalized(),null,0)
					check(u.hp<hp,"a leech on the pump can be shot")
					shot_leech=true
					break
		s.g.time+=dt
		s.g.combat.now=s.g.time
		var use := false
		var cycle := false
		if f.started:
			if f.mode=="T":
				cycle=f.atlas.ink!=f.atlas.wanted(f.atlas.stroke)
				use=not cycle and absf(f.atlas.progress+dt*f.atlas.speed-f.atlas.mark())<0.05
			if f.mode=="C" and int(f.reveal/1.25)>=f.sequence.size():
				cycle=f.symbol!=f.sequence[f.cursor]
				use=not cycle
			if f.mode=="B":
				var next := fposmod(f.charge+dt*(-1.35 if f.twisted else 1.0),5.0)
				use=next>=2.0 and next<=3.0
			if f.mode=="K": use=fmod(f.charge,4.0)>=2.6
			if f.mode=="V": s.actor.teleport(f.target+Vector3.UP)
		if cycle: give_input(s,"weapon2",true)
		if use: give_input(s,"inspect",true)
		s.tick(dt)
		if cycle: give_input(s,"weapon2",false)
		if use: give_input(s,"inspect",false)
		if s.field!=f:
			check(int(s.data.operations.get(str(f.id),0))==f.stage+1,"stage checkpoint")
			print("[pace] ",f.id," ",f.stage," ",f.mode," ",(n+1)*dt," ",f.kills)
			return
	check(false,"blocked field "+str(f.id)+" / "+str(f.stage))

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
