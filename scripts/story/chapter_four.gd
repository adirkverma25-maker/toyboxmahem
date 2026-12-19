extends RefCounted

const TITLE := "A house for a house"
const WEATHER := "stormy"
const COINS := 75
const SCRAP := "Chapel bell rope — “The first winner stayed in the window all day. At closing he climbed into a box himself. I hadn't thought about how quiet a window is.” Signed E."
const SCENES := [["Water damage", "Encore|THE HOUSE ALWAYS WINS!", "Panic|We'll take that one.", "Bolt|That house is holding up the sign.", "Panic|You see anybody reading it?"],
		["Under the wheel", "Encore|I tried a lottery first.", "Panic|How many times?", "Encore|Until somebody I liked won.", "You|And the show?", "Encore|It gave me another night to decide."]]
const BEATS := [
	{"at": Vector3(-10, 15, 12), "kit": ["heavy", "pickaxe", "winch", "melter", "barricade"], "steps": [["melter", "Open the cottage exit", Vector3(-3, 1, -1), 1, "You|One house clear."],
		["melee", "Break the hard block", Vector3(3, 1, -3), 1, "Bolt|Two."],
		["barricade", "Shelter the reunion pad", Vector3(-3, 1, 3), 1, "Panic|Third one’s got a duck in the chimney."],
		["winch", "Pull the collector off the gate", Vector3(0, 1, -5), 1, "Panic|Three."]], "set": "CHAPEL CROSSING"},
	{"at": Vector3(9, 15, 9), "kit": ["heavy", "crayonCannon", "rush", "bottleRocket", "remoteCharge"], "steps": [["shot", "Paint the fall zone", Vector3(-4, 2, -6), 1, "Bolt|Cottages clear."],
		["bottleRocket", "Clear the false front", Vector3(2, 1, 0), 1, "Panic|Wait for the crane."],
		["remoteCharge", "Set and trigger the latch", Vector3(1, 1, -4), 2, "Encore|You could have missed.", "crane"],
		["walk", "Cross the fallen toll house", Vector3(0, 1, -7), 1, "You|You moved the crane."]], "set": "TOLL HOUSE"},
	{"at": Vector3(15, 14, 4), "kit": ["heavy", "walloper", "hide", "", ""], "steps": [["hide", "Reflect the first spray", Vector3(0, 1, 1), 1, "Bolt|One, two, three…"],
		["shot", "Strike the heavy bell", Vector3(0, 2, -6), 1, "Panic|Wait for it."]], "boss": "ram", "set": "THE COUNTERWEIGHT"},
	{"at": Vector3(15, 14, 4), "kit": ["medium", "harpoon", "shield", "explosiveMine", ""], "steps": [["shot", "Reel the jockey off the wheel", Vector3(2, 2, -6), 1, "You|Five!"],
		["explosiveMine", "Stop the return dash", Vector3(-3, 1, -2), 1, "Bolt|That bought us a turn."]], "boss": "ram", "set": "RETURN STROKE"},
	{"at": Vector3(15, 14, 4), "kit": ["heavy", "foamFury", "hide", "", ""], "steps": [["walk", "Pull the brake after the feint", Vector3(0, 1, -6), 1, "Panic|Look through the axle."]], "boss": "ram", "set": "BRAKE HALL"},
]
