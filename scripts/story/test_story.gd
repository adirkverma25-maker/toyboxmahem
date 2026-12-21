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
	for i in 400:
		if s.ending: break
		if s.talking():
			talks+=1
			if shots!="" and talks in [2,4]:
				for n in 3: s.tick(0.03)
				await capture(g,shots,"talk_%d_%d"%[index,talks])
			s.tick(999.0)
			check(not s.talking(),"talk scene ends")
			continue
		if s.scene>=0:
			for j in 88:
				g._world_tick(0.25,false)
				s.tick(0.25)
				if shots!="" and ((index==0 and j in [16,25,59,81]) or (index!=0 and j==15) or (index==7 and j==30)):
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
	if index==2: check(s.data.flags.has("scroll") and s.data.flags.has("build") and s.data.credits==50+12*s.data.rank,"crafted")
	print("[campaign-clock] ",index," ",s.data.seconds," ",s.data.to_scroll)
	print("[story] talks %d camps %d patrols %d alien fights %d" % [talks,camps,patrols,aliens])
	print("[story] failures=",failures)
	g.get_tree().quit(failures)

var tested_press_restart := false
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
