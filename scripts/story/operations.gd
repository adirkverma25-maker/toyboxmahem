extends RefCounted
## Operations take place before the indicated original objective. The original beat
## numbers remain stable for saved games, boss triggers and chapter selection.
const W = preload("res://scripts/story/world.gd")
const J = preload("res://scripts/story/journey.gd")
# Chapter, beat, title, radio, assignments, first waypoint, result. Chapter -1 = retired (chapters 2-4 are
# journeys now; their generic missions repeated other chapters). Entries stay so saved indices keep meaning.
# R relay, E escort, D defense, S salvage, M meteor front, H hunt, P purge, X extraction.
const LIST := [
	[1,3,"Black box","You|The patrol radio is intact. If I can find the other pieces, maybe Panic will hear me.","SCH",0,"You|That’s her whistle. Three short notes. She’s alive."],
	[1,4,"The broken seam","Panic|The seam ripped open when we landed. There are people down there. Take the stretcher.","MKX",1,"Child|The scary things don’t like the sound of your radio."],
	[1,5,"An empty shell","Snap|Get a sample before the shell dissolves. Those things are stripping it for fuel.","PVS",2,"Snap|That isn’t rock. Look at the hinges on it."],
	[1,6,"The last switchback","Panic|My headlights are still blinking in the trees. Bring the battery. We’ll need it to get through.","MLH",3,"Panic|I’m looking right at your light. Come to the gate."],
	[1,9,"The crown signal","Panic|Dazzle always put a tiny radio inside her crown. We used to talk after lights out.","RBP",4,"Dazzle|Panic? Can you hear me? It’s dark in here."],
	[1,10,"Passage for twelve","Snap|The walking wounded have caught up. Break a path for them. I’ll take the rear.","KEX",5,"Snap|Twelve out of twelve. I owe you dinner."],
	[-1,2,"The mill goes quiet","Gus|The village pump runs off that wheel. I need a belt, two bearings and someone watching my back.","SBD",0,"Gus|Water’s running again. You’ve got a bed above the mill whenever you need one."],
	[-1,2,"A roof for the fallen","Panic|There’s a second shower moving in. The inn won’t hold everyone. Let’s open the chapel.","ELX",1,"Innkeeper|They’re asleep in the pews. We’ll keep the candles lit."],
	[-1,3,"The missing courier","Archivist|Our courier rode out with the only copy of the index. Her last call came from the brook.","RHK",2,"Courier|Take the index. Look under places that no longer exist."],
	[-1,3,"Ash in the water","Gus|The brook is running uphill. Whatever fell in the water is pulling the whole stream towards it.","PVM",3,"Gus|Look at the sand in the filter. That came from the other side of the room."],
	[-1,3,"Borrowed voices","Snap|Something is repeating our evacuation orders backwards. Follow the echo and cut its uplink.","RCP",4,"Snap|I pulled a second voice from the recording. It’s Tim."],
	[-1,4,"The unwritten atlas","Bolt|The ink only takes a print of places you’ve protected. Take the press around the village.","EBM",5,"Bolt|See the silver line on the paper? That’s the way to your ship."],
	[-1,9,"No safe harbor","Gus|We’ve got the parts. The pilots spotted the skiff, though. Get the dock crew under cover.","DCX",3,"Gus|The river’s clear. Give me a hand fitting those motors."],
	[-1,1,"Market day","Dina-Mite|The sirens are on backup power. Get a warning to every stall before the next drop.","MVS",0,"Dina-Mite|All three vendors answered. We’ll need to go get them."],
	[-1,3,"Behind the bookcase","Vendor|The little ones crawled under the shelves. Can you keep those searchlights off them?","HKX",1,"Bookseller|I have them. One of them’s even managed to bring her book."],
	[-1,5,"A hundred little lights","Snap|Every lamp in the market is a landing signal. Reverse the polarity and we can blind their pilots.","SBP",2,"Dina-Mite|They’re coming down sideways. Take the rug!"],
	[-1,1,"The buried camp","Dazzle|Our camp sank into the sand. The old rescue winch still works if you can get it power.","SLM",0,"Dazzle|The Warden’s waking up. Don’t stand still."],
	[-1,2,"Locks beneath the dunes","Snap|Three separate locks, all powered by the same nest. Give me a clear line to the cage.","PCH",1,"Dazzle|I can move the latch from my side now."],
	[-1,4,"Glass tide","Dazzle|The stone is drawing them back. Stay ahead of the glass storm and get us out.","MKX",2,"Panic|Keep talking to me. I just want to hear your voice."],
	[5,1,"An extra pair of hands","Dina-Mite|The wheel on the supply cart is split. We’ll have to move the stone in short runs.","ESV",5,"Dina-Mite|That’ll hold. Don’t tell Gus what we used for a wheel."],
	[5,2,"The dark crossing","Snap|Lights out. Track the sentries by their engines and bring the convoy across in pairs.","HLX",4,"Snap|Everyone’s on this side of the gate."],
	[5,5,"Up the cord","Dazzle|I can see the edge of the table. We’ll need a powered line to haul the stone up.","PBM",1,"Gus|Sending down a hook now. Mind your fingers."],
	[6,1,"The first foundation","Gus|The fire crew got the pumps working. Lay the service lines before we put the walls back.","SVD",0,"Gus|Power and water. All we need now is a roof."],
	[6,4,"The cleanup crew","Panic|The pilots are gone. Those last pods are still armed. Get the street clear for the builders.","PCH",2,"Dazzle|All clear. Let’s put this place back together."],
	[3,0,"The crossing","Panic|Mind the downdraft!","FF",0,"Dina-Mite|Touchdown. Good flying. Meet me on the rug."],
	[2,14,"Ink and copper","Bolt|The lenses line up once per turn. Match the ink and stamp when the needle reaches gold.","TT",0,"Bolt|Two impressions. Now bind the sheets and the ink will show you the way."],
	[6,3,"Under the flight path","Snap|Nina’s marked two generators. Shoot down the red warheads before they hit. I’ll get the crews inside.","AA",0,"Panic|The lights stayed on. Look up. They’re coming down here themselves."],
	# Set pieces: each is played once in the whole story. Keep new missions at the END (saves use the index).
	[1,3,"The sleeping brood","Snap|There’s a nest asleep across the path. Keep out of the red light and don’t shoot near it.","Q",0,"You|Past them. Not one of them stirred."],
	[2,15,"The night raid","Gus|They’re coming for the village tonight. Build turrets on the three pads, then hold the pump.","G",0,"Gus|Not one of them got past the pump. Tea’s on."],
	[3,14,"Stop, thief!","Panic|A pod just grabbed the medic’s kit and ran. Don’t let it get away!","Z",0,"Medic|My kit! It even left the bandages."],
	[4,15,"The burrow caves in","Dazzle|The whole nest is coming down! Run for the lights and don’t look back!","W",0,"Snap|Everybody out? Everybody out."],
	[5,3,"The keystone run","Dina-Mite|The cart’s finished. Carry the stone yourself. You can’t shoot without dropping it.","U",0,"Dina-Mite|You carried that the whole way? Show off."],
	[6,5,"The mothership","Snap|Something huge just came out of the clouds. Hit the red cores underneath!","O",0,"Dazzle|It’s going down! Everybody, cover!"],
	[7,4,"The shooting gallery","Dazzle|First to fifteen ducks wins the prize. I won’t go easy on you.","Y",0,"Dazzle|Fine. You win the prize. Rematch tomorrow."],
]
const NAMES := {"A":"Intercept the warheads","T":"Print the atlas","F":"Fly the skiff","C":"Reconstruct the code","K":"Stabilize the survivors","V":"Dodge the laser grid","B":"Repair the switchboard","L":"Map the route","R":"Chase the radio signal","E":"Guide the crawler","D":"Protect the generator","S":"Fuel the refinery","M":"Survive the front","H":"Hunt the gold scouts","P":"Cut out the nests","X":"Cover the evacuation","Q":"Sneak past the sleeping brood","G":"Defend the village","Z":"Chase down the thief","W":"Outrun the cave-in","U":"Carry the keystone","O":"Bring down the mothership","Y":"Win the shooting gallery"}
const WOODS := [[110,95,82,104,88],[83,71,60,78,65],[58,47,35,53,43],[35,19,7,29,12],[-5,-22,-40,-15,-31],[-94,-117,-143,-127,-105]]
const TOWN := [[-8,5],[-9,-2],[0,-1],[8,0],[14,2],[18,8],[10,16],[3,12],[-5,8],[-10,4],[-17,3],[-16,-16],[-6,-17],[0,-26],[8,-16],[19,-14],[19,-4]]
const RUG := [[-6,1],[-2,-3],[4,0],[7,6],[1,7],[-5,6],[0,0],[6,-3]]
const CITY := [[-10,8],[-10,-6],[-7,-10],[7,-9],[11,-1],[10,8],[4,11],[-7,10]]

static func entries(chapter: int,beat: int) -> Array:
	var result := []
	for i in LIST.size():
		if LIST[i][0]==chapter and LIST[i][1]==beat:
			result.append(i)
	return result

static func location(index: int,stage: int) -> Vector3:
	var spec: Array=LIST[index]
	match spec[4]:
		"Q": return W.trail(108-stage*3.5,2.0 if stage%2 else -2.0)
		"U": return W.trail(-10+stage*9,1.2 if stage%2 else -1.2)
		"W": return W.dune([0,9,10,2,-6,-12,-19,-15][stage],[-4,-1,8,13,6,-2,3,10][stage])
		"G": return J.valley(Vector3(-7.6,0,-1.4))  # the village pump beside the well (not on the bridge)
		"Z": return Vector3(RUG[0][0],0,RUG[0][1])
		"O": return Vector3(0,0,-2)
		"Y": return J.lantern(Vector3(0,0,9.5))
	if spec[4]=="AA": return [Vector3(-10,0,-6),Vector3(10,0,8)][stage]
	if spec[4]=="TT": return J.LIBRARY+Vector3(0,0,1.8)
	if spec[4]=="FF": return Vector3(310,68,0)
	var section: int=spec[5]
	if stage>=3: stage-=1
	match spec[0]:
		1,5:
			var z: float=WOODS[section][stage%5]
			return W.trail(z,1.35 if stage%2 else -1.35)
		4:
			var angle := (section*2.1+stage*2.4)
			return W.dune(8*cos(angle),8*sin(angle))
	var path: Array=TOWN if spec[0]==2 else (RUG if spec[0]==3 else CITY)
	var p: Array=path[(stage+section*3)%path.size()]
	return J.valley(Vector3(p[0],0,p[1])) if spec[0]==2 else Vector3(p[0],0,p[1])

static func duration(_index: int,mode: String) -> float:
	if mode=="A": return 10.0
	if mode=="T": return 18.0
	if mode=="F": return 120.0
	if mode=="G": return 55.0
	if mode in ["Q","Z","W","U","O","Y"]: return 100.0
	return 100.0+{"R":-8,"E":4,"D":12,"S":0,"M":-6,"H":-4,"P":-2,"X":8,"C":0,"B":0,"K":0,"L":8,"V":0}[mode]
