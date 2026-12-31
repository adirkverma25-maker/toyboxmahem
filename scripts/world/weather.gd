class_name Weather
extends Node3D
## Sunny, stormy, snowy and fall weather for any map, with a day that passes every six minutes: sky, sun and fog, falling rain / snow / leaves, what
## settles on the ground (snow, puddles, leaf litter) and its sound. Looks and sound only: nothing here changes
## movement, aim or damage. Cover is laid on the highest surface under each spot, so rooms stay dry.

const TYPES := ["sunny", "stormy", "snowy", "fall"]
const NAMES := {"random": "Random", "sunny": "Sunny", "stormy": "Stormy", "snowy": "Snowy", "fall": "Fall"}
const CELL := 0.8
const TILE := 10  # cells per snow tile side
const LEAF_COLORS := ["#d9480f", "#e8590c", "#f08c00", "#fab005", "#a0522d", "#c92a2a"]

const DAY_SECONDS := 360.0
const START_HOUR := 9.0

static var _painted: Array = []  # weakrefs to the maps' painted skies (unlit, so the sun can't darken them)

var kind := ""
var hour := START_HOUR
var power_cut := false  # the mid-match event: relight() does the darkening
var clock := Callable()  # seconds of play, the same on every machine
var _fixed_hour := -1.0  # dev: --hour=<0..24>
var _base := {}  # this weather's noon light
var _r: Renderer
var _phys: Phys
var _bounds := AABB()
var _map_sky := {}
var _sun_base := {}
var _rain: GPUParticles3D
var _field: GPUParticlesCollisionHeightField3D
var _cover := Node3D.new()
var _tiles := {}  # Vector2i -> MeshInstance3D (snow)
var _todo: Array = []  # tiles still to build
var _litter: MultiMeshInstance3D
var _litter_left := 0
var _water: ShaderMaterial
## what a puddle mirrors right now (the sky, darker at night, white in a flash)
var sky_glow := Color("#8f9bab")
var _loop: AudioStreamPlayer
var _boom: AudioStreamPlayer
var _flash: ColorRect
var _bolt_in := 6.0
var _thunder_in := -1.0
var _flash_t := 0.0
var _rng := RandomNumberGenerator.new()


## A map's painted sky, so that it goes dark with the day.
static func painted_sky(m: StandardMaterial3D) -> StandardMaterial3D:
	m.set_meta("noon", m.albedo_color)
	_painted.append(weakref(m))
	return m


static func _tint_skies(tint: Color) -> void:
	for w in _painted:
		var m: StandardMaterial3D = w.get_ref()
		if m:
			m.albedo_color = (m.get_meta("noon") as Color) * tint


static func resolve(choice: String) -> String:
	return choice if TYPES.has(choice) else U.pick(TYPES)


func setup(renderer: Renderer, phys: Phys, bounds: AABB, map_sky: Dictionary) -> void:
	_r = renderer
	_phys = phys
	_bounds = bounds
	_map_sky = map_sky
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--hour="):
			_fixed_hour = float(a.trim_prefix("--hour="))
	add_child(_cover)
	_loop = AudioStreamPlayer.new()
	_loop.bus = "Amb"
	add_child(_loop)
	_boom = AudioStreamPlayer.new()
	_boom.bus = "SFX"
	add_child(_boom)
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	_flash = ColorRect.new()
	_flash.color = Color(0.85, 0.9, 1.0, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_flash)


## The top of the space things can fall from (under the bedroom's ceiling).
func _top() -> float:
	return _bounds.end.y - 0.6


func apply(id: String) -> void:
	clear()
	kind = id
	var sky: Dictionary = _map_sky.duplicate(true)
	var sun := _r.sun
	if sun and _sun_base.is_empty():
		_sun_base = {"color": sun.light_color, "energy": sun.light_energy, "basis": sun.global_basis}
	var look: Dictionary = {
		"sunny": {"bg": "#86bdf0", "fog": ["#d5e9fb", 130.0, 340.0], "hemi": ["#fff6e2", "#8f8260"], "amb": 1.05, "sun": "#fff0cc", "power": 1.25, "exposure": 1.02},
		"stormy": {"bg": "#3b4453", "fog": ["#465063", 22.0, 135.0], "hemi": ["#98a8c4", "#353a46"], "amb": 0.75, "sun": "#aebfdc", "power": 0.35, "exposure": 0.9},
		"snowy": {"bg": "#c3d0de", "fog": ["#d3deea", 30.0, 170.0], "hemi": ["#e6efff", "#8592a8"], "amb": 1.0, "sun": "#dbe6ff", "power": 0.65, "exposure": 0.9},
		"fall": {"bg": "#e6b279", "fog": ["#e3b487", 60.0, 230.0], "hemi": ["#ffe0b8", "#85552f"], "amb": 0.95, "sun": "#ffba6b", "power": 1.05, "exposure": 0.96},
	}[id]
	if id=="sunny" and sky.has("daylight"):
		look.merge(sky.daylight,true)
	sky.background = look.bg
	sky.fog = look.fog
	sky.hemi = [look.hemi[0], look.hemi[1], float(sky.hemi[2]) * float(look.amb)]
	sky.exposure = float(sky.exposure) * float(look.exposure)
	_r.set_sky(sky)
	if sun:
		sun.light_color = (_sun_base.color as Color).lerp(U.col(look.sun), 0.8)
		sun.light_energy = float(_sun_base.energy) * float(look.power)
	var env := _r.env.environment
	_base = {"env": env, "ambient": env.ambient_light_energy, "bg": env.background_color, "fog": env.fog_light_color,
		"exposure": env.tonemap_exposure, "sun": sun.light_energy if sun else 0.0, "color": sun.light_color if sun else Color.WHITE}
	relight()
	match id:
		"stormy":
			_start_fall(2600 if _r.quality != "low" else 900, 17.0, Vector3(0.02, 0.55, 0.02), Color(0.75, 0.82, 0.95, 0.38), 0.4, BaseMaterial3D.BILLBOARD_FIXED_Y)
			_start_litter(420, true)
			_play_loop(_noise(2.0, 0.55, 0.0), -15.0)
		"snowy":
			_start_fall(2200 if _r.quality != "low" else 700, 2.2, Vector3(0.07, 0.07, 0.07), Color(1, 1, 1, 0.9), 1.4, BaseMaterial3D.BILLBOARD_PARTICLES)
			_start_snow()
			_play_loop(_noise(4.0, 0.05, 0.6), -19.0)
		"fall":
			_start_fall(380 if _r.quality != "low" else 140, 1.6, Vector3(0.17, 0.12, 0.01), Color.WHITE, 2.4, BaseMaterial3D.BILLBOARD_DISABLED, true)
			_start_litter(2600 if _r.quality != "low" else 900, false)
			_play_loop(_noise(4.0, 0.09, 0.8), -21.0)


## Back to the map's own look (menus).
func clear() -> void:
	if kind == "":
		return
	kind = ""
	for n in [_rain, _field, _litter]:
		if n:
			n.queue_free()
	_rain = null
	_field = null
	_litter = null
	for t in _tiles.values():
		t.queue_free()
	_tiles.clear()
	_todo.clear()
	_litter_left = 0
	_loop.stop()
	_flash.color.a = 0.0
	_flash_t = 0.0
	_thunder_in = -1.0
	power_cut = false
	_base = {}
	_r.vm_env.tonemap_exposure = 0.98
	_tint_skies(Color.WHITE)
	_r.set_sky(_map_sky)
	if _r.sun and not _sun_base.is_empty():
		_r.sun.light_color = _sun_base.color
		_r.sun.light_energy = _sun_base.energy
		_r.sun.global_basis = _sun_base.basis


func _process(dt: float) -> void:
	if kind == "":
		return
	relight()
	var cam := _r.camera.global_position
	if _rain:
		_rain.global_position = Vector3(cam.x, minf(cam.y + 11.0, _top()), cam.z)
	# lay the cover a few pieces at a time so starting a match doesn't stall
	for i in mini(3, _todo.size()):
		_build_tile(_todo.pop_back())
	if _litter_left > 0:
		_scatter(mini(120, _litter_left))
	if kind == "stormy":
		_storm(dt)


## The light for this time of day, on top of the weather's own. Night stays bright enough to fight in.
func relight() -> void:
	if _base.is_empty():
		return
	if _fixed_hour >= 0:
		hour = _fixed_hour
	else:
		var secs: float = clock.call() if clock.is_valid() else 0.0
		hour = fmod(START_HOUR + secs * 24.0 / DAY_SECONDS, 24.0)
	var day := smoothstep(5.0, 7.0, hour) * (1.0 - smoothstep(17.5, 20.0, hour))
	var warm := maxf(0.0, 1.0 - absf(hour - 6.2) / 1.4) + maxf(0.0, 1.0 - absf(hour - 18.6) / 1.6)
	var tint := func(c: Color) -> Color:
		return c.lerp(Color("#0d1330"), (1.0 - day) * 0.85).lerp(Color("#e8905a"), warm * 0.45)
	var ambient: float = _base.ambient * lerpf(0.75, 1.0, day)
	var exposure: float = _base.exposure * lerpf(0.4, 1.0, day)
	var energy: float = _base.sun * lerpf(0.2, 1.0, day)
	var bg: Color = tint.call(_base.bg)
	var fog: Color = tint.call(_base.fog)
	var held := 0.98 * lerpf(0.7, 1.0, day)  # the weapon in your hands
	if power_cut:
		ambient *= 0.14
		exposure *= 0.3
		energy *= 0.08
		bg = Color("#05060c")
		fog = bg
		held *= 0.45
	var env: Environment = _base.env
	env.ambient_light_energy = ambient
	# moonlight: the fill light turns blue as the sky's own share fades
	env.ambient_light_color = Color("#3f5fd0")
	env.ambient_light_sky_contribution = lerpf(0.2, 1.0, day)
	env.tonemap_exposure = exposure
	env.background_color = bg
	env.fog_light_color = fog
	sky_glow = bg.lerp(fog, 0.5)
	if _water:
		_water.set_shader_parameter("sky", sky_glow)
	_r.vm_env.tonemap_exposure = held
	var paint := Color.WHITE.lerp(Color(0.13, 0.18, 0.42), 1.0 - day).lerp(Color(1.0, 0.72, 0.5), warm * 0.5)
	_tint_skies(paint.darkened(0.75) if power_cut else paint)
	var sun := _r.sun
	if sun:
		sun.light_energy = energy
		sun.light_color = (_base.color as Color).lerp(Color("#8fa8ff"), 1.0 - day).lerp(Color("#ff9a4a"), warm * 0.7)
		# the shadows swing round as the day goes by
		sun.global_basis = Basis(Vector3.UP, sin((hour - 12.0) / 24.0 * TAU) * 0.7) * (_sun_base.basis as Basis)


func _storm(dt: float) -> void:
	_bolt_in -= dt
	if _bolt_in <= 0:
		_bolt_in = _rng.randf_range(7.0, 18.0)
		_flash_t = 0.45
		_thunder_in = _rng.randf_range(0.2, 1.4)
	if _flash_t > 0:
		_flash_t = maxf(0.0, _flash_t - dt)
		# two quick flickers
		var k := _flash_t / 0.45
		_flash.color.a = 0.0 if Settings.get_v("reducedMotion") else k * (0.34 if fmod(k * 3.0, 1.0) > 0.35 else 0.08)
	if _thunder_in >= 0:
		_thunder_in -= dt
		if _thunder_in < 0:
			_boom.stream = _thunder()
			_boom.volume_db = -6.0
			_boom.play()


# ------------------------------------------------------------------ falling things
func _start_fall(amount: int, speed: float, size: Vector3, color: Color, spread: float, billboard: int, leaves := false) -> void:
	var h := 16.0
	_rain = GPUParticles3D.new()
	_rain.amount = amount
	_rain.lifetime = h / speed
	_rain.preprocess = _rain.lifetime
	_rain.local_coords = false
	_rain.visibility_aabb = AABB(Vector3(-24, -h - 4, -24), Vector3(48, h + 8, 48))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(20, 0.5, 20)
	pm.direction = Vector3(0.15 if kind == "stormy" else 0.0, -1, 0)
	pm.spread = 3.0 if kind == "stormy" else 25.0
	pm.initial_velocity_min = speed * 0.85
	pm.initial_velocity_max = speed * 1.1
	pm.gravity = Vector3.ZERO
	pm.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	if spread > 0.5:
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = spread
		pm.turbulence_noise_scale = 3.0
		pm.turbulence_influence_min = 0.05
		pm.turbulence_influence_max = 0.12
	if leaves:
		pm.angle_min = -180.0
		pm.angle_max = 180.0
		pm.angular_velocity_min = -160.0
		pm.angular_velocity_max = 160.0
		pm.particle_flag_rotate_y = true
		pm.color_initial_ramp = _leaf_ramp()
	_rain.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(size.x, size.y)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.billboard_mode = billboard
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _shape_tex("leaf" if leaves else ("streak" if kind == "stormy" else "dot"))
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR if leaves else BaseMaterial3D.TRANSPARENCY_ALPHA
	quad.material = mat
	_rain.draw_pass_1 = quad
	add_child(_rain)
	# drops stop on roofs and floors
	_field = GPUParticlesCollisionHeightField3D.new()
	# one picture of the whole map from above, taken once. It must not follow the camera: then every step you take draws
	# the entire map a second time (that was most of the slowness in snow and rain)
	_field.size = Vector3(_bounds.size.x, _top() - _bounds.position.y, _bounds.size.z)
	_field.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_512
	_field.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
	add_child(_field)
	_field.global_position = Vector3(_bounds.get_center().x, _bounds.position.y + _field.size.y / 2.0, _bounds.get_center().z)


func _leaf_ramp() -> GradientTexture1D:
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var offs := PackedFloat32Array()
	var cols := PackedColorArray()
	for i in LEAF_COLORS.size():
		offs.append(i / float(LEAF_COLORS.size()))
		cols.append(Color(LEAF_COLORS[i]))
	g.offsets = offs
	g.colors = cols
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


## A tiny white cut-out: a soft dot, a rain streak or a leaf.
static func _shape_tex(shape: String) -> ImageTexture:
	var n := 32
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var p := Vector2(x + 0.5, y + 0.5) / n * 2.0 - Vector2.ONE
			var a := 0.0
			match shape:
				"dot":
					a = clampf((1.0 - p.length()) * 2.0, 0.0, 1.0)
				"streak":
					a = clampf(1.0 - absf(p.x) * 1.4, 0.0, 1.0) * clampf(1.0 - p.y * p.y, 0.0, 1.0)
				"leaf":
					a = 1.0 if absf(p.x) < 0.75 * (1.0 - p.y * p.y) and absf(p.x) > 0.04 - 0.04 * absf(p.y) else 0.0
				"disc":
					a = clampf((1.0 - p.length()) * 3.0, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


# ------------------------------------------------------------------ what settles
## Height of the highest surface at (x, z), or INF if there's nothing (or only the floor of a void).
func _height(x: float, z: float) -> float:
	var top := _top()
	var d := _phys.ray_dist(Vector3(x, top, z), Vector3.DOWN, top - _bounds.position.y + 3.0, true)
	return INF if d == INF or d < 0.05 else top - d


func _start_snow() -> void:
	var span := CELL * TILE
	for tz in ceili(_bounds.size.z / span):
		for tx in ceili(_bounds.size.x / span):
			_todo.append(Vector2i(tx, tz))


var _snow_mat: StandardMaterial3D


func _build_tile(at: Vector2i) -> void:
	var span := CELL * TILE
	var origin := Vector2(_bounds.position.x + at.x * span, _bounds.position.z + at.y * span)
	var heights := []
	for j in TILE + 1:
		for i in TILE + 1:
			heights.append(_height(origin.x + i * CELL, origin.y + j * CELL))
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var norms := PackedVector3Array()
	for j in TILE:
		for i in TILE:
			var idx := [j * (TILE + 1) + i, j * (TILE + 1) + i + 1, (j + 1) * (TILE + 1) + i + 1, (j + 1) * (TILE + 1) + i]
			var lo := INF
			var hi := -INF
			for k in idx:
				lo = minf(lo, heights[k])
				hi = maxf(hi, heights[k])
			if hi == INF or hi - lo > 0.45 or hi >= _top() - 0.1:
				continue  # a wall or a drop: nothing lies there
			var corner := [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]
			var quad := []
			for c in 4:
				var p: Vector2 = origin + corner[c] * CELL
				var shade := 0.9 + 0.1 * sin(p.x * 3.1 + p.y * 1.7) * sin(p.y * 2.3 - p.x * 0.9)
				var alpha := 0.82 + 0.18 * sin(p.x * 1.3) * cos(p.y * 1.1)
				quad.append([Vector3(p.x, heights[idx[c]] + 0.03, p.y), Color(shade * 0.95, shade * 0.97, shade, alpha)])
			for c in [0, 1, 2, 0, 2, 3]:
				verts.append(quad[c][0])
				cols.append(quad[c][1])
				norms.append(Vector3.UP)
	var old = _tiles.get(at)
	if old:
		old.queue_free()
		_tiles.erase(at)
	if verts.is_empty():
		return
	if _snow_mat == null:
		_snow_mat = StandardMaterial3D.new()
		_snow_mat.vertex_color_use_as_albedo = true
		_snow_mat.roughness = 0.75
		_snow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, _snow_mat)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cover.add_child(mi)
	_tiles[at] = mi


## Fallen leaves, or puddles: flat shapes on level spots.
func _start_litter(amount: int, puddles: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _shape_tex("disc" if puddles else "leaf")
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if not puddles:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.roughness = 0.8
	quad.material = mat
	if puddles:
		_water = ShaderMaterial.new()
		_water.shader = preload("res://scripts/world/puddle.gdshader")
		_water.set_shader_parameter("shape", _shape_tex("disc"))
		quad.material = _water
	mm.mesh = quad
	mm.instance_count = amount
	mm.visible_instance_count = 0
	_litter = MultiMeshInstance3D.new()
	_litter.multimesh = mm
	_litter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cover.add_child(_litter)
	_litter_left = amount


func _scatter(n: int) -> void:
	_litter_left -= n
	var mm := _litter.multimesh
	var puddles := kind == "stormy"
	for i in n:
		var x := _rng.randf_range(_bounds.position.x + 1, _bounds.end.x - 1)
		var z := _rng.randf_range(_bounds.position.z + 1, _bounds.end.z - 1)
		var y := _height(x, z)
		var size := _rng.randf_range(0.7, 2.2) if puddles else _rng.randf_range(0.16, 0.32)
		if y == INF or y >= _top() - 0.1:
			continue
		var level := true
		for o in [Vector2(0.4, 0), Vector2(-0.4, 0), Vector2(0, 0.4), Vector2(0, -0.4)]:
			var h := _height(x + o.x * size, z + o.y * size)
			level = level and h != INF and absf(h - y) < (0.03 if puddles else 0.12)
		if not level:
			continue
		var basis := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(size, 1, size * (0.7 if puddles else 1.0)))
		var at := mm.visible_instance_count
		mm.set_instance_transform(at, Transform3D(basis, Vector3(x, y + (0.015 if puddles else 0.035), z)))
		mm.set_instance_color(at, Color(0.16, 0.2, 0.27, 0.62) if puddles else Color(LEAF_COLORS[_rng.randi() % LEAF_COLORS.size()]))
		mm.visible_instance_count = at + 1


## Something broke: take what was lying on it and cover whatever is underneath.
func piece_gone(box: AABB) -> void:
	if kind == "snowy":
		var span := CELL * TILE
		for tz in range(floori((box.position.z - _bounds.position.z - CELL) / span), floori((box.end.z - _bounds.position.z + CELL) / span) + 1):
			for tx in range(floori((box.position.x - _bounds.position.x - CELL) / span), floori((box.end.x - _bounds.position.x + CELL) / span) + 1):
				var at := Vector2i(tx, tz)
				if tx >= 0 and tz >= 0 and not _todo.has(at):
					_todo.append(at)
	elif _litter:
		var mm := _litter.multimesh
		var grown := box.grow(0.3)
		for i in mm.visible_instance_count:
			var xf := mm.get_instance_transform(i)
			if grown.has_point(xf.origin):
				mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), xf.origin))


# ------------------------------------------------------------------ sound
func _play_loop(s: AudioStreamWAV, db: float) -> void:
	_loop.stream = s
	_loop.volume_db = db
	_loop.play()


static func _wav(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = samples.size()
	return w


## Filtered noise: rain (bright) or wind (dull, with gusts).
func _noise(secs: float, bright: float, gust: float) -> AudioStreamWAV:
	var n := int(secs * 22050)
	var out := PackedFloat32Array()
	out.resize(n)
	var low := 0.0
	for i in n:
		low += (_rng.randf_range(-1.0, 1.0) - low) * clampf(bright, 0.02, 1.0)
		var swell := 1.0 - gust * 0.5 + gust * 0.5 * sin(TAU * i / n)
		out[i] = low * swell * (1.0 if bright > 0.3 else 3.0)
	return _wav(out, true)


func _thunder() -> AudioStreamWAV:
	var n := 22050 * 3
	var out := PackedFloat32Array()
	out.resize(n)
	var low := 0.0
	var roll := 1.0
	for i in n:
		low += (_rng.randf_range(-1.0, 1.0) - low) * 0.035
		if i % 2200 == 0:
			roll = _rng.randf_range(0.4, 1.0)
		var t := i / float(n)
		out[i] = low * 5.0 * roll * pow(1.0 - t, 2.2) * minf(1.0, i / 900.0)
	return _wav(out, false)
