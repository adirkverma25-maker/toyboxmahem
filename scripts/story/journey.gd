extends RefCounted
const W = preload("res://scripts/story/world.gd")
const Lantern = preload("res://scripts/world/arena_lantern.gd")
const BOOK := [
	{"TITLE":"Thirty seconds","COINS":25,"map":"toycity","hour":18.8,"weather":"stormy","badge":"three_knocks"},
	{"TITLE":"Into the pile","COINS":75,"map":"valley","hour":9.5,"weather":"sunny","badge":"cheap_seats"},
	{"TITLE":"The Lantern Library","COINS":75,"map":"valley","hour":16.5,"weather":"fall","badge":"take_two"},
	{"TITLE":"All hands","COINS":75,"map":"bedroom","hour":17.3,"weather":"sunny","badge":"express_service"},
	{"TITLE":"Under the sand","COINS":75,"map":"valley","hour":17.1,"weather":"sunny","badge":"counterweight"},
	{"TITLE":"The long way home","COINS":75,"map":"valley","hour":15.8,"weather":"sunny","badge":"every_single_one"},
	{"TITLE":"Raise the city","COINS":100,"map":"toycity","hour":8.4,"weather":"sunny","badge":"house_lights"},
	{"TITLE":"The Lantern Festival","COINS":75,"map":"lantern","hour":17.6,"weather":"sunny","badge":"lantern_lights"},
]
const LIBRARY := Vector3(-5.3,3.25,-29.8)
const SHOP := Vector3(-5,0,4)
const FERRY := Vector3(5,0,16)
const STALLS := [Vector3(-7,0,-5),Vector3(5,0,-7),Vector3(9,0,4)]
const DISTRICTS := ["firestation","apartments","hotel","store","townhall"]
const ARMS := {"atm":60,"brickbreaker":75,"ranger":55,"rapidRascal":50}
const JOBS := [
	["Relay coil",Vector3(0,0,-26.8),"Snap|Dazzle left this in the transmitter. She’s sending us her position."],
	["Mill spindle",Vector3(14,0,2),"Gus|Steel from the mill. It’ll take the strain when that ship turns."],
	["Archive seal",Vector3(-14,0,6.2),"Librarian|Press the seal into warm wax. The letters will find their place."],
	["Star ink",Vector3(19,0,-18),"Panic|That’s the stuff on the pods. Look, it’s moving towards the library."],
]
static func valley(v: Vector3) -> Vector3:
	return Vector3(v.x,ArenaValley.height(v.x,v.z),v.z)

## A point on the Lantern Hills ground (the hills rise to the two shrine terraces).
static func lantern(v: Vector3) -> Vector3:
	return Vector3(v.x,Lantern.height(v.x,v.z),v.z)

static func start_at(i: int) -> Vector3:
	return [Vector3(0,0,11),W.trail(146),Vector3(-8,0,7),Vector3(2,0,10),W.dune(0,18),W.trail(-146),Vector3(0,0,12),Vector3(0,0,9)][i]

## Each entry has a verb, player-facing goal, location, completion dialogue and optional payload.
static func route(i: int) -> Array:
	match i:
		0: return [["survive","Stay alive",start_at(0),""]]
		1: return [
			["search","Look for Panic’s scarf",W.trail(135),"You|A piece of her scarf. The weave is caught on the grass."],
			["swarm","Cut through the hatchlings",W.trail(122),"You|Eight legs. And a little piece of meteor for a heart.",3],
			["loot","Open the lost patrol case",W.trail(111,-1.5),"You|Still loaded. Somebody was in a hurry.","plasti9"],
			["search","Trace the thread across the ridge",W.trail(83),"Radio|…bridge gone… regroup at the gate…"],
			["swarm","Break the nest by the seam",W.trail(59),"Snap|I can hear you. Follow the green lights.",6],
			["loot","Salvage the overturned cart",W.trail(36,1.4),"You|This one still has a full magazine.","foamFury"],
			["talk","Find Princess Panic at the gate",W.trail(6),"Panic|You made it! I went through the windshield. Snap pulled me out."],
			["talk","Ask Sergeant Snap about the convoy",W.trail(4,-2),"Snap|A pod opened on the table. Something dragged a girl inside. She dropped a crown."],
			["gate","Raise the gate",W.trail(2),"Panic|My sister, Duchess Dazzle. She sent a distress call from the Sandpit. Help me get her back."],
			["swarm","Clear the west trail",W.trail(-39),"Snap|The trail ends at Brookhollow. They’ve taken in everyone who fell.",5],
			["search","Recover the torn map",W.trail(-93),"Panic|The library is marked in her handwriting."],
			["exit","Enter Brookhollow",W.trail(-149),"Panic|See that light? That’s home for now."]]
		2: return [
			["talk","Meet the evacuees by the well",Vector3(-5.7,0,1.4),"Snap|Those weren’t rocks. The meteor shells split on impact. Alien troops came out."],
			["talk","Hear the millwright’s account",Vector3(-10,0,-3),"Gus|They took our blueprints. Dazzle hid a copy in a book you can’t read in daylight."],
			["jobs","Recover four materials in any order",SHOP,"Gus|Take the four parts to the library. I’ll keep the shop open."],
			["talk","Enter the Lantern Library",LIBRARY+Vector3(0,0,1.6),"Bolt|A Truth Scroll remembers the shape of a place. Your city. Their ship. Even the prison."],
			["scroll","Buy the binding and craft the Truth Scroll",LIBRARY,"Bolt|There. Turn it towards the water. That wreck wasn’t on the map before."],
			["search","Follow the wreck coordinates",valley(FERRY+Vector3(-2,0,-5)),"Panic|A river skiff! It’s missing two engines, the mast and a sail."],
			["part","Recover the port motor",valley(Vector3(22,0,20)),"Gus|Spin it backwards once. Now it’ll start."],
			["part","Recover the starboard motor",valley(Vector3(24,0,-4)),"Gus|That’s the other one. Keep it dry."],
			["part","Collect a mast from the footbridge",valley(Vector3(4,0,-26)),"Snap|The bridge survived. The flagpole didn’t."],
			["part","Collect a canvas sail",Vector3(-5,0,7),"Panic|You can still see the old market sign on the back."],
			["build","Assemble the skiff",valley(FERRY+Vector3(-3,0,0)),"Snap|The Bedroom is taking refugees. The next wave is heading straight for them."],
			["sail","Set sail for the Bedroom",valley(FERRY+Vector3(-3,0,3)),"Panic|Cast off!"]]
		3: return [
			["talk","Warn the market watch",Vector3(1,0,4),"Dina-Mite|If you can hold the rug, I can get everyone under the bed."],
			["rescue","Guide the fruit seller to cover",STALLS[0]+Vector3(0,0,2),"Vendor|My children are by the books. Please hurry!","captainClick"],
			["battle","Stop the first boarding party",Vector3(1,0,1),"Snap|Their second wave is climbing the desk.",4],
			["rescue","Evacuate the bookseller",STALLS[1]+Vector3(0,0,2),"Bookseller|I’ve got the children. Get the doctor.","boltBuddy"],
			["rescue","Escort the medic",STALLS[2]+Vector3(0,0,2),"Medic|Everyone’s in. Light the signal!","sparky"],
			["talk","Mobilize the market guard",Vector3(-3,0,5),"Dina-Mite|On my count. Three, two… now!"],
			["battle","Hold the rug against the landing party",Vector3(1,0,1),"Panic|They’re falling back to the closet.",6],
			["battle","Break the alien vanguard",Vector3(1,0,1),"Dina-Mite|The Scroll shows a tunnel to the Sandpit under the toy chest.",7],
			["exit","Enter the Sandpit tunnel",Vector3(9,0,9),"Panic|Dazzle’s signal is right under us."]]
		4: return [
			["search","Read the tracks in the dunes",W.dune(0,12),"Dazzle|I can hear you! It only opens its shell after it strikes."],
			["warden","Defeat the burrowing Warden",W.dune(0,0),"Dazzle|The blue latch. Turn it twice."],
			["free","Release Duchess Dazzle",W.dune(0,-15),"Dazzle|Panic! I thought I’d never see you again. The pilots are still out there."],
			["stone","Take the keystone from the nest",W.dune(0,0),"Dazzle|Set it against the Scroll. Only the right pieces will glow."],
			["exit","Meet the convoy at the breach",W.dune(-16,10),"Snap|Everybody together. Nobody walks back alone."]]
		5: return [
			["talk","Rally the rescue party",W.trail(-141),"Dina-Mite|I’ve got the heavy end. Lead on."],
			["swarm","Protect the convoy",W.trail(-95),"Dazzle|There’s a matching stone under every building.",7],
			["search","Light the first survey post",W.trail(-55),"Snap|I can see the tower lights from here."],
			["swarm","Reopen the gate road",W.trail(-14),"Panic|Hear those hammers? Somebody’s already rebuilding.",8],
			["search","Recover the surveyor’s tools",W.trail(52),"Dina-Mite|Nina and Tim flew those pods. They’re circling back."],
			["swarm","Defend the keystone",W.trail(98),"Dazzle|The seam is clear. Up the cord!",8],
			["exit","Climb back to Toy City",W.trail(148),"Snap|They saved the fire station!"]]
		6: return [
			["talk","Check the rebuilding plan",Vector3(-9,0,0),"Gus|One building standing. Use the Scroll to match each foundation."],
			["repair","Rebuild the apartments",Vector3(-18,0,10),"Panic|That blue window was our kitchen.","apartments"],
			["repair","Raise the hotel",Vector3(14,0,12),"Snap|Look up. Two inbound!","hotel"],
			["duo","Eliminate Nitro Nina and Turbo Tim",Vector3(0,0,8),"Dazzle|The sky’s clear. We can finish this."],
			["repair","Reopen the department store",Vector3(12,0,0),"Gus|I’ll put the first kettle on.","store"],
			["repair","Restore the town hall",Vector3(0,0,-12),"Panic|I saved a seat for you by the fountain.","townhall"],
			["exit","Return the keystone to the plaza",Vector3(0,0,4),"Dazzle|Leave the road to Brookhollow open. They’re family now."]]
		# Epilogue: the festival that folded the Lantern Library's lanterns. Lamps were landing signals for the
		# pods in the Bedroom market, so a hill full of lanterns is exactly what the last shell is waiting for.
		_: return [
			["talk","Meet Bolt at the fountain",lantern(Vector3(0,0,4.6)),"Bolt|Every lantern in my library was folded here. Tonight Lantern Hills lights them for everyone the shower took."],
			["talk","Find Dazzle by the Tea House",lantern(Vector3(-12,0,-1.5)),"Dazzle|The Scroll found one more shell. It came down behind the North Shrine, and it hasn’t opened."],
			["search","Check the lanterns on the north steps",lantern(Vector3(0,0,-12)),"Snap|The paper’s been chewed from the inside. Something is nesting in them."],
			["swarm","Clear the hatchlings from the north approach",lantern(Vector3(0,0,-15)),"Panic|They go wherever the light is. Just like the pods in the market.",5],
			["loot","Open the prize stall crate",lantern(Vector3(8,0,5)),"Stallkeeper|First prize: a yo-yo. Throw it hard and it comes back to you.","yoyo"],
			["search","Climb to the North Shrine",lantern(Vector3(0,0,-21)),"Dazzle|It’s under the sanctuary floor. It isn’t a nest. It’s a beacon, and every lantern we light tells them where to land."],
			["battle","Hold the North Shrine against the landing party",lantern(Vector3(0,0,-21)),"Dina-Mite|That’s the last of them. Now turn their beacon around.",6],
			["search","Reverse the beacon with the Truth Scroll",lantern(Vector3(0,0,-22.5)),"Bolt|Printed backwards, the ink says the opposite. Every light on this hill now says: this place is looked after."],
			["swarm","Clear the south approach for the procession",lantern(Vector3(0,0,14)),"Panic|Everyone’s coming up the hill. Gus, Dina, the whole of Brookhollow. Look at them.",6],
			["exit","Light the first lantern at the South Shrine",lantern(Vector3(0,0,21.5)),"Panic|For everyone who didn’t make it back. And for everyone who did."]]
