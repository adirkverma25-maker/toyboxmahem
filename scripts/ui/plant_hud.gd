class_name PlantHud
extends Control
## Plant & Defuse overlay: side + toys left, site markers, the Jack, the plant / defuse bar and the C Q E X kit.

var run: PlantRun
const NAMES := {"smokeBomb": "Smoke", "flashbang": "Flash", "dash": "Dash", "glitchJug": "Glitch", "healthInfuser": "Heal", "burst": "Burst", "cloak": "Cloak", "vortex": "Vortex", "barricade": "Wall", "winch": "Claw", "rush": "Rush", "hide": "Iron Hide"}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_dt: float) -> void:
	queue_redraw()


func _text(s: String, at: Vector2, px: float, col: Color, font: Font = UI.DISPLAY) -> void:
	var fs := maxi(1, int(px))
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := at - Vector2(w / 2, 0)
	draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(2, fs / 4), Color(0, 0, 0, 0.6))
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _draw() -> void:
	var g = run.g
	if g.player == null or g.state != "playing" or g.hud.board_visible:
		return
	var k := UI.px(self)
	var a: Actor = g.player.actor
	var cam: Camera3D = g.r.camera
	var cx := size.x / 2
	var att := a.team == run.attackers
	var head: String = "%s   ROUND %d   %d v %d" % ["ATTACK" if att else "DEFEND", run.round_no, run.alive_on(a.team), run.alive_on(1 - a.team)]
	_text(head, Vector2(cx, 112 * k), 22 * k, Color("#ff7a6b") if att else Color("#7dd3fc"))
	if run.stage == "prep":
		_text("Get ready: %d" % ceili(run.t), Vector2(cx, 142 * k), 20 * k, UI.SUN)
	elif run.stage == "planted":
		_text("JACK PLANTED ON %s" % run.sites[run.bomb_site].letter, Vector2(cx, 142 * k), 20 * k, Color("#ff4d8d"))
	# sites and the Jack, in the world
	if a.alive:
		for i in run.sites.size():
			var s: Dictionary = run.sites[i]
			var hot: bool = run.stage == "planted" and run.bomb_site == i
			_mark(cam, a, s.pos + Vector3(0, 3.2, 0), s.letter, Color("#ff4d8d") if hot else UI.SUN, k)
		if run.stage == "planted":
			_mark(cam, a, run.bomb_pos + Vector3(0, 1.8, 0), "!", Color("#ff4d8d"), k)
		elif run.stage == "live" and run.carrier == null and att:
			_mark(cam, a, run.bomb_pos + Vector3(0, 1.6, 0), "J", Color("#4cc9f0"), k)
	# plant / defuse
	var y := size.y * 0.66
	if run.progress > 0 and run.worker:
		var total: float = PlantRun.PLANT_TIME if run.stage == "live" else PlantRun.DEFUSE_TIME
		if run.worker == a:
			var w := 280 * k
			draw_style_box(UI.sb(Color(UI.INK, 0.8), int(6 * k)), Rect2(cx - w / 2, y, w, 16 * k))
			draw_style_box(UI.sb(UI.SUN, int(6 * k)), Rect2(cx - w / 2, y, w * clampf(run.progress / total, 0.03, 1), 16 * k))
			_text("PLANTING" if run.stage == "live" else "DEFUSING", Vector2(cx, y - 10 * k), 20 * k, UI.PAPER)
	elif run.can_plant(a):
		_text("HOLD 4 TO PLANT", Vector2(cx, y), 24 * k, UI.SUN)
	elif run.can_defuse(a):
		_text("HOLD 4 TO DEFUSE", Vector2(cx, y), 24 * k, UI.SUN)
	if run.stage == "live" and run.carrier == a:
		_text("You have the Jack", Vector2(cx, size.y - 132 * k), 17 * k, Color("#4cc9f0"), UI.BOLD)
	if not a.alive:
		return
	# the kit
	var kit: Array = PlantRun.KITS[a.cls]
	var bw := 104.0 * k
	var bh := 76.0 * k
	var gap := 12.0 * k
	var x := cx - (bw * 4 + gap * 3) / 2
	for slot: Dictionary in kit:
		var is_ult: bool = slot.has("ult")
		var ready: bool = run.ult >= int(slot.ult) if is_ult else int(run.charges.get(slot.key, 0)) > 0
		var col: Color = (Color("#ff4d8d") if is_ult else UI.SUN) if ready else Color(1, 1, 1, 0.25)
		var r := Rect2(x, size.y - bh - 24 * k, bw, bh)
		draw_style_box(UI.slant(Color(UI.INK, 0.82), 0.14, 2, col), r)
		var mid := r.position.x + bw / 2
		_text(str(slot.key), Vector2(mid, r.position.y + 34 * k), 30 * k, col)
		_text(NAMES.get(slot.id, slot.id), Vector2(mid, r.position.y + 53 * k), 13 * k, Color(UI.PAPER, 1.0 if ready else 0.5), UI.BOLD)
		var n: int = int(slot.ult) if is_ult else int(slot.n)
		var have: int = mini(run.ult, n) if is_ult else int(run.charges.get(slot.key, 0))
		var step := 11.0 * k
		for i in n:
			var c := Vector2(mid + (i - (n - 1) / 2.0) * step, r.position.y + 65 * k)
			if i < have:
				draw_circle(c, 4 * k, col)
			else:
				draw_arc(c, 4 * k, 0, TAU, 16, Color(1, 1, 1, 0.35), 1.5 * k, true)
		x += bw + gap
	var hint: String = "%s   1 gun  3 next knife  %s inspect" % [Knife.NAMES.get(str(Settings.get_v("knife")), ""), GInput.action_name("inspect")] if run.knife_out else "2 knife"
	_text(hint, Vector2(cx, size.y - bh - 36 * k), 14 * k, Color(UI.PAPER, 0.75), UI.BOLD)


func _mark(cam: Camera3D, a: Actor, wp: Vector3, s: String, col: Color, k: float) -> void:
	if absf((wp - cam.global_position).dot(cam.global_basis.z)) < 0.01:
		return
	var behind := cam.is_position_behind(wp)
	var sp := cam.unproject_position(wp)
	var ndc := Vector2(sp.x / size.x * 2 - 1, -(sp.y / size.y * 2 - 1))
	if behind:
		ndc = -ndc
	if behind or absf(ndc.x) > 0.92 or absf(ndc.y) > 0.8:
		var kk := maxf(maxf(absf(ndc.x) / 0.92, absf(ndc.y) / 0.8), 1e-3)
		ndc /= kk
		if behind and absf(ndc.y) < 0.8 and absf(ndc.x) < 0.92:
			ndc.y = -0.8
	var p := Vector2((ndc.x * 0.5 + 0.5) * size.x, (-ndc.y * 0.5 + 0.5) * size.y)
	var r := 19.0 * k
	draw_circle(p, r, Color(UI.INK, 0.75))
	draw_arc(p, r, 0, TAU, 32, col, 2.5 * k, true)
	_text(s, p + Vector2(0, 9 * k), 24 * k, col)
	_text("%d m" % roundi(a.pos.distance_to(wp)), p + Vector2(0, r + 15 * k), 12 * k, Color.WHITE, UI.BOLD)
