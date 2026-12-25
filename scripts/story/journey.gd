extends RefCounted
const W = preload("res://scripts/story/world.gd")
const Lantern = preload("res://scripts/world/arena_lantern.gd")
const Jn = preload("res://scripts/story/journeys.gd")
const BOOK := [
	{"TITLE":"Thirty seconds","COINS":25,"map":"toycity","hour":18.8,"weather":"stormy","badge":"three_knocks"},
	{"TITLE":"Into the pile","COINS":75,"map":"valley","hour":9.5,"weather":"sunny","badge":"cheap_seats"},
	{"TITLE":"The Lantern Library","COINS":75,"map":"valley","hour":16.5,"weather":"fall","badge":"take_two"},
	{"TITLE":"All hands","COINS":75,"map":"bedroom","hour":17.3,"weather":"sunny","badge":"express_service"},
	{"TITLE":"Under the sand","COINS":75,"map":"valley","hour":17.1,"weather":"sunny","badge":"counterweight"},
	{"TITLE":"The long way home","COINS":75,"map":"valley","hour":15.8,"weather":"sunny","badge":"every_single_one"},
	{"TITLE":"Raise the city","COINS":100,"map":"toycity","hour":8.4,"weather":"sunny","badge":"house_lights"},
	{"TITLE":"The Lantern Festival","COINS":75,"map":"lantern","hour":17.6,"weather":"sunny","badge":"lantern_lights"},
	{"TITLE":"The False City","COINS":100,"map":"rome","hour":9.6,"weather":"sunny","badge":"false_city"},
	{"TITLE":"First Snow","COINS":150,"map":"toycity","hour":16.6,"weather":"snowy","badge":"first_snow"},
	{"TITLE":"The Recall","COINS":150,"map":"toycity","hour":8.2,"weather":"fall","badge":"the_recall"},
	{"TITLE":"The Rug War","COINS":150,"map":"bedroom","hour":14.5,"weather":"sunny","badge":"rug_war"},
	{"TITLE":"Scorched Valley","COINS":200,"map":"valley","hour":12.6,"weather":"stormy","badge":"scorched_valley"},
	{"TITLE":"Return to Sender","COINS":300,"map":"toycity","hour":21.0,"weather":"stormy","badge":"return_to_sender"},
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
	return [Vector3(0,0,11),W.trail(146),Vector3(-8,0,7),Vector3(2,0,10),W.dune(0,18),W.trail(-146),Vector3(0,0,12),Vector3(0,0,9),Vector3(0,0,11),Vector3(0,0,11),Vector3(0,0,10),Vector3(-9,0,9.5),Vector3(5,0,14),Vector3(0,0,11)][i]

## Each entry has a verb, player-facing goal, location, completion dialogue and optional payload.
static func route(i: int) -> Array:
	if i>=10: return preload("res://scripts/story/endgame.gd").route(i)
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
			["search","Recover the torn map",W.trail(-93),"Panic|The library is marked in her handwriting."],
			["exit","Enter Brookhollow",W.trail(-149),"Panic|See that light? That’s home for now."]]
		# Chapters 2-4 are journeys (journeys.gd): an event in town, downtime, an excursion, downtime, a second
		# excursion, downtime, and a last event in town. Missions in operations.gd still run before their beat.
		2: return [
			["talk","Meet the evacuees by the well",Vector3(-5.7,0,1.4),"Snap|Those weren’t rocks. The meteor shells split on impact. Alien troops came out."],
			["swarm","Drive the shell troops out of the square",valley(Vector3(-2,0,8)),"Snap|That’s the lot. Gus will want to hear about this.",{"kinds":["hatchling","hatchling","hatchling","stalker","stalker","trooper"]}],
			["talk","Hear the millwright’s account",Vector3(-10,0,-3),"Gus|Bolt at the library will know which book. Go and see him."],
			["talk","Enter the Lantern Library",LIBRARY+Vector3(0,0,1.6),"Bolt|Star ink and the archive seal. Bring me both."],
			["hub","Downtime in Brookhollow",valley(Vector3(19,0,-4)),"",{"stage":1,"site":0,"sign":"EAST ROAD  ·  CRATER","to":Jn.arrive(2,0),"travel":"The east road|An hour out of Brookhollow, where the shell came down."}],
			["patrol","Cross the scorched meadow",Jn.at(2,0,0,9),"You|There it is. Split open like an egg.",{"arrive":true,"ambush":[[0.3,["stalker","stalker","hatchling"]],[0.7,["trooper","spitter"]]],"lines":[[0.1,"You|The grass is still warm."],[0.55,"You|Clicking in the smoke. Here they come."]]}],
			["siphon","Draw star ink from the shell",Jn.at(2,0,0,-8),"You|Three jars. Now something’s climbing out.",{"vents":[Jn.at(2,0,-5,-6),Jn.at(2,0,5,-11),Jn.at(2,0,0,-1.5)],"waves":[["spitter","hatchling","hatchling"],["stalker","stalker","spitter"],["trooper","trooper"]]}],
			["swarm","Bring down the shell’s guard",Jn.at(2,0,0,-3),"You|That was its guard. Let’s get this ink home.",{"kinds":["brute","spitter"],"ring":7.0}],
			["return","Carry the ink back to Brookhollow",Jn.arrive(2,0)+Vector3(3.8,0,0.8),"Bolt|Star ink! It’s wriggling. Lovely. Now the seal.",{"to":valley(Vector3(17,0,-3)),"brass":45,"flag":"ink","travel":"Brookhollow|Home before the ink stops wriggling."}],
			["hub","Downtime in Brookhollow",valley(Vector3(-17,0,3)),"",{"stage":2,"site":1,"sign":"WEST ROAD  ·  HOLLOW QUARRY","to":Jn.arrive(2,1),"travel":"The west road|Hollow Quarry. Old Fennick dug here for forty years."}],
			["patrol","Go down the quarry road",Jn.at(2,1,0,11),"Radio|Gus here. Use the old detector in your pack. It hums near brass.",{"arrive":true,"ambush":[[0.35,["trooper","stalker","stalker"]],[0.8,["spitter","hatchling","hatchling"]]],"lines":[[0.1,"You|Terraces all the way down."],[0.6,"You|Movement on the ledges!"]]}],
			["detect","Find the archivist’s buried seal",Jn.at(2,1,0,-4),"You|Fennick’s seal. It’s warm, like somebody just let go of it.",{"spots":[Jn.at(2,1,-7,-3),Jn.at(2,1,11,-10),Jn.at(2,1,0,-15.6)],
				"waves":[["hatchling","hatchling","stalker"],["trooper","trooper","stalker"],["brute","trooper"]],
				"finds":["You|A lantern. Fennick’s? The paper’s still folded inside.","You|A letter: “Dig where the ground hums loudest. — F.” Thanks, Fennick.","You|The archive seal! And… something big heard me dig it up."]}],
			["return","Bring the seal home",Jn.arrive(2,1)+Vector3(3.8,0,0.8),"Bolt|Fennick’s own seal. Come to the library when you’re ready. We bind tonight.",{"to":valley(Vector3(-15,0,3)),"brass":45,"flag":"seal","travel":"Brookhollow|The seal is warm in your pocket all the way home."}],
			["hub","Downtime in Brookhollow",LIBRARY+Vector3(0,0,1.6),"",{"stage":3,"leave":"Bind the Scroll with Bolt"}],
			["scroll","Bind the Truth Scroll",LIBRARY,"Bolt|There. Turn it towards the water. That wreck wasn’t on the map before."],
			["build","Assemble the skiff",valley(FERRY+Vector3(-3,0,0)),"Snap|The Bedroom is taking refugees. The next wave is heading straight for them."],
			["sail","Set sail for the Bedroom",valley(FERRY+Vector3(-3,0,3)),"Panic|Cast off!"]]
		3: return [
			["talk","Warn the market watch",Vector3(1,0,4),"Dina-Mite|If you can hold the rug, I can get everyone under cover."],
			["battle","Stop the first boarding party",Vector3(1,0,1),"Snap|Raiders down. The fruit stall!",4],
			["rescue","Get the fruit seller to cover",STALLS[0]+Vector3(0,0,2),"Captain Click|You came for me!","captainClick"],
			["hub","Downtime in the market",Vector3(-9,0,9.5),"",{"stage":1,"site":0,"sign":"UNDER THE BED","to":Jn.arrive(3,0),"travel":"Under the bed|Nobody has swept here since the toys were new."}],
			["whistle","Find the bookseller’s three children",Jn.at(3,0,0,-8),"You|All three. Dusty, but fine.",{"arrive":true,"spots":[Jn.at(3,0,-16,-12),Jn.at(3,0,14,-17),Jn.at(3,0,2,-26)],"waves":[["stalker","stalker"],["hatchling","hatchling","hatchling","spitter"],["trooper","stalker","stalker"]]}],
			["swarm","Break out past the nest by the slats",Jn.at(3,0,0,6),"You|Come on, you three. Home.",{"kinds":["spitter","spitter","stalker","hatchling","hatchling","hatchling"]}],
			["return","Take the children home",Jn.arrive(3,0)+Vector3(3.8,0,0.8),"Bookseller|My babies! You’re filthy! I’m so happy!",{"to":Vector3(-7,0,7),"kids":Vector3(-10,0,6),"brass":45,"flag":"kids","travel":"The market|Three small, dusty, very proud children."}],
			["hub","Downtime in the market",Vector3(9,0,9),"",{"stage":2,"site":1,"sign":"TOY CHEST","to":Jn.arrive(3,1),"travel":"The toy chest|The lid’s propped open with a ruler. The ruler is holding. For now."}],
			["search","Climb the block tower to the latch",Jn.at(3,1,-9,-13.4,7.0),"You|The latch is stiff… there! Uh oh. Something heard that.",{"arrive":true}],
			["swarm","Fight off what lives in the chest",Jn.at(3,1,3,-10),"You|That’s what lived in here. Now the hatch.",{"kinds":["brute","trooper","trooper","hatchling","hatchling"],"ring":4.5}],
			["search","Open the tunnel hatch",Jn.at(3,1,8,-10),"You|Sand is blowing up from below. That’s the way to the Sandpit."],
			["return","Back to the market",Jn.arrive(3,1)+Vector3(3.8,0,0.8),"Dina-Mite|The tunnel’s open? Then there’s one thing left: the lamps.",{"to":Vector3(7,0,7),"brass":45,"flag":"hatch","travel":"The market|The hatch is open. Somewhere below it, sand."}],
			["hub","Downtime in the market",Vector3(1,0,4),"",{"stage":3,"leave":"Tell Dina-Mite you’re ready"}],
			["lamps","Put out the landing lights",Vector3(0,0,0),"Dina-Mite|Lights out. Rug’s dark.",{"lamps":[Vector3(-6,0,-1),Vector3(6,0,-3),Vector3(7,0,6),Vector3(-5,0,5)],"time":36.0}],
			["battle","Break the alien vanguard",Vector3(1,0,1),"Dina-Mite|The Scroll shows a tunnel to the Sandpit under the toy chest.",7],
			["exit","Take the tunnel to the Sandpit",Vector3(9,0,9),"Panic|Dazzle’s signal is right under us."]]
		4: return [
			["search","Read the tracks in the dunes",W.dune(0,12),"Dazzle|I can hear you! It only opens its shell after it strikes."],
			["warden","Defeat the burrowing Warden",W.dune(0,0),"Dazzle|The blue latch. Turn it twice."],
			["free","Release Duchess Dazzle",W.dune(0,-15),"Dazzle|Panic! I thought I’d never see you again. The pilots are still out there."],
			["hub","Downtime at the cage camp",W.dune(-16,10),"",{"stage":1,"site":0,"sign":"THE GLASS FLATS","to":Jn.arrive(4,0),"travel":"The glass flats|Sand that got too hot and forgot how to be sand."}],
			["storm","Cross the glass flats to the scout wreck",Jn.at(4,0,0,-18),"You|Made it. The wreck’s right there.",{"arrive":true,"every":10.0}],
			["search","Pull the nav core from the wreck",Jn.at(4,0,0,-19.6),"You|The nav core. Still warm. Movement! Its crew is out there!"],
			["swarm","Fight off the scout’s crew",Jn.at(4,0,0,-12),"You|Crew’s down. Back to the Sandpit.",{"kinds":["trooper","trooper","stalker","stalker","spitter"]}],
			["return","Back to the Sandpit",Jn.arrive(4,0)+Vector3(3.8,0,0.8),"Dazzle|The core shows the old sandcastle. That’s where they took the keystone.",{"to":W.dune(-13,8),"brass":45,"flag":"core","travel":"The Sandpit|The core blinks all the way home, pointing at a castle."}],
			["hub","Downtime at the cage camp",W.dune(16,10),"",{"stage":2,"site":1,"sign":"THE OLD SANDCASTLE","to":Jn.arrive(4,1),"travel":"The old sandcastle|A child built it a hundred years ago. The pilots moved in."}],
			["anchors","Drop the drawbridge",Jn.at(4,1,0,10),"You|Bridge down! Troopers in the courtyard.",{"arrive":true,"anchors":[Jn.at(4,1,-1.9,3.7,3.4),Jn.at(4,1,1.9,3.7,3.4)]}],
			["swarm","Storm the courtyard",Jn.at(4,1,0,-6),"You|Courtyard’s clear. The keep.",{"kinds":["trooper","trooper","spitter","stalker","hatchling","hatchling"],"ring":5.0}],
			["stone","Take the keystone from the keep",Jn.at(4,1,0,-11),"You|The keystone. It’s humming."],
			["return","Back to the Sandpit",Jn.arrive(4,1)+Vector3(3.8,0,0.8),"Dazzle|You got it! Now everything down here knows we’ve got it.",{"to":W.dune(13,8),"brass":45,"travel":"The Sandpit|The keystone hums the whole way back. Everything under the sand hears it."}],
			["hub","Downtime at the cage camp",W.dune(-1.5,-12),"",{"stage":3,"leave":"Tell Dazzle you’re ready"}],
			["swarm","Hold the camp against the brood",W.dune(0,-4),"Dazzle|That’s the last of them… no. The ground’s shaking.",{"kinds":["brute","trooper","trooper","stalker","stalker","spitter","hatchling","hatchling"]}],
			["exit","Meet the convoy at the breach",W.dune(-16,10),"Snap|Everybody together. Nobody walks back alone."]]
		5: return [
			["talk","Rally the rescue party",W.trail(-141),"Dina-Mite|I’ve got the heavy end. Lead on."],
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
			["repair","Restore the town hall",Vector3(0,0,-12),"Panic|I saved a seat for you by the fountain.","townhall"],
			["exit","Return the keystone to the plaza",Vector3(0,0,4),"Dazzle|Leave the road to Brookhollow open. They’re family now."]]
		# The reversed beacon said "this place is looked after". The lost ones who followed it never arrived: a
		# projector on the film set is showing them a Toy City that isn't there.
		8: return [
			["talk","Find whoever runs this place",Vector3(-6,0,9),"Marlow|You’re not on my call sheet."],
			["swarm","Clear the ushers out of the forum",Vector3(0,0,-9),"Marlow|Those were not my ushers.",{"kinds":["trooper","trooper","stalker","stalker","hatchling","hatchling","hatchling"]}],
			["talk","Ask the projectionist what went wrong",Vector3(-4,0,-9),"Flicker|It’s showing them home."],
			["hub","Downtime on the set",Vector3(-11,0,-9),"",{"stage":1,"site":0,"sign":"WEST ROAD  ·  BACKLOT","to":Jn.arrive(8,0),"travel":"The backlot|Painted streets. Painted doors. Somebody left the lights on."}],
			["beams","Cross the backlot unseen",Jn.at(8,0,0,2.4),"You|Through. Nobody saw a thing.",{"arrive":true,
				"towers":[Jn.at(8,0,-13,19,9.0),Jn.at(8,0,13,14,9.0),Jn.at(8,0,-13,9,9.0),Jn.at(8,0,13,5,9.0)],
				"paths":[[Jn.at(8,0,-9,19.5),Jn.at(8,0,9,18.5),7.0,0.0],[Jn.at(8,0,10,15.5),Jn.at(8,0,-9,15),8.0,1.2],[Jn.at(8,0,-9,10.5),Jn.at(8,0,9,9.5),6.5,2.4],[Jn.at(8,0,7,6),Jn.at(8,0,-7,6),5.5,0.6]]}],
			["mirrors","Turn the light on the big screen",Jn.at(8,0,-10,-4),"You|There’s nothing behind it. Just sky.",{
				"source":Jn.at(8,0,-17.4,-4),"mirrors":[Jn.at(8,0,-10,-4),Jn.at(8,0,-4,-10),Jn.at(8,0,8,-10),Jn.at(8,0,8,-18)],"screen":Jn.at(8,0,-1.4,-27.4),
				"waves":[["stalker","stalker"],["trooper","spitter"],["trooper","trooper","hatchling","hatchling"],["brute","stalker","stalker"]]}],
			["return","Back to the forum",Jn.arrive(8,0)+Vector3(3.8,0,0.8),"Flicker|The light on the road just went out. They’ve stopped coming.",{"to":Vector3(-11,0,-6),"brass":50,"flag":"screen","travel":"Restored Reels|Behind you, the picture is still smoking."}],
			["hub","Downtime on the set",Vector3(12,0,-10),"",{"stage":2,"site":1,"sign":"EAST ROAD  ·  SOUNDSTAGE","to":Jn.arrive(8,1),"travel":"The soundstage|A red light over the door says QUIET PLEASE."}],
			["takes","Survive the director’s three takes",Jn.at(8,1,0,2),"Loudspeaker|CUT. PRINT IT. DOORS.",{"arrive":true,
				"waves":[["hatchling","hatchling","hatchling","hatchling","stalker","stalker"],["trooper","trooper","trooper","spitter"],["brute","stalker","stalker","stalker"]]}],
			["loot","Open the prop boxes",Jn.at(8,1,2,-13.6),"Lost toy|Is this Toy City? The picture said it was Toy City.","slipstream"],
			["return","Lead them out",Jn.arrive(8,1)+Vector3(3.8,0,0.4),"Marlow|Forty toys. That’s everybody.",{"to":Vector3(12,0,-6),"brass":50,"flag":"cast","travel":"Restored Reels|Forty toys, forty suitcases, one very long queue for tea."}],
			["hub","Downtime on the set",Vector3(0,0,-9),"",{"stage":3,"leave":"Go and sort out the Dazzles"}],
			["lineup","Work out which Dazzle is real",Vector3(-3,0,-9.4),"Dazzle|Thirty-one days. Three notes. Middle of the square. Thank you.",{
				"spots":[Vector3(-9,0,-9.6),Vector3(-5.5,0,-9.6),Vector3(-2,0,-9.6),Vector3(1.6,0,-9.6)],"answers":[
				{"real":true,"lines":["You|Tell me something only Dazzle would know.","Dazzle|Thirty-one days in a cage. Three notes, over and over, so Panic would know it was me.","Dazzle|And if one more toy says the fountain goes by the hotel, I’ll scream. Middle. Of. The square."]},
				{"tell":"She was in that cage thirty-one days, not thirteen.","lines":["You|Tell me something only Dazzle would know.","Dazzle|Thirteen days in a cage. Three notes, over and over, so Panic would know it was me.","Dazzle|And the fountain belongs in the middle of the square. Obviously."]},
				{"tell":"It’s three notes. Never four.","lines":["You|Tell me something only Dazzle would know.","Dazzle|Thirty-one days in a cage. I hummed the same four notes, so Panic would know it was me.","Dazzle|And the fountain belongs in the middle of the square. Everybody knows that."]},
				{"tell":"She’d never put the fountain by the hotel.","lines":["You|Tell me something only Dazzle would know.","Dazzle|Thirty-one days in a cage. Three notes, over and over, so Panic would know it was me.","Dazzle|And I still say the fountain should go by the hotel. With benches."]}]}],
			["search","Thread the last reel",Vector3(-4,0,-9),"Flicker|This isn’t a film. This is now."]]
		# The finale. What sent the shells wanted the lights all along.
		9: return [
			["talk","Meet Gus in the plaza",Vector3(0,0,-9),"Gus|First snow. And every lamp on the south road’s gone out."],
			["talk","Question Nina and Tim",Vector3(-10,0,7.5),"Nina|It’s called the Lamplighter. It eats light."],
			["swarm","Stop the snuffers in the high street",Vector3(0,0,8),"Snap|They weren’t after us. They were after the lamps.",{"kinds":["trooper","trooper","trooper","stalker","stalker","spitter"]}],
			["hub","Downtime in Toy City",Vector3(-12,0,-10),"",{"stage":1,"site":0,"sign":"LADDER  ·  WINDOW SILL","to":Jn.arrive(9,0),"travel":"The window sill|Forty rungs up. The glass is singing."}],
			["candles","Light the way along the sill",Jn.at(9,0,0,-23),"You|There. It’s tiny. It’s still burning.",{"arrive":true,
				"candles":[Jn.at(9,0,-4,17),Jn.at(9,0,6,8),Jn.at(9,0,-6,-1),Jn.at(9,0,6,-10),Jn.at(9,0,-3,-19)],
				"waves":[[],["stalker","stalker"],["trooper","trooper"],["spitter","stalker","stalker"],["brute","trooper"]]}],
			["search","Take the winter flame",Jn.at(9,0,0,-23.6),"You|Got you. Stay lit."],
			["return","Carry the flame home",Jn.arrive(9,0)+Vector3(3.8,0,0.8),"Dazzle|Give it here. I’ll keep the wind off it.",{"to":Vector3(-10,0,-10),"brass":55,"flag":"flame","travel":"Toy City|You walk the whole way down with your hands cupped."}],
			["hub","Downtime in Toy City",Vector3(12,0,-6),"",{"stage":2,"site":1,"sign":"STAIRS  ·  ATTIC","to":Jn.arrive(9,1),"travel":"The attic|Dust, boxes, and a lot of painted eyes."}],
			["dolls","Find three glass keys",Jn.at(9,1,0,8),"You|Three. And they’ve stopped. They’ve all stopped.",{"arrive":true,
				"keys":[Jn.at(9,1,-17,7),Jn.at(9,1,17,-1),Jn.at(9,1,-15,-16)],"dolls":[Jn.at(9,1,-7,3),Jn.at(9,1,9,7),Jn.at(9,1,13,-11),Jn.at(9,1,-5,-13)]}],
			["loot","Open the chest under the window",Jn.at(9,1,0,-20.4),"You|A glass star. And somebody’s clockwork blaster.","clockwork"],
			["return","Bring the star down",Jn.arrive(9,1)+Vector3(3.8,0,0.4),"Gus|That’ll throw a beam to the moon. Give me an hour.",{"to":Vector3(10,0,-6),"brass":55,"flag":"star","travel":"Toy City|Behind you, very quietly, a nutcracker salutes."}],
			["hub","Downtime in Toy City",Vector3(0,0,-9),"",{"stage":3,"leave":"Tell Gus to light it"}],
			["swarm","Hold the plaza",Vector3(0,0,8),"Panic|The street lamps are going out. One at a time.",{"kinds":["trooper","trooper","trooper","trooper","stalker","stalker","spitter","brute"],"ring":10.0}],
			["lamplighter","Put out the Lamplighter",Vector3(1,0,1),"Nina|…It’s out. It’s actually out.",{"braziers":[Vector3(-9,0,-5),Vector3(9,0,6),Vector3(-7,0,10)],"wave":["stalker","stalker"]}],
			["exit","Light the star",Vector3(0,0,-9),"Dazzle|Everybody ready? Let them see us from the moon."]]
		# The festival that folded the Lantern Library's lanterns. Lamps were landing signals for the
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
			["exit","Light the first lantern at the South Shrine",lantern(Vector3(0,0,21.5)),"Panic|For everyone who didn’t make it back. And for everyone who did."]]
