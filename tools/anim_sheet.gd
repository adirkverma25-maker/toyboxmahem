extends Node
## Contact sheets of the first-person swings and reload flourishes (needs a window).
## Run: Godot --path . res://tools/anim_sheet.tscn -- --out=<dir> [--only=<text>]

const CELL := Vector2i(384, 240)
var vp := SubViewport.new()
var out := "user://"
var only := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	vp.size = CELL
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var cam := Camera3D.new()
	cam.fov = 62
	cam.near = 0.01
	vp.add_child(cam)
	var env := WorldEnvironment.new()
	env.environment = Lighting.environment({"background": "#7d94a8", "fog": ["#000000", 1000.0, 2000.0], "exposure": 0.98, "hemi": ["#fff1dc", "#7a5a40", 1.6]})
	env.environment.fog_enabled = false
	vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.light_color = U.col("#ffe2b8")
	key.light_energy = 2.4 * Lighting.SUN_SCALE
	vp.add_child(key)
	key.look_at_from_position(Vector3(1.5, 2.5, 1.2), Vector3.ZERO, Vector3.UP)
	# automated runs keep settings in memory, so wearing every skin here changes no save
	Progress.owned = {}
	for k in Progress.all_items():
		Progress.owned[k] = true
	for kind in ["sword", "dualBlades", "spear", "pickaxe", "riotShield"]:
		for skin in ["", Finishes.for_melee(kind)]:
			await _melee(kind, skin)
	for kind in Knife.KINDS:
		await _knife(kind)
	for table in [ReloadStyles.STYLES, ReloadStyles.SKINS]:
		for id in table:
			await _reload(id, id if table == ReloadStyles.SKINS else "")
	get_tree().quit()


func _wear(gun: String, skin: String) -> void:
	var worn: Dictionary = {}
	if skin != "":
		worn[gun] = skin
	Settings.data.finishes = worn


func _shot(sheet: Image, col: int, row: int) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	sheet.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i(col, row) * CELL)


func _melee(kind: String, skin: String) -> void:
	var tag := "swing_%s%s" % [kind, "_" + skin if skin != "" else ""]
	if only != "" and not tag.contains(only):
		return
	_wear(kind, skin)
	var vm := Viewmodel.new()
	vp.add_child(vm)
	vm.hold_melee(kind, true)
	var c := {"ws": null, "mouseDX": 0, "mouseDY": 0, "reducedMotion": false}
	var ks := [0.0, 0.14, 0.26, 0.38, 0.5, 0.66]
	var sheet := Image.create(CELL.x * ks.size(), CELL.y * 3, false, Image.FORMAT_RGBA8)
	vm.update(0.01, c)
	for hit in 3:
		vm.melee(kind, 1.0)
		var at := 0.0
		for i in ks.size():
			vm.update(ks[i] - at, c)
			at = ks[i]
			await _shot(sheet, i, hit)
		vm.update(1.0 - at, c)
	sheet.save_png("%s/%s.png" % [out, tag])
	print("[sheet] ", tag)
	vm.queue_free()


func _knife(kind: String) -> void:
	var tag := "slash_" + kind
	if only != "" and not tag.contains(only):
		return
	var vm := Viewmodel.new()
	vp.add_child(vm)
	vm.knife_draw(kind)
	var c := {"ws": null, "mouseDX": 0, "mouseDY": 0, "reducedMotion": false}
	vm.update(0.01, c)
	vm.knife_update(2.0, true)
	var ts := [0.02, 0.07, 0.11, 0.15, 0.19, 0.28]
	var sheet := Image.create(CELL.x * ts.size(), CELL.y * 3, false, Image.FORMAT_RGBA8)
	for hit in 3:
		vm.knife_attack(false)
		var at := 0.0
		for i in ts.size():
			vm.knife_update(ts[i] - at, true)
			at = ts[i]
			await _shot(sheet, i, hit)
		vm.knife_update(0.2, true)
	sheet.save_png("%s/%s.png" % [out, tag])
	print("[sheet] ", tag)
	vm.queue_free()


func _reload(id: String, skin: String) -> void:
	var tag := "reload_%s%s" % [id, "_skin" if skin != "" else ""]
	if only != "" and not tag.contains(only):
		return
	_wear(id, skin)
	var vm := Viewmodel.new()
	vp.add_child(vm)
	vm.set_weapon(id, true)
	var ws := WeaponState.new(id)
	var c := {"ws": ws, "ads": 0.0, "sprint": 0.0, "speed": 0.0, "grounded": true, "crouch": 0.0, "mouseDX": 0, "mouseDY": 0, "now": 0.0, "reducedMotion": false, "infinite": false, "sliding": false, "charge": 0.0, "cloaked": false}
	ws.mag = maxf(0, ws.cfg.magSize - (1 if ws.cfg.has("reloadPerShell") else ws.cfg.magSize))
	ws.start_reload()
	var frames := 12
	var sheet := Image.create(CELL.x * 6, CELL.y * 2, false, Image.FORMAT_RGBA8)
	var total: float = ws.cfg.reloadTime
	if ws.cfg.has("reloadPerShell"):
		total = float(ws.cfg.get("shellOpen", 0.3)) + float(ws.cfg.reloadPerShell) + float(ws.cfg.get("shellClose", 0.3))
	var step := total / 120.0
	var taken := 0
	for i in 121:
		if i > 0:
			c.now += step
			ws.update(step, c.now)
			vm.update(step, c)
		if taken < frames and i >= int(4 + taken * 115.0 / (frames - 1)):
			await _shot(sheet, taken % 6, taken / 6)
			taken += 1
	sheet.save_png("%s/%s.png" % [out, tag])
	print("[sheet] ", tag)
	vm.queue_free()
