class_name UI
## Shared look for every screen. 2.0 Beta 8 "lobby" look: dark ink panels, slanted sunny buttons and tabs, big
## outlined display type (the toy colours and fonts of the original, laid out like a modern hero-shooter lobby).
## Sizes are written in the original's CSS pixels; screens scale them.

const GRAPE := Color("#2b1b4d")
const GRAPE2 := Color("#3d2a6b")
const GRAPE3 := Color("#55408f")
const ORANGE := Color("#ff7a1a")
const SUN := Color("#ffd23f")
const TEAL := Color("#1fb5ad")
const PINK := Color("#ff5d8f")
const PAPER := Color("#fff8ec")
const INK := Color("#1a1030")
const GOOD := Color("#4ade80")
const SHIELD := Color("#5ac8fa")
const DIM := Color(43 / 255.0, 27 / 255.0, 77 / 255.0, 0.75)

static var DISPLAY: Font = preload("res://assets/fonts/luckiest-guy-latin-400-normal.woff2")
static var BODY: Font = preload("res://assets/fonts/baloo-2-latin-500-normal.woff2")
static var BOLD: Font = preload("res://assets/fonts/baloo-2-latin-700-normal.woff2")
static var hover_sound := Callable()
static var click_sound := Callable()


## Base units (the 1280x720 stretched canvas) per real screen pixel.
static func px(c: CanvasItem) -> float:
	var win := DisplayServer.window_get_size()
	if win.y <= 0:
		return 1.0
	return c.get_viewport().get_visible_rect().size.y / float(win.y)


static func win_size() -> Vector2:
	var w := DisplayServer.window_get_size()
	return Vector2(maxi(1, w.x), maxi(1, w.y))


static func sb(bg: Color, radius := 0, border := 0, border_col := Color.TRANSPARENT, pad := Vector4(0, 0, 0, 0)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border)
	s.border_color = border_col
	s.content_margin_left = pad.x
	s.content_margin_top = pad.y
	s.content_margin_right = pad.z
	s.content_margin_bottom = pad.w
	s.anti_aliasing = true
	return s


## A page panel in the lobby's look: deep ink, square-ish corners and a sun-yellow stripe down the left edge
## (like the lobby's feature tiles and the Career cards).
static func card_style(pad := Vector4(32, 28, 32, 28)) -> StyleBoxFlat:
	var s := sb(Color(INK, 0.92), 6, 0, Color.TRANSPARENT, pad + Vector4(4, 0, 0, 0))
	s.border_width_left = 8
	s.border_color = SUN
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 14
	s.shadow_offset = Vector2(0, 6)
	return s


## A box inside a panel: a lighter block with a thin stripe on the left.
static func blister_style(pad := Vector4(16, 14, 16, 14), radius := 6) -> StyleBoxFlat:
	var s := sb(Color(GRAPE2, 0.55), mini(radius, 6), 0, Color.TRANSPARENT, pad + Vector4(2, 0, 0, 0))
	s.border_width_left = 4
	s.border_color = Color(PAPER, 0.25)
	return s


## A slanted box (the lobby's buttons and tabs lean forward like a speed stripe).
static func slant(bg: Color, lean := 0.22, border := 0, border_col := Color.TRANSPARENT, pad := Vector4(0, 0, 0, 0), radius := 4) -> StyleBoxFlat:
	var s := sb(bg, radius, border, border_col, pad)
	s.skew = Vector2(lean, 0)
	return s


static func panel(style: StyleBox) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style)
	return p


static func card(pad := Vector4(32, 28, 32, 28)) -> PanelContainer:
	return panel(card_style(pad))


static func blister(pad := Vector4(16, 14, 16, 14)) -> PanelContainer:
	return panel(blister_style(pad))


static func label(text: String, font: Font = null, size := 17, color := PAPER, shadow := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font if font else BODY)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if shadow:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func title(text: String, size := 44) -> Label:
	var l := label(text.to_upper(), DISPLAY, size, SUN)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_shadow_color", Color(ORANGE, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 3)
	l.add_theme_constant_override("shadow_offset_y", 4)
	return l


static func para(text: String, size := 17, opacity := 0.85, width := 0.0) -> Label:
	var l := label(text, BODY, size, Color(PAPER, opacity))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if width > 0:
		l.custom_minimum_size.x = width
	return l


static func rich(bb: String, size := 15, font: Font = null, shadow := false) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_OFF
	r.add_theme_font_override("normal_font", font if font else BODY)
	r.add_theme_font_override("bold_font", BOLD)
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	r.add_theme_color_override("default_color", PAPER)
	if shadow:
		r.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
		r.add_theme_constant_override("shadow_offset_y", 2)
		r.add_theme_constant_override("shadow_offset_x", 0)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.text = bb
	return r


## BBCode for the display font at a size.
static func d(text: String, size: int, color := "") -> String:
	var inner := "[font=res://assets/fonts/luckiest-guy-latin-400-normal.woff2][font_size=%d]%s[/font_size][/font]" % [size, text]
	return "[color=%s]%s[/color]" % [color, inner] if color != "" else inner


static func esc(s: String) -> String:
	return s.replace("[", "[lb]")


static func hexs(c: Color) -> String:
	return "#" + c.to_html(false)


## Sticker button. kind: "" (paper), "primary" (orange), "ghost" (outline). small = the CSS .btn.small size.
## Slanted button. kind: "" (dark panel), "primary" (sunny yellow), "ghost" (outline). small = the compact size.
static func btn(text: String, kind := "", small := false, cb := Callable()) -> Button:
	var b := Button.new()
	b.text = text.to_upper()
	b.focus_mode = Control.FOCUS_ALL
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER if small else HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", DISPLAY)
	b.add_theme_font_size_override("font_size", 20 if small else 30)
	var pad := Vector4(20, 9, 20, 6) if small else Vector4(28, 12, 28, 8)
	var lean := 0.22
	var normal: StyleBoxFlat
	var hover: StyleBoxFlat
	var fc := PAPER
	var fh := INK
	match kind:
		"primary":
			normal = slant(SUN, lean, 0, Color.TRANSPARENT, pad)
			hover = slant(Color.WHITE, lean, 0, Color.TRANSPARENT, pad)
			fc = INK
		"ghost":
			normal = slant(Color(INK, 0.35), lean, 2, Color(1, 1, 1, 0.4), pad)
			hover = slant(PAPER, lean, 2, PAPER, pad)
		_:
			normal = slant(Color(INK, 0.78), lean, 2, Color(1, 1, 1, 0.16), pad)
			hover = slant(PAPER, lean, 2, PAPER, pad)
	if kind != "ghost":
		for st in [normal, hover]:
			st.shadow_color = Color(0, 0, 0, 0.5)
			st.shadow_size = 1
			st.shadow_offset = Vector2(5, 5)
	var pressed: StyleBoxFlat = hover.duplicate()
	pressed.shadow_offset = Vector2(1, 1)
	var disabled: StyleBoxFlat = normal.duplicate()
	disabled.bg_color.a *= 0.4
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", _focus_ring(4, lean))
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	for k in ["font_color", "font_focus_color"]:
		b.add_theme_color_override(k, fc)
	for k in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, fh)
	b.add_theme_color_override("font_disabled_color", Color(fc, 0.5))
	_wire(b, cb)
	return b


static func _focus_ring(r: int, lean := 0.0) -> StyleBoxFlat:
	var f := sb(Color(0, 0, 0, 0), mini(r + 3, 8), 4, SUN)
	f.skew = Vector2(lean, 0)
	f.expand_margin_left = 3
	f.expand_margin_right = 3
	f.expand_margin_top = 3
	f.expand_margin_bottom = 3
	f.draw_center = false
	return f


static func _wire(b: BaseButton, cb: Callable) -> void:
	b.mouse_entered.connect(func(): if hover_sound.is_valid(): hover_sound.call())
	b.focus_entered.connect(func(): if hover_sound.is_valid() and GInput.using_pad: hover_sound.call())
	b.pressed.connect(func():
		if click_sound.is_valid():
			click_sound.call()
		if cb.is_valid():
			cb.call())


## A choice card (the .seg / .mode-cards / .map-cards buttons): bold title + description, highlighted when chosen.
static func choice(title_text: String, desc: String, chosen: bool, cb := Callable(), tag := "", title_size := 24, desc_size := 14) -> Button:
	var b := Button.new()
	b.toggle_mode = false
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(140, 0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pad := Vector4(14, 12, 14, 12)
	var n := sb(Color(INK, 0.84), 6, 2, Color(1, 1, 1, 0.12), pad)
	var on := sb(Color(INK.lerp(SUN, 0.14), 0.95), 6, 3, SUN, pad)
	var st := on if chosen else n
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", on if chosen else sb(Color(GRAPE3, 0.96), 6, 2, Color(1, 1, 1, 0.5), pad))
	b.add_theme_stylebox_override("pressed", st)
	b.add_theme_stylebox_override("focus", _focus_ring(6))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 2)
	v.add_child(label(title_text.to_upper(), DISPLAY, title_size, SUN if chosen else PAPER))
	if desc != "":
		var dl := para(desc, desc_size, 0.82)
		v.add_child(dl)
	if tag != "":
		var t := panel(slant(Color(1, 1, 1, 0.16), 0.22, 0, Color.TRANSPARENT, Vector4(10, 2, 10, 2), 2))
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.add_child(label(tag, BODY, 12))
		t.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		v.add_child(t)
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = pad.x
	v.offset_top = pad.y
	v.offset_right = -pad.z
	v.offset_bottom = -pad.w
	var fit := func(): b.custom_minimum_size.y = _stack_height(v, b.size.x - pad.x - pad.z) + pad.y + pad.w
	b.resized.connect(fit)
	b.ready.connect(fit)
	_wire(b, cb)
	return b


## Height a VBox of labels needs at a given width (wrapped labels measured at that width, not their current one).
static func _stack_height(v: VBoxContainer, width: float) -> float:
	var h := 0.0
	var n := 0
	for c in v.get_children():
		if not (c is Control) or not (c as Control).visible:
			continue
		n += 1
		if c is Label and (c as Label).autowrap_mode != TextServer.AUTOWRAP_OFF:
			var l := c as Label
			var f := l.get_theme_font("font")
			var fs := l.get_theme_font_size("font_size")
			var lines := maxi(1, f.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, maxf(1, width), fs).y / f.get_height(fs))
			h += lines * (f.get_height(fs) + l.get_theme_constant("line_spacing"))
		else:
			h += (c as Control).get_combined_minimum_size().y
	return h + maxi(0, n - 1) * v.get_theme_constant("separation")


## Small round chip (scope / saved account / code buttons).
static func chip(text: String, chosen := false, cb := Callable(), size := 14) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_override("font", BODY)
	b.add_theme_font_size_override("font_size", size)
	var pad := Vector4(11, 5, 11, 5)
	var n := slant(Color(INK, 0.6), 0.22, 2, Color(1, 1, 1, 0.22), pad, 3)
	var on := slant(Color(SUN.r, SUN.g, SUN.b, 0.22), 0.22, 2, SUN, pad, 3)
	b.add_theme_stylebox_override("normal", on if chosen else n)
	b.add_theme_stylebox_override("hover", on)
	b.add_theme_stylebox_override("pressed", on)
	b.add_theme_stylebox_override("focus", _focus_ring(3, 0.22))
	b.add_theme_color_override("font_color", PAPER)
	b.add_theme_color_override("font_hover_color", PAPER)
	_wire(b, cb)
	return b


static func hbox(sep := 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


static func vbox(sep := 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


static func grid(cols: int, hsep := 16, vsep := 16) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", hsep)
	g.add_theme_constant_override("v_separation", vsep)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g


static func coin_bb(n: int) -> String:
	return "[color=#ffd23f]●[/color] [b]%s[/b]" % thousands(n)


static func thousands(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


static func slider(min_v: float, max_v: float, step: float, value: float, cb: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = step
	s.value = value
	s.custom_minimum_size = Vector2(104, 22)
	s.focus_mode = Control.FOCUS_ALL
	s.add_theme_stylebox_override("slider", sb(Color(1, 1, 1, 0.22), 99, 0, Color.TRANSPARENT, Vector4(0, 3, 0, 3)))
	s.add_theme_stylebox_override("grabber_area", sb(SUN, 99, 0, Color.TRANSPARENT, Vector4(0, 3, 0, 3)))
	s.add_theme_stylebox_override("grabber_area_highlight", sb(SUN, 99, 0, Color.TRANSPARENT, Vector4(0, 3, 0, 3)))
	s.add_theme_stylebox_override("focus", _focus_ring(8))
	s.value_changed.connect(cb)
	return s


static func check(value: bool, cb: Callable) -> CheckBox:
	var c := CheckBox.new()
	c.button_pressed = value
	c.focus_mode = Control.FOCUS_ALL
	c.add_theme_stylebox_override("focus", _focus_ring(6))
	c.toggled.connect(cb)
	c.mouse_entered.connect(func(): if hover_sound.is_valid(): hover_sound.call())
	return c


static func line_edit(placeholder := "", secret := false, max_len := 14) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = placeholder
	e.secret = secret
	e.max_length = max_len
	e.add_theme_font_override("font", BODY)
	e.add_theme_font_size_override("font_size", 18)
	e.add_theme_color_override("font_color", PAPER)
	e.add_theme_color_override("font_placeholder_color", Color(PAPER, 0.4))
	e.add_theme_stylebox_override("normal", sb(Color(0, 0, 0, 0.35), 4, 2, Color(1, 1, 1, 0.25), Vector4(12, 8, 12, 8)))
	e.add_theme_stylebox_override("focus", sb(Color(0, 0, 0, 0.35), 4, 2, SUN, Vector4(12, 8, 12, 8)))
	return e


## Full-screen dim backdrop (.screen.dim)
static func dim_backdrop() -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(INK, 0.72)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	return c


## Scrollable centered panel card of a given CSS width (the .panel-wrap > .panel layout).
static func scroll_panel(width: float, pad := Vector4(32, 28, 32, 28)) -> Array:
	var c := card(pad)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size.x = width - pad.x - pad.z
	var v := vbox(10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	c.add_child(sc)
	return [c, sc, v]
