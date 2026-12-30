class_name GadgetModels
extends RefCounted
## First-person models for every gadget: each one has its own held shape and finish instead of one shared
## ball. Built around the origin, about 0.2 m tall, up = +Y. The viewmodel adds the glove.

static func _p(col: String, rough := 0.35) -> Material:
	return Mats.plastic(col, {"rough": rough})


static func _glow(col: String, energy := 2.4) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col)
	m.emission_enabled = true
	m.emission = Color(col)
	m.emission_energy_multiplier = energy
	return m


static func build(node: Node3D, id: String, main: String, accent: String) -> void:
	var k := GunKit.new()
	var metal := GunKit.mat("gunmetal")
	var steel := GunKit.mat("steel")
	var dark := GunKit.mat("dark")
	var M := _p(main)
	var A := _p(accent)
	match id:
		"juiceBox":
			k.add(node, M, Geo.box(0.1, 0.15, 0.065), Vector3(0, 0, 0))
			k.add(node, A, Geo.box(0.102, 0.05, 0.067), Vector3(0, -0.01, 0))
			k.add(node, _p("#2dc653", 0.5), Geo.sphere(0.018, 12, 8), Vector3(0, -0.01, 0.036))
			k.add(node, _p("#ffd23f", 0.5), Geo.box(0.1, 0.012, 0.065), Vector3(0, 0.081, 0))
			k.add(node, _p("#ffffff", 0.4), Geo.cylinder(0.006, 0.006, 0.1, 10), Vector3(0.025, 0.125, 0))
			k.add(node, _p("#e63946", 0.4), Geo.cylinder(0.0063, 0.0063, 0.02, 10), Vector3(0.025, 0.14, 0))
			k.add(node, _p("#ffffff", 0.4), Geo.cylinder(0.006, 0.006, 0.05, 10), Vector3(0.042, 0.187, 0), Vector3(0, 0, -0.8))
		"jellyJar":
			var jelly := Mats.translucent(main, 0.8)
			k.add(node, jelly, Geo.cylinder(0.06, 0.055, 0.12, 20), Vector3(0, -0.01, 0))
			k.add(node, jelly, Geo.cylinder(0.045, 0.06, 0.02, 20), Vector3(0, 0.06, 0))
			k.add(node, _p("#ffd23f", 0.4), Geo.cylinder(0.052, 0.052, 0.035, 20), Vector3(0, 0.085, 0))
			for i in 6:
				k.add(node, _p("#ffe58a", 0.4), Geo.box(0.106, 0.004, 0.012), Vector3(0, 0.085, 0), Vector3(0, i * PI / 6, 0))
			k.add(node, A, Geo.cylinder(0.0605, 0.058, 0.05, 20), Vector3(0, -0.01, 0))
			k.add(node, _p("#e63946", 0.5), Geo.sphere(0.018, 12, 8), Vector3(0, -0.01, 0.058))
		"jacks":
			for q in [[Vector3(0, 0.03, 0), main], [Vector3(-0.05, -0.05, 0.03), accent], [Vector3(0.055, -0.045, 0.0), "#e63946"], [Vector3(0.0, -0.06, -0.05), "#2dc653"]]:
				var steelish := Mats.metal(q[1], 0.3)
				for ax in 3:
					var turn := [Vector3.ZERO, Vector3(PI / 2, 0, 0), Vector3(0, 0, PI / 2)][ax] as Vector3
					var d := [Vector3.UP, Vector3.BACK, Vector3.RIGHT][ax] as Vector3
					k.add(node, steelish, Geo.cylinder(0.007, 0.007, 0.09, 8), q[0], turn)
					for e in [-1.0, 1.0]:
						k.add(node, steelish, Geo.sphere(0.014, 10, 8), (q[0] as Vector3) + d * e * 0.045)
		"jackBox":
			k.add(node, M, Geo.box(0.13, 0.12, 0.13), Vector3(0, -0.04, 0))
			for s in [-1.0, 1.0]:
				k.add(node, A, Geo.box(0.136, 0.014, 0.136), Vector3(0, -0.04 + s * 0.055, 0))
				k.add(node, _p("#ff5d8f", 0.4), Geo.sphere(0.028, 12, 8), Vector3(s * 0.054, -0.04, 0))
			k.add(node, M, Geo.box(0.13, 0.012, 0.13), Vector3(0, 0.07, -0.085), Vector3(-1.1, 0, 0))
			for i in 5:
				k.add(node, steel, Geo.torus(0.026, 0.005, 6, 16), Vector3(0, 0.03 + i * 0.016, 0), Vector3(PI / 2, 0, 0))
			k.add(node, _p("#ffe0bd", 0.5), Geo.sphere(0.042, 16, 12), Vector3(0, 0.145, 0))
			k.add(node, _p("#e63946", 0.4), Geo.sphere(0.011, 10, 8), Vector3(0, 0.145, 0.042))
			for s in [-1.0, 1.0]:
				k.add(node, dark, Geo.sphere(0.006, 8, 6), Vector3(s * 0.016, 0.158, 0.037))
				k.add(node, _p("#3a86ff" if s > 0 else "#ffd23f", 0.4), Geo.cone(0.024, 0.08, 12), Vector3(s * 0.03, 0.195, 0), Vector3(0, 0, -s * 0.7))
				k.add(node, _p("#ffffff", 0.4), Geo.sphere(0.01, 8, 6), Vector3(s * 0.057, 0.226, 0))
			k.add(node, steel, Geo.cylinder(0.005, 0.005, 0.04, 8), Vector3(0.085, -0.04, 0), Vector3(0, 0, PI / 2))
			k.add(node, steel, Geo.cylinder(0.005, 0.005, 0.045, 8), Vector3(0.103, -0.02, 0))
		"musicBox":
			k.add(node, M, Geo.rounded_box(0.16, 0.08, 0.12, 2, 0.012), Vector3(0, -0.05, 0))
			k.add(node, _p("#e0a850", 0.3), Geo.box(0.165, 0.01, 0.125), Vector3(0, -0.008, 0))
			k.add(node, M, Geo.box(0.16, 0.01, 0.12), Vector3(0, 0.045, -0.066), Vector3(-1.25, 0, 0))
			k.add(node, _p("#e0a850", 0.3), Geo.cylinder(0.005, 0.005, 0.05, 8), Vector3(0, 0.02, 0))
			k.add(node, _p("#ff8fab", 0.4), Geo.cone(0.032, 0.03, 14), Vector3(0, 0.052, 0))
			k.add(node, A, Geo.sphere(0.014, 12, 8), Vector3(0, 0.095, 0))
			k.add(node, A, Geo.cylinder(0.009, 0.011, 0.03, 10), Vector3(0, 0.074, 0))
			for s in [-1.0, 1.0]:
				k.add(node, A, Geo.cylinder(0.004, 0.004, 0.04, 6), Vector3(s * 0.014, 0.1, 0), Vector3(0, 0, -s * 0.5))
			k.add(node, steel, Geo.cylinder(0.004, 0.004, 0.03, 8), Vector3(0.095, -0.05, 0), Vector3(0, 0, PI / 2))
			k.add(node, _p("#ffd23f", 0.3), Geo.torus(0.016, 0.005, 6, 16), Vector3(0.12, -0.05, 0))
		"marbleBomb":
			var net := _p("#e9d8a6", 0.8)
			for i in 9:
				var a := i * 2.4
				k.add(node, _p(["#5fa8d3", "#ff8fab", "#80ed99", "#ffd166", "#b392f0"][i % 5], 0.05), Geo.sphere(0.03, 16, 12), Vector3(cos(a) * 0.035, -0.05 + i * 0.012, sin(a) * 0.035))
			for i in 4:
				k.add(node, net, Geo.torus(0.07, 0.003, 5, 26), Vector3(0, -0.005, 0), Vector3(0, i * PI / 4, 0))
			k.add(node, net, Geo.torus(0.07, 0.003, 5, 26), Vector3(0, -0.005, 0), Vector3(PI / 2, 0, 0))
			k.add(node, metal, Geo.cylinder(0.018, 0.024, 0.04, 12), Vector3(0, 0.08, 0))
			k.add(node, _glow("#ffb347", 3.0), Geo.sphere(0.01, 8, 6), Vector3(0, 0.108, 0))
		"smokeBomb":
			k.add(node, _p("#8d939c", 0.6), Geo.cylinder(0.055, 0.06, 0.16, 20), Vector3(0, 0, 0))
			k.add(node, M, Geo.torus(0.058, 0.01, 8, 24), Vector3(0, 0.02, 0), Vector3(PI / 2, 0, 0))
			k.add(node, metal, Geo.cylinder(0.03, 0.04, 0.03, 16), Vector3(0, 0.095, 0))
			k.add(node, A, Geo.torus(0.022, 0.005, 6, 14), Vector3(0.04, 0.115, 0), Vector3(0, PI / 2, 0))
			for i in 3:
				k.add(node, _p("#e8eaee", 0.9), Geo.sphere(0.04 - i * 0.008, 12, 8), Vector3(0.015 * i - 0.02, 0.15 + i * 0.045, 0.01 * i))
		"motionSensor":
			k.add(node, M, Geo.cylinder(0.08, 0.09, 0.04, 28), Vector3(0, -0.03, 0))
			k.add(node, dark, Geo.cylinder(0.06, 0.07, 0.02, 24), Vector3(0, 0.0, 0))
			k.add(node, _glow("#7dff6b"), Geo.sphere(0.05, 16, 10), Vector3(0, 0.02, 0))
			for a in 3:
				k.add(node, A, Geo.torus(0.07 + a * 0.012, 0.004, 6, 28), Vector3(0, 0.025, 0), Vector3(PI / 2, 0, 0))
			k.add(node, metal, Geo.cylinder(0.006, 0.006, 0.12, 8), Vector3(0.05, 0.07, 0))
			k.add(node, _glow("#ff4d4d"), Geo.sphere(0.012, 8, 6), Vector3(0.05, 0.135, 0))
		"foamCanister":
			k.add(node, M, Geo.cylinder(0.05, 0.05, 0.2, 20), Vector3(0, 0, 0))
			k.add(node, A, Geo.cylinder(0.052, 0.052, 0.05, 20), Vector3(0, 0.0, 0))
			k.add(node, metal, Geo.cone(0.045, 0.05, 16), Vector3(0, 0.125, 0))
			k.add(node, steel, Geo.cylinder(0.014, 0.014, 0.04, 10), Vector3(0, 0.17, 0))
			for i in 4:
				k.add(node, _p("#fff4f8", 0.9), Geo.sphere(0.03 - i * 0.003, 10, 8), Vector3(sin(i * 1.7) * 0.03, 0.2 + i * 0.03, cos(i * 1.7) * 0.03))
		"airBlaster":
			k.add(node, M, Geo.cylinder(0.05, 0.05, 0.12, 20), Vector3(0, -0.03, 0))
			k.add(node, A, Geo.cone(0.09, 0.1, 24), Vector3(0, 0.085, 0))
			k.add(node, dark, Geo.cylinder(0.075, 0.075, 0.01, 24), Vector3(0, 0.13, 0))
			for i in 3:
				k.add(node, _p("#ffffff", 0.5), Geo.box(0.12, 0.006, 0.014, 0.002), Vector3(0, 0.137, 0), Vector3(0, i * PI / 3, 0))
			k.add(node, metal, Geo.torus(0.05, 0.007, 6, 18), Vector3(0, -0.095, 0), Vector3(PI / 2, 0, 0))
		"bottleRocket":
			k.add(node, M, Geo.cylinder(0.04, 0.045, 0.18, 18), Vector3(0, 0.0, 0))
			k.add(node, A, Geo.cone(0.04, 0.09, 18), Vector3(0, 0.135, 0))
			for i in 3:
				k.add(node, A, Geo.box(0.07, 0.07, 0.006, 0.002), Vector3(sin(i * 2.094) * 0.045, -0.06, cos(i * 2.094) * 0.045), Vector3(0, i * 2.094, 0))
			k.add(node, _p("#d9a05b", 0.8), Geo.cylinder(0.006, 0.006, 0.2, 8), Vector3(0, -0.18, 0))
			k.add(node, _p("#ffffff", 0.3), Geo.torus(0.043, 0.006, 6, 20), Vector3(0, 0.03, 0), Vector3(PI / 2, 0, 0))
		"melter":
			k.add(node, dark, Geo.cylinder(0.055, 0.06, 0.15, 20), Vector3(0, -0.01, 0))
			for i in 3:
				k.add(node, _glow("#ff8c1a", 2.8), Geo.torus(0.058, 0.008, 6, 24), Vector3(0, -0.05 + i * 0.045, 0), Vector3(PI / 2, 0, 0))
			k.add(node, metal, Geo.cone(0.05, 0.07, 16), Vector3(0, 0.1, 0))
			k.add(node, _glow("#ffe08a", 3.5), Geo.sphere(0.022, 10, 8), Vector3(0, 0.14, 0))
			k.add(node, M, Geo.box(0.03, 0.05, 0.03, 0.006), Vector3(0.07, -0.02, 0))
		"bounceBurst":
			k.add(node, M, Geo.sphere(0.07, 20, 14), Vector3(0, 0.02, 0))
			for i in 3:
				k.add(node, A, Geo.torus(0.072, 0.006, 6, 28), Vector3(0, 0.02, 0), Vector3(i * 1.05, i * 0.6, 0))
			for i in 5:
				k.add(node, steel, Geo.torus(0.025, 0.004, 6, 14), Vector3(0, -0.07 - i * 0.012, 0), Vector3(PI / 2, 0, 0))
		"fragGrenade":
			k.add(node, _p("#5b6b3a", 0.55), Geo.sphere(0.065, 18, 12), Vector3(0, 0, 0))
			for i in 3:
				k.add(node, _p("#43502b", 0.6), Geo.torus(0.066 - absf(i - 1) * 0.012, 0.008, 6, 24), Vector3(0, -0.035 + i * 0.035, 0), Vector3(PI / 2, 0, 0))
			k.add(node, metal, Geo.cylinder(0.022, 0.026, 0.035, 12), Vector3(0, 0.07, 0))
			k.add(node, steel, Geo.box(0.014, 0.1, 0.02, 0.004), Vector3(0.03, 0.08, 0), Vector3(0, 0, -0.35))
			k.add(node, A, Geo.torus(0.022, 0.004, 6, 14), Vector3(-0.025, 0.1, 0), Vector3(0, PI / 2, 0))
		"pyroGrenade":
			k.add(node, _p("#d9381e", 0.4), Geo.sphere(0.065, 18, 12), Vector3(0, 0, 0))
			k.add(node, _p("#ffb347", 0.4), Geo.torus(0.066, 0.01, 6, 28), Vector3(0, 0, 0), Vector3(PI / 2, 0, 0))
			k.add(node, metal, Geo.cylinder(0.02, 0.025, 0.035, 12), Vector3(0, 0.07, 0))
			k.add(node, _glow("#ff7a1a", 3.0), Geo.cone(0.03, 0.09, 12), Vector3(0, 0.14, 0))
			k.add(node, _glow("#ffe08a", 3.5), Geo.cone(0.016, 0.06, 10), Vector3(0, 0.135, 0))
		"explosiveMine", "pyroMine", "glitchMine":
			var top: String = {"explosiveMine": "#e63946", "pyroMine": "#ff7a1a", "glitchMine": "#b388ff"}[id]
			k.add(node, dark, Geo.cylinder(0.09, 0.1, 0.04, 28), Vector3(0, -0.03, 0))
			k.add(node, M, Geo.cylinder(0.075, 0.09, 0.03, 28), Vector3(0, 0.0, 0))
			k.add(node, _glow(top, 2.4), Geo.sphere(0.03, 12, 8), Vector3(0, 0.025, 0))
			for i in 6:
				k.add(node, steel, Geo.cylinder(0.006, 0.006, 0.04, 6), Vector3(cos(i * 1.047) * 0.075, -0.035, sin(i * 1.047) * 0.075))
			if id == "pyroMine":
				k.add(node, _glow("#ffb347", 3.0), Geo.cone(0.02, 0.06, 10), Vector3(0, 0.07, 0))
			if id == "glitchMine":
				for i in 5:
					k.add(node, _glow("#7df9ff", 2.5), Geo.box(0.02, 0.02, 0.02, 0.002), Vector3(sin(i * 2.3) * 0.06, 0.05 + i * 0.015, cos(i * 2.3) * 0.06), Vector3(i, i * 2, 0))
		"glitchJug":
			k.add(node, M, Geo.cylinder(0.06, 0.065, 0.14, 20), Vector3(0, -0.02, 0))
			k.add(node, M, Geo.cone(0.06, 0.05, 20), Vector3(0, 0.075, 0))
			k.add(node, A, Geo.cylinder(0.022, 0.022, 0.05, 12), Vector3(0, 0.12, 0))
			k.add(node, metal, Geo.cylinder(0.026, 0.026, 0.014, 12), Vector3(0, 0.15, 0))
			k.add(node, A, Geo.torus(0.04, 0.009, 6, 18, PI), Vector3(0.06, 0.04, 0), Vector3(0, 0, -PI / 2))
			for i in 4:
				k.add(node, _glow("#7df9ff", 2.5), Geo.box(0.022, 0.022, 0.022, 0.002), Vector3(sin(i * 1.9) * 0.08, 0.1 + i * 0.03, cos(i * 1.9) * 0.08), Vector3(i, i * 1.3, 0.4))
			k.add(node, _glow("#ff4dff", 1.8), Geo.box(0.07, 0.02, 0.062, 0.002), Vector3(0, -0.02, 0))
		"flashbang":
			k.add(node, _p("#d7dbe2", 0.35), Geo.cylinder(0.04, 0.04, 0.17, 20), Vector3(0, 0, 0))
			k.add(node, dark, Geo.cylinder(0.043, 0.043, 0.03, 20), Vector3(0, -0.085, 0))
			k.add(node, dark, Geo.cylinder(0.043, 0.043, 0.03, 20), Vector3(0, 0.085, 0))
			k.add(node, _p("#ffd23f", 0.3), Geo.cylinder(0.042, 0.042, 0.03, 20), Vector3(0, 0.0, 0))
			k.add(node, steel, Geo.box(0.012, 0.09, 0.02, 0.004), Vector3(0.04, 0.1, 0), Vector3(0, 0, -0.3))
			k.add(node, A, Geo.torus(0.02, 0.004, 6, 14), Vector3(-0.02, 0.115, 0), Vector3(0, PI / 2, 0))
			for i in 4:
				k.add(node, _glow("#fff8d0", 3.5), Geo.cone(0.008, 0.05, 6), Vector3(0, 0.15, 0), Vector3(0, i * 0.8, 0.5 + i * 0.3))
		"portal":
			k.add(node, _glow("#7df9ff", 2.4), Geo.torus(0.085, 0.014, 10, 36), Vector3(0, 0.02, 0), Vector3(PI / 2, 0, 0))
			k.add(node, _glow(main, 1.4), Geo.torus(0.062, 0.01, 8, 30), Vector3(0, 0.02, 0), Vector3(PI / 2, 0, 0))
			k.add(node, _p("#1a1030", 0.3), Geo.cylinder(0.055, 0.055, 0.006, 28), Vector3(0, 0.02, 0))
			k.add(node, metal, Geo.box(0.04, 0.06, 0.03, 0.006), Vector3(0, -0.09, 0))
			k.add(node, A, Geo.sphere(0.014, 8, 6), Vector3(0, -0.055, 0.017))
		"launchPad":
			k.add(node, dark, Geo.box(0.17, 0.035, 0.17, 0.008), Vector3(0, -0.04, 0))
			k.add(node, M, Geo.box(0.15, 0.025, 0.15, 0.008), Vector3(0, -0.012, 0))
			for i in 3:
				k.add(node, _glow("#ffd23f", 1.8), Geo.box(0.07, 0.006, 0.012, 0.002), Vector3(-0.025 * 0 + 0.022 * (i - 1) * 0, 0.004, -0.04 + i * 0.04), Vector3(0, 0, 0))
				k.add(node, _glow("#ffd23f", 1.8), Geo.box(0.04, 0.006, 0.012, 0.002), Vector3(0.02, 0.004, -0.04 + i * 0.04), Vector3(0, 0.6, 0))
				k.add(node, _glow("#ffd23f", 1.8), Geo.box(0.04, 0.006, 0.012, 0.002), Vector3(-0.02, 0.004, -0.04 + i * 0.04), Vector3(0, -0.6, 0))
			for i in 6:
				k.add(node, steel, Geo.torus(0.02, 0.004, 6, 14), Vector3(0, -0.07 - i * 0.01, 0), Vector3(PI / 2, 0, 0))
		"turret":
			for i in 3:
				k.add(node, metal, Geo.cylinder(0.008, 0.008, 0.12, 8), Vector3(sin(i * 2.094) * 0.045, -0.07, cos(i * 2.094) * 0.045), Vector3(sin(i * 2.094) * 0.5, 0, -cos(i * 2.094) * 0.5))
			k.add(node, M, Geo.sphere(0.05, 14, 10), Vector3(0, 0.0, 0))
			k.add(node, A, Geo.box(0.05, 0.05, 0.12, 0.01), Vector3(0, 0.05, -0.03))
			k.add(node, dark, Geo.cylinder(0.012, 0.012, 0.1, 10), Vector3(0, 0.05, -0.12), Vector3(PI / 2, 0, 0))
			k.add(node, _glow("#ff4d4d", 2.5), Geo.sphere(0.012, 8, 6), Vector3(0, 0.082, 0.02))
		"healthInfuser":
			k.add(node, _p("#f4f7f9", 0.4), Geo.rounded_box(0.12, 0.13, 0.08, 2, 0.015), Vector3(0, -0.02, 0))
			k.add(node, _p("#e63946", 0.4), Geo.box(0.07, 0.02, 0.012, 0.002), Vector3(0, -0.02, 0.043))
			k.add(node, _p("#e63946", 0.4), Geo.box(0.02, 0.07, 0.012, 0.002), Vector3(0, -0.02, 0.043))
			k.add(node, _glow("#5ef08b", 1.6), Geo.cylinder(0.022, 0.022, 0.1, 14), Vector3(0, 0.1, 0))
			k.add(node, metal, Geo.cylinder(0.026, 0.026, 0.014, 14), Vector3(0, 0.155, 0))
			k.add(node, steel, Geo.cylinder(0.003, 0.003, 0.07, 6), Vector3(0, 0.2, 0))
			k.add(node, A, Geo.torus(0.03, 0.005, 6, 18), Vector3(0, 0.055, 0), Vector3(PI / 2, 0, 0))
		"stickyBomb":
			k.add(node, _p("#3b8f4a", 0.2), Geo.sphere(0.065, 18, 12), Vector3(0, 0, 0))
			for i in 5:
				k.add(node, _p("#3b8f4a", 0.2), Geo.sphere(0.014, 8, 6), Vector3(sin(i * 1.3) * 0.06, -0.06 - (i % 2) * 0.02, cos(i * 1.3) * 0.05))
			k.add(node, _glow("#ff4d4d", 3.0), Geo.sphere(0.014, 8, 6), Vector3(0, 0.068, 0))
			k.add(node, metal, Geo.cylinder(0.02, 0.026, 0.02, 12), Vector3(0, 0.055, 0))
			k.add(node, _p("#ffffff", 0.3), Geo.torus(0.062, 0.005, 6, 24), Vector3(0, 0.0, 0), Vector3(0.3, 0, 0))
		"remoteCharge":
			k.add(node, _p("#cfae7a", 0.7), Geo.box(0.13, 0.07, 0.06, 0.006), Vector3(0, -0.03, 0))
			k.add(node, dark, Geo.box(0.134, 0.012, 0.064, 0.002), Vector3(0, -0.03, 0))
			k.add(node, metal, Geo.cylinder(0.005, 0.005, 0.11, 6), Vector3(0.05, 0.06, 0))
			k.add(node, _glow("#ff4d4d", 3.0), Geo.sphere(0.014, 8, 6), Vector3(-0.04, 0.012, 0.03))
			k.add(node, dark, Geo.box(0.05, 0.02, 0.03, 0.004), Vector3(0, 0.017, 0))
			k.add(node, A, Geo.cylinder(0.014, 0.014, 0.014, 12), Vector3(0.01, 0.034, 0))
		"barricade":
			for i in 3:
				k.add(node, _p("#d8b36a", 0.7), Geo.box(0.17, 0.045, 0.016, 0.004), Vector3(0, -0.06 + i * 0.06, 0))
				k.add(node, _p("#ffd23f", 0.5), Geo.box(0.02, 0.046, 0.018, 0.002), Vector3(-0.055, -0.06 + i * 0.06, 0), Vector3(0, 0, 0.5))
				k.add(node, _p("#ffd23f", 0.5), Geo.box(0.02, 0.046, 0.018, 0.002), Vector3(0.0, -0.06 + i * 0.06, 0), Vector3(0, 0, 0.5))
				k.add(node, _p("#ffd23f", 0.5), Geo.box(0.02, 0.046, 0.018, 0.002), Vector3(0.055, -0.06 + i * 0.06, 0), Vector3(0, 0, 0.5))
			for s in [-1.0, 1.0]:
				k.add(node, metal, Geo.box(0.014, 0.2, 0.03, 0.003), Vector3(s * 0.075, 0.0, 0.02))
		_:
			k.add(node, M, Geo.sphere(0.07, 16, 12))
			k.add(node, metal, GunKit.tube(0.025, 0.04), Vector3(0, 0.075, 0), Vector3(PI / 2, 0, 0))
	k.bake()
