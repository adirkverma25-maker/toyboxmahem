class_name GunTest
extends RefCounted
## Dev check (--screen=guntest[:<weaponId>] [--shots=dir]): take a blaster in Training, fire a few shots and
## reload from empty, saving pictures at each reload stage (casings flying, mag out, fresh mag going in, rack).
## The Sizzler is also fired at a dummy up close to check the 70 + 6 x 6 burn.

static func run(g, only := "") -> void:
	var tree: SceneTree = g.get_tree()
	var shots := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.trim_prefix("--shots=")
	await tree.create_timer(1.0).timeout
	var bad := 0
	var ids: Array = [only] if only != "" else ["plasti9", "foamFury", "brickbreaker", "rapidRascal", "jackBlaster", "sizzler", "tumbleweed", "popcornPopper", "walloper", "bubbleBlaster", "thunderspring", "crayonCannon", "ranger", "harpoon", "repeater", "atm", "fireworks", "slugger", "slipstream"]
	for wid in ids:
		g.start_match("normal", "training")
		g.training_gun = wid
		while g.match_.phase != "playing":
			await tree.process_frame
		var pa: Actor = g.player.actor
		pa.health = 0
		g._respawn(pa)
		pa.teleport(Vector3(0, 0.3, 14))
		pa.yaw = 0
		pa.pitch = 0
		for o in g.actors:
			if o != pa:
				o.teleport(Vector3(30, 0.3, 30))
		for i in 30:
			await tree.process_frame
		var ws: WeaponState = pa.weapon()
		if shots != "":
			g._shot(shots.path_join("gun_%s_idle.png" % wid))
		var fire_key: String = Binds.kb["fire"][0]
		if ws.cfg.has("charge"):
			# draw weapons: hold for a full pull, let go, one shot leaves
			var m0: float = ws.mag
			g.input._pressed[fire_key] = true
			var dt0: float = g.time
			while g.time - dt0 < float(ws.cfg.charge.time) + 0.1:
				g.input._down[fire_key] = true
				await tree.process_frame
			if shots != "":
				g._shot(shots.path_join("gun_%s_drawn.png" % wid))
			g.input._down.erase(fire_key)
			for i in 5:
				await tree.process_frame
			print("[gun] %s: full draw and release fired %d" % [wid, int(m0 - ws.mag)])
			if m0 - ws.mag != 1:
				bad += 1
		# fire until empty (casings), photographing one just after a shot
		var n := 0
		while ws.mag > 0 and n < 400:
			g.input._pressed[fire_key] = true
			g.input._down[fire_key] = true
			await tree.process_frame
			g.input._down.erase(fire_key)
			n += 1
			if n == 3 and shots != "":
				g._shot(shots.path_join("gun_%s_fire.png" % wid))
		for i in 10:
			await tree.process_frame
		print("[gun] %s: emptied in %d frames, mag %d, reserve %d" % [wid, n, ws.mag, ws.reserve])
		# reload from empty and photograph the stages
		g.input._pressed[Binds.kb["reload"][0]] = true
		await tree.process_frame
		var stages := [0.08, 0.25, 0.45, 0.6, 0.78, 0.95] if not ws.cfg.has("reloadPerShell") else [0.06, 0.14, 0.5, 0.86, 0.95]
		var si := 0
		var t0: float = g.time
		var frames := 0
		while ws.reloading and frames < 1500:
			if ws.cfg.has("crank"):
				g.input._pressed[Binds.kb["reload"][0]] = true
			await tree.process_frame
			frames += 1
			var f: float = ws.reload_progress() if not ws.cfg.has("reloadPerShell") else (g.time - t0) / (float(ws.cfg.get("shellOpen", 0.25)) + float(ws.cfg.reloadPerShell) * ceilf(float(ws.cfg.magSize) / int(ws.cfg.get("shellRounds", 1))) + float(ws.cfg.get("shellClose", 0.3)))
			if si < stages.size() and f >= stages[si]:
				if shots != "":
					g._shot(shots.path_join("gun_%s_reload_%d.png" % [wid, si]))
				si += 1
		print("[gun] %s: reloaded to %d in %.2f s" % [wid, ws.mag, g.time - t0])
		if ws.mag != ws.cfg.magSize:
			bad += 1
	# Tumbleweed: one pull is a 3-bullet burst for 90, and a reload goes 3 / 6 / 9
	if only == "" or only == "tumbleweed":
		g.start_match("normal", "training")
		g.training_gun = "tumbleweed"
		while g.match_.phase != "playing":
			await tree.process_frame
		var tp: Actor = g.player.actor
		tp.health = 0
		g._respawn(tp)
		var td: Actor = null
		for o in g.actors:
			if o != tp:
				td = o
				break
		tp.teleport(Vector3(0, 0.3, 10))
		tp.yaw = 0
		tp.pitch = 0
		for i in 80:
			td.teleport(Vector3(0, 0.3, 6))
			td.spawn_protect_until = 0
			await tree.process_frame
		td.shield = 0
		td.health = td.max_health
		var tws: WeaponState = tp.weapon()
		tp.pitch = atan2(td.chest_pos().y - tp.eye_pos().y, 4.0)
		await tree.process_frame
		var hp1: float = td.health
		# a quick tap (about 0.1 s): the burst must finish on its own
		g.input._pressed[Binds.kb["fire"][0]] = true
		for i in 6:
			g.input._down[Binds.kb["fire"][0]] = true
			await tree.process_frame
		g.input._down.erase(Binds.kb["fire"][0])
		for i in 30:
			td.teleport(Vector3(0, 0.3, 6))
			await tree.process_frame
		print("[gun] tumbleweed burst: mag %d/27, dummy lost %.0f" % [tws.mag, hp1 - td.health])
		if tws.mag != 24 or hp1 - td.health < 80:
			bad += 1
		tws.mag = 0
		g.input._pressed[Binds.kb["reload"][0]] = true
		var seen: Array = []
		var fr := 0
		while (tws.reloading or fr < 3) and fr < 900:
			await tree.process_frame
			fr += 1
			if seen.is_empty() or seen[seen.size() - 1] != int(tws.mag):
				seen.append(int(tws.mag))
		print("[gun] tumbleweed reload counts: %s" % str(seen))
		if seen != [0, 27]:
			bad += 1
	# Ranger: 1 head / 2 body on a Light, 2 head / 3 body on a Medium, 2 head / 4 body on a Heavy (12 m away),
	# and the reload thumbs the rounds in one at a time
	if only == "" or only == "ranger":
		g.start_match("normal", "training")
		g.training_gun = "ranger"
		while g.match_.phase != "playing":
			await tree.process_frame
		var rp: Actor = g.player.actor
		rp.health = 0
		g._respawn(rp)
		var rd: Actor = null
		for o in g.actors:
			if o != rp:
				rd = o
				break
		g.bot_by_actor[rd].hold_still = true
		rp.teleport(Vector3(0, 0.3, 14))
		rp.yaw = 0
		rp.pitch = 0
		var rws: WeaponState = rp.weapon()
		var want := {"light": [1, 2], "medium": [2, 3], "heavy": [2, 4]}
		var got := {}
		for cls in want:
			var res := []
			for head in [true, false]:
				if not rd.alive:
					rd.spawn(Vector3(0, 0.3, 2), 0.0, g.time)
				rd.set_class(cls)
				rd.respawn_at = -1.0
				rd.teleport(Vector3(0, 0.3, 2))
				rd.health = rd.max_health
				rd.shield = 0
				rd.spawn_protect_until = 0
				await tree.process_frame
				var taps := 0
				while rd.alive and taps < 8:
					var aim: Vector3 = rd.head_pos() if head else rd.chest_pos()
					g.combat.fire(rp, rws, rp.eye_pos(), (aim - rp.eye_pos()).normalized(), rp.eye_pos(), 0.0)
					taps += 1
					for i in 2:
						await tree.process_frame
				res.append(taps)
			got[cls] = res
		print("[gun] ranger taps to pop at 12 m [head, body]: %s (want %s)" % [str(got), str(want)])
		if str(got) != str(want):
			bad += 1
		rd.spawn(Vector3(0, 0.3, 2), 0.0, g.time)
		rd.respawn_at = -1.0
		rws.mag = 0
		g.input._pressed[Binds.kb["reload"][0]] = true
		var rseen: Array = []
		var rfr := 0
		while (rws.reloading or rfr < 3) and rfr < 1200:
			await tree.process_frame
			rfr += 1
			if rseen.is_empty() or rseen[rseen.size() - 1] != int(rws.mag):
				rseen.append(int(rws.mag))
		print("[gun] ranger reload counts: %s" % str(rseen))
		if rseen != [0, 1, 2, 3, 4, 5]:
			bad += 1
	# Harpooner: 70 body / 140 head, each hit reels the toy ~3.5 m in (never nearer than 2.5 m) and glitches it 0.5 s
	if only == "" or only == "harpoon":
		g.start_match("normal", "training")
		g.training_gun = "harpoon"
		while g.match_.phase != "playing":
			await tree.process_frame
		var hp: Actor = g.player.actor
		hp.health = 0
		g._respawn(hp)
		var hd: Actor = null
		for o in g.actors:
			if o != hp:
				hd = o
				break
		g.bot_by_actor[hd].hold_still = true
		var hws: WeaponState = hp.weapon()
		var res := []
		for head in [false, true]:
			if not hd.alive:
				hd.spawn(Vector3(0, 0.3, 2), 0.0, g.time)
			hd.respawn_at = -1.0
			hd.set_class("heavy")
			hp.teleport(Vector3(0, 0.3, 14))
			hp.yaw = 0
			hp.pitch = 0
			hd.teleport(Vector3(0, 0.3, 2))
			hd.health = hd.max_health
			hd.shield = 0
			hd.spawn_protect_until = 0
			hd.glitched_until = 0
			for i in 10:
				await tree.process_frame
			var d0: float = hd.pos.distance_to(hp.pos)
			var aim: Vector3 = hd.head_pos() if head else hd.chest_pos()
			hws.mag = hws.cfg.magSize
			g.combat.fire(hp, hws, hp.eye_pos(), (aim - hp.eye_pos()).normalized(), hp.eye_pos(), 0.0)
			var t0: float = g.time
			var glitched := false
			while g.time - t0 < 0.35:
				await tree.process_frame
				glitched = glitched or hd.glitched_until > g.time
			var t1: float = g.time
			while g.time - t1 < 0.5:
				await tree.process_frame
			var dmg: float = hd.max_health - hd.health
			var pulled: float = d0 - hd.pos.distance_to(hp.pos)
			res.append([roundi(dmg), snappedf(pulled, 0.1), glitched])
			if roundi(dmg) != (140 if head else 70) or pulled < 2.8 or pulled > 4.0 or not glitched:
				bad += 1
		print("[gun] harpoon [damage, pulled m, glitched] body / head at 12 m: %s (want 70 / 140, ~3.5 m, true)" % str(res))
		# point blank: no pull closer than 2.5 m
		hd.health = hd.max_health
		hd.teleport(Vector3(0, 0.3, 11.5))
		for i in 10:
			await tree.process_frame
		var c0: float = hd.pos.distance_to(hp.pos)
		g.combat.fire(hp, hws, hp.eye_pos(), (hd.chest_pos() - hp.eye_pos()).normalized(), hp.eye_pos(), 0.0)
		for i in 40:
			await tree.process_frame
		var c1: float = hd.pos.distance_to(hp.pos)
		print("[gun] harpoon at %.1f m: ends %.1f m away (never pulled inside 2.5 m)" % [c0, c1])
		if c1 < 2.3:
			bad += 1
	# Sizzler: 70 up close, then burns 6 x 6
	if only == "" or only == "sizzler":
		g.start_match("normal", "training")
		g.training_gun = "sizzler"
		while g.match_.phase != "playing":
			await tree.process_frame
		var pa: Actor = g.player.actor
		pa.health = 0
		g._respawn(pa)
		var dummy: Actor = null
		for o in g.actors:
			if o != pa:
				dummy = o
				break
		pa.teleport(Vector3(0, 0.3, 10))
		pa.yaw = 0
		pa.pitch = 0
		for i in 20:
			dummy.teleport(Vector3(0, 0.3, 8.6))
			dummy.spawn_protect_until = 0
			await tree.process_frame
		dummy.shield = 0
		dummy.health = dummy.max_health
		var hp0: float = dummy.health
		var ws: WeaponState = pa.weapon()
		g.combat.fire(pa, ws, pa.eye_pos(), (dummy.chest_pos() - pa.eye_pos()).normalized(), pa.eye_pos(), 0.0)
		await tree.process_frame
		var hit := hp0 - dummy.health
		var t0: float = g.time
		while g.time - t0 < 3.4:
			dummy.teleport(Vector3(0, 0.3, 8.6))
			await tree.process_frame
		var total := hp0 - dummy.health
		print("[gun] sizzler at 1.4 m: shot %.0f, after the burn %.0f (burning flag cleared %s)" % [hit, total, dummy.burning_until <= g.time])
		if absf(hit - 70) > 0.5 or absf(total - 106) > 0.5:
			bad += 1
		# far away: no burn
		dummy.health = dummy.max_health
		for i in 5:
			dummy.teleport(Vector3(0, 0.3, 0))
			await tree.process_frame
		hp0 = dummy.health
		g.combat.fire(pa, ws, pa.eye_pos(), (dummy.chest_pos() - pa.eye_pos()).normalized(), pa.eye_pos(), 0.0)
		t0 = g.time
		var first := -1.0
		while g.time - t0 < 3.4:
			dummy.teleport(Vector3(0, 0.3, 0))
			await tree.process_frame
			if first < 0:
				first = hp0 - dummy.health
		print("[gun] sizzler at 10 m: shot %.0f, total %.0f (no burn)" % [first, hp0 - dummy.health])
		if absf((hp0 - dummy.health) - first) > 0.5:
			bad += 1
	# bow, slingshot and harpoon: no spread at all, moving, jumping or aiming
	for cid in ["plungerBow", "slingshot", "harpoon"]:
		var cw := WeaponState.new(cid)
		var worst := maxf(cw.spread(0.0, 1.3, true), cw.spread(1.0, 1.3, true))
		print("[gun] %s spread: %.2f deg at worst" % [cid, worst])
		if worst > 0.0:
			bad += 1
	print("[gun] %d failures" % bad)
	tree.quit(bad)
