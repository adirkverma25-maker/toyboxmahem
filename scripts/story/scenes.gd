extends RefCounted
## Fallen City between the fights: talk scenes (the camera cuts between the speakers), camps (a safe place to
## stop, chat to everyone and heal), patrols with friends, and the alien troops. The route in journey.gd keeps its
## beat numbers (saves and missions use them); the steps here are extras played BEFORE a beat ("ep:beat").
const W = preload("res://scripts/story/world.gd")
const J = preload("res://scripts/story/journey.gd")

## Who is speaking -> their toy in world.cast (talk-scene camera). Anyone else (Radio, Villager) gets a shot of you.
const SPEAKERS := {"Panic":"princessPanic","Snap":"sergeantSnap","Gus":"gearboxGus","Bolt":"boltBuddy","Dazzle":"duchessDazzle",
	"Dina-Mite":"dinaMite","Vendor":"captainClick","Bookseller":"boltBuddy","Medic":"sparky","Nina":"nitroNina","Tim":"turboTim"}

## Played when a chapter starts (once a session; not again after a restart).
const INTRO := {
	1:["You|…Ow. The car’s on its roof.","You|Panic? PANIC!","You|Her seat’s empty. The door’s been torn clean off.","Radio|…kshh… any survivors on the south road… regroup… kshh…","You|Only the knife made it through. Fine. Let’s find her."],
	2:["Snap|Welcome to Brookhollow. Population forty, plus everyone who ran here last night.","Panic|It’s so quiet. Are we sure they didn’t follow us?","Snap|They followed. They always follow. That’s why the lanterns stay low.","Snap|Spend brass at the armory beside the well. The library takes brass too."],
	3:["Panic|We made it! The skiff only lost one motor. And most of my hair.","Radio|Dina-Mite, market watch. If that’s you in the flying bathtub, get down here.","Panic|Flying bathtub. Rude. Come on, she’ll be by the stalls."],
	4:["You|It’s hot down here. And the sand keeps… moving.","Radio|Panic here. Those tracks are fresh. Something big dragged something small this way.","Radio|Dazzle’s signal is getting stronger. Read the tracks."],
	5:["Snap|Right. Five of us, one keystone and a very long walk.","Dazzle|They carried me here in a cage. I’d like to leave on my own feet.","Dina-Mite|I’ll take the heavy end. Somebody else take the complaining.","Panic|That’s me. I’ll do the complaining.","Snap|Stay with the lights. We’re going back up."],
	6:["Gus|Morning. Bad news first: the city’s flat.","Panic|What’s the good news?","Gus|We’ve got a Scroll, a keystone and a lot of very angry builders."],
	7:["Panic|Look at it. Every lantern in the hills, all at once.","Dazzle|The last time I saw this many lights in the sky, they were coming down to grab me.","Panic|Tonight they’re just lanterns. The whole city came out. Bolt’s waiting by the fountain."],
}

## Played when the beat starts (before any enemies move).
const BEFORE := {
	"3:2":["Dina-Mite|Pods! Three of them, right on the rug!","Snap|Raiders in front. When the shells crack, the real ones come out behind them.","Dina-Mite|Then we crack them first."],
	"4:1":["Dazzle|I can hear you! Listen: it only opens its shell after it strikes.","Panic|What does?","Dazzle|The Warden. Don’t be where it lands!"],
	"6:3":["Nina|Well, well. The bathtub crew.","Tim|We had a nice thing going. You took our prisoner, our keystone and our ship.","Nina|Tim, sight down the street. I’ll cover the square."],
	"7:6":["Dina-Mite|Pods! Coming straight down on the shrine!","Snap|Hold the terrace. Nobody touches that beacon."],
}

## Played when a beat is done (in place of its one line in journey.gd).
const TALKS := {
	"1:6":["You|Panic! You’re in one piece!","Panic|Mostly. I went through the windshield. Snap pulled me out of a bush.","Panic|You came through the woods on your own? With a knife?","You|And two blasters I found on the way. Those things are everywhere.","Panic|Then we stick together from now on. Snap saw what happened to the convoy."],
	"1:7":["Snap|Sergeant Snap, toy guard. What’s left of it.","Snap|A pod opened on the table. Something dragged a girl inside. She dropped this.","Panic|That’s Dazzle’s crown. My sister’s crown.","Snap|Then she was alive when they took her. Pods don’t carry the broken ones.","You|Where do the pods go?","Snap|Down. Always down. Raise the gate and we’ll talk on the move."],
	"1:8":["Panic|Dazzle sent a distress call before they took her. It came from the Sandpit.","Snap|The Sandpit’s half a room away and full of things that bite.","Panic|Then we’d better start walking. Help me get her back."],
	"1:9":["Panic|This is her handwriting! She marked the library in Brookhollow.","Snap|Brookhollow took in half the south road last night. If anyone’s seen a pod, they have."],
	"1:10":["Panic|See that light? That’s home for now.","Snap|Keep your blaster out until we’re through the gate."],
	"2:0":["Snap|Look at them. The whole south road, sleeping in a village square.","Villager|Those weren’t rocks that fell. We watched the shells split open.","Snap|Alien troops came out. Not hatchlings. Soldiers.","Panic|We met a few in the woods. They don’t miss twice."],
	"2:1":["Gus|Gearbox Gus. Millwright. You’re the one who walked out of the woods with a knife?","You|It was mostly running.","Gus|Smart. Listen. They raided the mill and took our blueprints, the plans for the whole valley.","Gus|But Dazzle came through here first. She hid a copy in a book you can’t read in daylight.","Panic|That’s her. She always hid things in books.","Gus|Bolt at the library will know which one. First, help me get the village back on its feet."],
	"2:3":["Bolt|Shh. Mind the lanterns, they’re older than the valley.","Bolt|Dazzle sat right there and asked me how to remember a place that might not exist tomorrow.","Bolt|So I told her about the Truth Scroll. It remembers the shape of a place.","Bolt|Your city. Their ship. Even the prison where they keep the ones they take."],
	"2:4":["Bolt|Hold it up to the light. There. The ink knows where it is.","Panic|It’s drawing the river. And something lying in it.","Bolt|Turn it towards the water. That wreck wasn’t on the map before."],
	"2:9":["Gus|Motors on. Mast up. Sail… mostly on.","Panic|It’s beautiful. It’s terrible. It’s beautiful.","Snap|The Bedroom is taking refugees. The next wave is heading straight for them."],
	"2:10":["Gus|Bring her back in one piece. Or two pieces. I can fix two.","Bolt|Take the Scroll. It wants to see where it’s going.","Panic|Cast off!"],
	"3:0":["Dina-Mite|So you’re the flying bathtub.","Panic|Skiff.","Dina-Mite|Whatever. The pods are landing on the market twice an hour now.","Dina-Mite|If you can hold the rug, I can get everyone under the bed."],
	"3:4":["Dina-Mite|The market guard is six toys and a slingshot.","Snap|Seven. I count.","Dina-Mite|Then we hold the rug together. When the shells open, aim for the heads.","Dina-Mite|On my count. Three, two… now!"],
	"3:6":["Dina-Mite|The Scroll shows a tunnel under the toy chest. Straight down to the Sandpit.","Panic|Dazzle’s signal is right under us.","Dina-Mite|I’ll hold the market. Go and bring her back."],
	"4:2":["Dazzle|Panic? Is that really you?","Panic|Who else would crawl through a sandpit for you?","Dazzle|Nobody. That’s the problem. I thought I’d never see you again.","Dazzle|The pilots are still out there. Nina and Tim. They fly the pods."],
	"4:3":["Dazzle|The keystone. They pulled it out of the city to bring the buildings down.","Dazzle|Set it against the Scroll. Only the right pieces will glow."],
	"4:4":["Snap|Radio check. Is everybody there?","Panic|Everybody. Even Dazzle.","Snap|Everybody together. Nobody walks back alone."],
	"5:3":["Dina-Mite|Survey tools. And a logbook.","Dazzle|Look, they log every landing. Nina and Tim flew those pods.","Snap|Then they know exactly where we are. They’re circling back."],
	"5:5":["Snap|Is that… they saved the fire station!","Panic|We’re home. We’re actually home."],
	"6:0":["Gus|One building standing. The fire station. That’s our toolbox now.","Gus|Use the Scroll to match each foundation. It remembers what stood there.","Panic|I remember too. The bakery. The hotel with the blue canopy."],
	"6:5":["Dazzle|Leave the road to Brookhollow open. They’re family now.","Gus|I’ll pave it myself.","Panic|Put the keystone in. Let’s see the lights come back."],
	"7:0":["Bolt|You came! Every lantern in my library was folded here, on these hills.","Bolt|Tonight Lantern Hills lights them for everyone the shower took.","Panic|Even the ones we never found?","Bolt|Especially those."],
	"7:1":["Dazzle|There you are. I’ve been watching the Scroll all evening.","Dazzle|It found one more shell. It came down behind the North Shrine, and it hasn’t opened.","You|Shells that haven’t opened usually open at the worst moment.","Dazzle|That’s why I came to you and not the festival committee."],
	"7:5":["Dazzle|It’s under the sanctuary floor. It isn’t a nest.","Dazzle|It’s a beacon. Every lantern we light tells them where to land.","Dina-Mite|Then the whole hill is a landing strip. Here they come!"],
	"7:8":["Panic|Will you light it with me?","Panic|For everyone who didn’t make it back. And for everyone who did."],
}

## Friends who walk with you (and shoot) from this beat on, outside patrols.
static func party(ep: int, beat: int) -> Array:
	if ep==1 and beat>=9: return ["princessPanic","sergeantSnap"]
	if ep==4 and beat>=3: return ["duchessDazzle"]
	return []

const INN := Vector3(-9.8,0,-9.4)

## Extra steps played before a beat: [verb, goal, place, last line, payload]. Payload keys: kinds (aliens),
## chats (camp: toy id -> lines), stay (camp: friends keep their places), rest (camp prompt), with (patrol
## friends), ambush ([[fraction of the way, kinds]]), lines ([[fraction, line]]), before / after (talk
## scenes), first (play before the beat's field missions instead of after them).
static func extras(ep: int, beat: int) -> Array:
	match "%d:%d" % [ep,beat]:
		"1:4": return [["swarm","Survive the ambush on the ridge",W.trail(70),"You|Those weren’t bugs. They had guns.",
			{"kinds":["stalker","stalker","trooper"],"before":["You|Something’s moving in the ferns. Too big for a hatchling.","You|…That one’s standing up."]}]]
		"1:9": return [
			["camp","Catch your breath at the gate",W.trail(-7),"Snap|Rest’s over. The map, then Brookhollow.",{"first":true,"chats":{
				"princessPanic":["Panic|Can I tell you something stupid?","You|Always.","Panic|When the car flipped, my first thought wasn’t the aliens. It was that Dazzle borrowed my scarf and I wanted it back.","Panic|Now I’d give her every scarf I own.","You|We’ll get her back. Scarf and all."],
				"sergeantSnap":["Snap|You’re handy with that blaster. Where did you train?","You|The woods. Today.","Snap|Best school there is. Fail a lesson and you don’t come back for the next one.","Snap|Those soldiers on the ridge. You saw how they move? They flank. They wait for you to reload.","Snap|Hatchlings bite. Those things think. Aim for the heads."]}}],
			["patrol","Lead Panic and Snap through the dark woods",W.trail(-60),"Snap|That’s the worst of it. The map should be just ahead.",{"first":true,"with":["princessPanic","sergeantSnap"],
				"ambush":[[0.3,["stalker","stalker","hatchling","hatchling"]],[0.72,["trooper","trooper","spitter"]]],
				"lines":[[0.04,"Panic|It’s so dark under the trees."],[0.16,"Snap|Stay in the middle of the path. Watch the ferns."],[0.5,"Panic|Do you hear that? Clicking."],[0.9,"Snap|Good. Keep it moving."]]}]]
		"2:2": return [["camp","Supper at the inn",INN,"Gus|Right. Sleep’s for later. Let’s go and get those materials.",{"rest":"Get back to work","chats":{
				"gearboxGus":["Gus|Eat. You look like a toy that walked through a forest.","You|I did.","Gus|That mill’s turned for sixty years. One shell and the wheel stops. Makes you think.","Gus|What it makes me think is: build a better wheel."],
				"sergeantSnap":["Snap|I count the doors in every room I sleep in. This inn has four.","You|Is that good?","Snap|Four ways in. Four ways out. Depends who’s using them."],
				"princessPanic":["Panic|Dazzle hid a book here. Of course she did. She used to hide my diary in the cookbook.","Panic|I never found it. Mum did.","Panic|…I miss being annoyed at her."]}}]]
		"2:5": return [["camp","Tea at the inn after the raid",INN,"Panic|The Scroll’s glowing. Let’s see what it found.",{"chats":{
				"gearboxGus":["Gus|Not one of them got past the pump. Not one.","Gus|My grandad built those pads for fireworks. Never thought they’d hold turrets."],
				"boltBuddy":["Bolt|I don’t usually leave the library. But the library was very loud tonight.","Bolt|The Scroll kept drawing the same shape while you fought. A long hull, lying in the river."],
				"princessPanic":["Panic|You were amazing out there.","You|The turrets did most of it.","Panic|The turrets didn’t run back for the old lady with the teapot."],
				"sergeantSnap":["Snap|Leeches go for power. Pumps, wheels, generators. Remember that.","Snap|Troopers go for you. Remember that too."]}}]]
		"2:7": return [["patrol","Walk the brook with Snap",J.valley(Vector3(-3,0,-21)),"Snap|Footbridge is clear. Grab that mast.",{"with":["sergeantSnap"],
				"ambush":[[0.3,["hatchling","hatchling","stalker","stalker"]],[0.7,["trooper","spitter","trooper"]]],
				"lines":[[0.04,"Snap|Gus says the brook runs uphill now. I say we don’t drink it."],[0.5,"Snap|Tracks. Lots of them. They came up out of the water."],[0.92,"Snap|There’s the footbridge."]]}]]
		"3:4": return [["swarm","Stop the brute climbing off the desk",Vector3(3,0,-4),"Dina-Mite|That big one nearly took the stall with it.",
			{"kinds":["brute","hatchling","hatchling","hatchling"],"before":["Dina-Mite|Something big just came off the desk. Big big.","Dina-Mite|Its front is all armour. Get round the back, or hit it while it gets its breath back after a charge!"]}]]
		"3:6": return [["camp","Catch your breath under the bed",Vector3(-9,0,9.8),"Dina-Mite|Tunnel’s under the toy chest. Go and get your sister.",{"chats":{
				"dinaMite":["Dina-Mite|Two waves. Two! And the market’s still standing.","Dina-Mite|I used to blow things up for fun. Block towers, bridges. Now I blow up aliens.","You|Is it better?","Dina-Mite|The pay’s worse. The applause is better."],
				"sergeantSnap":["Snap|You saw how they did it? Raiders in front, the real ones behind.","Snap|They use our own toys as a shield. Pick your targets."],
				"captainClick":["Vendor|You came back for my children. I won’t forget that.","Vendor|Here. An apple. It’s plastic, but it’s the thought that counts."],
				"boltBuddy":["Bookseller|The children are asleep behind the dictionaries. Safest place in the market.","Bookseller|Nobody ever looks in a dictionary."]}}]]
		"4:1": return [["swarm","Fight off the dune stalkers",W.dune(0,8),"Radio|They burrow! Keep moving and watch the sand!",{"first":true,"kinds":["stalker","stalker","stalker","spitter"],
			"before":["Radio|Panic here. Something’s under the sand right where you’re standing.","You|Under the—"]}]]
		"4:3": return [["camp","Rest with Dazzle by the cage",W.dune(-5,-8),"Dazzle|Right. Let’s go and steal their keystone.",{"chats":{
				"duchessDazzle":["Dazzle|Thirty-one days. I scratched them on the bars.","You|What did they want with you?","Dazzle|My crown. The radio inside it. They used it to listen to the city.","Dazzle|Every call, every plan the guard made. They heard it all.","Dazzle|So I sang into it. Every night. Very badly.","Panic|That was you? We thought the radio was broken!"],
				"princessPanic":["Panic|She’s thinner. And meaner.","Panic|I’m so happy I could cry. I won’t. But I could."]}}]]
		"5:1": return [["patrol","Lead the convoy through the hollow",W.trail(-96),"Snap|That’s the hollow behind us. Keep moving.",{"first":true,
				"ambush":[[0.25,["stalker","stalker","stalker"]],[0.6,["trooper","trooper","hatchling","hatchling"]],[0.85,["brute"]]],
				"lines":[[0.04,"Dazzle|I know these woods. I was carried through them."],[0.45,"Dina-Mite|Contact left! No, right! Everywhere!"],[0.8,"Snap|Big one on the path. Spread out!"]]}]]
		"5:3": return [["camp","Camp at the halfway post",W.trail(46),"Snap|Sun’s going. Pack up, we’re moving.",{"chats":{
				"duchessDazzle":["Dazzle|Do you know what I missed most in the cage? Arguing.","Dazzle|Panic, tell them the fountain goes in the middle of the square.","Panic|By the hotel!","Dazzle|See? I missed this."],
				"dinaMite":["Dina-Mite|My arms are going to fall off. Actually off. I’m a toy, it could happen.","Dina-Mite|Worth it, though. That stone is the whole city."],
				"sergeantSnap":["Snap|When we get back I’m going to sleep for a week.","Snap|Then I’m going to build a wall round the table. A big one.","Snap|…With a gate. For Brookhollow."],
				"princessPanic":["Panic|Thank you. For all of it. You didn’t have to come.","You|You’d have come for me.","Panic|I’d have come for you with a much worse plan."],
				"boltBuddy":["Bolt|I left the library for the first time in eleven years.","Bolt|Turns out the world is mostly outside. Who knew."]}}]]
		"6:3": return [["swarm","Clear the troopers from the high street",Vector3(0,0,2),"Snap|Street’s clear. Now the pilots.",
			{"kinds":["trooper","trooper","trooper","stalker","stalker"],"before":["Snap|Pods on the high street! Troopers coming out!","Panic|In our city? NOT in our city!"]}]]
		"6:5": return [["camp","Sunset on the plaza",Vector3(5,0,-4),"Gus|Right. Let’s put that keystone back where it belongs.",{"chats":{
				"gearboxGus":["Gus|Apartments, hotel, town hall. Not bad for a week’s work.","Gus|The fire station’s keeping the tea warm."],
				"duchessDazzle":["Dazzle|I watched that mothership from the cage, you know. Every night.","Dazzle|I swore I’d see it fall. I didn’t think I’d be the one cheering."],
				"princessPanic":["Panic|The bakery’s next. Then the fountain. In the middle. Don’t tell Dazzle I said that."],
				"sergeantSnap":["Snap|Nina and Tim are in the brig. They keep asking for snacks.","Snap|I’ve been giving them Gus’s biscuits. That’s punishment enough."],
				"dinaMite":["Dina-Mite|I was going to blow up the last pod. Gus says it’ll make a lovely planter."]}}]]
		"7:2": return [["camp","Enjoy the festival",J.lantern(Vector3(3,0,-7.5)),"Snap|Chewed lanterns on the north steps. Come and look.",{"stay":true,"rest":"Head for the north steps","chats":{
				"boltBuddy":["Bolt|I folded six hundred lanterns this year. My fingers are paper cuts all the way down.","Bolt|Worth it. Look at them float."],
				"duchessDazzle":["Dazzle|There’s a shooting gallery by the prize stall. Ducks. I’m very good at ducks.","You|Is that a challenge?","Dazzle|It’s a prophecy."],
				"sergeantSnap":["Snap|I’m off duty. Officially. I’m just standing here with my blaster for fun."],
				"dinaMite":["Dina-Mite|They wouldn’t let me do fireworks. Something about the last festival.","Dina-Mite|The bridge grew back. Mostly."],
				"princessPanic":["Panic|Come here. Look. You can see Toy City from up here. Every window lit.","Panic|We did that."]}}]]
	return []

## Chapter-wide alien waves where a route beat used to say only "N hatchlings" (index = payload of the beat).
static func swarm(ep: int, beat: int, payload) -> Array:
	match "%d:%d" % [ep,beat]:
		"5:2": return ["hatchling","hatchling","hatchling","stalker","stalker","trooper","trooper"]
		"5:4": return ["brute","trooper","trooper","spitter","hatchling","hatchling","hatchling"]
		"7:3": return ["hatchling","hatchling","hatchling","stalker","stalker"]
	return []

## When a boarding party's raiders are down, their shells open: the second half of a battle is alien troops.
static func boarders(n: int) -> Array:
	return ["trooper","stalker","stalker"] if n<=2 else ["trooper","trooper","stalker","stalker","spitter"]
