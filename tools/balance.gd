extends SceneTree
## Balance table: per blaster / melee weapon, damage per shot, DPS and time to kill each class (body shots / all
## head) at close range and at its effective range, then the Light rule check. Run:
##   Godot --headless --path . --script res://tools/balance.gd
## Light rule (2.0 Beta 10): Lights are the fast, deadly class, so every Light weapon must out-damage every Medium
## and Heavy weapon: more damage per second, and a body-shot kill on each class at least as fast as the best of them.


## Seconds from the first shot to shot n (0-based), bursts included.
static func shot_time(w: Dictionary, n: int) -> float:
	var interval := 60.0 / float(w.rpm)
	if w.has("charge"):
		interval = maxf(interval, float(w.charge.time))
	if w.has("burst"):
		var c := int(w.burst.count)
		var gap := float(w.burst.gap)
		return floori(float(n) / c) * ((c - 1) * gap + interval) + (n % c) * gap
	return n * interval


static func ttk(w: Dictionary, hp: float, per: float) -> float:
	if per <= 0:
		return INF
	return shot_time(w, ceili(hp / per - 0.0001) - 1)


static func dps(w: Dictionary, per: float) -> float:
	if w.has("burst"):
		var c := int(w.burst.count)
		return per * c / shot_time(w, c)
	return per / shot_time(w, 1)


## {id: {cls, dps, body: [L, M, H], head: [L, M, H]}} for every blaster and melee weapon.
static func table() -> Dictionary:
	var out := {}
	for wid in Cfg.WEAPON_ORDER:
		var w: Dictionary = Cfg.WEAPONS[wid]
		var per: float = float(w.damage) * float(w.pellets)
		var row := {"cls": Cfg.class_of_gun(wid), "per": per, "head": per * float(w.headMult), "dps": dps(w, per), "tb": [], "th": [], "tf": []}
		for c in Cfg.CLASS_ORDER:
			var hp: float = float(Cfg.CLASSES[c].health)
			row.tb.append(ttk(w, hp, per))
			row.th.append(ttk(w, hp, per * float(w.headMult)))
			row.tf.append(ttk(w, hp, per * (float(w.minDamageMult) if float(w.effectiveRange) < 12 else 1.0)))
		out[wid] = row
	for mid in Cfg.MELEE:
		var m: Dictionary = Cfg.MELEE[mid]
		var mw := {"rpm": 60.0 / float(m.swing)}
		var row := {"cls": Cfg.class_of_gun(mid), "per": float(m.damage), "head": float(m.damage), "dps": float(m.damage) / float(m.swing), "tb": [], "th": [], "tf": [], "melee": true}
		for c in Cfg.CLASS_ORDER:
			row.tb.append(ttk(mw, float(Cfg.CLASSES[c].health), float(m.damage)))
		out[mid] = row
	return out


## Light rule failures ([] = every Light weapon beats every other weapon): guns against guns, melee against melee.
static func light_failures() -> Array:
	var t := table()
	var fails := []
	for melee in [false, true]:
		var best_dps := 0.0
		var best_t := [INF, INF, INF]
		for id in t:
			var r: Dictionary = t[id]
			if r.get("melee", false) != melee or r.cls == "light":
				continue
			best_dps = maxf(best_dps, r.dps)
			for i in 3:
				best_t[i] = minf(best_t[i], r.tb[i])
		for id in t:
			var r: Dictionary = t[id]
			if r.get("melee", false) != melee or r.cls != "light":
				continue
			if r.dps <= best_dps:
				fails.append("%s: %.0f damage a second, a Medium / Heavy weapon does %.0f" % [id, r.dps, best_dps])
			for i in 3:
				if r.tb[i] > best_t[i] + 0.001:
					fails.append("%s: kills a %s in %.2f s, a Medium / Heavy weapon in %.2f s" % [id, Cfg.CLASS_ORDER[i], r.tb[i], best_t[i]])
	return fails


static func _f(a: Array) -> String:
	return "/".join(a.map(func(x): return "%.2f" % x))


func _initialize() -> void:
	var hp := {}
	for c in Cfg.CLASS_ORDER:
		hp[c] = float(Cfg.CLASSES[c].health)
	print("class health: %s (+%d shield from a pickup)" % [hp, int(Cfg.COMBAT.maxShield)])
	print("%-16s %-7s %6s %6s %5s %6s | %s" % ["weapon", "class", "shot", "head", "rpm", "dps", "TTK body (L/M/H)   TTK head (L/M/H)   TTK body at eff. range"])
	var t := table()
	for wid in Cfg.WEAPON_ORDER:
		var w: Dictionary = Cfg.WEAPONS[wid]
		var r: Dictionary = t[wid]
		var note := " (burst %d, %.2f s gap)" % [int(w.burst.count), float(w.burst.gap)] if w.has("burst") else ""
		print("%-16s %-7s %6.0f %6.0f %5d %6.0f | %s   %s   %s%s" % [wid, r.cls, r.per, r.head, int(w.rpm), r.dps, _f(r.tb), _f(r.th), _f(r.tf), note])
	for mid in Cfg.MELEE:
		var m: Dictionary = Cfg.MELEE[mid]
		var r: Dictionary = t[mid]
		print("%-16s %-7s %6.0f %6s %5s %6.0f | %s   (range %.1f m, arc %d)" % [mid, r.cls, r.per, "-", "-", r.dps, _f(r.tb), float(m.range), int(m.arcDeg)])
	var fails := light_failures()
	print("light rule: %s" % ("every Light weapon beats every Medium / Heavy weapon" if fails.is_empty() else "FAILS"))
	for f in fails:
		print("  ", f)
	quit()
