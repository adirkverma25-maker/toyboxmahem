extends RefCounted

const TITLE := "Every single one"
const WEATHER := "fall"
const COINS := 75
const SCRAP := "Behind the scales — “Repair postponed. Bell sometimes rings before a visitor arrives.” Underneath, in blue pencil, “I could see them coming. I got excited.”"
const SCENES := [["Stock check", "Bolt|She was against the other side of the lid.", "Panic|The old doorbell. Look.", "Encore|I could hear all of you.", "You|And you still shut the lids.", "Encore|Yes."],
		["Display model", "Bolt|Do that again.", "Panic|You do it. I've only got two hands.", "You|One display model. How big can a model be?", "Encore|I don't know.", "You|Well, you've got four sets and a whole lot of volunteers. Ask them.", "Encore|Would anyone like to build something with me?", "Small voice|Can it have doors?", "Encore|Yes.", "Small voice|Then yes."]]
const BEATS := [
	{"at": Vector3(-10, 14, 0), "kit": ["heavy", "foamFury", "rush", "stickyBomb", "pyroMine"], "steps": [["rush", "Rush through the dividers", Vector3(0, 1, 1), 1, "Bolt|All together now!"],
		["shot", "Turn the perforation wheel", Vector3(3, 2, -6), 12, "Panic|Keep the strip in one piece."],
		["stickyBomb", "Free the label drum", Vector3(3, 1, -3), 1, "Small voice|When do I close the door?"],
		["pyroMine", "Stop the resealers", Vector3(-2, 1, -4), 1, "Panic|You don’t."]], "set": "BACK ROOM"},
	{"at": Vector3(0, 14, 0), "kit": ["heavy", "sizzler", "hide", "", ""], "steps": [["shot", "Heat the wax seal", Vector3(-2, 2, -6), 3, "Bolt|Somebody’s missing."],
		["walk", "Stand on the scales", Vector3(2, 1, -4), 1, "You|Who?"]], "set": "SORTING LINE"},
	{"at": Vector3(10, 14, 0), "kit": ["heavy", "slingshot", "hide", "", ""], "steps": [["charge", "Ring the chime at full draw", Vector3(0, 1, -6), 1, "Bolt|They keep saying “here” at once."],
		["supply", "Collect the supply drop", Vector3(0, 1, 0), 1, "Panic|Let’s do a roll call.", "supply"]], "set": "PACKING BAY"},
	{"at": Vector3(0, 16, -12), "kit": ["medium", "ranger", "burst", "healthInfuser", "turret"], "steps": [["shot", "Flip flag 1", Vector3(-4, 2, -6), 1, "Roll call|20 present."],
		["shot", "Flip flag 2", Vector3(-2, 2, -6), 1, "Roll call|40 present."],
		["shot", "Flip flag 3", Vector3(0, 2, -6), 1, "Roll call|60 present."],
		["shot", "Flip flag 4", Vector3(2, 2, -6), 1, "Roll call|80 present."],
		["shot", "Flip flag 5", Vector3(4, 2, -6), 1, "Roll call|99 present."],
		["burst", "Lift the resealers twice", Vector3(0, 1, 0), 2, "Panic|One hundred. Hundred and one."],
		["healthInfuser", "Restore the group", Vector3(2, 1, -2), 1, "You|Duck?", "marbles"],
		["defend", "Hold the scale", Vector3(0, 1, -4), 2, "Duck|[Squeak.]"]], "set": "ROLL CALL"},
]
