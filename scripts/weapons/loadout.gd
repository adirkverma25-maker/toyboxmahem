class_name Loadout
## The player's loadout (port of src/weapons/loadout.ts, reworked for classes): a class (Light / Medium), one
## blaster from that class, the scope chosen for each blaster, two abilities and (from the gadget update on) one
## gadget. Each class keeps its own picks. Saved with the settings.


static func _scope_map() -> Dictionary:
	var m = JSON.parse_string(str(Settings.get_v("scopes")))
	return m if m is Dictionary else {}


static func _prog() -> Node:
	return Engine.get_main_loop().root.get_node("Progress")


## Default picks per class (free starter blasters only).
const DEFAULTS := {
	"light": {"gun": "plasti9", "abilities": ["dash"], "gadget": "fragGrenade", "gadget2": "flashbang"},
	"medium": {"gun": "jackBlaster", "abilities": ["shield"], "gadget": "explosiveMine", "gadget2": "healthInfuser"},
	"heavy": {"gun": "foamFury", "abilities": ["winch"], "gadget": "pyroMine", "gadget2": "barricade"},
}


## {class: {gun, abilities}}. The first time, it is built from the 1.1 loadout: your old main blaster decides
## your class and stays your blaster; Light keeps whichever of its abilities you had.
static func _data() -> Dictionary:
	var raw := str(Settings.get_v("loadouts"))
	var d = JSON.parse_string(raw) if raw != "" else null
	if d is Dictionary and d.has("light") and d.has("medium"):
		if not d.has("heavy"):
			_add_heavy(d)
		return d
	d = DEFAULTS.duplicate(true)
	var old_gun := str(Settings.get_v("primary"))
	var c := "light"
	if Cfg.WEAPONS.has(old_gun):
		c = Cfg.class_of_gun(old_gun)
		if _prog().owns(old_gun):
			d[c].gun = old_gun
	var ab := []
	for x in str(Settings.get_v("abilities")).split(","):
		if Cfg.CLASSES.light.abilities.has(x) and not ab.has(x):
			ab.append(x)
	for x in ["dash", "grapple"]:
		if ab.size() < 1 and not ab.has(x):
			ab.append(x)
	d.light.abilities = ab.slice(0, 1)
	Settings.set_v("loadouts", JSON.stringify(d))
	if str(Settings.get_v("class")) == "":
		Settings.set_v("class", c)
	return d


## 2.0 added the Heavy and moved things between classes: picks that changed class follow their weapon (Walloper,
## Crayon Cannon, Sizzler, Foam Fury and the Pickaxe are Heavy now, Starlight Zapper and Pyro Grenade Medium,
## Pyro Mine Heavy). If your class's weapon left it, you become a Heavy (or Medium) with that weapon.
static func _add_heavy(d: Dictionary) -> void:
	d.heavy = DEFAULTS.heavy.duplicate(true)
	var cur := str(Settings.get_v("class"))
	var old_gadget := {"light": str(d.light.get("gadget", "")), "medium": str(d.medium.get("gadget", ""))}
	for c in ["light", "medium"]:
		var g := str(d[c].get("gun", ""))
		if g != "" and not weapons(c).has(g):
			var to: String = Cfg.class_of_gun(g) if Cfg.WEAPONS.has(g) or Cfg.MELEE.has(g) else c
			if Cfg.MELEE.has(g):
				to = "heavy" if (Cfg.CLASSES.heavy.melees as Array).has(g) else c
			if to != c:
				d[to].gun = g
				if cur == c:
					cur = to
			d[c].gun = DEFAULTS[c].gun
		var gd: String = old_gadget[c]
		if gd != "" and not (Cfg.CLASSES[c].gadgets as Array).has(gd):
			if str(d[c].get("gadget", "")) == gd:
				d[c].gadget = DEFAULTS[c].gadget
			for c2 in Cfg.CLASS_ORDER:
				if (Cfg.CLASSES[c2].gadgets as Array).has(gd):
					d[c2].gadget = gd
	Settings.set_v("loadouts", JSON.stringify(d))
	if cur != str(Settings.get_v("class")) and Cfg.CLASSES.has(cur):
		Settings.set_v("class", cur)


static func _save(d: Dictionary) -> void:
	Settings.set_v("loadouts", JSON.stringify(d))


## light | medium
static func cls() -> String:
	_data()
	var c := str(Settings.get_v("class"))
	return c if Cfg.CLASSES.has(c) else "light"


static func set_cls(c: String) -> void:
	if Cfg.CLASSES.has(c):
		_data()
		Settings.set_v("class", c)


## Everything a class can take as its one weapon: its blasters plus its melee weapon.
static func weapons(c: String) -> Array:
	return (Cfg.CLASSES[c].guns as Array) + (Cfg.CLASSES[c].melees as Array)


## The one weapon for a class (default: the current class): a blaster or the class's melee weapon. Locked or
## wrong-class picks fall back to the class's starter, so a loadout can never hold something you can't carry.
static func gun(c := "") -> String:
	if c == "":
		c = cls()
	var g := str(_data()[c].get("gun", ""))
	if (Cfg.CLASSES[c].melees as Array).has(g):
		return g
	if Cfg.CLASSES[c].guns.has(g) and _prog().owns(g):
		return g
	return DEFAULTS[c].gun


static func set_gun(id: String) -> void:
	var c := cls()
	if not (Cfg.CLASSES[c].melees as Array).has(id) and (not Cfg.CLASSES[c].guns.has(id) or not _prog().owns(id)):
		return
	var d := _data()
	d[c].gun = id
	_save(d)


static func scope(id: String) -> String:
	var pick = _scope_map().get(id)
	var fits: Array = Cfg.WEAPON_SCOPES[id]
	return pick if pick is String and fits.has(pick) else fits[0]


static func set_scope(id: String, s: String) -> void:
	var m := _scope_map()
	m[id] = s
	Settings.set_v("scopes", JSON.stringify(m))


## The one ability for a class (default: the current one), as a one-item list.
## Lights: Wind-Up Dash or Spring Hook. Mediums: Mesh Shield or Cloak.
static func abilities(c := "") -> Array:
	if c == "":
		c = cls()
	var allowed: Array = Cfg.CLASSES[c].abilities
	for x in _data()[c].get("abilities", []):
		if allowed.has(x):
			return [x]
	return [DEFAULTS[c].abilities[0]]


static func set_ability(id: String) -> void:
	var c := cls()
	if not Cfg.CLASSES[c].abilities.has(id):
		return
	var d := _data()
	d[c].abilities = [id]
	_save(d)


## Gadgets a class can take right now (the rest of its list is still being made).
static func gadgets_ready(c: String) -> Array:
	return (Cfg.CLASSES[c].gadgets as Array).filter(func(g): return Cfg.GADGETS.has(g))


## A class's gadget in slot 0 or 1 (default: the current class). The two are never the same.
static func gadget(c := "", slot := 0) -> String:
	if c == "":
		c = cls()
	var ready := gadgets_ready(c)
	var first := str(_data()[c].get("gadget", ""))
	if not ready.has(first):
		first = DEFAULTS[c].gadget
	if slot == 0:
		return first
	for g in [str(_data()[c].get("gadget2", "")), DEFAULTS[c].gadget2] + ready:
		if ready.has(g) and g != first:
			return g
	return ""


static func gadget_pair(c := "") -> Array:
	return [gadget(c, 0), gadget(c, 1)]


## Put a gadget in a slot; if the other slot had it, the two swap.
static func set_gadget(id: String, slot := 0) -> void:
	var c := cls()
	if not gadgets_ready(c).has(id):
		return
	var pair := gadget_pair(c)
	if pair[1 - slot] == id:
		pair[1 - slot] = pair[slot]
	pair[slot] = id
	var d := _data()
	d[c].gadget = pair[0]
	d[c].gadget2 = pair[1]
	_save(d)
