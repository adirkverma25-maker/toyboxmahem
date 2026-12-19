extends RefCounted

const TITLE := "Two short, one long"
const COINS := 25
const WEATHER := "sunny"
const SCRAP := "Under the slipper   /   Bell tested. Plays greeting each time the door opens. Sometimes says good evening to the mop."
const SCENES := [
	["Closing time", "Bolt Buddy|I have a plan. First, somebody tips the shoe.", "Princess Panic|Soldier, count us in.", "You|One. Two.", "Bolt Buddy|You keep forgetting yourself.", "You|Three.", "Bolt Buddy|If we get split up, do that. I’ll knock back.", "Encore|GOOD EVENING, WINDOW SHOPPERS!", "Princess Panic|Nobody’s out there.", "Encore|ONE LUCKY TOY GETS TO STAY!"],
	["Results", "Encore|GIVE OUR WINNER A GREAT BIG HAND!", "Audience|[Applause. Two short knocks. One long scrape.]", "You|Bolt?", "Audience|[Three knocks, further away.]", "Princess Panic|The speakers are off."]
]
# Stage origin, loan kit, objective triggers in stage coordinates.
const BEATS := [
	{"at": Vector3(-21, 11, -13), "kit": ["light", "plasti9", "dash", "launchPad", ""], "steps": [
		["shot", "Ring the first paddle", Vector3(-3, 1.6, -4), 1, "Bolt Buddy|One for you."],
		["shot", "Ring the second paddle", Vector3(3, 1.6, -4), 1, "Bolt Buddy|One for her. Mine sticks."],
		["dash", "Dash through the gate", Vector3(0, 1, 0), 1, "You|So do you. Still got half a slipper on."],
		["shot", "Free Bolt’s paddle", Vector3(0, 1.8, -7), 1, "Princess Panic|Hear that train? Last ride of the night!"]
	]},
	{"at": Vector3(-21, 11, -13), "kit": ["light", "bubbleBlaster", "dash", "launchPad", ""], "steps": [
		["shot", "Pop the soap curtain", Vector3(-2, 1.5, -1), 1, "Bolt Buddy|Left side!"],
		["shot", "Clear the right side", Vector3(2, 1.5, -1), 1, "Princess Panic|I’ll get the tickets."],
		["launchPad", "Place a launch pad on the runway", Vector3(0, 0.5, -3), 1, "Bolt Buddy|Last one up gets the window seat!"],
		["rise", "Ride your pad up to the train", Vector3(0, 6, -4), 1, "Princess Panic|Grab the tab!", "blackout"],
		["walk", "Follow the carton along the shelf", Vector3(7, 1, 0), 1, "Bolt Buddy|Wait. There are people in here."]
	], "shelf": true}
]
