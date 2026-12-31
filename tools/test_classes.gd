extends Node
## Dev tests for Light/Medium classes and the per-class loadout.
## Run: sh tools/test_classes.sh   -> prints "[test] N failures"

var failures := 0
var phys: Phys


class AudioStub extends RefCounted:
	func pickup(_k, _p, _l) -> void:
		pass


func _ready() -> void:
	await _run()
	print("[test] %d failures" % failures)
	get_tree().quit(failures)


func check(cond: bool, label: String) -> void:
	if cond:
		print("ok   ", label)
	else:
		failures += 1
		print("FAIL ", label)


func _actor() -> Actor:
	return Actor.new(Chars.CHARACTERS["captainClick"], false, phys)


func _run() -> void:
	phys = Phys.new()
	add_child(phys)
	var L: Dictionary = Cfg.CLASSES.light
	var M: Dictionary = Cfg.CLASSES.medium
	var H: Dictionary = Cfg.CLASSES.heavy
	check(Cfg.CLASS_ORDER == ["light", "medium", "heavy"]
		and L.guns == ["rapidRascal", "bubbleBlaster", "thunderspring", "plungerBow", "plasti9", "tumbleweed", "slipstream", "throwingKnives", "yoyo", "fireworks"]
		and M.guns == ["popcornPopper", "jackBlaster", "atm", "ranger", "repeater", "pike", "starlightZapper", "brickbreaker", "mortar"]
		and H.guns == ["foamFury", "walloper", "crayonCannon", "sizzler", "harpoon", "slingshot", "slugger", "roaster", "clockwork", "gumballer"]
		and L.abilities == ["dash", "grapple", "rewind"] and M.abilities == ["shield", "cloak", "vortex", "burst"] and H.abilities == ["winch", "hide", "rush"]
		and L.gadgets == ["glitchJug", "portal", "fragGrenade", "flashbang", "launchPad", "smokeBomb", "motionSensor", "vanishBomb", "stinkBomb", "sonarBall"]
		and M.gadgets == ["turret", "healthInfuser", "explosiveMine", "pyroGrenade", "foamCanister", "airBlaster", "bugZapper", "pocketZip", "stinkBomb", "sonarBall"]
		and H.gadgets == ["pyroMine", "glitchMine", "stickyBomb", "barricade", "remoteCharge", "bottleRocket", "melter", "floatCube", "stinkBomb", "sonarBall"]
		and L.melees == ["sword", "knife"] and M.melees == ["spear", "riotShield", "foxLamp"] and H.melees == ["pickaxe", "dualBlades"]
		and L.health == 110.0 and M.health == 160.0 and H.health == 200.0 and L.speed == 1.1 and M.speed == 0.9 and H.speed == 0.8, "class_tables_match_spec")
	check(not L.abilities.has("cloak") and not M.abilities.has("dash") and not M.abilities.has("grapple") and not M.gadgets.has("fragGrenade") and not L.gadgets.has("pyroGrenade") and not H.abilities.has("dash"), "classes_keep_their_own_tools")
	var one := true
	for wid in Cfg.WEAPON_ORDER:
		one = one and int(L.guns.has(wid)) + int(M.guns.has(wid)) + int(H.guns.has(wid)) == 1
	for g in Cfg.GADGETS:
		if Cfg.GADGETS[g].get("ability", false):
			continue  # thrown by an ability, not carried
		one = one and int(L.gadgets.has(g)) + int(M.gadgets.has(g)) + int(H.gadgets.has(g)) == (3 if Cfg.SHARED_GADGETS.has(g) else 1)
	for c in [L, M, H]:
		one = one and c.gadgets.size() == 10
	one = one and Cfg.SHARED_GADGETS.size() == 2
	check(one and Cfg.class_of_gun("walloper") == "heavy" and Cfg.class_of_gun("foamFury") == "heavy" and Cfg.class_of_gun("starlightZapper") == "medium" and Cfg.class_of_gun("harpoon") == "heavy" and Cfg.class_of_gun("brickbreaker") == "medium" and Cfg.class_of_gun("plasti9") == "light" and Cfg.class_of_gun("pickaxe") == "heavy", "every_gun_and_gadget_in_exactly_one_class")
	# 1.12 save: a Medium with the Walloper and a Pyro Mine, a Light with Foam Fury and a Pyro Grenade
	var keep_l := str(Settings.get_v("loadouts"))
	var keep_c := str(Settings.get_v("class"))
	Settings.data.loadouts = JSON.stringify({"light": {"gun": "foamFury", "abilities": ["dash"], "gadget": "pyroGrenade"}, "medium": {"gun": "walloper", "abilities": ["cloak"], "gadget": "pyroMine"}})
	Settings.data.class = "medium"
	var d := Loadout._data()
	check(d.has("heavy") and d.heavy.gun == "walloper" and d.heavy.gadget == "pyroMine" and d.medium.gun == "jackBlaster" and d.medium.gadget == "pyroGrenade" and d.light.gun == "plasti9" and d.light.gadget == "fragGrenade" and str(Settings.get_v("class")) == "heavy", "old_loadouts_follow_their_weapons")
	Settings.data.loadouts = keep_l
	Settings.data.class = keep_c

	# the free starting playstyle: once per class, unlocks all of it, equips it, leaves your class alone
	var keep_owned: Dictionary = Progress.owned.duplicate()
	var keep_started: Dictionary = Progress.started.duplicate()
	var keep_scopes := str(Settings.get_v("scopes"))
	Progress.owned = {}
	for id in Progress.starters():
		Progress.owned[id] = true
	Progress.started = {}
	Loadout.set_cls("light")
	var trick: Dictionary = Loadout.PLAYSTYLES.heavy[0]
	var got := Loadout.claim_start("heavy", trick)
	check(got and Progress.owns("walloper") and Loadout.missing(trick).is_empty() and Loadout.gun("heavy") == "walloper" and Loadout.abilities("heavy")[0] == "rush" and Loadout.gadget_pair("heavy") == ["melter", "stickyBomb"] and Loadout.cls() == "light", "free_starting_playstyle_unlocks_and_equips")
	check(not Loadout.claim_start("heavy", Loadout.PLAYSTYLES.heavy[2]) and not Progress.owns("harpoon") and Loadout.free_start("medium"), "one_free_playstyle_per_class")
	Progress.owned = keep_owned
	Progress.started = keep_started
	Progress._save()
	Settings.set_v("loadouts", keep_l)
	Settings.set_v("class", keep_c)
	Settings.set_v("scopes", keep_scopes)

	var a := _actor()
	a.set_class("medium")
	check(a.cls == "medium" and a.max_health == 160.0 and a.health == 160.0 and a.class_speed == 0.9, "set_class_sets_health_and_speed")
	a.alive = true
	a.health = 120
	a.last_damage_at = -100
	for i in 600:
		a.tick(0.05, 0.0)
	var regen_ok := a.health == 160.0
	a.health = 120
	var pk := Pickups.new([], Effects.new(), AudioStub.new(), Emitter.new())
	var item := {"kind": "health", "pos": Vector3.ZERO, "color": "#fff", "available": true, "respawnAt": 0.0}
	var can := pk._can_use(item, a)
	pk._take(item, a, 0.0)
	check(regen_ok and can and a.health <= 160.0 and a.health > 120.0, "regen_and_pickup_cap_at_class_max")
	var b := _actor()
	b.set_class("light")
	check(b.revive_health() == 66.0 and a.revive_health() == 96.0, "revive_is_60_percent")
	# every class stays competitive in a straight duel (tools/balance.gd)
	# online rooms: the host's squad takes the open seats on the host's team
	var squad := [Squad.clean({"bot": "gearboxGus", "cls": "heavy"}), Squad.clean({"bot": "brickette"}), Squad.clean({})]
	for sm in ["tdm", "conquest", "duo"]:
		var seats: Array = Roster.build_seats(sm, [{"id": "x", "name": "Me"}], int(Modes.MODES[sm].botCount), squad)
		var mine := seats.filter(func(st): return st.team == 0 and st.has("pick"))
		var want := mini(Squad.mates_for(sm), 3)
		var ids := mine.map(func(st): return Roster.seat_bot(st))
		var ids_ok: bool = (want < 1 or ids.has("gearboxGus")) and (want < 2 or ids.has("brickette"))
		check(mine.size() == want and ids_ok, "squad_in_online_seats_" + sm)
		var all_ids := seats.map(func(st): return Roster.seat_bot(st)).filter(func(x): return x != "")
		var dup := false
		for x in all_ids:
			if all_ids.count(x) > 1:
				dup = true
		check(not dup, "no_repeated_toys_" + sm)
	var fails: Array = (load("res://tools/balance.gd") as GDScript).call("duel_failures")
	for f in fails:
		print("  ", f)
	check(fails.is_empty(), "classes_duel_evenly")
