extends Node3D
## Crossroads background life: the train that comes through every 75 seconds, the crossing that warns of it, the
## windmill, tumbleweeds, dust and birds. The train runs off the match clock, so every machine sees it in the same
## place; the host deals its damage and it throws everyone it touches clear of the track.
const PERIOD := 75.0
const FIRST := 34.0  # seconds into a period when the engine leaves the horizon
const SPEED := 17.0
const FAR := 165.0
const NOSE := 7.4
const CARS := [15.2, 29.6, 44.0, 58.4]
const LENGTH := 65.5  # nose to tail, from the engine's middle
const HIT := 60.0

var clock := Callable()  # seconds of play, set by the game
var weather: Weather  # set by the game
var wet := -1.0
var kicked: MultiMesh
var _look := 0.0
var ambience_on := false
var reduced := false
var audio
var phys: Phys
var arena: Dictionary
var t := 0.0
var head := FAR * 2  # z of the engine's middle; it runs toward -z
var running := false
var train := Node3D.new()
var bodies: Array = []  # [AnimatableBody3D, dz]
var lamps: Array = []
var lamp_mat: StandardMaterial3D
var arms: Array = []
var arm := 0.0  # 0 up, 1 down
var rotor: Node3D
var weeds: Array = []
var smoke: MultiMesh
var dust: MultiMesh
var hit_at := {}
var _bell := 0.0
var _chug := 0.0
var _bird := 5.0
var _blown := false

func _init(a: Dictionary, p: Phys, aud) -> void:
	name = "Ambient"
	arena = a
	phys = p
	audio = aud
	var red := Real.mat("white_planks_clean", {"tint": "#c4583a", "scale": 2.4})
	var paints := [red, Real.mat("white_planks_clean", {"tint": "#dc9a45", "scale": 2.4}), Real.mat("white_planks_clean", {"tint": "#a8623a", "scale": 2.4}), Real.mat("white_planks_clean", {"tint": "#c96a24", "scale": 2.4})]
	var oak := Real.mat("oak_veneer_01", {"tint": "#a87550", "scale": 2.0})
	var iron := Real.mat("metal_plate", {"tint": "#7a6458", "scale": 1.5})
	add_child(train)
	train.add_child(_model("Engine", Vector3.ZERO))
	var cars := Node3D.new()
	for i in CARS.size():
		var z: float = CARS[i]
		train.add_child(_model("Bogies", Vector3(0, 0, z)))
		cars.add_child(Geo.tiled_box(3.5, 0.3, 13.0, 0.3).mesh_instance(oak, Vector3(0, 1.15, z)))
		cars.add_child(Geo.tiled_box(3.3, 2.7, 12.8, 0.42).mesh_instance(paints[i], Vector3(0, 2.65, z)))
		cars.add_child(Geo.tiled_box(3.7, 0.14, 13.1, 0.3).mesh_instance(iron, Vector3(0, 4.07, z)))
		cars.add_child(Geo.tiled_box(1.0, 0.10, 12.6, 0.3).mesh_instance(oak, Vector3(0, 4.2, z)))
		for s in [-1, 1]:
			cars.add_child(Geo.tiled_box(0.10, 2.4, 3.0, 0.42).mesh_instance(oak, Vector3(s * 1.70, 2.6, z)))
			for q in [-6.2, -3.0, 3.0, 6.2]: cars.add_child(Geo.box(0.08, 2.7, 0.14).mesh_instance(iron, Vector3(s * 1.69, 2.65, z + q)))
		cars.add_child(Geo.box(0.3, 0.2, 1.6).mesh_instance(iron, Vector3(0, 1.0, z - 7.2)))
	Merge.flatten_by_material(cars)
	train.add_child(cars)
	for q in [[0.0, 7.2]] + CARS.map(func(z): return [z, 7.1]):
		bodies.append([phys.kinematic_box(Vector3(0, -60, 0), Vector3(1.7, 2.1, q[1]), "metal"), q[0]])
	# the crossing: lamps that flash in turn and two arms
	lamp_mat = Mats.glow("#ff3a1c", 0.0)
	for xf in arena.lamps:
		var l := MeshInstance3D.new()
		l.mesh = MapProps.plains("CrossLamp")
		l.transform = (xf as Transform3D).rotated_local(Vector3.UP, PI)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("#5a120a")
		m.emission = Color("#ff3214")
		m.roughness = 0.2
		l.material_override = m
		add_child(l)
		lamps.append(m)
	for s in [-1, 1]:
		var pivot := Node3D.new()
		pivot.position = Vector3(2.0 if s > 0 else -11.2, 1.1, s * 3.6)
		pivot.rotation.y = PI / 2 * s
		pivot.add_child(_model("Gate", Vector3(0, 0, 0.16)))
		add_child(pivot)
		arms.append(pivot)
	rotor = _model("Rotor", Vector3.ZERO)
	rotor.transform = arena.rotor
	add_child(rotor)
	for i in 5:
		var w := _model("Tumbleweed", Vector3.ZERO)
		add_child(w)
		weeds.append(w)
	smoke = _puffs(26, Color(0.86, 0.80, 0.72, 0.42))
	dust = _puffs(14, Color(0.93, 0.76, 0.50, 0.10))
	kicked = _puffs(26, Color(0.80, 0.56, 0.32, 0.34))
	set_reduced_motion(Settings.get_v("reducedMotion"))
	_place()

func _model(id: String, at: Vector3) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = MapProps.plains(id)
	n.position = at
	return n

## Soft round cards facing the camera: the layers that stand in for real volumetric fog.
func _puffs(count: int, color: Color) -> MultiMesh:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Tex.make("crossroads:puff", 64, 64, func(ci: CanvasItem): Tex.radial(ci, Vector2(32, 32), 32, [[0.0, Color(1, 1, 1, 0.9)], [0.5, Color(1, 1, 1, 0.45)], [1.0, Color(1, 1, 1, 0)]]))
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.roughness = 1.0
	m.backlight_enabled = true
	m.backlight = Color(0.5, 0.4, 0.3)
	var quad := QuadMesh.new()
	quad.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-200, -5, -200), Vector3(400, 60, 400))
	add_child(node)
	for i in count: mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3(0, -50, 0)))
	return mm

## Where the engine is, t seconds into the match. INF while no train is due.
static func engine_z(secs: float) -> float:
	var z := FAR - (fposmod(secs, PERIOD) - FIRST) * SPEED
	return z if z <= FAR and z > -FAR - LENGTH else INF

func _place() -> void:
	head = engine_z(t)
	running = head != INF
	train.visible = running
	train.position = Vector3(-1.0, 0, head if running else 0.0)
	for q in bodies:
		var z: float = head + q[1]
		var on: bool = running and absf(z) < 60
		(q[0] as Node3D).position = Vector3(-1.0, 2.2, z) if on else Vector3(-1.0, -60, q[1])

func update(dt: float, actors := [], hurt := Callable(), listener := Vector3.ZERO) -> void:
	var now: float = clock.call() if clock.is_valid() else 0.0
	t = now if now > 0.0 else t + dt
	var was := running
	_place()
	if running and not was: _blown = false
	var warn: bool = running and head < 42 + SPEED * 7 and head > -42 - LENGTH
	arm = move_toward(arm, 1.0 if warn else 0.0, dt * 0.6)
	for p in arms: p.rotation.z = lerpf(1.35, 0.0, smoothstep(0.0, 1.0, arm))
	var beat := int(t * 1.8) % 2
	for i in lamps.size():
		var m: StandardMaterial3D = lamps[i]
		m.emission_enabled = warn and (i / 2) % 2 == beat
		m.emission_energy_multiplier = 4.0
	rotor.rotation.z = t * (0.35 if reduced else 1.1)
	if running:
		_strike(actors, hurt)
	_drift(dt)
	_daylight(dt)
	if not ambience_on or audio == null: return
	var engine := Vector3(-1, 2, head)
	if warn:
		_bell -= dt
		if _bell <= 0:
			_bell = 0.55
			audio.crossing_bell(Vector3(0, 2.4, 0))
	if running:
		if not _blown and head < 120:
			_blown = true
			audio.train_whistle(engine)
		_chug -= dt
		if _chug <= 0 and engine.distance_to(listener) < 80:
			_chug = 0.21
			audio.train_chug(engine)
	_bird -= dt
	if _bird <= 0:
		_bird = U.rand(7, 16)
		audio.bird(listener + Vector3(U.rand(-9, 9), 7, U.rand(-9, 9)))

func _strike(actors: Array, hurt: Callable) -> void:
	for a in actors:
		if not a.alive or absf(a.pos.x + 1.0) > 2.15 or a.pos.y > 4.0: continue
		if a.pos.z < head - NOSE - 1.0 or a.pos.z > head + LENGTH: continue
		if t - float(hit_at.get(a.id, -9.0)) < 0.5 and t >= float(hit_at.get(a.id, -9.0)): continue
		hit_at[a.id] = t
		a.launch(Vector3(12.0 if a.pos.x >= -1.0 else -12.0, 6.5, -4.0))
		hurt.call(a, HIT, Vector3(-1, 1.5, a.pos.z))

## Bots: which way to walk so as not to be run over.
func mind_the_train(pos: Vector3, wish: Vector3) -> Vector3:
	if not running or pos.y > 3.5 or pos.z < head - NOSE - SPEED * 2.2 or pos.z > head + LENGTH + 1.0:
		return wish
	var off := pos.x + 1.0
	if absf(off) < 2.4:
		return Vector3(1.0 if off >= 0 else -1.0, 0, 0)
	if absf(off) < 4.2 and signf(wish.x) == -signf(off):
		return Vector3(0, 0, wish.z)
	return wish

func _drift(_dt: float) -> void:
	if reduced and t > 1.0: return
	for i in smoke.instance_count:
		var age := fposmod(t * 0.42 + i / float(smoke.instance_count), 1.0)
		if not running:
			smoke.set_instance_color(i, Color(1, 1, 1, 0))
			continue
		# puffs stay where they left the chimney and the train runs on
		var from := head - 5.4 + age / 0.42 * SPEED
		var s := 0.8 + age * 4.6
		smoke.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * s), Vector3(-1.0 + sin(i * 2.4) * age * 1.6 + age * 2.2, 5.0 + age * 4.2, from)))
		smoke.set_instance_color(i, Color(1, 1, 1, (1.0 - age) * smoothstep(0.0, 0.08, age)))
	for i in kicked.instance_count:
		# thrown up by the wheels, left hanging as the train goes on
		var age := fposmod(t * 0.55 + i / float(kicked.instance_count), 1.0)
		if not running or wet > 0.5:
			kicked.set_instance_color(i, Color(1, 1, 1, 0))
			continue
		var from: float = head + fposmod(i * 0.618, 1.0) * LENGTH * 0.6 + LENGTH * 0.45 + age / 0.55 * SPEED
		var side := 1.0 if i % 2 else -1.0
		var s := 1.3 + age * 3.4
		kicked.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(s * 1.3, s, 1)), Vector3(-1.0 + side * (1.9 + age * 2.4), 0.5 + age * 1.5, from)))
		kicked.set_instance_color(i, Color(1, 1, 1, (1.0 - age) * smoothstep(0.0, 0.12, age)))
	for i in dust.instance_count:
		# haze lies out past the fences and over the creek, never at head height where people fight
		var x := fposmod(i * 41.7 + t * 0.7, 190.0) - 95.0
		var z: float = (54.0 + (i * 7) % 30) * (1 if i % 2 else -1)
		dust.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(26, 7, 1)), Vector3(x, 2.4, z)))
		dust.set_instance_color(i, Color(1, 1, 1, smoothstep(95.0, 60.0, absf(x))))
	for i in weeds.size():
		var speed := 1.7 + 0.35 * i
		var x := fposmod(i * 23.0 + t * speed, 116.0) - 60.0
		var z: float = [-39.0, -3.0, 3.4, 39.5, 28.0][i] + 1.6 * sin(t * 0.21 + i * 2.0)
		var w: Node3D = weeds[i]
		var hop := absf(sin(t * 1.9 + i)) * 0.34
		w.visible = absf(x + 4) > 7.5 and (i < 4 or x > 1)
		w.position = Vector3(x, Maps.Crossroads.height(x, z) + 0.38 + hop, z)
		w.basis = Basis(Vector3(0, 0.2, -1).normalized(), t * speed / 0.42 + i)

## What the hour and the weather do to the place: lamps at dusk, beams in the barn, heat at noon, water in a storm.
func _daylight(dt: float) -> void:
	var stormy: bool = weather != null and weather.kind == "stormy"
	wet = move_toward(wet, 1.0 if stormy else 0.0, dt * 0.07) if wet >= 0 else (1.0 if stormy else 0.0)  # a match that starts in a storm starts wet
	for m in arena.foliage: m.set_shader_parameter("train", head if running else 1000.0)
	_look -= dt
	if _look > 0: return
	_look = 0.2
	var hour: float = weather.hour if weather else 12.0
	var clear: float = 1.0 if weather == null or weather.kind in ["sunny", "fall"] else 0.0
	var day := smoothstep(5.0, 7.0, hour) * (1.0 - smoothstep(17.0, 19.4, hour))
	if weather and weather.power_cut: day = 1.0  # the lamps go out with everything else
	var dusk := maxf(1.0 - day, 0.45 if stormy else 0.0)
	arena.lantern.emission_energy_multiplier = lerpf(0.5, 5.0, dusk)
	arena.halo.set_shader_parameter("glow", dusk)
	for q in arena.warm_lights: (q[0] as Light3D).light_energy = float(q[1]) * lerpf(1.0, 3.2, dusk)
	for l in arena.dusk_lights: (l as Light3D).visible = dusk > 0.3
	var sun: Light3D = arena.sun
	var beams: MeshInstance3D = arena.shafts
	var beam := clear * smoothstep(6.0, 8.0, hour) * (1.0 - smoothstep(16.5, 18.5, hour))
	beams.transparency = 0.0 if beam > 0.02 else 1.0
	(beams.material_override as ShaderMaterial).set_shader_parameter("strength", beam)
	(beams.material_override as ShaderMaterial).set_shader_parameter("dir", -sun.global_basis.z)
	var hot := (1.0 if weather == null or weather.kind == "sunny" else 0.0) * smoothstep(9.5, 11.5, hour) * (1.0 - smoothstep(14.5, 16.5, hour)) * (0.3 if reduced else 1.0)
	for n in arena.heat:
		n.visible = hot > 0.02
		(n.material_override as ShaderMaterial).set_shader_parameter("heat", hot)
	arena.ground.set_shader_parameter("rain", wet)
	if weather: arena.ground.set_shader_parameter("sky", weather.sky_glow)
	for m in arena.foliage: m.set_shader_parameter("rain", wet)

func block_drop(_nav = null, _count := 8, _spots = null) -> Array: return []
func clear_blocks() -> void: hit_at.clear()
func start_sounds() -> void: ambience_on = true
func stop_sounds() -> void: ambience_on = false
func set_reduced_motion(value: bool) -> void:
	reduced = value
	for m in arena.foliage: m.set_shader_parameter("gust", 0.25 if reduced else 1.0)
	arena.water.set_shader_parameter("flow", 0.2 if reduced else 1.0)
