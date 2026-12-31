extends Node
## Achievements (autoload "Achievements"). Kept per account like Progress (guest uses the plain key) and
## mirrored to Epic when the player is signed in (Epic.unlock). The ids below are the Epic achievement ids:
## docs/epic-store.md lists them with names, descriptions and XP for the Developer Portal, and
## tools/achievement_icons.py draws their icons.
## Training Range pops never count, and automated test runs (--autotest / --screen) keep it all in memory
## (nothing saved, nothing sent to Epic).

## a new achievement was earned: {id, name, desc, xp}
signal unlocked(def: Dictionary)

const KEY := "toybox-mayhem.achievements.v1"

## counter achievements: "count" names the counter, "goal" the target. Others are unlocked by name in code.
const LIST := [
	{"id": "take_two", "name": "Truth Be Told", "desc": "Craft the Scroll and sail from Brookhollow.", "xp": 10},
	{"id": "express_service", "name": "Market Watch", "desc": "Evacuate the Bedroom market.", "xp": 10},
	{"id": "counterweight", "name": "Under the Sand", "desc": "Free Duchess Dazzle and recover the keystone.", "xp": 10},
	{"id": "every_single_one", "name": "No One Left Behind", "desc": "Bring the convoy home.", "xp": 10},
	{"id": "house_lights", "name": "City Lights", "desc": "Rebuild Toy City in chapter 6 of Fallen City.", "xp": 20},
	{"id": "lantern_lights", "name": "Lanterns Over the Hills", "desc": "Turn the last beacon around at the Lantern Festival.", "xp": 10},
	{"id": "false_city", "name": "Nobody's Home", "desc": "Break the picture and bring forty toys out of Restored Reels.", "xp": 10},
	{"id": "first_snow", "name": "Leave a Light On", "desc": "Put out the Lamplighter.", "xp": 20},
	{"id": "the_recall", "name": "Damaged Goods", "desc": "Get everyone out of Toy City on somebody else's train.", "xp": 10},
	{"id": "rug_war", "name": "This Is the Bedroom", "desc": "Knock down the fort on the rug.", "xp": 10},
	{"id": "scorched_valley", "name": "Mind the Hammer", "desc": "Stop the Stamper in Brookhollow.", "xp": 10},
	{"id": "return_to_sender", "name": "The First Scratch", "desc": "Finish Fallen City.", "xp": 30},
	{"id":"three_knocks", "name":"Against the Clock", "desc":"Survive the Toy City shower.", "xp":10},
	{"id":"cheap_seats", "name":"Thread the Needle", "desc":"Reach Brookhollow through the woods.", "xp":10},
	{"id": "first_pop", "name": "First Pop", "desc": "Pop your first toy.", "xp": 10, "count": "pops", "goal": 1},
	{"id": "pops_100", "name": "Toy Breaker", "desc": "Pop 100 toys.", "xp": 20, "count": "pops", "goal": 100},
	{"id": "pops_1000", "name": "Toybox Terror", "desc": "Pop 1,000 toys.", "xp": 30, "count": "pops", "goal": 1000},
	{"id": "headshots_50", "name": "Button Eyes", "desc": "Pop 50 toys with headshots.", "xp": 30, "count": "headshots", "goal": 50},
	{"id": "streak_5", "name": "On a Roll", "desc": "Pop 5 toys in a row without being popped.", "xp": 15},
	{"id": "streak_10", "name": "Unstoppable", "desc": "Pop 10 toys in a row without being popped.", "xp": 30},
	{"id": "first_win", "name": "Top of the Toybox", "desc": "Win a match.", "xp": 15, "count": "wins", "goal": 1},
	{"id": "wins_25", "name": "Playroom Champion", "desc": "Win 25 matches.", "xp": 20, "count": "wins", "goal": 25},
	{"id": "hard_win", "name": "Grown-Up Mode", "desc": "Win a match on Hard.", "xp": 20},
	{"id": "all_modes", "name": "Every Game in the Box", "desc": "Win a match in Free-for-All, Team Deathmatch, Toy Box Takeover and Conquest.", "xp": 30, "set": "modes_won"},
	{"id": "all_maps", "name": "Grand Tour", "desc": "Finish a match on every map.", "xp": 30, "set": "maps_done"},
	{"id": "all_classes", "name": "Dress-Up Box", "desc": "Finish a match as a Light, a Medium and a Heavy.", "xp": 20, "set": "classes_done"},
	{"id": "untouchable", "name": "Untouchable", "desc": "Win a match with at least 5 pops without being popped once.", "xp": 30},
	{"id": "medic", "name": "Patch-Up Pal", "desc": "Revive 25 teammates.", "xp": 20, "count": "revives", "goal": 25},
	{"id": "melee_25", "name": "Close Quarters", "desc": "Pop 25 toys with a melee weapon.", "xp": 20, "count": "melee", "goal": 25},
	{"id": "gadgets_10", "name": "Gadgeteer", "desc": "Pop 10 toys with gadgets.", "xp": 20, "count": "gadget", "goal": 10},
	{"id": "iron_reflect", "name": "Bounce It Back", "desc": "Pop a toy with its own hit while Iron Hide is up.", "xp": 20},
	{"id": "harpoon_20", "name": "Reeled In", "desc": "Pop 20 toys with the Harpooner.", "xp": 20, "count": "harpoon", "goal": 20},
	{"id": "long_shot", "name": "Long Shot", "desc": "Pop a toy with a headshot from 50 m away or more.", "xp": 30},
	{"id": "zips_50", "name": "Cable Car", "desc": "Ride 50 ziplines.", "xp": 20, "count": "zips", "goal": 50},
	{"id": "all_blasters", "name": "Collector", "desc": "Unlock every blaster.", "xp": 30},
	{"id": "coins_10000", "name": "Piggy Bank", "desc": "Earn 10,000 coins.", "xp": 20},
	{"id": "online_match", "name": "Playdate", "desc": "Finish an online match.", "xp": 20},
	{"id": "matches_50", "name": "Regular", "desc": "Play 50 matches.", "xp": 20, "count": "matches", "goal": 50},
	# 3.7: the hard ones
	{"id": "pops_5000", "name": "Landfill", "desc": "Pop 5,000 toys.", "xp": 20, "count": "pops", "goal": 5000},
	{"id": "headshots_500", "name": "Loose Stitching", "desc": "Pop 500 toys with headshots.", "xp": 20, "count": "headshots", "goal": 500},
	{"id": "wins_100", "name": "Hall of Toys", "desc": "Win 100 matches.", "xp": 20, "count": "wins", "goal": 100},
	{"id": "hard_wins_25", "name": "Not a Toy", "desc": "Win 25 matches on Hard.", "xp": 20, "count": "hard_wins", "goal": 25},
	{"id": "streak_15", "name": "Do Not Disturb", "desc": "Pop 15 toys in a row without being popped.", "xp": 20},
	{"id": "flawless_hard", "name": "Mint in Box", "desc": "Win on Hard with 10 pops or more without being popped once.", "xp": 20},
	{"id": "pops_25_match", "name": "Empty the Box", "desc": "Pop 25 toys in one match.", "xp": 20},
	{"id": "chain_4", "name": "Chain Reaction", "desc": "Pop 4 toys within 6 seconds.", "xp": 20},
	{"id": "melee_match_12", "name": "Bring a Sword", "desc": "Pop 12 toys with melee weapons in one match.", "xp": 20},
	{"id": "long_shots_25", "name": "Across the Room", "desc": "Pop 25 toys with headshots from 50 m or more.", "xp": 20, "count": "long_shots", "goal": 25},
	{"id": "arsenal", "name": "One of Each", "desc": "Pop a toy with every blaster and every melee weapon.", "xp": 20, "set": "weapons_used"},
	{"id": "smash_25", "name": "Load-Bearing", "desc": "Pop 25 toys with the Pickaxe's smash.", "xp": 15, "count": "smash", "goal": 25},
	{"id": "lunge_25", "name": "Run Through", "desc": "Pop 25 toys with the Sword's lunge.", "xp": 15, "count": "thrust", "goal": 25},
	{"id": "fox_50", "name": "Nine Tails", "desc": "Pop 50 toys with the Fox Lamp.", "xp": 15, "count": "foxLamp", "goal": 50},
	{"id": "gumball_50", "name": "Sticky Situation", "desc": "Pop 50 toys with the Gumballer.", "xp": 15, "count": "gumballer", "goal": 50},
]
const SET_GOALS := {"modes_won": ["ffa", "tdm", "takeover", "conquest"], "classes_done": ["light", "medium", "heavy"]}

var done: Dictionary = {}  # id -> unix time unlocked
var counts: Dictionary = {}
var sets: Dictionary = {}  # name -> {item: true}
## earned since the last match started (the results screen lists them)
var recent: Array = []
## this match: melee pops, and when the last few pops were (ms)
var _match_melee := 0
var _chain: Array = []
var _ns := ""
var _off := false
## tests: keep everything in memory, never touch the save file
var dry := false


func _ready() -> void:
	_off = Epic._automated()
	Progress.changed.connect(_check_progress)
	_load()


static func def(id: String) -> Dictionary:
	for d in LIST:
		if d.id == id:
			return d
	return {}


func _key() -> String:
	return KEY + ":" + _ns if _ns != "" else KEY


func use_profile(ns: String) -> void:
	_ns = ns
	_load()


func _load() -> void:
	done = {}
	counts = {}
	sets = {}
	var s = Store.get_json(_key())
	if s is Dictionary:
		if s.get("done") is Dictionary:
			done = s.done
		if s.get("counts") is Dictionary:
			counts = s.counts
		if s.get("sets") is Dictionary:
			sets = s.sets
	else:
		# first time for this account: give credit for what its career record already shows
		var st: Dictionary = Settings.stats
		counts = {"pops": int(st.kills), "headshots": int(st.headshots), "wins": int(st.wins), "matches": int(st.matches)}
		if int(st.bestStreak) >= 5:
			done["streak_5"] = Time.get_unix_time_from_system()
		if int(st.bestStreak) >= 10:
			done["streak_10"] = Time.get_unix_time_from_system()
	_check_counts(true)
	_check_progress(true)


## Copy the current record to another account (an Epic profile's first sign-in).
func copy_to_profile(ns: String) -> void:
	if not _off:
		Store.set_json(KEY + ":" + ns, {"done": done, "counts": counts, "sets": sets})


func _save() -> void:
	if _off or dry:
		return
	Store.set_json(_key(), {"done": done, "counts": counts, "sets": sets})


func is_done(id: String) -> bool:
	return done.has(id)


func unlocked_ids() -> Array:
	return done.keys()


func count(name: String) -> int:
	return int(counts.get(name, 0))


## {have, goal} for the progress bar on the achievements screen ({} when it isn't a counted one).
func progress_of(d: Dictionary) -> Dictionary:
	if d.has("count"):
		return {"have": mini(count(d.count), d.goal), "goal": d.goal}
	if d.has("set"):
		var goal := _set_goal(d.set)
		var have := 0
		var s: Dictionary = sets.get(d.set, {})
		for k in goal:
			if s.has(k):
				have += 1
		return {"have": have, "goal": goal.size()}
	if d.id == "coins_10000":
		return {"have": mini(Progress.earned_total, 10000), "goal": 10000}
	if d.id == "all_blasters":
		return {"have": Progress.blaster_count(), "goal": Cfg.WEAPON_ORDER.size()}
	return {}


static func _set_goal(name: String) -> Array:
	return Maps.MAP_ORDER if name == "maps_done" else Cfg.WEAPON_ORDER + Cfg.MELEE.keys() if name == "weapons_used" else SET_GOALS[name]


## Unlock one achievement (no-op if it's already done). quiet = no toast (loading an old record).
func unlock(id: String, quiet := false) -> void:
	if done.has(id) or def(id).is_empty():
		return
	done[id] = Time.get_unix_time_from_system()
	_save()
	Epic.unlock([id])
	if not quiet:
		recent.append(id)
		unlocked.emit(def(id))


func add(name: String, n := 1) -> void:
	if n <= 0:
		return
	counts[name] = count(name) + n
	_check_counts()
	_save()


func _mark(set_name: String, item: String) -> void:
	var s: Dictionary = sets.get(set_name, {})
	if s.has(item):
		return
	s[item] = true
	sets[set_name] = s
	var all := true
	for k in _set_goal(set_name):
		if not s.has(k):
			all = false
	if all:
		unlock({"modes_won": "all_modes", "maps_done": "all_maps", "classes_done": "all_classes", "weapons_used": "arsenal"}[set_name])


func _check_counts(quiet := false) -> void:
	for d in LIST:
		if d.has("count") and not done.has(d.id) and count(d.count) >= d.goal:
			unlock(d.id, quiet)


func _check_progress(quiet := false) -> void:
	if Progress.earned_total >= 10000:
		unlock("coins_10000", quiet)
	if Progress.blaster_count() >= Cfg.WEAPON_ORDER.size():
		unlock("all_blasters", quiet)


# ------------------------------------------------------------------ game hooks
func match_started() -> void:
	recent.clear()
	_match_melee = 0
	_chain.clear()


## The player popped someone (not in the Training Range). dist = metres to the victim.
## move = the melee move it was done with ("thrust", "smash" or "").
func on_pop(weapon: String, head: bool, dist: float, streak: int, move := "") -> void:
	add("pops")
	var used := "dualBlades" if weapon == "lunge" else weapon
	if Cfg.WEAPONS.has(used) or Cfg.MELEE.has(used):
		_mark("weapons_used", used)
	if weapon in ["gumballer", "foxLamp"]:
		add(weapon)
	if Cfg.MELEE.has(used):
		_match_melee += 1
		if _match_melee >= 12:
			unlock("melee_match_12")
		if move != "":
			add(move)
	var t := Time.get_ticks_msec()
	_chain.append(t)
	_chain = _chain.filter(func(x): return t - x <= 6000)
	if _chain.size() >= 4:
		unlock("chain_4")
	if streak >= 15:
		unlock("streak_15")
	if head:
		add("headshots")
		if dist >= 50.0:
			unlock("long_shot")
			add("long_shots")
	if Cfg.MELEE.has(weapon):
		add("melee")
	elif Cfg.GADGETS.has(weapon):
		add("gadget")
	elif weapon == "harpoon":
		add("harpoon")
	elif weapon == "ironHide":
		unlock("iron_reflect")
	if streak >= 5:
		unlock("streak_5")
	if streak >= 10:
		unlock("streak_10")


## r: {won, mode, map, cls, difficulty, kills, deaths, online}
func on_match_end(r: Dictionary) -> void:
	add("matches")
	_mark("maps_done", r.map)
	if r.cls != "":
		_mark("classes_done", r.cls)
	if r.online:
		unlock("online_match")
	if r.kills >= 25:
		unlock("pops_25_match")
	if r.won:
		add("wins")
		_mark("modes_won", r.mode)
		if r.difficulty == "hard" and not r.online:
			unlock("hard_win")
			add("hard_wins")
			if r.deaths == 0 and r.kills >= 10:
				unlock("flawless_hard")
		if r.deaths == 0 and r.kills >= 5:
			unlock("untouchable")
	_save()
