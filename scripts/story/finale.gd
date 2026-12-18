extends RefCounted

const TITLE := "House lights"
const WEATHER := "sunny"
const COINS := 100
const SCRAP := "Behind the booth crank — A curled clipping of tape marked LAUGH. Playback caption “One breath, two little hiccups, a squeak.”"
const SCENES := [["In person", "Encore|Good eve—", "Encore|Hello.", "Panic|You look exhausted.", "Encore|I've been doing all the voices.", "Bolt|We need the turntable.", "Encore|Last round's already on the drum. Every time I stop it, it starts again. And we’re out of calendar.", "You|Then we'll finish it."],
		["Open stage", "Panic|That's a very good opening.", "Bolt|What's the prize?", "You|You get to go again.", "Encore|May I?"],
		["First service", "Panic|Where are we going?", "Bolt|End of the line.", "You|What happens there?", "Encore|Somebody says welcome back."],
		["One more", "You|One hundred and three on your list. Plus us. One hundred and six.", "Encore|I belong up here.", "Panic|Fine. We'll bring the street up.", "Encore|I'm sorry I put you in there.", "Small voice|I was scared.", "Encore|I know.", "Small voice|Sit by me till the shop opens?", "Encore|Yes."]]
const BEATS := [
	{"at": Vector3(0, 17, 14), "kit": ["light", "tumbleweed", "rewind", "", ""], "steps": [["shot", "Click the ticket ratchet", Vector3(0, 2, -6), 3, "Encore|Now!"]], "boss": "drum", "set": "LAST CALL   /   TICKET"},
	{"at": Vector3(0, 17, 14), "kit": ["light", "plungerBow", "rewind", "", ""], "steps": [["charge", "Pin the swinging paddle", Vector3(0, 1, -6), 1, "Panic|Wait for the long one."]], "boss": "drum", "set": "LAST CALL   /   BELL"},
	{"at": Vector3(0, 17, 14), "kit": ["light", "plungerBow", "rewind", "", ""], "steps": [["walk", "Stamp KEEP on the tile", Vector3(0, 1, -3), 1, "Bolt|Jump back!"],
		["rewind", "Rewind off the falling tile", Vector3(0, 1, -3), 1, "Bolt|Knew I was saving that slipper."]], "boss": "drum", "set": "LAST CALL   /   HAND"},
	{"at": Vector3(-18, 12, -15), "kit": ["light", "plasti9", "dash", "", ""], "steps": [["walk", "Connect the four displays", Vector3(-3, 1, -5), 1, "You|One. Two.", "blackout"],
		["knock", "Call the missing toy", Vector3(3, 1, -6), 3, "Counter|ONE DISPLAY MODEL. ZERO TO COLLECT."],
		["walk", "Extend the track to Encore", Vector3(0, 1, 3), 1, "Bolt|Count again."],
		["choice", "What goes in the window?", Vector3(0, 1, -3), 1, "Encore|Welcome back."]], "choice": ["ending", "OPEN STAGE", "FIRST SERVICE", "stage", "train"], "set": "ONE MODEL"},
]
