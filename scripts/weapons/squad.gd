class_name Squad
## Your bot teammates in team modes: which toys they are and what they carry. Saved as JSON in the
## "squad" setting: up to MAX picks {bot, cls, gun, ability, gadget}; "" means "the game decides"
## (a random toy / the bot's own choice). A mode uses as many picks as it has teammate seats
## (Team Deathmatch / Takeover 3, Conquest 2, Duo Showdown 1). Solo matches only: online, bots are dealt
## by the host's roster. Tests: --squad=<json array> replaces the saved picks for that run (nothing is saved).

const MAX := 3
const EMPTY := {"bot": "", "cls": "", "gun": "", "ability": "", "gadget": ""}


## Teammate seats you get in a mode (0 for Free-for-All / Training).
static func mates_for(mode_id: String) -> int:
	var def: Dictionary = Modes.MODES.get(mode_id, {})
	if def.is_empty() or not def.teams or def.get("training", false):
		return 0
	var size := int((int(def.botCount) + 1) / int(def.teamCount))
	return clampi(size - 1, 0, MAX)


static func _arg() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--squad="):
			return a.trim_prefix("--squad=")
	return ""


## All MAX picks, cleaned up (unknown toys / items for the wrong class fall back to "").
static func picks() -> Array:
	var raw := _arg()
	if raw == "":
		raw = str(Settings.get_v("squad"))
	var parsed = JSON.parse_string(raw) if raw != "" else null
	var out := []
	for i in MAX:
		var p = parsed[i] if parsed is Array and i < parsed.size() and parsed[i] is Dictionary else {}
		out.append(clean(p))
	# the same toy can't be in two seats
	var seen := {}
	for p in out:
		if p.bot != "":
			if seen.has(p.bot):
				p.bot = ""
			seen[p.bot] = true
	return out


static func clean(p: Dictionary) -> Dictionary:
	var d := EMPTY.duplicate()
	for k in d:
		d[k] = str(p.get(k, ""))
	if not Chars.ALL_BOTS.has(d.bot):
		d.bot = ""
	if not Cfg.CLASSES.has(d.cls):
		d.cls = ""
	if d.cls == "":
		d.gun = ""
		d.ability = ""
		d.gadget = ""
		return d
	var c: Dictionary = Cfg.CLASSES[d.cls]
	if not ((c.guns as Array).has(d.gun) or (c.melees as Array).has(d.gun)):
		d.gun = ""
	if not (c.abilities as Array).has(d.ability):
		d.ability = ""
	if not Loadout.gadgets_ready(d.cls).has(d.gadget):
		d.gadget = ""
	return d


static func set_pick(i: int, p: Dictionary) -> void:
	var all := picks()
	all[i] = clean(p)
	# picking a toy that's already in another seat swaps it out of there
	if all[i].bot != "":
		for j in MAX:
			if j != i and all[j].bot == all[i].bot:
				all[j].bot = ""
	Settings.set_v("squad", JSON.stringify(all))


## One line for a pick: "Heavy · Walloper · Winch Claw · Pyro Mine", or what's left to the bot.
static func describe(p: Dictionary) -> String:
	if p.cls == "":
		return "Picks its own class and gear"
	var parts: Array = [Cfg.CLASSES[p.cls].name]
	parts.append(_item_name(p.gun) if p.gun != "" else "own weapon")
	parts.append(Cfg.ABILITIES[p.ability].name if p.ability != "" else "own ability")
	parts.append(Cfg.GADGETS[p.gadget].name if p.gadget != "" else "own gadget")
	return " · ".join(parts)


static func _item_name(id: String) -> String:
	return Cfg.MELEE[id].name if Cfg.MELEE.has(id) else Cfg.WEAPONS[id].name


static func bot_name(p: Dictionary) -> String:
	return Chars.CHARACTERS[p.bot].name if p.bot != "" else "Random toy"


## The cast of a solo team match: {mates: [[bot id, pick], ...] (your team, in seat order), others: [bot ids]}.
## Chosen toys first; seats left on "random" take toys nobody picked.
static func cast(mode_id: String, bot_count: int) -> Dictionary:
	var n := mini(mates_for(mode_id), bot_count)
	var ps := picks().slice(0, n)
	var pool := Chars.ALL_BOTS.duplicate()
	for p in ps:
		pool.erase(p.bot)
	pool.shuffle()
	var mates := []
	for p in ps:
		mates.append([p.bot if p.bot != "" else pool.pop_back(), p])
	return {"mates": mates, "others": pool.slice(0, bot_count - mates.size())}
