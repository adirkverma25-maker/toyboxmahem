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
	{"id": "pops_100", "name": "Toy Breaker", "desc": "Pop 100 toys.", "xp": 30, "count": "pops", "goal": 100},
	{"id": "pops_1000", "name": "Toybox Terror", "desc": "Pop 1,000 toys.", "xp": 50, "count": "pops", "goal": 1000},
	{"id": "headshots_50", "name": "Button Eyes", "desc": "Pop 50 toys with headshots.", "xp": 40, "count": "headshots", "goal": 50},
	{"id": "streak_5", "name": "On a Roll", "desc": "Pop 5 toys in a row without being popped.", "xp": 20},
	{"id": "streak_10", "name": "Unstoppable", "desc": "Pop 10 toys in a row without being popped.", "xp": 50},
	{"id": "first_win", "name": "Top of the Toybox", "desc": "Win a match.", "xp": 20, "count": "wins", "goal": 1},
	{"id": "wins_25", "name": "Playroom Champion", "desc": "Win 25 matches.", "xp": 30, "count": "wins", "goal": 25},
	{"id": "hard_win", "name": "Grown-Up Mode", "desc": "Win a match on Hard.", "xp": 30},
	{"id": "all_modes", "name": "Every Game in the Box", "desc": "Win a match in Free-for-All, Team Deathmatch, Toy Box Takeover and Conquest.", "xp": 50, "set": "modes_won"},
	{"id": "all_maps", "name": "Grand Tour", "desc": "Finish a match on every map.", "xp": 40, "set": "maps_done"},
	{"id": "all_classes", "name": "Dress-Up Box", "desc": "Finish a match as a Light, a Medium and a Heavy.", "xp": 30, "set": "classes_done"},
	{"id": "untouchable", "name": "Untouchable", "desc": "Win a match with at least 5 pops without being popped once.", "xp": 50},
	{"id": "medic", "name": "Patch-Up Pal", "desc": "Revive 25 teammates.", "xp": 30, "count": "revives", "goal": 25},
	{"id": "melee_25", "name": "Close Quarters", "desc": "Pop 25 toys with a melee weapon.", "xp": 30, "count": "melee", "goal": 25},
	{"id": "gadgets_10", "name": "Gadgeteer", "desc": "Pop 10 toys with gadgets.", "xp": 30, "count": "gadget", "goal": 10},
	{"id": "iron_reflect", "name": "Bounce It Back", "desc": "Pop a toy with its own hit while Iron Hide is up.", "xp": 30},
	{"id": "harpoon_20", "name": "Reeled In", "desc": "Pop 20 toys with the Harpooner.", "xp": 30, "count": "harpoon", "goal": 20},
	{"id": "long_shot", "name": "Long Shot", "desc": "Pop a toy with a headshot from 50 m away or more.", "xp": 50},
	{"id": "zips_50", "name": "Cable Car", "desc": "Ride 50 ziplines.", "xp": 30, "count": "zips", "goal": 50},
	{"id": "all_blasters", "name": "Collector", "desc": "Unlock every blaster.", "xp": 50},
	{"id": "coins_10000", "name": "Piggy Bank", "desc": "Earn 10,000 coins.", "xp": 30},
	{"id": "online_match", "name": "Playdate", "desc": "Finish an online match.", "xp": 30},
	{"id": "matches_50", "name": "Regular", "desc": "Play 50 matches.", "xp": 30, "count": "matches", "goal": 50},
]
const SET_GOALS := {"modes_won": ["ffa", "tdm", "takeover", "conquest"], "classes_done": ["light", "medium", "heavy"]}

var done: Dictionary = {}  # id -> unix time unlocked
var counts: Dictionary = {}
var sets: Dictionary = {}  # name -> {item: true}
## earned since the last match started (the results screen lists them)
var recent: Array = []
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
	return Maps.MAP_ORDER if name == "maps_done" else SET_GOALS[name]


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
		unlock({"modes_won": "all_modes", "maps_done": "all_maps", "classes_done": "all_classes"}[set_name])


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


## The player popped someone (not in the Training Range). dist = metres to the victim.
func on_pop(weapon: String, head: bool, dist: float, streak: int) -> void:
	add("pops")
	if head:
		add("headshots")
		if dist >= 50.0:
			unlock("long_shot")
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
	if r.won:
		add("wins")
		_mark("modes_won", r.mode)
		if r.difficulty == "hard" and not r.online:
			unlock("hard_win")
		if r.deaths == 0 and r.kills >= 5:
			unlock("untouchable")
	_save()
