class_name Cfg
## ALL weapon, movement, combat and ability numbers (port of src/weapons/weaponConfig.ts).
## Angles in degrees, distances in meters, times in seconds.

const WEAPONS := {
	"plasti9": {
		"id": "plasti9", "name": "PLASTI-9", "category": "Semi-auto toy pistol", "slotHint": 2,
		"blurb": "Snappy teal sidearm that hits like a rifle: 56 a shot, 112 to the head, as fast as you can click (up to 360 RPM). Two body shots pop a Light.",
		"damage": 56, "headMult": 2.0, "pellets": 1, "magSize": 15, "reserve": 75, "rpm": 360, "auto": false,
		"reloadTime": 1.4, "effectiveRange": 30, "falloffEnd": 60, "minDamageMult": 0.75,
		"adsZoom": 1.2, "adsTime": 0.14, "adsMoveMult": 0.8,
		"projectile": {"kind": "hitscan", "tracer": "pellet"},
		"spread": {"hip": 1.1, "ads": 0.2, "move": 0.9, "air": 2.5, "bloomPerShot": 0.35, "bloomMax": 2.4, "bloomDecay": 6},
		"recoil": {"kind": "random", "pitch": 0.7, "pitchGrowth": 0, "pitchMax": 0.7, "yaw": 0.25, "yawGrowth": 0, "yawBias": 0.08},
		"recoveryRate": 10, "recoveryDelay": 0.09, "adsRecoilMult": 0.8,
		"kick": {"back": 0.06, "up": 0.05, "roll": 0.03, "shake": 0.05},
		"colors": {"main": "#1fb5ad", "accent": "#ff8c1a", "glow": "#7dfff3", "tracer": "#ffb347"},
		"casing": "pistol", "botRange": [3, 22],
	},
	"foamFury": {
		"id": "foamFury", "name": "FOAM FURY", "category": "Automatic foam dart rifle", "slotHint": 1,
		"blurb": "Reliable 600 RPM dart rifle. Learn the up-right-left climb and it lasers.",
		"damage": 16, "headMult": 1.5, "pellets": 1, "magSize": 36, "reserve": 144, "rpm": 600, "auto": true,
		"reloadTime": 2.0, "effectiveRange": 35, "falloffEnd": 70, "minDamageMult": 0.65,
		"adsZoom": 1.3, "adsTime": 0.2, "adsMoveMult": 0.7,
		"projectile": {"kind": "projectile", "visual": "dart", "speed": 130, "gravity": 0.8, "radius": 0.06, "life": 1.2},
		"spread": {"hip": 2.1, "ads": 0.45, "move": 1.2, "air": 3, "bloomPerShot": 0.12, "bloomMax": 2.0, "bloomDecay": 5},
		"recoil": {"kind": "pattern",
			"pitch": [0.4, 0.4, 0.4, 0.4, 0.4, 0.16, 0.16, 0.16, 0.16, 0.16, 0.16, 0.16, 0.12, 0.12, 0.12, 0.12, 0.12, 0.12, 0.12, 0.12],
			"yaw": [0, 0, 0, 0, 0, 0.22, 0.22, 0.22, 0.22, 0.22, 0.22, 0.22, -0.26, -0.26, -0.26, -0.26, -0.26, -0.26, -0.26, -0.26],
			"loopFrom": 5, "jitter": 0.05},
		"recoveryRate": 8, "recoveryDelay": 0.12, "adsRecoilMult": 0.75,
		"kick": {"back": 0.035, "up": 0.025, "roll": 0.02, "shake": 0.04},
		"colors": {"main": "#ff7a1a", "accent": "#2f6fe0", "glow": "#ffd08a", "tracer": "#ff9a3c"},
		"casing": "rifle", "botRange": [6, 32],
	},
	"brickbreaker": {
		"id": "brickbreaker", "name": "BRICKBREAKER", "category": "Heavy toy assault rifle", "slotHint": 1,
		"blurb": "Hard-hitting brick rifle. Strong first-six climb, then a right-left-right sway.",
		"damage": 22, "headMult": 1.5, "pellets": 1, "magSize": 24, "reserve": 120, "rpm": 540, "auto": true,
		"reloadTime": 2.4, "effectiveRange": 45, "falloffEnd": 90, "minDamageMult": 0.7,
		"adsZoom": 1.45, "adsTime": 0.24, "adsMoveMult": 0.65,
		"projectile": {"kind": "hitscan", "tracer": "heavy"},
		"spread": {"hip": 2.6, "ads": 0.35, "move": 1.4, "air": 3.5, "bloomPerShot": 0.14, "bloomMax": 2.2, "bloomDecay": 5},
		"recoil": {"kind": "pattern",
			"pitch": [1.15, 1.1, 1.05, 1.0, 0.95, 0.9, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7, 0.7],
			"yaw": [0.12, 0.13, 0.15, 0.1, -0.12, -0.2, -0.25, -0.25, -0.15, 0.15, 0.25, 0.25, 0.15, -0.15, -0.25, -0.25, -0.15, 0.15],
			"loopFrom": 6, "jitter": 0.04},
		"recoveryRate": 7, "recoveryDelay": 0.13, "adsRecoilMult": 0.6,
		"kick": {"back": 0.06, "up": 0.04, "roll": 0.025, "shake": 0.08},
		"colors": {"main": "#1d1d1f", "accent": "#ffcc00", "glow": "#ff3b30", "tracer": "#ffd54a"},
		"casing": "rifle", "botRange": [10, 42],
	},
	"bubbleBlaster": {
		"id": "bubbleBlaster", "name": "BUBBLE BLASTER", "category": "Close-range toy shotgun", "slotHint": 1,
		"blurb": "Nine bubbles per pump, 28 each (252). Pops any toy inside 7 m in one shot, even a Heavy with a full shield. Weak past 20 m.",
		"damage": 28, "headMult": 1.2, "pellets": 9, "magSize": 6, "reserve": 36, "rpm": 85, "auto": false,
		"reloadTime": 3.3, "reloadPerShell": 0.55, "effectiveRange": 7, "falloffEnd": 20, "minDamageMult": 0.2,
		"adsZoom": 1.1, "adsTime": 0.18, "adsMoveMult": 0.8,
		"projectile": {"kind": "projectile", "visual": "bubble", "speed": 62, "gravity": -0.8, "radius": 0.16, "life": 0.55, "drag": 0.6},
		"spread": {"hip": 5.2, "ads": 3.8, "move": 0.6, "air": 1.5, "bloomPerShot": 0, "bloomMax": 0, "bloomDecay": 5},
		"recoil": {"kind": "random", "pitch": 2.8, "pitchGrowth": 0, "pitchMax": 2.8, "yaw": 0.45, "yawGrowth": 0, "yawBias": 0},
		"recoveryRate": 9.5, "recoveryDelay": 0.05, "adsRecoilMult": 0.85,
		"kick": {"back": 0.16, "up": 0.12, "roll": 0.06, "shake": 0.18},
		"colors": {"main": "#9b5de5", "accent": "#f15bb5", "glow": "#c77dff", "tracer": "#e0aaff"},
		"casing": "shell", "botRange": [0, 10],
	},
	"thunderspring": {
		"id": "thunderspring", "name": "THUNDERSPRING", "category": "Quick-scope spring sniper", "slotHint": 1,
		"blurb": "Cobalt spring sniper. Scopes in fast. 170 to the body pops a Light or a Medium in one shot, and a headshot (340) pops any toy, shield and all. A very slight bullet drop at long range.",
		"damage": 170, "headMult": 2.0, "pellets": 1, "magSize": 5, "reserve": 30, "rpm": 75, "auto": false,
		"reloadTime": 2.3, "effectiveRange": 70, "falloffEnd": 120, "minDamageMult": 1.0,
		"adsZoom": 2.5, "adsTime": 0.14, "adsMoveMult": 0.8,
		"projectile": {"kind": "projectile", "visual": "slug", "speed": 280, "gravity": 6, "radius": 0.05, "life": 1.2},
		"spread": {"hip": 3.0, "ads": 0, "move": 1.4, "air": 3.5, "bloomPerShot": 0, "bloomMax": 0, "bloomDecay": 5},
		"recoil": {"kind": "random", "pitch": 2.2, "pitchGrowth": 0, "pitchMax": 2.2, "yaw": 0.3, "yawGrowth": 0, "yawBias": 0},
		"recoveryRate": 6.5, "recoveryDelay": 0.02, "adsRecoilMult": 1,
		"kick": {"back": 0.12, "up": 0.07, "roll": 0.03, "shake": 0.14},
		"colors": {"main": "#1f4fd1", "accent": "#f2c94c", "glow": "#8fb8ff", "tracer": "#bfe3ff"},
		"botRange": [12, 60],
	},
	"rapidRascal": {
		"id": "rapidRascal", "name": "RAPID RASCAL", "category": "Compact toy SMG", "slotHint": 1,
		"blurb": "A 1050 RPM drum of chaos: 19 a dart, 34 to the head, the fastest killer up close. Tight hip-fire, climbs and jitters the longer you hold.",
		"damage": 19, "headMult": 1.8, "pellets": 1, "magSize": 50, "reserve": 200, "rpm": 1050, "auto": true,
		"reloadTime": 2.3, "effectiveRange": 22, "falloffEnd": 45, "minDamageMult": 0.65,
		"adsZoom": 1.2, "adsTime": 0.15, "adsMoveMult": 0.85,
		"projectile": {"kind": "hitscan", "tracer": "buzz"},
		"spread": {"hip": 1.5, "ads": 1.1, "move": 0.5, "air": 2, "bloomPerShot": 0.07, "bloomMax": 2.6, "bloomDecay": 4.5},
		"recoil": {"kind": "random", "pitch": 0.12, "pitchGrowth": 0.014, "pitchMax": 0.42, "yaw": 0.05, "yawGrowth": 0.012, "yawBias": 0},
		"recoveryRate": 9, "recoveryDelay": 0.1, "adsRecoilMult": 0.85,
		"kick": {"back": 0.025, "up": 0.012, "roll": 0.03, "shake": 0.03},
		"colors": {"main": "#39ff88", "accent": "#ff4fd8", "glow": "#9dffcb", "tracer": "#ff8ae6"},
		"casing": "pistol", "botRange": [0, 16],
	},
	"crayonCannon": {
		"id": "crayonCannon", "name": "CRAYON CANNON", "category": "Explosive projectile launcher", "slotHint": 1,
		"blurb": "Fires giant crayons fast and far on a shallow arc. 65 direct, up to 35 splash in 3.5 m. Paints the room.",
		"damage": 65, "headMult": 1.0, "pellets": 1, "magSize": 4, "reserve": 20, "rpm": 75, "auto": false,
		"reloadTime": 3.0, "effectiveRange": 999, "falloffEnd": 999, "minDamageMult": 1,
		"adsZoom": 1.15, "adsTime": 0.22, "adsMoveMult": 0.7,
		"projectile": {"kind": "projectile", "visual": "crayon", "speed": 70, "gravity": 5, "radius": 0.22, "life": 8},
		"explosion": {"radius": 3.5, "maxDamage": 35, "selfDamageMult": 0.5},
		"spread": {"hip": 0.8, "ads": 0.25, "move": 0.6, "air": 1.5, "bloomPerShot": 0, "bloomMax": 0, "bloomDecay": 5},
		"recoil": {"kind": "random", "pitch": 3.8, "pitchGrowth": 0, "pitchMax": 3.8, "yaw": 0.6, "yawGrowth": 0, "yawBias": 0},
		"recoveryRate": 4.2, "recoveryDelay": 0.08, "adsRecoilMult": 0.9,
		"kick": {"back": 0.3, "up": 0.14, "roll": 0.08, "shake": 0.25},
		"colors": {"main": "#e63946", "accent": "#ffd23f", "glow": "#ffef9f", "tracer": "#ffd23f"},
		"botRange": [8, 55],
	},
	"starlightZapper": {
		"id": "starlightZapper", "name": "STARLIGHT ZAPPER", "category": "Energy toy blaster", "slotHint": 1,
		"blurb": "40-unit battery, no reloads. Recharges 1.8 s after you stop. Bloom builds as you hold.",
		"damage": 19, "headMult": 1.4, "pellets": 1, "magSize": 40, "reserve": 0, "rpm": 600, "auto": true,
		"reloadTime": 0, "effectiveRange": 40, "falloffEnd": 80, "minDamageMult": 0.65,
		"adsZoom": 1.35, "adsTime": 0.18, "adsMoveMult": 0.75,
		"projectile": {"kind": "projectile", "visual": "bolt", "speed": 135, "gravity": 0, "radius": 0.07, "life": 0.8},
		"energy": {"capacity": 40, "perShot": 1, "rechargeDelay": 1.8, "rechargeRate": 12, "lockoutUntil": 8},
		"spread": {"hip": 1.3, "ads": 0.35, "move": 0.8, "air": 2.5, "bloomPerShot": 0.09, "bloomMax": 3.2, "bloomDecay": 3},
		"recoil": {"kind": "random", "pitch": 0.3, "pitchGrowth": 0, "pitchMax": 0.3, "yaw": 0.05, "yawGrowth": 0, "yawBias": 0},
		"recoveryRate": 10, "recoveryDelay": 0.08, "adsRecoilMult": 0.8,
		"kick": {"back": 0.02, "up": 0.01, "roll": 0.01, "shake": 0.02},
		"colors": {"main": "#f2f7ff", "accent": "#21e6ff", "glow": "#5ff4ff", "tracer": "#7ff9ff"},
		"botRange": [6, 38],
	},
	"jackBlaster": {
		"id": "jackBlaster", "name": "JACK-IN-THE-BLASTER", "category": "Marksman toy shotgun", "slotHint": 1,
		"blurb": "A crank-powered jack-in-the-box that fires a tight 6-pellet choke. Reaches way further than a normal shotgun.",
		"damage": 15, "headMult": 1.3, "pellets": 6, "magSize": 6, "reserve": 30, "rpm": 105, "auto": false,
		"reloadTime": 2.4, "effectiveRange": 26, "falloffEnd": 55, "minDamageMult": 0.45,
		"adsZoom": 1.5, "adsTime": 0.22, "adsMoveMult": 0.7,
		"projectile": {"kind": "hitscan", "tracer": "pellet"},
		"spread": {"hip": 2.4, "ads": 1.05, "move": 0.8, "air": 2, "bloomPerShot": 0, "bloomMax": 0, "bloomDecay": 5},
		"recoil": {"kind": "random", "pitch": 2.2, "pitchGrowth": 0, "pitchMax": 2.2, "yaw": 0.35, "yawGrowth": 0, "yawBias": 0},
		"recoveryRate": 8, "recoveryDelay": 0.05, "adsRecoilMult": 0.8,
		"kick": {"back": 0.14, "up": 0.1, "roll": 0.05, "shake": 0.15},
		"colors": {"main": "#e63946", "accent": "#ffd23f", "glow": "#ffe8a3", "tracer": "#ffd23f"},
		"casing": "shell", "botRange": [4, 26],
	},
	"plungerBow": {
		"id": "plungerBow", "name": "PLUNGER LONGBOW", "category": "Charge bow", "slotHint": 1,
		"blurb": "Hold to draw, release to fire a suction-cup arrow. A tap barely tickles; a full 0.8-second draw does 170 (a Light or a Medium in one arrow), and 272 to the head pops anyone. No spread: the arrow goes exactly where you aim.",
		"damage": 170, "headMult": 1.6, "pellets": 1, "magSize": 12, "reserve": 24, "rpm": 75, "auto": false,
		"reloadTime": 2.2, "effectiveRange": 999, "falloffEnd": 999, "minDamageMult": 1,
		"adsZoom": 1.6, "adsTime": 0.25, "adsMoveMult": 0.7,
		"projectile": {"kind": "projectile", "visual": "arrow", "speed": 260, "gravity": 2.5, "radius": 0.08, "life": 6},
		"charge": {"time": 0.8, "curve": 1.8, "minSpeed": 90, "maxSpeed": 260, "moveMult": 0.72},
		"spread": {"hip": 0, "ads": 0, "move": 0, "air": 0, "bloomPerShot": 0, "bloomMax": 0, "bloomDecay": 5},
		"recoil": {"kind": "random", "pitch": 0.8, "pitchGrowth": 0, "pitchMax": 0.8, "yaw": 0.2, "yawGrowth": 0, "yawBias": 0},
		"recoveryRate": 8, "recoveryDelay": 0.05, "adsRecoilMult": 0.8,
		"kick": {"back": 0.06, "up": 0.02, "roll": 0.02, "shake": 0.06},
		"colors": {"main": "#8d5a2b", "accent": "#ff4d6d", "glow": "#ffd6e0", "tracer": "#ffd6e0"},
		"botRange": [12, 75],
	},
	"popcornPopper": {
		"id": "popcornPopper", "name": "POPCORN POPPER", "category": "3-round burst carbine", "slotHint": 1,
		"blurb": "Pop-pop-pop. Three kernels per trigger pull, 0.07 s apart. All three to the head is 96.",
		"damage": 21, "headMult": 1.5, "pellets": 1, "magSize": 30, "reserve": 120, "rpm": 190, "auto": true,
		"burst": {"count": 3, "gap": 0.07},
		"reloadTime": 2.1, "effectiveRange": 42, "falloffEnd": 85, "minDamageMult": 0.7,
		"adsZoom": 1.4, "adsTime": 0.2, "adsMoveMult": 0.7,
		"projectile": {"kind": "hitscan", "tracer": "pellet"},
		"spread": {"hip": 1.9, "ads": 0.25, "move": 1.1, "air": 3, "bloomPerShot": 0.1, "bloomMax": 1.2, "bloomDecay": 6},
		"recoil": {"kind": "pattern", "pitch": [0.55, 0.5, 0.6], "yaw": [0.05, -0.12, 0.1], "loopFrom": 0, "jitter": 0.05},
		"recoveryRate": 9, "recoveryDelay": 0.1, "adsRecoilMult": 0.7,
		"kick": {"back": 0.04, "up": 0.03, "roll": 0.02, "shake": 0.05},
		"colors": {"main": "#ffd23f", "accent": "#e63946", "glow": "#fff3b0", "tracer": "#fff3b0"},
		"casing": "rifle", "botRange": [8, 40],
	},
	"walloper": {
		"id": "walloper", "name": "WALLOPER", "category": "Heavy marksman pistol", "slotHint": 2,
		"blurb": "A hand cannon that hits like a truck. 90 body, 180 to the head (one shot on a Light or Medium), and it knocks toys off their feet. Only 3 rounds and a slow hammer.",
		"damage": 90, "headMult": 2.0, "pellets": 1, "magSize": 3, "reserve": 18, "rpm": 48, "auto": false,
		"reloadTime": 2.6, "effectiveRange": 55, "falloffEnd": 110, "minDamageMult": 0.75,
		"adsZoom": 1.6, "adsTime": 0.24, "adsMoveMult": 0.7,
		"projectile": {"kind": "hitscan", "tracer": "precision"},
		"spread": {"hip": 1.6, "ads": 0.05, "move": 1.6, "air": 3.5, "bloomPerShot": 0, "bloomMax": 0, "bloomDecay": 5},
		"recoil": {"kind": "random", "pitch": 6.5, "pitchGrowth": 0, "pitchMax": 6.5, "yaw": 1.1, "yawGrowth": 0, "yawBias": 0.3},
		"recoveryRate": 9, "recoveryDelay": 0.12, "adsRecoilMult": 0.85,
		"kick": {"back": 0.32, "up": 0.3, "roll": 0.14, "shake": 0.38},
		"colors": {"main": "#7b2cbf", "accent": "#ffd23f", "glow": "#ffe8a3", "tracer": "#ffd23f"},
		"casing": "pistol", "botRange": [10, 60],
		"knockback": 9,
	},
	"tumbleweed": {
		"id": "tumbleweed", "name": "TUMBLEWEED", "category": "Burst pistol", "slotHint": 1,
		"blurb": "Three shells, three bullets each. One pull fires a 3-bullet burst for 38 a bullet (114 a burst: one burst pops a Light, and a burst to the head pops anyone). You load it by hand a shell (3 bullets) at a time.",
		"damage": 38, "headMult": 1.8, "pellets": 1, "magSize": 9, "reserve": 27, "rpm": 170, "auto": false,
		"burst": {"count": 3, "gap": 0.05},
		"reloadTime": 2.0, "reloadPerShell": 0.5, "shellRounds": 3, "effectiveRange": 32, "falloffEnd": 65, "minDamageMult": 0.7,
		"adsZoom": 1.3, "adsTime": 0.14, "adsMoveMult": 0.85,
		"projectile": {"kind": "hitscan", "tracer": "heavy"},
		"spread": {"hip": 1.5, "ads": 0.2, "move": 1.0, "air": 2.6, "bloomPerShot": 0.3, "bloomMax": 2.2, "bloomDecay": 5},
		"recoil": {"kind": "random", "pitch": 1.1, "pitchGrowth": 0, "pitchMax": 1.1, "yaw": 0.3, "yawGrowth": 0, "yawBias": 0.05},
		"recoveryRate": 9, "recoveryDelay": 0.1, "adsRecoilMult": 0.8,
		"kick": {"back": 0.07, "up": 0.06, "roll": 0.03, "shake": 0.09},
		"colors": {"main": "#4cc9f0", "accent": "#ff8c1a", "glow": "#bff4ff", "tracer": "#7fdcff"},
		"casing": "pistol", "botRange": [3, 22],
	},
	"slingshot": {
		"id": "slingshot", "name": "PEBBLE PINGER", "category": "Charge slingshot", "slotHint": 1,
		"blurb": "Pull back and let go. A full 0.7 s pull does 80 (128 to the head) and you can fire again fast. No spread at all, so the pebble goes exactly where you aim.",
		"damage": 80, "headMult": 1.6, "pellets": 1, "magSize": 20, "reserve": 40, "rpm": 240, "auto": false,
		"reloadTime": 1.6, "effectiveRange": 999, "falloffEnd": 999, "minDamageMult": 1,
		"adsZoom": 1.5, "adsTime": 0.18, "adsMoveMult": 0.8,
		"projectile": {"kind": "projectile", "visual": "pebble", "speed": 170, "gravity": 2.0, "radius": 0.06, "life": 4},
		"charge": {"time": 0.7, "curve": 1.4, "minSpeed": 80, "maxSpeed": 170, "moveMult": 0.85},
		"spread": {"hip": 0, "ads": 0, "move": 0, "air": 0, "bloomPerShot": 0, "bloomMax": 0, "bloomDecay": 5},
		"recoil": {"kind": "random", "pitch": 0.4, "pitchGrowth": 0, "pitchMax": 0.4, "yaw": 0.1, "yawGrowth": 0, "yawBias": 0},
		"recoveryRate": 9, "recoveryDelay": 0.05, "adsRecoilMult": 0.8,
		"kick": {"back": 0.04, "up": 0.015, "roll": 0.015, "shake": 0.04},
		"colors": {"main": "#c08a3e", "accent": "#ff4fd8", "glow": "#ffe0f6", "tracer": "#e8e2d6"},
		"botRange": [8, 50],
	},
	## 2.1: a five-shot gunslinger revolver. Spins round the trigger finger after every hip shot (the hammer cocks
	## as it comes round), swing-out cylinder loaded a round at a time. 60 body / 120 head: a headshot pops a
	## Light, two pop a Medium or a Heavy; body shots take 2 / 3 / 4.
	"ranger": {
		"id": "ranger", "name": "RANGER", "category": "Five-shot twirling revolver", "slotHint": 1,
		"blurb": "Five rounds, fanned out fast: it spins round your finger after every shot. 60 a hit, 120 to the head, so one headshot pops a Light and two pop anyone. The cylinder swings out and you thumb the rounds in one at a time.",
		"damage": 60, "headMult": 2.0, "pellets": 1, "magSize": 5, "reserve": 30, "rpm": 200, "auto": false,
		"reloadTime": 2.6, "reloadPerShell": 0.34, "shellOpen": 0.55, "shellClose": 0.42,
		"effectiveRange": 35, "falloffEnd": 70, "minDamageMult": 0.7,
		"adsZoom": 1.35, "adsTime": 0.16, "adsMoveMult": 0.8,
		"projectile": {"kind": "hitscan", "tracer": "heavy"},
		"spread": {"hip": 1.4, "ads": 0.12, "move": 1.2, "air": 3.0, "bloomPerShot": 0.55, "bloomMax": 2.2, "bloomDecay": 6},
		"recoil": {"kind": "random", "pitch": 2.6, "pitchGrowth": 0, "pitchMax": 2.6, "yaw": 0.5, "yawGrowth": 0, "yawBias": 0.1},
		"recoveryRate": 11, "recoveryDelay": 0.08, "adsRecoilMult": 0.8,
		"kick": {"back": 0.1, "up": 0.12, "roll": 0.05, "shake": 0.13},
		"colors": {"main": "#e76f51", "accent": "#2a9d8f", "glow": "#ffd166", "tracer": "#ffb703"},
		"botRange": [4, 35],
	},
	## 2.0 Beta 6: a reel-in harpoon gun. Every harpoon that hits a toy drags it a few metres toward you
	## (a weaker Winch Claw: no stun) and glitches it for half a second. 70 body / 140 head, no spread at all
	## (hip, moving or jumping: it goes exactly where the crosshair is), a fast harpoon, five loaded one at a time.
	"harpoon": {
		"id": "harpoon", "name": "Harpooner", "category": "Reel-in harpoon gun", "slotHint": 1,
		"blurb": "Fires a barbed harpoon on a line, dead straight from the hip: no spread at all. Every hit hooks the toy, reels it 3.5 m toward you and glitches it for half a second. 70 a hit, 140 to the head. Five harpoons, slid in one at a time.",
		"damage": 70, "headMult": 2.0, "pellets": 1, "magSize": 5, "reserve": 30, "rpm": 100, "auto": false,
		"reloadTime": 2.6, "reloadPerShell": 0.38, "shellOpen": 0.3, "shellClose": 0.3,
		"effectiveRange": 999, "falloffEnd": 999, "minDamageMult": 1,
		"adsZoom": 1.4, "adsTime": 0.18, "adsMoveMult": 0.8,
		"projectile": {"kind": "projectile", "visual": "harpoon", "speed": 130, "gravity": 3.0, "radius": 0.09, "life": 0.42},
		"spread": {"hip": 0, "ads": 0, "move": 0, "air": 0, "bloomPerShot": 0, "bloomMax": 0, "bloomDecay": 5},
		"recoil": {"kind": "random", "pitch": 2.4, "pitchGrowth": 0, "pitchMax": 2.4, "yaw": 0.4, "yawGrowth": 0, "yawBias": 0},
		"recoveryRate": 8, "recoveryDelay": 0.06, "adsRecoilMult": 0.85,
		"kick": {"back": 0.14, "up": 0.08, "roll": 0.04, "shake": 0.14},
		"colors": {"main": "#0077b6", "accent": "#ffb703", "glow": "#90e0ef", "tracer": "#ffb703"},
		"botRange": [5, 36],
		## a hit: reel the toy `pull` m toward the shooter (never closer than `stop`) at `speed`, glitched `glitch` s
		"hook": {"pull": 3.8, "stop": 2.5, "speed": 14.0, "glitch": 0.5},
	},
	"sizzler": {
		"id": "sizzler", "name": "SIZZLER", "category": "Burning semi-auto shotgun", "slotHint": 1,
		"blurb": "Four hot shells, as fast as you can click. Up close a shot hits for 50 and sets them burning for 3 more every half second, six times (68 in all). Useless past 12 m.",
		"damage": 5, "headMult": 1.0, "pellets": 10, "magSize": 4, "reserve": 32, "rpm": 150, "auto": false,
		"reloadTime": 2.3, "reloadPerShell": 0.42, "effectiveRange": 4, "falloffEnd": 12, "minDamageMult": 0.15,
		"adsZoom": 1.1, "adsTime": 0.16, "adsMoveMult": 0.85,
		"projectile": {"kind": "hitscan", "tracer": "ember"},
		"spread": {"hip": 5.5, "ads": 4.2, "move": 0.6, "air": 1.5, "bloomPerShot": 0, "bloomMax": 0, "bloomDecay": 5},
		"recoil": {"kind": "random", "pitch": 2.2, "pitchGrowth": 0, "pitchMax": 2.2, "yaw": 0.5, "yawGrowth": 0, "yawBias": 0},
		"recoveryRate": 10, "recoveryDelay": 0.05, "adsRecoilMult": 0.85,
		"kick": {"back": 0.13, "up": 0.1, "roll": 0.05, "shake": 0.15},
		"colors": {"main": "#2c2f34", "accent": "#ff5a1f", "glow": "#ffb347", "tracer": "#ff7a1a"},
		"botRange": [0, 9],
		"casing": "shell",
		## up close (within range m) a hit sets the target burning: dmg every interval s, ticks times
		"burn": {"dmg": 3.0, "ticks": 6, "interval": 0.5, "range": 7.0},
	},
}

## Scopes. style: none (gun's own sights), reticle (small optic + lit reticle), overlay (full scope picture),
## zoom (only the zoom changes; normal crosshair stays, for the bow)
const SCOPES := {
	"iron": {"id": "iron", "name": "Toy Sights", "blurb": "The gun's built-in sights. Fastest to aim.", "zoom": null, "style": "none", "adsTimeMult": 1},
	"dot": {"id": "dot", "name": "Gumdrop Dot", "blurb": "1.35x lit dot. Quick and clean for close fights.", "zoom": 1.35, "style": "reticle", "adsTimeMult": 1},
	"ring": {"id": "ring", "name": "Hula Ring", "blurb": "1.75x ring sight. Good all-rounder.", "zoom": 1.75, "style": "reticle", "adsTimeMult": 1.1},
	"spring": {"id": "spring", "name": "Springeye 3.2x", "blurb": "The classic sniper scope: 3.2x, a clean cross and a red dot.", "zoom": 3.2, "style": "overlay", "adsTimeMult": 1},
	"x2": {"id": "x2", "name": "Peekaboo 2.5x", "blurb": "2.5x scope. Mid range.", "zoom": 2.5, "style": "overlay", "adsTimeMult": 1.2},
	"x4": {"id": "x4", "name": "Spyglass 4x", "blurb": "4x scope for long shots. Slower to aim.", "zoom": 4, "style": "overlay", "adsTimeMult": 1.35},
	"x8": {"id": "x8", "name": "Telescope 8x", "blurb": "8x. Across-the-map shots, very slow to aim.", "zoom": 8, "style": "overlay", "adsTimeMult": 1.7},
	"bare": {"id": "bare", "name": "Bare Bow 1.6x", "blurb": "Zooms the crosshair in a little. Nothing else on screen.", "zoom": 1.6, "style": "zoom", "adsTimeMult": 1},
	"eagle": {"id": "eagle", "name": "Eagle Eye 2.5x", "blurb": "Zooms the crosshair in 2.5x. No scope picture.", "zoom": 2.5, "style": "zoom", "adsTimeMult": 1.1},
	"hawk": {"id": "hawk", "name": "Hawk Eye 4x", "blurb": "Zooms the crosshair in 4x. No scope picture.", "zoom": 4, "style": "zoom", "adsTimeMult": 1.25},
}

## Which scopes fit which weapon. The first one is the default (bots always use it).
const WEAPON_SCOPES := {
	"plasti9": ["iron", "dot"],
	"foamFury": ["iron", "dot", "ring", "x2"],
	"brickbreaker": ["iron", "dot", "ring", "x2", "x4"],
	"bubbleBlaster": ["iron", "dot"],
	"thunderspring": ["spring", "x2", "x4", "x8", "dot", "ring"],
	"rapidRascal": ["iron", "dot", "ring"],
	"crayonCannon": ["iron", "ring", "x2"],
	"starlightZapper": ["iron", "dot", "ring", "x2"],
	"jackBlaster": ["iron", "dot", "ring", "x2", "x4"],
	"plungerBow": ["bare", "eagle", "hawk"],
	"popcornPopper": ["iron", "dot", "ring", "x2", "x4"],
	"walloper": ["iron", "dot", "ring", "x2"],
	"sizzler": ["iron", "dot"],
	"tumbleweed": ["iron", "dot"],
	"slingshot": ["bare", "eagle"],
	"ranger": ["iron", "dot", "ring"],
	"harpoon": ["iron", "dot", "ring"],
}

## Every weapon draws its own reticle shape inside whatever scope is fitted.
const RETICLES := {
	"plasti9": "dot", "foamFury": "chevron", "brickbreaker": "brick", "bubbleBlaster": "bubbles",
	"thunderspring": "cross", "rapidRascal": "circleDot", "crayonCannon": "crayon", "starlightZapper": "star",
	"jackBlaster": "jack", "plungerBow": "dot", "popcornPopper": "kernels", "walloper": "boom", "sizzler": "bubbles", "tumbleweed": "dot", "slingshot": "dot", "ranger": "circleDot", "harpoon": "jack",
}

const WEAPON_ORDER := [
	"plasti9", "foamFury", "brickbreaker", "bubbleBlaster", "thunderspring", "rapidRascal", "crayonCannon",
	"starlightZapper", "jackBlaster", "plungerBow", "popcornPopper", "walloper", "sizzler", "tumbleweed", "slingshot", "ranger", "harpoon",
]

const MOVE := {
	"walkSpeed": 5.5,
	"sprintMult": 1.45,
	"crouchSpeed": 2.8,
	"jumpVelocity": 7.87,  # same 1.4 m jump height under the stronger gravity
	"gravity": 22.0,
	"groundAccel": 65.0,
	"groundDecel": 50.0,
	"airAccel": 14.0,
	"airControl": 0.3,
	"coyoteTime": 0.12,
	"jumpBuffer": 0.13,
	"slideDuration": 0.8,
	"slideCooldown": 2.0,
	"slideBoost": 10.5,
	"dashDuration": 0.35,
	"dashCooldown": 5.0,
	"dashSpeed": 19.0,
	"radius": 0.4,
	"standHalfHeight": 0.5,
	"crouchHalfHeight": 0.2,
	"standEye": 1.55,
	"crouchEye": 0.98,
}

## Classes: what each kind of toy can carry, how tough and how fast it is.
## Light: quick and fragile, movement tricks. Medium: tougher and slower, no Dash or Spring Hook, no grenades.
const CLASSES := {
	"light": {
		"name": "Light", "health": 110.0, "speed": 1.1, "melee": "sword", "melees": ["sword"],
		"guns": ["rapidRascal", "bubbleBlaster", "thunderspring", "plungerBow", "plasti9", "tumbleweed"],
		"abilities": ["dash", "grapple"],
		"gadgets": ["glitchJug", "portal", "fragGrenade", "flashbang", "launchPad"],
	},
	"medium": {
		"name": "Medium", "health": 160.0, "speed": 0.9, "melee": "spear", "melees": ["spear"],
		"guns": ["brickbreaker", "popcornPopper", "jackBlaster", "slingshot", "starlightZapper", "ranger"],
		"abilities": ["shield", "cloak", "vortex"],
		"gadgets": ["turret", "healthInfuser", "explosiveMine", "pyroGrenade"],
	},
	## 2.0: the big, slow wrecker
	"heavy": {
		"name": "Heavy", "health": 200.0, "speed": 0.8, "melee": "pickaxe", "melees": ["pickaxe"],
		"guns": ["foamFury", "walloper", "crayonCannon", "sizzler", "harpoon"],
		"abilities": ["winch", "hide", "rush"],
		"gadgets": ["pyroMine", "glitchMine", "stickyBomb", "barricade", "remoteCharge"],
	},
}
const CLASS_ORDER := ["light", "medium", "heavy"]

## Gadgets (the gadget key). Thrown along your aim with the projectile system, so they explode, sync online and
## break walls like any explosive. "mine": sticks where it lands and goes off when an enemy comes close.
## "fire" (in explosion): leaves a burning patch that hurts enemies standing in it.
## pieceDamage = what the blast does to walls and props (two frags take down a hard wall).
const GADGETS := {
	"fragGrenade": {"id": "fragGrenade", "gadget": true, "name": "Frag Grenade", "short": "Frag", "cooldown": 14.0,
		"blurb": "Thrown in an arc, goes off on impact. Big blast that blows a hole in the wall it hits.",
		"damage": 20.0, "headMult": 1.0, "pellets": 1,
		"projectile": {"kind": "projectile", "visual": "grenade", "speed": 21.0, "gravity": 18.0, "radius": 0.14, "life": 2.4},
		"explosion": {"radius": 4.5, "maxDamage": 95.0, "selfDamageMult": 0.5, "pieceDamage": 800.0},
		"colors": {"main": "#4f6b3a", "accent": "#ffd23f", "glow": "#ffb347", "tracer": "#556b2f"}},
	"pyroGrenade": {"id": "pyroGrenade", "gadget": true, "name": "Pyro Grenade", "short": "Pyro", "cooldown": 18.0,
		"blurb": "Bursts into a patch of fire that burns anyone standing in it for 7 seconds.",
		"damage": 10.0, "headMult": 1.0, "pellets": 1,
		"projectile": {"kind": "projectile", "visual": "grenade", "speed": 21.0, "gravity": 18.0, "radius": 0.14, "life": 2.4},
		"explosion": {"radius": 2.5, "maxDamage": 15.0, "selfDamageMult": 0.3, "pieceDamage": 40.0, "fire": {"radius": 4.0, "dps": 22.0, "time": 7.0}},
		"colors": {"main": "#d62828", "accent": "#ffd23f", "glow": "#ff6b2b", "tracer": "#d62828"}},
	"explosiveMine": {"id": "explosiveMine", "gadget": true, "name": "Explosive Mine", "short": "Mine", "cooldown": 12.0,
		"blurb": "Tossed a few metres ahead; sticks where it lands and blows when an enemy steps close. Two at a time.",
		"damage": 0.0, "headMult": 1.0, "pellets": 1,
		"projectile": {"kind": "projectile", "visual": "mine", "speed": 9.0, "gravity": 18.0, "radius": 0.16, "life": 4.0},
		"mine": {"arm": 0.8, "trigger": 2.4, "life": 60.0, "max": 2},
		"explosion": {"radius": 3.8, "maxDamage": 95.0, "selfDamageMult": 0.5, "pieceDamage": 850.0},
		"colors": {"main": "#3d405b", "accent": "#ff4d6d", "glow": "#ffb347", "tracer": "#3d405b"}},
	"glitchJug": {"id": "glitchJug", "gadget": true, "name": "Glitch Jug", "short": "Glitch", "cooldown": 12.0,
		"blurb": "Shatters into static: every enemy caught in it loses 25 health, moves at half speed and can't use abilities or gadgets for 5 seconds, and their screen shakes hard.",
		"damage": 0.0, "headMult": 1.0, "pellets": 1,
		"projectile": {"kind": "projectile", "visual": "grenade", "speed": 21.0, "gravity": 18.0, "radius": 0.14, "life": 2.4},
		"explosion": {"radius": 4.5, "maxDamage": 25.0, "flat": true, "selfDamageMult": 0.0, "pieceDamage": 0.0, "glitch": 5.0},
		"colors": {"main": "#7b2cbf", "accent": "#4cc9f0", "glow": "#b388ff", "tracer": "#7b2cbf"}},
	"flashbang": {"id": "flashbang", "gadget": true, "name": "Flashbang", "short": "Flash", "cooldown": 16.0,
		"blurb": "A blinding pop: enemies who can see it go white for up to 3 seconds (worse the closer they are).",
		"damage": 0.0, "headMult": 1.0, "pellets": 1,
		"projectile": {"kind": "projectile", "visual": "grenade", "speed": 21.0, "gravity": 18.0, "radius": 0.14, "life": 1.6},
		"explosion": {"radius": 1.0, "maxDamage": 0.0, "selfDamageMult": 0.0, "pieceDamage": 0.0, "flash": {"radius": 10.0, "time": 3.0}},
		"colors": {"main": "#f8f9fa", "accent": "#ffd23f", "glow": "#ffffff", "tracer": "#f8f9fa"}},
	"portal": {"id": "portal", "gadget": true, "name": "Portal", "short": "Portal", "cooldown": 25.0,
		"blurb": "First use marks the spot you're aiming at (up to 60 m away). Use it again to open a portal in front of you. It works both ways: walk into either end and you come out of the other. It stays open 15 seconds.",
		"deploy": "portal", "life": 15.0, "markLife": 120.0, "markRange": 60.0,
		"colors": {"main": "#7b2cbf", "accent": "#4cc9f0", "glow": "#b388ff", "tracer": "#7b2cbf"}},
	"launchPad": {"id": "launchPad", "gadget": true, "name": "Launch Pad", "short": "Pad", "cooldown": 20.0,
		"blurb": "Slaps down a springy pad in front of you for 25 seconds. Step on it to fly about 9 metres up and keep your speed. Anyone can use it.",
		"deploy": "pad", "life": 25.0, "boost": 20.0, "carry": 1.25,
		"colors": {"main": "#2b2d42", "accent": "#06d6a0", "glow": "#9dffcb", "tracer": "#06d6a0"}},
	"turret": {"id": "turret", "gadget": true, "name": "Turret", "short": "Turret", "cooldown": 30.0,
		"blurb": "Sets down a little turret that shoots enemies it can see within 28 m for 15 seconds: one shot a second, 10 a hit.",
		"deploy": "turret", "life": 15.0, "range": 28.0, "interval": 1.0, "spreadDeg": 2.0,
		"gun": {"id": "turret", "name": "TURRET", "damage": 10.0, "headMult": 1.0, "effectiveRange": 18.0, "falloffEnd": 32.0, "minDamageMult": 0.6,
			"projectile": {"kind": "projectile", "visual": "bullet", "speed": 150, "gravity": 1.5, "radius": 0.04, "life": 0.35}, "colors": {"main": "#3d405b", "accent": "#ffd23f", "glow": "#ffd23f", "tracer": "#ffd23f"}},
		"colors": {"main": "#3d405b", "accent": "#ffd23f", "glow": "#ffd23f", "tracer": "#ffd23f"}},
	"healthInfuser": {"id": "healthInfuser", "gadget": true, "name": "Health Infuser", "short": "Heal", "cooldown": 18.0,
		"blurb": "Pumps 60 health into you and every teammate within 7 m.",
		"heal": 60.0, "radius": 7.0,
		"colors": {"main": "#2dc653", "accent": "#ffffff", "glow": "#7dff6b", "tracer": "#2dc653"}},
	"glitchMine": {"id": "glitchMine", "gadget": true, "name": "Glitch Mine", "short": "Glitch Mine", "cooldown": 16.0,
		"blurb": "A mine that bursts into static when an enemy comes close: 15 damage, half speed and no abilities or gadgets for 6 seconds, and a shaking screen. Two at a time.",
		"damage": 0.0, "headMult": 1.0, "pellets": 1,
		"projectile": {"kind": "projectile", "visual": "mine", "speed": 9.0, "gravity": 18.0, "radius": 0.16, "life": 4.0},
		"mine": {"arm": 0.8, "trigger": 2.6, "life": 60.0, "max": 2},
		"explosion": {"radius": 3.8, "maxDamage": 15.0, "flat": true, "selfDamageMult": 0.0, "pieceDamage": 0.0, "glitch": 6.0},
		"colors": {"main": "#5a189a", "accent": "#4cc9f0", "glow": "#b388ff", "tracer": "#5a189a"}},
	"stickyBomb": {"id": "stickyBomb", "gadget": true, "name": "Sticky Bomb", "short": "Sticky", "cooldown": 16.0,
		"blurb": "Sticks to the wall or floor it hits, beeps, and blows 2 seconds later: a big blast that tears through walls.",
		"damage": 0.0, "headMult": 1.0, "pellets": 1,
		"projectile": {"kind": "projectile", "visual": "mine", "speed": 19.0, "gravity": 16.0, "radius": 0.16, "life": 3.0},
		"drill": {"delay": 2.0, "sparks": false},
		"explosion": {"radius": 4.2, "maxDamage": 100.0, "selfDamageMult": 0.5, "pieceDamage": 1000.0},
		"colors": {"main": "#e85d04", "accent": "#1d1d1f", "glow": "#ffb347", "tracer": "#e85d04"}},
	## Heavy: a charge you throw (it sticks where it lands) and blow later from anywhere with the gadget key.
	## One out at a time; the cooldown starts when it goes off. Unblown charges fizzle after remote.life s.
	"remoteCharge": {"id": "remoteCharge", "gadget": true, "name": "Remote Charge", "short": "Remote", "cooldown": 15.0,
		"blurb": "Throw it and it sticks where it lands. Press the gadget key again, from anywhere, to blow it: a big blast that tears through walls and floors. One out at a time; it fizzles after 90 seconds.",
		"damage": 0.0, "headMult": 1.0, "pellets": 1,
		"projectile": {"kind": "projectile", "visual": "mine", "speed": 14.0, "gravity": 18.0, "radius": 0.16, "life": 4.0},
		"remote": {"life": 90.0, "ready": 0.6},
		"explosion": {"radius": 4.2, "maxDamage": 105.0, "selfDamageMult": 0.5, "pieceDamage": 900.0},
		"colors": {"main": "#3a3f47", "accent": "#ff3b30", "glow": "#ff6b6b", "tracer": "#3a3f47"}},
	## Heavy: a big hex-wire wall (the Medium's Mesh Shield, wider and tougher, as a gadget)
	"barricade": {"id": "barricade", "gadget": true, "name": "Barricade", "short": "Barricade", "cooldown": 24.0,
		"blurb": "Stands up a big hex-wire wall in front of you for 20 seconds: 3.6 m wide, soaks 500 enemy damage. You and your team shoot straight through it.",
		"deploy": "barricade", "life": 20.0, "width": 3.6, "height": 2.5, "hp": 500.0,
		"colors": {"main": "#495057", "accent": "#ffd23f", "glow": "#ffd23f", "tracer": "#495057"}},
	"pyroMine": {"id": "pyroMine", "gadget": true, "name": "Pyro Mine", "short": "Fire Mine", "cooldown": 16.0,
		"blurb": "A mine that bursts into fire when an enemy comes close. Two at a time.",
		"damage": 0.0, "headMult": 1.0, "pellets": 1,
		"projectile": {"kind": "projectile", "visual": "mine", "speed": 9.0, "gravity": 18.0, "radius": 0.16, "life": 4.0},
		"mine": {"arm": 0.8, "trigger": 2.4, "life": 60.0, "max": 2},
		"explosion": {"radius": 2.5, "maxDamage": 15.0, "selfDamageMult": 0.3, "pieceDamage": 40.0, "fire": {"radius": 3.5, "dps": 22.0, "time": 6.0}},
		"colors": {"main": "#9d0208", "accent": "#ffd23f", "glow": "#ff6b2b", "tracer": "#9d0208"}},
}

## Melee (the melee key): every toy swings its class's toy weapon. Anyone whose body is in the zone gets hit:
## within `range` (plus their body radius) and inside `arcDeg` (total width) of where you're facing.
const MELEE := {
	"sword": {"id": "sword", "name": "Toy Sword", "damage": 85.0, "range": 3.2, "arcDeg": 90.0, "swing": 0.35, "knockback": 5.0, "color": "#c9d6e3"},
	"spear": {"id": "spear", "name": "Toy Spear", "damage": 70.0, "range": 4.2, "arcDeg": 50.0, "swing": 0.7, "knockback": 7.0, "color": "#d9a066"},
	## Heavies only: 60 a hit, 0.6 s swing, two hits break a wall
	"pickaxe": {"id": "pickaxe", "name": "Toy Pickaxe", "damage": 63.0, "range": 3.2, "arcDeg": 80.0, "swing": 0.6, "knockback": 4.0, "color": "#c9d6e3", "pieceDamage": 360.0},
}


## Which class a blaster belongs to.
static func class_of_gun(wid: String) -> String:
	for c in CLASS_ORDER:
		if CLASSES[c].guns.has(wid) or (CLASSES[c].melees as Array).has(wid):
			return c
	return "light"


const COMBAT := {
	"maxHealth": 100.0,
	"maxShield": 50.0,
	"regenDelay": 6.0,
	"regenRate": 8.0,
	"respawnTime": 7.0,
	"reviveTime": 1.0,
	"reviveRange": 2.4,
	"reviveHealth": 60.0,
	"spawnProtection": 1.5,
	"killTarget": 30,
	"matchTime": 600.0,
}

const PICKUPS := {
	"healthAmount": 35,
	"shieldAmount": 50,
	"turboMult": 1.25,
	"turboTime": 8.0,
	"infiniteTime": 6.0,
	"powerMult": 1.2,
	"powerTime": 8.0,
	"respawn": {"health": 15, "shield": 25, "turbo": 40, "infinite": 40, "power": 45, "weapon": 18},
}

const ABILITIES := {
	"dash": {"name": "Wind-Up Dash", "key": "Q", "cooldown": 5.0},
	"grapple": {"name": "Spring Hook", "key": "F", "cooldown": 7.0, "missCooldown": 1.0, "range": 48.0, "speed": 27.0, "maxTime": 2.4},
	"cloak": {"name": "Cloak", "key": "Z", "maxActive": 15.0, "baseCooldown": 5.0, "revealDistance": 2.5},
	## Medium: hold the ability key to keep a black hole open where you aim (up to `range` m away) for up to `maxHold`
	## s: every enemy within `radius` is sucked toward it (`pull` m/s, more near the middle); letting go collapses it
	## with a small `burst`. No shooting while you hold it.
	"vortex": {"name": "Gravity Vortex", "key": "Q", "cooldown": 18.0, "maxHold": 3.0, "range": 18.0, "radius": 7.5, "pull": 8.5,
		"glitch": 0.3, "burst": {"radius": 3.0, "maxDamage": 90.0, "selfDamageMult": 0.0, "pieceDamage": 150.0}},
	## Medium: Mesh Shield (the Heavy's Barricade gadget sizes its own wall)
	"shield": {"name": "Mesh Shield", "key": "X", "cooldown": 15.0, "duration": 7.0, "hp": 260.0, "width": 2.8, "height": 2.2, "radius": 2.6},
	## Heavy: throws a chain claw along your aim; an enemy it catches (within `range`) takes `damage`, is reeled to
	## `stop` metres in front of you and is stunned + glitched for `stun` s (no moving, shooting, abilities or
	## gadgets). A miss only costs `missCooldown`.
	"winch": {"name": "Winch Claw", "key": "Q", "cooldown": 15.0, "missCooldown": 2.5, "range": 20.0, "damage": 10.0, "stop": 1.6, "speed": 22.0, "stun": 1.0},
	## Heavy: charge forward for `duration` s, ploughing through walls and props (`pieceDamage` to every piece in
	## the way) and bowling over enemies in front (`damage`, thrown back).
	"rush": {"name": "Wrecking Rush", "key": "Q", "cooldown": 14.0, "duration": 0.9, "speed": 14.0, "damage": 25.0, "pieceDamage": 500.0, "knockback": 9.0},
	## Heavy: for `duration` s you glint like iron and can't attack, and every hit on you (bullets, blasts, swings)
	## bounces back at whoever sent it for the full damage it would have done (a headshot stays a headshot).
	"hide": {"name": "Iron Hide", "key": "Q", "cooldown": 20.0, "duration": 5.0},
}
const ABILITY_ORDER := ["dash", "grapple", "cloak", "shield", "vortex", "winch", "hide", "rush"]
