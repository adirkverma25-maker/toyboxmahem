class_name PlantRun
extends RefCounted
## Plant & Defuse (original to this port): 5 v 5, round based, solo against bots. Attackers carry the Jack
## (a jack-in-the-box bomb) to site A or B and plant it; defenders stop them or defuse it. No respawns inside
## a round. First to 7 rounds; sides swap after 6. Also owns the mode's controls: the C / Q / E / X kit and
## the knife on 2. Match.team_scores = rounds won, Match.time_left = the round / fuse clock.

const PREP := 5.0
const ROUND := 100.0
const FUSE := 40.0
const PLANT_TIME := 4.0
const DEFUSE_TIME := 7.0
const OVER := 5.0
const SWAP_AFTER := 6
const USE_KEY := "Digit4"
## per class: what's on C, Q, E (charges a round) and X (ultimate, costs points). Ids from Cfg.ABILITIES / GADGETS.
const KITS := {
	"light": [
		{"key": "C", "id": "smokeBomb", "gadget": true, "n": 1},
		{"key": "Q", "id": "flashbang", "gadget": true, "n": 2},
		{"key": "E", "id": "dash", "gadget": false, "n": 2},
		{"key": "X", "id": "glitchJug", "gadget": true, "ult": 6},
	],
	"medium": [
		{"key": "C", "id": "healthInfuser", "gadget": true, "n": 1},
		{"key": "Q", "id": "burst", "gadget": false, "n": 2},
		{"key": "E", "id": "cloak", "gadget": false, "n": 1},
		{"key": "X", "id": "vortex", "gadget": false, "ult": 7},
	],
	"heavy": [
		{"key": "C", "id": "barricade", "gadget": true, "n": 1},
		{"key": "Q", "id": "winch", "gadget": false, "n": 2},
		{"key": "E", "id": "rush", "gadget": false, "n": 1},
		{"key": "X", "id": "hide", "gadget": false, "ult": 6},
	],
}
const SLASH := {"id": "knife", "damage": 45.0, "range": 2.2, "arcDeg": 70.0, "knockback": 1.5, "color": "#ffffff", "cooldown": 0.45}
const STAB := {"id": "knife", "damage": 80.0, "range": 2.3, "arcDeg": 45.0, "knockback": 3.0, "color": "#ffd23f", "cooldown": 1.0}

var g  # Game
var stage := "prep"
var t := PREP
var round_no := 0
var attackers := 0
## [{letter, name, pos, radius, spawn spots...}]
var sites: Array = []
var att_spots: Array = []
var def_spots: Array = []
var target_site := 0
var carrier: Actor = null
var bomb_pos := Vector3.ZERO
var bomb_site := -1
var progress := 0.0
var worker: Actor = null
var result := ""
var ult := 0
var charges := {}
var knife_out := false
var _knife_ready := 0.0
var _kills_seen := 0
var _beep := 0.0
var _defuser: Actor = null
var box: Node3D
var hud: PlantHud


func _init(game) -> void:
	g = game
	_pick_sites()
	box = _build_box()
	g.r.world.add_child(box)
	hud = PlantHud.new()
	hud.run = self
	g.hud.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func dispose() -> void:
	if is_instance_valid(box):
		box.queue_free()
	if is_instance_valid(hud):
		hud.queue_free()
	if g.player:
		g.player.kit_mode = false
		g.player.knife_out = false
		g.player.actor.speed_bonus = 1.0
	g.hud.kit_mode = false


func frozen() -> bool:
	return stage == "prep"


## Planting or defusing: rooted to the spot.
func busy(a: Actor) -> bool:
	return worker == a and progress > 0


func defenders() -> int:
	return 1 - attackers


func alive_on(team: int) -> int:
	var n := 0
	for a: Actor in g.actors:
		if a.alive and a.team == team:
			n += 1
	return n


func _pick_sites() -> void:
	var nav: NavGraph = g.nav
	var cand := []
	for s in Modes.HILL_SITES:
		var p: Vector3 = g.match_._snap(s)
		var id := nav.nearest(p, false, 5)
		if id >= 0:
			cand.append({"name": s.name, "pos": p, "radius": minf(float(s.radius), 4.6), "node": id})
	var low := cand.filter(func(c): return c.pos.y < float(g.map.highY) - 1)
	if low.size() >= 2:
		cand = low
	var best := -1.0
	for i in cand.size():
		for j in range(i + 1, cand.size()):
			var d := Vector2(cand[i].pos.x - cand[j].pos.x, cand[i].pos.z - cand[j].pos.z).length()
			if d > best and nav.path(cand[i].node, cand[j].node).size():
				best = d
				sites = [cand[i], cand[j]]
	if sites.is_empty():
		sites = [cand[0], cand[cand.size() - 1]]
	sites[0].letter = "A"
	sites[1].letter = "B"
	# defenders start between the sites, attackers as far from both as they can walk
	var mid: Vector3 = (sites[0].pos + sites[1].pos) / 2
	var d_id := -1
	var a_id := -1
	var d_best := INF
	var a_best := -1.0
	for id in nav.nodes.size():
		var n: Dictionary = nav.nodes[id]
		var p: Vector3 = n.pos
		if int(n.open) < 4 or p.y > float(g.map.highY) - 1 or int(n.get("under", -1)) >= 0:
			continue
		var far := minf(p.distance_to(sites[0].pos), p.distance_to(sites[1].pos))
		if p.distance_to(mid) < d_best and nav.path(id, sites[0].node).size():
			d_best = p.distance_to(mid)
			d_id = id
		if far > a_best and nav.path(id, sites[0].node).size() and nav.path(id, sites[1].node).size():
			a_best = far
			a_id = id
	att_spots = _spots(a_id)
	def_spots = _spots(d_id)


func _spots(id: int) -> Array:
	var nav: NavGraph = g.nav
	if id < 0:
		return [g.spawn_points[0]]
	var c: Vector3 = nav.nodes[id].pos
	var out := []
	for k in nav.near(c, 9):
		var p: Vector3 = nav.nodes[k].pos
		if absf(p.y - c.y) < 0.6 and int(nav.nodes[k].open) >= 3 and nav.path(k, id).size():
			out.append(p)
	out.sort_custom(func(x, y): return x.distance_squared_to(c) < y.distance_squared_to(c))
	return out if out.size() else [c]


func start() -> void:
	g.hud.kit_mode = true
	round_no = 0
	ult = 0
	_kills_seen = 0
	_new_round()


func _new_round() -> void:
	round_no += 1
	attackers = 0 if round_no <= SWAP_AFTER else 1
	stage = "prep"
	t = PREP
	progress = 0.0
	worker = null
	_defuser = null
	bomb_site = -1
	result = ""
	target_site = randi() % 2
	box.visible = false
	g.combat.clear()
	var seat := [0, 0]
	for a: Actor in g.actors:
		var spots: Array = att_spots if a.team == attackers else def_spots
		var p: Vector3 = spots[seat[a.team] % spots.size()]
		seat[a.team] += 1
		var look: Vector3 = sites[target_site].pos if a.team == attackers else att_spots[0]
		g._respawn(a, true, {"pos": p + Vector3(0, 0.05, 0), "yaw": atan2(p.x - look.x, p.z - look.z)})
		a.spawn_protect_until = 0.0
	var side: Array = g.actors.filter(func(x): return x.team == attackers)
	carrier = U.pick(side)
	var me: Actor = g.player.actor
	if me.team == attackers:
		carrier = me
	_equip_kit()
	var att := me.team == attackers
	var sub := "You have the Jack. Get to A or B and hold 4 to plant." if carrier == me else ("Stop them planting. If they do, hold 4 on the Jack to defuse it." if not att else "Plant the Jack on A or B.")
	g.hud.announce("Round %d: %s" % [round_no, "ATTACK" if att else "DEFEND"], sub, 4.0)


func _equip_kit() -> void:
	var pl: Player = g.player
	var a := pl.actor
	pl.kit_mode = true
	var ids := []
	charges = {}
	for slot: Dictionary in KITS[a.cls]:
		if not slot.gadget:
			ids.append(slot.id)
		if slot.has("n"):
			charges[slot.key] = int(slot.n)
	a.abilities = ids
	a.gadgets = ["", ""]
	a.hand = 0
	_set_knife(false)


func _set_knife(on: bool) -> void:
	var pl: Player = g.player
	knife_out = on
	pl.knife_out = on
	pl.actor.speed_bonus = 1.15 if on else 1.0
	if on:
		pl.vm.knife_draw(str(Settings.get_v("knife")))
		g.audio.weapon_switch()


## The player's kit, knife and plant key. Called right after Player.update.
func player_input(now: float) -> void:
	var pl: Player = g.player
	var a := pl.actor
	var input: GInput = g.input
	if not a.alive or stage == "over":
		return
	if input.pressed("Digit2") and not knife_out:
		_set_knife(true)
	elif input.pressed("Digit1") and knife_out:
		_set_knife(false)
		pl.equip_current(true)
	if input.pressed("Digit3"):
		var kinds: Array = Knife.KINDS
		var next: String = kinds[(kinds.find(str(Settings.get_v("knife"))) + 1) % kinds.size()]
		Settings.set_v("knife", next)
		g.hud.pickup("Knife: " + Knife.NAMES[next], "#ffd23f")
		_set_knife(true)
	if knife_out:
		if input.act_pressed("inspect"):
			pl.vm.knife_inspect()
		if now >= _knife_ready and a.stunned_until <= now and a.hide_until <= now:
			if input.act_pressed("aim"):
				knife_hit(a, STAB, now)
				pl.vm.knife_attack(true)
			elif input.act("fire"):
				knife_hit(a, SLASH, now)
				pl.vm.knife_attack(false)
	for slot: Dictionary in KITS[a.cls]:
		if input.pressed("Key" + str(slot.key)):
			cast(slot, now)
	if a.vortex_until > now and not input.is_down("KeyX"):
		Abilities.end_vortex(a, {"combat": g.combat, "phys": g.phys, "audio": g.audio})
	if busy(a):
		pl.intent.wish = Vector3.ZERO


func knife_hit(a: Actor, def: Dictionary, now: float) -> Array:
	_knife_ready = now + float(def.cooldown)
	var d := def.duplicate()
	var fwd := a.forward()
	for o: Actor in g.actors:
		# in the back counts double
		if o.alive and a.is_enemy(o) and o.pos.distance_to(a.pos) < float(d.range) + 0.6 and U.yaw_fwd(o.yaw).dot(Vector3(fwd.x, 0, fwd.z).normalized()) > 0.55:
			d.damage = float(d.damage) * 2
			break
	g.audio.punch(false, null)
	return g.combat.melee(a, d)


## Use one slot of the kit. True if it went off.
func cast(slot: Dictionary, now: float) -> bool:
	var pl: Player = g.player
	var a := pl.actor
	if not a.alive or a.glitched_until > now or a.stunned_until > now or a.hide_until > now or a.vortex_until > now:
		return false
	var is_ult: bool = slot.has("ult")
	if (ult < int(slot.ult)) if is_ult else (int(charges.get(slot.key, 0)) <= 0):
		g.hud.pickup("Ultimate not ready: %d / %d" % [ult, slot.ult] if is_ult else "No charges left this round", "#ff6b6b")
		return false
	var deps := {"combat": g.combat, "phys": g.phys, "audio": g.audio}
	var ok := true
	if slot.gadget:
		a.gadgets = [slot.id, ""]
		a.gadget_slot = 0
		a.gadget_readies = [0.0, 0.0]
		ok = Abilities.try_gadget(a, now, deps)
		a.gadgets = ["", ""]
	else:
		# charges are the limit here, not the usual cooldowns
		a.dash_ready_at = 0.0
		a.cloak_ready_at = 0.0
		a.winch_ready_at = 0.0
		a.rush_ready_at = 0.0
		a.hide_ready_at = 0.0
		a.vortex_ready_at = 0.0
		a.burst_readies = [0.0, 0.0]
		a.burst_ready_at = 0.0
		if slot.id == "dash":
			ok = not a.dashing
			pl.intent.dash = ok
		else:
			pl.denied = {"key": "", "at": -9.0}
			pl._use_ability(slot.id, now, deps)
			ok = pl.denied.at != now
	if not ok:
		return false
	if is_ult:
		ult = 0
	else:
		charges[slot.key] = int(charges[slot.key]) - 1
	return true


## What a bot should be heading for (the world's `objective` hook).
func objective(a: Actor):
	if stage == "over":
		return null
	if a.team == attackers:
		if stage == "planted":
			return {"pos": bomb_pos, "radius": 7.0, "height": 4.0}
		if carrier == null:
			if _nearest_to(attackers, bomb_pos) == a:
				return {"pos": bomb_pos, "radius": 1.3, "height": 3.0, "force": true}
		var s: Dictionary = sites[target_site]
		return {"pos": s.pos, "radius": s.radius, "height": 4.0, "force": a == carrier}
	if stage == "planted":
		if a == _defuser:
			return {"pos": bomb_pos, "radius": 1.6, "height": 3.0, "force": true}
		return {"pos": bomb_pos, "radius": 6.0, "height": 4.0}
	var mine: Dictionary = sites[a.id % 2]
	return {"pos": mine.pos, "radius": mine.radius, "height": 4.0}


func _nearest_to(team: int, p: Vector3) -> Actor:
	var best: Actor = null
	for a: Actor in g.actors:
		if a.alive and a.team == team and not a.is_player and (best == null or a.pos.distance_squared_to(p) < best.pos.distance_squared_to(p)):
			best = a
	return best


func site_of(a: Actor) -> int:
	for i in sites.size():
		var s: Dictionary = sites[i]
		if Vector2(a.pos.x - s.pos.x, a.pos.z - s.pos.z).length() < float(s.radius) and absf(a.pos.y - s.pos.y) < 2.5:
			return i
	return -1


func can_plant(a: Actor) -> bool:
	return stage == "live" and a.alive and a == carrier and a.grounded and site_of(a) >= 0


func can_defuse(a: Actor) -> bool:
	return stage == "planted" and a.alive and a.team == defenders() and a.pos.distance_to(bomb_pos) < 2.3


func _wants_to_work(a: Actor) -> bool:
	if a.is_player:
		return g.input.is_down(USE_KEY)
	var b: Bot = g.bot_by_actor[a]
	if b._target_visible and b.target and b.target.pos.distance_to(a.pos) < 14:
		return false
	return stage == "live" or a == _defuser


func update(dt: float, now: float) -> void:
	var m: Match = g.match_
	var me: Actor = g.player.actor
	if me.kills > _kills_seen:
		ult += me.kills - _kills_seen
	_kills_seen = me.kills
	if m.phase != "playing":
		return
	for a: Actor in g.actors:
		if not a.alive:
			a.respawn_at = -1.0  # nobody comes back until the next round
	t = maxf(0, t - dt)
	m.time_left = t
	match stage:
		"prep":
			if t <= 0:
				stage = "live"
				t = ROUND
				g.audio.countdown(true)
		"live":
			_carry()
			_work(dt, now)
			if stage == "live":
				if alive_on(defenders()) == 0:
					_win(attackers, "Defenders wiped out")
				elif alive_on(attackers) == 0:
					_win(defenders(), "Attackers wiped out")
				elif t <= 0:
					_win(defenders(), "Time ran out")
		"planted":
			if _defuser == null or not _defuser.alive:
				_defuser = _nearest_to(defenders(), bomb_pos)
			_work(dt, now)
			_beep -= dt
			if _beep <= 0:
				_beep = clampf(t / FUSE, 0.12, 1.0)
				g.audio.ui_click()
			if stage == "planted":
				if t <= 0:
					_explode()
					_win(attackers, "The Jack popped")
				elif alive_on(defenders()) == 0:
					_win(attackers, "Defenders wiped out")
		"over":
			if t <= 0:
				_new_round()
	_place_box(now)


func _carry() -> void:
	if carrier != null and not carrier.alive:
		bomb_pos = carrier.pos
		var d: float = g.phys.ray_dist(bomb_pos + Vector3(0, 0.8, 0), Vector3.DOWN, 40, true)
		if d != INF:
			bomb_pos.y += 0.8 - d
		if carrier.team == g.player.actor.team:
			g.hud.pickup("The Jack was dropped", "#ffd23f")
		carrier = null
	if carrier == null:
		for a: Actor in g.actors:
			if a.alive and a.team == attackers and a.pos.distance_to(bomb_pos) < 1.7:
				carrier = a
				if a.team == g.player.actor.team:
					g.hud.pickup("%s picked up the Jack" % ("You" if a.is_player else a.name), "#ffd23f")
				break


func _work(dt: float, now: float) -> void:
	var who: Actor = null
	if stage == "live":
		if carrier and can_plant(carrier) and _wants_to_work(carrier):
			who = carrier
	else:
		for a: Actor in g.actors:
			if can_defuse(a) and _wants_to_work(a):
				who = a
				if a == worker:
					break
	if who == null or who.stunned_until > now:
		worker = null
		progress = 0.0
		return
	if who != worker:
		worker = who
		progress = 0.0
	progress += dt
	if stage == "live" and progress >= PLANT_TIME:
		bomb_site = site_of(who)
		bomb_pos = who.pos
		carrier = null
		stage = "planted"
		t = FUSE
		who.obj_score += 300
		if who.is_player:
			ult += 1
		worker = null
		progress = 0.0
		g.hud.announce("Jack planted on %s" % sites[bomb_site].letter, "%d seconds" % int(FUSE), 2.6)
	elif stage == "planted" and progress >= DEFUSE_TIME:
		who.obj_score += 400
		if who.is_player:
			ult += 1
		_win(defenders(), "%s defused the Jack" % ("You" if who.is_player else who.name))


func _explode() -> void:
	var c := bomb_pos + Vector3(0, 0.8, 0)
	g.fx.explosion(c, Vector3.UP, ["#ffb347", "#ff4d8d", "#fff1c1", "#4cc9f0"], Settings.get_v("reducedMotion"))
	g.audio.explosion(c)
	for a: Actor in g.actors:
		if a.alive and a.pos.distance_to(bomb_pos) < 11:
			g.combat.apply_damage(a, null, 500.0, false, a.chest_pos(), "block", Vector3.UP)


func _win(team: int, why: String) -> void:
	if stage == "over":
		return
	var m: Match = g.match_
	stage = "over"
	t = OVER
	worker = null
	progress = 0.0
	result = why
	ult += 1
	m.team_scores[team] += 1
	var mine: bool = team == g.player.actor.team
	var tail := ""
	if round_no == SWAP_AFTER and m.team_scores.max() < m.mode.scoreTarget:
		tail = " Switching sides next."
	g.hud.announce("Round won" if mine else "Round lost", why + "." + tail, 3.5)


func _place_box(now: float) -> void:
	box.visible = stage == "planted" or (stage == "live" and carrier == null)
	if not box.visible:
		return
	box.position = bomb_pos
	box.get_node("Crank").rotation.x = now * (6.0 if stage == "planted" else 0.0)
	var head: Node3D = box.get_node("Head")
	var rise := clampf(1 - t / FUSE, 0, 1) if stage == "planted" else 0.0
	head.position.y = 0.45 + rise * 0.4 + (sin(now * 9) * 0.03 if stage == "planted" else 0.0)


func _build_box() -> Node3D:
	var root := Node3D.new()
	var add := func(parent: Node3D, geo: Geo, col: String, at: Vector3, rot := Vector3.ZERO) -> void:
		var mi: MeshInstance3D = geo.mesh_instance(Mats.plastic(col, {"rough": 0.35}), at, U.euler(rot.x, rot.y, rot.z))
		parent.add_child(mi)
	add.call(root, Geo.rounded_box(0.6, 0.6, 0.6, 3, 0.05), "#e63946", Vector3(0, 0.3, 0))
	add.call(root, Geo.rounded_box(0.62, 0.14, 0.62, 2, 0.04), "#ffd23f", Vector3(0, 0.3, 0))
	var crank := Node3D.new()
	crank.name = "Crank"
	crank.position = Vector3(0.34, 0.3, 0)
	add.call(crank, Geo.cylinder(0.025, 0.025, 0.24, 10), "#c9ced6", Vector3(0.04, 0.1, 0))
	add.call(crank, Geo.sphere(0.06, 12, 8), "#4cc9f0", Vector3(0.04, 0.24, 0))
	root.add_child(crank)
	var head := Node3D.new()
	head.name = "Head"
	head.position.y = 0.45
	add.call(head, Geo.cylinder(0.09, 0.09, 0.4, 12), "#c9ced6", Vector3(0, 0, 0))
	add.call(head, Geo.sphere(0.21, 18, 12), "#fff4e6", Vector3(0, 0.35, 0))
	add.call(head, Geo.sphere(0.06, 10, 8), "#e63946", Vector3(0, 0.35, 0.21))
	add.call(head, Geo.cone(0.19, 0.36, 16), "#7b2cbf", Vector3(0, 0.68, 0))
	root.add_child(head)
	var light := OmniLight3D.new()
	light.light_color = Color("#ff4d8d")
	light.omni_range = 4
	light.position.y = 1.2
	root.add_child(light)
	root.visible = false
	return root
