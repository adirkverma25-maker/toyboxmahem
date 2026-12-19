extends RefCounted

const TITLE := "Express service"
const WEATHER := "snowy"
const COINS := 75
const SCRAP := "Market postbox — “Dear Doorbell, thank you for remembering me. I was away six whole weeks and I have a different coat now.” A child's drawing shows a tiny brass bell with a smile."
const SCENES := [["Special delivery", "Bolt|Good news. I've got a tracking number.", "Panic|What is it?", "Bolt|It's on the outside."],
		["Open here", "Bolt|I asked them to knock if they had a name.", "Panic|Who's the one at the bottom?", "Bolt|Somebody right up against my ear the whole trip. She made me promise I'd spell it right.", "You|Encore."]]
const BEATS := [
	{"at": Vector3(0, 20, 0), "kit": ["light", "slipstream", "grapple", "", ""], "steps": [["shot", "Cut the parcel ribbon", Vector3(2, 2, -6), 4, "Bolt|Chase the hook!"],
		["zip", "Ride to town hall", Vector3(0, 1, 0), 1, "Radio|Turn left at the pigeon."],
		["zip", "Cross to the department store", Vector3(0, 1, 0), 1, "Panic|That’s me."]], "set": "NIGHT MAIL"},
	{"at": Vector3(20, 17, 0), "kit": ["light", "rapidRascal", "grapple", "", ""], "steps": [["grapple", "Hook the high sign", Vector3(0, 1, -7), 1, "Bolt|Over here!"],
		["shot", "Clear the ticket jam", Vector3(-3, 2, -6), 9, "Panic|They’re changing tracks!"]], "set": "ROOF 04"},
	{"at": Vector3(0, 14, -20), "kit": ["light", "thunderspring", "dash", "glitchJug", "flashbang"], "steps": [["glitchJug", "Stall the dash couriers", Vector3(3, 1, 2), 1, "Panic|There! Between the billboards.", "lowgrav"],
		["shot", "Stamp RETURN", Vector3(-4, 2, -6), 1, "Bolt|This side up!"],
		["flashbang", "Blind the watching ushers", Vector3(-2, 1, -4), 1, "Panic|I stamped it twice."],
		["defend", "Hold the last roof", Vector3(0, 1, -5), 2, "Bolt|That was a very bright stamp."]], "set": "ROOF 05"},
	{"at": Vector3(-18, 19, 0), "kit": ["light", "starlightZapper", "dash", "portal", "fragGrenade"], "steps": [["shot", "Power the trolley", Vector3(3, 2, -6), 8, "Bolt|Can I make a request?"],
		["escort", "Stay beside the carton", Vector3(0, 1, 5), 1, "You|Go ahead."],
		["portal", "Link both ends of the bridge", Vector3(-2, 1, -4), 2, "Bolt|This side up!"],
		["fragGrenade", "Open the mail chute", Vector3(3, 1, -6), 1, "You|Stand back from the flap."]], "set": "MARKET EXPRESS"},
]
