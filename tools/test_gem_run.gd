extends Node
## godot --headless res://tools/test_gem_run.tscn
var failures := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", label)


func _ready() -> void:
	var phys := Phys.new()
	add_child(phys)
	await get_tree().physics_frame
	var a := Actor.new(Chars.CHARACTERS.captainClick, false, phys)
	var b := Actor.new(Chars.CHARACTERS.blockhead, false, phys)
	a.team = 0
	b.team = 1
	var players := [a, b]
	var m := Match.new(phys, [])
	m.set_mode("gemrun")
	m.reset(0)
	m.phase = "playing"
	check(Squad.mates_for("gemrun") == 2 and Roster.toy_cap("gemrun") == 12, "four squads of three")
	check(Progress.owns("atm") and Progress.owns("plasti9") and Progress.owns("foamFury") and Progress.starters().size() == 3, "one free gun per class")
	var atm: Dictionary = Cfg.WEAPONS.atm
	var brick: Dictionary = Cfg.WEAPONS.brickbreaker
	check(brick.damage > atm.damage and brick.magSize < atm.magSize and brick.rpm < atm.rpm, "distinct medium rifles")
	var run := m.gem
	a.teleport(run.pos)
	b.teleport(run.pos)
	run.tick(4, players)
	check(run.contested and run.stage == "vault", "contested vault")
	b.teleport(run.bank)
	run.tick(3, players)
	run.tick(0.1, players)
	check(run.carrier == a and run.target(a) == run.bank, "open and carry")
	var remote := Match.new(phys, [])
	remote.set_mode("gemrun")
	remote.reset(0)
	var packet = JSON.parse_string(JSON.stringify(Snapshot.pack_match(m, players, Modes.HILL_SITES)))
	Snapshot.unpack_match_into(packet, remote, players, Modes.HILL_SITES)
	check(remote.gem.carrier == a and remote.gem.bank.distance_to(run.bank) < 0.02, "guest sees carrier and bank")
	run.release(a, true)
	run.tick(0.1, players)
	check(run.pos.y < a.eye_pos().y and run.pos.x == a.pos.x and run.pos.z == a.pos.z, "drop at feet")
	# Keep this test independent of map collision geometry.
	run = GemRun.new(phys, a.pos, run.bank)
	m.gem = run
	run.tick(3, players)
	run.tick(0.1, players)
	run.release(b)
	check(run.carrier == a, "non-carrier cannot throw")
	run.release(a)
	var start := run.pos
	run.tick(0.1, players)
	check(run.stage == "loose" and run.pos.distance_to(start) > 1, "throw")
	a.teleport(run.pos)
	for i in 4:
		run.tick(0.1, players)
		a.teleport(run.pos)
	run.tick(0.02, players)
	check(run.carrier == a, "pick up after throw")
	a.alive = false
	run.tick(0.1, players)
	check(run.stage == "loose" and run.carrier == null, "drop on elimination")
	a.alive = true
	run.tick(0.01, players)
	a.teleport(run.bank)
	run.tick(0.01, players)
	check(run.stage == "bank" and run.owner == 0, "deposit")
	run.tick(4, players)
	check(run.owner == 0 and run.contested, "contested bank")
	a.teleport(run.bank + Vector3.RIGHT * 10)
	run.tick(2, players)
	check(run.owner == 0 and run.challenger == 1, "partial steal cannot claim payout")
	run.tick(1.5, players)
	check(run.owner == 1 and run.remaining == 22.5, "steal without resetting deadline")
	m.update(22.5, players, 31)
	check(m.team_scores[1] == 10000 and m.gem != run, "paid once and rotated")
	m.gem.stage = "bank"
	m.gem.owner = 1
	m.time_left = 2
	var cues := m.update(3, players, 34)
	check(m.phase == "playing" and m.time_left == 0 and cues.has(m.gem.event("extra")), "overtime on active bank")
	check(not m.update(1, players, 35).has(m.gem.event("extra")), "overtime announced once")
	m.update(26, players, 61)
	check(m.winner_team == 1 and m.phase == "ended", "two payouts win")
	m.reset(0)
	m.phase = "playing"
	m.time_left = 0.1
	m.update(0.2, [], 1)
	check(m.phase == "ended" and m.winner_team == Modes.DRAW, "no overtime without a live bank")
	m.set_mode("tdm")
	m.reset(0)
	check(m.gem == null and m.team_scores.size() == 2, "switch modes cleanly")
	for id in ["atm", "fireworks", "brickbreaker"]:
		var ws := WeaponState.new(id)
		var model := WeaponModel.build(id)
		check(model.parts.has("mag") and model.parts.has("charge"), id + " animated parts")
		check(ws.pull_trigger(1, true, true, false) >= 1 and ws.start_reload(), id + " fire and reload")
		ws.update(4, 5)
		check(ws.mag == ws.cfg.magSize, id + " full")
		model.free()
	a.dispose()
	b.dispose()
	print("[gemrun] %d failures" % failures)
	get_tree().quit(failures)
