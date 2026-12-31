extends Node
## Achievement rules (scripts/core/achievements.gd) on a fresh in-memory copy; never touches the save file.
## Run: sh tools/test_achievements.sh   -> prints "[test] N failures"

var failures := 0


func _ready() -> void:
	_run()
	print("[test] %d failures" % failures)
	get_tree().quit(failures)


func check(cond: bool, label: String) -> void:
	if cond:
		print("ok   ", label)
	else:
		failures += 1
		print("FAIL ", label)


func _fresh() -> Node:
	var a: Node = (load("res://scripts/core/achievements.gd") as GDScript).new()
	a.dry = true
	return a


func _run() -> void:
	var ids := {}
	var xp := 0
	for d in Achievements.LIST:
		check(not ids.has(d.id), "unique id " + d.id)
		ids[d.id] = true
		check(RegEx.create_from_string("^[a-z0-9_]{1,64}$").search(d.id) != null, "Epic-safe id " + d.id)
		check(d.name.length() <= 50 and d.desc.length() <= 200, "name/description length " + d.id)
		xp += int(d.xp)
	check(xp == 1000, "XP adds up to 1000 (got %d)" % xp)

	var a := _fresh()
	var got: Array = []
	a.unlocked.connect(func(d): got.append(d.id))
	a.on_pop("plasti9", false, 10.0, 1)
	check(a.is_done("first_pop") and got == ["first_pop"], "first pop unlocks with a toast")
	a.on_pop("plasti9", true, 55.0, 5)
	check(a.is_done("long_shot") and a.is_done("streak_5") and not a.is_done("streak_10"), "long shot + 5 streak")
	a.on_pop("plasti9", true, 49.0, 10)
	check(a.is_done("streak_10"), "10 streak")
	for i in 24:
		a.on_pop("sword", false, 2.0, 1)
	check(not a.is_done("melee_25") and a.count("melee") == 24, "24 melee pops not yet")
	a.on_pop("spear", false, 2.0, 1)
	check(a.is_done("melee_25"), "25 melee pops")
	for i in 10:
		a.on_pop("fragGrenade", false, 8.0, 1)
	check(a.is_done("gadgets_10"), "10 gadget pops")
	a.on_pop("ironHide", false, 8.0, 1)
	check(a.is_done("iron_reflect"), "Iron Hide reflection pop")
	check(a.count("pops") == 39 and a.count("headshots") == 2, "pops and headshots counted")
	check(a.progress_of(Achievements.def("pops_100")) == {"have": 39, "goal": 100}, "progress for pops_100")

	var h := _fresh()
	for i in 12:
		h.on_pop("sword", false, 2.0, i + 4, "thrust" if i < 11 else "")
	check(h.is_done("melee_match_12") and h.is_done("chain_4") and h.is_done("streak_15") and h.count("thrust") == 11, "melee match, chain, 15 streak, lunges counted")
	for w in Cfg.WEAPON_ORDER + Cfg.MELEE.keys():
		check(not h.is_done("arsenal"), "arsenal not before " + w)
		h.on_pop(w, false, 2.0, 1)
	check(h.is_done("arsenal"), "one of each")
	h.on_match_end({"won": true, "mode": "ffa", "map": "bedroom", "cls": "light", "difficulty": "hard", "kills": 26, "deaths": 0, "online": false})
	check(h.is_done("flawless_hard") and h.is_done("pops_25_match") and h.count("hard_wins") == 1, "flawless hard win, 25 pops")
	for w in Cfg.WEAPON_ORDER + Cfg.MELEE.keys():
		check(Progress.RARITY.has(w), "rarity for " + w)
	h.free()

	var b := _fresh()
	b.on_match_end({"won": true, "mode": "ffa", "map": "bedroom", "cls": "light", "difficulty": "hard", "kills": 6, "deaths": 0, "online": false})
	check(b.is_done("first_win") and b.is_done("hard_win") and b.is_done("untouchable"), "hard flawless win")
	check(not b.is_done("online_match"), "offline match isn't online")
	b.on_match_end({"won": true, "mode": "tdm", "map": "rome", "cls": "medium", "difficulty": "hard", "kills": 2, "deaths": 1, "online": true})
	check(b.is_done("online_match"), "online match")
	b.on_match_end({"won": true, "mode": "takeover", "map": "toycity", "cls": "heavy", "difficulty": "normal", "kills": 2, "deaths": 1, "online": false})
	check(b.is_done("all_classes") and not b.is_done("all_modes") and not b.is_done("all_maps"), "all classes, not all modes/maps yet")
	b.on_match_end({"won": false, "mode": "conquest", "map": "valley", "cls": "heavy", "difficulty": "normal", "kills": 2, "deaths": 1, "online": false})
	check(not b.is_done("all_maps"), "Grand Tour still needs Lantern Hills")
	b.on_match_end({"won": false, "mode": "conquest", "map": "lantern", "cls": "heavy", "difficulty": "normal", "kills": 0, "deaths": 0, "online": false})
	check(not b.is_done("all_maps"), "Grand Tour still needs Crossroads")
	b.on_match_end({"won": false, "mode": "conquest", "map": "crossroads", "cls": "heavy", "difficulty": "normal", "kills": 0, "deaths": 0, "online": false})
	check(b.is_done("all_maps") and not b.is_done("all_modes"), "all maps; a lost conquest doesn't finish all modes")
	b.on_match_end({"won": true, "mode": "conquest", "map": "valley", "cls": "heavy", "difficulty": "normal", "kills": 2, "deaths": 1, "online": false})
	check(b.is_done("all_modes") and b.count("wins") == 4 and b.count("matches") == 7, "all modes, wins and matches")
	var n: int = b.unlocked_ids().size()
	b.unlock("first_win")
	check(b.unlocked_ids().size() == n, "unlocking twice is a no-op")
	b.unlock("not_a_real_one")
	check(b.unlocked_ids().size() == n, "unknown ids are ignored")
	a.free()
	b.free()
