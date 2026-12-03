extends SceneTree
## Balance table: per blaster / melee weapon, damage per shot, DPS and time to kill each class (body shots / all
## head) at close range and at its effective range. Run:
##   Godot --headless --path . --script res://tools/balance.gd


func _ttk(hp: float, per: float, interval: float) -> float:
	if per <= 0:
		return INF
	var shots := ceili(hp / per)
	return (shots - 1) * interval


func _initialize() -> void:
	var hp := {}
	for c in Cfg.CLASS_ORDER:
		hp[c] = float(Cfg.CLASSES[c].health)
	print("class health: %s (+%d shield from a pickup)" % [hp, int(Cfg.COMBAT.maxShield)])
	print("%-16s %-7s %6s %6s %5s %6s | %s" % ["weapon", "class", "shot", "head", "rpm", "dps", "TTK body (L/M/H)   TTK head (L/M/H)   TTK body at eff. range"])
	for wid in Cfg.WEAPON_ORDER:
		var w: Dictionary = Cfg.WEAPONS[wid]
		var pel: float = float(w.pellets)
		var per: float = float(w.damage) * pel
		if w.has("burst"):
			pass
		var interval: float = 60.0 / float(w.rpm)
		if w.has("charge"):
			interval = maxf(interval, float(w.charge.time))
		var per_far: float = per * float(w.minDamageMult) if float(w.effectiveRange) < 30 else per
		var cls := Cfg.class_of_gun(wid)
		var t := []
		var th := []
		var tf := []
		for c in Cfg.CLASS_ORDER:
			t.append("%.2f" % _ttk(hp[c], per, interval))
			th.append("%.2f" % _ttk(hp[c], per * float(w.headMult), interval))
			tf.append("%.2f" % _ttk(hp[c], per * (float(w.minDamageMult) if float(w.effectiveRange) < 12 else 1.0), interval))
		var note := ""
		if w.has("burst"):
			note = " (burst %d, %.2f s gap)" % [int(w.burst.count), float(w.burst.gap)]
		print("%-16s %-7s %6.0f %6.0f %5d %6.0f | %s   %s   %s%s" % [wid, cls, per, per * float(w.headMult), int(w.rpm), per / interval, "/".join(t), "/".join(th), "/".join(tf), note])
	for mid in Cfg.MELEE:
		var m: Dictionary = Cfg.MELEE[mid]
		var t2 := []
		for c in Cfg.CLASS_ORDER:
			t2.append("%.2f" % _ttk(hp[c], float(m.damage), float(m.swing)))
		print("%-16s %-7s %6.0f %6s %5s %6.0f | %s   (range %.1f m, arc %d)" % [mid, Cfg.class_of_gun(mid), float(m.damage), "-", "-", float(m.damage) / float(m.swing), "/".join(t2), float(m.range), int(m.arcDeg)])
	quit()
