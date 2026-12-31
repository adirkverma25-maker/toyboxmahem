class_name MeleeModel
## The toy melee weapons (Cfg.MELEE): a plastic sword for Lights, a plastic spear or a Riot Shield for Mediums,
## a pickaxe for Heavies. The shield is built facing -Z (its face looks along the arm) with the handle at the origin.
## Built pointing down -Z with the grip at the origin. Swings are keyframed: wind-up, strike, follow-through,
## recover. Hits in a row step through a combo (VIEW_KEYS, then COMBO). `pose` is first person (view space), `arm_dir` drives a toy's right arm in third person.

## first-person keyframes: [time 0..1, euler (x, y, z), position]; the first/last key is the ready pose
const VIEW_KEYS := {
	"foxLamp": [[0.0, Vector3(0.25, -0.35, -0.55), Vector3(0.24, -0.26, -0.42)],
		[0.14, Vector3(0.5, 0.95, -1.3), Vector3(0.36, -0.12, -0.34)], [0.45, Vector3(0.0, -1.2, -1.2), Vector3(-0.2, -0.24, -0.52)], [0.6, Vector3(-0.1, -1.4, -1.1), Vector3(-0.26, -0.27, -0.46)], [1.0, Vector3(0.25, -0.35, -0.55), Vector3(0.24, -0.26, -0.42)]],
	"sword": [
		[0.0, Vector3(0.25, -0.35, -0.55), Vector3(0.24, -0.26, -0.42)],
		[0.22, Vector3(0.95, 0.95, -1.1), Vector3(0.36, 0.06, -0.3)],  # wind-up: up and back over the right shoulder
		[0.5, Vector3(-0.55, -1.25, 0.7), Vector3(-0.22, -0.3, -0.5)],  # strike: a fast diagonal cut to lower left
		[0.66, Vector3(-0.7, -1.45, 0.9), Vector3(-0.3, -0.36, -0.44)],  # follow-through
		[1.0, Vector3(0.25, -0.35, -0.55), Vector3(0.24, -0.26, -0.42)],
	],
	"dualBlades": [
		[0.0, Vector3(0.2, -0.3, -0.5), Vector3(0.22, -0.26, -0.42)],
		[0.2, Vector3(0.9, 0.7, -0.9), Vector3(0.34, 0.04, -0.3)],  # both blades raised
		[0.45, Vector3(-0.4, -1.0, 0.5), Vector3(-0.14, -0.3, -0.55)],  # a crossing cut
		[0.62, Vector3(-0.5, -1.2, 0.6), Vector3(-0.2, -0.34, -0.5)],
		[1.0, Vector3(0.2, -0.3, -0.5), Vector3(0.22, -0.26, -0.42)],
	],
	"knife": [
		[0.0, Vector3(0.25, -0.35, -0.55), Vector3(0.24, -0.26, -0.42)],
		[0.3, Vector3(0.3, 0.3, -0.5), Vector3(0.3, -0.2, -0.3)],
		[0.55, Vector3(0.0, -0.2, -0.1), Vector3(0.06, -0.22, -0.8)],  # a short thrust
		[0.7, Vector3(0.0, -0.2, -0.1), Vector3(0.06, -0.22, -0.76)],
		[1.0, Vector3(0.25, -0.35, -0.55), Vector3(0.24, -0.26, -0.42)],
	],
	"pickaxe": [
		[0.0, Vector3(0.3, -0.3, -0.4), Vector3(0.24, -0.24, -0.42)],
		[0.3, Vector3(1.2, 0.2, -0.3), Vector3(0.28, 0.02, -0.32)],  # raised up over the shoulder
		[0.55, Vector3(-0.6, -0.1, -0.2), Vector3(0.06, -0.3, -0.6)],  # chop down and forward
		[0.7, Vector3(-0.7, -0.1, -0.2), Vector3(0.05, -0.32, -0.58)],
		[1.0, Vector3(0.3, -0.3, -0.4), Vector3(0.24, -0.24, -0.42)],
	],
	"spear": [
		[0.0, Vector3(0.12, -0.05, -0.1), Vector3(0.2, -0.24, -0.35)],
		[0.3, Vector3(0.2, 0.06, -0.15), Vector3(0.24, -0.18, -0.08)],  # wind-up: drawn back, tip raised
		[0.48, Vector3(0.02, 0.0, -0.05), Vector3(0.08, -0.14, -0.95)],  # thrust
		[0.62, Vector3(0.02, 0.0, -0.05), Vector3(0.08, -0.15, -0.9)],  # hold
		[1.0, Vector3(0.12, -0.05, -0.1), Vector3(0.2, -0.24, -0.35)],
	],
	"riotShield": [
		[0.0, Vector3(0.05, -0.75, 0.05), Vector3(0.34, -0.3, -0.5)],
		[0.25, Vector3(0.05, -0.35, 0.0), Vector3(0.26, -0.27, -0.36)],  # drawn back
		[0.45, Vector3(0.0, 0.0, 0.0), Vector3(0.04, -0.22, -0.78)],  # bash: face first, straight out
		[0.6, Vector3(0.0, 0.0, 0.0), Vector3(0.04, -0.23, -0.74)],
		[1.0, Vector3(0.05, -0.75, 0.05), Vector3(0.34, -0.3, -0.5)],
	],
}
## The second and third hit of a combo (VIEW_KEYS is the first). Each starts and ends in the same ready pose.
const COMBO := {
	"foxLamp": [  # back the other way, down the middle, then a full turn
		[[0.0, Vector3(0.25, -0.35, -0.55), Vector3(0.24, -0.26, -0.42)], [0.14, Vector3(0.1, -1.2, 1.2), Vector3(-0.26, -0.2, -0.38)], [0.45, Vector3(0.2, 1.0, 1.3), Vector3(0.3, -0.16, -0.52)], [0.6, Vector3(0.2, 1.2, 1.2), Vector3(0.36, -0.14, -0.44)], [1.0, Vector3(0.25, -0.35, -0.55), Vector3(0.24, -0.26, -0.42)]],
		[[0.0, Vector3(0.25, -0.35, -0.55), Vector3(0.24, -0.26, -0.42)], [0.16, Vector3(1.4, 0.1, 0.2), Vector3(0.16, 0.08, -0.32)], [0.46, Vector3(-0.6, 0.0, 0.1), Vector3(0.04, -0.28, -0.62)], [0.62, Vector3(-0.7, 0.0, 0.1), Vector3(0.04, -0.33, -0.56)], [1.0, Vector3(0.25, -0.35, -0.55), Vector3(0.24, -0.26, -0.42)]],
		[[0.0, Vector3(0.25, -0.35, -0.55), Vector3(0.24, -0.26, -0.42)], [0.12, Vector3(0.0, 1.2, -1.5), Vector3(0.34, -0.2, -0.36)], [0.5, Vector3(0.0, -1.5, -1.5), Vector3(-0.3, -0.2, -0.56)], [0.66, Vector3(0.0, -1.7, -1.5), Vector3(-0.36, -0.22, -0.44)], [1.0, Vector3(0.25, -0.35, -0.55), Vector3(0.24, -0.26, -0.42)]]],
	"sword": [
		[  # a rising backhand from the lower left
			[0.0, Vector3(0.25, -0.35, -0.55), Vector3(0.24, -0.26, -0.42)],
			[0.2, Vector3(-0.35, 1.15, 1.0), Vector3(-0.24, -0.3, -0.4)],
			[0.48, Vector3(0.75, -0.95, 0.75), Vector3(0.3, 0.0, -0.52)],
			[0.64, Vector3(0.95, -1.15, 0.6), Vector3(0.36, 0.05, -0.44)],
			[1.0, Vector3(0.25, -0.35, -0.55), Vector3(0.24, -0.26, -0.42)]],
		[  # overhead cleave, straight down the middle
			[0.0, Vector3(0.25, -0.35, -0.55), Vector3(0.24, -0.26, -0.42)],
			[0.26, Vector3(1.55, 0.0, 1.45), Vector3(0.1, 0.1, -0.34)],
			[0.5, Vector3(-0.6, 0.05, 1.5), Vector3(0.02, -0.26, -0.62)],
			[0.68, Vector3(-0.72, 0.05, 1.5), Vector3(0.02, -0.32, -0.56)],
			[1.0, Vector3(0.25, -0.35, -0.55), Vector3(0.24, -0.26, -0.42)]],
	],
	"dualBlades": [
		[  # left, then right: two quick stabs (the blades slide past each other in `animate`)
			[0.0, Vector3(0.2, -0.3, -0.5), Vector3(0.22, -0.26, -0.42)],
			[0.16, Vector3(0.15, 0.0, 0.0), Vector3(0.05, -0.22, -0.3)],
			[0.34, Vector3(0.05, 0.12, 0.25), Vector3(0.04, -0.2, -0.52)],
			[0.62, Vector3(0.05, -0.12, -0.25), Vector3(0.0, -0.2, -0.56)],
			[1.0, Vector3(0.2, -0.3, -0.5), Vector3(0.22, -0.26, -0.42)]],
		[  # windmill: both blades roll over forwards
			[0.0, Vector3(0.2, -0.3, -0.5), Vector3(0.22, -0.26, -0.42)],
			[0.2, Vector3(0.5, 0.0, 0.0), Vector3(0.05, -0.1, -0.42)],
			[0.55, Vector3(0.0, 0.0, 0.0), Vector3(0.0, -0.17, -0.68)],
			[0.72, Vector3(-0.2, 0.0, 0.0), Vector3(0.0, -0.24, -0.6)],
			[1.0, Vector3(0.2, -0.3, -0.5), Vector3(0.22, -0.26, -0.42)]],
	],
	"knife": [
		[
			[0.0, Vector3(0.25, -0.35, -0.55), Vector3(0.24, -0.26, -0.42)],
			[0.3, Vector3(0.1, 0.9, 0.4), Vector3(-0.1, -0.22, -0.36)],
			[0.55, Vector3(0.1, -0.8, 0.4), Vector3(0.3, -0.18, -0.55)],
			[1.0, Vector3(0.25, -0.35, -0.55), Vector3(0.24, -0.26, -0.42)]],
	],
	"pickaxe": [
		[  # sideways hook, the head laid flat
			[0.0, Vector3(0.3, -0.3, -0.4), Vector3(0.24, -0.24, -0.42)],
			[0.3, Vector3(0.15, -1.0, 1.35), Vector3(0.36, -0.1, -0.34)],
			[0.55, Vector3(0.0, 0.85, 1.5), Vector3(-0.12, -0.16, -0.58)],
			[0.7, Vector3(-0.05, 1.1, 1.5), Vector3(-0.2, -0.18, -0.5)],
			[1.0, Vector3(0.3, -0.3, -0.4), Vector3(0.24, -0.24, -0.42)]],
		[  # dig: from low by the hip, up through the middle, blade first
			[0.0, Vector3(0.3, -0.3, -0.4), Vector3(0.24, -0.24, -0.42)],
			[0.28, Vector3(-0.95, 0.1, 0.2), Vector3(0.16, -0.36, -0.36)],
			[0.55, Vector3(0.85, 0.05, 0.1), Vector3(0.05, -0.08, -0.62)],
			[0.7, Vector3(1.05, 0.05, 0.0), Vector3(0.06, -0.02, -0.55)],
			[1.0, Vector3(0.3, -0.3, -0.4), Vector3(0.24, -0.24, -0.42)]],
	],
	"spear": [
		[  # a wide sweep with the shaft
			[0.0, Vector3(0.12, -0.05, -0.1), Vector3(0.2, -0.24, -0.35)],
			[0.28, Vector3(0.1, -0.95, -0.2), Vector3(0.3, -0.2, -0.3)],
			[0.5, Vector3(0.0, 0.75, -0.1), Vector3(-0.08, -0.2, -0.5)],
			[0.64, Vector3(0.0, 0.95, -0.1), Vector3(-0.14, -0.21, -0.42)],
			[1.0, Vector3(0.12, -0.05, -0.1), Vector3(0.2, -0.24, -0.35)]],
		[  # twirl, then the longest thrust (the twirl is in `animate`)
			[0.0, Vector3(0.12, -0.05, -0.1), Vector3(0.2, -0.24, -0.35)],
			[0.34, Vector3(0.1, 0.05, 0.0), Vector3(0.16, -0.16, -0.38)],
			[0.52, Vector3(0.0, 0.03, 0.0), Vector3(0.03, -0.12, -1.05)],
			[0.66, Vector3(0.0, 0.03, 0.0), Vector3(0.03, -0.13, -1.0)],
			[1.0, Vector3(0.12, -0.05, -0.1), Vector3(0.2, -0.24, -0.35)]],
	],
	"riotShield": [
		[  # turned on its side: the rim chops down
			[0.0, Vector3(0.05, -0.75, 0.05), Vector3(0.34, -0.3, -0.5)],
			[0.27, Vector3(0.6, -0.3, 1.35), Vector3(0.16, 0.06, -0.46)],
			[0.46, Vector3(-0.5, 0.0, 1.55), Vector3(0.02, -0.26, -0.72)],
			[0.6, Vector3(-0.55, 0.0, 1.55), Vector3(0.02, -0.3, -0.68)],
			[1.0, Vector3(0.05, -0.75, 0.05), Vector3(0.34, -0.3, -0.5)]],
		[  # scoop: low, then up and away
			[0.0, Vector3(0.05, -0.75, 0.05), Vector3(0.34, -0.3, -0.5)],
			[0.27, Vector3(-0.55, -0.1, 0.0), Vector3(0.1, -0.44, -0.42)],
			[0.47, Vector3(0.5, 0.0, 0.0), Vector3(0.02, -0.1, -0.82)],
			[0.62, Vector3(0.6, 0.0, 0.0), Vector3(0.02, -0.06, -0.76)],
			[1.0, Vector3(0.05, -0.75, 0.05), Vector3(0.34, -0.3, -0.5)]],
	],
}
## a swing this long after the last one starts the combo again
const COMBO_RESET := 0.9
## first person with the shield raised to block
const BLOCK_VIEW := [Vector3(0.0, 0.06, 0.0), Vector3(0.02, -0.21, -0.5)]
## third person with the shield raised: the arm across the chest
const BLOCK_ARM := [Vector3(-0.25, 0.15, 1), -1.2]
## third-person keyframes: [time, arm direction in torso space (+Z forward), forearm bend]
const ARM_KEYS := {
	"foxLamp": [[0.0, Vector3(-0.1, -0.2, 1), -0.2], [0.14, Vector3(0.9, 0.2, 0.4), -0.8], [0.45, Vector3(-0.8, -0.1, 0.8), -0.1], [0.6, Vector3(-0.9, -0.1, 0.6), -0.1], [1.0, Vector3(-0.1, -0.2, 1), -0.2]],
	"sword": [[0.0, Vector3(-0.1, -0.2, 1), -0.2], [0.22, Vector3(0.6, 0.9, -0.1), -1.2], [0.5, Vector3(-0.8, -0.3, 0.9), -0.1], [0.66, Vector3(-0.9, -0.5, 0.6), -0.1], [1.0, Vector3(-0.1, -0.2, 1), -0.2]],
	"dualBlades": [[0.0, Vector3(-0.1, -0.2, 1), -0.3], [0.2, Vector3(0.5, 0.8, 0.1), -1.2], [0.45, Vector3(-0.6, -0.4, 0.9), -0.1], [0.62, Vector3(-0.7, -0.5, 0.7), -0.1], [1.0, Vector3(-0.1, -0.2, 1), -0.3]],
	"knife": [[0.0, Vector3(-0.1, -0.2, 1), -0.5], [0.3, Vector3(0.2, 0.3, 0.7), -1.2], [0.55, Vector3(-0.05, -0.1, 1), -0.1], [0.7, Vector3(-0.05, -0.1, 1), -0.1], [1.0, Vector3(-0.1, -0.2, 1), -0.5]],
	"pickaxe": [[0.0, Vector3(-0.1, -0.2, 1), -0.3], [0.3, Vector3(0.1, 1.0, 0.2), -1.2], [0.55, Vector3(-0.1, -0.6, 0.8), -0.1], [0.7, Vector3(-0.1, -0.6, 0.8), -0.1], [1.0, Vector3(-0.1, -0.2, 1), -0.3]],
	"riotShield": [[0.0, Vector3(-0.15, -0.45, 1), -0.6], [0.25, Vector3(0.1, -0.2, 0.4), -1.3], [0.45, Vector3(-0.1, 0.0, 1), -0.2], [0.6, Vector3(-0.1, 0.0, 1), -0.2], [1.0, Vector3(-0.15, -0.45, 1), -0.6]],
	"spear": [[0.0, Vector3(-0.1, -0.1, 1), -0.4], [0.3, Vector3(0.1, 0.1, 0.4), -1.3], [0.48, Vector3(-0.05, 0.05, 1), 0.0], [0.62, Vector3(-0.05, 0.05, 1), 0.0], [1.0, Vector3(-0.1, -0.1, 1), -0.4]],
}
const ARM_COMBO := {
	"foxLamp": [
		[[0.0, Vector3(-0.1, -0.2, 1), -0.2], [0.14, Vector3(-0.9, 0.0, 0.5), -0.6], [0.45, Vector3(0.8, 0.1, 0.7), -0.1], [0.6, Vector3(0.9, 0.1, 0.5), -0.1], [1.0, Vector3(-0.1, -0.2, 1), -0.2]],
		[[0.0, Vector3(-0.1, -0.2, 1), -0.2], [0.16, Vector3(0.0, 1.0, 0.0), -1.0], [0.46, Vector3(-0.1, -0.5, 0.9), -0.05], [0.62, Vector3(-0.1, -0.7, 0.8), -0.05], [1.0, Vector3(-0.1, -0.2, 1), -0.2]],
		[[0.0, Vector3(-0.1, -0.2, 1), -0.2], [0.12, Vector3(1.0, 0.0, 0.2), -0.5], [0.5, Vector3(-1.0, 0.0, 0.4), 0.0], [0.66, Vector3(-1.0, 0.0, 0.1), 0.0], [1.0, Vector3(-0.1, -0.2, 1), -0.2]]],
	"sword": [
		[[0.0, Vector3(-0.1, -0.2, 1), -0.2], [0.2, Vector3(-0.9, -0.5, 0.6), -0.6], [0.48, Vector3(0.7, 0.5, 0.7), -0.1], [0.64, Vector3(0.8, 0.6, 0.4), -0.1], [1.0, Vector3(-0.1, -0.2, 1), -0.2]],
		[[0.0, Vector3(-0.1, -0.2, 1), -0.2], [0.26, Vector3(0.0, 1.0, -0.2), -1.1], [0.5, Vector3(-0.1, -0.5, 0.9), -0.05], [0.68, Vector3(-0.1, -0.7, 0.8), -0.05], [1.0, Vector3(-0.1, -0.2, 1), -0.2]]],
	"dualBlades": [
		[[0.0, Vector3(-0.1, -0.2, 1), -0.3], [0.16, Vector3(0.2, 0, 0.4), -1.4], [0.34, Vector3(-0.1, 0, 1), 0.0], [0.46, Vector3(0.1, 0, 0.6), -1.0], [0.62, Vector3(-0.2, 0, 1), 0.0], [1.0, Vector3(-0.1, -0.2, 1), -0.3]],
		[[0.0, Vector3(-0.1, -0.2, 1), -0.3], [0.2, Vector3(0.1, 1.0, 0.1), -0.8], [0.4, Vector3(0, -0.4, 1), -0.1], [0.55, Vector3(0, 0.5, 0.8), -0.4], [0.72, Vector3(0, -0.6, 0.8), -0.1], [1.0, Vector3(-0.1, -0.2, 1), -0.3]]],
	"knife": [
		[[0.0, Vector3(-0.1, -0.2, 1), -0.5], [0.3, Vector3(-0.7, 0.1, 0.7), -1.0], [0.55, Vector3(0.6, 0.1, 0.8), -0.1], [1.0, Vector3(-0.1, -0.2, 1), -0.5]]],
	"pickaxe": [
		[[0.0, Vector3(-0.1, -0.2, 1), -0.3], [0.3, Vector3(1.0, 0.1, 0.1), -0.7], [0.55, Vector3(-0.7, 0.0, 0.8), -0.1], [0.7, Vector3(-0.9, 0.0, 0.5), -0.1], [1.0, Vector3(-0.1, -0.2, 1), -0.3]],
		[[0.0, Vector3(-0.1, -0.2, 1), -0.3], [0.28, Vector3(0.2, -1.0, 0.0), -0.4], [0.55, Vector3(-0.1, 0.5, 0.9), -0.1], [0.7, Vector3(-0.1, 0.9, 0.6), -0.1], [1.0, Vector3(-0.1, -0.2, 1), -0.3]]],
	"riotShield": [
		[[0.0, Vector3(-0.15, -0.45, 1), -0.6], [0.27, Vector3(0.0, 0.9, 0.5), -0.9], [0.46, Vector3(-0.1, -0.3, 1), -0.1], [0.6, Vector3(-0.1, -0.4, 1), -0.1], [1.0, Vector3(-0.15, -0.45, 1), -0.6]],
		[[0.0, Vector3(-0.15, -0.45, 1), -0.6], [0.27, Vector3(0.1, -0.9, 0.4), -0.9], [0.47, Vector3(-0.1, 0.4, 1), -0.1], [0.62, Vector3(-0.1, 0.5, 0.9), -0.1], [1.0, Vector3(-0.15, -0.45, 1), -0.6]]],
	"spear": [
		[[0.0, Vector3(-0.1, -0.1, 1), -0.4], [0.28, Vector3(0.9, 0.0, 0.4), -0.6], [0.5, Vector3(-0.7, 0.0, 0.8), -0.1], [0.64, Vector3(-0.8, 0.0, 0.6), -0.1], [1.0, Vector3(-0.1, -0.1, 1), -0.4]],
		[[0.0, Vector3(-0.1, -0.1, 1), -0.4], [0.17, Vector3(0.3, 0.7, 0.4), -1.0], [0.34, Vector3(0.1, 0.1, 0.3), -1.4], [0.52, Vector3(-0.05, 0.08, 1), 0.0], [0.66, Vector3(-0.05, 0.08, 1), 0.0], [1.0, Vector3(-0.1, -0.1, 1), -0.4]]],
}


## skin: a melee entry of Finishes.LIST ("" = the original toy)
static func build(kind: String, with_hand := false, skin := "") -> Node3D:
	var root := Node3D.new()
	root.name = "melee_" + kind
	if skin != "":
		_build_skin(root, kind, skin)
		if with_hand:
			_mitten(root)
		return root
	var down := Basis(Vector3.RIGHT, PI / 2)  # cylinders run along Y; turn them to run along Z
	if kind == "pickaxe":
		var handle := Mats.plastic("#8d5a2b", {"rough": 0.6})
		var steel := Mats.metal("#c9d6e3", 0.3)
		var grip := Mats.plastic("#ffd23f", {"rough": 0.5})
		root.add_child(Geo.cylinder(0.02, 0.022, 0.62, 10).mesh_instance(handle, Vector3(0, 0, -0.22), down, false))
		root.add_child(Geo.cylinder(0.026, 0.026, 0.14, 10).mesh_instance(grip, Vector3(0, 0, 0.04), down, false))
		# the head: a curved pick on one side, a flat blade on the other
		root.add_child(Geo.rounded_box(0.05, 0.06, 0.07, 2, 0.01).mesh_instance(steel, Vector3(0, 0, -0.53), Basis(), false))
		root.add_child(Geo.cone(0.03, 0.22, 6).mesh_instance(steel, Vector3(0, 0.13, -0.55), Basis(Vector3.RIGHT, 0.25), false))
		root.add_child(Geo.rounded_box(0.06, 0.12, 0.02, 2, 0.006).mesh_instance(steel, Vector3(0, -0.09, -0.54), Basis(), false))
	elif kind == "foxLamp":
		# a slim dark blade with a blue-hot edge, and a little fox-eared paper lantern swinging from the guard
		var steel := Mats.metal("#2b3044", 0.28)
		var edge := Mats.glow("#4cc9f0", 2.4)
		var cord := Mats.plastic("#1b1f3b", {"rough": 0.7})
		var brass := Mats.metal("#d9a441", 0.3)
		var paper := Mats.glow("#8fdcff", 1.5)
		paper.albedo_color = Color("#eaf8ff")
		root.add_child(Geo.cylinder(0.022, 0.026, 0.2, 10).mesh_instance(cord, Vector3(0, 0, 0.05), down, false))
		for z in [0.12, 0.06, 0.0]:
			root.add_child(Geo.torus(0.025, 0.005, 5, 14).mesh_instance(brass, Vector3(0, 0, z), Basis(), false))
		root.add_child(Geo.cylinder(0.06, 0.06, 0.016, 18).mesh_instance(brass, Vector3(0, 0, -0.06), down, false))
		# the blade leans back a little more with every section, so it curves
		for i in 6:
			var z2 := -0.13 - i * 0.115
			var up := 0.0035 * i * i
			root.add_child(Geo.rounded_box(0.014, 0.05 - i * 0.003, 0.125, 2, 0.004).mesh_instance(steel, Vector3(0, up, z2), Basis(Vector3.RIGHT, 0.028 * i), false))
			root.add_child(Geo.box(0.006, 0.008, 0.122).mesh_instance(edge, Vector3(0, up - 0.026 + i * 0.0015, z2), Basis(Vector3.RIGHT, 0.028 * i), false))
		root.add_child(Geo.cone(0.018, 0.09, 4).mesh_instance(steel, Vector3(0, 0.098, -0.8), Basis(Vector3.RIGHT, -PI / 2 + 0.2), false))
		var lamp := Node3D.new()
		lamp.name = "lamp"
		lamp.position = Vector3(0, -0.05, -0.07)
		root.add_child(lamp)
		lamp.add_child(Geo.cylinder(0.003, 0.003, 0.06, 5).mesh_instance(cord, Vector3(0, -0.03, 0), Basis(), false))
		lamp.add_child(Geo.sphere(0.052, 16, 12).mesh_instance(paper, Vector3(0, -0.11, 0), Basis.from_scale(Vector3(1, 1.12, 1)), false))
		for y in [-0.055, -0.165]:
			lamp.add_child(Geo.cylinder(0.026, 0.026, 0.012, 14).mesh_instance(cord, Vector3(0, y, 0), Basis(), false))
		for x in [-1, 1]:
			lamp.add_child(Geo.cone(0.018, 0.05, 4).mesh_instance(paper, Vector3(x * 0.03, -0.045, 0), Basis(Vector3.BACK, -x * 0.35), false))
			lamp.add_child(Geo.box(0.02, 0.005, 0.004).mesh_instance(cord, Vector3(x * 0.02, -0.105, 0.052), Basis(Vector3.BACK, x * 0.4), false))
	elif kind == "riotShield":
		# a toy riot shield: a rounded clear-blue panel with a see-through window, a sun-yellow rim and a
		# POLICE-style stripe that just says TOYS, a strap and handle behind it
		var panel := StandardMaterial3D.new()
		panel.albedo_color = Color(0.55, 0.75, 1.0, 0.55)
		panel.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		panel.roughness = 0.15
		panel.metallic_specular = 0.8
		panel.cull_mode = BaseMaterial3D.CULL_DISABLED
		var rim := Mats.plastic("#ffd23f", {"rough": 0.35})
		var dark := Mats.plastic("#1d2433", {"rough": 0.5})
		var stripe := Mats.plastic("#1d4e89", {"rough": 0.4})
		root.add_child(Geo.rounded_box(0.5, 0.76, 0.025, 3, 0.06).mesh_instance(panel, Vector3(0, 0.08, -0.06), Basis(), false))
		for y in [0.46, -0.3]:
			root.add_child(Geo.rounded_box(0.52, 0.035, 0.035, 2, 0.012).mesh_instance(rim, Vector3(0, y, -0.06), Basis(), false))
		for x in [-0.255, 0.255]:
			root.add_child(Geo.rounded_box(0.035, 0.79, 0.035, 2, 0.012).mesh_instance(rim, Vector3(x, 0.08, -0.06), Basis(), false))
		root.add_child(Geo.rounded_box(0.5, 0.09, 0.03, 2, 0.01).mesh_instance(stripe, Vector3(0, -0.1, -0.062), Basis(), false))
		for i in 4:
			root.add_child(Geo.rounded_box(0.06, 0.05, 0.034, 2, 0.008).mesh_instance(rim, Vector3(-0.15 + i * 0.1, -0.1, -0.064), Basis(), false))
		root.add_child(Geo.rounded_box(0.05, 0.16, 0.05, 2, 0.015).mesh_instance(dark, Vector3(0, 0.0, -0.02), Basis(), false))
		root.add_child(Geo.rounded_box(0.3, 0.05, 0.03, 2, 0.01).mesh_instance(dark, Vector3(0, 0.15, -0.03), Basis(), false))
	elif kind == "dualBlades":
		# two short matching blades side by side, steel with toy-blue grips
		var blade2 := Mats.plastic("#dfe7ef", {"rough": 0.2, "clearcoat": 0.8})
		var guard2 := Mats.plastic("#ffd23f", {"rough": 0.3})
		var grip2 := Mats.plastic("#3a86ff", {"rough": 0.5})
		for side in ["L", "R"]:
			var one := _half(root, side)
			one.add_child(Geo.cylinder(0.022, 0.026, 0.13, 10).mesh_instance(grip2, Vector3(0, 0, 0.05), down, false))
			one.add_child(Geo.rounded_box(0.1, 0.03, 0.035, 2, 0.01).mesh_instance(guard2, Vector3(0, 0, -0.03), Basis(), false))
			one.add_child(Geo.rounded_box(0.045, 0.014, 0.42, 2, 0.006).mesh_instance(blade2, Vector3(0, 0, -0.25), Basis(), false))
			one.add_child(Geo.cone(0.0225, 0.08, 4).mesh_instance(blade2, Vector3(0, 0, -0.5), Basis(Vector3.RIGHT, -PI / 2), false))
	elif kind == "knife":
		# a small toy dagger: the third-person toys hold this; the first-person one is Knife (the skin you picked)
		var blade := Mats.plastic("#dfe7ef", {"rough": 0.2, "clearcoat": 0.8})
		var guard := Mats.plastic("#ffd23f", {"rough": 0.3})
		var grip := Mats.plastic("#ff6b9d", {"rough": 0.5})
		root.add_child(Geo.cylinder(0.022, 0.026, 0.13, 10).mesh_instance(grip, Vector3(0, 0, 0.05), down, false))
		root.add_child(Geo.rounded_box(0.12, 0.03, 0.035, 2, 0.01).mesh_instance(guard, Vector3(0, 0, -0.03), Basis(), false))
		root.add_child(Geo.rounded_box(0.045, 0.014, 0.3, 2, 0.006).mesh_instance(blade, Vector3(0, 0, -0.19), Basis(), false))
		root.add_child(Geo.cone(0.0225, 0.08, 4).mesh_instance(blade, Vector3(0, 0, -0.38), Basis(Vector3.RIGHT, -PI / 2), false))
	elif kind == "spear":
		var shaft := Mats.plastic("#b5793c", {"rough": 0.55})
		var tip := Mats.plastic("#dfe7ef", {"rough": 0.25, "clearcoat": 0.6})
		var band := Mats.plastic("#e63946", {"rough": 0.35})
		root.add_child(Geo.cylinder(0.022, 0.022, 1.25, 10).mesh_instance(shaft, Vector3(0, 0, -0.45), down, false))
		root.add_child(Geo.cylinder(0.034, 0.034, 0.08, 12).mesh_instance(band, Vector3(0, 0, -1.02), down, false))
		root.add_child(Geo.cone(0.06, 0.24, 4).mesh_instance(tip, Vector3(0, 0, -1.18), Basis(Vector3.RIGHT, -PI / 2), false))
		root.add_child(Geo.sphere(0.035, 10, 8).mesh_instance(band, Vector3(0, 0, 0.18), Basis(), false))
	else:
		var blade := Mats.plastic("#c9d6e3", {"rough": 0.2, "clearcoat": 0.8})
		var guard := Mats.plastic("#ffd23f", {"rough": 0.3})
		var grip := Mats.plastic("#3a86ff", {"rough": 0.5})
		root.add_child(Geo.cylinder(0.026, 0.03, 0.16, 10).mesh_instance(grip, Vector3(0, 0, 0.05), down, false))
		root.add_child(Geo.sphere(0.04, 10, 8).mesh_instance(guard, Vector3(0, 0, 0.14), Basis(), false))
		root.add_child(Geo.rounded_box(0.2, 0.04, 0.05, 2, 0.015).mesh_instance(guard, Vector3(0, 0, -0.04), Basis(), false))
		root.add_child(Geo.rounded_box(0.07, 0.02, 0.62, 2, 0.008).mesh_instance(blade, Vector3(0, 0, -0.38), Basis(), false))
		root.add_child(Geo.cone(0.035, 0.1, 4).mesh_instance(blade, Vector3(0, 0, -0.74), Basis(Vector3.RIGHT, -PI / 2), false))
	if with_hand:
		_mitten(root)
	return root


## One Twin Tacks blade on its own node, so `animate` can move them apart.
static func _half(root: Node3D, side: String) -> Node3D:
	var n := Node3D.new()
	n.name = side
	n.position.x = -0.07 if side == "L" else 0.07
	root.add_child(n)
	return n


## A toy mitten wrapped round the grip (one on each blade for the pair).
static func _mitten(root: Node3D) -> void:
	var glove := Mats.plastic("#f4c7a1", {"rough": 0.6})
	var on := [root.get_node("L"), root.get_node("R")] if root.has_node("L") else [root]
	for n in on:
		var mitt := Geo.rounded_box(0.09, 0.1, 0.11, 2, 0.04).mesh_instance(glove, Vector3(0, -0.01, 0.06), Basis(), false)
		mitt.name = "mitt"
		n.add_child(mitt)


## Skin models by name: <id>, or <id>_L / <id>_R for a pair, plus <id>_spin (turns by itself) or <id>_sway (hangs).
static func _build_skin(root: Node3D, kind: String, skin: String) -> void:
	var sheet: Node = preload("res://assets/melee/skins.glb").instantiate()
	for part in sheet.get_children():
		if not part is MeshInstance3D or str(part.name).get_slice("_", 0) != skin:
			continue
		var tag := str(part.name).trim_prefix(skin).trim_prefix("_")
		var mi := MeshInstance3D.new()
		mi.mesh = part.mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if kind == "dualBlades":
			_half(root, tag).add_child(mi)
			continue
		mi.name = tag if tag != "" else "body"
		if tag == "sway":
			mi.position = Vector3(0, -0.058, -0.955)
		elif tag == "spin":
			mi.position = Vector3(0, 0, -0.53)
		root.add_child(mi)
	sheet.free()


## Everything that moves by itself on top of the swing: the pair's blades, twirls and flips, and a skin's own parts.
## k = swing progress (0 = at rest), variant = which hit of the combo, clock = seconds, still = reduced motion.
static func animate(root: Node3D, kind: String, k: float, variant: int, skin: String, clock: float, still := false) -> void:
	var hit := _bump(k, 0.18, 0.45, 0.85)
	var extra := Basis()
	var turns := 2.0 if skin != "" else 1.0
	match kind:
		"dualBlades":
			var l: Node3D = root.get_node("L")
			var r: Node3D = root.get_node("R")
			var yaw := 0.0
			var roll := 0.0
			var reach := Vector2.ZERO
			match variant:
				0:  # scissors: open wide, snap across each other
					yaw = _bump(k, 0.0, 0.2, 0.42) * 0.75 - _bump(k, 0.24, 0.45, 0.9) * 0.55
				1:
					reach = Vector2(_bump(k, 0.12, 0.34, 0.52), _bump(k, 0.4, 0.62, 0.9)) * 0.26
				2:
					roll = TAU * turns * U.smoothstep(0.12, 0.72, k)
			if still:
				roll = 0.0
			var lag: float = PI * 0.5 * sin(roll / (2.0 * turns))  # the right blade runs ahead, and both finish together
			l.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -roll), Vector3(-0.07, 0, -reach.x))
			r.transform = Transform3D(Basis(Vector3.UP, -yaw) * Basis(Vector3.RIGHT, -roll - lag), Vector3(0.07, 0, -reach.y))
			_steady(l, Basis(Vector3.RIGHT, -roll))
			_steady(r, Basis(Vector3.RIGHT, -roll - lag))
		"spear":
			if variant == 2 and not still:
				extra = Basis(Vector3.BACK, 0.35 * hit) * Basis(Vector3.RIGHT, -TAU * turns * U.smoothstep(0.02, 0.36, k))
		"sword":
			if variant == 2 and skin != "" and not still:
				extra = Basis(Vector3.RIGHT, -TAU * U.smoothstep(0.04, 0.5, k))
		"pickaxe":
			if variant == 2 and skin != "" and not still:
				extra = Basis(Vector3.RIGHT, TAU * U.smoothstep(0.04, 0.55, k))
		"riotShield":
			if variant == 2 and skin != "" and not still:
				extra = Basis(Vector3.BACK, TAU * U.smoothstep(0.1, 0.66, k))
	if kind == "riotShield" and extra != Basis():
		# spin round the middle of the glass, not the handle
		var mid := Vector3(0, 0.08, 0)
		root.set_meta("extra", Transform3D(Basis(), mid) * Transform3D(extra) * Transform3D(Basis(), -mid))
	else:
		root.set_meta("extra", Transform3D(extra))
	if kind != "riotShield" and kind != "dualBlades":
		_steady(root, extra)
	if root.has_node("spin"):
		var s: Node3D = root.get_node("spin")
		s.rotation.z = 0.0 if still else clock * 1.4 + hit * 3.0
		s.scale = Vector3.ONE * (1.0 if still else 1.0 + 0.7 * hit)
	if root.has_node("lamp"):
		(root.get_node("lamp") as Node3D).rotation = Vector3.ZERO if still else Vector3(sin(clock * 2.6) * 0.14 + hit * 1.0, 0, sin(clock * 1.9) * 0.12 + hit * 0.7)
	if root.has_node("sway"):
		(root.get_node("sway") as Node3D).rotation = Vector3.ZERO if still else Vector3(sin(clock * 2.3) * 0.12 + hit * 1.1, 0, sin(clock * 1.7) * 0.1 + hit * 0.5)


## Turn the mitten back by `turn`, so a twirling weapon spins in a hand that stays put.
static func _steady(holder: Node3D, turn: Basis) -> void:
	if holder.has_node("mitt"):
		(holder.get_node("mitt") as Node3D).transform = Transform3D(turn.inverse()) * Transform3D(Basis(), Vector3(0, -0.01, 0.06))


## 0 -> 1 -> 0 through a, b, c.
static func _bump(k: float, a: float, b: float, c: float) -> float:
	return U.smoothstep(a, b, k) * (1.0 - U.smoothstep(b, c, k))


## How many different hits the combo has.
static func combo_len(kind: String) -> int:
	return 1 + (COMBO.get(kind, []) as Array).size()


static func _keys(first: Dictionary, more: Dictionary, kind: String, variant: int) -> Array:
	var rest: Array = more.get(kind, [])
	return first[kind] if variant <= 0 or variant > rest.size() else rest[variant - 1]


## Ease between keyframes (smooth in and out of each key).
static func _between(keys: Array, k: float) -> Array:
	k = clampf(k, 0, 1)
	for i in range(1, keys.size()):
		if k <= keys[i][0]:
			var a: Array = keys[i - 1]
			var b: Array = keys[i]
			var t := U.smoothstep(0, 1, (k - a[0]) / maxf(0.0001, b[0] - a[0]))
			return [a, b, t]
	var last: Array = keys[keys.size() - 1]
	return [last, last, 0.0]


## First-person pose at swing progress k (0..1); k = 0 (or 1) is the ready pose.
static func pose(kind: String, k: float, variant := 0) -> Transform3D:
	var e := _between(_keys(VIEW_KEYS, COMBO, kind, variant), k)
	var qa := Quaternion(U.euler(e[0][1].x, e[0][1].y, e[0][1].z))
	var qb := Quaternion(U.euler(e[1][1].x, e[1][1].y, e[1][1].z))
	return Transform3D(Basis(qa.slerp(qb, e[2])), (e[0][2] as Vector3).lerp(e[1][2], e[2]))


## First-person block pose.
static func block_pose() -> Transform3D:
	return Transform3D(Basis(U.euler(BLOCK_VIEW[0].x, BLOCK_VIEW[0].y, BLOCK_VIEW[0].z)), BLOCK_VIEW[1])


## Third person: [right-arm direction (torso space), forearm bend] at swing progress k.
static func arm_dir(kind: String, k: float, variant := 0) -> Array:
	var e := _between(_keys(ARM_KEYS, ARM_COMBO, kind, variant), k)
	return [(e[0][1] as Vector3).lerp(e[1][1], e[2]).normalized(), lerpf(e[0][2], e[1][2], e[2])]
