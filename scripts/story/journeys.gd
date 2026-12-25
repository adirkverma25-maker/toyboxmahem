extends RefCounted
## Fallen City chapters 2-4 (Brookhollow, the Bedroom market, the Sandpit) and 8-9 (sites.gd) are built as journeys:
## an event in town, downtime, an excursion somewhere new, downtime, a second excursion, downtime,
## then a last event back in town. Downtime ("hub" beats) puts the townsfolk out to talk to, opens the
## armory (blasters and abilities for brass) and lets you pick one friend to take on the next journey.
## Excursion sites are their own patches of ground far from the map, built here in code.
const W = preload("res://scripts/story/world.gd")

## chapters 8 and 9: their sites, townsfolk and lines
const Sites = preload("res://scripts/story/sites.gd")

const Ends = preload("res://scripts/story/endgame.gd")
const EndSites = preload("res://scripts/story/endsites.gd")
const CHAPTERS := [2,3,4,8,9,10,11,12,13]
const SITE_A := Vector3(-320,0,0)
const SITE_B := Vector3(-320,0,230)
const HALF := 32.0
## [chapter] -> the two excursion sites
const SITES := {2:["crater","quarry"],3:["underbed","toychest"],4:["glass","castle"],8:["backlot","soundstage"],9:["sill","attic"],
	10:["blocknine","railyard","train"],11:["fort","canal"],12:["trench","viaduct"],13:["yard","line","core"]}
const SITE_NAMES := {"crater":"The crater meadow","quarry":"Hollow Quarry","underbed":"Under the bed","toychest":"Inside the toy chest","glass":"The glass flats","castle":"The old sandcastle","backlot":"The backlot","soundstage":"The soundstage","sill":"The frosted sill","attic":"The attic"}
## fog per site: [begin, end, colour]
const FOG := {"crater":[6.0,58.0,"#b9a58c"],"quarry":[8.0,64.0,"#c9b796"],"underbed":[2.0,30.0,"#2a2634"],"toychest":[6.0,60.0,"#9c8668"],"glass":[3.0,44.0,"#e9cfa3"],"castle":[7.0,66.0,"#efd5a6"],"backlot":[14.0,90.0,"#c9b59a"],"soundstage":[10.0,70.0,"#4a4250"],"sill":[9.0,58.0,"#7488b4"],"attic":[5.0,40.0,"#3a3038"],
	"blocknine":[16.0,86.0,"#c9b59f"],"railyard":[12.0,80.0,"#b9b3ac"],"train":[30.0,120.0,"#d8c3a4"],"fort":[12.0,76.0,"#8d86a8"],"canal":[20.0,95.0,"#7f97a8"],
	"trench":[8.0,64.0,"#a48f78"],"viaduct":[18.0,100.0,"#b7a48e"],"yard":[14.0,84.0,"#57525c"],"line":[14.0,80.0,"#3c3a42"],"core":[16.0,80.0,"#4a2f2a"]}

## [centre, half width, half length] of this chapter's sites. Chapters 10 on have their own shapes and up to three.
static var rects := [[SITE_A,HALF,HALF],[SITE_B,HALF,HALF]]
static func use(ep: int) -> void:
	rects=[[SITE_A,HALF,HALF],[SITE_B,HALF,HALF]]
	if ep>=10:
		rects=[]
		for k in SITES[ep].size():
			var size: Vector2=EndSites.SIZE[SITES[ep][k]]
			rects.append([Vector3(-320,0,k*300.0),size.x,size.y])

static func origin(which: int) -> Vector3:
	return rects[which][0]

## Which excursion site a point is in (0 / 1), or -1 in town.
static func which_at(x: float, z: float) -> int:
	for k in rects.size():
		var q: Array=rects[k]
		if absf(x-q[0].x)<=q[1]+4 and absf(z-q[0].z)<q[2]+4: return k
	return -1

## Ground height of a site at a local point.
static func local_height(site: String, u: float, v: float) -> float:
	if EndSites.SIZE.has(site): return EndSites.local_height(site,u,v)
	match site:
		"crater":
			var r := Vector2(u,v+8).length()
			var base := 0.35*sin(u*0.21)+0.3*cos(v*0.17+u*0.05)
			var bowl := -3.0*maxf(0.0,1.0-pow(r/13.0,2))
			var rim := 1.4*exp(-pow(r-14.0,2)/10.0)
			return base*clampf((r-10.0)/6.0,0,1)+bowl+rim
		"quarry":
			var r := Vector2(u,v+4).length()
			var tier := clampf((r-5.0)/5.5,0.0,3.999)
			var k := floorf(tier)
			return 1.2*(k+smoothstep(0.7,1.0,tier-k))+0.12*sin(u*0.5+v*0.3)
		"underbed":
			return 0.18*maxf(0.0,sin(u*0.4)*cos(v*0.37))
		"toychest":
			return 0.0
		"glass":
			return 0.9*sin(u*0.11+v*0.05)+0.6*cos(v*0.13)+0.3*sin(u*0.31)+1.2
		"castle":
			var r := Vector2(u,v+8).length()
			var flat := 0.15*sin(u*0.2)*cos(v*0.17)
			if r<11.0: return 0.0
			if r<11.6: return lerpf(0.0,-2.4,(r-11.0)/0.6)
			if r<13.4: return -2.4
			if r<17.0: return lerpf(-2.4,flat,(r-13.4)/3.6)
			return flat
	return Sites.local_height(site,u,v)

static func site_height(ep: int, x: float, z: float) -> float:
	var which := which_at(x,z)
	var o := origin(which)
	return local_height(SITES[ep][which],x-o.x,z-o.z)

## A world point in a chapter's excursion site (y on the ground).
static func at(ep: int, which: int, u: float, v: float, lift := 0.0) -> Vector3:
	var o := origin(which)
	return Vector3(o.x+u,local_height(SITES[ep][which],u,v)+lift,o.z+v)

static func arrive(ep: int, which: int) -> Vector3:
	if ep>=10:
		var a: Vector3=EndSites.ARRIVE_AT[SITES[ep][which]]
		return at(ep,which,a.x,a.z,a.y)
	# the toy chest is a closed box: you climb in over the near wall
	return at(ep,which,0,12) if SITES[ep][which]=="toychest" else at(ep,which,0,24 if SITES[ep][which]=="attic" else 26)

# ------------------------------------------------------------------ the armory
## Blasters and abilities for brass. Plasti-9 and Foam Fury come with the story.
const GUNS := {"atm":60,"rapidRascal":50,"ranger":55,"brickbreaker":75,"repeater":80,"sizzler":90,"thunderspring":110}
const ABILITIES := {"dash":40,"rewind":50,"grapple":60,"burst":70}

# ------------------------------------------------------------------ townsfolk
## Who is in town during downtime: [key, character, name, place, recruit]. Places are rough (snapped to open
## ground when they're put out). Recruits can come with you on an excursion.
static func people(ep: int) -> Array:
	if ep>=10: return Ends.people(ep)
	if ep>=8: return Sites.people(ep)
	match ep:
		2: return [
			["snap","sergeantSnap","Snap",Vector3(-5.7,0,1.4),true],
			["panic","princessPanic","Panic",Vector3(-8,0,6),true],
			["gus","gearboxGus","Gus",Vector3(-10,0,-3),true],
			["bolt","boltBuddy","Bolt",Vector3(-3.6,3.25,-29),false],
			["mabel","sparky","Mabel",Vector3(-3,0,9),false],
			["pip","captainClick","Old Pip",Vector3(3,0,12),false],
			["rosie","brickette","Rosie",Vector3(8,0,1),false],
			["tilly","blockhead","Tilly",Vector3(14,0,3),false],
			["hamish","rexRampage","Hamish",Vector3(17,0,9),false],
			["wick","mechaMax","Nan Wick",Vector3(10,0,15),false]]
		3: return [
			["dina","dinaMite","Dina-Mite",Vector3(1,0,4),true],
			["snap","sergeantSnap","Snap",Vector3(-3,0,5),true],
			["panic","princessPanic","Panic",Vector3(4,0,1),true],
			["click","captainClick","Captain Click",Vector3(-7,0,-3),false],
			["books","boltBuddy","The bookseller",Vector3(5,0,-5),false],
			["sparky","sparky","Sparky",Vector3(9,0,6),false],
			["weaver","brickette","Brickette",Vector3(-5,0,7),false],
			["max","mechaMax","Max",Vector3(6,0,-2),false]]
		4: return [
			["dazzle","duchessDazzle",  "Dazzle",W.dune(0,-15),true],
			["panic","princessPanic","Panic",W.dune(-3,-9),true],
			["snap","sergeantSnap","Snap",W.dune(3,-9),true],
			["dina","dinaMite","Dina-Mite",W.dune(-7,-4),true],
			["pebble","blockhead","Pebble",W.dune(7,-2),false],
			["rex","rexRampage","Rex",W.dune(-2,4),false],
			["click","captainClick","Corporal Click",W.dune(4,5),false]]
	return []

## Where downtime keeps its armory stall (and its sign).
static func armory(ep: int) -> Vector3:
	if ep>=10: return Ends.armory(ep)
	if ep>=8: return Sites.armory(ep)
	match ep:
		3: return Vector3(-1,0,9)
		4: return W.dune(6,-5)
	return Vector3(-5,0,4)

## Lines for a toy in town: "about" (who they are) and "news" for downtime 1 / 2 / 3. The last news line is
## also what they say if you ask again.
static func chat(ep: int, key: String, stage: int) -> Dictionary:
	var d: Dictionary=(Ends.TALK if ep>=10 else Sites.TALK if ep>=8 else TALK).get(ep,{}).get(key,{})
	var news: Array=d.get("news",[[],[],[]])
	return {"about":d.get("about",[]),"news":news[clampi(stage-1,0,news.size()-1)],"come":d.get("come",[])}

const TALK := {
	2:{
		"snap":{"about":["Snap|Sergeant Snap. I ran the toy guard on the south road.","Snap|Now I run whatever’s left of it. Which is me, mostly.","You|And me.","Snap|And you. Don’t let it go to your head."],
			"news":[["Snap|Bolt wants star ink and a seal. Ink first, I’d say. The crater’s close and the shell’s fresh.","Snap|Fresh means its guard is still inside. Bring something with a lot of bullets."],
				["Snap|The ink’s in the library. Good work.","Snap|The quarry’s west. Old diggings. Troopers like high ground, and the quarry is nothing but high ground."],
				["Snap|Ink. Seal. Scroll. Then a boat. I’ve had worse lists.","Snap|Gus says something’s coming for the village tonight. I believe him. Get some sleep while you can."]],
			"come":["Snap|Thought you’d never ask. I’ll watch your back. Try not to stand in front of me."]},
		"panic":{"about":["Panic|You know me. Princess Panic, terror of the south road.","Panic|I drove the convoy. Well. I drove it into a tree. The aliens helped."],
			"news":[["Panic|The library’s full of Dazzle’s handwriting. Notes in the margins. Doodles. A very rude drawing of me.","Panic|I miss her so much it’s stupid."],
				["Panic|You came back covered in crater dust. Did it sting?","You|Everything stings.","Panic|Welcome to the Sandpit family. We’re all a bit sore."],
				["Panic|Once the Scroll’s done we can find her. Properly find her.","Panic|I’m scared it’ll show us something we don’t want to see."]],
			"come":["Panic|Me? Really? I’ll get my blaster. And my lucky scarf. Well. Dazzle has my lucky scarf. I’ll get my second-luckiest scarf."]},
		"gus":{"about":["Gus|Gearbox Gus. I keep the mill turning and the armory stocked.","Gus|Brass for blasters, brass for abilities. Toys pay me in brass, I pay the smith in brass, the smith pays me back in biscuits.","Gus|It’s an economy."],
			"news":[["Gus|The armory’s open. Spend your brass before you head out. Dead toys don’t spend anything.","Gus|And the crater’s east. Follow the scorch marks."],
				["Gus|That ink is still moving in the jar. I don’t like it. Bolt loves it.","Gus|Quarry’s west. Old Fennick dug there for forty years. Buried half his life down there."],
				["Gus|I’ve got a bad feeling about tonight. The leeches always come when the pump’s loud.","Gus|I put three pads in the square. My grandad built them for fireworks. We’ll put turrets on them."]],
			"come":["Gus|I haven’t left the village in years. Ah, why not. Somebody has to fix your blaster when you drop it."]},
		"bolt":{"about":["Bolt|I keep the Lantern Library. Every lantern on these shelves is a place someone remembered.","Bolt|When a place is forgotten, its lantern goes out. I’d rather that didn’t happen to Toy City."],
			"news":[["Bolt|Two things. Star ink, from inside a fresh shell. The meadow east of here has one.","Bolt|And the archive seal. The old archivist buried it in Hollow Quarry when the first shells fell. Bring me both."],
				["Bolt|Ink. Wonderful, horrible ink. It keeps trying to write its own name.","Bolt|Now the seal. Fennick never told anyone where in the quarry. He said the ground would tell you."],
				["Bolt|Ink and seal, both here. Come up to the library when you’re ready and we’ll bind the Scroll."]]},
		"mabel":{"about":["Mabel|I run the inn. I’ve got forty beds and ninety guests, so don’t ask for a pillow.","Mabel|If you want tea, it’s always on. If you want quiet, try the river."],
			"news":[["Mabel|Half the south road is sleeping in my dining room. The other half is in the chapel.","Mabel|You look like you need soup. Everybody looks like they need soup."],
				["Mabel|A little one asked me if the stars are falling because they’re sad.","Mabel|I told her no. They’re falling because somebody threw them. That’s worse, isn’t it."],
				["Mabel|Gus is putting turrets in my square. Turrets! Next to my flower boxes!","Mabel|…Make sure they shoot straight."]]},
		"pip":{"about":["Old Pip|Pip. Ferryman. Forty years on this brook and I never saw it run uphill till yesterday.","Old Pip|Now it does. Water knows when something’s wrong."],
			"news":[["Old Pip|There’s a wreck in the reeds downstream. Long hull. Been there a hundred years, by the moss on it.","Old Pip|Nobody can see it unless they know it’s there. Funny thing, that."],
				["Old Pip|I could get a hull like that floating. Needs a mast, a sail, two motors.","Old Pip|The village has all of it. Bits of it are holding up the chapel roof."],
				["Old Pip|After tonight we haul her out. If there’s a village left to haul her to."]]},
		"rosie":{"about":["Rosie|Rosie, village courier. I ran the last copy of the index through the brook when the shells came.","Rosie|Got it here dry. Lost a shoe."],
			"news":[["Rosie|The crater’s right where the east road used to be. I go the long way now.","Rosie|If you hear clicking in the smoke, that’s not your knees."],
				["Rosie|Fennick, the old archivist? He taught me my letters. He used to bury things to remember them.","Rosie|He said: dig where the ground hums."],
				["Rosie|I’m running messages to the farms. Everyone indoors after dark tonight."]]},
		"tilly":{"about":["Tilly|I’m Tilly. I’m seven and a half. My dad works the mill.","Tilly|Are you a soldier? You don’t look like a soldier. You look like a toy."],
			"news":[["Tilly|I saw a shell crack open. A bug came out with a gun. A GUN.","Tilly|I wasn’t scared. I was inside a barrel."],
				["Tilly|Did you bring me a crater rock? Everyone brings Hamish things. Nobody brings me things."],
				["Tilly|Dad says I have to stay in the inn tonight. I’m going to watch from the window."]]},
		"hamish":{"about":["Hamish|Hamish. I keep sheep. Woolly ones. On the hill.","Hamish|Sheep don’t care about aliens. I’m trying to be more like a sheep."],
			"news":[["Hamish|Something’s been eating the hedges east of here. Something with very sharp, very small teeth."],
				["Hamish|Lost a ewe in the quarry once. Found her three days later on the top shelf, eating moss. No idea how."],
				["Hamish|The sheep are in the barn. They know. They always know."]]},
		"wick":{"about":["Nan Wick|I folded the first lantern in Brookhollow. Some say I folded the first lantern anywhere.","Nan Wick|Don’t believe them. I was only nine."],
			"news":[["Nan Wick|A Truth Scroll. Goodness. The last one was printed when I had teeth.","Nan Wick|Bolt will tell you it needs ink and a seal. It also needs patience. Bolt never mentions that part."],
				["Nan Wick|Star ink smells of burnt sugar. Did you notice? Everyone’s noses are in the library now."],
				["Nan Wick|When the leeches come tonight, mind the pump. Leeches love water. Like me, but rude."]]},
	},
	3:{
		"dina":{"about":["Dina-Mite|Dina-Mite. Market watch. I used to blow up block towers for fun.","Dina-Mite|Now I blow up aliens for less fun and no pay."],
			"news":[["Dina-Mite|The bookseller’s little ones crawled under the bed when the pods came. Three of them.","Dina-Mite|Under the bed is dark, dusty, and full of things that crawled in after them."],
				["Dina-Mite|Kids are safe. Now the tunnel. The Scroll says it starts at the bottom of the toy chest.","Dina-Mite|Nobody’s opened that chest in years. Something lives in it now."],
				["Dina-Mite|Every lamp in the market is a landing light for their pods. When you’re ready, we put them out.","Dina-Mite|And then we go and get your sister."]],
			"come":["Dina-Mite|Finally. I’ve been guarding a rug for a week. Let’s go and break something."]},
		"snap":{"about":["Snap|You know me. I’m the one who counts the doors.","Snap|This market has no doors. It has a rug. I hate it."],
			"news":[["Snap|Under the bed you won’t see them coming. Listen instead. Stalkers click before they jump."],
				["Snap|The toy chest. Wooden walls, one way in, one way out. Perfect for an ambush. Theirs or ours."],
				["Snap|Lights out, then the tunnel. I’ll take the rear like always."]],
			"come":["Snap|Good choice. I see in the dark. Mostly because I squint."]},
		"panic":{"about":["Panic|The skiff only lost one motor. That’s a win. Gus will cry when he sees it."],
			"news":[["Panic|The bookseller hasn’t stopped shaking. Three kids, alone, in the dark.","Panic|That was Dazzle and me once. Under our gran’s bed during a thunderstorm."],
				["Panic|Dazzle’s signal is so close now. It’s right under the toy chest.","Panic|I keep thinking I can hear her. I can’t. But I keep thinking it."],
				["Panic|The lamps, then the tunnel, then my sister. In that order. I can wait. Barely."]],
			"come":["Panic|Yes! Partners! Bathtub crew forever!","You|Skiff crew.","Panic|Bathtub crew sounds better and you know it."]},
		"click":{"about":["Captain Click|I sell fruit. Plastic fruit, but very convincing plastic fruit.","Captain Click|Been on this rug twenty years. Never seen a thing fall out of the sky that wasn’t a sock."],
			"news":[["Captain Click|You got me to cover. I owe you an apple. I owe you a whole orchard.","Captain Click|Help the bookseller. Those children are like grandchildren to the whole rug."],
				["Captain Click|Here. A plastic pear. It won’t fill you up, but it’s a good throw."],
				["Captain Click|My lamp’s the brightest on the rug. Was. You go and switch it off. I’ll cry later."]]},
		"books":{"about":["Bookseller|I sell books, mend books, and sometimes read them.","Bookseller|My children sleep behind the dictionaries. Safest place in the market. Nobody looks in a dictionary."],
			"news":[["Bookseller|They went under the bed. All three. I heard them giggling and then I heard… clicking.","Bookseller|Please. They’ll answer a whistle. We always whistle for supper."],
				["Bookseller|You brought them back. I’m not crying. It’s the dust.","Bookseller|I’ll read them something without aliens in it. If I can find one."],
				["Bookseller|The lamps were my idea. Light for the stalls. I didn’t know what they were really telling the sky."]]},
		"sparky":{"about":["Sparky|Sparky, market medic. If it’s broken, I tape it. If it’s really broken, I use the good tape."],
			"news":[["Sparky|Take care under the bed. Dust in the joints is the worst. You’ll squeak for a week."],
				["Sparky|A pod grabbed half my kit earlier. Bandages, tape, the good tape.","Sparky|If you see one running with a red box, shoot it. Gently. Mind the tape."],
				["Sparky|I’ve set out beds behind the shelter. I hope nobody needs them."]]},
		"weaver":{"about":["Brickette|I wove this rug. Every thread. Those burn marks are new. I’m very upset about the burn marks."],
			"news":[["Brickette|The bed’s skirt hangs down like a curtain. Push through, keep left, mind the slats."],
				["Brickette|The toy chest. I wove its lining. There’s a hatch under the blocks, at the very bottom.","Brickette|You climb the blocks to reach the latch. Don’t look down. I mean it, don’t, it’s a long way."],
				["Brickette|When the lights go out, it’ll be the first dark night on this rug in years."]]},
		"max":{"about":["Max|Max. Porter. I carry things. Big things, little things, things that bite.","Max|Mostly crates."],
			"news":[["Max|Saw a pod drop behind the bed this morning. Big one. Something crawled out and stayed."],
				["Max|That chest’s lid weighs as much as the rug. I propped it open with a ruler. The ruler is holding. For now."],
				["Max|After tonight I’ll carry your skiff to the tunnel. Gently. Mostly gently."]]},
	},
	4:{
		"dazzle":{"about":["Dazzle|Duchess Dazzle. Panic’s sister. Thirty-one days in a cage.","Dazzle|I sang into my crown radio every night so the pilots couldn’t listen to the city. Very badly. On purpose."],
			"news":[["Dazzle|The pilots dropped a scout ship on the glass flats. It still has its nav core.","Dazzle|The core knows where they took the keystone. The storm out there cuts glass. Hide when it rolls in."],
				["Dazzle|The keystone’s in the old sandcastle. A child built it a hundred years ago and the pilots moved in.","Dazzle|The drawbridge is chained up. Shoot the chains."],
				["Dazzle|We’ve got the keystone. Which means everything down here knows we’ve got the keystone.","Dazzle|Tell me when you’re ready. We hold the camp, then we run."]],
			"come":["Dazzle|Out of the cage and straight into a fight? Lovely. I’ve been practising on the bars."]},
		"panic":{"about":["Panic|I found her. I actually found her. Don’t make me cry in front of Snap."],
			"news":[["Panic|She keeps humming. The same three notes. The ones from our radio.","Panic|I think she’s checking it’s really us."],
				["Panic|The castle. Gran built us one just like it on the beach. Ours didn’t have aliens."],
				["Panic|One more fight and we go home. Together this time. All of us."]],
			"come":["Panic|Sisters on the same team. And you. Obviously you. Let’s go."]},
		"snap":{"about":["Snap|I followed you down a tunnel into a sandpit. I want that on my record."],
			"news":[["Snap|Glass storm out on the flats. When the wind comes, find a rock and stay behind it.","Snap|Wind first, then the glass. You’ll hear it."],
				["Snap|Troopers on the castle walls. Stay low crossing the bridge, and keep moving inside."],
				["Snap|They’ll come at the camp from every side. I’ll take the cage. You take everything else."]],
			"come":["Snap|Glass, sand, aliens. My favourite three things. Lead on."]},
		"dina":{"about":["Dina-Mite|I came down the tunnel with a crate of fuses and a bad attitude. Both are nearly used up."],
			"news":[["Dina-Mite|That scout ship crashed with its engines on. If its core’s cracked, it’ll fizz. Don’t lick it."],
				["Dina-Mite|A drawbridge on chains? I could blow it. You’ll want to shoot it. Fine. Shoot it."],
				["Dina-Mite|When we leave, the whole nest is coming down. I may have helped with that."]],
			"come":["Dina-Mite|Two toys, one keystone, a lot of sand. I like these odds."]},
		"pebble":{"about":["Pebble|They took me off the windowsill. I was a paperweight. Now I’m a paperweight with a grudge."],
			"news":[["Pebble|Thank you for the cage. I mean for opening it. Not for the cage."],
				["Pebble|The sandcastle has a keep at the back. That’s where they hum. Something in there hums."],
				["Pebble|I can’t fight. But I can stand in front of the little ones. I’m very heavy."]]},
		"rex":{"about":["Rex|ROAR. Sorry. Habit. I’m Rex. I was a dinosaur for a birthday party once.","Rex|Now I’m a dinosaur in a prison camp. It’s a step down."],
			"news":[["Rex|The glass out there sings when the wind’s up. Like a choir that hates you."],
				["Rex|I tried to climb the castle walls once. I have very small arms."],
				["Rex|When we run, I’m carrying Pebble. I said I would. I’m regretting it already."]]},
		"click":{"about":["Corporal Click|Click. Not Captain Click. His cousin. We don’t talk about the fruit."],
			"news":[["Corporal Click|The supply crate’s open. I took the brass the pilots left. You might as well spend it."],
				["Corporal Click|The pilots keep the good stuff in the castle. I’ve seen them carry crates in."],
				["Corporal Click|Holding a camp? I’ve done it before. Not well. But I’ve done it."]]},
	},
}

## Your friend's first words at each excursion (key = site), and when the job there is done.
const ARRIVE := {
	"crater":{"snap":["Snap|Scorch marks run straight to the rim. Smoke’s thick. Stay close."],"panic":["Panic|It smells like burnt toast and bad decisions."],"gus":["Gus|Look at the grass. Melted flat. That shell came in hot."]},
	"quarry":{"snap":["Snap|Terraces all the way down. Keep your head below the ledges."],"panic":["Panic|Hamish lost a sheep down there. If we find a sheep, I’m keeping it."],"gus":["Gus|Fennick’s old crane. Still standing. Better than the mill."]},
	"underbed":{"dina":["Dina-Mite|Dust bunnies. Big ones. Hope that’s all they are."],"snap":["Snap|Can’t see a thing. Let your ears do the work."],"panic":["Panic|Gran’s bed, but huge. And with aliens. I hate it."]},
	"toychest":{"dina":["Dina-Mite|I used to play in here. The blocks were smaller. Or I was bigger."],"snap":["Snap|One way in. I’m watching it."],"panic":["Panic|There! Under the blocks! That has to be the hatch."]},
	"glass":{"dazzle":["Dazzle|They dragged me across this in a cage. Walking it is much nicer."],"panic":["Panic|It’s beautiful. It’s also trying to cut my legs off."],"snap":["Snap|Rocks ahead. Remember them. You’ll want them in a minute."],"dina":["Dina-Mite|This glass used to be sand. Something very hot happened here."]},
	"castle":{"dazzle":["Dazzle|Gran built ours with a moat too. We filled it with lemonade."],"panic":["Panic|It’s huge! A kid built that? Respect."],"snap":["Snap|Troopers on the walls. Two chains on the bridge. Pick your shots."],"dina":["Dina-Mite|I could level that whole castle. Don’t tempt me."]},
}

# ------------------------------------------------------------------ building the sites
static func build(w, ep: int) -> void:
	if not SITES.has(ep): return
	if ep>=10:
		for which in SITES[ep].size(): EndSites.build(w,ep,SITES[ep][which],origin(which))
		return
	for which in 2:
		var site: String=SITES[ep][which]
		ground(w,site,origin(which))
		match site:
			"crater": crater(w,ep,which)
			"quarry": quarry(w,ep,which)
			"underbed": underbed(w,ep,which)
			"toychest": toychest(w,ep,which)
			"glass": glass(w,ep,which)
			"castle": castle(w,ep,which)
			_: Sites.build(w,site,origin(which))

static func ground(w, site: String, o: Vector3) -> void:
	var n := int(HALF)*2
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := 1.0 if site!="castle" else 0.5
	var count := int(n/step)
	for zi in count+1:
		for xi in count+1:
			var u := -HALF+xi*step
			var v := -HALF+zi*step
			st.set_uv(Vector2(u,v)*0.2)
			st.add_vertex(o+Vector3(u,local_height(site,u,v),v))
	for i in count:
		for j in count:
			var a := (count+1)*i+j
			for ix in [a,a+1,a+count+1,a+1,a+count+2,a+count+1]:
				st.add_index(ix)
	st.generate_normals()
	st.generate_tangents()
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh=st.commit()
	var mats := {"crater":Real.mat("leafy_grass",{"tint":"#8d8a5a","scale":3.0}),"quarry":Real.mat("large_sandstone_blocks_01",{"scale":3.5}),
		"underbed":Real.mat("knitted_fleece",{"tint":"#6c6478","scale":2.0}),"toychest":Real.mat("wood_floor",{"tint":"#c79a6a","scale":3.0}),
		"glass":Real.mat("coast_sand_01",{"tint":"#f1d2a4","scale":4.0}),"castle":Real.mat("coast_sand_01",{"scale":4.0})}
	floor_mesh.material_override=mats[site] if mats.has(site) else Sites.floor_mat(site)
	w.add_child(floor_mesh)
	var cs := CollisionShape3D.new()
	cs.shape=floor_mesh.mesh.create_trimesh_shape()
	w.colliders.add_child(cs)
	for side in [-1,1]:
		w.solid(o+Vector3(HALF*side,6,0),Vector3(1,24,HALF*2))
		w.solid(o+Vector3(0,6,HALF*side),Vector3(HALF*2,24,1))

## A box collider turned round the vertical axis.
static func solid_turned(w, p: Vector3, size: Vector3, yaw: float) -> void:
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size=size
	cs.shape=box
	w.colliders.add_child(cs)
	cs.position=p
	cs.rotation.y=yaw

## A wooden signpost with a name on it (where the road out of a site goes home).
static func signpost(w, p: Vector3, text: String) -> Node3D:
	var post: Node3D=w.group(p)
	# the board hangs in front of its post so the post never covers the words
	w.block(Vector3(0,1.0,-0.12),Vector3(0.14,2.0,0.14),w.wood,post)
	w.block(Vector3(0,1.85,0),Vector3(1.9,0.42,0.08),w.wood,post)
	w.sign_at(text,Vector3(0,1.85,0.06),0.0035,post)
	var back: Label3D=w.sign_at(text,Vector3(0,1.85,-0.2),0.0035,post)
	back.rotation.y=PI
	return post

static func rock(w, p: Vector3, size: float, mat: Material) -> void:
	var m: MeshInstance3D=w.mesh(Geo.icosahedron(size,1),mat,p)
	m.scale=Vector3(1.0,0.72,1.1)
	m.rotation.y=p.x*1.3
	w.solid(p,Vector3(size*1.5,size*1.3,size*1.6))

static func crater(w, ep: int, which: int) -> void:
	var stone := Real.mat("rock_04",{"tint":"#5d5650","scale":2.0})
	var char_wood := Real.mat("rock_04",{"tint":"#2b2522","scale":1.2})
	# the shell, split open in the bottom of the bowl
	var c := at(ep,which,0,-8)
	var shell: Node3D=w.group(c)
	var hull := Mats.metal("#2c2740",0.35)
	for k in 5:
		var piece: MeshInstance3D=w.mesh(Geo.sphere(2.4,16,10,k*TAU/5+0.15,TAU/5-0.3,0,PI*0.62),hull,Vector3.UP*0.6,shell)
		piece.rotation.z=0.25*sin(k*1.7)
		piece.rotation.x=0.2*cos(k*1.3)
	w.mesh(Geo.sphere(1.1,14,10),Mats.glow("#9dff3a",1.6),Vector3.UP*0.8,shell)
	w.solid(c+Vector3.UP*1.2,Vector3(3.2,2.4,3.2))
	w.lamp(c+Vector3.UP*2,"#9dff3a",12,2.2)
	# burnt stumps and boulders round the meadow
	var rng := RandomNumberGenerator.new()
	rng.seed=811
	for i in 34:
		var u := rng.randf_range(-29,29)
		var v := rng.randf_range(-29,29)
		if Vector2(u,v+8).length()<17 or (absf(u)<4 and v>8): continue
		var p := at(ep,which,u,v)
		if i%3==0:
			rock(w,p+Vector3.UP*0.4,rng.randf_range(0.8,1.6),stone)
		else:
			var h := rng.randf_range(1.2,3.6)
			w.mesh(Geo.cylinder(0.22,0.34,h,7),char_wood,p+Vector3.UP*h*0.5)
			w.solid(p+Vector3.UP*h*0.5,Vector3(0.6,h,0.6))
	# smouldering embers along the path in
	for v in range(24,6,-3):
		w.mesh(Geo.sphere(0.12,6,4),w.ember,at(ep,which,2.6*sin(v*0.4),v,0.1))
	signpost(w,arrive(ep,which)+Vector3(2.4,0,0.8),"BROOKHOLLOW")

static func quarry(w, ep: int, which: int) -> void:
	var block_mat := Real.mat("large_sandstone_blocks_01",{"scale":2.0})
	var rng := RandomNumberGenerator.new()
	rng.seed=377
	# cut blocks left on the terraces
	for i in 30:
		var a := rng.randf_range(0,TAU)
		var r := rng.randf_range(8,27)
		var u := cos(a)*r
		var v := sin(a)*r-4
		if absf(u)<4 and v>10: continue
		var p := at(ep,which,u,v)
		var s := Vector3(rng.randf_range(1.0,2.2),rng.randf_range(0.8,1.6),rng.randf_range(1.0,2.0))
		var m: MeshInstance3D=w.block(p+Vector3.UP*s.y*0.5,s,block_mat)
		m.rotation.y=a
		solid_turned(w,p+Vector3.UP*s.y*0.5,s,a)
	# Fennick's crane over the pit
	var base := at(ep,which,-12,-14)
	w.block(base+Vector3(0,4,0),Vector3(0.5,8,0.5),w.wood)
	w.solid(base+Vector3(0,4,0),Vector3(0.5,8,0.5))
	var jib: MeshInstance3D=w.block(base+Vector3(3,7.8,2),Vector3(0.35,0.35,8),w.wood)
	jib.rotation.y=-0.8
	w.mesh(Geo.cylinder(0.03,0.03,5,4),w.steel,base+Vector3(5.6,5.3,4.6))
	# the archive door, cut into the pit wall
	var door := at(ep,which,0,-17.2)
	w.block(door+Vector3(0,1.2,-0.6),Vector3(2.6,2.6,0.4),Real.mat("rock_04",{"tint":"#7b6a55"}))
	w.block(door+Vector3(0,1.0,-0.35),Vector3(1.3,2.0,0.12),w.wood)
	w.sign_at("ARCHIVE",door+Vector3(0,2.35,-0.3),0.004)
	# lanterns on poles down the road in
	for k in 6:
		var p := at(ep,which,-3.4-0.8*sin(k*0.9),23-k*3.4)
		w.block(p+Vector3.UP*0.8,Vector3(0.1,1.6,0.1),w.wood)
		w.mesh(Geo.sphere(0.14,8,5),w.ember,p+Vector3.UP*1.65)
	signpost(w,arrive(ep,which)+Vector3(2.4,0,0.8),"BROOKHOLLOW")

static func underbed(w, ep: int, which: int) -> void:
	var o := origin(which)
	var slat := Real.mat("oak_veneer_01",{"tint":"#4a3c34","scale":3.0})
	var cloth := Real.mat("cotton_jersey",{"tint":"#5b5470","scale":2.5})
	# the underside of the bed: a low dark ceiling of slats over everything
	w.block(o+Vector3(0,3.9,0),Vector3(HALF*2,0.4,HALF*2),cloth)
	w.solid(o+Vector3(0,3.9,0),Vector3(HALF*2,0.4,HALF*2))
	for k in 12:
		w.block(o+Vector3(0,3.55,-HALF+3+k*5.4),Vector3(HALF*2,0.3,1.2),slat)
	# the bed skirt at the near edge, light coming through underneath
	w.block(o+Vector3(0,2.4,HALF-1.2),Vector3(HALF*2,3,0.1),Real.mat("rough_linen",{"tint":"#d9c6a0"}))
	w.lamp(o+Vector3(0,1.2,HALF-3),"#ffe2b0",10,1.6)
	# the skirt hangs down the other three sides too (dark, the room's lamp is off that way)
	var dark := Real.mat("rough_linen",{"tint":"#3a3442"})
	w.block(o+Vector3(0,1.95,-HALF+0.6),Vector3(HALF*2,3.9,0.1),dark)
	for side in [-1,1]:
		w.block(o+Vector3(side*(HALF-0.6),1.95,0),Vector3(0.1,3.9,HALF*2),dark)
	# lost things: marbles, a sock, books, a pencil, a toy car
	var rng := RandomNumberGenerator.new()
	rng.seed=912
	for i in 9:
		var p := o+Vector3(rng.randf_range(-26,26),0.55,rng.randf_range(-26,18))
		w.mesh(Geo.sphere(0.55,14,10),Mats.metal("#6fb4ff",0.05),p)
		w.solid(p,Vector3(0.9,0.9,0.9))
	var sock: MeshInstance3D=w.mesh(Geo.capsule(0.9,6,4,10),Real.mat("knitted_fleece",{"tint":"#c44a5a"}),o+Vector3(-14,0.8,-7))
	sock.rotation.z=PI/2
	sock.rotation.y=0.4
	solid_turned(w,o+Vector3(-14,0.8,-7),Vector3(7.6,1.6,1.8),0.4)
	for b in [[Vector3(10,0,-12),0.3],[Vector3(10.4,0,-12.2),1.1],[Vector3(-4,0,-20),2.0]]:
		var p: Vector3=o+b[0]+Vector3.UP*0.5
		var m: MeshInstance3D=w.block(p,Vector3(3.4,1.0,2.4),Mats.plastic(["#3b5ba5","#b44a3a","#3a7a4a"][int(b[1])%3]),null,0.05)
		m.rotation.y=b[1]
		solid_turned(w,p,Vector3(3.4,1.0,2.4),b[1])
	var pencil: MeshInstance3D=w.mesh(Geo.cylinder(0.18,0.18,9,6),Mats.plastic("#f2c94c"),o+Vector3(6,0.2,2))
	pencil.rotation.z=PI/2
	pencil.rotation.y=0.9
	w.car(o+Vector3(-9,0,10),true)
	w.solid(o+Vector3(-9,0.8,10),Vector3(2.8,1.6,5.1))
	# dust bunnies (soft grey heaps) and a few amber fairy lights someone lost
	for i in 14:
		var p := o+Vector3(rng.randf_range(-28,28),0.2,rng.randf_range(-28,20))
		var bun: MeshInstance3D=w.mesh(Geo.sphere(0.8,10,7),Real.mat("polar_fleece",{"tint":"#8a8494"}),p)
		bun.scale=Vector3(1.2,0.5,1.0)
	for i in 8:
		w.lamp(o+Vector3(-24+i*7,1.0,rng.randf_range(-22,12)),"#ffb35c",9,1.1)
		w.mesh(Geo.sphere(0.1,6,4),w.ember,o+Vector3(-24+i*7,1.0,0))
	signpost(w,arrive(ep,which)+Vector3(2.4,0,0.8),"MARKET")

static func toychest(w, ep: int, which: int) -> void:
	var o := origin(which)
	var plank := Real.mat("white_planks_clean",{"tint":"#b98b5c","scale":3.0})
	# the chest: four walls round a 32 x 32 floor, open to the sky
	for side in [-1,1]:
		w.block(o+Vector3(16*side,6,0),Vector3(0.8,12,32.8),plank)
		w.solid(o+Vector3(16*side,6,0),Vector3(0.8,12,32.8))
		w.block(o+Vector3(0,6,16*side),Vector3(32.8,12,0.8),plank)
		w.solid(o+Vector3(0,6,16*side),Vector3(32.8,12,0.8))
	# the way in: a rope ladder over the near wall
	for k in 9:
		w.block(o+Vector3(0,0.6+k*1.3,15.4),Vector3(1.4,0.12,0.12),w.wood)
	w.mesh(Geo.cylinder(0.04,0.04,12,4),w.steel,o+Vector3(-0.7,6,15.45))
	w.mesh(Geo.cylinder(0.04,0.04,12,4),w.steel,o+Vector3(0.7,6,15.45))
	w.lamp(o+Vector3(0,9,0),"#ffe0b0",30,1.4)
	# the block tower: a staircase of toy blocks climbing to the latch on the far wall
	var colours := ["#e4483b","#f2b33d","#3b82c4","#4bb35a","#a65fc9","#ef7b2f","#e4483b"]
	var steps := [Vector3(-4,0,2),Vector3(-6.5,0,-0.5),Vector3(-9,0,-3),Vector3(-11,0,-6),Vector3(-12,0,-9),Vector3(-11.5,0,-12),Vector3(-9,0,-13.4)]
	for k in steps.size():
		var top := 1.0+k*1.0
		var p: Vector3=o+steps[k]+Vector3.UP*top*0.5
		w.block(p,Vector3(2.2,top,2.2),Mats.plastic(colours[k]),null,0.08)
		w.solid(p,Vector3(2.2,top,2.2))
		w.sign_at("ABCDEFG"[k],p+Vector3(0,0,1.12),0.01)
	# the latch, high on the far wall
	w.block(o+Vector3(-9,8.4,-15.4),Vector3(1.6,0.6,0.4),w.brass)
	# scattered toys: a ball, a train, a jack-in-the-box
	w.mesh(Geo.sphere(1.6,18,12),Mats.plastic("#e94e77"),o+Vector3(7,1.6,4))
	w.solid(o+Vector3(7,1.6,4),Vector3(2.6,3.2,2.6))
	for k in 4:
		var car: MeshInstance3D=w.block(o+Vector3(9-k*2.6,0.7,-4),Vector3(2.2,1.4,1.4),Mats.plastic(colours[k+1]),null,0.08)
		w.solid(o+Vector3(9-k*2.6,0.7,-4),Vector3(2.2,1.4,1.4))
	var jack: Node3D=w.group(o+Vector3(10,0,10))
	w.block(Vector3(0,1.2,0),Vector3(2.4,2.4,2.4),Mats.plastic("#3b82c4"),jack,0.06)
	w.mesh(Geo.sphere(0.8,12,8),Mats.plastic("#f2c94c"),Vector3(0,3.4,0),jack)
	w.solid(o+Vector3(10,1.2,10),Vector3(2.4,2.4,2.4))
	# the hatch in the floor
	w.block(o+Vector3(8,0.05,-10),Vector3(2.4,0.1,2.4),w.steel)
	signpost(w,arrive(ep,which)+Vector3(2.4,0,0.8),"MARKET")

## Places to hide from the glass storm on the flats (local points; each is a leaning slab of rock).
const SHELTERS := [Vector2(-4,17),Vector2(5,7),Vector2(-3,-3),Vector2(5,-13)]

static func glass(w, ep: int, which: int) -> void:
	var shard := Mats.glow("#bfe8ff",0.35)
	var stone := Real.mat("rock_04",{"tint":"#8f7a62","scale":2.0})
	var rng := RandomNumberGenerator.new()
	rng.seed=455
	for i in 70:
		var u := rng.randf_range(-29,29)
		var v := rng.randf_range(-29,29)
		if absf(u-sin(v*0.15)*3)<3.5: continue
		var p := at(ep,which,u,v)
		var h := rng.randf_range(0.8,3.2)
		var m: MeshInstance3D=w.mesh(Geo.cone(h*0.22,h,5),shard,p+Vector3.UP*h*0.4)
		m.rotation=Vector3(rng.randf_range(-0.4,0.4),rng.randf(),rng.randf_range(-0.4,0.4))
		if h>2.0: w.solid(p+Vector3.UP*h*0.4,Vector3(h*0.3,h*0.8,h*0.3))
	for s in SHELTERS:
		var p := at(ep,which,s.x,s.y)
		var slab: MeshInstance3D=w.block(p+Vector3(0,1.6,-0.8),Vector3(3.2,3.4,0.8),stone)
		slab.rotation.x=0.35
		solid_turned(w,p+Vector3(0,1.6,-0.8),Vector3(3.2,3.4,0.8),0.0)
		w.block(p+Vector3(0,3.2,0.2),Vector3(3.4,0.4,2.4),stone)
		w.solid(p+Vector3(0,3.2,0.2),Vector3(3.4,0.4,2.4))
	# the scout ship, nose down in the glass
	var wreck := at(ep,which,0,-22)
	var hull: MeshInstance3D=w.mesh(Geo.sphere(2.2,16,10),Mats.metal("#2c2740",0.35),wreck+Vector3(0,1.2,-1.5))
	hull.scale=Vector3(1.0,0.7,1.6)
	for side in [-1,1]:
		var fin: MeshInstance3D=w.block(wreck+Vector3(side*2.4,1.4,-2),Vector3(2.4,0.15,1.6),Mats.metal("#5b4f78",0.45))
		fin.rotation.z=side*0.5
	w.mesh(Geo.sphere(0.4,10,8),Mats.glow("#6af7da",2.4),wreck+Vector3(0,1.0,0.6))
	w.solid(wreck+Vector3(0,1.2,-1.5),Vector3(4,2.4,6))
	signpost(w,arrive(ep,which)+Vector3(2.4,0,0.8),"THE SANDPIT")

static func castle(w, ep: int, which: int) -> void:
	var sand := Real.mat("large_sandstone_blocks_01",{"tint":"#e7c48c","scale":2.2})
	var c := at(ep,which,0,-8)
	# the moat holds a little murky water
	var water: MeshInstance3D=w.mesh(Geo.ring(11.4,13.8,48,1),Mats.metal("#3f6f7f",0.1),c+Vector3.UP*-1.9)
	water.rotation.x=-PI/2
	# the curtain wall, sixteen segments with a gate gap facing south (+z)
	for k in 16:
		var a := (k+0.5)*TAU/16
		if absf(wrapf(a-PI/2,-PI,PI))<0.3: continue
		var p := c+Vector3(cos(a)*10.4,2.2,sin(a)*10.4)
		var yaw := -a+PI/2
		var seg: MeshInstance3D=w.block(p,Vector3(4.2,4.4,1.1),sand)
		seg.rotation.y=yaw
		solid_turned(w,p,Vector3(4.2,4.4,1.1),yaw)
		for m in [-1.4,0.0,1.4]:
			var merlon: MeshInstance3D=w.block(p+Vector3(cos(a+PI/2)*m,2.6,sin(a+PI/2)*m),Vector3(0.7,0.8,1.1),sand)
			merlon.rotation.y=yaw
	# gate towers either side of the gap
	for side in [-1,1]:
		var t := c+Vector3(side*2.6,3,10.4)
		w.mesh(Geo.cylinder(1.4,1.6,6,12),sand,t)
		w.solid(t,Vector3(2.6,6,2.6))
		w.mesh(Geo.cone(1.7,2.0,12),Mats.plastic("#d2553f"),t+Vector3.UP*4)
	# the keep at the back
	var keep := c+Vector3(0,0,-4)
	w.block(keep+Vector3(0,3,-1.6),Vector3(6,6,0.8),sand)
	w.solid(keep+Vector3(0,3,-1.6),Vector3(6,6,0.8))
	for side in [-1,1]:
		w.block(keep+Vector3(side*3,3,0.6),Vector3(0.8,6,4.4),sand)
		w.solid(keep+Vector3(side*3,3,0.6),Vector3(0.8,6,4.4))
	w.block(keep+Vector3(0,6.2,0.6),Vector3(6.8,0.5,5),sand)
	w.solid(keep+Vector3(0,6.2,0.6),Vector3(6.8,0.5,5))
	w.sign_at("KEEP",keep+Vector3(0,5.3,3.2),0.006)
	# buckets and spades left by the child who built it
	w.mesh(Geo.cylinder(1.2,0.9,2.2,14),Mats.plastic("#3b82c4"),at(ep,which,-14,12,1.1))
	w.solid(at(ep,which,-14,12,1.1),Vector3(2,2.2,2))
	var spade: MeshInstance3D=w.block(at(ep,which,15,9,2.4),Vector3(0.3,5,0.3),Mats.plastic("#e4483b"))
	spade.rotation.z=0.4
	signpost(w,arrive(ep,which)+Vector3(2.4,0,0.8),"THE SANDPIT")

## The drawbridge over the moat: hinged at the gate, standing up until the chains are shot.
static func drawbridge(w, ep: int, which: int) -> Node3D:
	var c := at(ep,which,0,-8)
	var hinge: Node3D=w.group(c+Vector3(0,0,10.9))
	w.block(Vector3(0,0.1,2.8),Vector3(3.2,0.25,5.6),w.wood,hinge)
	for k in 6: w.block(Vector3(0,0.25,0.5+k*0.95),Vector3(3.2,0.06,0.12),w.brass,hinge)
	hinge.rotation.x=-PI/2
	return hinge
