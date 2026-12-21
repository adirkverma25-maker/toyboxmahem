extends RefCounted
## Operations take place before the indicated original objective. The original beat
## numbers remain stable for saved games, boss triggers and chapter selection.
const W = preload("res://scripts/story/world.gd")
const J = preload("res://scripts/story/journey.gd")
# Chapter, beat, title, radio, assignments, first waypoint, result.
# One stage each: no task is ever played twice.
# R relay, E escort, D defense, S salvage, M meteor front, H hunt, P purge, X extraction.
const LIST := [
	[1,3,"Her radio","You|That’s Panic’s radio, somewhere in the trees. It keeps drifting. Stay with it.","R",0,"You|That’s her whistle. Three short notes. She’s alive."],
	[1,6,"The last switchback","Panic|The sky’s still dropping pieces of the shower. Get through it to my headlights.","M",3,"Panic|I’m looking right at your light. Come to the gate."],
	[2,2,"The mill goes quiet","Gus|The village pump runs off that wheel. Keep the leeches off it while it spins up.","D",0,"Gus|Water’s running again. You’ve got a bed above the mill whenever you need one."],
	[2,3,"The missing courier","Archivist|Gold scouts took our courier’s pages. Each one you bring down tells us where the next is.","H",2,"Courier|Take the index. Look under places that no longer exist."],
	[2,4,"Ink and copper","Bolt|The lenses line up once per turn. Match the ink and stamp when the needle reaches gold.","T",0,"Bolt|There’s the impression. Bind the sheet and the ink will show you the way."],
	[3,0,"The crossing","Panic|Mind the downdraft!","F",0,"Dina-Mite|Touchdown. Good flying. Meet me on the rug."],
	[3,1,"Pods for the little ones","Vendor|The escape pods need a clear pad. Stand by the landing light until they’re all away.","X",1,"Bookseller|That’s every child off the floor."],
	[3,3,"A hundred little lights","Snap|Every lamp in the market is a landing signal. Lock the switchboard and we blind their pilots.","B",2,"Dina-Mite|They’re coming down sideways. Take the rug!"],
	[4,1,"The buried camp","Dazzle|The rescue winch is dry. Those drones are full of fuel. Help yourself.","S",0,"Dazzle|The Warden’s waking up. Don’t stand still."],
	[4,2,"Locks beneath the dunes","Snap|The cage has a scanner. Stand in its light and jump the red beam.","V",1,"Dazzle|I can move the latch from my side now."],
	[4,4,"The living glass","Dazzle|Their nests are growing under the sand. Cut one out and carry its heart to the transmitter.","P",2,"Panic|Keep talking to me. I just want to hear your voice."],
	[5,1,"An extra pair of hands","Dina-Mite|The crawler can haul the stone if somebody walks it home.","E",5,"Dina-Mite|That’ll hold. Don’t tell Gus what we used for a wheel."],
	[5,2,"The dark crossing","Snap|Lights out. Follow my survey lamp and don’t lose it.","L",4,"Snap|Everyone’s on this side of the gate."],
	[6,1,"Under the rubble","Gus|There are toys hurt under the old street. Find them and get their hearts going.","K",0,"Gus|All three breathing. Now we build them somewhere to sleep."],
	[6,2,"Under the flight path","Snap|Nina’s marked our generator. Shoot down the red warheads before they hit.","A",0,"Panic|The lights stayed on. Look up. They’re coming down here themselves."],
]
const NAMES := {"A":"Intercept the warheads","T":"Print the atlas","F":"Fly the skiff","C":"Reconstruct the code","K":"Stabilize the survivors","V":"Dodge the laser grid","B":"Repair the switchboard","L":"Map the route","R":"Chase the radio signal","E":"Guide the crawler","D":"Protect the generator","S":"Fuel the refinery","M":"Survive the front","H":"Hunt the gold scouts","P":"Cut out the nests","X":"Cover the evacuation"}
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
	if spec[4]=="A": return Vector3(-10,0,-6)
	if spec[4]=="T": return J.LIBRARY+Vector3(0,0,1.8)
	if spec[4]=="F": return Vector3(310,68,0)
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
	# A is warheads to stop, T and F are progress bars; the rest are seconds.
	return {"A":8.0,"T":18.0,"F":80.0,"R":40.0,"E":45.0,"D":45.0,"M":40.0,"L":40.0}.get(mode,45.0)
