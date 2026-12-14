class_name DestructTest
extends RefCounted
## Dev test (--screen=destruct --map=<id>, works headless): on the current map,
##  - there are hard and soft pieces;
##  - a hard wall that blocks a route breaks under explosions, the route then goes through the hole, and a bot
##    walks through it;
##  - bullets don't hurt hard walls; one pistol shot breaks glass (when the map has glass);
##  - (maps with buildings) one frag opens a storey floor panel: the toy standing on it drops to the storey
##    below, furniture on it comes down, its nav node closes and the drop route through the hole opens.
## Prints "[destruct] N failures" and quits.

static func run(g) -> void:
	var tree: SceneTree = g.get_tree()
	var shots := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.trim_prefix("--shots=")
	await tree.create_timer(1.0).timeout
	g.start_match("normal", "training")
	while g.match_.phase != "playing":
		await tree.process_frame
	var D: Destruction = g.destruction
	var nav: NavGraph = g.nav
	var bad := 0
	var count := {"glass": 0, "soft": 0, "hard": 0, "floor": 0, "struct": 0, "decor": 0}
	for p in D.pieces:
		count[p.cls] += 1
	print("[destruct] pieces: %s" % str(count))
	if count.hard == 0 or count.soft == 0:
		print("[destruct] FAIL: map needs hard and soft pieces")
		bad += 1
	# nothing the game depends on may stand on a breakable piece: objectives, jump pads, zip ends
	var spots := []
	for s in Modes.HILL_SITES:
		spots.append([s.name, s.pos])
	for pd in g.map.pads:
		spots.append(["pad", pd.pos])
		spots.append(["pad landing", pd.to])
	for z in g.map.zips:
		spots.append(["zip end", z.a])
		spots.append(["zip end", z.b])
	for sp in spots:
		var h: Dictionary = g.phys.raycast(sp[1] + Vector3(0, 2.5, 0), Vector3.DOWN, 5.0)
		# building roofs can come down now (their pads and ziplines go with them); loose props still mustn't
		if not h.is_empty() and D.piece_of(h.collider) >= 0 and D.pieces[D.piece_of(h.collider)].struct == "":
			print("[destruct] FAIL: %s at %s stands on breakable piece %d" % [sp[0], sp[1], D.piece_of(h.collider)])
			bad += 1

	# a link blocked only by one hard piece, between two open nodes that can reach each other the long way
	# round: take the one with the longest detour (at least 5 m)
	var pick := {}
	var tried := 0
	for n in nav.nodes:
		if tried > 400:
			break
		for l in n.links:
			var bl = l.get("blockers")
			if bl == null or bl.is_empty() or bl.size() > 2:
				continue
			var all_hard := true
			for b in bl:
				all_hard = all_hard and D.pieces[b].cls == "hard"
			if not all_hard:
				continue
			if not nav.node_open(n.id) or not nav.node_open(l.to) or l.pad >= 0 or l.zip >= 0:
				continue
			# walking through a wall on one level (not a drop out of a window)
			if absf((n.pos as Vector3).y - (nav.nodes[l.to].pos as Vector3).y) > 0.6:
				continue
			tried += 1
			var before := _length(nav, nav.path(n.id, l.to))
			if before > 5.0 and before < INF and before > pick.get("before", 0.0):
				pick = {"a": n.id, "b": l.to, "piece": bl[0], "all": Array(bl), "before": before}
	if pick.is_empty():
		print("[destruct] FAIL: no hard wall blocks a route")
		bad += 1
	else:
		var pc: Dictionary = D.pieces[pick.piece]
		var center: Vector3 = (pc.mn + pc.mx) / 2
		var a_pos: Vector3 = nav.nodes[pick.a].pos
		var normal := Vector3(a_pos.x - center.x, 0, a_pos.z - center.z).normalized()
		var shooter: Actor = g.player.actor
		var shell := {"cfg": Cfg.WEAPONS.crayonCannon, "color": "#e63946", "shooter": shooter, "power": 1.0}
		if shots != "":
			# stand back on the open side, crack the panel next to it, look at both
			var pa0: Actor = g.player.actor
			# back off as far as the open space on the near side allows (up to 7 m)
			var from := Vector3(center.x, a_pos.y + 1.4, center.z) + normal * 0.3
			var room: float = g.phys.ray_dist(from, normal, 7.5)
			var back := 7.0 if room == INF else maxf(1.5, room - 0.8)
			var eye_at := Vector3(center.x, a_pos.y, center.z) + normal * back
			pa0.teleport(eye_at)
			var look := (center - pa0.eye_pos()).normalized()
			pa0.yaw = atan2(-look.x, -look.z)
			pa0.pitch = asin(look.y)
			for p2 in D.pieces:
				if p2.id != pick.piece and p2.group == pc.group and not p2.broken and (p2.mn as Vector3).distance_to(pc.mn) < 2.5:
					D.damage(p2.id, 450, "blast", (p2.mn + p2.mx) / 2 + normal * 0.2, normal)
					break
			for i in 20:
				await tree.process_frame
			g._shot(shots.path_join("destruct_cracked.png"))
		# an arrow stuck in the wall has to go when the wall does
		var wall_box := AABB(pc.mn, pc.mx - pc.mn).grow(0.6)
		g.combat._stick_arrow(Vector3(center.x, a_pos.y + 1.2, center.z) + normal * 0.3, -normal, "#ffffff")
		var blasts := 0
		for pid in pick.all:
			var pcc: Dictionary = D.pieces[pid]
			var cc: Vector3 = (pcc.mn + pcc.mx) / 2
			var k := 0
			while not D.is_broken(pid) and k < 6:
				k += 1
				g.combat.explode(Vector3(cc.x, a_pos.y + 1.0, cc.z) + normal * 0.25, normal, shell, null)
				await tree.process_frame
			blasts = maxi(blasts, k)
		print("[destruct] hard wall broke after %d crayon blasts" % blasts)
		if shots != "":
			for i in 8:
				await tree.process_frame
			g._shot(shots.path_join("destruct_hole.png"))
			for i in 90:
				await tree.process_frame
			g._shot(shots.path_join("destruct_hole_settled.png"))
		for pid in pick.all:
			if not D.is_broken(pid):
				print("[destruct] FAIL: wall still standing after 6 blasts")
				bad += 1
		if g.combat.stuck_in(wall_box) > 0:
			print("[destruct] FAIL: an arrow is left hanging where the wall was")
			bad += 1
		var after := _length(nav, nav.path(pick.a, pick.b))
		print("[destruct] route %.1f m -> %.1f m" % [pick.before, after])
		if after <= 0.0 or after > 4.0:
			print("[destruct] FAIL: route didn't open through the hole")
			bad += 1
		# a bot walks through
		var bot = null
		for b in g.bots:
			if b.actor.alive:
				bot = b
				break
		if bot:
			# aim 3 m past the wall so "arrived" can't trigger before the bot is through
			var deep := nav.nearest(Vector3(center.x, a_pos.y, center.z) - normal * 3.0, false, 2.5)
			var goal: Vector3 = nav.nodes[deep if deep >= 0 else pick.b].pos
			bot.actor.teleport(a_pos)
			# a plain walk: no target to chase, no re-thinking
			bot.state = "patrol"
			bot.target = null
			bot._think_at = 99.0
			bot._has_goal = false
			bot._set_goal(goal)
			var t0: float = g.time
			var crossed := false
			while g.time - t0 < 6.0:
				bot._think_at = 99.0
				bot.state = "patrol"
				bot.target = null
				# through the hole = on the far side of the wall's plane
				if (bot.actor.pos - center).dot(normal) < -0.3:
					crossed = true
					break
				await tree.process_frame
			print("[destruct] bot crossed the hole: %s" % crossed)
			if not crossed:
				bad += 1

	if count.floor > 0:
		bad += await _floor_test(g, shots)

	# bullets vs hard walls, pistol vs glass
	var pa: Actor = g.player.actor
	var hard_id := -1
	var glass_id := -1
	for p in D.pieces:
		if p.broken:
			continue
		if p.cls == "hard" and hard_id < 0 and p.mn.y < 1.0:
			hard_id = p.id
		if p.cls == "glass" and glass_id < 0:
			glass_id = p.id
	if hard_id >= 0:
		var hp_before: float = D.pieces[hard_id].hp
		await _shoot_at(g, pa, hard_id, "brickbreaker")
		if D.pieces[hard_id].hp != hp_before or D.is_broken(hard_id):
			print("[destruct] FAIL: a bullet damaged a hard wall")
			bad += 1
	if glass_id >= 0:
		# the first pane with a clear line of fire
		var shot_id := -1
		for p in D.pieces:
			if p.cls == "glass" and not p.broken and await _shoot_at(g, pa, p.id, "plasti9"):
				shot_id = p.id
				break
		print("[destruct] glass broke on one pistol shot: %s" % (shot_id >= 0 and D.is_broken(shot_id)))
		if shot_id < 0 or not D.is_broken(shot_id):
			bad += 1
	if not D.structs.is_empty():
		bad += await _collapse_test(g, shots)
	print("[destruct] %d failures" % bad)
	tree.quit(bad)


## Take out the ground wall of the tallest building: everything above comes down, pads / zips / nodes up
## there go with it, and nothing breaks.
static func _collapse_test(g, shots: String) -> int:
	var tree: SceneTree = g.get_tree()
	var D: Destruction = g.destruction
	var nav: NavGraph = g.nav
	D.reset()
	var key := ""
	var top := 0.0
	for k in D.structs:
		for id in D.structs[k].ids:
			if D.pieces[id].mx.y > top:
				top = D.pieces[id].mx.y
				key = k
	var st: Dictionary = D.structs[key]
	var box := AABB(D.pieces[st.ids[0]].mn, Vector3.ZERO)
	for id in st.ids:
		box = box.expand(D.pieces[id].mn).expand(D.pieces[id].mx)
	var above := 0
	for id in st.ids:
		above += 1 if D.pieces[id].level > 0 else 0
	var bearing := []
	for id in st.ids:
		if D.pieces[id].level == 0 and D.pieces[id].bear > 0:
			bearing.append(id)
	print("[destruct] collapse: %s, %d parts (%d above the ground storey), %d load-bearing below" % [key, st.ids.size(), above, bearing.size()])
	var c := box.get_center()
	var cam: Camera3D = null
	if shots != "":
		cam = Camera3D.new()
		g.r.world.add_child(cam)
		cam.fov = 60
		var off := Vector3(-signf(c.x) if absf(c.x) > 4 else 1.0, 0, -signf(c.z) if absf(c.z) > 4 else 1.0).normalized()
		cam.position = c + off * (maxf(box.size.x, box.size.z) + top) + Vector3(0, top * 0.55, 0)
		cam.look_at(Vector3(c.x, box.position.y + box.size.y * 0.3, c.z))
		cam.current = true
		for i in 5:
			await tree.process_frame
		g._shot(shots.path_join("collapse_0_before.png"))
	var broke := 0
	for id in bearing:
		if D.structs[key].fallen < 999:
			break
		D.break_piece(id, Vector3.ZERO)
		broke += 1
	var left := 0
	for id in st.ids:
		left += 1 if D.pieces[id].level > 0 and not D.pieces[id].broken else 0
	var bad := 0
	print("[destruct] collapse: gave way after %d of %d, %d parts above still standing" % [broke, bearing.size(), left])
	if left > 0 or broke >= bearing.size():
		print("[destruct] FAIL: upper storeys should fall once half the wall is gone")
		bad += 1
	var stuck := 0
	for n in nav.nodes:
		var u: int = n.get("under", -1)
		if u >= 0 and D.pieces[u].struct == key and D.pieces[u].level > 0 and nav.node_open(n.id):
			stuck += 1
	if stuck > 0:
		print("[destruct] FAIL: %d nav nodes still open on the fallen floors" % stuck)
		bad += 1
	var t := 0.0
	var mid := false
	while t < 3.5:
		await tree.process_frame
		t += g.get_process_delta_time()
		if shots != "" and not mid and t > 0.45:
			mid = true
			g._shot(shots.path_join("collapse_1_falling.png"))
	if shots != "":
		g._shot(shots.path_join("collapse_2_after.png"))
		cam.queue_free()
	D.reset()
	for i in 3:
		await tree.process_frame
	if D.structs[key].fallen != 999:
		bad += 1
	return bad


static func _floor_test(g, shots: String) -> int:
	var tree: SceneTree = g.get_tree()
	var D: Destruction = g.destruction
	var nav: NavGraph = g.nav
	var bad := 0
	# a drop link A -> M that needs panel P, where a node N on P sits right above M: take the one whose walk
	# down the stairs is longest
	var pick := {}
	for a in nav.nodes:
		if not nav.node_open(a.id):
			continue
		for l in a.links:
			var nd = l.get("needs")
			if nd == null or nd.size() != 1 or D.is_broken(nd[0]) or not String(D.pieces[nd[0]].group).contains("-fl") or (D.pieces[nd[0]].mx.x - D.pieces[nd[0]].mn.x) * (D.pieces[nd[0]].mx.z - D.pieces[nd[0]].mn.z) < 3.0:
				continue
			if not nav.node_open(l.to):
				continue
			var before := _length(nav, nav.path(a.id, l.to))
			if before < INF and before > pick.get("before", 0.0):
				pick = {"a": a.id, "m": l.to, "panel": nd[0], "before": before}
	if pick.is_empty():
		print("[destruct] FAIL: no drop links through floor panels")
		return 1
	var pc: Dictionary = D.pieces[pick.panel]
	var center: Vector3 = (pc.mn + pc.mx) / 2
	var top: float = pc.mx.y
	var on := -1
	for n in nav.nodes:
		if n.get("under", -1) == pick.panel:
			on = n.id
			break
	# furniture resting on the panel
	var resting := []
	for q in D.pieces:
		if q.rests and (q.supports as PackedInt32Array).has(pick.panel):
			resting.append(q.id)
	# a toy stands on it
	var bot = null
	for b in g.bots:
		if b.actor.alive:
			bot = b
			break
	var stand: Vector3 = nav.nodes[on].pos if on >= 0 else Vector3(center.x, top, center.z)
	if bot:
		bot.hold_still = true
		bot.actor.teleport(stand + Vector3(0, 0.05, 0))
	var pa: Actor = g.player.actor
	if shots != "":
		# stand on the same storey 3-5 m away, with a clear view of the panel, looking down at it
		var cam: Vector3 = nav.nodes[pick.a].pos
		var best_d := 0.0
		for n in nav.nodes:
			var np: Vector3 = n.pos
			var dd := Vector2(np.x - center.x, np.z - center.z).length()
			if absf(np.y - top) > 0.2 or n.get("under", -1) == pick.panel or not nav.node_open(n.id) or dd < 3.0 or dd > 5.0 or dd < best_d:
				continue
			if g.phys.los(np + Vector3(0, 1.6, 0), Vector3(center.x, top + 0.1, center.z), true):
				best_d = dd
				cam = np
		pa.teleport(cam)
		var look := (Vector3(center.x, top, center.z) - pa.eye_pos()).normalized()
		pa.yaw = atan2(-look.x, -look.z)
		pa.pitch = asin(look.y)
	for i in 30:
		await tree.process_frame
	if shots != "":
		g._shot(shots.path_join("floor_before.png"))
	# a frag lands on it (not in the middle, so it doesn't lean on the falloff)
	var frag := {"cfg": Cfg.GADGETS.fragGrenade, "color": "#ffb347", "shooter": pa, "power": 1.0}
	var y0: float = bot.actor.pos.y if bot else 0.0
	# a spot on the panel clear of furniture and of the toy
	var bp := Vector3(center.x, top, center.z)
	var best := -1.0
	for i in 7:
		for k in 7:
			var c := Vector3(lerpf(pc.mn.x + 0.3, pc.mx.x - 0.3, i / 6.0), top, lerpf(pc.mn.z + 0.3, pc.mx.z - 0.3, k / 6.0))
			if not D.pieces_in_sphere(c + Vector3(0, 0.25, 0), 0.2).all(func(q): return q == pick.panel):
				continue
			var dd := Vector2(c.x - stand.x, c.z - stand.z).length()
			var score := minf(dd, 1.2) - Vector2(c.x - center.x, c.z - center.z).length() * 0.3
			if score > best:
				best = score
				bp = c
	g.combat.explode(bp, Vector3.UP, frag, null)
	await tree.process_frame
	var broke := D.is_broken(pick.panel)
	print("[destruct] floor panel broke on one frag: %s (panel %s..%s, hp %.0f)" % [broke, pc.mn, pc.mx, pc.hp])
	if not broke:
		return 1
	if shots != "":
		for i in 10:
			await tree.process_frame
		g._shot(shots.path_join("floor_breaking.png"))
	# (the blast can knock it onto the next panel: put it back over the hole)
	if bot:
		bot.actor.teleport(stand + Vector3(0, 0.05, 0))
	var t0: float = g.time
	while g.time - t0 < 1.5:
		await tree.process_frame
	if shots != "":
		g._shot(shots.path_join("floor_hole.png"))
	if bot:
		var fell: bool = bot.actor.pos.y < y0 - 1.5
		print("[destruct] toy on the panel fell to the storey below: %s (%.1f -> %.1f)" % [fell, y0, bot.actor.pos.y])
		if not fell:
			bad += 1
		bot.hold_still = false
	for r in resting:
		if not D.is_broken(r):
			print("[destruct] FAIL: furniture %d resting on the panel is still standing" % r)
			bad += 1
	if on >= 0 and nav.node_open(on):
		print("[destruct] FAIL: the nav node on the panel is still open")
		bad += 1
	var after := _length(nav, nav.path(pick.a, pick.m))
	print("[destruct] floor: route down %.1f m -> %.1f m (%d furniture came down)" % [pick.before, after, resting.size()])
	if after > 6.0:
		print("[destruct] FAIL: no drop route through the hole")
		bad += 1
	elif bot and bot.actor.alive:
		# a bot takes the drop: walks off the edge of the hole and lands on the storey below
		var goal: Vector3 = nav.nodes[pick.m].pos
		bot.actor.teleport(nav.nodes[pick.a].pos)
		bot.state = "patrol"
		bot.target = null
		bot._think_at = 99.0
		bot._has_goal = false
		bot._set_goal(goal)
		var t1: float = g.time
		var down := false
		while g.time - t1 < 6.0:
			bot._think_at = 99.0
			bot.state = "patrol"
			bot.target = null
			if bot.actor.pos.y < goal.y + 0.5 and bot.actor.grounded:
				down = true
				break
			await tree.process_frame
		print("[destruct] bot dropped through the hole: %s" % down)
		if not down:
			bad += 1
	# the Wrecking Rush doesn't dig through the floor it charges over
	var rushed := -1
	for q in D.pieces:
		if q.floor and not q.broken:
			rushed = q.id
			break
	if rushed >= 0:
		var rq: Dictionary = D.pieces[rushed]
		var hp0: float = rq.hp
		pa.teleport(Vector3((rq.mn.x + rq.mx.x) / 2, rq.mx.y, (rq.mn.z + rq.mx.z) / 2))
		pa.rush_dir = Vector3.FORWARD
		pa.rush_smash_at = 0.0
		g.combat.rush_tick(pa)
		if D.pieces[rushed].hp < hp0:
			print("[destruct] FAIL: Wrecking Rush damaged the floor under it")
			bad += 1
	return bad


static func _length(nav: NavGraph, route: Array) -> float:
	if route.is_empty():
		return INF
	var d := 0.0
	for i in range(1, route.size()):
		d += (nav.nodes[route[i - 1]].pos as Vector3).distance_to(nav.nodes[route[i]].pos)
	return d


## Stand 3 m in front of the piece (on the side with open air) and fire one shot at its middle.
static func _shoot_at(g, pa: Actor, id: int, wid: String) -> bool:
	var D: Destruction = g.destruction
	var p: Dictionary = D.pieces[id]
	var c: Vector3 = (p.mn + p.mx) / 2
	var ext: Vector3 = p.mx - p.mn
	var thin := Vector3.RIGHT if ext.x < ext.z else Vector3.BACK
	for side in [thin, -thin]:
		var eye: Vector3 = c + side * 3.0
		var h: Dictionary = g.phys.raycast(eye, -side, 3.5)
		if h.is_empty() or D.piece_of(h.collider) != id:
			continue
		pa.give_weapon(wid, 0)
		pa.slot = 0
		await g.get_tree().process_frame
		g.combat.fire(pa, pa.weapon(), eye, -side, eye, 0.0)
		await g.get_tree().process_frame
		return true
	return false
