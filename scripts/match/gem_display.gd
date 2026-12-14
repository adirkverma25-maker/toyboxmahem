class_name GemDisplay
extends Node3D
## Non-solid playset pieces. The yellow prize travels, the mint checkout stays put.
var vault := Node3D.new()
var prize := Node3D.new()
var bank := Node3D.new()
var lights: Array[Node3D] = []
var lamp := Mats.glow("#32ffd1", 1.2)
var _owner := -2


func _init() -> void:
	visible = false
	for node in [vault, prize, bank]:
		add_child(node)
	var kit := GunKit.new()
	var yellow := Mats.glow("#ffbd12", 0.55)
	var mint := lamp
	var ink := GunKit.accent("#292449")
	var pink := GunKit.accent("#ff4080")
	for node in [bank, vault]:
		var color := mint if node == bank else yellow
		for i in 24:
			var angle := i * TAU / 24
			kit.add(node, color, Geo.box(0.65, 0.07, 0.14), Vector3(sin(angle) * GemRun.RADIUS, 0.13, cos(angle) * GemRun.RADIUS), Vector3(0, angle, 0))
		kit.add(node, ink, GunKit.box(1.65, 1.2, 1.25, 0.14), Vector3.UP * 0.64)
		kit.add(node, color, GunKit.box(1.8, 0.24, 1.4, 0.1), Vector3.UP * 1.32)
		kit.add(node, color, GunKit.box(1.8, 0.16, 1.4, 0.06), Vector3.UP * 0.12)
		for side in [-1, 1]:
			var face := Vector3(0, 0.72, side * 0.64)
			if node == bank:
				kit.add(node, mint, GunKit.box(1.2, 0.22, 0.08, 0.03), face)
				kit.add(node, ink, Geo.box(1.0, 0.08, 0.1), face)
			else:
				kit.add(node, yellow, Geo.torus(0.35, 0.06, 8, 24), face)
				for i in 3:
					kit.add(node, yellow, Geo.box(0.7, 0.07, 0.07), face, Vector3(0, 0, i * PI / 3))
	for i in 12:
		var light := Node3D.new()
		bank.add_child(light)
		lights.append(light)
		light.position = Vector3((i - 5.5) * 0.13, 1.53, 0)
		kit.add(light, mint, GunKit.box(0.09, 0.1, 1.16, 0.025))
	for i in 4:
		var angle := PI * 0.5 * i
		var offset := Vector3(sin(angle), 0, cos(angle)) * 3.46
		for node in [bank, vault]:
			kit.add(node, ink, GunKit.box(0.32, 0.38, 0.32, 0.04), offset + Vector3.UP * 0.2)
			kit.add(node, mint if node == bank else yellow, GunKit.box(0.34, 0.1, 0.34, 0.03), offset + Vector3.UP * 0.39)
	kit.add(prize, pink, GunKit.box(0.52, 0.52, 0.52, 0.1), Vector3.ZERO, Vector3(0.65, 0, PI / 4))
	kit.add(prize, yellow, Geo.torus(0.46, 0.05, 8, 24), Vector3.ZERO, Vector3(1.2, 0, 0))
	kit.bake()


func sync(run: GemRun, me: Actor, now: float) -> void:
	visible = run != null
	if not run:
		return
	if _owner != run.owner:
		_owner = run.owner
		lamp.albedo_color = U.col(Modes.TEAMS[_owner].color if _owner >= 0 else "#32ffd1")
		lamp.emission = lamp.albedo_color
	for i in lights.size():
		lights[i].visible = i < ceili(lights.size() * run.remaining / GemRun.PAYOUT)
	bank.position = run.bank
	vault.visible = run.stage == "vault"
	vault.position = run.pos
	prize.visible = run.carrier != me
	var lift := 2.25 if run.carrier else (0.65 if run.stage == "loose" else 2.0)
	prize.position = run.pos + Vector3.UP * lift
	if not Settings.get_v("reducedMotion"):
		prize.rotation.y = now * 2.0
		prize.position.y += sin(now * 3) * 0.08
