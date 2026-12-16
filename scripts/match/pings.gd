class_name Pings
extends RefCounted
## Pings and team commands (original to this port). Tap the ping key: a "go there" marker where you aim.
## Hold it: a wheel opens, tilt the mouse (or the right stick) toward a command and let go.
## Bot teammates obey (Bot.give_order); in modes without teams a ping is only a marker.
## Online the host gives the orders: a guest sends `gping`, the host answers with a `ping` event.

## wheel order: up, right, down, left
const WHEEL := ["follow", "rush", "stall", "hold"]
const INFO := {
	"go": {"label": "Go there", "color": "#fff6d8", "show": 8.0, "hint": ""},
	"follow": {"label": "Stick together", "color": "#4cc9f0", "show": 10.0, "hint": "Follow me for 10 s"},
	"rush": {"label": "Bum rush", "color": "#ff4d6d", "show": 6.0, "hint": "All out until popped"},
	"stall": {"label": "Stall for time", "color": "#7dff6b", "show": 6.0, "hint": "Stay alive until it's quiet"},
	"hold": {"label": "Hold position", "color": "#ffd23f", "show": 20.0, "hint": "Defend here for 20 s"},
}
## held this long (seconds) = the wheel; anything shorter is a plain ping
const HOLD_AT := 0.22
## mouse travel before a direction counts
const DEAD := 38.0
const REACH := 160.0

var g  # Game
## Actor -> {kind, pos, until}: one marker per toy
var markers := {}
var wheel_open := false
var choice := ""
var vec := Vector2.ZERO
var _held := -1.0
var _aim := Vector3.ZERO
var _last := {}


func _init(game) -> void:
	g = game


func clear() -> void:
	markers.clear()
	_last.clear()
	cancel()


func cancel() -> void:
	_held = -1.0
	wheel_open = false
	choice = ""
	vec = Vector2.ZERO
	if g.player:
		g.player.look_locked = false


static func pick(v: Vector2) -> String:
	if v.length() < DEAD:
		return ""
	if absf(v.x) > absf(v.y):
		return "rush" if v.x > 0 else "hold"
	return "stall" if v.y > 0 else "follow"


## Once a frame, before the player's own update (the open wheel takes the mouse).
func input_tick(dt: float) -> void:
	var input: GInput = g.input
	var pl: Player = g.player
	if not pl.actor.alive:
		cancel()
		return
	if input.act_pressed("ping"):
		_held = 0.0
		vec = Vector2.ZERO
		choice = ""
		_aim = aim_point(pl)
	if _held < 0:
		return
	if input.act("ping"):
		_held += dt
		if _held >= HOLD_AT:
			wheel_open = true
		if wheel_open:
			var stick := Vector2(input.look_x, input.look_y)
			if GInput.using_pad:
				if stick.length() > 0.35:
					vec = stick * REACH
			else:
				vec = (vec + Vector2(input.mouse_dx, input.mouse_dy)).limit_length(REACH)
			var was := choice
			choice = pick(vec)
			if choice != was and choice != "":
				g.audio.ui_click()
		pl.look_locked = wheel_open
		return
	if not wheel_open:
		send("go", _aim)
	elif choice != "":
		send(choice, _aim)
	cancel()


func aim_point(pl: Player) -> Vector3:
	var eye := pl.actor.eye_pos()
	var dir := pl.aim_dir()
	var d: float = g.phys.ray_dist(eye, dir, 120, true)
	return eye + dir * (40.0 if d == INF else maxf(0.0, d - 0.15))


## The local player pings.
func send(kind: String, pos: Vector3) -> void:
	if g.guest:
		g.net.send_game({"g": "gping", "kind": kind, "p": Snapshot.v3(pos)})
		show(g.player.actor, kind, pos)
	else:
		issue(g.player.actor, kind, pos)


## Offline or on the host: mark it, tell the guests, and give the pinger's bot teammates the order.
func issue(from: Actor, kind: String, pos: Vector3) -> void:
	if not INFO.has(kind) or not from.alive or not pos.is_finite():
		return
	var now: float = g.time
	if absf(now - float(_last.get(from, -9.0))) < 0.3:
		return
	_last[from] = now
	show(from, kind, pos)
	if g.host:
		g.host.send_ev({"e": "ping", "seat": g.host.seat(from), "kind": kind, "p": Snapshot.v3(pos)})
	if from.team < 0:
		return
	for b in g.bots:
		if b.actor.alive and b.actor.team == from.team and not b.passive:
			b.give_order(kind, pos, from, now)


## Put the marker up, if this player is meant to see it.
func show(from: Actor, kind: String, pos: Vector3) -> void:
	if from == null or not INFO.has(kind) or g.player == null:
		return
	var me: Actor = g.player.actor
	if from != me and (me.team < 0 or from.team != me.team):
		return
	var info: Dictionary = INFO[kind]
	markers[from] = {"kind": kind, "pos": pos, "until": g.time + float(info.show)}
	var who: String = "You" if from == me else from.name
	if from == me and me.team < 0 and kind != "go":
		g.hud.pickup("No teammates in this mode: marker only", info.color)
	else:
		g.hud.pickup("%s: %s" % [who, info.label], info.color)
	g.audio.ui_click()


# ------------------------------------------------------------------ drawing (called from the HUD overlay)
func draw(c: Control, k: float, cam: Camera3D, me: Actor, now: float) -> void:
	for from in markers.keys():
		var mk: Dictionary = markers[from]
		if now > mk.until or from.disposed:
			markers.erase(from)
			continue
		var info: Dictionary = INFO[mk.kind]
		var wp: Vector3 = mk.pos
		if mk.kind == "follow":
			if from == me or not from.alive:
				continue
			wp = from.pos + Vector3(0, 2.7, 0)
		_draw_marker(c, k, cam, me, from, info, wp, clampf(float(mk.until) - now, 0, 1))
	if wheel_open:
		_draw_wheel(c, k)


func _draw_marker(c: Control, k: float, cam: Camera3D, me: Actor, from: Actor, info: Dictionary, wp: Vector3, alpha: float) -> void:
	var size := c.size
	if absf((wp - cam.global_position).dot(cam.global_basis.z)) < 0.01:
		return  # exactly on the camera plane: it can't be projected
	var behind := cam.is_position_behind(wp)
	var sp := cam.unproject_position(wp)
	var ndc := Vector2(sp.x / size.x * 2 - 1, -(sp.y / size.y * 2 - 1))
	if behind:
		ndc = -ndc
	if behind or absf(ndc.x) > 0.92 or absf(ndc.y) > 0.86:
		var kk := maxf(maxf(absf(ndc.x) / 0.92, absf(ndc.y) / 0.86), 1e-3)
		ndc /= kk
		if behind and absf(ndc.y) < 0.86 and absf(ndc.x) < 0.92:
			ndc.y = -0.86
	var p := Vector2((ndc.x * 0.5 + 0.5) * size.x, (-ndc.y * 0.5 + 0.5) * size.y)
	var col := Color(U.col(info.color), alpha)
	var r := 13.0 * k
	var bob := Vector2(0, sin(Time.get_ticks_msec() * 0.005) * 3 * k)
	var o := p + bob - Vector2(0, r * 1.6)
	var pts := PackedVector2Array([o + Vector2(0, -r), o + Vector2(r, 0), o + Vector2(0, r), o + Vector2(-r, 0)])
	c.draw_colored_polygon(pts, col)
	c.draw_polyline(pts + PackedVector2Array([pts[0]]), Color(UI.INK, alpha), 2.5 * k, true)
	c.draw_circle(o, r * 0.32, Color(UI.INK, alpha))
	c.draw_circle(p, 3.5 * k, col)
	var text: String = info.label if from == me else "%s: %s" % [from.name, info.label]
	_label(c, text.to_upper(), o - Vector2(0, r + 8 * k), 14 * k, col, UI.DISPLAY)
	_label(c, "%d m" % roundi(me.pos.distance_to(wp)), p + Vector2(0, 20 * k), 13 * k, Color(1, 1, 1, alpha), UI.BOLD)


func _draw_wheel(c: Control, k: float) -> void:
	var mid := c.size / 2
	var R := 165.0 * k
	c.draw_circle(mid, R + 92 * k, Color(UI.INK, 0.35))
	c.draw_arc(mid, 56 * k, 0, TAU, 48, Color(UI.PAPER, 0.35), 2 * k, true)
	var dirs := [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]
	for i in 4:
		var kind: String = WHEEL[i]
		var info: Dictionary = INFO[kind]
		var on := choice == kind
		var d: Vector2 = dirs[i]
		var box := Vector2(206, 64) * k * (1.08 if on else 1.0)
		var at := mid + Vector2(d.x * (R + 30 * k), d.y * R)
		var col := U.col(info.color)
		var sb := UI.slant(Color(col, 0.96) if on else Color(UI.INK, 0.88), 0.16, 2, col)
		c.draw_style_box(sb, Rect2(at - box / 2, box))
		_label(c, str(info.label).to_upper(), at + Vector2(0, -1 * k), 22 * k, UI.INK if on else col, UI.DISPLAY, not on)
		_label(c, info.hint, at + Vector2(0, 20 * k), 12 * k, Color(UI.INK, 0.85) if on else Color(UI.PAPER, 0.75), UI.BOLD, not on)
	var tip := mid + vec / REACH * 52 * k
	c.draw_line(mid, tip, Color(UI.PAPER, 0.6), 2 * k, true)
	c.draw_circle(tip, 7 * k, U.col(INFO[choice].color) if choice != "" else UI.PAPER)


func _label(c: Control, text: String, at: Vector2, px: float, col: Color, font: Font, shadow := true) -> void:
	var fs := maxi(1, int(px))
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := at - Vector2(w / 2, 0)
	if shadow:
		c.draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(2, fs / 4), Color(0, 0, 0, 0.6 * col.a))
	c.draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
