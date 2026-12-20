extends SceneTree
## Balance table: per blaster / melee weapon, damage per shot, DPS and time to kill each class (body shots / all
## head) at close range and at its effective range, then the class duels. Run:
##   Godot --headless --path . --script res://tools/balance.gd
## Duels (2.0 Beta 10.1): for each pair of classes, the average time the first class's guns take to pop the second
## (close-range body shots) against the average time the second's guns take to pop the first. Every class must stay
## competitive: each ratio within DUEL_MIN..DUEL_MAX (Lights may be a touch quicker, they have the least health).


## Seconds from the first shot to shot n (0-based), bursts included.
static func shot_time(w: Dictionary, n: int) -> float:
	var interval := 60.0 / float(w.rpm)
	if w.has("spin"):
		# winds up first (0.5 s of ramp to the first shot), then averages about 75% of full speed over the ramp
		return float(w.spin.time) * float(w.spin.min) + n * (60.0 / lerpf(float(w.spin.from), float(w.rpm), 0.75))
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


const DUEL_MIN := 0.8
const DUEL_MAX := 1.25


## [[class a, class b, a's average time to pop b, b's average time to pop a, ratio], ...] for each pair.
static func duels() -> Array:
	var t := table()
	var out := []
	for i in Cfg.CLASS_ORDER.size():
		for j in range(i + 1, Cfg.CLASS_ORDER.size()):
			var a: String = Cfg.CLASS_ORDER[i]
			var b: String = Cfg.CLASS_ORDER[j]
			var ab := _avg_ttk(t, a, j)
			var ba := _avg_ttk(t, b, i)
			out.append([a, b, ab, ba, ab / maxf(ba, 0.001)])
	return out


static func _avg_ttk(t: Dictionary, cls: String, target: int) -> float:
	var sum := 0.0
	var n := 0
	for id in t:
		var r: Dictionary = t[id]
		if r.cls == cls and not r.get("melee", false):
			sum += r.tb[target]
			n += 1
	return sum / maxi(n, 1)


## Duels outside DUEL_MIN..DUEL_MAX ([] = every class is competitive).
static func duel_failures() -> Array:
	var fails := []
	for d in duels():
		if d[4] < DUEL_MIN or d[4] > DUEL_MAX:
			fails.append("%s vs %s: %.2f s to pop a %s, %.2f s to be popped (ratio %.2f)" % [d[0], d[1], d[2], d[1], d[3], d[4]])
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
	for d in duels():
		print("duel %-6s vs %-6s: %.2f s to pop, %.2f s to be popped (ratio %.2f)" % d)
	var fails := duel_failures()
	print("duels: %s" % ("every class is competitive" if fails.is_empty() else "OUT OF BALANCE"))
	for f in fails:
		print("  ", f)
	quit()
