extends RefCounted
## Fallen City between the fights: talk scenes (the camera cuts between the speakers), camps (a safe place to
## stop, chat to everyone and heal), patrols with friends, and the alien troops. The route in journey.gd keeps its
## beat numbers (saves and missions use them); the steps here are extras played BEFORE a beat ("ep:beat").
const W = preload("res://scripts/story/world.gd")
const J = preload("res://scripts/story/journey.gd")

## Who is speaking -> their toy in world.cast (talk-scene camera). Anyone else (Radio, Villager) gets a shot of you.
const SPEAKERS := {"Panic":"princessPanic","Snap":"sergeantSnap","Gus":"gearboxGus","Bolt":"boltBuddy","Dazzle":"duchessDazzle",
	"Dina-Mite":"dinaMite","Vendor":"captainClick","Bookseller":"boltBuddy","Medic":"sparky","Sparky":"sparky","Captain Click":"captainClick","Nina":"nitroNina","Tim":"turboTim","Marlow":"mechaMax","Flicker":"boltBuddy","Mabel":"sparky"}

## Played when a chapter starts (once a session; not again after a restart).
const INTRO := {
	1:["You|…Ow. The car’s on its roof.","You|Panic? PANIC!","You|Her seat’s empty. The door’s been torn clean off.","Radio|…kshh… any survivors on the south road… regroup… kshh…","You|Only the knife made it through. Fine. Let’s find her."],
	2:["Snap|Welcome to Brookhollow. Population forty, plus everyone who ran here last night.","Panic|It’s so quiet. Are we sure they didn’t follow us?","Snap|They followed. They always follow. That’s why the lanterns stay low.","Snap|Spend brass at the armory beside the well. The library takes brass too."],
	3:["Panic|We made it! The skiff only lost one motor. And most of my hair.","Radio|Dina-Mite, market watch. If that’s you in the flying bathtub, get down here.","Panic|Flying bathtub. Rude. Come on, she’ll be by the stalls."],
	4:["You|It’s hot down here. And the sand keeps… moving.","Radio|Panic here. Those tracks are fresh. Something big dragged something small this way.","Radio|Dazzle’s signal is getting stronger. Read the tracks."],
	5:["Snap|Right. Five of us, one keystone and a very long walk.","Dazzle|They carried me here in a cage. I’d like to leave on my own feet.","Dina-Mite|I’ll take the heavy end. Somebody else take the complaining.","Panic|That’s me. I’ll do the complaining.","Snap|Stay with the lights. We’re going back up."],
	6:["Gus|Morning. Bad news first: the city’s flat.","Panic|What’s the good news?","Gus|We’ve got a Scroll, a keystone and a lot of very angry builders."],
	7:["Panic|Look at it. Every lantern in the hills, all at once.","Dazzle|The last time I saw this many lights in the sky, they were coming down to grab me.","Panic|Tonight they’re just lanterns. The whole city came out. Bolt’s waiting by the fountain."],
	8:["Snap|Four days since the festival. We turned their beacon round. It told every lost toy out there to come home.","Panic|So where are they? The road’s empty.","Dazzle|Bolt counted forty lanterns on the road last night. They all stopped here. Then they went out.","Snap|Restored Reels. A film studio. I don’t like places where the doors are painted on."],
	9:["Panic|It’s snowing! It’s actually snowing!","Dazzle|Panic. Look past the snow.","Panic|…Where are the lights? Brookhollow, the market… there’s nothing out there.","Snap|We’re the last window lit. Find Gus."],
}

## Played when the beat starts (before any enemies move).
const BEFORE := {
	"2:1":["Villager|Look! In the sky!","Snap|Shells! Coming down right on the square!","Snap|Get the villagers into the inn. We hold the square!"],
	"2:7":["You|The shell’s cracking wider…","You|Something big is climbing out of it!"],
	"3:1":["Dina-Mite|Pods! Three of them, right on the rug!","Snap|Raiders in front. When the shells crack, the real ones come out behind them.","Dina-Mite|Then we crack them first."],
	"3:4":["You|It’s so dark under here.","You|The bookseller said they answer a whistle. Here goes."],
	"3:5":["Child|That’s it! The thing by the slats! It woke up when we giggled!"],
	"3:9":["You|The blocks are moving. Something lives in this chest!"],
	"3:13":["Dina-Mite|Pods in the sky! Every one is heading for a lamp!","Dina-Mite|Put the lamps out before they land!"],
	"3:14":["Dina-Mite|Here they come anyway! On my count!"],
	"4:1":["Dazzle|I can hear you! Listen: it only opens its shell after it strikes.","Panic|What does?","Dazzle|The Warden. Don’t be where it lands!"],
	"4:4":["Radio|Dazzle here. The storm rolls in every few seconds. When it does, get under a rock!"],
	"4:9":["You|The drawbridge is chained up. Two anchors on the gate towers."],
	"4:14":["Dazzle|Here they come! From every side!","Snap|Hold the camp! Nobody touches the keystone!"],
	"6:3":["Nina|Well, well. The bathtub crew.","Tim|We had a nice thing going. You took our prisoner, our keystone and our ship.","Nina|Tim, sight down the street. I’ll cover the square."],
	"7:6":["Dina-Mite|Pods! Coming straight down on the shrine!","Snap|Hold the terrace. Nobody touches that beacon."],
	"8:1":["Marlow|Oh no. Not again. The ushers are back.","Snap|Those aren’t ushers."],
	"8:4":["You|Searchlights. Four of them. If I keep to the flats I can make it across."],
	"8:5":["You|One projector. Four mirrors. And a picture of home the size of a house.","You|Turn them until the light lands on that screen."],
	"8:8":["Loudspeaker|QUIET ON SET. WE HAVE A NEW LEAD.","You|I didn’t audition.","Loudspeaker|EVERYBODY AUDITIONS."],
	"8:12":["Snap|Four of them. Same crown, same voice, same terrible opinion of my hat.","Panic|Ask what she remembers. The cage was thirty-one days. She hums three notes. And the fountain goes in the middle of the square.","Panic|The fakes get something wrong. They always get something wrong."],
	"9:2":["Snap|Movement on the high street! They’re climbing the lamp posts!"],
	"9:4":["You|It’s so cold up here. The candles are still standing. If I light them, I can warm up at each one."],
	"9:8":["You|Three glass keys. A lot of nutcrackers.","You|…That one was facing the other way."],
	"9:12":["Gus|It’s lit! The flame’s in the star! Hold them off while it warms up!","Tim|They’re coming up both ends of the street!","Snap|Then we stand in the middle."],
	"9:13":["Lamplighter|LITTLE CITY. SO BRIGHT. SO LATE.","Nina|That’s it. That’s the thing we flew for.","Dazzle|You used my voice to bring them in.","Lamplighter|I LIKED YOUR SONG.","Panic|Oh, you are SO getting popped."],
}

## Played when a beat is done (in place of its one line in journey.gd).
const TALKS := {
	"2:0":["Snap|Look at them. The whole south road, sleeping in a village square.","Villager|Those weren’t rocks that fell. We watched the shells split open.","Snap|Alien troops came out. Not hatchlings. Soldiers.","Panic|We met a few in the woods. They don’t miss twice."],
	"2:1":["Snap|That’s the lot. Everybody all right?","Villager|Thanks to you. Thanks to all of you.","Snap|Gus will want to hear about this. He’s on the mill path."],
	"2:2":["Gus|Gearbox Gus. Millwright. You’re the one who walked out of the woods with a knife?","You|It was mostly running.","Gus|Smart. Listen. They raided the mill and took our blueprints, the plans for the whole valley.","Gus|But Dazzle came through here first. She hid a copy in a book you can’t read in daylight.","Panic|That’s her. She always hid things in books.","Gus|Bolt at the library will know which one. Go on up."],
	"2:3":["Bolt|Shh. Mind the lanterns, they’re older than the valley.","Bolt|Dazzle sat right there and asked me how to remember a place that might not exist tomorrow.","Bolt|So I told her about the Truth Scroll. It remembers the shape of a place. Your city. Their ship. Even their prison.","Bolt|I can print one. I need two things I don’t have.","Bolt|Star ink, from inside a fresh shell. One came down in the meadow east of here.","Bolt|And the archive seal. Old Fennick buried it in Hollow Quarry, west of the village, when the first shells fell.","Panic|A crater and a quarry. Easy.","Bolt|Rest first. Talk to people. Spend your brass with Gus, and take a friend. Nobody goes out there alone."],
	"2:5":["You|There it is. Split open like an egg.","You|The ink’s pooling in the cracks. Three good spots."],
	"2:6":["You|Three jars of star ink. It’s warm.","You|And the shell’s still humming."],
	"2:8":["Bolt|Star ink! Oh, it’s wriggling. Lovely.","Bolt|Now the seal. Have a breather first. You’ve earned it."],
	"2:10":["You|The pit. Fennick said the ground would tell me.","Radio|Gus here. There’s an old detector in your pack. It hums near brass. Follow the hum."],
	"2:12":["Bolt|Fennick’s own seal. I haven’t seen it since I was an apprentice.","Bolt|Come up to the library when you’re ready. We bind the Scroll tonight."],
	"2:14":["Bolt|Hold it up to the light. There. The ink knows where it is.","Panic|It’s drawing the river. And something lying in it.","Bolt|A hull in the reeds. That wreck wasn’t on the map before.","Gus|And something else on the map. Coming down the valley. Lots of them.","Gus|They’re coming for the village tonight."],
	"2:15":["Gus|Motors on. Mast up. Sail… mostly on.","Panic|It’s beautiful. It’s terrible. It’s beautiful.","Snap|The Bedroom is taking refugees. The next wave is heading straight for them."],
	"2:16":["Gus|Bring her back in one piece. Or two pieces. I can fix two.","Bolt|Take the Scroll. It wants to see where it’s going.","Panic|Cast off!"],
	"3:0":["Dina-Mite|So you’re the flying bathtub.","Panic|Skiff.","Dina-Mite|Whatever. The pods are landing on the market twice an hour now.","Dina-Mite|If you can hold the rug, I can get everyone under cover."],
	"3:1":["Snap|Raiders down.","Dina-Mite|The fruit stall! Captain Click’s still out there!"],
	"3:2":["Captain Click|You came for me! I’ll never complain about prices again.","Bookseller|My children! They ran under the bed when the pods came. All three!","Dina-Mite|Everyone take a breath. Talk to people, gear up. Then we go and get them."],
	"3:6":["Bookseller|My babies! You’re filthy! I’m so happy!","Child|We saw a monster! It had a gun! It was SO cool!","Dina-Mite|Next the toy chest. The Scroll says the tunnel starts at the bottom of it."],
	"3:8":["You|The latch is stiff… there!","You|Uh oh. Something heard that."],
	"3:11":["Dina-Mite|The tunnel’s open? Then there’s one thing left before you go.","Dina-Mite|The lamps. Every lamp in the market is a landing light. Tell me when you’re ready."],
	"3:13":["Dina-Mite|Lights out. Rug’s dark.","Snap|Dark means they’re blind. And angry."],
	"3:14":["Dina-Mite|That’s the vanguard broken.","Panic|Dazzle’s signal is right under us. The tunnel.","Dina-Mite|I’ll hold the market. Go and bring her back."],
	"4:2":["Dazzle|Panic? Is that really you?","Panic|Who else would crawl through a sandpit for you?","Dazzle|Nobody. That’s the problem. I thought I’d never see you again.","Dazzle|Everyone they took is here, in the cages. We’ve made a sort of camp.","Dazzle|The pilots took the keystone somewhere. We need their scout ship’s nav core to find it."],
	"4:7":["Dazzle|The core! Let me see… it shows the old sandcastle.","Dazzle|That’s where they took the keystone. Of course it is. They love a view."],
	"4:12":["Dazzle|You got it! Now everything down here knows we’ve got it.","Dazzle|Rest. Talk to people. Then we hold the camp and run."],
	"4:14":["Dazzle|That’s the last of them…","Dazzle|…no. The ground’s shaking. The whole nest is coming down!"],
	"4:15":["Snap|Radio check. Is everybody there?","Panic|Everybody. Even Dazzle.","Snap|Everybody together. Nobody walks back alone."],
	"1:6":["You|Panic! You’re in one piece!","Panic|Mostly. I went through the windshield. Snap pulled me out of a bush.","Panic|You came through the woods on your own? With a knife?","You|And two blasters I found on the way. Those things are everywhere.","Panic|Then we stick together from now on. Snap saw what happened to the convoy."],
	"1:7":["Snap|Sergeant Snap, toy guard. What’s left of it.","Snap|A pod opened on the table. Something dragged a girl inside. She dropped this.","Panic|That’s Dazzle’s crown. My sister’s crown.","Snap|Then she was alive when they took her. Pods don’t carry the broken ones.","You|Where do the pods go?","Snap|Down. Always down. Raise the gate and we’ll talk on the move."],
	"1:8":["Panic|Dazzle sent a distress call before they took her. It came from the Sandpit.","Snap|The Sandpit’s half a room away and full of things that bite.","Panic|Then we’d better start walking. Help me get her back."],
	"1:9":["Panic|This is her handwriting! She marked the library in Brookhollow.","Snap|Brookhollow took in half the south road last night. If anyone’s seen a pod, they have."],
	"1:10":["Panic|See that light? That’s home for now.","Snap|Keep your blaster out until we’re through the gate."],
	"5:3":["Dina-Mite|Survey tools. And a logbook.","Dazzle|Look, they log every landing. Nina and Tim flew those pods.","Snap|Then they know exactly where we are. They’re circling back."],
	"5:5":["Snap|Is that… they saved the fire station!","Panic|We’re home. We’re actually home."],
	"6:0":["Gus|One building standing. The fire station. That’s our toolbox now.","Gus|Use the Scroll to match each foundation. It remembers what stood there.","Panic|I remember too. The bakery. The hotel with the blue canopy."],
	"6:5":["Dazzle|Leave the road to Brookhollow open. They’re family now.","Gus|I’ll pave it myself.","Panic|Put the keystone in. Let’s see the lights come back."],
	"7:0":["Bolt|You came! Every lantern in my library was folded here, on these hills.","Bolt|Tonight Lantern Hills lights them for everyone the shower took.","Panic|Even the ones we never found?","Bolt|Especially those."],
	"7:1":["Dazzle|There you are. I’ve been watching the Scroll all evening.","Dazzle|It found one more shell. It came down behind the North Shrine, and it hasn’t opened.","You|Shells that haven’t opened usually open at the worst moment.","Dazzle|That’s why I came to you and not the festival committee."],
	"7:5":["Dazzle|It’s under the sanctuary floor. It isn’t a nest.","Dazzle|It’s a beacon. Every lantern we light tells them where to land.","Dina-Mite|Then the whole hill is a landing strip. Here they come!"],
	"7:8":["Panic|Will you light it with me?","Panic|For everyone who didn’t make it back. And for everyone who did."],
	"8:0":["Marlow|You’re not on my call sheet. Are you extras?","Snap|We’re looking for forty lost toys.","Marlow|Ah. Then you’ve seen the picture. Marlow, stage manager. Come away from the road, quickly.","Marlow|Something’s been running our projector. It isn’t showing our film."],
	"8:1":["Marlow|Those were not my ushers. Mine say please.","Dazzle|They were guarding the road. Why guard a road?","Marlow|Ask Flicker, by the temple. He’s the projectionist. He hasn’t slept."],
	"8:2":["Flicker|I threaded a chariot race. I swear I did. And up came a city. Your city. Every window lit.","Flicker|The lost ones saw it from the road. They cried. Then they walked right into the picture.","Panic|Into it?","Flicker|There’s no city behind a screen. There’s a door, and a lorry, and the soundstage.","Dazzle|It’s showing them home. That’s the cruellest thing I ever heard.","Flicker|Break the picture on the backlot, and nobody else gets fooled."],
	"8:5":["You|The whole city just curled up and burned.","You|There’s nothing behind it. Just sky.","Radio|Flicker here! The light on the road’s gone out! They’ve stopped coming!"],
	"8:6":["Marlow|I saw the smoke from the forum. Best thing we’ve ever shot.","Flicker|Forty of them are still on the soundstage. It won’t open for me. It only opens for actors."],
	"8:8":["Loudspeaker|CUT.","Loudspeaker|…PRINT IT. DOORS.","You|I want that in writing."],
	"8:9":["Lost toy|Is this Toy City? The picture said it was Toy City.","You|No. But I know the way to the real one.","Lost toy|Is the fountain really in the middle of the square?","You|Don’t start."],
	"8:10":["Marlow|Forty toys. That’s everybody. Tea’s on the temple steps.","Snap|Hold on. Dazzle, weren’t you just over there?","Dazzle|I’ve been here the whole time.","Snap|…Then who’s that?"],
	"8:13":["Flicker|Here goes. No label. Cold as a windowsill.","Panic|Is that… our plaza?","Flicker|There’s snow in it. This isn’t a film. This is now.","Dazzle|There’s something walking behind the hotel. Something tall."],
	"9:0":["Gus|First snow. Pretty, isn’t it. I’d enjoy it more if the south road hadn’t gone dark.","Gus|Brookhollow went at four. The market at five. No smoke, no noise. Just off, like somebody pinched the wick.","Snap|The reel showed something tall, walking.","Gus|Then you want a word with our guests."],
	"9:1":["Nina|Took you long enough. We’ve been saying it for weeks and all we get is biscuits.","Nina|It’s called the Lamplighter. It sent the shells. It built the beacons. It eats light.","Tim|Lamps, windows, fires. It gathers toys together so they’ll light more of them. Then it has supper.","Dazzle|How do you stop it?","Nina|Nobody has. But there’s one flame it could never swallow. Out on the window sill.","Tim|And you’d need a way to throw it. Glass. Good glass."],
	"9:2":["Snap|They went for the lamps. Every one of them. They walked straight past me.","Panic|I’ve never been so insulted and so relieved."],
	"9:4":["You|Five candles. You can see them all from here.","You|And there’s the flame. It’s tiny. It’s still burning."],
	"9:6":["Dazzle|Give it here. I’ll keep the wind off it.","Gus|Now the glass. There was a star, on top of the big tree, years back. It’ll be in the attic with the rest of Christmas.","Dina-Mite|I don’t like that attic."],
	"9:8":["You|Three keys. And they’ve stopped. They’ve all stopped.","You|…Thank you for your service. Please stay there."],
	"9:10":["Gus|Look at the size of it. That’ll throw a beam to the moon.","Gus|I’ll build the mount. You talk to people. Might be a long night."],
	"9:12":["Panic|The street lamps are going out. One at a time.","Snap|Close up! Backs together!"],
	"9:13":["Nina|…It’s out. It’s actually out.","Tim|I can’t hear it any more. I’ve heard it my whole life.","Panic|Is everyone here? Is everyone HERE?","Snap|All here. All of us. I counted twice.","Gus|Then somebody light that star. It’s dark, and I’ve got a hotel to look at."],
	"9:14":["Dazzle|Everybody ready?","Panic|Together. On three notes."],
}

## Friends who walk with you (and shoot) from this beat on, outside patrols.
static func party(ep: int, beat: int) -> Array:
	if ep==1 and beat>=9: return ["princessPanic","sergeantSnap"]
	if ep==8 and beat==1: return ["sergeantSnap","princessPanic"]
	if ep==9 and beat==2: return ["sergeantSnap","duchessDazzle"]
	if ep==9 and beat in [12,13]: return ["princessPanic","duchessDazzle","nitroNina","turboTim"]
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
