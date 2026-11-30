class_name BuildTest
extends RefCounted
## Dev check (--screen=buildtest [--shots=dir]): in Training, get wood out and build each piece with the real keys
## and fire button; check the cost, that pieces grow to full health, block you, can be walked up (stairs) and break
## under fire. Pictures with --shots: the ghost preview and a little fort.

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
	var pa: Actor = g.player.actor
	var B: Building = g.building
	var bad := 0
	for o in g.actors:
		if o != pa:
			o.teleport(Vector3(30, 0.3, 30))
	pa.mats.wood = 200
	pa.mats.brick = 100
	pa.teleport(Vector3(0, 0.3, 16))
	pa.yaw = 0
	pa.pitch = -0.1
	for i in 10:
		await tree.process_frame
	var press := func(act: String) -> void:
		var k: String = Binds.kb[act][0]
		g.input._pressed[k] = true
		g.input._down[k] = true
	var fk: String = Binds.kb["fire"][0]
	# Z: wall, out comes the wood; the ghost shows, fire places it
	press.call("build_wall")
	for i in 3:
		await tree.process_frame
	print("[build] Z -> slot %d (wood), piece %s, ghost key %s ok %s" % [pa.hand, pa.build_kind, str(g.player.build_key), g.player.build_ok])
	if pa.hand != 2 or pa.build_kind != "wall" or not g.player.build_ok:
		bad += 1
	if shots != "":
		g._shot(shots.path_join("build_ghost.png"))
	var w0: int = pa.mats.wood
	g.input._pressed[fk] = true
	g.input._down[fk] = true
	await tree.process_frame
	g.input._down.erase(fk)
	await tree.process_frame
	var wall_id := -1
	for id in B.pieces:
		if B.pieces[id].kind == "wall":
			wall_id = id
	print("[build] wall placed %s, wood %d -> %d" % [wall_id >= 0, w0, pa.mats.wood])
	if wall_id < 0 or w0 - pa.mats.wood != Building.COST:
		bad += 1
	# grows to full health in about a second (wood)
	var t0: float = g.time
	while g.time - t0 < 1.2:
		await tree.process_frame
	print("[build] wood wall health after 1.2 s: %.0f / %.0f" % [B.pieces[wall_id].hp, B.pieces[wall_id].max])
	if B.pieces[wall_id].hp < 149:
		bad += 1
	# it stops you: walk into it for a second
	var line_z: float = (B.pieces[wall_id].node as Node3D).position.z
	var fwd: String = Binds.kb["forward"][0]
	t0 = g.time
	while g.time - t0 < 1.0:
		g.input._down[fwd] = true
		await tree.process_frame
	g.input._down.erase(fwd)
	print("[build] walked into the wall: stopped at z %.2f, wall at %.2f" % [pa.pos.z, line_z])
	if pa.pos.z < line_z:
		bad += 1
	# bullets break it (150 health: two 85s from the host's own authority)
	var body: StaticBody3D = B.pieces[wall_id].body
	g.combat._hit_piece({"collider": body, "point": body.global_position, "normal": Vector3.BACK}, 85)
	g.combat._hit_piece({"collider": body, "point": body.global_position, "normal": Vector3.BACK}, 85)
	print("[build] two 85-damage hits: wall gone %s" % (not B.pieces.has(wall_id)))
	if B.pieces.has(wall_id):
		bad += 1
	# C: stairs ahead (standing mid-cell, not on a grid line), then walk up them
	pa.teleport(Vector3(Building.S * 0.5, 0.3, 16))
	pa.yaw = 0
	pa.pitch = -0.1
	await tree.process_frame
	press.call("build_stairs")
	await tree.process_frame
	g.input._pressed[fk] = true
	g.input._down[fk] = true
	await tree.process_frame
	g.input._down.erase(fk)
	for i in 70:
		await tree.process_frame
	var ground := pa.pos.y
	var top := pa.pos.y
	t0 = g.time
	while g.time - t0 < 2.0:
		g.input._down[fwd] = true
		await tree.process_frame
		top = maxf(top, pa.pos.y)

	g.input._down.erase(fwd)
	print("[build] walked up the stairs to %.2f m (a storey is %.1f m)" % [top - ground, Building.H])
	if top - ground < Building.H * 0.9:
		bad += 1
	# X floor, V roof, and a brick wall from slot 4
	B.clear()
	pa.teleport(Vector3(0, 0.3, 16))
	pa.yaw = 0
	await tree.process_frame
	var placed := {}
	for e in [["build_floor", 2], ["build_roof", 2], ["build_wall", 3]]:
		if e[1] == 3:
			press.call("slot4")
			await tree.process_frame
		press.call(e[0])
		await tree.process_frame
		g.input._pressed[fk] = true
		g.input._down[fk] = true
		await tree.process_frame
		g.input._down.erase(fk)
		for i in 20:
			await tree.process_frame
	for id in B.pieces:
		placed[B.pieces[id].kind + ":" + B.pieces[id].mat] = true
	print("[build] floor, roof and a brick wall placed: %s" % str(placed.keys()))
	if not (placed.has("floor:wood") and placed.has("roof:wood") and placed.has("wall:brick")):
		bad += 1
	for id in B.pieces:
		if B.pieces[id].mat == "brick":
			print("[build] brick wall full health %.0f" % B.pieces[id].max)
	if shots != "":
		# a little fort to look at
		B.clear()
		for k in [["floor", 0, 1, 4, 0], ["wall", 0, 0, 4, 0], ["wall", 1, 0, 4, 1], ["wall", 0, 0, 5, 0], ["stairs", -1, 0, 4, 1], ["roof", 0, 1, 4, 0], ["wall", 0, 1, 4, 0]]:
			B.place(k, "wood" if k[2] == 0 else "brick")
		pa.teleport(Vector3(-4, 0.3, 19))
		pa.yaw = 0.25
		pa.pitch = 0.05
		g.player.set_hand(0, g.time)
		for i in 150:
			await tree.process_frame
		g._shot(shots.path_join("build_fort.png"))
	print("[build] %d failures" % bad)
	tree.quit(bad)
