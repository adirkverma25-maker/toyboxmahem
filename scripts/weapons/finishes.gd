class_name Finishes
extends RefCounted
## Ranged finishes use the base weapon ID. Knife variants use their existing model IDs.
const LIST := {
	"roaster": {"title":"Solar Flare", "cost":350, "palette":"BE344C 291633 FFB145 FF7B33 FFEDAC", "description":"Ten ember fins twist down the wand as the flame catches."},
	"mortar": {"title":"Moonrise", "cost":500, "palette":"274874 121534 D59336 58F9EA FFF6CB", "description":"A lunar dial travels up the barrel and returns as the next round seats."},
	"yoyo": {"title":"Camellia", "cost":250, "palette":"CF3163 372349 AD2466 FFBED0 FFE8BB", "description":"Two enamel flowers spin in opposite directions as the disc returns."},
	"clockwork": {"title":"Escapement", "cost":500, "palette":"246A66 152844 E69938 62FFF3 F9EDCE", "description":"A toothed brass wheel turns with each wind of the crank."},
	"plasti9": {"title": "Pinwheel", "cost": 250, "palette": "FF365C 481F69 FFC321 56FFEC FFF2CA", "description": "Each tap turns the candy vanes. Inspect spins them into a blur."},
	"atm": {"title": "Jackpot", "cost": 500, "palette": "137962 092637 FDBD43 FFF2BF EB284B", "description": "Three reels tumble on reload and stop left to right on 777. The last reel lands near the end of the reload."},
	"foamFury": {"title": "High Tide", "cost": 350, "palette": "0C61D2 0E234B 42ECE9 86FFFF FFF3BD", "description": "The wave rolls toward the muzzle during a burst. A tiny propeller coasts to a stop when you let go."},
	"starlightZapper": {"title": "Orrery", "cost": 500, "palette": "5232B1 1D1344 F59D52 FFB9F8 FAEFFF", "description": "Two satellites circle in opposite directions. They align with the central star when the cell fills."},
	"brickbreaker": {"title": "Punch Clock", "cost": 500, "palette": "E04414 271C32 EFB343 FF693A E8E0BD", "description": "Each heavy shot drives a pair of brass gears. The punch strip lights up as the mechanism settles."},
	"slingshot": {"title": "Honey Drop", "cost": 350, "palette": "FFAC13 522546 FFF2C9 FFD534 F55983", "description": "The bee opens its wings as you pull. At full draw they flutter, then fold flat on release."},
	"bubbleBlaster": {"title": "Soda Float", "cost": 250, "palette": "FF6282 671950 65F5DE FFF6B4 FFFFF0", "description": "Bubbles climb the soda sign in staggered pairs after a shot. Reload starts a fresh fizz."},
	"crayonCannon": {"title": "Color Wheel", "cost": 350, "palette": "5933C4 21193D FFBD16 57FFEB FF355D", "description": "The pigment wheel advances a swatch per launch. Inspect spins all eight enamel segments together."},
	"harpoon": {"title": "Deep Finder", "cost": 500, "palette": "056478 0A203D FF6B34 81FFB8 FFF3D3", "description": "A luminous sweep follows each launch. Three dots on the dial are decorative."},
	"jackBlaster": {"title": "Curtain Call", "cost": 500, "palette": "95223D 31142C F7BC49 FFF2AE FEF3E0", "description": "The stage curtains shut over JACK as the action cycles. They part again when the toy is ready."},
	"fireworks": {"title": "Grand Finale", "cost": 350, "palette": "1B2A6B 0B1030 F2C14E 9BF6FF F72585", "description": "Midnight blue rockets with gold caps. A ring of stars wheels round the one in your hand and speeds up when you throw."},
	"plungerBow": {"title": "Sun Moth", "cost": 500, "palette": "40327F 191833 FFB32F FFE9B0 EF4F78", "description": "The wings fan out around the sun as the string draws back. They fold inward on release."},
	"popcornPopper": {"title": "Matinee", "cost": 350, "palette": "E82542 511B39 FFEABB FFE879 FFC124", "description": "Three kernels rise one by one with the burst and bounce back into the striped carton."},
	"ranger": {"title": "Sundial", "cost": 350, "palette": "1E998B 382033 EEB148 FFF0A1 FFF0CC", "description": "A brass hand travels around the dial as the cylinder turns. Inspect winds it through a full day."},
	"rapidRascal": {"title": "Lap Zero", "cost": 350, "palette": "D6FA2C 182332 F64D29 FFFFCC FFFDFC", "description": "The needle swings toward the red end during a burst. It falls back to the grid as firing stops."},
	"repeater": {"title": "Midnight Mail", "cost": 500, "palette": "172F67 151C34 D59C43 FFE67F EAD9AF", "description": "Each lever stroke sends four lit coaches along the blue track. Inspect brings the train home."},
	"sizzler": {"title": "Dragon Fruit", "cost": 350, "palette": "F92C71 381836 80D746 FFF5AB FFF2EC", "description": "The fruit turns as the barrel kicks. Green peel fins lift in sequence and settle against the shell."},
	"slipstream": {"title": "Afterimage", "cost": 250, "palette": "19C5F1 24195E F93489 C8FEFF F7F5FF", "description": "Three arrows slide toward the muzzle as speed builds. They drift back together when you stop."},
	"slugger": {"title": "Grand Slam", "cost": 350, "palette": "FBF0D7 152557 E83731 FFD73A D89D48", "description": "The stitched ball spins at launch. A shell insertion turns the seams back to their starting angle."},
	"throwingKnives": {"title": "Paper Cranes", "cost": 250, "palette": "F34849 251946 FFE3AA 8EFFFD F8F7EC", "description": "Folded fins fan out at the wrist flick. The next set folds flat as it arrives in hand."},
	"thunderspring": {"title": "Storm Glass", "cost": 350, "palette": "4345AE 151534 CCACFF 80FFFF FFFF9A", "description": "A lightning bolt breaks into ten floating pieces on firing. They reconnect as the bolt closes."},
	"tumbleweed": {"title": "Sidewinder", "cost": 350, "palette": "C96926 3D1936 F3BE44 B2FF78 FFF4AE", "description": "A lime head leads the linked scales through a ripple with every burst. The tail settles last."},
	"walloper": {"title": "Bass Drop", "cost": 500, "palette": "7223B3 201832 FA4BA6 6DFFF4 EAE3FF", "description": "Three speaker rings pulse out of phase with each hit of recoil. Nine bars fall away like a fading beat."},
	# melee skins: `melee` is the weapon they fit, the models are in assets/melee/skins.glb
	"koi": {"title":"Koi Current", "cost":500, "melee":"sword", "palette":"1F3450 15202C DFE6EC 53E6FF F0581C", "description":"Two koi curl round the guard of a curved blade. The third cut in a row turns the whole sword through a full circle."},
	"comets": {"title":"Comet Twins", "cost":500, "melee":"dualBlades", "palette":"B88A45 1F3450 DFE6EC FF8A2B 6AA8FF", "description":"One blade burns warm and one runs cold. The third hit rolls both of them through a double windmill."},
	"lanternPike": {"title":"Lantern Pike", "cost":350, "melee":"spear", "palette":"A82C1A 27456A B88A45 F1DFB8 DFE6EC", "description":"A paper lantern swings under the blade as you move. The third thrust comes out of a double twirl."},
	"rosette": {"title":"Rosette", "cost":500, "melee":"riotShield", "palette":"FFC42E E8324F 2F8FE8 29B07A 7D4BE0", "description":"A leaded sun window you can see through. The third bash spins the glass like a wheel."},
	"geode": {"title":"Geode", "cost":350, "melee":"pickaxe", "palette":"6F6A78 8A5A3C 8B4FE0 6A22D6 E6D6FF", "description":"Six shards orbit the crystal head and fly outward on the strike. The third swing flips the pick right over."},
	"karambit": {"title": Knife.NAMES.karambit, "cost": 350},
	"dagger": {"title": Knife.NAMES.dagger, "cost": 250},
	"xeno": {"title": Knife.NAMES.xeno, "cost": 500},
	"champion": {"title": Knife.NAMES.champion, "cost": 500},
	"overdrive": {"title": Knife.NAMES.overdrive, "cost": 500},
}

static func weapon(id: String) -> String:
	return "knife" if id in Knife.KINDS else str(LIST.get(id, {}).get("melee", id))

## The skin that fits a melee weapon ("" if none does).
static func for_melee(kind: String) -> String:
	for id in LIST:
		if LIST[id].get("melee", "") == kind:
			return id
	return ""

static func selected(gun: String) -> String:
	var saved = Settings.get_v("finishes")
	var id = Settings.get_v("knife") if gun == "knife" else (saved.get(gun, "") if saved is Dictionary else "")
	if id is String and LIST.has(id) and weapon(id) == gun and Progress.owns("skin:" + id) and Progress.owns(gun):
		return id
	return ""

static func equip(gun: String, id: String) -> bool:
	if not Progress.owns(gun) or (id != "" and (not LIST.has(id) or weapon(id) != gun or not Progress.owns("skin:" + id))):
		return false
	if gun == "knife":
		Settings.set_v("knife", id if id != "" else "butterfly")
	else:
		var saved = Settings.get_v("finishes")
		var next: Dictionary = saved.duplicate() if saved is Dictionary else {}
		next[gun] = id
		Settings.set_v("finishes", next)
	return true

## Decorations are separate meshes baked from the Blender collection at 12 Hz.
## Never change a shared GunKit material or the weapon's functional parts.
const PAINT := {"2c2f34": 0, "1d1f22": 1, "3a3e44": 0, "111214": 1, "8f959c": 2,
	"f4fff0": 3, "21e6ff": 3, "fff2bc": 4, "20355b": 4, "f2f7ff": 4, "ff4fd8": 4,
	"e63946": 3, "6b4226": 1, "d6fbff": 1, "5ff4ff": 3}
var tracks: Array[MeshInstance3D] = []
var phase := 0.0
var last_pose := -1.0

func mount(model: Node3D, id: String) -> void:
	var palette: PackedStringArray = LIST[id].palette.split(" ")
	var paints := []
	for i in palette.size():
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(palette[i])
		mat.metallic = 0.56 if i == 2 else 0.24
		mat.roughness = 0.29
		mat.clearcoat_enabled = true
		if i == 3:
			mat.emission_enabled = true
			mat.emission = mat.albedo_color
			mat.emission_energy_multiplier = 1.25
		paints.append(mat)
	for child in model.find_children("*", "MeshInstance3D", true, false):
		var original = child.material_override
		if not original is StandardMaterial3D or original.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		var color: String = original.albedo_color.to_html(false)
		if color in ["050506","121315","ff6a00","ff8c1a","c9a14a","b8683a"] or original.albedo_texture:
			continue
		var index: int = PAINT.get(color, 2)
		if id == "throwingKnives":
			index = 4 if color == "8f959c" else 0
		if id == "fireworks":
			index = {"fff4e0": 2, "ffd23f": 2, "d9a05b": 1, "c98f55": 0, "d62839": 4, "ffcf5a": 3}.get(color, 0)
		child.material_override = paints[index]
	var trim := StandardMaterial3D.new()
	trim.vertex_color_use_as_albedo = true
	trim.vertex_color_is_srgb = true
	trim.roughness = 0.33
	trim.metallic = 0.22
	var parts: Dictionary = model.get("parts")
	var baked: Node = load("res://assets/skins/" + id + ".scn").instantiate()
	for piece in baked.get_children():
		var anchor := model
		if id == "yoyo":
			anchor = parts.disc
		elif piece.name == "Magazine" and parts.has("mag"):
			anchor = parts.mag
		elif id == "plasti9" and piece.name != "Grip":
			anchor = parts.charge
		elif id == "fireworks":
			anchor = parts.rocket
		elif id == "throwingKnives":
			anchor = parts["k" + str(1 - roundi(piece.position.x / 0.03))]
		piece.owner = null
		baked.remove_child(piece)
		anchor.add_child(piece)
		piece.material_override = trim
		if piece.has_meta("poses"):
			tracks.append(piece)
		elif anchor != model:
			piece.transform = anchor.transform.affine_inverse() * piece.transform
	baked.free()

func pose(t: float) -> void:
	if is_equal_approx(t, last_pose):
		return
	last_pose = t
	var sample := clampf(t, 0.0, 1.0) * 48.0
	var frame := mini(47, int(sample))
	for mesh in tracks:
		var poses: Array = mesh.get_meta("poses")
		mesh.transform = (poses[frame] as Transform3D).interpolate_with(poses[frame + 1], sample - frame)

func update(dt: float, id: String, c: Dictionary, inspect: float, reload: float) -> void:
	var ws: WeaponState = c.ws
	if c.reducedMotion or not ws:
		pose(0)
		return
	if inspect > 0:
		pose(1.0 - inspect / 2.4)
	elif id == "clockwork" and ws.reloading:
		pose(clampf(ws.reload_t / ws.cfg.crank.time,0.0,1.0))
	elif id == "yoyo":
		pose(clampf((c.now - ws.next_fire + 0.05) / 0.6, 0, 1))
	elif ws.reloading:
		pose(reload)
	elif id == "roaster" and c.now - ws.last_shot < 0.16:
		phase = fmod(phase + dt * 0.85, 1.0)
		pose(phase)
	elif id == "atm":
		pose(0)
	elif id == "starlightZapper":
		pose(1.0 - ws.mag / ws.cfg.magSize)
	elif id == "plungerBow":
		pose(0.15 + c.charge * 0.13)
	elif id == "slingshot":
		phase = fmod(phase + dt * (0.15 + c.charge * 0.5), 1.0) if c.charge > 0 else 0.0
		pose(phase)
	elif id == "slipstream":
		pose(0.14 + clampf(c.speed / 9.0, 0, 1) * 0.1)
	else:
		var elapsed: float = c.now - ws.last_shot
		var window := clampf(60.0 / ws.cfg.rpm, 0.28, 1.1)
		# Finish the current rotation after release, even at low frame rates.
		if elapsed < window or phase > 0:
			phase += dt / (window * 1.45)
			if phase >= 1.0:
				phase = fmod(phase, 1.0) if elapsed < window else 0.0
		pose(phase)
