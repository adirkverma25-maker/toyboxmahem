extends RefCounted

const TITLE := "The cheap seats"
const WEATHER := "stormy"
const COINS := 75
const SCRAP := "Spool alcove   /   I learned ‘welcome back’ from the man who brings the parcels. I say it to everybody twice now so the second one’s true.   — Encore"
const SCENES := [
	["Reset", "Princess Panic|Last night I saw them rebuild a whole town in twelve seconds.", "You|Where do they get the bricks?", "Princess Panic|I don’t think you’re going to like the answer."],
	["Five points", "You|That’s your good crown.", "Princess Panic|I’ve done the vanishing trick seven times. I always got a little door.", "You|And them?", "Princess Panic|I never looked.", "Film leader|TAKE TWO   /   BOLT BUDDY", "Encore|Don’t let them see you looking.", "Princess Panic|Who’s “them”?", "Projector|[A reel starts turning.]"]
]
const BEATS := [
	{"at": Vector3(14, 14, -20), "kit": ["medium", "atm", "shield", "turret", ""], "steps": [
		["shot", "Spin the score wheel", Vector3(-3, 2, -6), 8, "Princess Panic|Hold it on eight. Eight’s got two holes."],
		["shield", "Shield Panic at the ruler bridge", Vector3(0, 1, 1), 1, "Princess Panic|I can fit through either."],
		["turret", "Guard the reset lane with a turret", Vector3(3, 1, -2), 1, "Encore|CONTESTANTS MUST REMAIN IN VIEW."],
		["defend", "Hold the desk against the ushers", Vector3(0, 1, -3), 2, "Princess Panic|Which one of us?"]
	]},
	{"at": Vector3(14, 14, -20), "kit": ["medium", "brickbreaker", "shield", "", ""], "steps": [
		["shot", "Break the heavy drawer latch", Vector3(0, 1.5, -6), 1, "Princess Panic|The ladder’s down. Bring the long stick!"],
		["walk", "Climb into the score housing", Vector3(0, 1, -6), 1, "You|I can hear them in the walls."]
	]},
	{"at": Vector3(14, 17, -20), "kit": ["medium", "spear", "shield", "foamCanister", "airBlaster"], "steps": [
		["melee", "Reach the ring with your spear", Vector3(0, 1.6, -1), 1, "Princess Panic|There’s a gap under the numbers."],
		["foamCanister", "Build a foam step by the gap", Vector3(-2, 0.4, -4), 1, "You|Up we go."],
		["airBlaster", "Blow the packing foam away", Vector3(-2, 1, -4), 1, "You|How many of you are in there?"],
		["knock", "Knock on the carton", Vector3(3, 1.3, -6), 3, "Audience|[A hundred different replies. One keeps going.]"]
	]},
	{"at": Vector3(0, 22, -24), "kit": ["light", "sword", "dash", "motionSensor", "smokeBomb"], "wall": true, "steps": [
		["motionSensor", "Scan through the wallpaper", Vector3(0, 1, 2), 1, "Princess Panic|Ask one at a time."],
		["smokeBomb", "Smoke the usher’s sightline", Vector3(0, 1, -2), 1, "Encore|THE AUDIENCE IS WAITING."],
		["melee", "Cut the paper fringe", Vector3(0, 1.5, -6), 1, "Princess Panic|Quick, I can hold the flap."],
		["walk", "Follow the film through the slot", Vector3(0, 1, -9), 1, "You|Bolt left us a trail."]
	]}
]
