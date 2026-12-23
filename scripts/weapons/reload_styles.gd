class_name ReloadStyles
extends RefCounted
## Reload flourishes. Looks only: reload times, beats and sounds stay in WeaponState. A skin id overrides its gun's style.
##
## pose: [[reload fraction, rotation, offset]...] eased between keys, added to the reload pose; starts and ends at zero
## spin: [[from, to, axis, turns]...] the gun turns round the trigger finger while the hands stay put
## mag:  {turn: axis * whole turns, arc: how far it swings out on the way in} for the fresh magazine
## toss: how the old magazine leaves (view space, metres a second); without it the magazine just drops
## Tube-fed guns only know their phase, so their keys run 0..1 through `open` and `close` instead.

const STYLES := {
	# ---- magazine guns
	"plasti9": {"toss": Vector3(-1.5, 0.3, 0.1), "pose": [[0, Vector3.ZERO, Vector3.ZERO], [0.13, Vector3(0.1, 0, -0.75), Vector3(0, 0.02, 0)], [0.32, Vector3(0.15, 0, 0.2), Vector3.ZERO], [1, Vector3.ZERO, Vector3.ZERO]]},
	"slipstream": {"mag": {"turn": Vector3(1, 0, 0), "arc": Vector3(-0.05, 0.03, 0.05)}, "pose": [[0, Vector3.ZERO, Vector3.ZERO], [0.3, Vector3(0.3, 0.15, 0), Vector3(0, 0.03, 0.03)], [0.56, Vector3(-0.12, 0, 0), Vector3(0, -0.01, -0.03)], [1, Vector3.ZERO, Vector3.ZERO]]},
	"tumbleweed": {"spin": [[0.86, 1.0, Vector3.RIGHT, -1]], "pose": [[0, Vector3.ZERO, Vector3.ZERO], [0.3, Vector3(0.35, 0, 0.25), Vector3(0, 0.03, 0)], [1, Vector3.ZERO, Vector3.ZERO]]},
	"rapidRascal": {"toss": Vector3(-0.9, 1.0, 0.0), "pose": [[0, Vector3.ZERO, Vector3.ZERO], [0.12, Vector3(0.25, 0, 0), Vector3(0, 0.02, 0.02)], [0.2, Vector3(-0.2, 0, 0.5), Vector3.ZERO], [0.52, Vector3(0.1, 0, 0.15), Vector3.ZERO], [0.6, Vector3(0.28, 0, 0), Vector3(0, 0.02, 0)], [1, Vector3.ZERO, Vector3.ZERO]]},
	"atm": {"mag": {"turn": Vector3(0, 1, 0), "arc": Vector3(-0.09, 0.02, 0.02)}, "pose": [[0, Vector3.ZERO, Vector3.ZERO], [0.22, Vector3(0, 0.25, -0.35), Vector3(0.01, 0.02, 0)], [0.8, Vector3(0.12, 0.1, -0.1), Vector3.ZERO], [1, Vector3.ZERO, Vector3.ZERO]]},
	"pike": {"pose": [[0, Vector3.ZERO, Vector3.ZERO], [0.2, Vector3(0.55, 0.1, 0.35), Vector3(0.01, 0.05, 0.05)], [0.52, Vector3(0.5, 0.1, 0.3), Vector3(0.01, 0.05, 0.05)], [0.6, Vector3(0.05, 0, 0), Vector3(0, -0.02, 0)], [1, Vector3.ZERO, Vector3.ZERO]]},
	"brickbreaker": {"toss": Vector3(-0.3, -1.6, -0.6), "pose": [[0, Vector3.ZERO, Vector3.ZERO], [0.13, Vector3(-0.4, 0, 0), Vector3(0, 0.05, 0)], [0.2, Vector3(0.2, 0, 0), Vector3(0, -0.03, 0)], [0.5, Vector3(0.2, 0, -0.1), Vector3(0, 0.03, 0)], [0.55, Vector3(-0.15, 0, 0), Vector3(0, -0.035, 0)], [0.65, Vector3(0.05, 0, 0), Vector3.ZERO], [1, Vector3.ZERO, Vector3.ZERO]]},
	"popcornPopper": {"mag": {"turn": Vector3(0, 0, 1), "arc": Vector3(-0.04, 0.09, 0.0)}, "pose": [[0, Vector3.ZERO, Vector3.ZERO], [0.3, Vector3(0.1, 0, 0.3), Vector3.ZERO], [0.55, Vector3(-0.1, 0, 0.1), Vector3(0, -0.02, 0)], [0.62, Vector3(0.12, 0, 0), Vector3(0, 0.02, 0)], [1, Vector3.ZERO, Vector3.ZERO]]},
	"jackBlaster": {"pose": [[0, Vector3.ZERO, Vector3.ZERO], [0.15, Vector3(0.1, 0, -0.25), Vector3(0.01, 0.02, 0)], [0.48, Vector3(0.1, 0, -0.3), Vector3(0.01, 0.02, 0)], [0.6, Vector3(0, 0, 0.5), Vector3.ZERO], [1, Vector3.ZERO, Vector3.ZERO]]},
	"walloper": {"toss": Vector3(-0.2, -1.2, 0.7), "pose": [[0, Vector3.ZERO, Vector3.ZERO], [0.2, Vector3(0.7, 0, 0.2), Vector3(0.02, 0.05, 0.08)], [0.48, Vector3(0.6, 0, 0.15), Vector3(0.02, 0.04, 0.07)], [0.58, Vector3(-0.1, 0, 0), Vector3(0, -0.03, -0.02)], [1, Vector3.ZERO, Vector3.ZERO]]},
	"foamFury": {"toss": Vector3(-1.2, -0.2, 0.3), "pose": [[0, Vector3.ZERO, Vector3.ZERO], [0.12, Vector3(0, 0.2, -0.5), Vector3.ZERO], [0.48, Vector3(0.25, 0.1, 0.1), Vector3(0, 0.02, 0.02)], [0.56, Vector3(-0.05, 0, 0), Vector3(0, -0.02, 0)], [1, Vector3.ZERO, Vector3.ZERO]]},
	# ---- tube-fed guns: a finish once the last shell is in
	"sizzler": {"close": {"spin": [[0.1, 0.85, Vector3.RIGHT, -1]]}},
	"repeater": {"close": {"spin": [[0.05, 0.6, Vector3.RIGHT, 1]]}},
	"slugger": {"open": {"pose": [[0, Vector3.ZERO, Vector3.ZERO], [0.5, Vector3(0.5, 0, 0.6), Vector3(0, 0.05, 0.04)], [1, Vector3.ZERO, Vector3.ZERO]]}, "close": {"pose": [[0, Vector3.ZERO, Vector3.ZERO], [0.35, Vector3(0.45, 0, 0), Vector3(0, 0.06, 0.04)], [0.6, Vector3(-0.18, 0, 0), Vector3(0, -0.03, -0.03)], [1, Vector3.ZERO, Vector3.ZERO]]}},
}

## Bigger versions that come with a skin (Finishes.LIST id = gun id for blasters).
const SKINS := {
	"plasti9": {"toss": Vector3(-1.7, 0.6, 0.0), "spin": [[0.16, 0.3, Vector3.RIGHT, -1], [0.86, 1.0, Vector3.RIGHT, -2]], "pose": [[0, Vector3.ZERO, Vector3.ZERO], [0.13, Vector3(0.1, 0, -0.75), Vector3(0, 0.02, 0)], [0.32, Vector3.ZERO, Vector3.ZERO], [1, Vector3.ZERO, Vector3.ZERO]]},
	"atm": {"mag": {"turn": Vector3(3, 0, 0), "arc": Vector3(-0.08, 0.17, -0.04)}, "pose": [[0, Vector3.ZERO, Vector3.ZERO], [0.25, Vector3(0, 0.3, -0.4), Vector3(0.02, 0.0, 0)], [0.52, Vector3(-0.15, 0.1, -0.1), Vector3(0, -0.03, 0)], [0.62, Vector3(0.1, 0, 0), Vector3.ZERO], [1, Vector3.ZERO, Vector3.ZERO]]},
	"slipstream": {"mag": {"turn": Vector3(2, 0, 0), "arc": Vector3(-0.1, 0.08, 0.05)}, "spin": [[0.87, 1.0, Vector3.BACK, 1]], "pose": [[0, Vector3.ZERO, Vector3.ZERO], [0.3, Vector3(0.3, 0.15, 0), Vector3(0, 0.03, 0.03)], [0.56, Vector3(-0.12, 0, 0), Vector3(0, -0.01, -0.03)], [1, Vector3.ZERO, Vector3.ZERO]]},
	"tumbleweed": {"spin": [[0.15, 0.28, Vector3.RIGHT, 1], [0.84, 1.0, Vector3.RIGHT, -2]], "mag": {"turn": Vector3(0, 0, 1), "arc": Vector3(-0.07, 0.03, 0)}},
	"foamFury": {"toss": Vector3(-1.2, 0.8, 0.0), "pose": [[0, Vector3.ZERO, Vector3.ZERO], [0.14, Vector3(0.1, 0, -0.6), Vector3(0.03, 0.04, 0)], [0.32, Vector3(0.1, 0, 0.55), Vector3(-0.03, -0.01, 0)], [0.5, Vector3(0.1, 0, -0.35), Vector3(0.02, 0.03, 0)], [0.7, Vector3(0, 0, 0.2), Vector3(-0.01, 0, 0)], [1, Vector3.ZERO, Vector3.ZERO]]},
	"jackBlaster": {"mag": {"turn": Vector3(0, 0, -2), "arc": Vector3(-0.06, 0.12, 0)}, "pose": [[0, Vector3.ZERO, Vector3.ZERO], [0.15, Vector3(0.3, 0, -0.3), Vector3(0.02, 0.03, 0)], [0.48, Vector3(0, 0, -0.25), Vector3(0.02, 0.0, 0)], [0.84, Vector3(0.0, 0, 0.1), Vector3.ZERO], [0.92, Vector3(-0.45, 0, 0), Vector3(0, -0.02, 0)], [1, Vector3.ZERO, Vector3.ZERO]]},
	"walloper": {"toss": Vector3(-0.2, -1.2, 0.7), "pose": [[0, Vector3.ZERO, Vector3.ZERO], [0.18, Vector3(0.6, 0, 0.2), Vector3(0.02, 0.05, 0.08)], [0.5, Vector3(0.2, 0, 0.1), Vector3(0, 0.02, 0.03)], [0.55, Vector3(-0.15, 0, 0), Vector3(0, -0.05, 0)], [0.62, Vector3(0.15, 0, 0), Vector3(0, 0.02, 0)], [0.69, Vector3(-0.1, 0, 0), Vector3(0, -0.035, 0)], [0.76, Vector3(0.1, 0, 0), Vector3(0, 0.01, 0)], [0.83, Vector3(-0.06, 0, 0), Vector3(0, -0.02, 0)], [1, Vector3.ZERO, Vector3.ZERO]]},
	"popcornPopper": {"mag": {"turn": Vector3(1, 0, 2), "arc": Vector3(-0.05, 0.2, 0.0)}, "pose": [[0, Vector3.ZERO, Vector3.ZERO], [0.3, Vector3(0.15, 0, 0.35), Vector3(0, -0.02, 0)], [0.54, Vector3(-0.1, 0, 0.1), Vector3(0, -0.04, 0)], [0.62, Vector3(0.12, 0, 0), Vector3(0, 0.02, 0)], [1, Vector3.ZERO, Vector3.ZERO]]},
	"sizzler": {"close": {"spin": [[0.0, 0.95, Vector3.RIGHT, -2]]}},
	"repeater": {"close": {"spin": [[0.0, 0.7, Vector3.RIGHT, 2]]}},
}


static func of(gun: String, finish: String) -> Dictionary:
	return SKINS[finish] if SKINS.has(finish) else STYLES.get(gun, {})


## [rotation, offset] at fraction t.
static func pose(style: Dictionary, t: float) -> Array:
	var keys: Array = style.get("pose", [])
	for i in range(1, keys.size()):
		if t <= float(keys[i][0]):
			var a: Array = keys[i - 1]
			var b: Array = keys[i]
			var k := U.smoothstep(float(a[0]), float(b[0]), t)
			return [(a[1] as Vector3).lerp(b[1], k), (a[2] as Vector3).lerp(b[2], k)]
	return [Vector3.ZERO, Vector3.ZERO]


static func spin(style: Dictionary, t: float) -> Basis:
	for s in style.get("spin", []):
		if t > float(s[0]) and t < float(s[1]):
			return Basis(s[2], TAU * float(s[3]) * U.smoothstep(float(s[0]), float(s[1]), t))
	return Basis()
