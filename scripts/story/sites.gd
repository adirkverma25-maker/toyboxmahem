extends RefCounted
## Fallen City chapters 8 and 9 (The False City on Restored Reels, First Snow in Toy City): the four excursion
## sites, who is in town, and everything they say. journeys.gd asks here for any chapter from 8 up. The jobs
## themselves (searchlights, mirrors, takes, the line-up, candles, nutcrackers, the Lamplighter) are in acts.gd.

const HALF := 32.0

# ------------------------------------------------------------------ townsfolk
static func people(ep: int) -> Array:
	match ep:
		8: return [
			["snap","sergeantSnap","Snap",Vector3(-10,0,4),true],
			["panic","princessPanic","Panic",Vector3(-2,0,10),true],
			["dazzle","duchessDazzle","Dazzle",Vector3(4,0,-9),true],
			["marlow","mechaMax","Marlow",Vector3(-6,0,9),false],
			["flicker","boltBuddy","Flicker",Vector3(-4,0,-9),false],
			["maximus","rexRampage","Maximus",Vector3(8,0,11),false],
			["extra","blockhead","Extra No. 4",Vector3(-11,0,12),false],
			["wardrobe","brickette","Wardrobe",Vector3(11,0,-3),false]]
		9: return [
			["dina","dinaMite","Dina-Mite",Vector3(6,0,-10),true],
			["panic","princessPanic","Panic",Vector3(-4,0,8),true],
			["dazzle","duchessDazzle","Dazzle",Vector3(8,0,11),true],
			["nina","nitroNina","Nina",Vector3(-10,0,6),true],
			["tim","turboTim","Tim",Vector3(-10,0,9),false],
			["snap","sergeantSnap","Snap",Vector3(-7,0,3),true],
			["gus","gearboxGus","Gus",Vector3(0,0,-9),false],
			["mabel","sparky","Mabel",Vector3(10,0,2),false],
			["click","captainClick","Captain Click",Vector3(-4,0,-12),false]]
	return []

static func armory(ep: int) -> Vector3:
	return Vector3(5,0,8.6) if ep==8 else Vector3(-14,0,8)

const TALK := {
	8:{
		"snap":{"about":["Snap|I came for a quiet walk after the festival. That was four days ago.","Snap|I don’t do quiet walks any more. Something always falls on them."],
			"news":[["Snap|The backlot’s west. Searchlights on towers, going round and round.","Snap|Lights sweep in a pattern. Watch it twice, walk it once. And keep something solid between you and the tower."],
				["Snap|One wall down. Now the soundstage, east road.","Snap|Forty toys went in there with their suitcases. I want forty toys out."],
				["Snap|All forty are back. I counted them myself. Twice.","Snap|I also counted four Dazzles. That’s three more than I’m comfortable with."]],
			"come":["Snap|A film set. Doors that go nowhere. I’ll be checking every one of them."]},
		"panic":{"about":["Panic|I always wanted to be in the pictures. Then I saw what the pictures do to people.","Panic|I’d still take a small part. Something with a cape."],
			"news":[["Panic|That picture of our city… it’s so good. I could see our kitchen window.","Panic|I nearly walked in. If Snap hadn’t grabbed my scarf I’d be in a box."],
				["Panic|You burned a hole in our kitchen window. The fake one. I felt sad for about a second.","Panic|Go and get those toys. They only wanted to come home."],
				["Panic|Listen. My sister hums when she’s nervous. Three notes. Never four.","Panic|She did thirty-one days in that cage. And she’ll tell anyone who stands still that the fountain belongs in the middle of the square.","Panic|One of them out there is her. The rest are something else wearing her face."]],
			"come":["Panic|My big break! Do I get a trailer?","You|You get to run past searchlights.","Panic|So, no trailer."]},
		"dazzle":{"about":["Dazzle|A Duchess does not do her own stunts. This one had to learn."],
			"news":[["Dazzle|It’s mimicking us. The voices on the radio, the lights in the windows. It learned what home looks like.","Dazzle|It learned that from listening. I sang into that crown radio for thirty-one days. I think I taught it."],
				["Dazzle|The machine on the soundstage wants a performance. So give it one it’ll regret."],
				["Dazzle|Ask me anything you like. Go on. The fountain goes in the middle of the square."]],
			"come":["Dazzle|Thirty-one days of singing to nobody. I’m ready for an audience."]},
		"marlow":{"about":["Marlow|Marlow. Stage manager. If it moves, I put tape on the floor where it stops.","Marlow|Eleven productions, no injuries. Then a shell landed in Act Two."],
			"news":[["Marlow|The backlot runs on mirrors. One beam, four mirrors, one very large screen.","Marlow|Turn all four the right way and the beam burns straight through the picture."],
				["Marlow|The soundstage runs itself now. It calls a take, it changes the rules, it drops a monster in.","Marlow|Three takes, then it resets. Survive all three and the doors unlock. Union rules."],
				["Marlow|Everybody back to one, please. And would the spare Duchesses line up by the temple."]]},
		"flicker":{"about":["Flicker|Projectionist. I live in a box with a hole in it. It’s cosier than it sounds.","Flicker|I haven’t slept since the picture changed. I didn’t change it."],
			"news":[["Flicker|I threaded a chariot race. The screen showed Toy City. Every window lit.","Flicker|Lost toys came up the road and walked right into it. The film never even flickered."],
				["Flicker|There’s a hole in the screen now. I can see the sky through it. It’s the best thing that screen ever showed."],
				["Flicker|I found one more reel. No label. It’s cold. It’s never been cold in there.","Flicker|I don’t want to watch it on my own."]]},
		"maximus":{"about":["Maximus|I AM MAXIMUS PLASTICUS, GENERAL OF THE… sorry. Sorry. I’ve been in the costume for nine days.","Maximus|My name’s Kevin."],
			"news":[["Maximus|I charged one of those ushers with my sword. It’s foam. The sword, I mean. The usher was very much not foam."],
				["Maximus|The soundstage takes your blaster off you for the first take. Swords only.","Maximus|I’d lend you mine, but. Foam."],
				["Maximus|If I live through this, I’m doing a comedy next."]]},
		"extra":{"about":["Extra No. 4|I’m in the back of every crowd. If you’ve seen a film, you’ve seen my elbow."],
			"news":[["Extra No. 4|I know every face in this place. Those ushers aren’t union. They’re not even toys."],
				["Extra No. 4|I heard knocking from the prop boxes on the soundstage. Polite knocking."],
				["Extra No. 4|Four Duchesses. I stood next to three of them. They don’t blink."]]},
		"wardrobe":{"about":["Wardrobe|Forty togas, two sewing needles, no assistant. Don’t touch the rack."],
			"news":[["Wardrobe|The flats on the backlot are painted canvas. They won’t stop a searchlight for long, but they’ll stop one."],
				["Wardrobe|The third take is the moon picture. They turn the weight down. Mind your landing."],
				["Wardrobe|I dressed the Duchess this morning. One Duchess. One dress. Do the sums."]]},
	},
	9:{
		"dina":{"about":["Dina-Mite|Market watch, on loan. The rug’s asleep under a foot of snow, so I came where the trouble is."],
			"news":[["Dina-Mite|It put the shells out. All of them, everywhere, in one night. It doesn’t need them now. It’s coming itself.","Dina-Mite|I’d like that on record as the worst good news I’ve ever had."],
				["Dina-Mite|The attic. I was stored there one winter. Something up there moves when you blink.","Dina-Mite|So don’t blink."],
				["Dina-Mite|I put a fuse on everything that would hold one. If this goes wrong, it’ll go wrong loudly."]],
			"come":["Dina-Mite|Cold, dark and full of monsters? You really know how to take a girl out."]},
		"panic":{"about":["Panic|I drove a convoy into a tree, crossed a river in a bathtub and argued with a projector. It’s been a big year."],
			"news":[["Panic|First snow. Dazzle and me used to sit in our window and count the flakes until we fell asleep.","Panic|I’d like to do that again. So let’s win."],
				["Panic|You brought the flame back! It’s so small. It’s so warm.","Panic|Dazzle hasn’t put it down."],
				["Panic|I’m not going to make a speech. I’m going to stand next to you and be terrified. That’s the plan."]],
			"come":["Panic|Second-luckiest scarf, luckiest friend. Let’s go."]},
		"dazzle":{"about":["Dazzle|I was the bait once. Never again. This time I’m holding the hook."],
			"news":[["Dazzle|The winter flame burns out on the windowsill. It’s the one light it never managed to eat.","Dazzle|It’s bitter out there. Move from candle to candle. Don’t stand in the dark."],
				["Dazzle|Now a lens to throw it with. There’s a glass star in the attic, from the top of a very old tree."],
				["Dazzle|Flame and star. When its lantern cracks, it’s only a shadow. We’ve beaten plenty of shadows."]],
			"come":["Dazzle|Lead on. I’ll hum."]},
		"nina":{"about":["Nina|Nitro Nina. Best pilot in any shell. I took the job because I’d never seen a city from above.","Nina|Then I saw one from above, on fire. I didn’t like it as much as I thought I would."],
			"news":[["Nina|It’s called the Lamplighter. It doesn’t want your city. It wants your lights. It eats them.","Nina|We flew for it because it promised we’d never sit in the dark. Funny how that turned out."],
				["Nina|It talks to you in the dark. In voices you like. Don’t answer."],
				["Nina|Shoot the little lanterns first. While they burn, nothing touches it. I’ve seen a whole shell bounce off."]],
			"come":["Nina|You’d trust me out there?","You|Snap will be watching you.","Nina|Snap’s been watching me for weeks. We play cards now."]},
		"tim":{"about":["Tim|Turbo Tim. I drive, she points. I’ve apologised to the hotel. Twice. It’s a building, so."],
			"news":[["Tim|It lit the beacons so the lost ones would gather. More toys, more lamps. More supper."],
				["Tim|Gus gave me a biscuit. A good one, not the punishment ones. I think we’re friends."],
				["Tim|When it goes dark, light the braziers. It can’t hide from three at once."]]},
		"snap":{"about":["Snap|I built the wall. I built the gate in it. I leave the gate open. Don’t tell the others I’ve gone soft."],
			"news":[["Snap|The prisoners want to help. I’ve known worse volunteers. I’ve been a worse volunteer."],
				["Snap|I don’t like attics. Too many corners. Keep your eyes on whatever isn’t moving."],
				["Snap|Everyone who can stand is in the plaza. Everyone who can’t is at a window with a candle.","Snap|Say the word."]],
			"come":["Snap|Right behind you. I brought a coat this time."]},
		"gus":{"about":["Gus|I came for a week to fix a hotel. I’ve got a street named after me now. It’s a short street."],
			"news":[["Gus|Every window in this city I put in myself. I’ll not have some overgrown candle eat them.","Gus|The window ledge is north, up the ladder. Wrap up."],
				["Gus|Give me that star and I can build something to throw the flame with. I’ve got half a lighthouse in my shed."],
				["Gus|It’s built. It’s ugly. It’ll work. Same as everything I make."]]},
		"mabel":{"about":["Mabel|I shut the inn, packed the urn and followed the road you left open. Tea?"],
			"news":[["Mabel|Half of Brookhollow’s come up. They said you’d have done it for them. I said you already did."],
				["Mabel|There’s soup on the fire station steps. It’s free. Nobody’s fighting that thing on an empty stomach."],
				["Mabel|The little ones asked if the lights are going out for good. I told them no. Don’t make me a liar."]]},
		"click":{"about":["Captain Click|Plastic fruit, winter range. The oranges are very popular."],
			"news":[["Captain Click|I left my lamp on, back at the market. The brightest on the rug. This morning it was just… gone. Not broken. Eaten."],
				["Captain Click|Attics keep things. Old things. Some of them were good soldiers once."],
				["Captain Click|Here. A plastic orange. It’s not lucky. I just wanted to give you something."]]},
	},
}

const ARRIVE := {
	"backlot":{"snap":["Snap|Towers left, right and middle. Count the sweep before you move."],"panic":["Panic|It’s all painted on! That’s not a bakery, that’s a plank!"],"dazzle":["Dazzle|A whole street with nobody behind it. I hate how pretty it is."]},
	"soundstage":{"snap":["Snap|One door. It just locked behind us. Of course it did."],"panic":["Panic|There’s a chair with my name on it. Why is there a chair with my name on it?"],"dazzle":["Dazzle|It’s been waiting for a cast."]},
	"sill":{"dina":["Dina-Mite|I can’t feel my fuses."],"panic":["Panic|You can see the whole room from here. It’s all so dark."],"dazzle":["Dazzle|Candles. Someone put these out for travellers, a long time ago. Light them again."],"nina":["Nina|Wind’s from the glass. It gusts. When it does, be near a flame."],"snap":["Snap|Move, warm up, move. No heroics."]},
	"attic":{"dina":["Dina-Mite|Those nutcrackers. Were they facing this way before?"],"panic":["Panic|I don’t like the way that one’s smiling."],"dazzle":["Dazzle|Three glass keys. The star’s locked in that chest."],"nina":["Nina|It’s been in here. It leaves things awake."],"snap":["Snap|They don’t move while you look at them. So look at them."]},
}

# ------------------------------------------------------------------ building the sites
## The sill ends at its outer lip; past that it is a long way down. The other sites are flat floors.
static func local_height(site: String, u: float, _v: float) -> float:
	return -7.0 if site=="sill" and u>16.6 else 0.0

static func build(w, site: String, o: Vector3) -> void:
	match site:
		"backlot": backlot(w,o)
		"soundstage": soundstage(w,o)
		"sill": sill(w,o)
		"attic": attic(w,o)

static func floor_mat(site: String) -> Material:
	match site:
		"backlot": return Real.mat("rock_04",{"tint":"#a39a8c","scale":4.0})
		"soundstage": return Real.mat("wood_floor",{"tint":"#6e5a4c","scale":4.0})
		"sill": return Real.mat("white_planks_clean",{"tint":"#e8f0fb","scale":6.0})
		_: return Real.mat("wood_floor",{"tint":"#7a5c44","scale":3.0})

## A box you can see and bump into.
static func wall(w, p: Vector3, size: Vector3, mat: Material, bevel := 0.0) -> MeshInstance3D:
	w.solid(p,size)
	return w.block(p,size,mat,null,bevel)

static func picture() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture=load("res://assets/ui/maps/toycity.jpg")
	m.albedo_color=Color(1.0,0.93,0.8)
	return m

## Searchlight towers over the backlot (local points; acts.gd hangs the lights on them).
const TOWERS := [Vector3(-13,8,19),Vector3(13,8,14),Vector3(-13,8,9),Vector3(13,8,5)]

static func backlot(w, o: Vector3) -> void:
	var canvas := Real.mat("rough_linen",{"tint":"#d8b98c","scale":2.5})
	var timber := Real.mat("oak_veneer_01",{"tint":"#a77f58","scale":2.0})
	var shades := ["#d9785a","#e3b35c","#6fa3a0","#c9a6c4","#8fae6b"]
	# painted shop fronts, propped up from behind: cover from the lights, lanes between them
	var flats := [[-5,22,5,0],[6,20,5,0],[0,17,4,0],[-8,14.5,5,0],[7,13,4,0],[-1,11.5,4,0],[8,8.5,5,0],[-6,8,5,0]]
	for i in flats.size():
		var f: Array=flats[i]
		var p: Vector3=o+Vector3(f[0],2.0,f[1])
		wall(w,p,Vector3(f[2],4.0,0.25),Real.mat("rough_linen",{"tint":shades[i%5],"scale":2.5}))
		w.block(p+Vector3(0,2.15,0.05),Vector3(f[2]+0.5,0.35,0.5),timber)
		for side in [-1,1]:
			var x: float=side*f[2]*0.28
			w.block(p+Vector3(x,0.45,0.15),Vector3(0.95,1.1,0.06),Mats.glow("#ffdf9a",0.5))
			w.block(p+Vector3(x,0.45,0.19),Vector3(0.07,1.1,0.05),timber)
			var strut: MeshInstance3D=w.block(p+Vector3(x,-0.5,-0.9),Vector3(0.12,3.4,0.12),timber)
			strut.rotation.x=0.5
		w.block(p+Vector3(0,-1.0,0.15),Vector3(0.9,2.0,0.06),timber)
		w.sign_at(["BAKERY","HOTEL","HOME","TOYS","CINEMA","SHOES","BANK","TEA"][i],p+Vector3(0,1.45,0.2),0.007)
	# side walls keep you in the lane; a gate at the end of it
	for side in [-1,1]:
		wall(w,o+Vector3(side*15,2.5,17),Vector3(0.6,5,26),canvas)
		wall(w,o+Vector3(side*9.2,2.5,4),Vector3(12.4,5,0.6),canvas)
		wall(w,o+Vector3(side*3.2,3,4),Vector3(0.9,6,0.9),timber)
		wall(w,o+Vector3(side*22,2.5,-13),Vector3(0.6,5,34),canvas)
		wall(w,o+Vector3(side*18.5,2.5,4),Vector3(7,5,0.6),canvas)
	w.block(o+Vector3(0,5.6,4),Vector3(7.2,0.9,0.5),timber)
	w.sign_at("STAGE ONE",o+Vector3(0,5.6,4.3),0.009)
	for t in TOWERS:
		w.block(o+Vector3(t.x,t.y*0.5,t.z),Vector3(0.5,t.y,0.5),w.steel)
		w.solid(o+Vector3(t.x,t.y*0.5,t.z),Vector3(0.6,t.y,0.6))
	# the big screen: Toy City, every window lit, and nobody home (acts.gd burns it)
	wall(w,o+Vector3(0,6.5,-28.4),Vector3(23,13.2,0.6),w.coal)
	for side in [-1,1]: wall(w,o+Vector3(side*12.2,7,-28),Vector3(1.0,14,1.2),timber)
	var screen := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size=Vector2(22,12.2)
	screen.mesh=quad
	screen.material_override=picture()
	screen.name="picture"
	w.add_child(screen)
	screen.position=o+Vector3(0,6.6,-28.0)
	w.lamp(o+Vector3(0,6,-22),"#ffd9a0",20,1.6)
	# the projector
	var pr: Node3D=w.group(o+Vector3(-19,0,-4))
	w.block(Vector3(0,0.7,0),Vector3(1.6,1.4,1.6),w.steel,pr,0.08)
	w.block(Vector3(0.1,1.6,0),Vector3(2.0,1.0,1.0),w.coal,pr,0.08)
	for x in [-0.55,0.45]: w.mesh(Geo.cylinder(0.62,0.62,0.18,24),w.brass,Vector3(x,2.6,0),pr).rotation.x=PI/2
	w.mesh(Geo.cylinder(0.24,0.3,0.6,14),w.steel,Vector3(1.3,1.5,0),pr).rotation.z=PI/2
	w.solid(o+Vector3(-19,1.2,-4),Vector3(2,2.4,1.6))
	# crates of props to fight round
	for c in [Vector3(-14,0,-20),Vector3(14,0,-8),Vector3(-15,0,-12),Vector3(15,0,-22),Vector3(2,0,-3)]:
		wall(w,o+c+Vector3(0,0.75,0),Vector3(2.2,1.5,1.6),timber,0.05)
	Jn_sign(w,o+Vector3(2.4,0,26.8),"RESTORED REELS")

static func soundstage(w, o: Vector3) -> void:
	var dark := Real.mat("rough_linen",{"tint":"#3b3540","scale":4.0})
	var timber := Real.mat("oak_veneer_01",{"tint":"#8a6547","scale":2.0})
	# four padded walls and a roof; lighting bars overhead
	for side in [-1,1]:
		wall(w,o+Vector3(side*22,6,4),Vector3(0.8,12,48),dark)
		wall(w,o+Vector3(0,6,4+side*24),Vector3(44,12,0.8),dark)
	w.block(o+Vector3(0,12.2,4),Vector3(45,0.4,49),dark)
	for z in [-12,-2,8,18]:
		w.block(o+Vector3(0,10.2,z),Vector3(42,0.16,0.16),w.steel)
		for x in [-14,-5,5,14]:
			w.mesh(Geo.cylinder(0.28,0.42,0.6,10),w.steel,o+Vector3(x,9.8,z))
			w.mesh(Geo.cylinder(0.36,0.36,0.06,12),Mats.glow("#ffe2ae",1.8),o+Vector3(x,9.48,z))
	for p in [Vector3(-11,8.6,-8),Vector3(11,8.6,-8),Vector3(-11,8.6,12),Vector3(11,8.6,12)]:
		w.lamp(o+p,"#ffe2ae",21,2.4)
	# the painted sky behind the set and a half-built temple to hide behind
	var sky := Mats.plastic("#5a8fc4",{"rough":0.9})
	w.block(o+Vector3(0,5,-19.2),Vector3(40,10,0.3),sky)
	for k in 7:
		var cloud: MeshInstance3D=w.mesh(Geo.sphere(1.4,12,8),Mats.plastic("#eef3f8",{"rough":0.9}),o+Vector3(-17+k*5.6,6.4+1.2*sin(k*2.1),-19.0))
		cloud.scale=Vector3(1.8,0.6,0.15)
	var marble := Real.mat("marble_01",{"scale":2.5})
	for c in [Vector3(-9,0,-6),Vector3(9,0,-6),Vector3(-9,0,8),Vector3(9,0,8)]:
		w.mesh(Geo.cylinder(0.75,0.9,5,16),marble,o+c+Vector3.UP*2.5)
		w.solid(o+c+Vector3.UP*2.5,Vector3(1.5,5,1.5))
		w.block(o+c+Vector3.UP*5.1,Vector3(2.1,0.4,2.1),marble)
	for c in [[Vector3(-4,0,1),1.3],[Vector3(5,0,-1),1.3],[Vector3(0,0,-11),1.6]]:
		wall(w,o+c[0]+Vector3.UP*0.6,Vector3(2.6,1.2,1.1),marble,0.05)
	# the camera on its crane, the director's chair, a clapperboard the size of a door
	var cam: Node3D=w.group(o+Vector3(15,0,14))
	w.block(Vector3(0,0.4,0),Vector3(2.4,0.8,2.4),w.steel,cam,0.08)
	w.block(Vector3(-1.4,3.0,-1.6),Vector3(0.3,0.3,6),w.steel,cam).rotation.x=0.6
	w.block(Vector3(-1.6,4.9,-4.0),Vector3(1.0,1.0,1.7),w.coal,cam,0.06)
	w.solid(o+Vector3(15,1,14),Vector3(2.4,2,2.4))
	var chair: Node3D=w.group(o+Vector3(-15,0,15))
	for x in [-0.6,0.6]: w.block(Vector3(x,0.8,0),Vector3(0.1,1.6,1.0),timber,chair)
	w.block(Vector3(0,0.9,0),Vector3(1.2,0.08,0.9),dark,chair)
	w.block(Vector3(0,1.6,-0.45),Vector3(1.2,0.5,0.06),dark,chair)
	w.sign_at("DIRECTOR",Vector3(0,1.6,-0.5),0.0035,chair).rotation.y=PI
	# prop boxes with toys in them, stacked at the back
	for k in 10:
		var p := o+Vector3(-16+k*3.5,0.7,-16.6)
		wall(w,p,Vector3(2.2,1.4,1.6),timber,0.05)
		w.sign_at("PROPS",p+Vector3(0,0,0.84),0.005)
		if k%3==0: wall(w,p+Vector3(0.2,1.3,0),Vector3(1.9,1.2,1.4),timber,0.05)
	Jn_sign(w,o+Vector3(2.4,0,26.4),"RESTORED REELS")

## The candles along the sill (local points), in walking order.
const CANDLES := [Vector3(-4,0,17),Vector3(6,0,8),Vector3(-6,0,-1),Vector3(6,0,-10),Vector3(-3,0,-19)]

static func sill(w, o: Vector3) -> void:
	var paint := Real.mat("white_planks_clean",{"tint":"#cfdcec","scale":4.0})
	var snow := Mats.plastic("#f3f8ff",{"rough":0.95})
	var ice := Mats.metal("#a9d4f2",0.12)
	# the window: frames and four tall panes, frosted, with the night behind them
	var pane := StandardMaterial3D.new()
	pane.albedo_color=Color("#39538a")
	pane.emission_enabled=true
	pane.emission=Color("#2a4378")
	pane.emission_energy_multiplier=0.7
	pane.roughness=0.25
	for k in 4:
		w.block(o+Vector3(-15.6,8,-22+k*15),Vector3(0.2,15,14),pane)
		w.block(o+Vector3(-15.2,8,-29.6+k*15),Vector3(1.0,16,0.9),paint)
	w.block(o+Vector3(-15.2,8,30.4),Vector3(1.0,16,0.9),paint)
	w.block(o+Vector3(-15.2,8.5,0),Vector3(0.8,0.7,61),paint)
	w.solid(o+Vector3(-15.4,8,0),Vector3(1,16,64))
	# frost creeping up the glass
	var rng := RandomNumberGenerator.new()
	rng.seed=2412
	for i in 46:
		var f: MeshInstance3D=w.mesh(Geo.sphere(1.0,9,6),snow,o+Vector3(-15.4,rng.randf_range(0,2.6),rng.randf_range(-29,29)))
		f.scale=Vector3(0.12,rng.randf_range(0.5,1.6),rng.randf_range(0.6,1.8))
	# the outer lip of the sill, a curtain hanging past it, and a long way down
	wall(w,o+Vector3(15.5,0.7,0),Vector3(1.4,1.4,64),paint,0.1)
	w.solid(o+Vector3(15.5,6,0),Vector3(1,12,64))
	var cloth := Real.mat("rough_linen",{"tint":"#7a2f3e","scale":4.0})
	for k in 7:
		w.mesh(Geo.cylinder(0.9,1.0,15,10),cloth,o+Vector3(17.4,7.4,-31+k*1.7))
		w.mesh(Geo.cylinder(0.9,1.0,15,10),cloth,o+Vector3(17.4,7.4,31-k*1.7))
	# drifts, ice and things left on a window ledge in winter
	for i in 60:
		var u := rng.randf_range(-14,14)
		var v := rng.randf_range(-29,29)
		var s := rng.randf_range(0.7,2.2)
		var d: MeshInstance3D=w.mesh(Geo.sphere(1.0,12,7),snow,o+Vector3(u,-0.02,v))
		d.scale=Vector3(s,0.16*s,s*0.8)
	for c in [Vector3(-10,0,12),Vector3(1,0,12.5),Vector3(11,0,2),Vector3(0,0,3.5),Vector3(-11,0,-6),Vector3(1,0,-6),Vector3(11,0,-16),Vector3(4,0,-15.5)]:
		var h := rng.randf_range(1.6,2.8)
		var cube: MeshInstance3D=w.block(o+c+Vector3.UP*h*0.5,Vector3(2.2,h,1.8),ice,null,0.12)
		cube.rotation.y=0.0
		w.solid(o+c+Vector3.UP*h*0.5,Vector3(2.2,h,1.8))
	var pot: Node3D=w.group(o+Vector3(-9,0,22))
	w.mesh(Geo.cylinder(2.0,1.5,2.6,18),Mats.plastic("#b9613c",{"rough":0.8}),Vector3.UP*1.3,pot)
	w.mesh(Geo.sphere(1.9,14,8),snow,Vector3.UP*2.6,pot).scale=Vector3(1,0.35,1)
	w.solid(o+Vector3(-9,1.3,22),Vector3(3.6,2.6,3.6))
	for b in [[Vector3(10,1.5,19),"#c23b4a"],[Vector3(9,1.1,-24),"#3f8f6a"],[Vector3(-11,1.3,-14),"#d9a441"]]:
		w.mesh(Geo.sphere(b[0].y,20,14),Mats.metal(b[1],0.08),o+b[0])
		w.mesh(Geo.cylinder(0.25,0.25,0.3,10),w.brass,o+b[0]+Vector3.UP*(b[0].y+0.1))
		w.solid(o+b[0],Vector3.ONE*b[0].y*1.6)
	# the old lantern at the far end, with the flame in it
	var l: Node3D=w.group(o+Vector3(0,0,-26))
	for x in [-0.9,0.9]:
		for z in [-0.9,0.9]: w.block(Vector3(x,1.5,z),Vector3(0.12,2.6,0.12),w.brass,l)
	w.block(Vector3(0,0.15,0),Vector3(2.2,0.3,2.2),w.brass,l,0.05)
	w.mesh(Geo.cone(1.6,1.0,4),w.brass,Vector3(0,3.3,0),l).rotation.y=PI/4
	w.lamp(Vector3(0,1.4,0),"#ffb35c",13,2.2,l)
	w.mesh(Geo.cone(0.3,0.9,8),Mats.glow("#ffd27a",3.2),Vector3(0,1.1,0),l)
	for k in 5: w.lamp(o+Vector3(-12,5,-26+k*13),"#7fa8ff",17,1.1)
	Jn_sign(w,o+Vector3(2.4,0,26.8),"TOY CITY")

## Where the three glass keys and the nutcrackers are (local points).
const KEYS := [Vector3(-17,0,7),Vector3(17,0,-1),Vector3(-15,0,-16)]
const DOLLS := [Vector3(-7,0,3),Vector3(9,0,7),Vector3(13,0,-11),Vector3(-5,0,-13)]

static func attic(w, o: Vector3) -> void:
	var plank := Real.mat("oak_veneer_01",{"tint":"#5d4634","scale":3.0})
	var card := Real.mat("rough_linen",{"tint":"#a9835a","scale":2.0})
	for side in [-1,1]:
		wall(w,o+Vector3(side*24,4,2),Vector3(0.8,8,52),plank)
		wall(w,o+Vector3(0,8,2+side*26),Vector3(48,16,0.8),plank)
		# the roof slopes in to a ridge
		var slope: MeshInstance3D=w.block(o+Vector3(side*12.4,10.4,2),Vector3(26.5,0.4,52),plank)
		slope.rotation.z=-side*0.38
	for k in 7:
		var z := -20+k*7
		w.block(o+Vector3(0,7.9,z),Vector3(47,0.45,0.45),w.wood)
	for p in [Vector3(-8,0,14),Vector3(8,0,14),Vector3(-8,0,-6),Vector3(8,0,-6)]:
		wall(w,o+p+Vector3.UP*4,Vector3(0.6,8,0.6),w.wood)
	# boxes in rows: aisles with corners to lose sight round
	var rows := [[-14,12,7,2.2],[-15,1,5,2.8],[-3,8,5,2.4],[4,1,6,2.6],[15,10,6,2.2],[-9,-9,7,2.6],[5,-10,5,2.2],[16,-8,4,2.6],[-1,-17,6,2.0],[12,18,5,1.8],[-6,19,4,1.8]]
	for i in rows.size():
		var r: Array=rows[i]
		var p: Vector3=o+Vector3(r[0],r[3]*0.5,r[1])
		wall(w,p,Vector3(r[2],r[3],1.8),card,0.04)
		w.block(p+Vector3(0,0,0.93),Vector3(r[2],0.3,0.03),Mats.plastic("#c9ad7c"))
		w.sign_at(["WINTER","FRAGILE","TREE","SUMMER","MISC","DO NOT OPEN","WINTER","BOOKS","TREE","HATS","LIGHTS"][i],p+Vector3(0,0.55,0.94),0.006)
	# a string of old bulbs, a few still working
	for k in 9:
		w.mesh(Geo.sphere(0.13,8,6),Mats.glow(["#ff7a5c","#ffd27a","#7fd6a0"][k%3],1.8),o+Vector3(-20+k*5,7.2-0.4*sin(k*1.3),9))
	for p in [Vector3(0,5.5,20),Vector3(-15,5,6),Vector3(14,5,1),Vector3(-12,5,-15),Vector3(9,5,-17)]:
		w.mesh(Geo.sphere(0.2,10,8),Mats.glow("#ffcf8a",2.2),o+p)
		w.lamp(o+p,"#ffc27a",13,1.7)
	# the round window, moonlight, and the chest under it
	w.mesh(Geo.cylinder(2.0,2.0,0.2,28),Mats.glow("#8fb0ff",0.9),o+Vector3(0,5.2,-23.5)).rotation.x=PI/2
	for a in [0.0,PI/2]: w.block(o+Vector3(0,5.2,-23.35),Vector3(4,0.18,0.12),w.wood).rotation.z=a
	w.lamp(o+Vector3(0,4.6,-20.5),"#8fb0ff",12,2.0)
	var chest: Node3D=w.group(o+Vector3(0,0,-22.2))
	w.block(Vector3(0,0.55,0),Vector3(2.4,1.1,1.3),w.wood,chest,0.05)
	w.block(Vector3(0,1.2,0),Vector3(2.5,0.35,1.4),w.wood,chest,0.12)
	for x in [-0.8,0.8]: w.block(Vector3(x,0.7,0.02),Vector3(0.16,1.44,1.44),w.brass,chest)
	w.solid(o+Vector3(0,0.7,-22.2),Vector3(2.4,1.4,1.3))
	Jn_sign(w,o+Vector3(2.4,0,24.6),"TOY CITY")

static func Jn_sign(w, p: Vector3, text: String) -> void:
	var post: Node3D=w.group(p)
	w.block(Vector3(0,1.0,-0.12),Vector3(0.14,2.0,0.14),w.wood,post)
	w.block(Vector3(0,1.85,0),Vector3(2.3,0.42,0.08),w.wood,post)
	w.sign_at(text,Vector3(0,1.85,0.06),0.0032,post)
	w.sign_at(text,Vector3(0,1.85,-0.2),0.0032,post).rotation.y=PI
