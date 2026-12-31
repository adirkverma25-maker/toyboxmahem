extends Node
## Coins and unlocks (port of src/core/Progress.ts). Autoload "Progress".
## Only the starter blasters are free: melee weapons, abilities, gadgets and scopes are bought too.
## Saved per account; the guest profile uses the plain key.

signal changed

## What each weapon costs to unlock. 0 = starter (always owned).
const WEAPON_PRICES := {
	## one free gun per class (2.0 Beta 16): Plasti-9, ATM, Foam Fury
	"plasti9": 0, "atm": 0, "foamFury": 0,
	"jackBlaster": 400,
	"bubbleBlaster": 300, "rapidRascal": 300,
	"brickbreaker": 600, "starlightZapper": 600,
	"crayonCannon": 800,
	"thunderspring": 1000, "plungerBow": 1000,
	"popcornPopper": 1500,
	"walloper": 1800,
	"sizzler": 700,
	"tumbleweed": 900,
	"slingshot": 600,
	"ranger": 1200,
	"harpoon": 1100,
	"repeater": 1400,
	"fireworks": 1300, "slugger": 1200, "slipstream": 1100, "throwingKnives": 1000,
	"roaster": 1500, "mortar": 1400, "yoyo": 1100, "clockwork": 1300, "pike": 1000, "gumballer": 1500,
}
## guns that used to be free starters (taken back once by `_load` unless a claimed playstyle gave them)
const OLD_STARTERS := ["jackBlaster"]
## Finishes use "skin:<id>" (Finishes.LIST). Other shop items are keyed "melee:<id>", "ability:<id>", "gadget:<id>" or "scope:<id>".
const MELEE_PRICE := 500
const ABILITY_PRICE := 400
const GADGET_PRICE := 300
## a scope is bought once and fits every blaster that takes it; each blaster's first sight is free
const SCOPE_PRICES := {"iron": 0, "spring": 0, "bare": 0, "dot": 150, "ring": 200, "x2": 250, "x4": 350, "x8": 500, "eagle": 200, "hawk": 300}
const TIER_COLORS := {"Common": "#cfd8dc", "Uncommon": "#7dff6b", "Rare": "#5ab8ff", "Epic": "#c77dff", "Legendary": "#ffd23f"}
## How rare each blaster and melee weapon is (3.7). A label and a colour; it changes nothing in a fight.
const RARITY := {
	"plasti9": "Common", "atm": "Common", "foamFury": "Common", "rapidRascal": "Common", "jackBlaster": "Common", "sword": "Common", "spear": "Common",
	"bubbleBlaster": "Uncommon", "brickbreaker": "Uncommon", "starlightZapper": "Uncommon", "sizzler": "Uncommon", "slingshot": "Uncommon", "pickaxe": "Uncommon", "knife": "Uncommon",
	"crayonCannon": "Rare", "tumbleweed": "Rare", "thunderspring": "Rare", "plungerBow": "Rare", "throwingKnives": "Rare", "pike": "Rare", "slipstream": "Rare", "harpoon": "Rare", "riotShield": "Rare",
	"yoyo": "Epic", "ranger": "Epic", "slugger": "Epic", "clockwork": "Epic", "repeater": "Epic", "mortar": "Epic", "popcornPopper": "Epic", "dualBlades": "Epic",
	"walloper": "Legendary", "roaster": "Legendary", "fireworks": "Legendary", "gumballer": "Legendary", "foxLamp": "Legendary",
}

## Coin rewards for one finished match.
const REWARDS := {
	"played": 25, "perPop": 10, "perHeadshot": 5, "perRevive": 15,
	"streak5": 25, "streak10": 50, "win": 75, "second": 40, "third": 20,
	"difficulty": {"easy": 0.75, "normal": 1.0, "hard": 1.35},
}

const KEY := "toybox-mayhem.progress.v1"

var coins := 0
var owned := {}
var started := {}  # class -> the playstyle taken as its free starting one
var earned_total := 0
var _ns := ""


static func starters() -> Array:
	return Cfg.WEAPON_ORDER.filter(func(id): return WEAPON_PRICES[id] == 0)


static func tier_of(id: String) -> String:
	return RARITY.get(id, "Common")


func _ready() -> void:
	_load()


func _key() -> String:
	return KEY + ":" + _ns if _ns != "" else KEY


## Switch to another account's progress ('' = guest).
func use_profile(ns: String) -> void:
	_ns = ns
	_load()
	changed.emit()


## Copy the current coins and unlocks to another account (an Epic profile's first sign-in).
func copy_to_profile(ns: String) -> void:
	Store.set_json(KEY + ":" + ns, {"coins": coins, "owned": owned.keys(), "earnedTotal": earned_total, "started": started})


func _load() -> void:
	coins = 0
	earned_total = 0
	owned = {}
	started = {}
	for id in starters():
		owned[id] = true
	var s = Store.get_json(_key())
	if s is Dictionary:
		if (s.get("coins") is float or s.get("coins") is int) and s.coins >= 0:
			coins = int(floor(s.coins))
		if s.get("earnedTotal") is float or s.get("earnedTotal") is int:
			earned_total = int(s.earnedTotal)
		for id in s.get("owned", []):
			id = str(id)
			for k in Loadout.SWAPPED:  # 3.5: same for the six gadgets that were replaced
				if id == "gadget:" + k: id = "gadget:" + Loadout.SWAPPED[k]
			if _known(id):
				owned[id] = true
		if not s.get("pikeBack", false) and owned.has("fireworks"):
			owned["pike"] = true  # 3.4 turned a bought Pike into Fireworks; 3.6 has both, so it is given back
		if s.get("started") is Dictionary:
			started = s.started
		if not s.get("oneStarter", false):
			# 2.0 Beta 16: one free gun per class. The old free extras go back in the shop, unless they came
			# with the free starting playstyle you picked
			var kept := {}
			for c in started:
				for st in Loadout.PLAYSTYLES.get(c, []):
					if st.id == started[c]:
						kept[st.gun] = true
			for id in OLD_STARTERS:
				if not kept.has(id):
					owned.erase(id)
			_save()


func _save() -> void:
	Store.set_json(_key(), {"coins": coins, "owned": owned.keys(), "earnedTotal": earned_total, "started": started, "oneStarter": true, "pikeBack": true})


## The key a thing is saved under: blasters by their id, melee weapons as "melee:<id>".
static func key_of(id: String) -> String:
	return "melee:" + id if Cfg.MELEE.has(id) else id


static func price(id: String) -> int:
	var k := key_of(id)
	if WEAPON_PRICES.has(k):
		return WEAPON_PRICES[k]
	var kind := k.get_slice(":", 0)
	if kind == "skin" and Finishes.LIST.has(k.substr(5)):
		return Finishes.LIST[k.substr(5)].cost
	if kind == "scope":
		return SCOPE_PRICES.get(k.get_slice(":", 1), 0)
	return {"melee": MELEE_PRICE, "ability": ABILITY_PRICE, "gadget": GADGET_PRICE}.get(kind, 0)


static func _known(k: String) -> bool:
	var v := k.get_slice(":", 1)
	match k.get_slice(":", 0):
		"melee":
			return Cfg.MELEE.has(v)
		"ability":
			return Cfg.ABILITIES.has(v)
		"gadget":
			return Cfg.GADGETS.has(v)
		"skin":
			return Finishes.LIST.has(k.substr(5))
		"scope":
			return Cfg.SCOPES.has(v)
	return Cfg.WEAPONS.has(k)


func owns(id: String) -> bool:
	var k := key_of(id)
	return owned.has(k) or (k.begins_with("scope:") and price(k) == 0)


func can_afford(id: String) -> bool:
	if not _known(key_of(id)) or (id.begins_with("skin:") and not owns(Finishes.weapon(id.substr(5)))):
		return false
	return not owns(id) and coins >= price(id)


func blaster_count() -> int:
	return Cfg.WEAPON_ORDER.filter(func(id): return owned.has(id)).size()


## Spend coins on something. Returns false if it's already owned or too expensive.
func unlock(id: String) -> bool:
	if not can_afford(id):
		return false
	coins -= price(id)
	owned[key_of(id)] = true
	_save()
	changed.emit()
	return true


## The one free starting playstyle of a class: its shop keys are yours. False if that class already had it.
func claim_start(c: String, style_id: String, keys: Array) -> bool:
	if started.has(c):
		return false
	for k in keys:
		owned[str(k)] = true
	started[c] = style_id
	_save()
	changed.emit()
	return true


## Work out and bank the coins for a finished match.
## r: {kills, headshots, revives, bestStreak, won, place, difficulty}
func award(r: Dictionary) -> Dictionary:
	var lines := [["Finished the match", REWARDS.played]]
	var k: int = r.kills
	if k:
		lines.append(["%d pop%s" % [k, "" if k == 1 else "s"], k * REWARDS.perPop])
	# objective points (zone time, plants, vault, carries...) pay like pops: 100 points = one pop
	var obj := int(floor(float(r.get("objective", 0.0)) / 100.0))
	if obj > 0:
		lines.append(["%d objective point%s" % [obj * 100, "s" if obj != 1 else ""], obj * REWARDS.perPop])
	if r.headshots:
		lines.append(["%d headshot pop%s" % [r.headshots, "" if r.headshots == 1 else "s"], r.headshots * REWARDS.perHeadshot])
	if r.revives:
		lines.append(["%d revive%s" % [r.revives, "" if r.revives == 1 else "s"], r.revives * REWARDS.perRevive])
	if r.bestStreak >= 10:
		lines.append(["%d-pop streak" % r.bestStreak, REWARDS.streak10])
	elif r.bestStreak >= 5:
		lines.append(["%d-pop streak" % r.bestStreak, REWARDS.streak5])
	if r.won:
		lines.append(["1st place" if r.place else "Team win", REWARDS.win])
	elif r.place == 2:
		lines.append(["2nd place", REWARDS.second])
	elif r.place == 3:
		lines.append(["3rd place", REWARDS.third])
	# Reward playing the objective while fighting. Paid once per completed match.
	if obj >= 2 and k >= 3:
		lines.append(["All-rounder  /  3 pops and 200 objective points", 15])
	var total := 0
	for l in lines:
		total += int(l[1])
	var mult: float = REWARDS.difficulty.get(r.difficulty, 1.0)
	if mult != 1.0:
		var extra := int(round(total * mult)) - total
		var d: String = r.difficulty
		lines.append(["%s difficulty ×%s" % [d.capitalize(), str(mult)], extra])
		total += extra
	coins += total
	earned_total += total
	_save()
	changed.emit()
	var affordable := Cfg.WEAPON_ORDER.filter(func(id): return can_afford(id))
	return {"lines": lines, "total": total, "coinsAfter": coins, "affordable": affordable}


## Redeem a code (Loadout screen). Returns a message, or "" if the code is wrong.
func redeem(code: String) -> String:
	var c := code.strip_edges().to_upper()
	if c == "TOYBOXFREE":
		var before := owned.size()
		for k in all_items():
			owned[k] = true
		_save()
		changed.emit()
		return "Everything is unlocked!" if owned.size() > before else "You already have everything."
	return ""


static func all_items() -> Array:
	var out := Cfg.WEAPON_ORDER.duplicate()
	for id in Finishes.LIST:
		out.append("skin:" + id)
	for k in Cfg.MELEE:
		out.append("melee:" + k)
	for k in Cfg.ABILITIES:
		out.append("ability:" + k)
	for k in Cfg.GADGETS:
		out.append("gadget:" + k)
	for k in SCOPE_PRICES:
		if SCOPE_PRICES[k] > 0:
			out.append("scope:" + k)
	return out


func grant(n: int) -> void:
	coins += maxi(0, n)
	_save()
	changed.emit()


## Keep the saved loadout on weapons you own.
func owned_or(id: String, fallback: String) -> String:
	return id if Cfg.WEAPONS.has(id) and owns(id) else fallback
