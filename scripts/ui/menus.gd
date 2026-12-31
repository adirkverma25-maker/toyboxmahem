class_name Menus
extends Control
## Every menu screen (port of src/ui/Menus.ts): login / create account, main menu, play (map + mode +
## difficulty), loadout and unlocks with a 3D blaster preview, settings, rebindable controls, credits, pause,
## results, and online play (host / join / lobby). Layouts use the original's CSS pixel sizes and the same
## screen zoom rule.
## cb: {start(difficulty, mode), resume(), quit(), play_again(), settings_changed(key), load_map(map_id, mode),
##      host_room(mode, bots), join_room(code), leave_online(), lobby_set({mode|bots}), lobby_map(id), lobby_start(),
##      back_to_lobby(), online_role() -> "host"|"guest"|"", lobby_info() -> {}, lobby_loading() -> int}

const ABILITY_INFO := {
	"dash": {"short": "Dash", "desc": "Burst forward a few meters. 5 s cooldown."},
	"grapple": {"short": "Hook", "desc": "Pull yourself to a spot up to 48 m away, up and over ledges. 7 s cooldown."},
	"cloak": {"short": "Cloak", "desc": "Invisible beyond 2.5 m for up to 15 s. Press again to drop it. Firing drops it."},
	"shield": {"short": "Shield", "desc": "A hex-wire dome 2.6 m out from you on every side goes up round you for 7 s: enemy bullets, darts, blasts and claws from outside can't get in until it has soaked 260 damage. Teammates shoot out through it. 15 s cooldown."},
	"burst": {"short": "Burst", "desc": "Throw a springy pulse: every toy it catches is flung up and away, you and your team too. Jump with it, scatter a room, or knock someone off a roof. Two charges, each back after 7 s."},
	"rewind": {"short": "Rewind", "desc": "Snap back to where you stood 3 seconds ago. Your health stays as it is. 16 s cooldown."},
	"vortex": {"short": "Vortex", "desc": "Hold to open a black hole where you aim (up to 18 m) for up to 3 s: it sucks every enemy nearby into it and glitches them while they are caught (no abilities or gadgets, half speed), then collapses with a 90-damage burst when you let go. No shooting while you hold it. 18 s cooldown."},
	"winch": {"short": "Winch", "desc": "Chain claw up to 20 m: an enemy it catches takes 10, is dragged right in front of you and is stunned for 1 s (no moving, shooting, abilities or gadgets). 15 s cooldown (2.5 s on a miss)."},
	"hide": {"short": "Iron", "desc": "Iron Hide: for 5 s every bullet, blast or swing that hits you bounces back and does its full damage to whoever sent it (a sniper's headshot pops the sniper). You can't attack meanwhile. 20 s cooldown."},
	"rush": {"short": "Rush", "desc": "Wrecking Rush: charge forward, smashing through walls and bowling over enemies in the way (25 each). 14 s cooldown."},
}
const MODE_TAGS := {"plant": "5 vs 5, rounds, knives", "gemrun": "4 squads of 3", "ffa": "15 toys, everyone for themselves", "tdm": "4 vs 4", "takeover": "4 vs 4, moving objective", "conquest": "3 vs 3 vs 3, six sectors", "duo": "5 teams of 2"}

## set before reloading the scene for a map change: land back on the Play screen with this mode
static var resume_mode := ""

var cb: Dictionary
var audio
var input: GInput
var current := ""
var back := "main"
var difficulty := "normal"
var selected_weapon := "plasti9"
## names for the gadgets (the gadget update adds them to the game)
const GADGET_NAMES := {"glitchJug": "Glitch Jug", "portal": "Portal", "launchPad": "Launch Pad", "fragGrenade": "Frag Grenade", "pyroGrenade": "Pyro Grenade",
	"turret": "Turret", "healthInfuser": "Health Infuser", "explosiveMine": "Explosive Mine", "pyroMine": "Pyro Mine"}
var mode := "ffa"
var map_id := "bedroom"
var root := Control.new()
var preview: Dictionary = {}
var _resume_hint: Control = null
var training_mode := false  # set by the game when a Training Range session starts


func _init(callbacks: Dictionary, aud, inp: GInput) -> void:
	name = "Menus"
	cb = callbacks
	audio = aud
	input = inp
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	difficulty = Settings.get_v("difficulty")
	map_id = Maps.selected().id
	UI.hover_sound = func(): audio.ui_hover()
	UI.click_sound = func():
		audio.init()
		if audio.music:
			audio.music.start()
		audio.ui_click()


func _process(_dt: float) -> void:
	if current=="updates" and updates.status=="downloading" and is_instance_valid(download_bar):
		download_bar.value = 100.0 * updates.request.get_downloaded_bytes() / updates.candidate.size
	var win := UI.win_size()
	var z := clampf(minf(win.y / 900.0, win.x / 1500.0), 0.7, 1.35) * UI.px(self)
	root.scale = Vector2(z, z)
	root.size = size / z
	if audio and audio.music:
		audio.music.set_screen(current)
	if preview.has("clock") and not Settings.get_v("reducedMotion"):
		preview.clock += _dt
		if preview.has("skin"):
			preview.skin.pose(fmod(preview.clock + 2.6,4.0)/4.0)
		elif preview.has("melee"):
			# show off the finisher every couple of seconds
			var show: Dictionary = preview.melee
			var turn := fmod(preview.clock, 2.4) / 0.9
			MeleeModel.animate(show.node, show.kind, turn if turn < 1.0 else 0.0, 2, show.skin, preview.clock)
			show.node.transform = show.rest * (show.node.get_meta("extra") as Transform3D)
		elif preview.has("knife"):
			var blade: Knife = preview.knife
			blade.inspect()
			blade.update(_dt,Vector2.ZERO,0)
			blade.body.transform = Transform3D.IDENTITY
	if preview.has("rig") and is_instance_valid(preview.rig):
		var rig: ToyRig = preview.rig
		var ts := Time.get_ticks_msec() / 1000.0
		rig.update(_dt, IDLE_POSE, ts)
		rig.neck.rotation.x = 0.0
		rig.rotation.y = 0.45 + sin(ts * 0.35) * 0.3
	if preview.has("model") and is_instance_valid(preview.model):
		var t := Time.get_ticks_msec()
		(preview.model as Node3D).rotation = Vector3(sin(t * 0.0008) * 0.12, PI / 2 + sin(t * 0.0006) * 0.7, 0)


func _clear() -> void:
	preview = {}
	tab = ""
	if input and input.capturing():
		input.cancel_capture()
	for c in root.get_children():
		root.remove_child(c)
		c.queue_free()


## A centered dimmed screen with one card of the given CSS width. Returns the card's content VBox.
func _screen(width := 980.0, dim := true) -> VBoxContainer:
	_clear()
	if dim:
		root.add_child(UI.dim_backdrop())
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	var parts := UI.scroll_panel(width)
	var c: PanelContainer = parts[0]
	var sc: ScrollContainer = parts[1]
	center.add_child(c)
	sc.custom_minimum_size.y = 0
	var v: VBoxContainer = parts[2]
	# cap the height at 92% of the screen, scroll beyond that
	v.resized.connect(func():
		var maxh := root.size.y * 0.92 - 56
		sc.custom_minimum_size.y = minf(v.size.y, maxh))
	return v


func _actions(btns: Array) -> HBoxContainer:
	var h := UI.hbox(8)
	for b in btns:
		h.add_child(b)
	return h


func hide_menus() -> void:
	_clear()
	current = ""


## After a map change, start the match that was asked for (otherwise open the main menu).
const Updates = preload("res://scripts/core/game_updates.gd")
var updates: Updates
var update_tile: Button
var download_bar: ProgressBar

func init_updates() -> void:
	if updates: return
	# Keep transfers alive when the map change reloads the game scene.
	updates = get_tree().root.get_node_or_null("DesktopUpdates")
	if not updates:
		updates = Updates.new()
		updates.name = "DesktopUpdates"
		get_tree().root.add_child(updates)
	updates.changed.connect(refresh_update)

func refresh_update() -> void:
	if current == "updates":
		update_screen()
	elif current == "main" and is_instance_valid(update_tile):
		update_tile.text = {"available":"UPDATE AVAILABLE", "downloading":"DOWNLOADING UPDATE", "ready":"INSTALL UPDATE"}.get(updates.status,"GAME UPDATES")

func update_screen() -> void:
	init_updates()
	current = "updates"
	var v := _screen(720)
	v.add_child(UI.title("Game updates",48))
	v.add_child(UI.label("INSTALLED    " + updates.installed, UI.BOLD, 20, UI.TEAL))
	v.add_child(UI.para(updates.message,21))
	if updates.status=="downloading":
		download_bar = ProgressBar.new()
		download_bar.max_value = 100
		download_bar.custom_minimum_size.y = 28
		v.add_child(download_bar)
	var action: Button
	match updates.status:
		"available": action = UI.btn("Download update","primary",false,updates.download)
		"ready": action = UI.btn("Close game and run Setup" if updates.asset==Updates.WINDOWS else "Close game and open zip","primary",false,updates.install)
		"checking","downloading": pass
		_: action = UI.btn("Check for updates","primary",false,updates.check)
	if action: v.add_child(action)
	var mode_name := "Download automatically" if updates.auto_download else ("Check only" if updates.automatic else "Off")
	var toggle := UI.btn("At startup    /    " + mode_name,"ghost",true,func():
		updates.set_auto(not updates.auto_download, updates.automatic)
		update_screen())
	v.add_child(toggle)
	v.add_child(UI.para("Choose a startup option above. Downloads come from GitHub. You decide when to install. Your profile and saves stay on this device.",16))
	v.add_child(UI.btn("Open GitHub releases","ghost",true,func(): OS.shell_open(Updates.RELEASES)))
	var leave := UI.btn("Back","ghost",true,open_after_load)
	leave.set_meta("is_back",true)
	v.add_child(leave)
	_focus_later(action if action else leave)

static var update_boot := false

func open_after_load() -> void:
	if not update_boot and Updates.supported() and not Engine.has_meta("dev_noinput"):
		update_boot = true
		init_updates()
		if "--updates" in OS.get_cmdline_user_args():
			update_screen()
			updates.check()
			return
		if updates.automatic and updates.status=="idle": updates.check()
	if resume_mode != "":
		# "Start match" on another map: the scene was rebuilt for it, so go straight into the match
		var selected := resume_mode
		if selected != "quick":
			mode = selected
		resume_mode = ""
		cb.start.call(difficulty, selected)
		return
	if Epic.busy():
		# started by the Epic Games Launcher (or a saved Epic sign-in): wait for it before choosing an account
		epic_wait()
		return
	if Accounts.needs_choice():
		login("register")
		return
	main()


func epic_wait() -> void:
	current = "epic"
	var v := _screen(500)
	v.add_child(UI.title("Signing in", 38))
	v.add_child(UI.para("Signing in with Epic Games..."))
	var skip := UI.btn("Play without signing in", "ghost", true, func():
		if Epic.settled.is_connected(_epic_settled):
			Epic.settled.disconnect(_epic_settled)
		if Accounts.needs_choice():
			login("register")
		else:
			main())
	v.add_child(_actions([skip]))
	if not Epic.settled.is_connected(_epic_settled):
		Epic.settled.connect(_epic_settled, CONNECT_ONE_SHOT)


func _epic_settled() -> void:
	if current != "epic" and current != "login" and current != "main" and current != "starter":
		return
	if Epic.signed_in() or not Accounts.needs_choice():
		main()
	else:
		login("register")


# ------------------------------------------------------------------ accounts
func login(which := "login", back_to := "") -> void:
	current = "login"
	var reg := which == "register"
	var v := _screen(520)
	v.add_child(UI.title("Create an account" if reg else "Log in"))
	v.add_child(UI.para("Your account keeps your coins, unlocked blasters, stats, loadout and controls."))
	var tabs := UI.hbox(10)
	tabs.add_child(UI.choice("Log in", "", not reg, func(): login("login", back_to)))
	tabs.add_child(UI.choice("Create account", "", reg, func(): login("register", back_to)))
	v.add_child(tabs)
	var field := func(lbl: String, e: LineEdit) -> Control:
		var f := UI.vbox(4)
		f.add_child(UI.label(lbl.to_upper(), UI.BODY, 13, Color(UI.PAPER, 0.8)))
		f.add_child(e)
		return f
	var user := UI.line_edit("2 to 14 letters or numbers")
	var pw := UI.line_edit("at least %d characters" % Accounts.MIN_PASSWORD, true, 64)
	var pw2 := UI.line_edit("", true, 64)
	v.add_child(field.call("Name", user))
	v.add_child(field.call("Password", pw))
	if reg:
		v.add_child(field.call("Password again", pw2))
	var err := UI.label("", UI.BOLD, 16, Color("#ff8fa3"))
	err.custom_minimum_size.y = 22
	v.add_child(err)
	var submit := func():
		var msg := ""
		if reg:
			if pw.text != pw2.text:
				msg = "The two passwords don't match."
			else:
				msg = Accounts.register(user.text, pw.text)
		else:
			msg = Accounts.login(user.text, pw.text)
		if msg != "":
			err.text = msg
			return
		main()
	for e in [user, pw, pw2]:
		e.text_submitted.connect(func(_t): submit.call())
	var guest := func():
		if back_to != "":
			main()
			return
		Accounts.play_as_guest()
		main()
	v.add_child(_actions([UI.btn("Create account" if reg else "Log in", "primary", true, submit), UI.btn("Back" if back_to != "" else "Play as guest", "ghost", true, guest)]))
	if Epic.available() and not Epic.signed_in():
		v.add_child(_epic_button(err))
	var saved := Accounts.saved_names()
	if saved.size() and not reg:
		v.add_child(UI.label("Accounts on this computer", UI.BODY, 15, Color(UI.PAPER, 0.8)))
		var chips := HFlowContainer.new()
		chips.add_theme_constant_override("h_separation", 6)
		for n in saved:
			chips.add_child(UI.chip(n, false, func():
				user.text = n
				pw.grab_focus()))
		v.add_child(chips)
	v.add_child(UI.para("Accounts are saved on this computer (the password is stored as a salted hash, never as text). Use a password you don't use anywhere else. Playing as a guest saves progress too, just not under a name. Online accounts will come with multiplayer.", 14, 0.75))
	_focus_later(user)


# ------------------------------------------------------------------ lobby shell
## The tabs across the top of the lobby (Q / E or the controller bumpers switch them).
const TABS := [["play", "Play"], ["loadout", "Loadout"], ["career", "Career"], ["settings", "Settings"]]
const CLASS_COL := {"light": "#1fb5ad", "medium": "#5ac8fa", "heavy": "#ff7a1a"}
const MAP_PIC := "res://assets/ui/maps/%s.jpg"
## the lobby toy's pose: standing, blaster held low
const IDLE_POSE := {"speed": 0.0, "grounded": true, "vy": 0.0, "crouch": 0.0, "aimPitch": -0.3, "reload": 0.0, "fireKick": 0.0, "hit": 0.0, "dashing": false, "sliding": false}
## the open tab ("" = a screen without the tab bar)
var tab := ""
var loadout_slot := "weapon"


## The lobby frame: shaded top and bottom edges over the map flyover, the tab bar with your coins and profile,
## and a Lobby button bottom-left on every tab but Play. in_match = opened from the pause menu: a dim screen with
## a heading and Back instead of the tabs. Returns the content area under the bar.
func _shell(t: String, in_match := false, heading := "", back_fn := Callable()) -> Control:
	_clear()
	tab = "" if in_match else t
	if in_match:
		root.add_child(UI.dim_backdrop())
	else:
		if current != "main":
			# every tab but the lobby itself: wash the map out so the panels read
			var wash := ColorRect.new()
			wash.color = Color(UI.INK, 0.6)
			wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
			wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			root.add_child(wash)
		root.add_child(_shade(true, 200, 0.92))
		root.add_child(_shade(false, 280, 0.88))
	var body := Control.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.offset_top = 96
	root.add_child(body)
	var bar := UI.hbox(4)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 36
	bar.offset_right = -36
	bar.offset_top = 14
	bar.offset_bottom = 84
	root.add_child(bar)
	if in_match:
		var hl := UI.title(heading, 46)
		hl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.add_child(hl)
		if current == "skins":
			bar.add_child(UI.label("● " + UI.thousands(Progress.coins), UI.BOLD, 22, UI.SUN))
		var bk := UI.btn("Back", "ghost", true, back_fn if back_fn.is_valid() else _go_back)
		bk.set_meta("is_back", true)
		bk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.add_child(bk)
		return body
	bar.add_child(_logo_small())
	var gap := Control.new()
	gap.custom_minimum_size.x = 30
	bar.add_child(gap)
	bar.add_child(_keycap("LB" if GInput.using_pad else "Q"))
	for tb in TABS:
		bar.add_child(_tab_btn(tb[1], tb[0] == t, func(): open_tab(tb[0])))
	bar.add_child(_keycap("RB" if GInput.using_pad else "E"))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(fill)
	var coins := UI.panel(UI.slant(Color(UI.INK, 0.8), 0.22, 2, Color(1, 1, 1, 0.14), Vector4(20, 8, 20, 6)))
	coins.add_child(UI.rich(UI.coin_bb(Progress.coins), 22))
	coins.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(coins)
	var gap2 := Control.new()
	gap2.custom_minimum_size.x = 8
	bar.add_child(gap2)
	bar.add_child(_profile_btn())
	if current != "main":
		body.offset_bottom = -70
		var bk := UI.btn("Back" if back_fn.is_valid() else "Lobby", "ghost", true, back_fn if back_fn.is_valid() else main)
		bk.set_meta("is_back", true)
		root.add_child(bk)
		_pin(bk, 0.0, 1.0, Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BEGIN)
		bk.offset_left = 36
		bk.offset_top = -20
		bk.offset_bottom = -20
	return body


func open_tab(id: String) -> void:
	match id:
		"play":
			main()
		"loadout":
			collection("main")
		"career":
			career()
		"settings":
			settings_screen("main")


## Next / previous tab (Q / E, the bumpers). False when no tab bar is showing.
func tab_step(d: int) -> bool:
	if tab == "":
		return false
	var ids: Array = TABS.map(func(x): return x[0])
	open_tab(ids[wrapi(ids.find(tab) + d, 0, ids.size())])
	return true


func _unhandled_input(e: InputEvent) -> void:
	if tab == "" or not (e is InputEventKey) or not e.pressed or e.echo or Engine.has_meta("dev_noinput"):
		return
	if input and input.capturing():
		return
	var k := (e as InputEventKey).physical_keycode
	if k == KEY_Q or k == KEY_E:
		get_viewport().set_input_as_handled()
		tab_step(-1 if k == KEY_Q else 1)


## A fade from ink at one edge of the screen (keeps the bar and the buttons readable over the map).
func _shade(top: bool, h: float, a: float) -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, Color(UI.INK, a if top else 0.0))
	g.set_color(1, Color(UI.INK, 0.0 if top else a))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 64
	var tr := TextureRect.new()
	tr.texture = gt
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
	if top:
		tr.offset_bottom = h
	else:
		tr.offset_top = -h
	return tr


## Left-to-right fade (the pause menu's backing).
func _shade_h(a0: float, a1: float) -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, Color(UI.INK, a0))
	g.set_color(1, Color(UI.INK, a1))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 64
	gt.height = 4
	var tr := TextureRect.new()
	tr.texture = gt
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.mouse_filter = Control.MOUSE_FILTER_STOP
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return tr


func _logo_small() -> Control:
	var h := UI.hbox(10)
	for p in [["TOYBOX", UI.SUN, UI.ORANGE], ["MAYHEM", UI.TEAL, Color("#0f7a74")]]:
		var l := UI.label(p[0], UI.DISPLAY, 36, p[1])
		l.add_theme_color_override("font_outline_color", UI.INK)
		l.add_theme_constant_override("outline_size", 6)
		l.add_theme_color_override("font_shadow_color", p[2])
		l.add_theme_constant_override("shadow_offset_y", 3)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(l)
	return h


## A little key / button cap ("Q", "LB").
static func _keycap(text: String) -> Control:
	var p := UI.panel(UI.sb(Color(UI.INK, 0.85), 4, 2, Color(1, 1, 1, 0.35), Vector4(7, 1, 7, 1)))
	p.add_child(UI.label(text, UI.BOLD, 14, Color(UI.PAPER, 0.85)))
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## A tab: plain display text, the open one sunny with a thick underline.
static func _tab_btn(text: String, on: bool, f: Callable, size := 30) -> Button:
	var b := Button.new()
	b.text = text.to_upper()
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_override("font", UI.DISPLAY)
	b.add_theme_font_size_override("font_size", size)
	var pad := Vector4(16, 10, 16, 6)
	var n := UI.sb(Color(0, 0, 0, 0), 0, 0, Color.TRANSPARENT, pad)
	var a := UI.sb(Color(0, 0, 0, 0), 0, 0, Color.TRANSPARENT, pad)
	a.border_width_bottom = 5
	a.border_color = UI.SUN
	var hv := UI.sb(Color(1, 1, 1, 0.08), 0, 0, Color.TRANSPARENT, pad)
	hv.border_width_bottom = 5
	hv.border_color = Color(1, 1, 1, 0.5)
	b.add_theme_stylebox_override("normal", a if on else n)
	b.add_theme_stylebox_override("hover", a if on else hv)
	b.add_theme_stylebox_override("pressed", a)
	b.add_theme_stylebox_override("focus", UI._focus_ring(4))
	b.add_theme_color_override("font_color", UI.SUN if on else Color(UI.PAPER, 0.72))
	b.add_theme_color_override("font_hover_color", UI.SUN if on else UI.PAPER)
	b.add_theme_color_override("font_focus_color", UI.SUN if on else UI.PAPER)
	b.add_theme_color_override("font_pressed_color", UI.SUN)
	b.add_theme_color_override("font_hover_pressed_color", UI.SUN)
	UI._wire(b, f)
	return b


## Your name and account kind, top right; opens the account card.
func _profile_btn() -> Button:
	var acct := Accounts.current()
	var b := Button.new()
	b.focus_mode = Control.FOCUS_ALL
	var pad := Vector4(20, 6, 20, 6)
	var n := UI.slant(Color(UI.INK, 0.8), 0.22, 2, Color(1, 1, 1, 0.14), pad)
	var hv := UI.slant(UI.GRAPE3, 0.22, 2, UI.SUN, pad)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", hv)
	b.add_theme_stylebox_override("pressed", hv)
	b.add_theme_stylebox_override("focus", UI._focus_ring(4, 0.22))
	var kind := "GUEST" if acct.guest else ("EPIC GAMES" if acct.get("epic", false) else "LOCAL ACCOUNT")
	var nm: String = str(acct.name).to_upper()
	var v := UI.vbox(0)
	v.add_child(UI.label(kind, UI.BOLD, 12, Color(UI.PAPER, 0.65)))
	v.add_child(UI.label(nm, UI.DISPLAY, 24, UI.SUN))
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = pad.x
	v.offset_right = -pad.z
	v.offset_top = pad.y
	v.offset_bottom = -pad.w
	var w := maxf(UI.DISPLAY.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x, UI.BOLD.get_string_size(kind, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x)
	b.custom_minimum_size = Vector2(w + pad.x + pad.z + 8, 64)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UI._wire(b, account_screen)
	return b


## Who's playing: switch account, log out, Epic sign-in / out.
func account_screen() -> void:
	current = "account"
	var acct := Accounts.current()
	var v := _screen(560)
	v.add_child(UI.title("Account", 40))
	var who_line := "Playing as a guest" if acct.guest else ("Signed in with Epic Games" if acct.get("epic", false) else "Local account on this computer")
	v.add_child(UI.label(who_line.to_upper(), UI.BOLD, 13, Color(UI.PAPER, 0.7)))
	v.add_child(UI.label(str(acct.name).to_upper(), UI.DISPLAY, 34, UI.SUN))
	v.add_child(UI.rich(UI.coin_bb(Progress.coins) + "    [color=#fff8ecaa]%d / %d achievements[/color]" % [Achievements.unlocked_ids().size(), Achievements.LIST.size()], 18))
	var err := UI.label("", UI.BOLD, 15, Color("#ff8fa3"))
	var acts := []
	if acct.get("epic", false) and Epic.available():
		if Epic.signed_in():
			acts.append(UI.btn("Sign out", "", true, func():
				await Epic.sign_out()
				main()))
		elif not Epic.busy():
			acts.append(UI.btn("Sign in again", "", true, func():
				await Epic.sign_in_with_portal()
				main()))
	else:
		acts.append(UI.btn("Log in" if acct.guest else "Switch account", "", true, func(): login("login", "main")))
		if not acct.guest:
			acts.append(UI.btn("Log out", "", true, func():
				Accounts.logout()
				main()))
	var bk := UI.btn("Back", "ghost", true, main)
	bk.set_meta("is_back", true)
	acts.append(bk)
	v.add_child(_actions(acts))
	if Epic.available() and not Epic.signed_in() and not acct.get("epic", false):
		v.add_child(_epic_button(err))
	v.add_child(err)
	_focus_later(acts[0])


func _player_name() -> String:
	var n: String = Settings.get_v("playerName")
	if n == "" or n == "You":
		n = str(Accounts.current().name)
	return n


# ------------------------------------------------------------------ lobby (Play tab)
## The free starting playstyles, one per class: shown once on the way to the lobby while any is untaken.
var starter_skipped := false
var starter_picks := {}  # class -> playstyle


func starter() -> void:
	current = "starter"
	var v := _screen(1240)
	v.add_child(UI.title("Choose your starting playstyles", 40))
	v.add_child(UI.para("One for each class, free. You keep its weapon, ability and two gadgets. Everything else is bought with coins."))
	var cols := UI.hbox(14)
	var first: Control = null
	var waiting := 0
	for c in Cfg.CLASS_ORDER:
		var col := UI.vbox(8)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(UI.label(str(Cfg.CLASSES[c].name).to_upper(), UI.DISPLAY, 28, U.col(CLASS_COL[c])))
		var open := Loadout.free_start(c)
		if open and not starter_picks.has(c):
			waiting += 1
		for st in Loadout.PLAYSTYLES[c]:
			var on: bool = starter_picks.get(c, {}).get("id", "") == st.id if open else Progress.started.get(c, "") == st.id
			var b := _card(on, U.col(CLASS_COL[c]), 108, func():
				if Loadout.free_start(c):
					starter_picks[c] = st
					starter())
			b.disabled = not open
			var h := UI.hbox(8)
			var t := UI.vbox(0)
			t.alignment = BoxContainer.ALIGNMENT_CENTER
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			t.add_child(UI.label(str(st.name).to_upper(), UI.DISPLAY, 24, UI.SUN if on else UI.PAPER))
			t.add_child(UI.label(_wname(st.gun), UI.BOLD, 14, UI.PAPER))
			for line in [Cfg.ABILITIES[st.ability].name, "%s, %s" % [Cfg.GADGETS[st.gadgets[0]].name, Cfg.GADGETS[st.gadgets[1]].name]]:
				var l := UI.label(line, UI.BODY, 12, Color(UI.PAPER, 0.65))
				l.clip_text = true
				t.add_child(l)
			h.add_child(t)
			var pic := _thumb(st.gun, Vector2i(300, 160))
			pic.custom_minimum_size = Vector2(130, 0)
			h.add_child(pic)
			_fill(b, h, Vector4(16, 4, 8, 4))
			col.add_child(b)
			if on or first == null:
				first = b
		cols.add_child(col)
	v.add_child(cols)
	var go := UI.btn("Start playing" if waiting == 0 else "Pick %d more" % waiting, "primary", true, func():
		for c in starter_picks:
			Loadout.claim_start(c, starter_picks[c])
		starter_picks = {}
		audio.fanfare(true)
		main())
	go.disabled = waiting > 0
	var later := UI.btn("Later", "ghost", true, func():
		starter_skipped = true
		starter_picks = {}
		main())
	later.set_meta("is_back", true)
	v.add_child(_actions([go, later]))
	_focus_later(go if waiting == 0 else first)


func main() -> void:
	if not starter_skipped and not Engine.has_meta("dev_noinput") and Cfg.CLASS_ORDER.any(func(c): return Loadout.free_start(c)):
		starter()
		return
	current = "main"
	back = "main"
	if not Modes.MODE_ORDER.has(mode):
		mode = "ffa"
	var body := _shell("play")
	# your toy on a podium, centre stage
	var stage := _toy_stage()
	body.add_child(stage)
	stage.anchor_left = 0.27
	stage.anchor_right = 0.73
	stage.anchor_top = 0.0
	stage.anchor_bottom = 0.84
	stage.offset_left = 0
	stage.offset_right = 0
	stage.offset_top = 0
	stage.offset_bottom = 0
	# name plate under it
	var cls := Loadout.cls()
	var plate := UI.vbox(4)
	var nm := UI.label(_player_name().to_upper(), UI.DISPLAY, 44, UI.PAPER)
	nm.add_theme_color_override("font_outline_color", UI.INK)
	nm.add_theme_constant_override("outline_size", 8)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate.add_child(nm)
	var tags := UI.hbox(10)
	tags.alignment = BoxContainer.ALIGNMENT_CENTER
	var g := Loadout.gun()
	var gname: String = Cfg.MELEE[g].name if Cfg.MELEE.has(g) else Cfg.WEAPONS[g].name
	tags.add_child(_tag("%s  %d HP" % [Cfg.CLASSES[cls].name.to_upper(), int(Cfg.CLASSES[cls].health)], U.col(CLASS_COL[cls]), UI.INK))
	tags.add_child(_tag(gname.to_upper(), Color(UI.INK, 0.85), UI.PAPER))
	if Loadout.abilities()[0] != "":
		tags.add_child(_tag(Cfg.ABILITIES[Loadout.abilities()[0]].name.to_upper(), Color(UI.INK, 0.85), UI.PAPER))
	for i in 2:
		if Loadout.gadget("", i) != "":
			tags.add_child(_tag(Cfg.GADGETS[Loadout.gadget("", i)].name.to_upper(), Color(UI.INK, 0.85), UI.PAPER))
	plate.add_child(tags)
	body.add_child(plate)
	_pin(plate, 0.5, 0.82, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_END)
	# left: other ways to play + the achievements you're closest to
	var left := UI.vbox(12)
	left.custom_minimum_size.x = 400
	left.add_child(_feature("Story", "Fallen City  /  Survive the meteor shower and bring Dazzle home.", UI.SUN, story_menu))
	left.add_child(_feature("Training Range", "Endless ammo, dummies that never shoot back, and any blaster to try.", UI.TEAL, func(): cb.start.call(difficulty, "training")))
	left.add_child(_feature("Play with friends", "Host a room or join one with a code.", UI.PINK, func(): online_screen()))
	left.add_child(_next_achievements())
	body.add_child(left)
	_pin(left, 0.0, 0.0, Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_END)
	left.offset_left = 36
	left.offset_top = 12
	left.offset_right = 36
	left.offset_bottom = 12
	# right: the chosen game and the big PLAY button
	var right := UI.vbox(14)
	right.custom_minimum_size.x = 450
	if Updates.supported():
		init_updates()
		update_tile = UI.btn("Game updates","ghost",true,update_screen)
		right.add_child(update_tile)
		refresh_update()
	right.add_child(_mode_card())
	var go := UI.btn("Play", "primary", false, play)
	go.alignment = HORIZONTAL_ALIGNMENT_CENTER
	go.add_theme_font_size_override("font_size", 66)
	go.custom_minimum_size = Vector2(450, 104)
	right.add_child(go)
	body.add_child(right)
	_pin(right, 1.0, 1.0, Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_BEGIN)
	right.offset_left = -40
	right.offset_right = -40
	right.offset_top = -30
	right.offset_bottom = -30
	var hint := UI.label("Mouse and keyboard or a controller: press any button on it to switch.", UI.BODY, 14, Color(UI.PAPER, 0.55), true)
	body.add_child(hint)
	_pin(hint, 0.0, 1.0, Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BEGIN)
	hint.offset_left = 38
	hint.offset_right = 38
	hint.offset_top = -24
	hint.offset_bottom = -24
	_focus_later(go)


## Start the chosen game (rebuilding the world first when it's on another map).
func _start_match(quick := false) -> void:
	if not Modes.MODE_ORDER.has(mode):
		mode = "ffa"
	var selected := "quick" if quick else mode
	if map_id == Maps.selected().id:
		cb.start.call(difficulty, selected)
		return
	# maps are built when the world loads: save the choice and rebuild, coming straight back into the match
	Settings.set_v("map", map_id)
	resume_mode = selected
	var lv := _screen(480)
	lv.add_child(UI.title("Loading " + Maps.get_map(map_id).name, 40))
	lv.add_child(UI.para("The match starts as soon as the map is built."))
	cb.load_map.call(map_id, mode)


## A small slanted label.
static func _tag(text: String, bg: Color, fg: Color) -> Control:
	var p := UI.panel(UI.slant(bg, 0.22, 0, Color.TRANSPARENT, Vector4(14, 4, 14, 2), 2))
	p.add_child(UI.label(text, UI.DISPLAY, 17, fg))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## A big tile on the lobby's left with a coloured stripe.
func _feature(title_text: String, desc: String, col: Color, f: Callable) -> Button:
	var b := UI.choice(title_text, desc, false, f, "", 30, 14)
	var pad := Vector4(14, 12, 14, 12)
	var n := UI.sb(Color(UI.INK, 0.8), 6, 0, Color.TRANSPARENT, pad)
	n.border_width_left = 8
	n.border_color = col
	var h := UI.sb(Color(UI.GRAPE3, 0.95), 6, 0, Color.TRANSPARENT, pad)
	h.border_width_left = 8
	h.border_color = col
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	return b


## The three achievements you're closest to, with progress bars.
func _next_achievements() -> Control:
	var p := UI.panel(UI.sb(Color(UI.INK, 0.8), 6, 0, Color.TRANSPARENT, Vector4(18, 14, 18, 14)))
	var v := UI.vbox(6)
	var head := UI.hbox(8)
	var ht := UI.label("NEXT ACHIEVEMENTS", UI.DISPLAY, 22, UI.SUN)
	ht.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(ht)
	head.add_child(UI.label("%d / %d" % [Achievements.unlocked_ids().size(), Achievements.LIST.size()], UI.BOLD, 15, Color(UI.PAPER, 0.7)))
	v.add_child(head)
	var cands := []
	for d in Achievements.LIST:
		if Achievements.is_done(d.id):
			continue
		var pr := Achievements.progress_of(d)
		var k := float(pr.have) / float(pr.goal) if not pr.is_empty() and pr.goal > 0 else -1.0
		cands.append([k, d, pr])
	cands.sort_custom(func(a, b): return a[0] > b[0])
	if cands.is_empty():
		v.add_child(UI.para("Every achievement unlocked. Nice!", 15))
	for c in cands.slice(0, 3):
		var d: Dictionary = c[1]
		var pr: Dictionary = c[2]
		var row := UI.hbox(8)
		var a := UI.label(d.name, UI.BOLD, 16)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(a)
		row.add_child(UI.label("%d XP" % d.xp, UI.BOLD, 13, Color(UI.SUN, 0.85)))
		v.add_child(row)
		if pr.is_empty():
			v.add_child(UI.para(d.desc, 13, 0.7, 360))
		else:
			v.add_child(_progress(pr.have, pr.goal))
	p.add_child(v)
	return p


static func _progress(have: int, goal: int) -> Control:
	var h := UI.hbox(8)
	var bar := ProgressBar.new()
	bar.max_value = goal
	bar.value = have
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 10)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_theme_stylebox_override("background", UI.slant(Color(1, 1, 1, 0.16), 0.4, 0, Color.TRANSPARENT, Vector4(), 1))
	bar.add_theme_stylebox_override("fill", UI.slant(UI.SUN, 0.4, 0, Color.TRANSPARENT, Vector4(), 1))
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(bar)
	var t := UI.label("%s / %s" % [UI.thousands(have), UI.thousands(goal)], UI.BODY, 13, Color(UI.PAPER, 0.75))
	t.custom_minimum_size.x = 92
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(t)
	return h


## The chosen game: the map's picture, the mode, map and difficulty. Opens the game picker.
func _mode_card() -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(450, 176)
	b.focus_mode = Control.FOCUS_ALL
	b.clip_contents = true
	b.add_theme_stylebox_override("normal", UI.sb(Color(1, 1, 1, 0.22), 6))
	b.add_theme_stylebox_override("hover", UI.sb(UI.SUN, 6))
	b.add_theme_stylebox_override("pressed", UI.sb(UI.SUN, 6))
	b.add_theme_stylebox_override("focus", UI._focus_ring(6))
	var pic := _map_picture(map_id)
	b.add_child(pic)
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for o in ["offset_left", "offset_top"]:
		pic.set(o, 3)
	for o in ["offset_right", "offset_bottom"]:
		pic.set(o, -3)
	var sh := _shade(false, 150, 0.95)
	b.add_child(sh)
	var v := UI.vbox(-2)
	b.add_child(v)
	_pin(v, 0.0, 1.0, Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BEGIN)
	v.offset_left = 18
	v.offset_right = 18
	v.offset_top = -12
	v.offset_bottom = -12
	v.add_child(UI.label("SELECTED GAME  -  CLICK TO CHANGE", UI.BOLD, 12, Color(UI.PAPER, 0.75)))
	var mn := UI.label(str(Modes.MODES[mode].name).to_upper(), UI.DISPLAY, 36, UI.SUN)
	mn.add_theme_color_override("font_outline_color", UI.INK)
	mn.add_theme_constant_override("outline_size", 6)
	v.add_child(mn)
	v.add_child(UI.label("%s  -  %s" % [Maps.get_map(map_id).name, difficulty.capitalize()], UI.BOLD, 17))
	var badge := _tag("CHANGE", UI.SUN, UI.INK)
	b.add_child(badge)
	_pin(badge, 1.0, 0.0, Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_END)
	badge.offset_left = -14
	badge.offset_right = -14
	badge.offset_top = 12
	badge.offset_bottom = 12
	UI._wire(b, play)
	return b


## The map's photo (assets/ui/maps/<id>.jpg, made with --screen=mapthumb) or a plain backing without one.
func _map_picture(id: String) -> Control:
	var path := MAP_PIC % id
	if ResourceLoader.exists(path):
		var tr := TextureRect.new()
		tr.texture = load(path)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return tr
	var c := ColorRect.new()
	c.color = UI.GRAPE2
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Your toy in its own little 3D world (a SubViewport over the map flyover), on a podium in its class colour.
func _toy_stage(def: Dictionary = {}, cls := "", g := "") -> Control:
	if def.is_empty():
		def = Chars.CHARACTERS.player
		cls = Loadout.cls()
		g = Loadout.gun()
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	svc.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Lighting.environment({"background": "#000000", "fog": ["#000000", 1000.0, 2000.0], "exposure": 1.0, "hemi": ["#fff1dc", "#5a4a80", 1.3]})
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.fog_enabled = false
	env.environment.glow_enabled = false
	vp.add_child(env)
	var col := U.col(CLASS_COL[cls]) if CLASS_COL.has(cls) else UI.SUN
	var key := DirectionalLight3D.new()
	key.light_color = U.col("#ffe2b8")
	key.light_energy = 2.6 * Lighting.SUN_SCALE
	vp.add_child(key)
	key.look_at_from_position(Vector3(2.5, 4, 3), Vector3(0, 0.8, 0), Vector3.UP)
	var rim := OmniLight3D.new()
	rim.light_color = col
	rim.light_energy = 6.0
	rim.omni_range = 6.0
	rim.position = Vector3(-1.4, 2.2, -1.6)
	vp.add_child(rim)
	var cam := Camera3D.new()
	cam.fov = 26
	cam.near = 0.1
	cam.far = 50
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.25, 6.2), Vector3(0, 0.82, 0), Vector3.UP)
	# podium: a fat toy disc with a glowing ring
	var disc := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 0.85
	dm.bottom_radius = 0.92
	dm.height = 0.18
	disc.mesh = dm
	var pm := StandardMaterial3D.new()
	pm.albedo_color = UI.GRAPE2
	pm.roughness = 0.45
	disc.material_override = pm
	disc.position.y = -0.09
	vp.add_child(disc)
	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.86
	rm.outer_radius = 0.93
	ring.mesh = rm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = col
	gm.emission_enabled = true
	gm.emission = col
	gm.emission_energy_multiplier = 2.5
	ring.material_override = gm
	ring.position.y = 0.0
	vp.add_child(ring)
	var rig := ToyRig.new(def)
	if Cfg.MELEE.has(g):
		rig.set_melee(0.0, g, 0.5, true)
	elif g != "":
		var gun := WeaponModel.build(g)
		if Finishes.selected(g) != "":
			Finishes.new().mount(gun,g)
		rig.set_weapon(gun)
	vp.add_child(rig)
	preview = {"rig": rig}
	return svc


# ------------------------------------------------------------------ game picker (from the lobby's mode card)
## A scrolling, centred column under the tab bar. Returns the column.
func _page(body: Control, heading: String, width := 1320.0) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.offset_left = 36
	sc.offset_right = -36
	sc.offset_top = 6
	sc.offset_bottom = -6
	body.add_child(sc)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sc.add_child(hb)
	var v := UI.vbox(12)
	v.custom_minimum_size.x = minf(width, root.size.x - 90)
	hb.add_child(v)
	if heading != "":
		v.add_child(UI.title(heading, 50))
	return v


static func _section(text: String) -> Control:
	var h := UI.hbox(10)
	var bar := ColorRect.new()
	bar.color = UI.SUN
	bar.custom_minimum_size = Vector2(6, 22)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(bar)
	h.add_child(UI.label(text.to_upper(), UI.DISPLAY, 24, Color(UI.PAPER, 0.9)))
	return h


func play() -> void:
	current = "play"
	if not Modes.MODE_ORDER.has(mode):
		mode = "ffa"
	var body := _shell("play")
	var v := _page(body, "Choose your game")
	v.add_child(_section("Map"))
	var maps := UI.grid(Maps.MAP_ORDER.size(), 14, 14)
	var first: Control = null
	for id in Maps.MAP_ORDER:
		var t := _map_tile(id)
		maps.add_child(t)
		if id == map_id:
			first = t
	v.add_child(maps)
	v.add_child(UI.para(Maps.get_map(map_id).blurb, 15, 0.8))
	v.add_child(_section("Mode"))
	var modes := UI.grid(4, 14, 14)
	for id in Modes.MODE_ORDER:
		var m: Dictionary = Modes.MODES[id]
		modes.add_child(UI.choice(m.short, m.blurb, id == mode, func():
			mode = id
			play(), MODE_TAGS[id], 20, 13))
	modes.add_child(UI.choice("Legacy", "The very first Toybox Mayhem, exactly as it was on October 17. Plays right here in the game window.", false, func():
		var how := Legacy.open()
		if how == "embedded":
			legacy_screen()
		elif how == "":
			OS.alert("Couldn't open the October build.", "Legacy"), "The original", 20, 13))
	v.add_child(modes)
	var seats := Squad.mates_for(mode)
	if seats > 0:
		v.add_child(_section("Your squad"))
		v.add_child(UI.para("Pick the toy%s on your team and what %s carr%s. Bots only: online, the host's room decides." % ["" if seats == 1 else "s", "it" if seats == 1 else "they", "ies" if seats == 1 else "y"], 15, 0.8))
		var row := UI.grid(3, 14, 14)
		var picks := Squad.picks()
		for i in seats:
			row.add_child(_mate_card(i, picks[i]))
		v.add_child(row)
	v.add_child(_section("Weather"))
	v.add_child(_weather_row(play))
	v.add_child(_section("Difficulty"))
	var seg := UI.hbox(14)
	for o in [["easy", "Easy", "Slow reactions, loose aim. Good for learning the room."], ["normal", "Normal", "Toys that fight back and use cover."], ["hard", "Hard", "Fast, accurate, and they go for heads."]]:
		seg.add_child(UI.choice(o[1], o[2], o[0] == difficulty, func():
			difficulty = o[0]
			Settings.set_v("difficulty", difficulty)
			play(), "", 26, 14))
	v.add_child(seg)
	var ok := UI.btn("Quick Play", "", false, func(): _start_match(true))
	ok.custom_minimum_size.x = 260
	var now := UI.btn("Play " + str(Modes.MODES[mode].short), "primary", false, _start_match)
	var actions := _actions([ok, now])
	body.offset_bottom = -92
	root.add_child(actions)
	_pin(actions, 1.0, 1.0, Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_BEGIN)
	actions.offset_left = -36
	actions.offset_right = -36
	actions.offset_top = -14
	actions.offset_bottom = -14
	_focus_later(first if first else ok)


## Random, or one of the four weathers (online, the host's pick counts).
func _weather_row(refresh: Callable) -> Control:
	var row := UI.hbox(10)
	var cur := str(Settings.get_v("weather"))
	for id in ["random"] + Weather.TYPES:
		var c := UI.chip(Weather.NAMES[id], id == cur, func():
			Settings.set_v("weather", id)
			refresh.call(), 18)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(c)
	return row


## A map tile: its photo with the name along the bottom, framed in yellow when chosen.
func _map_tile(id: String) -> Button:
	var chosen := id == map_id
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 150)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_ALL
	b.clip_contents = true
	var fr := 5 if chosen else 2
	b.add_theme_stylebox_override("normal", UI.sb(UI.SUN if chosen else Color(1, 1, 1, 0.2), 6))
	b.add_theme_stylebox_override("hover", UI.sb(UI.SUN if chosen else UI.PAPER, 6))
	b.add_theme_stylebox_override("pressed", UI.sb(UI.SUN, 6))
	b.add_theme_stylebox_override("focus", UI._focus_ring(6))
	var pic := _map_picture(id)
	b.add_child(pic)
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pic.offset_left = fr
	pic.offset_top = fr
	pic.offset_right = -fr
	pic.offset_bottom = -fr
	b.add_child(_shade(false, 90, 0.95))
	var nm := UI.label(Maps.get_map(id).name.to_upper(), UI.DISPLAY, 26, UI.SUN if chosen else UI.PAPER)
	nm.add_theme_color_override("font_outline_color", UI.INK)
	nm.add_theme_constant_override("outline_size", 6)
	b.add_child(nm)
	_pin(nm, 0.0, 1.0, Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BEGIN)
	nm.offset_left = 14
	nm.offset_right = 14
	nm.offset_top = -10
	nm.offset_bottom = -10
	if chosen:
		var badge := _tag("SELECTED", UI.SUN, UI.INK)
		b.add_child(badge)
		_pin(badge, 1.0, 0.0, Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_END)
		badge.offset_left = -12
		badge.offset_right = -12
		badge.offset_top = 12
		badge.offset_bottom = 12
	UI._wire(b, func():
		map_id = id
		play())
	return b


## A teammate seat on the Play screen: who it is and what it carries; opens squad_mate().
func _mate_card(i: int, p: Dictionary) -> Button:
	var col := U.col(Chars.CHARACTERS[p.bot].accent) if p.bot != "" else Color(UI.PAPER, 0.5)
	var b := UI.choice(Squad.bot_name(p), Squad.describe(p), false, func(): squad_mate(i), "TEAMMATE %d" % (i + 1), 24, 14)
	var pad := Vector4(16, 12, 16, 12)
	var n := UI.sb(Color(UI.INK, 0.8), 6, 0, Color.TRANSPARENT, pad)
	n.border_width_left = 8
	n.border_color = col
	var h := UI.sb(Color(UI.GRAPE3, 0.95), 6, 0, Color.TRANSPARENT, pad)
	h.border_width_left = 8
	h.border_color = col
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	return b


## The Legacy page is a child window below this bar (see Legacy); Back closes it.
func legacy_screen() -> void:
	current = "legacy"
	_clear()
	var bg := ColorRect.new()
	bg.color = Color(UI.INK, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var bar := UI.hbox(16)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 16
	bar.offset_top = 6
	bar.offset_right = -16
	bar.custom_minimum_size.y = 44
	root.add_child(bar)
	var back := UI.btn("Back", "", false, func():
		Legacy.close()
		play())
	bar.add_child(back)
	bar.add_child(UI.label("Legacy: Toybox Mayhem, 17 October 2026 (the original build)", UI.BOLD, 18, UI.PAPER))
	_focus_later(back)


## Edit one teammate: the toy (or a random one), then its class, weapon, ability and gadget ("its choice"
## leaves that to the bot). Saved straight away (Squad.set_pick).
func squad_mate(i: int) -> void:
	current = "squad"
	var p: Dictionary = Squad.picks()[i]
	var body := _shell("play", false, "", play)
	var set_p := func(k: String, val: String) -> void:
		var q: Dictionary = p.duplicate()
		q[k] = val
		if k == "cls":
			q.gun = ""
			q.ability = ""
			q.gadget = ""
		Squad.set_pick(i, q)
		squad_mate(i)
	var cols := UI.hbox(22)
	cols.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cols.offset_left = 36
	cols.offset_right = -36
	cols.offset_top = 6
	cols.offset_bottom = -6
	body.add_child(cols)
	# 1. which toy
	var left := UI.vbox(10)
	left.custom_minimum_size.x = 380
	left.add_child(_section("Teammate %d: toy" % (i + 1)))
	var lsc := ScrollContainer.new()
	lsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lsc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var toys := UI.grid(2, 8, 8)
	toys.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var first: Control = null
	var taken := {}
	var all := Squad.picks()
	for j in Squad.MAX:
		if j != i and all[j].bot != "":
			taken[all[j].bot] = j
	var rt := _item_tile("Random toy", "", Color(UI.PAPER, 0.5), "", p.bot == "", func(): set_p.call("bot", ""), 19)
	toys.add_child(rt)
	if p.bot == "":
		first = rt
	for id in Chars.ALL_BOTS:
		var c: Dictionary = Chars.CHARACTERS[id]
		var t := _item_tile(c.name, ("in seat %d (swaps)" % (taken[id] + 1)) if taken.has(id) else "", U.col(c.accent), "", p.bot == id, func(): set_p.call("bot", id), 19)
		toys.add_child(t)
		if p.bot == id:
			first = t
	lsc.add_child(toys)
	left.add_child(lsc)
	cols.add_child(left)
	# 2. the toy on its podium
	var mid := UI.panel(UI.sb(Color(UI.INK, 0.74), 6, 0, Color.TRANSPARENT, Vector4(22, 16, 22, 16)))
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var mv := UI.vbox(8)
	var g: String = p.gun
	if g == "" and p.cls != "":
		g = (Cfg.CLASSES[p.cls].guns as Array)[0]
	var stage := _toy_stage(Chars.CHARACTERS[p.bot] if p.bot != "" else Chars.CHARACTERS.player, p.cls, g)
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.custom_minimum_size.y = 320
	mv.add_child(stage)
	if p.bot == "":
		stage.modulate = Color(0.15, 0.15, 0.2, 1)
		var q := UI.label("?", UI.DISPLAY, 120, UI.SUN)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		stage.add_child(q)
		q.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mv.add_child(UI.title(Squad.bot_name(p), 44))
	mv.add_child(UI.para(Squad.describe(p), 17, 0.9))
	mv.add_child(UI.para("Changes are saved. They apply to your team in Team Deathmatch, Duo Showdown, Toy Box Takeover and Conquest (as many teammates as the mode has).", 14, 0.65))
	mid.add_child(mv)
	cols.add_child(mid)
	# 3. gear
	var right := UI.vbox(10)
	right.custom_minimum_size.x = 520
	var rsc := ScrollContainer.new()
	rsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rsc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var rv := UI.vbox(10)
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rsc.add_child(rv)
	var own := Color(UI.PAPER, 0.5)
	rv.add_child(_section("Class"))
	var cg := UI.grid(2, 8, 8)
	cg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cg.add_child(_item_tile("Its choice", "the bot picks", own, "", p.cls == "", func(): set_p.call("cls", ""), 19))
	for c in Cfg.CLASS_ORDER:
		cg.add_child(_item_tile(Cfg.CLASSES[c].name, "%d health" % int(Cfg.CLASSES[c].health), U.col(CLASS_COL[c]), "", p.cls == c, func(): set_p.call("cls", c), 19))
	rv.add_child(cg)
	if p.cls != "":
		var cd: Dictionary = Cfg.CLASSES[p.cls]
		rv.add_child(_section("Weapon"))
		var wg := UI.grid(2, 8, 8)
		wg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wg.add_child(_item_tile("Its choice", "", own, "", p.gun == "", func(): set_p.call("gun", ""), 19))
		for id in cd.guns:
			wg.add_child(_item_tile(Cfg.WEAPONS[id].name, Cfg.WEAPONS[id].category, U.col(_wcolor(id)), "", p.gun == id, func(): set_p.call("gun", id), 19))
		for mel in cd.melees:
			wg.add_child(_item_tile(Cfg.MELEE[mel].name, "Melee", U.col(Cfg.MELEE[mel].color), "", p.gun == mel, func(): set_p.call("gun", mel), 19))
		rv.add_child(wg)
		rv.add_child(_section("Ability"))
		var ag := UI.grid(2, 8, 8)
		ag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ag.add_child(_item_tile("Its choice", "", own, "", p.ability == "", func(): set_p.call("ability", ""), 19))
		for id in cd.abilities:
			ag.add_child(_item_tile(Cfg.ABILITIES[id].name, "", UI.SHIELD, "", p.ability == id, func(): set_p.call("ability", id), 19))
		rv.add_child(ag)
		rv.add_child(_section("Gadget"))
		var gg := UI.grid(2, 8, 8)
		gg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gg.add_child(_item_tile("Its choice", "", own, "", p.gadget == "", func(): set_p.call("gadget", ""), 19))
		for id in Loadout.gadgets_ready(p.cls):
			gg.add_child(_item_tile(Cfg.GADGETS[id].name, "", UI.PINK, "", p.gadget == id, func(): set_p.call("gadget", id), 19))
		rv.add_child(gg)
	right.add_child(rsc)
	var done := UI.btn("Done", "primary", false, play)
	right.add_child(done)
	cols.add_child(right)
	_focus_later(first)


## Pin a control at a fraction of the screen (like CSS left/top percentages); it keeps its own minimum size
## and grows away from that point. Works whatever size the screen is now or later.
static func _pin(c: Control, ax: float, ay: float, gh: Control.GrowDirection, gv: Control.GrowDirection) -> void:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = 0
	c.offset_right = 0
	c.offset_top = 0
	c.offset_bottom = 0
	c.grow_horizontal = gh
	c.grow_vertical = gv


func _loadout_bb() -> String:
	var c := Loadout.cls()
	var g := Loadout.gun()
	var ab := Loadout.abilities()
	var gname: String = Cfg.MELEE[g].name if Cfg.MELEE.has(g) else Cfg.WEAPONS[g].name
	return "[font_size=13][color=#fff8ecbf]Class[/color][/font_size] %s     [font_size=13][color=#fff8ecbf]Weapon[/color][/font_size] %s     [font_size=13][color=#fff8ecbf]Ability[/color][/font_size] %s     [font_size=13][color=#fff8ecbf]Gadget[/color][/font_size] %s" % [
		UI.d(Cfg.CLASSES[c].name, 17), UI.d(gname, 17), UI.d(ABILITY_INFO[ab[0]].short if ab[0] != "" else "none", 17), UI.d(" + ".join(Loadout.gadget_pair().filter(func(x): return x != "").map(func(x): return Cfg.GADGETS[x].short)) if Loadout.gadget() != "" else "none", 17)]


# ------------------------------------------------------------------ online
## Multiplayer: host a room, or join a friend's with its code.
func online_screen(msg := "") -> void:
	current = "online"
	back = "main"
	var v := _screen(760)
	v.add_child(UI.title("Multiplayer"))
	v.add_child(UI.para("Play with friends over the internet. One player hosts a room and runs the match (bots too); the others join with the room code. Up to %d players per room." % Net.MAX_HUMANS, 17))
	if msg == "" and Net.default_server() == "":
		msg = "Online play isn't set up yet: the game server hasn't been put online (see server/README.md). To test on this computer, run the relay and type its address in the Server box."
	if msg != "":
		var e := UI.label(msg, UI.BOLD, 17, Color("#ff8fa3"))
		e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(e)
	var nrow := UI.hbox(12)
	var nl := UI.label("Your name", UI.BODY, 17)
	nl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nrow.add_child(nl)
	var name_e := UI.line_edit("what other players see", false, 14)
	var cur_name: String = Settings.get_v("playerName")
	name_e.text = cur_name if cur_name != "You" else ""
	name_e.custom_minimum_size.x = 320
	name_e.text_changed.connect(func(t: String):
		if t.strip_edges() != "":
			Settings.set_v("playerName", t.strip_edges()))
	nrow.add_child(name_e)
	v.add_child(nrow)
	# host
	var hc := UI.blister()
	var hv := UI.vbox(8)
	hv.add_child(UI.label("Host a game", UI.DISPLAY, 26, UI.SUN))
	hv.add_child(UI.para("Opens a room with a code to share. You pick the mode, the map and how many bots in the lobby, then start the match.", 15))
	var host_b := UI.btn("Host a room", "primary", true, func():
		connecting("Opening a room")
		cb.host_room.call(mode if Modes.MODE_ORDER.has(mode) and not Modes.MODES[mode].get("solo", false) else "ffa", 11 if mode == "gemrun" else 4))
	hv.add_child(_actions([host_b]))
	hc.add_child(hv)
	v.add_child(hc)
	# join
	var jc := UI.blister()
	var jv := UI.vbox(8)
	jv.add_child(UI.label("Join a friend", UI.DISPLAY, 26, UI.SUN))
	var jrow := UI.hbox(10)
	var code_e := UI.line_edit("room code", false, 8)
	code_e.text = str(Settings.get_v("lastRoom"))
	code_e.custom_minimum_size.x = 240
	var join := func():
		var c := Net.clean_code(code_e.text)
		if c == "":
			code_e.grab_focus()
			return
		connecting("Joining room " + c)
		cb.join_room.call(c)
	code_e.text_submitted.connect(func(_t): join.call())
	jrow.add_child(code_e)
	jrow.add_child(UI.btn("Join", "primary", true, join))
	jv.add_child(jrow)
	jc.add_child(jv)
	v.add_child(jc)
	# where the server is (empty = the online server)
	var srow := UI.hbox(12)
	var sl := UI.label("Server", UI.BODY, 15, Color(UI.PAPER, 0.75))
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	srow.add_child(sl)
	var srv := UI.line_edit("online server (leave empty)", false, 200)
	srv.text = str(Settings.get_v("serverUrl"))
	srv.custom_minimum_size.x = 460
	srv.add_theme_font_size_override("font_size", 15)
	srv.text_changed.connect(func(t: String): Settings.set_v("serverUrl", t.strip_edges()))
	srow.add_child(srv)
	v.add_child(srow)
	var back_b := UI.btn("Back", "ghost", true, main)
	back_b.set_meta("is_back", true)
	v.add_child(_actions([back_b]))
	_focus_later(host_b)


func finding(selection: String, earned: int) -> void:
	current = "finding"
	var v := _screen(560)
	v.add_child(UI.label("QUICK PLAY" if selection == "quick" else Modes.MODES[selection].name.to_upper(), UI.DISPLAY, 22, UI.SUN))
	v.add_child(UI.title("Finding players", 40))
	v.add_child(UI.para("Bots will fill open spots. You’ll play even if you’re offline."))
	if earned > 0:
		v.add_child(UI.para("Host disconnected. You earned %d coins for time played." % earned))
	var cancel := UI.btn("Cancel", "ghost", true, func(): cb.cancel_search.call())
	cancel.set_meta("is_back", true)
	v.add_child(_actions([cancel]))
	_focus_later(cancel)


func connecting(text: String) -> void:
	current = "connecting"
	var v := _screen(500)
	v.add_child(UI.title(text, 38))
	v.add_child(UI.para("Connecting to the game server..."))
	var cancel := UI.btn("Cancel", "ghost", true, func():
		cb.leave_online.call()
		online_screen())
	cancel.set_meta("is_back", true)
	v.add_child(_actions([cancel]))
	_focus_later(cancel)


## The room: who's here, and (for the host) the mode, the map and the bots. `info` is the lobby from
## the host ({mode, map, bots, players, started, ready}); empty while it hasn't arrived yet.
func lobby(info: Dictionary) -> void:
	var role: String = cb.online_role.call()
	if role == "":
		online_screen()
		return
	current = "lobby"
	if info.is_empty():
		info = cb.lobby_info.call()
	var v := _screen(980)
	var head := UI.hbox(18)
	var tv := UI.vbox(0)
	tv.add_child(UI.label("ROOM CODE", UI.BODY, 14, Color(UI.PAPER, 0.7)))
	tv.add_child(UI.label(Net.room if Net.room != "" else "...", UI.DISPLAY, 58, UI.SUN))
	head.add_child(tv)
	var hint := UI.para("Tell your friends this code: they pick Multiplayer, type it and press Join." if role == "host" else "You're in! The host picks the mode and the map and starts the match.", 16, 0.85)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(hint)
	v.add_child(head)
	var leave := UI.btn("Leave room", "ghost", true, func():
		cb.leave_online.call()
		online_screen())
	leave.set_meta("is_back", true)
	if info.is_empty() or not info.has("mode"):
		v.add_child(UI.para("Waiting for the room..."))
		v.add_child(_actions([leave]))
		_focus_later(leave)
		return
	var mode_id: String = info.mode
	var map_id_l: String = info.map
	var map_name: String = Maps.get_map(map_id_l).name if Maps.MAP_ORDER.has(map_id_l) else map_id_l
	var players: Array = info.get("players", [])
	var ready_d: Dictionary = info.get("ready", {})
	var pc := UI.blister()
	var pv := UI.vbox(4)
	pv.add_child(UI.label("Players  %d / %d" % [players.size(), Net.MAX_HUMANS], UI.DISPLAY, 22, UI.SUN))
	for i in players.size():
		var pl: Dictionary = players[i]
		var tag := "host" if i == 0 else ("ready" if str(ready_d.get(pl.id, "")) == map_id_l else "loading the map...")
		pv.add_child(UI.rich("[b]%s[/b]%s   [color=#fff6d8aa]%s[/color]" % [UI.esc(str(pl.name)), "  (you)" if pl.id == Net.id else "", tag], 18))
	var nb := int(info.bots)
	pv.add_child(UI.para("+ %d bot%s" % [nb, "" if nb == 1 else "s"], 15, 0.75))
	var protected_room: bool = Net.ac_on if role == "host" else Net.host_ac
	if protected_room:
		var who := "every player is checked" if role == "host" else ("the host is verified" if Net.ac_verified.has(Net.host_id) else "checking the host...")
		pv.add_child(UI.rich("[color=#7ee08a]Protected by Easy Anti-Cheat[/color]   [color=#fff6d8aa]%s[/color]" % who, 15))
	else:
		pv.add_child(UI.para("Not protected by anti-cheat (only the Epic Games Store version runs Easy Anti-Cheat)", 14, 0.6))
	pc.add_child(pv)
	v.add_child(pc)
	if role == "host":
		v.add_child(UI.label("Mode", UI.BODY, 15, Color(UI.PAPER, 0.8)))
		var modes := UI.grid(4, 10, 10)
		for id in Modes.MODE_ORDER.filter(func(x): return not Modes.MODES[x].get("solo", false)):
			var md: Dictionary = Modes.MODES[id]
			modes.add_child(UI.choice(md.short, "", id == mode_id, func():
				mode = id
				cb.lobby_set.call({"mode": id, "bots": Roster.max_bots(id, players.size())} if id == "gemrun" else {"mode": id}), MODE_TAGS[id], 21))
		v.add_child(modes)
		v.add_child(UI.label("Map", UI.BODY, 15, Color(UI.PAPER, 0.8)))
		var maps := UI.grid(3, 10, 10)
		for id in Maps.MAP_ORDER:
			var mp := Maps.get_map(id)
			maps.add_child(UI.choice(mp.name, "", id == map_id_l, func():
				if id != map_id_l:
					cb.lobby_map.call(id), "", 21, 13))
		v.add_child(maps)
		v.add_child(UI.label("Weather", UI.BODY, 15, Color(UI.PAPER, 0.8)))
		v.add_child(_weather_row(func(): lobby(info)))
		var brow := UI.hbox(12)
		var bl := UI.label("Bots", UI.BODY, 17)
		bl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		brow.add_child(bl)
		var maxb := Roster.max_bots(mode_id, players.size())
		brow.add_child(_shrink(UI.btn("-", "", true, func(): cb.lobby_set.call({"bots": maxi(0, nb - 1)}))))
		var bn := UI.label(str(nb), UI.DISPLAY, 28, UI.SUN)
		bn.custom_minimum_size.x = 40
		bn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		brow.add_child(bn)
		brow.add_child(_shrink(UI.btn("+", "", true, func(): cb.lobby_set.call({"bots": mini(maxb, nb + 1)}))))
		var bh := UI.label("up to %d in this mode with %d player%s" % [maxb, players.size(), "" if players.size() == 1 else "s"], UI.BODY, 14, Color(UI.PAPER, 0.7))
		bh.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		brow.add_child(bh)
		v.add_child(brow)
	else:
		v.add_child(UI.rich("[b]%s[/b] on [b]%s[/b]" % [Modes.MODES[mode_id].name if Modes.MODES.has(mode_id) else mode_id, map_name], 22))
		if info.get("started", false):
			v.add_child(UI.para("A match is on right now. You'll join the next one when the host is back in the lobby.", 16))
		else:
			v.add_child(UI.para("Waiting for the host to start the match...", 16))
	var bar := UI.panel(UI.sb(Color(0, 0, 0, 0.2), 14, 0, Color.TRANSPARENT, Vector4(12, 8, 12, 8)))
	var lh := UI.hbox(10)
	var lb := UI.rich(_loadout_bb(), 15)
	lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lh.add_child(lb)
	lh.add_child(UI.btn("Change loadout", "ghost", true, func(): collection("lobby")))
	bar.add_child(lh)
	v.add_child(bar)
	var acts := []
	if role == "host":
		var n: int = cb.lobby_loading.call()
		acts.append(UI.btn("Start match" if n == 0 else "Start match (%d still loading)" % n, "primary", true, func(): cb.lobby_start.call()))
	acts.append(leave)
	v.add_child(_actions(acts))
	_focus_later(acts[0])


static func _shrink(c: Control) -> Control:
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.custom_minimum_size.x = 52
	return c


func loading_map(nm: String) -> void:
	current = "loading"
	var lv := _screen(460)
	lv.add_child(UI.title("Loading " + nm))
	lv.add_child(UI.para("Getting onto the room's map. You stay in the room."))


# ------------------------------------------------------------------ loadout
## Laid out like a hero-shooter locker: the chosen item's details on the left, your toy full height in the middle
## holding the weapon, and the loadout stacked down the right. A slot card opens its list in place.
var loadout_picking := false

## Motion Shop. Previewing never writes to the player's loadout.
func skins(back_to: String, id := "atm", confirm := false) -> void:
	current = "skins"
	back = back_to
	if id == "knife":
		id = Finishes.selected("knife")
		if id == "":
			id = "karambit"
	if Cfg.MELEE.has(id):
		id = Finishes.for_melee(id)
	if not Finishes.LIST.has(id):
		id = "plasti9"
	var gun := Finishes.weapon(id)
	var item: Dictionary = Finishes.LIST[id]
	var key := "skin:" + id
	var role := "knife" if gun == "knife" else Cfg.class_of_gun(gun)
	var body := _shell("loadout", back_to == "pause", "Weapon skins", func(): collection(back_to))
	var cols := UI.hbox(22)
	body.add_child(cols)
	cols.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cols.offset_left = 36
	cols.offset_right = -36
	cols.offset_bottom = -12
	var left := UI.vbox(10)
	left.custom_minimum_size.x = 415
	cols.add_child(left)
	left.add_child(UI.title("Weapon skins", 42))
	var tabs := UI.hbox(6)
	for tag in ["light", "medium", "heavy", "knife"]:
		var first: String = "karambit" if tag == "knife" else Cfg.CLASSES[tag].guns[0]
		tabs.add_child(UI.chip(tag.capitalize(), role == tag, func(): skins(back_to,first), 17))
	left.add_child(tabs)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	left.add_child(scroll)
	var rows := UI.vbox(6)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	var selected: Button
	for pick in Finishes.LIST:
		var base := Finishes.weapon(pick)
		if role != ("knife" if base == "knife" else Cfg.class_of_gun(base)):
			continue
		var entry: Dictionary = Finishes.LIST[pick]
		var status := "EQUIPPED" if Finishes.selected(base) == pick else ("OWNED" if Progress.owns("skin:"+pick) else "● %d" % entry.cost)
		var card := _card(id == pick, UI.SUN, 66, func(): skins(back_to,pick))
		var inner := UI.hbox(10)
		var text := UI.vbox(0)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_child(UI.label(entry.title.to_upper(),UI.DISPLAY,21))
		text.add_child(UI.label(_wname(base),UI.BOLD,14,Color(UI.PAPER,0.75)))
		inner.add_child(text)
		inner.add_child(UI.label(status,UI.BOLD,16,UI.SUN))
		_fill(card, inner, Vector4(18,9,18,6))
		rows.add_child(card)
		if pick == id:
			selected = card
	var panel := UI.panel(UI.sb(Color(UI.INK,0.93),8,0,Color.TRANSPARENT,Vector4(28,22,28,22)))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(panel)
	var info := UI.vbox(10)
	panel.add_child(info)
	var heading := UI.hbox(14)
	var name_label := UI.label(item.title.to_upper(),UI.DISPLAY,48,UI.SUN)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(name_label)
	heading.add_child(UI.label(_wname(gun),UI.BOLD,22))
	info.add_child(heading)
	var render := _thumb(gun,Vector2i(1080,450),id)
	render.custom_minimum_size = Vector2(260,130)
	render.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info.add_child(render)
	var controls := UI.hbox(10)
	controls.add_child(UI.btn("Turn around","ghost",true,func(): preview.pivot.rotate_y(PI)))
	controls.add_child(UI.btn("Replay motion","ghost",true,func():
		preview.clock = -2.6
		if preview.has("melee"): preview.clock = 0.0
		if preview.has("knife"): preview.knife.inspect()))
	controls.add_child(UI.label("● %d AVAILABLE" % Progress.coins,UI.BOLD,16,UI.SUN))
	info.add_child(controls)
	var palette := UI.hbox(5)
	palette.add_child(UI.label("ANIMATED SKIN   /   FIRST PERSON    ",UI.BOLD,16,UI.SHIELD))
	if item.has("palette"):
		for color in item.palette.split(" "):
			var swatch := ColorRect.new()
			swatch.color = Color(color)
			swatch.custom_minimum_size = Vector2(30,12)
			swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			palette.add_child(swatch)
	info.add_child(palette)
	info.add_child(UI.para(item.get("description","Draw and inspect this Toy Knife in first person. All knife finishes share the same slash and charged stab."),19,0.95))
	var actions := UI.hbox(12)
	var action: Button
	if not Progress.owns(gun):
		info.add_child(UI.para("Unlock %s in Loadout before buying this finish." % _wname(gun),17))
		action = UI.btn("Back to Loadout","ghost",true,func(): collection(back_to))
	elif Progress.owns(key):
		var on := Finishes.selected(gun) == id
		action = UI.btn(("Restore Flutterby" if gun == "knife" else "Restore original") if on else "Equip skin","ghost" if on else "primary",true,func():
			Finishes.equip(gun,"" if on else id)
			skins(back_to,id))
	elif confirm and Progress.can_afford(key):
		info.add_child(UI.para("Spend %d coins on %s? You’ll have %d left." % [item.cost,item.title,Progress.coins-item.cost],18))
		action = UI.btn("Confirm purchase","primary",true,func():
			if Progress.unlock(key):
				audio.fanfare(true)
			skins(back_to,id))
		actions.add_child(UI.btn("Cancel","ghost",true,func(): skins(back_to,id)))
	else:
		action = UI.btn("Buy skin   ● %d" % item.cost,"primary",true,func(): skins(back_to,id,true))
		action.disabled = not Progress.can_afford(key)
		if action.disabled:
			info.add_child(UI.para("Earn %d more coins to unlock this skin." % (item.cost-Progress.coins),17))
	action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(action)
	info.add_child(actions)
	_focus_later(actions.get_child(0) if confirm else selected)


func collection(back_to: String) -> void:
	current = "collection"
	back = back_to
	var in_match := back_to == "pause"
	var body := _shell("loadout", in_match, "Loadout")
	var cls := Loadout.cls()
	if not loadout_picking or not Loadout.weapons(cls).has(selected_weapon):
		selected_weapon = Loadout.gun()
	var cols := UI.hbox(18)
	cols.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cols.offset_left = 36
	cols.offset_right = -36
	cols.offset_top = 6
	cols.offset_bottom = -6
	body.add_child(cols)
	# 1. class + details of what you're looking at
	var left := UI.vbox(10)
	left.custom_minimum_size.x = 440
	var seg := UI.hbox(4)
	for c in Cfg.CLASS_ORDER:
		seg.add_child(_class_tab(c, c == cls, back_to))
	left.add_child(seg)
	var mid := UI.panel(UI.sb(Color(UI.INK, 0.82), 2, 0, Color.TRANSPARENT, Vector4(20, 14, 20, 14)))
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var msc := ScrollContainer.new()
	msc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var vv := UI.vbox(8)
	vv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	msc.add_child(vv)
	mid.add_child(msc)
	match loadout_slot:
		"ability":
			_power_info(vv, "ability", inspect_power if Cfg.CLASSES[cls].abilities.has(inspect_power) else Loadout.abilities()[0], back_to)
		"gadget", "gadget2":
			var slot := 1 if loadout_slot == "gadget2" else 0
			_power_info(vv, "gadget", inspect_power if Loadout.gadgets_ready(cls).has(inspect_power) else Loadout.gadget("", slot), back_to)
		_:
			_weapon_info(vv, back_to)
	left.add_child(mid)
	cols.add_child(left)
	# 2. your toy
	var stage := _toy_stage(Chars.CHARACTERS.player, cls, selected_weapon)
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_child(stage)
	# 3. the loadout, or the list for the slot you opened
	var right := UI.vbox(8)
	right.custom_minimum_size.x = 480
	var first: Control = null
	if loadout_picking:
		first = _pick_list(right, back_to)
	else:
		first = _slot_column(right, back_to)
	if in_match:
		right.add_child(UI.para("Changes apply the next time you respawn.", 14, 0.8))
	cols.add_child(right)
	_focus_later(first)


var inspect_power := ""


func _class_tab(c: String, on: bool, back_to: String) -> Button:
	var cd: Dictionary = Cfg.CLASSES[c]
	var b := _card(on, U.col(CLASS_COL[c]), 62, func():
		Loadout.set_cls(c)
		selected_weapon = Loadout.gun()
		loadout_picking = false
		loadout_slot = "weapon"
		collection(back_to))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UI.vbox(-2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	for l in [UI.label(str(cd.name).to_upper(), UI.DISPLAY, 24, UI.PAPER), UI.label("%d HP" % int(cd.health), UI.BOLD, 12, Color(UI.PAPER, 0.65))]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	_fill(b, v, Vector4(4, 4, 4, 6))
	return b


## A flat square-cornered card: dark, with a bright bar down its left edge when chosen.
func _card(on: bool, accent: Color, height: float, f: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(0, height)
	b.clip_contents = true
	var n := UI.sb(Color(UI.INK, 0.72), 2)
	n.border_width_left = 4
	n.border_color = Color(accent, 0.35)
	var h := UI.sb(Color(UI.GRAPE3, 0.95), 2)
	h.border_width_left = 4
	h.border_color = accent
	var a := UI.sb(Color(UI.INK.lerp(accent, 0.22), 0.96), 2, 2, accent)
	a.border_width_left = 8
	b.add_theme_stylebox_override("normal", a if on else n)
	b.add_theme_stylebox_override("hover", a if on else h)
	b.add_theme_stylebox_override("pressed", a)
	b.add_theme_stylebox_override("focus", UI._focus_ring(2))
	UI._wire(b, f)
	return b


static func _fill(parent: Control, child: Control, pad: Vector4) -> void:
	parent.add_child(child)
	child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	child.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	child.offset_left = pad.x
	child.offset_top = pad.y
	child.offset_right = -pad.z
	child.offset_bottom = -pad.w


## A still of a blaster or melee weapon, lying sideways.
func _thumb(id: String, px: Vector2i, finish := "") -> Control:
	var tr := TextureRect.new()
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(px) * 0.5
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.size = px
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	tr.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Lighting.environment({"background": "#000000", "fog": ["#000000", 1000.0, 2000.0], "exposure": 1.0, "hemi": ["#fff1dc", "#5a4a80", 1.4]})
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.fog_enabled = false
	env.environment.glow_enabled = false
	vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.light_color = U.col("#ffe2b8")
	key.light_energy = 2.6 * Lighting.SUN_SCALE
	vp.add_child(key)
	key.look_at_from_position(Vector3(2, 3, 2), Vector3.ZERO, Vector3.UP)
	var m := Node3D.new()
	if finish != "":
		vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
		preview = {"clock": 0.0}
	if finish != "" and id == "knife":
		var knife := Knife.new(Node3D.new())
		knife.build(finish)
		knife.update(0,Vector2.ZERO,0)
		knife.body.transform = Transform3D.IDENTITY
		knife.rotation.y = PI / 2
		knife.rotate_z(1.05)
		knife.show()
		m.add_child(knife)
		preview.knife = knife
	elif Cfg.MELEE.has(id):
		var worn := finish if finish != "" else (Finishes.selected(id) if id != "knife" else "")
		var inner := MeleeModel.build(id, false, worn)
		inner.rotation = Vector3(0, PI / 2, 0.35) if id != "riotShield" else Vector3(0, 0.35 + (PI if finish != "" else 0.0), 0)
		m.add_child(inner)
		if finish != "":
			preview.melee = {"node": inner, "kind": id, "skin": finish, "rest": inner.transform}
	else:
		var gun := WeaponModel.build(id)
		var paint := finish if finish != "" else Finishes.selected(id)
		if paint != "":
			var skin := Finishes.new()
			skin.mount(gun,paint)
			if finish != "":
				preview.skin = skin
		gun.rotation.y = 0.25 if id == "slingshot" else PI / 2
		if finish != "":
			gun.rotation.z = -0.1
			if id == "throwingKnives":
				gun.rotation.x = 0.85
		m.add_child(gun)
	var aabb := _model_aabb(m)
	m.position = -aabb.get_center()
	var pivot := Node3D.new()
	vp.add_child(pivot)
	pivot.add_child(m)
	if finish != "": preview.pivot = pivot
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(aabb.size.y, aabb.size.x * px.y / float(px.x)) * 1.15 + 0.01
	cam.near = 0.05
	cam.far = 50
	vp.add_child(cam)
	cam.position = Vector3(0, 0, 10)
	tr.texture = vp.get_texture()
	return tr


## One of the four slot cards: what's in it, or an invitation to buy something for it.
func _slot_card(slot: String, label_text: String, id: String, height: float, back_to: String) -> Button:
	var b := _card(loadout_slot == slot, UI.SUN, height, func():
		loadout_slot = slot
		loadout_picking = true
		inspect_power = ""
		if slot == "weapon":
			selected_weapon = Loadout.gun()
		collection(back_to))
	var h := UI.hbox(14)
	var v := UI.vbox(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UI.label(label_text.to_upper(), UI.BOLD, 12, Color(UI.PAPER, 0.6)))
	var name_text: String = "EMPTY" if id == "" else (_wname(id) if slot == "weapon" else (Cfg.ABILITIES[id].name if slot == "ability" else Cfg.GADGETS[id].name))
	var nm := UI.label(name_text.to_upper(), UI.DISPLAY, 28 if slot == "weapon" else 23, UI.PAPER if id != "" else Color(UI.PAPER, 0.4))
	nm.clip_text = true
	v.add_child(nm)
	if slot == "weapon" and id != "":
		var tier := Progress.tier_of(id)
		v.add_child(UI.label(tier.to_upper(), UI.BOLD, 13, U.col(Progress.TIER_COLORS[tier])))
	if id == "":
		v.add_child(UI.label("Press to buy one", UI.BODY, 13, UI.SUN))
	h.add_child(v)
	if slot == "weapon":
		var t := _thumb(id, Vector2i(420, 190))
		t.custom_minimum_size = Vector2(210, 0)
		h.add_child(t)
	else:
		var ic := ItemIcon.new(id, UI.PAPER if id != "" else Color(UI.PAPER, 0.35), 58)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ic)
	_fill(b, h, Vector4(20, 6, 14, 6))
	return b


func _slot_column(right: VBoxContainer, back_to: String) -> Control:
	var header := _section("Loadout")
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	header.add_child(UI.btn("Skin shop", "primary", true, func(): skins(back_to,Loadout.gun())))
	right.add_child(header)
	var first := _slot_card("weapon", "Weapon", Loadout.gun(), 128, back_to)
	right.add_child(first)
	right.add_child(_slot_card("ability", "Ability  [%s]" % GInput.action_name("ability1"), Loadout.abilities()[0], 84, back_to))
	for i in 2:
		var tab: String = "gadget" if i == 0 else "gadget2"
		var key: String = GInput.action_name(tab)
		if key == "" or key == "unbound":
			key = GInput.action_name("weapon2" if i == 0 else "weapon3")  # its hand-slot key still picks it
		right.add_child(_slot_card(tab, "Gadget %d  [%s]" % [i + 1, key], Loadout.gadget("", i), 84, back_to))
	right.add_child(_section("Playstyles"))
	for st in Loadout.PLAYSTYLES[Loadout.cls()]:
		right.add_child(_playstyle_card(st, back_to))
	return first


func _playstyle_card(st: Dictionary, back_to: String) -> Control:
	var need := Loadout.missing(st)
	var cost := 0
	for k in need:
		cost += Progress.price(k)
	var row := UI.hbox(4)
	var on := Loadout.is_playstyle(st)
	var b := _card(on, UI.TEAL, 66, func():
		Loadout.use_playstyle(st)
		selected_weapon = Loadout.gun()
		collection(back_to))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := UI.hbox(8)
	var v := UI.vbox(-2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UI.label(str(st.name).to_upper(), UI.DISPLAY, 20, UI.PAPER))
	var line := "%s  /  %s" % [st.blurb, _wname(st.gun)]
	var sub := UI.label(line if need.is_empty() else "%d of 4 owned. %s" % [4 - need.size(), st.blurb], UI.BODY, 12, Color(UI.PAPER, 0.65))
	sub.clip_text = true
	v.add_child(sub)
	h.add_child(v)
	for id in [st.ability] + st.gadgets:
		var k: String = ("ability:" if id == st.ability else "gadget:") + id
		var ic := ItemIcon.new(id, UI.PAPER if Progress.owns(k) else Color(UI.PAPER, 0.3), 30)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ic)
	_fill(b, h, Vector4(16, 4, 10, 4))
	row.add_child(b)
	if Loadout.free_start(Loadout.cls()) and not need.is_empty():
		var free := UI.btn("Free", "primary", true, func():
			Loadout.claim_start(Loadout.cls(), st)
			selected_weapon = Loadout.gun()
			audio.fanfare(true)
			collection(back_to))
		free.tooltip_text = "Your one free starting playstyle for this class"
		free.custom_minimum_size.x = 96
		row.add_child(free)
	elif not need.is_empty():
		var buy := UI.btn("● " + UI.thousands(cost), "primary", true, func():
			if Progress.coins < cost:
				return
			for k in need:
				Progress.unlock(k)
			audio.fanfare(true)
			Loadout.use_playstyle(st)
			selected_weapon = Loadout.gun()
			collection(back_to))
		buy.disabled = Progress.coins < cost
		buy.tooltip_text = "Buy everything this playstyle is missing"
		buy.custom_minimum_size.x = 96
		row.add_child(buy)
	return row


## The list for the open slot: two columns of cards. Owned ones equip on press; the rest show their price and are
## bought from the panel on the left.
func _pick_list(right: VBoxContainer, back_to: String) -> Control:
	var cls := Loadout.cls()
	var head := UI.hbox(8)
	var title: String = {"weapon": "Choose a weapon", "ability": "Choose an ability", "gadget": "Choose gadget 1", "gadget2": "Choose gadget 2"}[loadout_slot]
	var t := _section(title)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var done := UI.btn("Done", "ghost", true, func():
		loadout_picking = false
		selected_weapon = Loadout.gun()
		collection(back_to))
	head.add_child(done)
	right.add_child(head)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var grid := UI.grid(2, 8, 8)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(grid)
	right.add_child(sc)
	var first: Control = null
	var slot := 1 if loadout_slot == "gadget2" else 0
	match loadout_slot:
		"ability":
			for id in Cfg.CLASSES[cls].abilities:
				var k: String = "ability:" + id
				var equipped: bool = Loadout.abilities()[0] == id
				var card := _pick_card(Cfg.ABILITIES[id].name, id, k, equipped, "EQUIPPED" if equipped else "", inspect_power == id, func():
					inspect_power = id
					Loadout.set_ability(id)
					collection(back_to))
				grid.add_child(card)
				if first == null or inspect_power == id:
					first = card
		"gadget", "gadget2":
			var other := Loadout.gadget("", 1 - slot)
			for id in Loadout.gadgets_ready(cls):
				var equipped: bool = Loadout.gadget("", slot) == id
				var tag := "EQUIPPED" if equipped else ("IN SLOT %d" % (2 - slot) if id == other else "")
				var card := _pick_card(Cfg.GADGETS[id].name, id, "gadget:" + id, equipped, tag, inspect_power == id, func():
					inspect_power = id
					Loadout.set_gadget(id, slot)
					collection(back_to))
				grid.add_child(card)
				if first == null or inspect_power == id:
					first = card
		_:
			for id in Loadout.weapons(cls):
				var equipped: bool = Loadout.gun() == id
				var card := _pick_card(_wname(id), id, Progress.key_of(id), equipped, "EQUIPPED" if equipped else "", selected_weapon == id, func():
					selected_weapon = id
					Loadout.set_gun(id)
					collection(back_to))
				grid.add_child(card)
				if first == null or selected_weapon == id:
					first = card
	return first


func _pick_card(name_text: String, id: String, key: String, equipped: bool, tag: String, looking: bool, f: Callable) -> Button:
	var owned: bool = Progress.owns(key)
	var is_gun: bool = Cfg.WEAPONS.has(id) or Cfg.MELEE.has(id)
	var b := _card(equipped or looking, UI.SUN if equipped else UI.PAPER, 124, f)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UI.vbox(2)
	if is_gun:
		var t := _thumb(id, Vector2i(360, 140))
		t.custom_minimum_size = Vector2(0, 70)
		t.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(t)
	else:
		var ic := ItemIcon.new(id, UI.PAPER, 62)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER | Control.SIZE_EXPAND
		v.add_child(ic)
	if not owned:
		v.modulate.a = 0.45
	var nm := UI.label(name_text.to_upper(), UI.DISPLAY, 17, UI.PAPER)
	nm.clip_text = true
	v.add_child(nm)
	if is_gun:
		var tier := Progress.tier_of(id)
		var tl := UI.label(tier.to_upper(), UI.BOLD, 11, U.col(Progress.TIER_COLORS[tier]))
		v.add_child(tl)
	_fill(b, v, Vector4(14, 8, 10, 6))
	var label := tag if owned else "● " + UI.thousands(Progress.price(key))
	if label != "":
		var badge := _tag(label, UI.SUN if owned else Color(UI.INK, 0.95), UI.INK if owned else UI.SUN)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(badge)
		_pin(badge, 1.0, 0.0, Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_END)
		badge.offset_left = -6
		badge.offset_right = -6
		badge.offset_top = 6
		badge.offset_bottom = 6
	return b


## The "Unlock for N" row under something you don't own. then() runs after buying it.
func _buy_row(vv: VBoxContainer, key: String, then: Callable) -> void:
	var row := UI.vbox(4)
	var can: bool = Progress.can_afford(key)
	var ub := UI.btn("Unlock for ● " + UI.thousands(Progress.price(key)), "primary", true, func():
		if not Progress.unlock(key):
			return
		audio.fanfare(true)
		then.call())
	ub.disabled = not can
	row.add_child(ub)
	if not can:
		row.add_child(UI.para("You have %s. Earn %s more by finishing matches." % [UI.thousands(Progress.coins), UI.thousands(Progress.price(key) - Progress.coins)], 13, 0.8))
	vv.add_child(row)


## A weapon's name in its own colour, lifted and outlined so dark paints still read.
static func _wtitle(text: String, c: Color) -> Label:
	var l := UI.label(text.to_upper(), UI.DISPLAY, 40, c.lerp(Color.WHITE, 0.3) if c.get_luminance() < 0.55 else c)
	l.add_theme_color_override("font_outline_color", UI.INK)
	l.add_theme_constant_override("outline_size", 8)
	return l


static func _wname(id: String) -> String:
	return Cfg.MELEE[id].name if Cfg.MELEE.has(id) else Cfg.WEAPONS[id].name


## A list tile: a coloured stripe on the left, name, a line under it, and a tag (EQUIPPED / price).
func _item_tile(title_text: String, sub: String, col: Color, tag: String, chosen: bool, f: Callable, title_size := 22) -> Button:
	var b := UI.choice(title_text, sub, chosen, f, tag, title_size, 13)
	var pad := Vector4(14, 12, 14, 12)
	var n := UI.sb(Color(UI.INK, 0.84), 6, 0, Color.TRANSPARENT, pad)
	n.border_width_left = 8
	n.border_color = col
	var h := UI.sb(Color(UI.GRAPE3, 0.95), 6, 0, Color.TRANSPARENT, pad)
	h.border_width_left = 8
	h.border_color = col
	var on := UI.sb(Color(UI.INK.lerp(UI.SUN, 0.14), 0.95), 6, 3, UI.SUN, pad)
	on.border_width_left = 8
	b.add_theme_stylebox_override("normal", on if chosen else n)
	b.add_theme_stylebox_override("hover", on if chosen else h)
	b.add_theme_stylebox_override("pressed", on)
	return b


## The details of an ability or a gadget: its key, name, what it does, and equip / unlock.
func _power_info(vv: VBoxContainer, kind: String, id: String, back_to: String) -> void:
	if id == "":
		vv.add_child(UI.title("Nothing yet", 34))
		vv.add_child(UI.para("Pick one from the list to see what it does, then unlock it with coins.", 16, 0.9))
		return
	var def: Dictionary = Cfg.ABILITIES[id] if kind == "ability" else Cfg.GADGETS[id]
	var h := UI.hbox(14)
	h.add_child(ItemIcon.new(id, UI.SUN, 76))
	var tv := UI.vbox(-4)
	var key := GInput.action_name("ability1" if kind == "ability" else ("gadget2" if loadout_slot == "gadget2" else "gadget"))
	tv.add_child(UI.label("%s  [%s]" % [kind.to_upper(), key], UI.BOLD, 14, Color(UI.PAPER, 0.7)))
	var nm := UI.title(def.name, 34)
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(nm)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(tv)
	vv.add_child(h)
	vv.add_child(UI.para(ABILITY_INFO[id].desc if kind == "ability" else def.blurb, 18, 0.95))
	if def.has("cooldown"):
		vv.add_child(UI.para("Cooldown %s seconds" % str(def.cooldown).trim_suffix(".0"), 15, 0.7))
	var slot := 1 if loadout_slot == "gadget2" else 0
	var item_key := "%s:%s" % [kind, id]
	if not Progress.owns(item_key):
		_buy_row(vv, item_key, func():
			if kind == "ability":
				Loadout.set_ability(id)
			else:
				Loadout.set_gadget(id, slot)
			collection(back_to))
	elif (Loadout.abilities()[0] == id if kind == "ability" else Loadout.gadget("", slot) == id):
		var t := _tag("EQUIPPED", UI.GOOD, UI.INK)
		t.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		vv.add_child(t)
	else:
		vv.add_child(UI.btn("Equip", "primary", true, func():
			if kind == "ability":
				Loadout.set_ability(id)
			else:
				Loadout.set_gadget(id, slot)
			collection(back_to)))


func _find_redeem_out(msg: String) -> void:
	var stack := [root]
	while stack.size():
		var n: Node = stack.pop_back()
		if n.has_meta("redeem_out"):
			(n as Label).text = msg
			(n as Label).add_theme_color_override("font_color", Color("#7dff6b"))
			return
		stack.append_array(n.get_children())


static func _wcolor(id: String) -> String:
	if Cfg.MELEE.has(id):
		return Cfg.MELEE[id].color
	var c: Dictionary = Cfg.WEAPONS[id].colors
	return c.accent if c.main in ["#1d1d1f", "#f2f7ff"] else c.main


static func _model_aabb(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var stack := [[n, Transform3D()]]
	while stack.size():
		var e: Array = stack.pop_back()
		var node: Node = e[0]
		var xf: Transform3D = e[1]
		for c in node.get_children():
			if c is Node3D:
				var cx: Transform3D = xf * (c as Node3D).transform
				if c is MeshInstance3D and (c as MeshInstance3D).mesh:
					var bb := cx * (c as MeshInstance3D).mesh.get_aabb()
					out = bb if first else out.merge(bb)
					first = false
				stack.append([c, cx])
	return out


func _weapon_info(vv: VBoxContainer, back_to: String) -> void:
	var id := selected_weapon
	if Cfg.MELEE.has(id):
		melee_back = back_to
		_melee_info(vv, id)
		return
	var w: Dictionary = Cfg.WEAPONS[id]
	var owned: bool = Progress.owns(id)
	var tier: String = Progress.tier_of(id)
	var c := _wcolor(id)
	vv.add_child(_wtitle(w.name, U.col(c)))
	vv.add_child(UI.rich("[color=#fff8ecbf]%s[/color]  [bgcolor=%s][color=#1a1030][font_size=11][b] %s [/b][/font_size][/color][/bgcolor]%s" % [w.category, Progress.TIER_COLORS[tier], tier.to_upper(), "" if owned else "  [bgcolor=#ff8fa3][color=#1a1030][font_size=11][b] LOCKED [/b][/font_size][/color][/bgcolor]"], 15))
	vv.add_child(UI.para(w.blurb, 16, 1.0))
	if Finishes.LIST.has(id):
		vv.add_child(UI.btn("Skin shop   /   " + str(Finishes.LIST[id].title), "ghost", true, func(): skins(back_to,id)))
	var dps: float
	if w.has("burst"):
		dps = w.damage * w.burst.count / ((w.burst.count - 1) * w.burst.gap + 60.0 / w.rpm)
	else:
		dps = w.damage * w.pellets / maxf(60.0 / w.rpm, float(w.charge.time) if w.has("charge") else 0.0)
	var meters := [
		["Damage", minf(1, w.damage * w.pellets / 120.0), ("%d×%d" % [w.pellets, w.damage]) if w.pellets > 1 else ("0-%d" % w.damage if w.has("charge") else str(w.damage))],
		["Fire rate", minf(1, w.rpm / 1050.0), "%d-shot burst" % w.burst.count if w.has("burst") else "%d rpm" % w.rpm],
		["Damage/sec", minf(1, dps / 300.0), str(roundi(dps))],
		["Range", minf(1, w.effectiveRange / 80.0), "arc" if w.has("explosion") else ("arc, no falloff" if w.has("charge") else "%d m" % w.effectiveRange)],
		["Magazine", minf(1, w.magSize / 50.0), "%d energy" % w.magSize if w.has("energy") else str(w.magSize)],
		["Reload", 1.0 if w.has("energy") else maxf(0.05, 1 - w.reloadTime / 3.4), "recharges" if w.has("energy") else ("%ss/shell" % str(w.reloadPerShell) if w.has("reloadPerShell") else "%ss" % str(w.reloadTime))],
	]
	var g := UI.grid(3, 10, 6)
	for mt in meters:
		var n := UI.label(mt[0], UI.BODY, 15)
		n.custom_minimum_size.x = 110
		var bar := HUD.Bar.new()
		bar.custom_minimum_size = Vector2(0, 12)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.bg = Color(1, 1, 1, 0.12)
		bar.border = 0
		bar.radius = 99
		bar.frac = mt[1]
		bar.ghost = mt[1]
		bar.fill_a = U.col(c)
		bar.fill_b = U.col(c)
		var t := UI.label(mt[2], UI.BODY, 15)
		t.custom_minimum_size.x = 70
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		g.add_child(n)
		g.add_child(bar)
		g.add_child(t)
	vv.add_child(g)
	# scope picker
	vv.add_child(UI.label("SCOPE", UI.BODY, 12, Color(UI.PAPER, 0.75)))
	var sc := HFlowContainer.new()
	sc.add_theme_constant_override("h_separation", 6)
	var cur_scope := Loadout.scope(id)
	for sid in Cfg.WEAPON_SCOPES[id]:
		var k: String = "scope:" + sid
		var has: bool = Progress.owns(k)
		var chip := UI.chip(Cfg.SCOPES[sid].name if has else "%s  ● %d" % [Cfg.SCOPES[sid].name, Progress.price(k)], sid == cur_scope, func():
			if not Progress.owns(k):
				if not Progress.unlock(k):
					return
				audio.fanfare(true)
			Loadout.set_scope(id, sid)
			collection(back_to))
		if not has:
			chip.modulate.a = 0.85 if Progress.can_afford(k) else 0.45
		sc.add_child(chip)
	vv.add_child(sc)
	var sd: Dictionary = Cfg.SCOPES[cur_scope]
	var zoom: float = sd.zoom if sd.zoom != null else w.adsZoom
	var zs := ("%.2f" % zoom).trim_suffix("0")
	vv.add_child(UI.para("%s Zoom %sx. Scopes are bought once and fit every blaster that takes them." % [sd.blurb, zs], 13.5, 0.9))
	if not owned:
		_buy_row(vv, id, func():
			Loadout.set_gun(id)
			collection(back_to))
	elif Loadout.gun() != id:
		vv.add_child(UI.btn("Equip", "primary", true, func():
			Loadout.set_gun(id)
			collection(back_to)))
	else:
		var t := _tag("EQUIPPED", UI.GOOD, UI.INK)
		t.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		vv.add_child(t)


## The melee weapon's page in Loadout: what it does and how to use it.
const MELEE_INFO := {
	"sword": "Quick, wide swings that hit everyone in front of you. Hold aim until the ring fills and let go to lunge 6.5 m for 90.",
	"knife": "Slash at close range or hold aim to charge a stab. A full charge deals 150.",
	"spear": "Slower thrusts with long reach that hit everyone in front of you.",
	"riotShield": "Bashes, and holds shots off while you hold aim.",
	"foxLamp": "Hold fire for quick swipes that leave blue flame burning. Aim sends five foxfires after toys near you. Tap reload to dash, hold it to fire the beam.",
	"pickaxe": "Heavy swings that break walls in two hits. Hold aim for 3 seconds and let go for a 160 damage smash that brings the wall down at once.",
	"dualBlades": "Fast slashes from two blades. Hold aim and let go to dash at a toy in front of you and stun it.",
}
var melee_back := "main"
func _melee_info(vv: VBoxContainer, id: String) -> void:
	var md: Dictionary = Cfg.MELEE[id]
	if id == "knife":
		vv.add_child(UI.btn("Knife skins", "ghost", true, func(): skins(melee_back,"knife")))
	for skin in Finishes.LIST:
		if Finishes.LIST[skin].get("melee", "") == id:
			vv.add_child(UI.btn("Skin shop   /   " + str(Finishes.LIST[skin].title), "ghost", true, func(): skins(melee_back,skin)))
	vv.add_child(_wtitle(md.name, U.col(md.color)))
	var tier: String = Progress.tier_of(id)
	vv.add_child(UI.rich("[color=#fff8ecbf]%s melee weapon, carried instead of a blaster[/color]  [bgcolor=%s][color=#1a1030][font_size=11][b] %s [/b][/font_size][/color][/bgcolor]" % [Cfg.CLASSES[Cfg.class_of_gun(id)].name, Progress.TIER_COLORS[tier], tier.to_upper()], 15))
	vv.add_child(UI.para(MELEE_INFO[id], 16, 1.0))
	var meters := [
		["Damage", minf(1, md.damage / 100.0), str(int(md.damage))],
		["Reach", minf(1, md.range / 5.0), "%.1f m" % md.range],
		["Cooldown", clampf(1.2 - float(md.get("cooldown", md.swing)), 0.05, 1), "%.2f s" % md.get("cooldown", md.swing)],
		["Width", minf(1, md.arcDeg / 120.0), "%d°" % int(md.arcDeg)],
	]
	var g := UI.grid(3, 10, 6)
	for mt in meters:
		var n := UI.label(mt[0], UI.BODY, 15)
		n.custom_minimum_size.x = 110
		var bar := HUD.Bar.new()
		bar.custom_minimum_size = Vector2(0, 12)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.bg = Color(1, 1, 1, 0.12)
		bar.border = 0
		bar.radius = 99
		bar.frac = mt[1]
		bar.ghost = mt[1]
		bar.fill_a = U.col(md.color)
		bar.fill_b = U.col(md.color)
		var t := UI.label(mt[2], UI.BODY, 15)
		t.custom_minimum_size.x = 70
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		g.add_child(n)
		g.add_child(bar)
		g.add_child(t)
	vv.add_child(g)
	vv.add_child(UI.para("Left click swings. Hits everyone in front of you.", 14, 0.9))
	var k: String = Progress.key_of(id)
	if not Progress.owns(k):
		_buy_row(vv, k, func():
			Loadout.set_gun(id)
			collection(melee_back))
		return
	var is_eq := Loadout.gun() == id
	var b := UI.btn("Equipped" if is_eq else "Equip (replaces your blaster)", "primary" if is_eq else "", true, func():
		Loadout.set_gun(id)
		collection(melee_back))
	vv.add_child(b)


# ------------------------------------------------------------------ settings
func settings_screen(back_to: String) -> void:
	current = "settings"
	var v := _settings_page("game", back_to)
	v.add_child(UI.para("Changes apply right away and are saved on this computer.", 15, 0.75))
	var grid := UI.grid(3, 16, 16)
	var set_k := func(k: String, val) -> void:
		Settings.set_v(k, val)
		cb.settings_changed.call(k)
	var group := func(title_text: String) -> VBoxContainer:
		var p := UI.blister(Vector4(16, 14, 16, 14))
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.custom_minimum_size.x = 280
		var gv := UI.vbox(7)
		gv.add_child(UI.label(title_text, UI.DISPLAY, 22, UI.SUN))
		p.add_child(gv)
		grid.add_child(p)
		return gv
	var range_row := func(gv: VBoxContainer, k: String, lbl: String, mn: float, mx: float, st: float, fmt: Callable) -> void:
		var h := UI.hbox(8)
		var l := UI.label(lbl, UI.BODY, 15)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var o := UI.label(fmt.call(float(Settings.get_v(k))), UI.BODY, 14, Color(UI.PAPER, 0.85))
		o.custom_minimum_size.x = 40
		o.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var s := UI.slider(mn, mx, st, float(Settings.get_v(k)), func(val: float):
			set_k.call(k, val)
			o.text = fmt.call(val))
		h.add_child(l)
		h.add_child(s)
		h.add_child(o)
		gv.add_child(h)
	var check_row := func(gv: VBoxContainer, k: String, lbl: String) -> void:
		var h := UI.hbox(8)
		var l := UI.label(lbl, UI.BODY, 15)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		h.add_child(UI.check(bool(Settings.get_v(k)), func(on: bool): set_k.call(k, on)))
		gv.add_child(h)
	var f2 := func(x: float) -> String: return "%.2f" % x
	var pct := func(x: float) -> String: return str(roundi(x * 100))
	var g: VBoxContainer = group.call("Mouse")
	range_row.call(g, "sensitivity", "Sensitivity", 0.1, 3, 0.05, f2)
	range_row.call(g, "adsSensitivity", "Aiming sensitivity", 0.3, 1.5, 0.05, f2)
	check_row.call(g, "invertY", "Invert Y axis")
	g = group.call("Controller")
	range_row.call(g, "padSensitivity", "Look sensitivity", 0.3, 2.5, 0.05, f2)
	check_row.call(g, "padAimAssist", "Aim assist")
	check_row.call(g, "padVibration", "Vibration")
	g = group.call("Video")
	range_row.call(g, "fov", "Field of view", 80, 125, 1, func(x: float) -> String: return "%d°" % roundi(x))
	var qh := UI.hbox(8)
	var ql := UI.label("Graphics quality", UI.BODY, 15)
	ql.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qh.add_child(ql)
	var opt := OptionButton.new()
	for q in ["low", "medium", "high", "ultra"]:
		opt.add_item(q.capitalize() + (" (gaming PCs)" if q == "ultra" else ""))
	opt.selected = ["low", "medium", "high", "ultra"].find(Settings.get_v("quality"))
	opt.item_selected.connect(func(i: int): set_k.call("quality", ["low", "medium", "high", "ultra"][i]))
	opt.add_theme_font_override("font", UI.BODY)
	opt.add_theme_stylebox_override("focus", UI._focus_ring(10))
	qh.add_child(opt)
	g.add_child(qh)
	check_row.call(g, "fullscreen", "Fullscreen")
	check_row.call(g, "motionBlur", "Motion blur")
	check_row.call(g, "showFps", "Show frame rate")
	g = group.call("Comfort")
	check_row.call(g, "reducedMotion", "Reduced motion")
	check_row.call(g, "cameraShake", "Camera shake")
	check_row.call(g, "enemyOutlines", "Outline enemy toys")
	check_row.call(g, "damageNumbers", "Floating damage numbers")
	g = group.call("Audio")
	range_row.call(g, "masterVolume", "Master", 0, 1, 0.01, pct)
	range_row.call(g, "musicVolume", "Music", 0, 1, 0.01, pct)
	range_row.call(g, "sfxVolume", "Effects", 0, 1, 0.01, pct)
	range_row.call(g, "ambienceVolume", "Ambience", 0, 1, 0.01, pct)
	g = group.call("Crosshair")
	var sw := UI.hbox(6)
	var swl := UI.label("Color", UI.BODY, 15)
	swl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sw.add_child(swl)
	for col in ["#ffffff", "#7dff6b", "#ffd23f", "#5ff4ff", "#ff6bd5", "#ff4d4d"]:
		var on: bool = col == Settings.get_v("crosshairColor")
		var b := Button.new()
		b.custom_minimum_size = Vector2(26, 26)
		var st := UI.sb(U.col(col), 13, 3, Color.WHITE if on else Color(1, 1, 1, 0.3))
		for s in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(s, st)
		b.add_theme_stylebox_override("focus", UI._focus_ring(13))
		UI._wire(b, func():
			set_k.call("crosshairColor", col)
			settings_screen(back_to))
		sw.add_child(b)
	g.add_child(sw)
	range_row.call(g, "crosshairSize", "Size", 0.6, 1.8, 0.05, f2)
	check_row.call(g, "crosshairDot", "Center dot")
	g = group.call("Player")
	var nh := UI.hbox(8)
	nh.add_child(UI.label("Name", UI.BODY, 15))
	var ne := UI.line_edit("", false, 14)
	ne.text = Settings.get_v("playerName")
	ne.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ne.text_changed.connect(func(t: String): set_k.call("playerName", t.strip_edges() if t.strip_edges() != "" else "You"))
	nh.add_child(ne)
	g.add_child(nh)
	g = group.call("Bots")
	check_row.call(g, "classicBotNames", "Bot names: the original toy names (Rex Rampage, Brickette...) instead of random player names (from the next match)")
	v.add_child(grid)
	v.add_child(_actions([UI.btn("Reset to defaults", "ghost", true, func():
		Settings.reset()
		for k in Settings.data:
			cb.settings_changed.call(k)
		settings_screen(back))]))


# ------------------------------------------------------------------ controls
func controls(back_to: String) -> void:
	current = "controls"
	back = back_to
	if input:
		input.cancel_capture()
	var ab := Loadout.abilities()
	var v := _settings_page("controls", back_to)
	v.add_child(UI.para("Click a box (or highlight it and press A), then press the key, mouse button or controller button you want. Esc cancels, Backspace clears the box. If another action already used it, the two swap."))
	var head := _bind_row("ACTION", [UI.label("KEY", UI.BODY, 12, Color(UI.PAPER, 0.7)), UI.label("SECOND KEY", UI.BODY, 12, Color(UI.PAPER, 0.7)), UI.label("CONTROLLER", UI.BODY, 12, Color(UI.PAPER, 0.7))], true)
	v.add_child(head)
	for a in Binds.ACTIONS:
		var lbl: String = a.label
		if a.id == "ability1":
			lbl = "Ability (%s)" % (Cfg.ABILITIES[ab[0]].name if ab[0] != "" else "none yet")
		elif a.id == "gadget" or a.id == "gadget2":
			lbl = "Gadget (%s)" % Cfg.GADGETS.get(Loadout.gadget("", 1 if a.id == "gadget2" else 0), {"name": "none yet"}).name
		var k: Array = Binds.kb[a.id]
		var cells := [_bind_btn(a.id, "0", Binds.key_label(k[0])), _bind_btn(a.id, "1", Binds.key_label(k[1]))]
		if a.has("stick"):
			cells.append(UI.label(a.stick, UI.BODY, 14, Color(UI.PAPER, 0.6)))
		else:
			cells.append(_bind_btn(a.id, "pad", Binds.pad_label(Binds.pad[a.id])))
		v.add_child(_bind_row(lbl, cells, false))
	v.add_child(UI.para("Always the same: Esc or the controller's Menu button pauses, the mouse wheel switches weapons, the mouse or right stick looks. Choose which two abilities you bring on the Loadout screen. Reload and revive can share a controller button: next to a downed teammate it revives, otherwise it reloads.", 14, 0.75))
	v.add_child(UI.para("Any standard controller works (Xbox, PlayStation, Switch Pro...). On PlayStation pads A = Cross, B = Circle, X = Square, Y = Triangle, LB/RB = L1/R1, LT/RT = L2/R2. Look speed, aim assist and vibration are in Settings. Sprint into crouch to slide.", 14, 0.75))
	v.add_child(_actions([UI.btn("Reset controls", "ghost", true, func():
		Binds.reset()
		controls(back))]))


func _bind_row(lbl: String, cells: Array, head: bool) -> Control:
	var h := UI.hbox(8)
	var l := UI.label(lbl, UI.BODY, 12 if head else 15, Color(UI.PAPER, 0.7 if head else 1.0))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_stretch_ratio = 1.6
	h.add_child(l)
	for c in cells:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(c)
	return h


func _bind_btn(act: String, slot: String, text: String) -> Button:
	var b := Button.new()
	b.text = text if text != "" else "—"
	b.custom_minimum_size.y = 30
	b.add_theme_font_override("font", UI.BOLD)
	b.add_theme_font_size_override("font_size", 14)
	var st := UI.sb(UI.PAPER, 9, 0, Color.TRANSPARENT, Vector4(8, 5, 8, 5)) if text != "" else UI.sb(Color(1, 1, 1, 0.12), 9, 0, Color.TRANSPARENT, Vector4(8, 5, 8, 5))
	if text != "":
		st.shadow_color = Color("#b9a98f")
		st.shadow_size = 1
		st.shadow_offset = Vector2(0, 3)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", UI.sb(Color.WHITE, 9, 0, Color.TRANSPARENT, Vector4(8, 5, 8, 5)))
	b.add_theme_stylebox_override("pressed", st)
	b.add_theme_stylebox_override("focus", UI._focus_ring(9))
	b.add_theme_color_override("font_color", UI.INK if text != "" else Color(1, 1, 1, 0.55))
	b.add_theme_color_override("font_hover_color", UI.INK)
	UI._wire(b, func(): _listen_for(b, act, slot))
	return b


## Waits for the next key / mouse button / controller button and binds it to the clicked box.
func _listen_for(b: Button, act: String, slot: String) -> void:
	if input == null:
		return
	b.text = "Press a button…" if slot == "pad" else "Press a key…"
	b.add_theme_stylebox_override("normal", UI.sb(UI.SUN, 9, 0, Color.TRANSPARENT, Vector4(8, 5, 8, 5)))
	input.capture(func(c):
		if c != null:
			if slot == "pad":
				if c.kind == "pad":
					Binds.set_pad(act, c.btn)
				elif c.code == "Backspace" or c.code == "Delete":
					Binds.set_pad(act, -1)
				else:
					_listen_for(b, act, slot)  # a keyboard key on a controller box: keep waiting
					return
			elif c.kind == "kb":
				var clear: bool = c.code == "Backspace" or c.code == "Delete"
				Binds.set_kb(act, 1 if slot == "1" else 0, "" if clear else c.code)
		audio.ui_click()
		controls(back))


## "Sign in with Epic Games" (opens Epic's account page in the browser / overlay). err shows a failure.
func _epic_button(err: Label) -> Button:
	var b := UI.btn("Sign in with Epic Games", "", true)
	b.pressed.connect(func():
		b.disabled = true
		b.text = "Waiting for Epic Games..."
		await Epic.sign_in_with_portal()
		if Epic.signed_in():
			main()
		elif is_instance_valid(b):
			b.disabled = false
			b.text = "Sign in with Epic Games"
			err.text = "Epic sign-in didn't finish%s." % ((" (" + Epic.error + ")") if Epic.error != "" else ""))
	return b


## Career tab: your record, a code box, and every achievement with its progress.
func career() -> void:
	current = "career"
	var body := _shell("career")
	var st: Dictionary = Settings.stats
	var acc := roundi(float(st.shotsHit) / float(st.shotsFired) * 100) if st.shotsFired else 0
	var cols := UI.hbox(26)
	cols.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cols.offset_left = 36
	cols.offset_right = -36
	cols.offset_top = 6
	cols.offset_bottom = -6
	body.add_child(cols)
	var left := UI.vbox(12)
	left.custom_minimum_size.x = 440
	left.add_child(_section("Toy record"))
	var g := UI.grid(2, 10, 10)
	for row in [["Matches", st.matches], ["Wins", st.wins], ["Pops", UI.thousands(int(st.kills))], ["Times popped", st.deaths], ["Accuracy", "%d%%" % acc], ["Best streak", st.bestStreak],
			["Blasters", "%d / %d" % [Progress.blaster_count(), Cfg.WEAPON_ORDER.size()]], ["Coins earned", UI.thousands(Progress.earned_total)]]:
		var b := UI.panel(UI.sb(Color(UI.INK, 0.78), 6, 0, Color.TRANSPARENT, Vector4(16, 10, 16, 10)))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bv := UI.vbox(-4)
		bv.add_child(UI.label(str(row[1]), UI.DISPLAY, 34, UI.SUN))
		bv.add_child(UI.label(str(row[0]).to_upper(), UI.BOLD, 13, Color(UI.PAPER, 0.75)))
		b.add_child(bv)
		g.add_child(b)
	left.add_child(g)
	left.add_child(_section("Redeem a code"))
	var rd := UI.hbox(10)
	var code := UI.line_edit("Enter code", false, 24)
	code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rd.add_child(code)
	var out := UI.label("", UI.BOLD, 15)
	out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	out.set_meta("redeem_out", true)
	var redeem := func():
		var msg: String = Progress.redeem(code.text)
		if msg == "":
			out.text = "That code didn't work."
			out.add_theme_color_override("font_color", Color("#ff8fa3"))
			return
		audio.fanfare(true)
		career()
		_find_redeem_out(msg)
	code.text_submitted.connect(func(_t): redeem.call())
	rd.add_child(UI.btn("Redeem", "", true, redeem))
	left.add_child(rd)
	left.add_child(out)
	cols.add_child(left)
	# achievements
	var right := UI.vbox(10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hh := UI.hbox(10)
	var sec := _section("Achievements")
	sec.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hh.add_child(sec)
	var xp := 0
	for d in Achievements.LIST:
		if Achievements.is_done(d.id):
			xp += int(d.xp)
	hh.add_child(UI.label("%d / %d UNLOCKED   %d / 1000 XP" % [Achievements.unlocked_ids().size(), Achievements.LIST.size(), xp], UI.BOLD, 16, Color(UI.PAPER, 0.8)))
	right.add_child(hh)
	if Epic.signed_in():
		right.add_child(UI.para("They're on your Epic Games account too.", 14, 0.7))
	elif Epic.available():
		right.add_child(UI.para("Sign in with Epic Games (your name, top right) to keep them on your Epic account.", 14, 0.7))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var ag := UI.grid(2, 10, 10)
	ag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for d in Achievements.LIST:
		var on := Achievements.is_done(d.id)
		var st2 := UI.sb(Color(UI.INK, 0.8), 6, 0, Color.TRANSPARENT, Vector4(16, 10, 16, 12))
		st2.border_width_left = 8
		st2.border_color = UI.SUN if on else Color(1, 1, 1, 0.15)
		var c := UI.panel(st2)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.focus_mode = Control.FOCUS_ALL
		var cv := UI.vbox(2)
		var top := UI.hbox(8)
		var nm := UI.label(str(d.name).to_upper(), UI.DISPLAY, 21, UI.SUN if on else UI.PAPER)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(nm)
		top.add_child(_tag("UNLOCKED", UI.GOOD, UI.INK) if on else UI.label("%d XP" % d.xp, UI.BOLD, 14, Color(UI.PAPER, 0.7)))
		cv.add_child(top)
		var ds := UI.label(d.desc, UI.BODY, 14, Color(UI.PAPER, 0.8 if on else 0.65))
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ds.custom_minimum_size.x = 300
		cv.add_child(ds)
		var pr := Achievements.progress_of(d)
		if not on and not pr.is_empty() and pr.goal > 1:
			cv.add_child(_progress(pr.have, pr.goal))
		c.add_child(cv)
		ag.add_child(c)
	sc.add_child(ag)
	right.add_child(sc)
	cols.add_child(right)


func achievements() -> void:
	career()


## The Settings tab's frame with its sub-tabs (Game / Controls / Credits). Returns the page column.
func _settings_page(sub: String, back_to: String) -> VBoxContainer:
	back = back_to
	var in_match := back_to == "pause"
	var body := _shell("settings", in_match, "Settings")
	var v := _page(body, "")
	var tabs := UI.hbox(6)
	var subs := [["game", "Game"], ["controls", "Controls"]]
	if not in_match:
		subs.append(["credits", "Credits"])
	var open := {"game": func(): settings_screen(back_to), "controls": func(): controls(back_to), "credits": credits}
	for s in subs:
		tabs.add_child(_tab_btn(s[1], s[0] == sub, open[s[0]], 26))
	v.add_child(tabs)
	return v


func credits() -> void:
	current = "credits"
	var v := _settings_page("credits", "main")
	v.add_child(UI.title("Credits", 44))
	v.add_child(UI.para("Toybox Mayhem is an original game. Every toy, room prop, weapon model and sound effect is generated in code at runtime. The real-world surface scans come from Poly Haven (CC0). The music is CC0 (public domain) from FreePD and OpenGameArt."))
	var g := UI.grid(2, 26, 6)
	for row in [["Engine", "Godot 4.7"], ["Physics and character movement", "Jolt Physics"], ["Language", "GDScript"], ["Sound effects", "synthesized in code"], ["Music", "FreePD.com (Kevin MacLeod and others) and OpenGameArt (tricksntraps, srg774), all CC0"], ["Fonts", "Luckiest Guy, Baloo 2 (OFL)"], ["Surface textures", "Poly Haven (CC0)"], ["Online services", "Epic Online Services, via EOSG (MIT)"]]:
		var a := UI.label(row[0], UI.BODY, 17)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b := UI.label(row[1], UI.BOLD, 17)
		g.add_child(a)
		g.add_child(b)
	v.add_child(g)


func _go_back() -> void:
	if back == "pause":
		pause()
	elif back == "lobby":
		lobby({})
	elif back == "play":
		play()
	else:
		main()


# ------------------------------------------------------------------ in-game
func story_menu(earned := -1) -> void:
	current = "story"
	var v := _screen(840)
	var data := preload("res://scripts/story/save.gd").read()
	var book := preload("res://scripts/story/runner.gd").BOOK
	v.add_child(UI.label("STORY    /    SINGLE PLAYER",UI.BOLD,18,UI.TEAL))
	v.add_child(UI.title("Fallen City",48))
	if earned >= 0:
		v.add_child(UI.label("FIRST CLEAR    +%d COINS" % earned if earned else "REPLAY COMPLETE",UI.DISPLAY,24,UI.SUN))
	v.add_child(UI.para("Toy City is falling. Survive the shower, find Duchess Dazzle and rebuild."))
	v.add_child(UI.para("Keep salvaged and purchased gear across chapters. First clears earn coins.",17,0.8))
	var index := clampi(int(data.chapter),0,book.size()-1)
	var checkpoint := int(data.checkpoint)
	if data.cleared.has(index) and index+1<book.size() and not data.cleared.has(index+1):
		index+=1  # a chapter added after you finished the last one
		checkpoint=0
	var action := "Replay" if data.cleared.has(index) else ("Begin" if index==0 else "Continue")
	var go := UI.btn(action+"   /   "+book[index].TITLE,"primary",false,func(): cb.story.call(index,checkpoint))
	v.add_child(go)
	v.add_child(_section("Chapter select"))
	for i in book.size():
		var unlocked: bool = i == 0 or data.cleared.has(i-1)
		var label := preload("res://scripts/story/runner.gd").label(i)+"   /   "+str(book[i].TITLE)
		var b := UI.btn(label+("   •   Cleared" if data.cleared.has(i) else ("   +%d" % book[i].COINS if unlocked else "   •   Locked")),"",false,func(): cb.story.call(i,-1))
		b.disabled = not unlocked
		v.add_child(b)
	v.add_child(UI.label("%d BRASS   /   %d GUNS   /   %d OF %d MISSIONS   /   %dH %02dM" % [data.credits,data.guns.size(),data.rank,preload("res://scripts/story/operations.gd").LIST.size(),int(data.seconds)/3600,int(data.seconds/60)%60],UI.BOLD,16,UI.TEAL))
	var back_btn := UI.btn("Lobby","ghost",true,main)
	back_btn.set_meta("is_back",true)
	v.add_child(back_btn)
	_focus_later(go)


func pause() -> void:
	current = "pause"
	_clear()
	root.add_child(_shade_h(0.94, 0.25))
	var col := UI.vbox(12)
	col.custom_minimum_size.x = 480
	col.add_child(UI.title("Paused", 78))
	var role: String = cb.online_role.call()
	col.add_child(UI.label(("Fallen City" if cb.in_story.call() else ("Training Range" if training_mode else "On " + Maps.selected().name)).to_upper(), UI.BOLD, 16, Color(UI.PAPER, 0.75)))
	if role != "":
		col.add_child(UI.para("Online: the match keeps going while this menu is open.", 15, 0.8))
	var gap := Control.new()
	gap.custom_minimum_size.y = 8
	col.add_child(gap)
	var resume := UI.btn("Resume", "primary", false, func(): cb.resume.call())
	var extra := [UI.btn("Try a blaster", "", false, try_blaster)] if training_mode and role == "" else []
	if cb.in_story.call():
		extra = [UI.btn("Restart checkpoint", "", false, cb.restart_beat)]
	var quit_text := "Quit to lobby" if role == "" else ("End match, close room" if role == "host" else "Leave online match")
	for b in [resume] + extra + [UI.btn("Loadout", "", false, func(): collection("pause")), UI.btn("Settings", "", false, func(): settings_screen("pause")),
			UI.btn("Controls", "", false, func(): controls("pause")), UI.btn(quit_text, "ghost", false, func(): cb.quit.call())]:
		b.custom_minimum_size = Vector2(480, 60)
		col.add_child(b)
	root.add_child(col)
	_pin(col, 0.0, 0.5, Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BOTH)
	col.offset_left = 90
	col.offset_right = 90
	_focus_later(resume)


## Training: pick any blaster (locked ones too) for the slot you're holding. It lasts for this session only.
func try_blaster() -> void:
	current = "try"
	back = "pause"
	var v := _screen(900)
	v.add_child(UI.title("Try a blaster"))
	v.add_child(UI.para("Swaps your blaster for this training session. Locked blasters work here too; buying them is still done in Loadout. A blaster from the other class switches your class (health, speed, abilities) from your next respawn."))
	var cur: String = cb.current_weapon.call()
	var g := UI.grid(3, 10, 10)
	var first: Control = null
	for wid in Cfg.WEAPON_ORDER:
		var w: Dictionary = Cfg.WEAPONS[wid]
		var tag := "" if Progress.owns(wid) else "Locked"
		var c := UI.choice(w.name, "%s - %s" % [Cfg.CLASSES[Cfg.class_of_gun(wid)].name, w.category], wid == cur, func():
			cb.training_try.call(wid)
			cb.resume.call(), tag, 20, 13)
		g.add_child(c)
		if wid == cur or first == null:
			first = c
	v.add_child(g)
	var back_b := UI.btn("Back", "ghost", true, pause)
	back_b.set_meta("is_back", true)
	v.add_child(_actions([back_b]))
	_focus_later(first)


func results(m: Match, actors: Array, me: Actor, reward: Dictionary) -> void:
	current = "results"
	var st := m.standings(actors)
	var place := st.find(me) + 1
	var won := m.is_winner(me)
	var acc := roundi(float(me.shots_hit) / me.shots_fired * 100) if me.shots_fired else 0
	var ord := func(n: int) -> String: return "%d%s" % [n, "st" if n == 1 else ("nd" if n == 2 else ("rd" if n == 3 else "th"))]
	var title_text: String
	var line: String
	if m.teams():
		var wt := m.winner_team
		var s := m.team_scores.map(func(x): return floori(x))
		title_text = "It’s a draw!" if wt == Modes.DRAW else (("Your duo wins!" if m.mode.id == "duo" else "Your team wins!") if won else "Team %s wins" % Modes.TEAMS[wt].name)
		var conq: bool = m.mode.id == "conquest"
		var why := "Time ran out."
		if m.end_reason == "score" and wt >= 0:
			why = ("Team %s took control of %d of the 6 sectors." % [Modes.TEAMS[wt].name, m.kill_target()]) if conq else "Team %s reached %d." % [Modes.TEAMS[wt].name, m.kill_target()]
		var mates := m.standings(actors.filter(func(a): return a.team == me.team))
		var finals := []
		for t in s.size():
			finals.append("%s %d%s" % [Modes.TEAMS[t].name, s[t], (" sector" if s[t] == 1 else " sectors") if conq else ""])
		line = "%s Final score: %s. You were %s on your team." % [why, ", ".join(finals), ord.call(mates.find(me) + 1)]
	else:
		var wn: String = m.winner.name if m.winner else "Nobody"
		title_text = "You win the toy box!" if won else "%s wins" % wn
		line = "%s You finished %s of %d." % ["%s reached %d pops." % [wn, m.kill_target()] if m.end_reason == "score" else "Time ran out.", ord.call(place), actors.size()]
	_clear()
	# the lobby's look: the blurred map washed in ink, the headline top left, your numbers on the left, the
	# standings on the right and the buttons bottom right
	var wash := ColorRect.new()
	wash.color = Color(UI.INK, 0.55)
	wash.mouse_filter = Control.MOUSE_FILTER_STOP
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(wash)
	root.add_child(_shade(true, 220, 0.9))
	root.add_child(_shade(false, 260, 0.9))
	var page := UI.vbox(14)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.offset_left = 44
	page.offset_right = -44
	page.offset_top = 22
	page.offset_bottom = -22
	root.add_child(page)
	# headline
	var th := UI.hbox(18)
	var hv := UI.vbox(0)
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_child(_kicker(("%s  ·  %s" % [m.mode.name, Maps.selected().name]).to_upper()))
	hv.add_child(UI.title(title_text, 66))
	var sub := UI.para(line, 19, 0.9)
	hv.add_child(sub)
	th.add_child(hv)
	var place_n: int = (m.standings(actors.filter(func(a): return a.team == me.team)).find(me) + 1) if m.teams() else place
	var pv := UI.vbox(2)
	pv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pt := UI.panel(UI.slant(UI.SUN if won else Color(UI.INK, 0.9), 0.22, 0 if won else 2, Color(1, 1, 1, 0.2), Vector4(26, 4, 26, 0), 3))
	var pl := UI.label(ord.call(place_n).to_upper(), UI.DISPLAY, 58, UI.INK if won else UI.PAPER)
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pt.add_child(pl)
	pv.add_child(pt)
	var pk := UI.label(("on your " + m.mode.get("unit", "team")) if m.teams() else "of %d toys" % actors.size(), UI.BOLD, 14, Color(UI.PAPER, 0.75), true)
	pk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(_upper(pk))
	th.add_child(pv)
	page.add_child(th)
	# body: your match | standings
	var cols := UI.hbox(30)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(cols)
	var left := UI.vbox(12)
	left.custom_minimum_size.x = 470
	left.add_child(_section("Your match"))
	var ms := UI.grid(3, 10, 10)
	for s2 in [[me.kills, "Pops"], [me.deaths, "Times popped"], ["%d%%" % acc, "Accuracy"], [me.headshots, "Headshots"], [me.best_streak, "Best streak"], [UI.thousands(roundi(me.damage_dealt)), "Damage"], [me.assists, "Assists"], [UI.thousands(roundi(me.obj_score)), "Objective score"]]:
		var b := UI.panel(UI.sb(Color(UI.INK, 0.8), 6, 0, Color.TRANSPARENT, Vector4(16, 8, 16, 8)))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bv := UI.vbox(-4)
		bv.add_child(UI.label(str(s2[0]), UI.DISPLAY, 32, UI.SUN))
		bv.add_child(UI.label(str(s2[1]).to_upper(), UI.BOLD, 13, Color(UI.PAPER, 0.75)))
		b.add_child(bv)
		ms.add_child(b)
	left.add_child(ms)
	if not reward.is_empty():
		left.add_child(_section("Coins"))
		var rst := UI.sb(Color(UI.INK, 0.8), 6, 0, Color.TRANSPARENT, Vector4(18, 10, 18, 12))
		rst.border_width_left = 8
		rst.border_color = UI.SUN
		var rp := UI.panel(rst)
		var rv := UI.vbox(4)
		var rh := UI.hbox(12)
		var big := UI.rich(UI.d("+" + UI.thousands(reward.total), 40, "#ffd23f"), 15)
		big.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rh.add_child(big)
		var have := UI.rich("[color=#fff8ecbf]YOU HAVE[/color] " + UI.coin_bb(reward.coinsAfter), 17, UI.BOLD)
		have.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rh.add_child(have)
		rv.add_child(rh)
		for ln in reward.lines:
			var row := UI.hbox()
			var a := UI.label(ln[0], UI.BODY, 15, Color(UI.PAPER, 0.85))
			a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(a)
			row.add_child(UI.label(("+" if ln[1] >= 0 else "") + str(ln[1]), UI.BOLD, 15))
			rv.add_child(row)
		if reward.affordable.size():
			var rt := UI.rich("You can unlock [b]%s[/b] now in Loadout." % ", ".join(reward.affordable.map(func(id): return Cfg.WEAPONS[id].name)), 15)
			rt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			rv.add_child(rt)
		rp.add_child(rv)
		left.add_child(rp)
	if Achievements.recent.size():
		left.add_child(_section("Achievement%s unlocked" % ("s" if Achievements.recent.size() > 1 else "")))
		for id in Achievements.recent:
			var d := Achievements.def(id)
			var ast := UI.sb(Color(UI.INK, 0.8), 6, 0, Color.TRANSPARENT, Vector4(16, 8, 16, 10))
			ast.border_width_left = 8
			ast.border_color = UI.GOOD
			var ap := UI.panel(ast)
			var av := UI.vbox(0)
			av.add_child(UI.label(str(d.name).to_upper(), UI.DISPLAY, 20, UI.SUN))
			var dl := UI.label(d.desc, UI.BODY, 14, Color(UI.PAPER, 0.8))
			dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			av.add_child(dl)
			ap.add_child(av)
			left.add_child(ap)
	var lsc := ScrollContainer.new()
	lsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lsc.custom_minimum_size.x = 470
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lsc.add_child(left)
	cols.add_child(lsc)
	var right := UI.vbox(10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(_section("Standings"))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var board := HUD.build_board(actors, m, me, 0.0)
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(board)
	right.add_child(sc)
	cols.add_child(right)
	# buttons, bottom right
	var acts := UI.hbox(10)
	acts.alignment = BoxContainer.ALIGNMENT_END
	page.add_child(acts)
	if cb.online_role.call() != "":
		var to_lobby := UI.btn("Find another match" if cb.public_match.call() else "Back to the lobby", "primary", false, func(): cb.back_to_lobby.call())
		acts.add_child(UI.btn("Leave room", "ghost", false, func(): cb.quit.call()))
		acts.add_child(to_lobby)
		_focus_later(to_lobby)
		return
	var again := UI.btn("Play again", "primary", false, func(): cb.play_again.call())
	again.custom_minimum_size.x = 300
	acts.add_child(UI.btn("Lobby", "ghost", false, func(): cb.quit.call()))
	acts.add_child(UI.btn("Loadout", "", false, func():
		cb.quit.call()
		collection("main")))
	acts.add_child(again)
	_focus_later(again)


## Small caps line over a headline ("TEAM DEATHMATCH · TOY CITY").
static func _kicker(text: String) -> Label:
	return UI.label(text, UI.BOLD, 16, Color(UI.PAPER, 0.75), true)


static func _upper(l: Label) -> Label:
	l.text = l.text.to_upper()
	return l


## Controller B: the screen's Back button, or resume from the pause menu. Returns true if it did something.
func pad_back() -> bool:
	if current == "pause":
		cb.resume.call()
		return true
	var stack := [root]
	while stack.size():
		var n: Node = stack.pop_back()
		if n is Button and n.has_meta("is_back") and n.get_meta("is_back"):
			(n as Button).pressed.emit()
			return true
		stack.append_array(n.get_children())
	return false


## Controller Start/Menu: resumes from the pause menu.
func pad_start() -> bool:
	if current != "pause":
		return false
	cb.resume.call()
	return true


## "Click to keep playing" card (the original needed a click to re-grab the mouse).
func resume_hint(show_it: bool, on_click: Callable) -> void:
	if not show_it:
		if _resume_hint:
			_resume_hint.queue_free()
		_resume_hint = null
		return
	if _resume_hint:
		return
	var c := UI.card(Vector4(28, 18, 28, 18))
	var v := UI.vbox(2)
	v.add_child(UI.label("Click to keep playing", UI.DISPLAY, 30, UI.SUN))
	v.add_child(UI.label("The game needs a click to grab the mouse again.", UI.BODY, 16))
	c.add_child(v)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			resume_hint(false, Callable())
			on_click.call())
	add_child(c)
	_pin(c, 0.5, 0.5, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BOTH)
	_resume_hint = c


func _focus_later(c: Control) -> void:
	await get_tree().process_frame
	if is_instance_valid(c) and c.is_inside_tree() and c.is_visible_in_tree():
		c.grab_focus()
