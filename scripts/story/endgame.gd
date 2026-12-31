extends RefCounted
## Fallen City, the endgame: chapters 10-13. With the shells gone, the last enemy is other toys. THE RECALL marches
## in with white caps and a stamp: every toy that was ever glued, repainted or loved too hard goes back to the factory.
##   10 The Recall         Toy City is invaded and lost; the way out is their own train
##   11 The Rug War        the Bedroom fights back, and takes a fort apart brick by brick
##   12 Scorched Valley    trenches, a viaduct, and the machine that flattens Brookhollow
##   13 Return to Sender   the factory
## Beats of kind "op" are scripts for campaign.gd; cutscenes are shots for director.gd. Every blaster, melee weapon and
## ability is handed out somewhere in here (payload "arm"), and test_story.gd checks that none is left in the box.

const V := Vector3.UP
static func at(ep: int, which: int, u: float, v: float, lift := 0.0) -> Vector3:
	return load("res://scripts/story/journeys.gd").at(ep,which,u,v,lift)
static func arrive(ep: int, which: int) -> Vector3:
	return load("res://scripts/story/journeys.gd").arrive(ep,which)
static func sh(t: float, from: Vector3, look: Vector3, say := "", o := {}) -> Dictionary:
	var d := {"t":t,"from":from,"at":look,"say":say}
	d.merge(o)
	return d
static func P(x: float, z: float, y := 0.0) -> Vector3:
	return Vector3(x,y,z)
static func hill(x: float, z: float, lift := 0.0) -> Vector3:
	return Vector3(x,ArenaValley.height(x,z)+lift,z)

const LIGHT := ["plasti9","rapidRascal","tumbleweed","slipstream"]
const LINE := ["atm","repeater","popcornPopper","plasti9","jackBlaster"]
const HEAVY := ["walloper","foamFury","slugger","clockwork","sizzler"]
const ALL := ["atm","repeater","ranger","foamFury","rapidRascal","brickbreaker","popcornPopper","jackBlaster","clockwork","fireworks","tumbleweed","walloper"]

## Set dressing that isn't an excursion site.
static func dress(r) -> void:
	match r.episode:
		10:
			for q in [P(-6,8),P(6,8),P(-6,-8),P(6,-8)]: r.world.lamp(q+V*3.6,"#ffd9a0",9,0.9)
		13:
			for q in [P(-8,-10),P(8,-10),P(-8,12),P(8,12),P(-13,0),P(12,0)]: r.world.lamp(q+V*3.6,"#ff7a5a",13,1.9)

static func armory(ep: int) -> Vector3:
	return {10:P(-13,8),11:P(-1,9),12:P(-5,4),13:P(-13,8)}[ep]

static func route(i: int) -> Array:
	match i:
		10: return recall()
		11: return rug_war()
		12: return valley()
	return factory()

# ================================================================== chapter 10
static func recall() -> Array:
	var s := func(u,v,l=0.0): return at(10,0,u,v,l)
	var y := func(u,v,l=0.0): return at(10,1,u,v,l)
	var tr := func(u,v,l=0.0): return at(10,2,u,v,l)
	return [
		["op","A quiet morning",P(0,10),"",{"script":[{"do":"film","shots":[
			sh(5.5,P(-14,26,15),P(0,0,3),"Panic|Three weeks. Three whole weeks and nothing has fallen on us.",{"to":P(8,24,10)}),
			sh(5.0,P(1.2,10.5,1.7),P(0.3,6.4,1.4),"Dazzle|Don’t say it out loud.",{"cast":[["princessPanic",P(1.2,6.4),P(0,20)],["duchessDazzle",P(-0.6,6.6),P(1.2,6.4)],["gearboxGus",P(-4,1),P(18,14)],["sparky",P(4,-3),P(0,0)]],"walk":{"sparky":P(-3,-4)}}),
			sh(5.0,P(24,34,3.4),P(4,31.5,1.2),"Snap|Train. We don’t have a train due.",{"at2":P(-2,31.5,1.2),"do":[[1.0,"horn"]],"prop":[["war","Engine",P(-52,31.5),-PI/2,P(2,31.5)],["war","Bogies",P(-67,31.5),PI/2,P(-13,31.5)],["war","Cage",P(-70,31.5,1.0),0.0,P(-16,31.5,1.0)],["war","Cage",P(-65,31.5,1.0),0.0,P(-11,31.5,1.0)]]}),
			sh(6.0,P(-3,13,1.0),P(0,24,2.0),"Panic|Who are they? They’re all so… clean.",{"to":P(-1.5,11,1.6),"army":[[12,P(0,25),4,P(0,18)-P(0,25)]]})]}]}],
		["talk","Find out what the noise is about",P(-3,8),"",{"after":["Clerk|Good morning. This settlement is subject to a product recall.","Snap|A what?","Clerk|Chipped paint. Glued joints. Non-original parts. Signs of… play. All units to be returned to the factory.","Panic|And what happens at the factory?","Clerk|You’ll be good as new. You won’t remember being anything else.","Snap|Kid. Get your blaster."]}],
		["op","Throw them out of the plaza",P(0,4),"Snap|They’re toys. Actual toys. Just like us.",{"arm":["ranger","repeater"],"allies":["sergeantSnap","princessPanic"],"brass":20,"script":[
			{"do":"fight","n":9,"up":3,"guns":LIGHT,"hp":80.0,"goal":"Throw them out of the plaza"},
			{"do":"talk","lines":["Snap|They popped like toys. They’ll be put back together like toys. That’s the bit I don’t like.","Gus|There’s more! Whole trainload of ’em, coming up the high street!","Snap|Then we hold the square. Gus, open the vault. All of it."]},
			{"do":"hold","at":P(0,0),"r":8.0,"secs":32.0,"up":4,"guns":LINE,"arm":["atm"],"goal":"Hold the fountain","gear":"explosiveMine"}]}],
		["op","Stop the wreckers",P(8,8),"Gus|My hotel. My HOTEL. I only just did the skirting.",{"arm":["brickbreaker"],"gear":"fragGrenade","allies":["sergeantSnap","duchessDazzle"],"script":[
			{"do":"film","shots":[
				sh(4.5,P(4,8,2.2),P(18,18,5),"Gus|What are they rolling up to my hotel? Is that… is that dynamite?",{"to":P(3,6,3.0),"army":[[4,P(12,12),2,P(1,0.5)]]}),
				sh(5.5,P(2,4,4.0),P(18,19,4.5),"",{"to":P(-2,2,5.5),"do":[[0.7,"boom",P(14,14.5,2),4.5],[1.2,"boom",P(20,14.5,2),4.5],[1.7,"fall","hotel",0],[2.2,"shake",1.0]]}),
				sh(3.5,P(1,6,1.7),P(-1.2,3.8,1.5),"Gus|…There were people in there.",{"cast":[["gearboxGus",P(-1.2,3.8),P(18,18)]]})]},
			{"do":"fight","n":9,"up":4,"guns":LINE,"near":[P(10,10),P(12,4),P(8,-6)],"goal":"Pop the wrecking crew"}]}],
		["op","Dig them out of the hotel",P(9,12),"Mabel|Everybody out. Every single one. I counted the soup bowls.",{"arm":["pickaxe"],"allies":["duchessDazzle","gearboxGus"],"brass":25,"script":[
			{"do":"dig","n":8,"up":3,"guns":LIGHT,"goal":"Dig them out","spots":[[P(9,11.5),"sparky","Mabel|Oh, that’s better. My ladle! Has anyone got my ladle?"],[P(7,16.5),"captainClick","Captain Click|I came for a weekend break!"],[P(9.5,21),"brickette","Brickette|I’m a brick. I’m fine. I was holding the ceiling up."],[P(6,8),"blockhead","Pebble|Thank you. Again. I need to stop standing in buildings."]]}],
			"after":["Mabel|They don’t shout. Did you notice? They knock your house down and they say excuse me.","Snap|They set up in Block Nine. East side. Five buildings, and they’re filling crates with our people.","Gus|Then un-fill them. I’ve got rockets. I was saving them for my birthday."]}],
		["hub","Downtime behind the barricades",P(12,-10),"",{"stage":1,"site":0,"sign":"EAST SIDE  ·  BLOCK NINE","to":arrive(10,0),"travel":"Block Nine|Somebody has painted a red number on every door."}],
		["op","Fight down Block Nine",s.call(0,8),"You|That’s the street. Their depot’s at the far end.",{"arrive":true,"arm":["jackBlaster"],"gear":"bottleRocket","allies":["dinaMite"],"brass":35,"script":[
			{"do":"go","at":s.call(0,26),"goal":"Push up the street","squads":[[0.1,3,LINE],[0.55,3,LINE]],"say":[[0.02,"You|Nobody at the windows. That’s never good."],[0.5,"You|Second floor! They’re in the bank!"]]},
			{"do":"smash","goal":"Bring the bank down on them","targets":[{"struct":"b9_bank","at":s.call(9,18,3),"name":"The bank"}],"n":8,"up":4,"guns":LINE,"near":[s.call(8,10),s.call(0,6)]},
			{"do":"film","shots":[sh(4.0,s.call(-4,30,3),s.call(13,18,4),"Dina-Mite|Withdrawal complete.",{"to":s.call(-6,33,5),"cast":[["dinaMite",s.call(-3.2,27),s.call(12,18)]]}),
				sh(4.5,s.call(0,14,2.2),s.call(-13,-4,5),"Loudspeaker|PLEASE REMAIN CALM. DAMAGED STOCK WILL BE COLLECTED.",{"at2":s.call(8,-22,8)})]},
			{"do":"go","at":s.call(0,-8),"arm":["popcornPopper"],"goal":"Get past the cinema","barrage":2.4,"squads":[[0.15,3,LINE],[0.6,4,HEAVY]],"falls":[[0.55,"b9_cinema",1]],"say":[[0.3,"You|Mortars! Keep moving, watch the rings!"]]},
			{"do":"smash","goal":"Blow both ends of the block","targets":[{"struct":"b9_mill","at":s.call(9,-22,3),"name":"The mill"},{"struct":"b9_cinema","at":s.call(-9,-4,3),"name":"The cinema"}],"n":10,"up":4,"guns":LINE}]}],
		["op","Captain Ledger, Recall Depot 9",s.call(0,-40),"You|He dropped his clipboard. There’s a list on it. We’re all on the list.",{"arm":["walloper"],"allies":["dinaMite"],"brass":45,"flag":"ledger","script":[
			{"do":"film","shots":[sh(4.5,s.call(2,-28,1.4),s.call(0,-40,1.9),"Ledger|Item four thousand and eleven. One toy. Teal. Previously owned.",{"to":s.call(1,-31,1.6),"cast":[["recall:mechaMax",s.call(0,-40),s.call(0,-20)]],"army":[[4,s.call(0,-43),4,Vector3.ZERO]]}),
				sh(4.0,s.call(-2.4,-36,1.8),s.call(0,-40,1.8),"Ledger|Condition: poor. Attitude: worse. Return to sender.",{"cast":[["recall:mechaMax",s.call(0,-40),s.call(0,-20)]],"fov":36})]},
			{"do":"boss","goal":"Pop Captain Ledger","who":[{"name":"Captain Ledger","char":"mechaMax","gun":"walloper","hp":1100,"at":s.call(0,-44),"ability":"hide"}],"moves":["mail","lane","mail","call"],"guns":LINE,"adds":3,
				"lines":[[0.66,"Ledger|This is going in the report!"],[0.33,"Ledger|You are out of WARRANTY!"]]},
			{"do":"smash","goal":"Flatten the depot","targets":[{"struct":"b9_depot","at":s.call(-9,-42,3),"name":"Depot 9"}]},
			{"do":"film","shots":[sh(5.0,s.call(4,-30,4),s.call(-13,-42,4),"Dina-Mite|One depot, returned.",{"to":s.call(7,-26,7),"cast":[["dinaMite",s.call(2.2,-33),s.call(-12,-42)]],"do":[[0.4,"boom",s.call(-10,-42,2),5.0],[0.8,"fall","b9_depot",0]]})]}]}],
		["return","Back to the barricades",s.call(3.8,-46,0),"",{"to":P(12,-6),"brass":45,"travel":"Toy City|Ledger’s list is forty pages long.","after":["Snap|Let me see that list.","Snap|…I’m on page one.","Panic|We’re all on it, Snap.","Snap|No. Page one. Batch zero. It says ESCAPED.","Panic|Escaped from what?","Snap|I’ll tell you when this is over. The railyard. That’s where they’re loading people."]}],
		["hub","Downtime behind the barricades",P(-12,-10),"",{"stage":2,"site":1,"sign":"WEST ROAD  ·  RAILYARD","to":arrive(10,1),"travel":"The railyard|Every car has a label on it. RETURNS."}],
		["op","Clear the railyard",y.call(0,20),"You|Empty those cars. All of them.",{"arrive":true,"arm":["thunderspring","plungerBow"],"gear":"remoteCharge","allies":["princessPanic"],"brass":40,"script":[
			{"do":"snipers","goal":"Pop the lookouts in the signal towers","posts":[y.call(-12,-36,6.3),y.call(12,-36,6.3),y.call(-24.5,4,6.3)],"guns":["thunderspring"],"before":[]},
			{"do":"go","at":y.call(0,2),"goal":"Work your way between the cars","squads":[[0.1,3,LINE],[0.5,4,LIGHT]],"say":[[0.2,"You|Knocking. From inside the cars."]]},
			{"do":"dig","goal":"Break the returns open","n":8,"up":4,"guns":LINE,"spots":[[y.call(-12,8),"turboTim","Tim|I have never been so glad to see you and I’ve been VERY glad to see you."],[y.call(12,2),"nitroNina","Nina|They put a sticker on me. ‘Refurbish’. I’ll refurbish THEM."],[y.call(0,-14),"rexRampage","Rex|ROAR! …I mean thank you."],[y.call(-12,-26),"boltBuddy","Bolt|They catalogued me. ME. I do the cataloguing!"]]},
			{"do":"smash","goal":"Wreck the rolling stock","targets":[{"group":"yardcar2_1","at":y.call(-4,10,1.5),"name":"Car 3"},{"group":"yardcar5_-1","at":y.call(4,-6,1.5),"name":"Car 6"}],"n":8,"up":4,"guns":HEAVY},
			{"do":"fight","goal":"Hold off the yard crew","n":12,"up":5,"guns":ALL,"arm":["foamFury"]}]}],
		["return","Bring them home",y.call(3.8,40,0),"",{"to":P(-12,-6),"brass":50,"flag":"yard","travel":"Toy City|Four friends lighter, one army heavier.","after":["Nina|There’s a machine on that train. On its own car. It took nine engines to pull it.","Tim|They call it the Stamper. It doesn’t stamp paper.","Snap|How long have we got?","Nina|How long since you heard the horn?"]}],
		["hub","The last quiet hour",P(0,-9),"",{"stage":3,"leave":"Ring the bell. We’re ready."}],
		["op","The battle for Toy City",P(0,2),"",{"arm":["crayonCannon"],"gear":"stickyBomb","allies":["sergeantSnap","princessPanic","duchessDazzle","gearboxGus"],"brass":40,"script":[
			{"do":"film","shots":[sh(5.0,P(10,14,9),P(0,28,2),"Gus|That’s not a trainload. That’s ALL of them.",{"to":P(6,10,7),"army":[[20,P(0,29),5,P(0,-7)]]}),
				sh(4.5,P(-2.0,9.6,1.7),P(0.6,5.4,1.4),"Snap|Backs together. Nobody gets a sticker today.",{"cast":[["sergeantSnap",P(0.5,5.6),P(0,20)],["princessPanic",P(2,5.2),P(0,20)],["duchessDazzle",P(-1.2,5.2),P(0,20)],["gearboxGus",P(3.4,5.6),P(0,20)]]})]},
			{"do":"fight","n":14,"up":5,"guns":ALL,"goal":"Hold the plaza"},
			{"do":"hold","at":P(-12,-3),"r":6.0,"secs":26.0,"up":5,"guns":LINE,"barrage":3.0,"goal":"Hold the fire station","gear":"pyroGrenade"},
			{"do":"hold","at":P(0,-11),"r":6.0,"secs":26.0,"up":5,"guns":ALL,"barrage":2.6,"goal":"Fall back to the town hall"},
			{"do":"film","shots":[
				sh(4.0,P(-3.4,-6.6,1.8),P(0.6,-3.0,1.5),"Panic|What’s that shaking?",{"cast":[["princessPanic",P(-2,-3),P(12,-8)],["sergeantSnap",P(-0.4,-4),P(12,-8)]],"do":[[1.0,"shake",0.8],[2.4,"shake",1.0]]}),
				sh(5.5,P(-3.5,-6.5,1.4),P(12,-11,3.4),"",{"to":P(-6,-5.5,1.8),"prop":[["war","Stamper",P(30,-11),PI/2,P(12,-11)]],"do":[[2.0,"boom",P(22,-9,2),4.0],[3.2,"fall","store",0],[4.0,"shake",1.0]]}),
				sh(5.0,P(-9,-3,3.0),P(2,-18,5),"",{"prop":[["war","Stamper",P(12,-11),PI/2,P(3,-11)]],"do":[[1.6,"boom",P(4,-14,2),5.0],[2.1,"fall","townhall",0]]}),
				sh(4.5,P(-3,-3,1.7),P(-0.4,-6,1.5),"Snap|GO! Get them out of here! That’s an order, kid!",{"cast":[["sergeantSnap",P(-0.4,-6),P(-3,-2)]],"army":[[6,P(0,-10),3,P(0,2)]]}),
				sh(4.0,P(-7,2,2.4),P(-0.4,-7,1.2),"Panic|SNAP!",{"cast":[["sergeantSnap",P(-0.4,-6),P(0,-12)]],"army":[[6,P(-0.2,-8),3,P(0,1.2)]],"do":[[2.2,"boom",P(-0.4,-6.5,0.4),2.0]]})]}]}],
		["op","Get everyone out",P(-10,8),"",{"arm":["slipstream"],"allies":["princessPanic","duchessDazzle"],"script":[
			{"do":"flee","at":P(-13,7),"secs":14.0,"goal":"RUN","falls":[[3.0,"store",0],[5.0,"firestation",1]]},
			{"do":"flee","at":P(-28,6),"secs":16.0,"goal":"RUN","falls":[[2.0,"apartments",2],[4.5,"apartments",0],[7.0,"firestation",0]]},
			{"do":"fight","n":5,"up":4,"guns":LIGHT,"goal":"Clear the tracks","near":[P(-30,0),P(-34,8),P(-30,16)]},
			{"do":"flee","at":P(-30,22),"secs":14.0,"goal":"Get to the train","falls":[[2.5,"press",1],[5.0,"press",0]]},
			{"do":"talk","lines":["Dazzle|Their train’s still running. Nobody’s guarding the back.","Panic|We’re stealing a train.","Dazzle|We’re BORROWING a train. With forty toys on it. Get in!"]}]}],
		["op","Take the train",tr.call(0,40),"",{"allies":["princessPanic","duchessDazzle"],"arm":["tumbleweed","rapidRascal"],"gear":"airBlaster","signals":17.0,"brass":50,"script":[
			{"do":"travel","at":arrive(10,2),"text":"The 9:15 to anywhere else|Seven cars. You’re in the last one."},
			{"do":"go","at":tr.call(0,28.8,1.3),"goal":"Fight forward, car by car","squads":[[0.05,3,LIGHT]]},
			{"do":"fight","n":6,"up":3,"guns":LINE,"goal":"Clear the wagon","gear":"flashbang"},
			{"do":"go","at":tr.call(0,13.6,1.3),"goal":"Next car","squads":[[0.3,3,LINE]]},
			{"do":"go","at":tr.call(0,-1.6,1.3),"goal":"Next car","squads":[[0.2,3,HEAVY]],"say":[[0.1,"Panic|How long IS this thing?"]]},
			{"do":"fight","n":7,"up":4,"guns":ALL,"goal":"They’re coming back along the train"},
			{"do":"go","at":tr.call(0,-32,1.3),"goal":"Get to the engine","squads":[[0.15,3,LINE],[0.6,3,LINE]]},
			{"do":"boss","goal":"Pop the driver","who":[{"name":"The Conductor","char":"turboTim","gun":"tumbleweed","hp":800,"at":tr.call(0,-34,1.4)}],"moves":["lane","call","lane"],"guns":LIGHT,"adds":2,"lines":[[0.5,"Conductor|TICKETS, PLEASE!"]]},
			{"do":"film","shots":[
				sh(4.5,tr.call(9,-30,4),tr.call(0,-44,2.5),"Dazzle|Which lever is stop?",{"to":tr.call(11,-40,5)}),
				sh(4.0,tr.call(2.2,-37.2,2.6),tr.call(0,-39.4,2.4),"Panic|We don’t want stop.",{"cast":[["princessPanic",tr.call(0.6,-39.4,1.3),tr.call(3,-36,2)],["duchessDazzle",tr.call(-0.8,-39.4,1.3),tr.call(3,-36,2)]]}),
				sh(6.5,tr.call(5,52,5),tr.call(0,30,2),"You|They’ve got Snap. They’ve got the city.",{"to":tr.call(7,60,9)}),
				sh(5.5,tr.call(-7,20,2.0),tr.call(4,-40,3),"Dazzle|Then we get him back. And then we get ALL of it back.",{"to":tr.call(-9,30,3)})]}]}]]

# ================================================================== chapter 11
static func rug_war() -> Array:
	var f := func(u,v,l=0.0): return at(11,0,u,v,l)
	var c := func(u,v,l=0.0): return at(11,1,u,v,l)
	return [
		["op","End of the line",P(-9,9.5),"",{"script":[{"do":"film","shots":[
			sh(5.0,P(4,11,1.6),P(-6,3,1.6),"Radio|Market watch to unknown train. You are going EXTREMELY fast.",{"to":P(4.4,10.4,2.4)}),
			sh(4.0,P(4,11,1.6),P(-4,3,1.6),"Panic|WHERE IS STOP?",{"prop":[["war","Engine",P(-20,3),-PI/2,P(-6,3)]],"do":[[1.8,"shake",1.0],[2.2,"boom",P(-5,3,1),3.0],[2.8,"boom",P(-3,4,1),3.0]]}),
			sh(4.5,P(1.5,8,1.6),P(-1,4.5,1.2),"Dina-Mite|…You again.",{"cast":[["dinaMite",P(-1,4.5),P(2,8)],["princessPanic",P(1.6,5.6),P(-1,4.5)]]})]}]}],
		["talk","Talk to Dina-Mite",P(1,4),"",{"after":["Dina-Mite|They hit us at dawn. Polite as you like. ‘Please step into the box.’","Dina-Mite|Half the market stepped into the box. The other half’s behind that shoe.","Panic|They took the city. They took Snap.","Dina-Mite|Then they’ve got the whole east side of the room. And they’ve built something on the far edge of the rug. Out of bricks.","Dina-Mite|First things first. There’s a patrol on my rug."]}],
		["op","Take back the rug",P(1,2),"Dina-Mite|That’s the first time I’ve seen them run.",{"arm":["popcornPopper","slingshot"],"ability":"burst","allies":["dinaMite","princessPanic","duchessDazzle"],"brass":25,"script":[
			{"do":"fight","n":12,"up":5,"guns":LINE,"goal":"Take back the rug"},
			{"do":"hold","at":P(1,4),"r":6.0,"secs":24.0,"up":5,"guns":LINE,"goal":"Hold the middle of the rug","arm":["starlightZapper"]},
			{"do":"hold","at":P(9,6),"r":5.0,"secs":22.0,"up":5,"guns":ALL,"goal":"Hold the east stalls","gear":"pyroMine"},
			{"do":"hold","at":P(-7,3),"r":5.0,"secs":22.0,"up":5,"guns":ALL,"goal":"Hold the west stalls","barrage":3.2}]}],
		["hub","Downtime in the market",P(-9,9.5),"",{"stage":1,"site":0,"sign":"FAR EDGE  ·  THE FORT","to":arrive(11,0),"travel":"The fort|Red brick, white brick, red brick. Very neat. Very tall."}],
		["op","Break into the fort",f.call(0,20),"You|We’re in. Now the inner wall.",{"arrive":true,"arm":["mortar","roaster"],"gear":"stickyBomb","allies":["captainClick"],"brass":40,"script":[
			{"do":"go","at":f.call(0,22),"goal":"Get close to the wall","barrage":2.2,"squads":[[0.2,4,LINE]],"say":[[0.05,"You|Two mortars behind that wall. Don’t stand still."]]},
			{"do":"smash","goal":"Blow the outer gate","targets":[{"group":"gate_outer","at":f.call(0,10,1.5),"name":"The outer gate"}],"n":8,"up":4,"guns":LINE,"barrage":3.0},
			{"do":"smash","goal":"Knock the wall down. All of it.","targets":[{"group":"fort_outer1","at":f.call(-10,10,2),"name":"West wall","need":0.5},{"group":"fort_outer3","at":f.call(14,10,2),"name":"East wall","need":0.5}],"n":8,"up":4,"guns":HEAVY},
			{"do":"go","at":f.call(0,0),"goal":"Into the courtyard","squads":[[0.1,4,ALL]]},
			{"do":"fight","n":10,"up":5,"guns":ALL,"goal":"Clear the courtyard","arm":["bubbleBlaster"]},
			{"do":"smash","goal":"Blow the inner gate","targets":[{"group":"gate_inner","at":f.call(0,-12,1.5),"name":"The inner gate"}],"n":6,"up":4,"guns":LINE}]}],
		["op","Pass and Fail",f.call(0,-4),"You|Quality control is closed.",{"allies":["captainClick"],"brass":50,"flag":"passfail","arm":["fireworks"],"script":[
			{"do":"film","shots":[sh(4.0,f.call(3.4,-2.6,1.7),f.call(0,-8,1.6),"Pass|Hello! I’m Pass.",{"cast":[["recall:blockhead",f.call(-1.2,-8),f.call(0,6)],["recall:rexRampage",f.call(1.2,-8),f.call(0,6)]]}),
				sh(3.5,f.call(-3,-3,1.6),f.call(1.2,-8,1.8),"Fail|Fail.",{"keep":true,"fov":36}),
				sh(4.5,f.call(0,-3.0,2.0),f.call(0,-8,1.5),"Pass|We inspect every toy that comes through here. In all our years, he’s never once said my name.",{"keep":true})]},
			{"do":"boss","goal":"Pop Pass and Fail, close together","restamp":13.0,"who":[{"name":"Pass","char":"blockhead","gun":"riotShield","hp":620,"at":f.call(-3,-7)},{"name":"Fail","char":"rexRampage","gun":"roaster","hp":620,"at":f.call(3,-7)}],
				"moves":["quake","mail","quake"],"guns":LINE,"adds":3,"lines":[[0.6,"Pass|Minor defects!"],[0.3,"Fail|FAIL! FAIL! FAIL!"]]},
			{"do":"smash","goal":"Bring down the keep","targets":[{"struct":"fort_keep","at":f.call(0,-32,3),"name":"The keep"}],"n":8,"up":4,"guns":HEAVY},
			{"do":"film","shots":[sh(6.0,f.call(-9,-4,9.5),f.call(0,-32,5),"Captain Click|I sold them those bricks. I feel strange about it.",{"to":f.call(-13,4,12),"cast":[["captainClick",f.call(-6,-10),f.call(0,-34)]],"do":[[0.5,"boom",f.call(-5,-28,2),5.0],[1.0,"boom",f.call(5,-28,2),5.0],[1.4,"fall","fort_keep",0]]})]}]}],
		["return","Back to the market",f.call(3.8,-8,0),"",{"to":P(9,9),"brass":50,"travel":"The market|Behind you, a very neat pile of bricks.","after":["Dina-Mite|You actually levelled it.","Dazzle|Look what was in the keep. Orders. Hundreds of them, all the same. ‘Return all units.’","Dazzle|They’re dated. Every morning. For twenty years.","Dina-Mite|Who’s been writing them?","Dazzle|It’s signed ‘The Inspector’. Every single one, in exactly the same place."]}],
		["hub","Downtime in the market",P(1,4),"",{"stage":2,"leave":"Settle it at the button pit"}],
		["op","The button pit",P(1,2),"Dina-Mite|I haven’t seen footwork like that since the yo-yo finals.",{"arm":["sword"],"brass":45,"before":["Runner|Recall patrol’s cut the ammo line! We’ve got nothing to load!","Dina-Mite|Then we do it the old way. Swords. Spears. Whatever’s in the box."],"script":[
			{"do":"gauntlet","goal":"No darts left. Blades only.","up":4,"guns":["sword","spear","pickaxe"],"order":["sword","spear","knife","riotShield","dualBlades","foxLamp","pickaxe","sword","throwingKnives"]}]}],
		["op","Counter-attack",P(1,4),"",{"arm":["harpoon"],"gear":"barricade","ability":"winch","allies":["dinaMite","princessPanic","duchessDazzle","captainClick"],"brass":40,"before":["Dina-Mite|Darts are back. And so are they.","Panic|There’s a LOT of them.","Dina-Mite|Good. I’d hate to have come all this way for a few."],"script":[
			{"do":"hold","at":P(1,4),"r":6.5,"secs":34.0,"up":5,"guns":ALL,"barrage":2.4,"goal":"Hold the rug"},
			{"do":"fight","n":18,"up":5,"guns":ALL,"goal":"Break them","gear":"healthInfuser"},
			{"do":"boss","goal":"Pop the sergeants","who":[{"name":"Sergeant Staple","char":"captainClick","gun":"clockwork","hp":520},{"name":"Sergeant Tape","char":"boltBuddy","gun":"starlightZapper","hp":520}],"moves":["mail","lane"],"guns":LINE,"adds":3,"lines":[[0.5,"Staple|HOLD THE LINE! Hold… is anyone holding the line?"]]}],
			"after":["Dina-Mite|That’s it. That’s the Bedroom. Say it with me.","Panic|That’s the Bedroom!","Dazzle|The pipe by the skirting’s burst. The water runs all the way to Brookhollow.","Panic|…Are you suggesting a boat?","Dazzle|I’m suggesting three."]}],
		["hub","Downtime by the water",P(9,9),"",{"stage":3,"site":1,"sign":"SKIRTING BOARD  ·  THE FLOOD","to":arrive(11,1),"travel":"The flood|Three rafts, some string, and Panic at the front."}],
		["op","Ride the flood",c.call(0,30,0.5),"",{"arrive":true,"arm":["yoyo","harpoon"],"allies":["dinaMite"],"gear":"launchPad","brass":60,"script":[
			{"do":"snipers","goal":"Boats alongside!","posts":[c.call(-11,20,0.6),c.call(-11,15,0.6),c.call(11,8,0.6)],"guns":LINE},
			{"do":"go","at":c.call(0,14,0.5),"goal":"Get to the middle raft","clear":false,"barrage":3.0},
			{"do":"fight","n":7,"up":3,"guns":LIGHT,"goal":"They’ve boarded us!","gear":"smokeBomb"},
			{"do":"snipers","goal":"Two more boats!","posts":[c.call(11,4,0.6),c.call(11,-19,0.6),c.call(-11,-10,0.6),c.call(-11,-14,0.6)],"guns":["ranger","repeater"]},
			{"do":"go","at":c.call(0,-6,0.5),"goal":"Take the front raft","squads":[[0.2,3,HEAVY]],"barrage":2.6,"say":[[0.3,"Dina-Mite|Whose idea was BOATS?"]]},
			{"do":"boss","goal":"Pop the Boatswain","who":[{"name":"The Boatswain","char":"rexRampage","gun":"harpoon","hp":850,"at":c.call(0,-8,0.6),"ability":"rush"}],"moves":["quake","mail","quake","call"],"guns":LIGHT,"adds":2,"lines":[[0.5,"Boatswain|This vessel has FAILED INSPECTION!"]]},
			{"do":"film","shots":[
				sh(4.5,c.call(8,10,4),c.call(0,-6,1),"Panic|Is it me or is it getting louder?",{"to":c.call(6,4,3)}),
				sh(4.0,c.call(1.6,-3,1.9),c.call(-0.6,-6,1.8),"Dina-Mite|That’s a waterfall. That’s a WATERFALL.",{"cast":[["dinaMite",c.call(-0.6,-6,0.5),c.call(0,-30)],["princessPanic",c.call(0.9,-7,0.5),c.call(0,-30)]]}),
				sh(3.5,c.call(-6,-14,2),c.call(0,-2,1),"Panic|BATHTUB CREW FOREVERRRR",{"to":c.call(-5,-8,6),"do":[[1.0,"shake",1.0],[2.4,"shake",1.0]]})]}]}]]

# ================================================================== chapter 12
static func valley() -> Array:
	var t := func(u,v,l=0.0): return at(12,0,u,v,l)
	# on the deck, not down in the river
	var b := func(u,v,l=0.0): return at(12,1,0,60)+Vector3(u,l,v-60.0)
	return [
		["op","Washed up",hill(5,14),"",{"script":[{"do":"film","shots":[
			sh(5.5,hill(16,24,9),hill(-6,-2,2),"Bolt|This is Brookhollow. If anyone can hear this. They burned the library.",{"to":hill(10,20,6)}),
			sh(4.5,hill(2,17,1.6),hill(5,14,1.0),"Panic|I’ve got brook in my ears.",{"cast":[["princessPanic",hill(5,14),hill(-4,4)],["dinaMite",hill(6.4,13.4),hill(-4,4)]]}),
			sh(5.0,hill(4,3,4.0),hill(-9,-9,3),"Dina-Mite|That’s smoke. That’s a lot of smoke.",{"to":hill(2.5,2,5.0),"do":[[1.0,"boom",hill(-7,-4,2),3.0],[2.6,"boom",hill(-12,-4,2),3.0]]})]}]}],
		["talk","Find whoever’s left",hill(-5.7,1.4),"",{"after":["Mabel|You’re late. Tea’s cold. Sit down before you fall down.","Gus|Got here a day before you. Walked. My knees will never forgive me.","Gus|They came through with that Stamper. It took the chapel wall like it was cheese.","Mabel|Now it’s parked up the valley having its hammer cleaned. And there’s an army between us and it.","Panic|Has anyone seen Snap?","Gus|They walked him past here in a cage. He counted the doors out loud as he went. Every one."]}],
		["op","Clear the square",hill(-4,4),"Gus|I’m too old for this. Do it again.",{"arm":["sizzler"],"ability":"rush","allies":["gearboxGus","princessPanic","dinaMite"],"brass":30,"script":[
			{"do":"fight","n":13,"up":5,"guns":ALL,"goal":"Clear the square"},
			{"do":"hold","at":hill(-6,3),"r":6.5,"secs":30.0,"up":6,"guns":ALL,"barrage":2.8,"goal":"Hold the well","gear":"foamCanister"}]}],
		["hub","Downtime in what’s left of Brookhollow",hill(17,-2),"",{"stage":1,"site":0,"sign":"NORTH ROAD  ·  NO TOY’S LAND","to":arrive(12,0),"travel":"No Toy’s Land|It used to be Hamish’s top field."}],
		["op","Cross No Toy’s Land",t.call(0,60),"You|Halfway. Keep your head down.",{"arrive":true,"arm":["clockwork"],"gear":"bottleRocket","allies":["gearboxGus"],"brass":40,"barrage":2.0,"script":[
			{"do":"go","at":t.call(2.5,60),"goal":"Down into the trench","say":[[0.1,"You|Three guns at the far end, firing at anything that moves."]],"squads":[[0.4,3,LINE]]},
			{"do":"smash","goal":"Rocket the first bunker","targets":[{"struct":"bunker144","at":t.call(-11,44,1.5),"name":"Bunker one"}],"n":6,"up":3,"guns":LINE},
			{"do":"go","at":t.call(4.4,20),"goal":"Along the trench","squads":[[0.15,4,LINE],[0.6,3,HEAVY]],"r":5.0},
			{"do":"smash","goal":"Melt the second bunker","gear":"melter","targets":[{"struct":"bunker118","at":t.call(12,18,1.5),"name":"Bunker two"}],"n":7,"up":4,"guns":ALL},
			{"do":"talk","lines":["Recall soldier|Don’t shoot! Don’t! I’ve got my cap off!","You|…You’re glued. All down one side.","Recall soldier|If the Inspector sees it I’m scrap. We’ve all got something. We just… paint over it.","You|Go down the trench. Tell them Mabel’s got soup.","Recall soldier|They’ll take me? Like this?","You|Especially like that."]}]}],
		["op","Silence the guns",t.call(0,-50),"",{"arm":["repeater"],"gear":"bottleRocket","ability":"hide","allies":["gearboxGus"],"brass":45,"barrage":1.7,"flag":"guns","script":[
			{"do":"go","at":t.call(-3.5,-8),"goal":"Over the top","r":5.0,"squads":[[0.1,4,ALL],[0.6,4,ALL]],"say":[[0.05,"Gus|Last one there buys the biscuits!"]]},
			{"do":"smash","goal":"Take the last two bunkers","targets":[{"struct":"bunker86","at":t.call(-12,-14,1.5),"name":"Bunker three"},{"struct":"bunker54","at":t.call(11,-46,1.5),"name":"Bunker four"}],"n":12,"up":5,"guns":ALL},
			{"do":"go","at":t.call(2,-66),"goal":"Rush the battery","r":6.0,"squads":[[0.2,5,HEAVY]]},
			{"do":"boss","goal":"Pop the Battery Sergeant","who":[{"name":"Bombardier Rivet","char":"mechaMax","gun":"mortar","hp":1000,"at":t.call(0,-78)}],"moves":["mail","wreck","mail"],"guns":LINE,"adds":3,"lines":[[0.6,"Rivet|Fire! FIRE! Why is nobody firing?"],[0.3,"Rivet|I had a CERTIFICATE!"]]},
			{"do":"film","shots":[sh(5.0,t.call(6,-67,2.6),t.call(1.5,-79,1.2),"Gus|That’s for the hotel.",{"cast":[["gearboxGus",t.call(2.5,-75),t.call(0,-84)]],"do":[[1.5,"boom",t.call(-9,-84,0.6),4.0],[2.1,"boom",t.call(0,-84,0.6),4.0],[2.7,"boom",t.call(9,-84,0.6),4.0]]}),
				sh(4.5,t.call(-5,-72,2),t.call(8,-40,1),"Gus|Listen. …Nothing. I’d forgotten what that sounds like.",{"at2":t.call(-4,-20,4)})]}]}],
		["return","Walk back down the valley",t.call(3.8,-70,0),"",{"to":hill(15,-1),"brass":50,"travel":"Brookhollow|You walk home through the field. Things are already growing in the holes.","after":["Bolt|I’ve read their orders. All of them. I had time, I was in a crate.","Bolt|They never change. Not one word in twenty years. Nobody’s WRITING them. Something’s just… repeating them.","Dina-Mite|So who do we shoot?","Bolt|Whoever’s got their finger on the button. But first, their supply line. The viaduct.","Gus|Everything that feeds the Stamper comes over that bridge."]}],
		["hub","Downtime in Brookhollow",hill(-16,3),"",{"stage":2,"site":1,"sign":"WEST ROAD  ·  THE VIADUCT","to":arrive(12,1),"travel":"The viaduct|Eight spans. A very long way down."}],
		["op","Blow the viaduct",b.call(0,48),"You|Everybody’s going to feel that in their teeth.",{"arrive":true,"arm":["slugger"],"gear":"remoteCharge","ability":"dash","allies":["princessPanic"],"brass":60,"flag":"viaduct","script":[
			{"do":"go","at":b.call(0,48),"goal":"Reach the bridge","squads":[[0.2,4,LINE]]},
			{"do":"smash","goal":"Blow the fuel drums as you cross","targets":[{"group":"fuel26","at":b.call(2.8,26,1),"name":"Drum one"},{"group":"fuel-4","at":b.call(-2.8,-4,1),"name":"Drum two"},{"group":"fuel-34","at":b.call(2.8,-34,1),"name":"Drum three"}],"n":14,"up":5,"guns":ALL,"near":[b.call(0,-20),b.call(0,-36),b.call(0,0)]},
			{"do":"hold","at":b.call(0,-52),"r":6.0,"secs":26.0,"up":6,"guns":ALL,"goal":"Hold the far side while Panic sets the charges","gear":"glitchMine"},
			{"do":"film","shots":[sh(4.0,b.call(4,-46,1.8),b.call(1,-50,1.4),"Panic|Charges set! I tied the bows myself!",{"cast":[["princessPanic",b.call(1,-50),b.call(4,-46)]]}),
				sh(4.0,b.call(-9,-50,4),b.call(0,-66,2),"Panic|…Why is there a train coming?",{"prop":[["war","Engine",b.call(0,-120),PI,b.call(0,-74)]],"do":[[0.8,"horn"]]}),
				sh(3.0,b.call(3,-47,1.8),b.call(1,-50,1.4),"Panic|Back! Go back! The way we came! RUN!",{"cast":[["princessPanic",b.call(1,-50),b.call(0,40)]]})]},
			{"do":"flee","at":b.call(0,50),"secs":30.0,"goal":"RUN. It’s all coming down.","falls":[[4.0,"span7",0],[6.0,"span6",0],[8.2,"span5",0],[10.4,"span4",0],[12.8,"span3",0],[15.4,"span2",0],[18.2,"span1",0],[21.5,"span0",0]]},
			{"do":"film","shots":[
				sh(5.5,b.call(-13,49,6),b.call(0,0,-3),"",{"to":b.call(-15,52,9),"prop":[["war","Engine",b.call(0,-46),PI,b.call(0,-28,-14)]],"do":[[0.4,"boom",b.call(0,-20,-6),8.0],[1.2,"boom",b.call(0,4,-6),8.0],[2.0,"boom",b.call(0,20,-6),8.0],[2.6,"shake",1.0],[0.3,"fall","span7",0],[0.6,"fall","span6",0],[1.0,"fall","span5",0],[1.3,"fall","span4",0],[1.7,"fall","span3",0],[2.0,"fall","span2",0],[2.4,"fall","span1",0],[2.7,"fall","span0",0]]}),
				sh(4.0,b.call(3,55,1.7),b.call(0,51,1.4),"Panic|I’d like to go home now. Do we have one?",{"cast":[["princessPanic",b.call(0,51),b.call(3,55)]]})]}]}],
		["return","Back to Brookhollow",b.call(3.8,62,0),"",{"to":hill(-15,3),"brass":55,"travel":"Brookhollow|The last span lets go somewhere behind you.","after":["Mabel|Cups are rattling.","Gus|That’s not the bridge. That finished an hour ago.","Mabel|Cups are still rattling."]}],
		["hub","Before it gets here",hill(-6,2),"",{"stage":3,"leave":"Everybody into the hills. We’ll stop it."}],
		["op","Stop the Stamper",hill(4,8),"",{"arm":["mortar","crayonCannon"],"gear":"bottleRocket","ability":"grapple","allies":["dinaMite","gearboxGus","princessPanic"],"brass":90,"flag":"stamper","script":[
			{"do":"film","shots":[
				sh(4.5,hill(6,14,3),hill(22,22,3),"",{"prop":[["war","Stamper",hill(31,24),0.9,hill(20,21)]],"do":[[1.0,"shake",0.8],[2.6,"shake",1.0]]}),
				sh(4.5,hill(5,16,2.4),hill(15,21,3),"Mabel|That’s Wick’s house. That’s Nan Wick’s HOUSE.",{"prop":[["war","Stamper",hill(20,21),PI/2,hill(16,21)]],"do":[[2.0,"boom",hill(15,21,2),5.0]]}),
				sh(4.0,hill(1,9,1.7),hill(3.5,8,1.5),"Dina-Mite|See the plates on its sides? That’s what drives it. Four plates. Stay out from under the hammer.",{"cast":[["dinaMite",hill(3.5,8),hill(1,9)]]})]},
			{"do":"machine","goal":"Break the Stamper’s four drive plates","n":14,"up":3,"guns":LINE,"hp":950.0,"path":[hill(15,22),hill(13.5,8),hill(13,-10.5),hill(5,-20.5),hill(-12.5,-21.5),hill(-9,-9),hill(-6,13),hill(-13,20)]},
			{"do":"film","shots":[
				sh(5.0,hill(4,10,4),hill(-2,2,2),"",{"to":hill(8,14,7),"prop":[["war","Stamper",hill(-2,2),0.6]],"do":[[0.5,"boom",hill(-2,2,3),5.0],[1.1,"boom",hill(-3,1,2),5.0],[1.8,"boom",hill(-1,3,4),6.0],[2.6,"shake",1.0]]}),
				sh(5.0,hill(3.4,9,2.2),hill(-0.4,4.4,2.2),"Gus|There’s a tape player in here. In the driver’s seat. There’s no DRIVER.",{"cast":[["gearboxGus",hill(0.8,6),hill(3.4,9)]],"prop":[["war","Stamper",hill(-2,2),0.6]]}),
				sh(5.5,hill(2.8,7.4,2.6),hill(-1.6,2.2,3.6),"Tape|RETURN ALL UNITS. RETURN ALL UNITS. RETURN ALL UNITS.",{"keep":true,"fov":38})]}],
			"after":["Bolt|The factory shut. Twenty years ago. Somebody turned off the lights and forgot to turn off the tape.","Dina-Mite|So that whole army’s been taking orders from a tape recorder.","Bolt|From whoever keeps rewinding it.","Panic|Then let’s go and press stop.","Mabel|Not on an empty stomach, you don’t."]}],
		["op","Everybody",hill(0,6),"",{"script":[{"do":"film","shots":[
			sh(5.5,hill(9,15,5),hill(-3,3,1),"You|They took our city, so we went to our friends.",{"to":hill(5,12,3),"cast":[["princessPanic",hill(-1,4),hill(9,15)],["dinaMite",hill(0.6,4.4),hill(9,15)],["gearboxGus",hill(-2.6,4.4),hill(9,15)],["sparky",hill(2,3.4),hill(9,15)],["boltBuddy",hill(-4,3.4),hill(9,15)],["captainClick",hill(-0.2,2.4),hill(9,15)],["brickette",hill(3.4,2.4),hill(9,15)],["rexRampage",hill(-1.8,1.8),hill(9,15)]]}),
			sh(5.0,hill(4.5,9,1.9),hill(-1,3.4,1.3),"Recall soldier|Room for a few more? Some of us… took our caps off.",{"keep":true}),
			sh(5.0,hill(2,9,2.2),hill(-1,3,1.4),"Panic|Chips, glue, wonky paint and all. Toy City’s that way.",{"to":hill(3,12,5),"keep":true})]}]}]]

# ================================================================== chapter 13
static func factory() -> Array:
	var y := func(u,v,l=0.0): return at(13,0,u,v,l)
	var l := func(u,v,h=0.0): return at(13,1,u,v,h)
	var c := func(u,v,h=0.0): return at(13,2,u,v,h)
	var every := []
	for id in Cfg.WEAPON_ORDER: every.append(id)
	return [
		["op","Home",P(0,11),"",{"script":[{"do":"film","shots":[
			sh(6.0,P(20,30,17),P(0,-2,2),"Radio|All units. Curfew is in effect. Please return to your packaging.",{"to":P(12,24,11)}),
			sh(5.0,P(3,14,1.6),P(-1,20,1.4),"Dazzle|They’ve put a barcode on the fountain.",{"cast":[["duchessDazzle",P(-1.4,18),P(0,0)],["princessPanic",P(0.4,18.6),P(0,0)],["dinaMite",P(2,19),P(0,0)],["gearboxGus",P(-3,19),P(0,0)]]}),
			sh(4.5,P(0,13,1.7),P(0,6.4,1.2),"",{"army":[[9,P(8,6.4),3,P(-9,0)]]}),
			sh(4.0,P(2.4,14.6,1.7),P(0.4,18.6,1.5),"Panic|It’s in the middle of the square, though. So that’s something.",{"cast":[["princessPanic",P(0.4,18.6),P(3,14)]]})]}]}],
		["op","Take back Toy City",P(0,6),"",{"arm":["repeater","brickbreaker"],"gear":"turret","ability":"cloak","allies":["princessPanic","duchessDazzle","dinaMite","gearboxGus","nitroNina"],"brass":60,"script":[
			{"do":"fight","n":14,"up":6,"guns":ALL,"goal":"Take the high street"},
			{"do":"hold","at":P(-12,-3),"r":6.0,"secs":24.0,"up":6,"guns":ALL,"goal":"Take the fire station","gear":"portal"},
			{"do":"hold","at":P(0,-11),"r":6.0,"secs":24.0,"up":6,"guns":ALL,"goal":"Take the town hall","barrage":3.0,"arm":["popcornPopper"]},
			{"do":"fight","n":16,"up":6,"guns":ALL,"goal":"Push them out of the plaza"},
			{"do":"boss","goal":"Pop the Governor","who":[{"name":"Governor Label","char":"blockhead","gun":"slugger","hp":1200,"ability":"hide"}],"moves":["mail","quake","lane","wreck"],"guns":ALL,"adds":4,"lines":[[0.66,"Label|This is Recall property! It has a STICKER on it!"],[0.33,"Label|Somebody get me the Inspector!"]]}],
			"after":["Dazzle|Listen to that.","Panic|What? I can’t hear anything.","Dazzle|Windows. Everybody’s opening their windows.","Nina|The rails go north. All the way to the gates. That’s where they took Snap.","Gus|Then we follow the rails."]}],
		["hub","Home, for an hour",P(12,-6),"",{"stage":1,"site":0,"sign":"NORTH LINE  ·  THE FACTORY","to":arrive(13,0),"travel":"The factory|The lights are on. Nobody’s been paid in twenty years."}],
		["op","Storm the gates",y.call(0,40),"You|They’re falling back inside.",{"arrive":true,"arm":["crayonCannon","sizzler"],"gear":"bottleRocket","ability":"shield","allies":["dinaMite","duchessDazzle","rexRampage"],"brass":60,"script":[
			{"do":"film","shots":[sh(6.0,y.call(16,60,9),y.call(-6,0,8),"Loudspeaker|RETURN ALL UNITS. RETURN ALL UNITS.",{"to":y.call(10,56,6)}),
				sh(4.5,y.call(2,53,1.5),y.call(-0.6,56.5,1.5),"Dina-Mite|I’ve been saving something. It’s everything.",{"cast":[["dinaMite",y.call(-0.6,56.5),y.call(0,0)],["rexRampage",y.call(1.6,57.4),y.call(0,0)]]})]},
			{"do":"go","at":y.call(-2,34),"goal":"Charge the gatehouse","barrage":2.2,"squads":[[0.1,4,ALL],[0.5,4,HEAVY]]},
			{"do":"smash","goal":"Bring down the gatehouse","targets":[{"struct":"yard_gate","at":y.call(-9,32,3),"name":"The gatehouse"},{"group":"tank28","at":y.call(4,28,1.5),"name":"Fuel tank"}],"n":10,"up":5,"guns":ALL},
			{"do":"go","at":y.call(0,10),"goal":"Push into the yard","squads":[[0.2,5,ALL]],"barrage":2.4},
			{"do":"smash","goal":"Put the fires out: drop the chimneys","targets":[{"struct":"stack1","at":y.call(-20,6,2),"name":"Chimney one"},{"struct":"stack3","at":y.call(8,-14,2),"name":"Chimney three"},{"group":"tank-2","at":y.call(-9,-2,1.5),"name":"Fuel tank"}],"n":14,"up":6,"guns":ALL,"arm":["slugger"]},
			{"do":"film","shots":[sh(6.0,y.call(0,14,3),y.call(6,-16,9),"Rex|ROOOOAR! …That one was on purpose.",{"to":y.call(-3,18,6),"cast":[["rexRampage",y.call(-1.5,9),y.call(6,-16)]],"do":[[0.6,"boom",y.call(8,-14,1),5.0],[1.0,"fall","stack3",0],[2.6,"fall","yard_paint",0]]})]},
			{"do":"fight","n":14,"up":6,"guns":ALL,"goal":"Break the last of the yard guard","gear":"motionSensor"},
			{"do":"go","at":y.call(0,-52),"goal":"Get to the assembly doors","squads":[[0.2,4,HEAVY]],"falls":[[0.45,"yard_offices",1]]}]}],
		["op","The assembly line",l.call(0,40),"",{"arm":["roaster","starlightZapper"],"allies":["dinaMite","duchessDazzle"],"gear":"glitchJug","ability":"rewind","brass":60,"script":[
			{"do":"travel","at":arrive(13,1),"text":"The assembly line|It’s still running. It’s making the same toy, over and over."},
			{"do":"film","shots":[sh(6.0,l.call(-5,52,4),l.call(0,10,2),"Dazzle|It’s one toy. It’s the same toy, thousands of times. No names. No scuffs.",{"to":l.call(-4,44,3)}),
				sh(5.0,l.call(3,47,1.6),l.call(0,50,1.5),"Dina-Mite|Mind the presses. They don’t look first.",{"cast":[["dinaMite",l.call(0,50),l.call(0,0)]]})]},
			{"do":"go","at":l.call(4.5,22),"goal":"Up the line. Mind the presses.","r":4.5,"squads":[[0.1,4,LINE],[0.6,3,ALL]]},
			{"do":"fight","n":8,"up":5,"guns":ALL,"goal":"Clear the first belt"},
			{"do":"go","at":l.call(-4.5,-14),"goal":"Up the line. Mind the presses.","r":4.5,"squads":[[0.2,4,HEAVY],[0.6,4,ALL]],"arm":["bubbleBlaster"]},
			{"do":"smash","goal":"Smash the control booths","gear":"fragGrenade","targets":[{"group":"boothw-15","at":l.call(-15.5,2,1),"name":"Booth one"},{"group":"boothw15","at":l.call(15.5,14,1),"name":"Booth two"}],"n":8,"up":5,"guns":ALL}]}],
		["op","The whole toy box",l.call(0,-20),"Dina-Mite|That was every blaster we own. I think I’m in love.",{"allies":["dinaMite","duchessDazzle"],"brass":100,"flag":"toybox","before":["Dina-Mite|I told you I brought everything.","You|That’s… all of them. That’s every blaster in the city.","Dina-Mite|They’re loaded. Pop one, throw it, catch the next. I’ll keep them coming."],"script":[
			{"do":"gauntlet","goal":"Every blaster in the box","up":5,"guns":LINE,"hp":70.0,"order":every}]}],
		["op","Get Snap back",l.call(0,-46),"",{"arm":["ranger","jackBlaster"],"allies":["dinaMite","duchessDazzle"],"brass":60,"script":[
			{"do":"go","at":l.call(0,-46),"goal":"Reach the end of the line","squads":[[0.1,5,ALL]],"r":4.5},
			{"do":"boss","goal":"Pop the Foreman","who":[{"name":"The Foreman","char":"mechaMax","gun":"pickaxe","hp":1300,"at":l.call(4.5,-54),"ability":"rush"}],"moves":["quake","quake","call","wreck"],"guns":HEAVY,"adds":4,"lines":[[0.6,"Foreman|Back on the belt!"],[0.3,"Foreman|I’ve got a QUOTA!"]]},
			{"do":"film","shots":[
				sh(4.5,l.call(3,-52,1.8),l.call(0,-57,1.4),"Snap|Forty-one doors. I counted. You took your time, kid.",{"cast":[["sergeantSnap",l.call(0,-57),l.call(3,-52)]],"prop":[["war","Cage",l.call(-2.4,-58.6),0.3]]}),
				sh(4.5,l.call(-3,-53,1.7),l.call(1.6,-55,1.5),"Dazzle|You’ve got a sticker on your helmet.",{"cast":[["sergeantSnap",l.call(0,-57),l.call(1.6,-55)],["duchessDazzle",l.call(1.6,-55),l.call(0,-57)]]}),
				sh(6.0,l.call(0.3,-53.4,1.7),l.call(0,-57,1.5),"Snap|Batch zero. First hundred off this line. One of us came out with a wonky ear, so they scrapped the lot. I climbed out of the bin.",{"keep":true,"fov":34}),
				sh(5.0,l.call(-2.4,-54,1.6),l.call(0,-57,1.5),"Snap|There was one other who got out. He couldn’t stand being a mistake. So he went back, and he put on a white coat.",{"keep":true,"fov":40})]}]}],
		["op","The Inspector",c.call(0,18),"",{"arm":["thunderspring","clockwork"],"gear":"stickyBomb","ability":"vortex","allies":["sergeantSnap","duchessDazzle","dinaMite"],"brass":120,"flag":"inspector","script":[
			{"do":"travel","at":arrive(13,2),"text":"The core|It’s warm in here. It smells like new."},
			{"do":"film","shots":[
				sh(5.5,c.call(-10,24,5),c.call(0,-18,5),"Inspector|Batch zero, number seven. And you brought me a whole box of rejects.",{"to":c.call(-6,20,3.5),"cast":[["recall:captainClick",c.call(0,-9),c.call(0,20)]]}),
				sh(4.5,c.call(2,-3,1.6),c.call(0,-9,1.7),"Inspector|Do you know what a scratch is? It’s the start of being thrown away.",{"keep":true,"fov":38}),
				sh(4.5,c.call(-2,12,1.7),c.call(0.6,16,1.5),"Snap|It’s the start of being somebody’s.",{"cast":[["sergeantSnap",c.call(0.6,16),c.call(0,-9)]]})]},
			{"do":"boss","goal":"Pop the Inspector","who":[{"name":"The Inspector","char":"captainClick","gun":"clockwork","hp":1500,"at":c.call(0,-8),"ability":"dash"}],"moves":["mail","lane","quake","call"],"guns":ALL,"adds":4,"lines":[[0.66,"Inspector|Recall them! RECALL THEM ALL!"],[0.33,"Inspector|I am not a MISTAKE!"]]},
			{"do":"film","shots":[sh(5.0,c.call(-6,4,2.4),c.call(0,-13,5),"Inspector|Then nobody leaves the line. Not me. Not anybody.",{"to":c.call(-8,8,3.5),"cast":[["recall:captainClick",c.call(0,-12),c.call(0,20)]],"do":[[2.6,"boom",c.call(-12,-14,2),4.0],[3.2,"boom",c.call(12,-14,2),4.0]]})]},
			{"do":"smash","goal":"Drop the roof on the furnace","targets":[{"struct":"pillar2","at":c.call(-11,2,2),"name":"West pillar"},{"struct":"pillar3","at":c.call(11,2,2),"name":"East pillar"},{"struct":"pillar4","at":c.call(-12,-14,2),"name":"North-west pillar"},{"struct":"pillar5","at":c.call(12,-14,2),"name":"North-east pillar"}],"n":16,"up":6,"guns":ALL,"barrage":3.4,"arm":["repeater"]},
			{"do":"boss","goal":"Finish it","who":[{"name":"The Inspector","char":"captainClick","gun":"dualBlades","hp":1400,"at":c.call(0,-6),"ability":"rush"},{"name":"Number Eight","char":"mechaMax","gun":"walloper","hp":700,"at":c.call(6,-4)}],"moves":["quake","mail","lane","wreck","quake"],"guns":ALL,"adds":4,"barrage":3.0,"arm":["harpoon"],
				"lines":[[0.7,"Inspector|You’re all going to be PERFECT!"],[0.35,"Inspector|Please. Please just get back in the box."]]},
			{"do":"film","shots":[
				sh(5.0,c.call(-3,2.4,1.7),c.call(0.8,-0.2,1.2),"Snap|Take the coat off, Eight.",{"cast":[["recall:captainClick",c.call(0,-1),c.call(3,3)],["sergeantSnap",c.call(2,1.4),c.call(0,-1)]]}),
				sh(5.5,c.call(1.8,1.2,1.5),c.call(0,-1,1.3),"Inspector|There’s a crack. Under the paint. It goes all the way round. I’ve painted over it every morning for twenty years.",{"keep":true,"fov":34})]},
			{"do":"choice","goal":"The Inspector","flag":"mercy","q":"Snap|Your call, kid.","a":[["Hold out your hand"],["Leave him to the furnace"]]}]}],
		["op","Get out",c.call(0,24),"",{"arm":["slipstream"],"ability":"dash","allies":["sergeantSnap","duchessDazzle","dinaMite"],"brass":80,"script":[
			{"do":"flee","at":c.call(0,30),"secs":15.0,"goal":"RUN","falls":[[1.0,"pillar4",0],[2.2,"pillar5",0],[4.0,"pillar2",0],[5.4,"pillar3",0],[7.5,"pillar0",0],[9.0,"pillar1",0]]},
			{"do":"travel","at":y.call(0,-50),"text":"The yard|Everything that can burn is burning."},
			{"do":"flee","at":y.call(0,-14),"secs":16.0,"goal":"RUN","r":5.0,"falls":[[1.5,"stack2",0],[3.0,"yard_offices",0],[6.0,"yard_offices",0]]},
			{"do":"flee","at":y.call(0,22),"secs":16.0,"goal":"RUN","r":5.0,"falls":[[1.0,"yard_paint",0],[3.0,"stack1",0],[5.5,"yard_stores",0]]},
			{"do":"flee","at":y.call(0,54),"secs":15.0,"goal":"RUN","r":5.0,"falls":[[1.0,"stack3",0],[2.5,"yard_gate",0]]},
			{"do":"film","shots":[
				sh(6.5,y.call(12,60,5),y.call(-2,0,8),"",{"to":y.call(16,61,9),"do":[[0.4,"boom",y.call(0,-20,3),9.0],[1.0,"boom",y.call(-14,0,3),9.0],[1.6,"boom",y.call(12,10,3),9.0],[2.2,"boom",y.call(0,-50,4),10.0],[3.0,"boom",y.call(-8,20,3),9.0],[3.6,"shake",1.0],[0.5,"fall","yard_gate",0],[0.9,"fall","yard_stores",0],[1.3,"fall","yard_paint",0],[1.8,"fall","yard_offices",0],[1.1,"fall","stack1",0],[1.5,"fall","stack2",0],[2.0,"fall","stack3",0]]}),
				sh(5.0,y.call(3,53,1.7),y.call(0,56.5,1.5),"Panic|Is everyone here? Is everyone HERE?",{"cast":[["princessPanic",y.call(1.4,56),y.call(0,40)],["sergeantSnap",y.call(-0.4,57),y.call(1.4,56)],["duchessDazzle",y.call(-2,56),y.call(0,40)],["dinaMite",y.call(3,57.4),y.call(0,40)]]}),
				sh(5.0,y.call(-2.4,54,1.7),y.call(-0.4,57,1.6),"Snap|All here. I counted twice. And the tape’s stopped.",{"keep":true})]}]}],
		["return","Go home",y.call(3.8,57,0),"",{"to":P(6,-9),"brass":100,"travel":"Toy City|Nobody’s in a hurry. It’s the first time all week."}],
		["hub","Toy City, putting itself back together",P(0,-9),"",{"stage":2,"leave":"One last thing to do"}],
		["op","The first scratch",P(0,-6),"",{"script":[{"do":"film","shots":[
			sh(6.0,P(12,22,10),P(0,0,2),"You|We lost count of how many times this city’s been knocked down.",{"to":P(6,18,6)}),
			sh(5.5,P(-4.4,-2,1.7),P(-6,-5.4,1.4),"Gus|New hotel. Same skirting. I’ve stopped putting the date on them.",{"cast":[["gearboxGus",P(-6,-5.4),P(-4,-2)],["turboTim",P(-7.6,-5.2),P(-6,-5.4)],["sparky",P(-4.4,-6.2),P(-6,-5.4)]]}),
			sh(5.5,P(-1.2,9.6,1.8),P(1.2,4.8,1.3),"Mabel|Six hundred caps. I’m making a quilt.",{"cast":[["sparky",P(1,5),P(4,7)],["blockhead",P(2.8,4.4),P(1,5)],["boltBuddy",P(-0.8,4.6),P(1,5)],["rexRampage",P(4,5.4),P(1,5)]]}),
			sh(6.0,P(-7,9,1.7),P(-4,6,1.4),"Dina-Mite|They asked me what they’re supposed to do now. I said: whatever you like. They looked at me like I’d grown a second head.",{"cast":[["dinaMite",P(-4,6),P(-7,9)],["recall:blockhead",P(-2.4,5),P(-4,6)],["recall:captainClick",P(-5.4,4.8),P(-4,6)]]}),
			sh(6.0,P(2.4,-2,1.7),P(0,-5,1.5),"Snap|Kid. There’s a scratch on your arm. When did you get that?",{"cast":[["sergeantSnap",P(0,-5),P(1.8,-3.4)],["player",P(1.8,-3.4),P(0,-5)]]}),
			sh(4.5,P(1.1,-5.8,1.7),P(1.8,-3.4,1.4),"You|Which one?",{"keep":true,"fov":36}),
			sh(6.0,P(0.4,8.6,1.7),P(0,4.8,1.5),"Panic|The fountain’s staying in the middle.",{"cast":[["princessPanic",P(0.8,5.0),P(0,9)],["duchessDazzle",P(-0.8,5.0),P(0.8,5.4)]]}),
			sh(4.0,P(0.6,7.6,1.6),P(-0.8,5.0,1.5),"Dazzle|…I was going to say by the hotel. I’m joking. I’m JOKING.",{"keep":true,"fov":36}),
			sh(9.0,P(0,12,2.2),P(0,0,2.4),"You|This place is looked after.",{"to":P(0,26,15),"cast":[["princessPanic",P(1.4,5),P(0,20)],["duchessDazzle",P(-1.4,5),P(0,20)],["sergeantSnap",P(3,4.6),P(0,20)],["dinaMite",P(-3,4.6),P(0,20)],["gearboxGus",P(4.6,4),P(0,20)],["nitroNina",P(-4.6,4),P(0,20)],["turboTim",P(-6,3.2),P(0,20)],["boltBuddy",P(6,3.2),P(0,20)],["sparky",P(0,3.6),P(0,20)],["rexRampage",P(7.4,2.2),P(0,20)],["recall:captainClick",P(-7.4,2.2),P(0,20)],["player",P(0,5.6),P(0,20)]]}),
			sh(7.0,P(0,26,15),P(0,0,8),"FALLEN CITY|Thank you for playing.",{"to":P(0,30,24),"at2":P(0,-10,14)})]}]}]]

# ------------------------------------------------------------------ who is in town, and what they say
static func people(ep: int) -> Array:
	match ep:
		10: return [
			["dina","dinaMite","Dina-Mite",P(6,-10),true],["panic","princessPanic","Panic",P(-4,8),true],["dazzle","duchessDazzle","Dazzle",P(-8,-10),true],["snap","sergeantSnap","Snap",P(-6,3),false],
			["gus","gearboxGus","Gus",P(0,-9),false],["mabel","sparky","Mabel",P(10,1),false],["nina","nitroNina","Nina",P(-10,9),true]]
		11: return [
			["click","captainClick","Captain Click",P(-7,-3),true],["dina","dinaMite","Dina-Mite",P(1,4),true],["panic","princessPanic","Panic",P(4,1),true],["dazzle","duchessDazzle","Dazzle",P(-3,5),true],
			["books","boltBuddy","The bookseller",P(5,-5),false],["medic","sparky","Sparky",P(9,6),false],["max","mechaMax","Max",P(6,-2),false],["weaver","brickette","Brickette",P(-5,7),false]]
		12: return [
			["gus","gearboxGus","Gus",hill(-10,-1),true],["panic","princessPanic","Panic",hill(-8,6),true],["dina","dinaMite","Dina-Mite",hill(-3,8),true],["mabel","sparky","Mabel",hill(-6,2),false],
			["bolt2","boltBuddy","Bolt",hill(-2,1),false],["hamish","rexRampage","Hamish",hill(3,8),false],["soldier","captainClick","No. 4011",hill(-11,3),false]]
		13: return [
			["dina","dinaMite","Dina-Mite",P(6,-10),true],["dazzle","duchessDazzle","Dazzle",P(-8,-10),true],["panic","princessPanic","Panic",P(-4,8),true],["snap2","sergeantSnap","Snap",P(-6,3),false],
			["gus","gearboxGus","Gus",P(0,-9),false],["mabel","sparky","Mabel",P(10,1),false],["nina","nitroNina","Nina",P(-10,9),true],["rex","rexRampage","Rex",P(9,9),false]]
	return []

const INTRO := {
	10:["Panic|Snow’s gone. Gus finished the hotel. I had TWO breakfasts.","Snap|It’s too quiet.","Panic|It’s not too quiet. It’s the right amount of quiet."],
	11:["Panic|We don’t have a plan, do we.","Dazzle|We’re on a stolen train going very fast. That’s nearly a plan."],
	12:["Panic|Everybody alive? Shout if you’re not!","Dina-Mite|I’m never getting in a boat with you again."],
	13:["Dazzle|There it is.","Panic|I forgot how small it looks from here.","Dazzle|It isn’t small."],
}

const ARRIVE := {
	"blocknine":{"dina":["Dina-Mite|Five buildings. I give it an hour."],"panic":["Panic|That’s the cinema. I had my first date there. It was with popcorn."],"dazzle":["Dazzle|Red numbers on the doors. They’ve priced us."],"nina":["Nina|Watch the upstairs windows. I would be in the upstairs windows."]},
	"railyard":{"dina":["Dina-Mite|Two towers at the back, one on the left. I hate being looked at."],"panic":["Panic|Can you hear knocking?"],"dazzle":["Dazzle|RETURNS. As if we were a pair of shoes."],"nina":["Nina|Last week I’d have been flying cover for people like this. Weird week."]},
	"fort":{"click":["Captain Click|I know every brick in that wall. I sold it to them. Cash."],"dina":["Dina-Mite|Oh, that’s beautiful. I’m going to ruin it."],"panic":["Panic|We used to build these. Ours had a snack window."],"dazzle":["Dazzle|Two walls, two gates, one tower. Symmetrical. How dull."]},
	"canal":{"click":["Captain Click|If we sink, plastic fruit floats. Just so you know."],"dina":["Dina-Mite|I don’t swim. I should have mentioned that earlier."],"panic":["Panic|I’m driving."],"dazzle":["Dazzle|She’s driving. Hold on to something."]},
	"trench":{"gus":["Gus|Stay in the ditch. The ditch is your friend."],"panic":["Panic|This was all buttercups."],"dina":["Dina-Mite|Rings on the ground mean shells. Rings are bad."]},
	"viaduct":{"gus":["Gus|My grandad built that. Lovely bit of work. Blow it up."],"panic":["Panic|Don’t look down. I looked down."],"dina":["Dina-Mite|Three drums of fuel, right where I’d have put them."]},
	"yard":{"dina":["Dina-Mite|Four chimneys. Not for long."],"dazzle":["Dazzle|Every toy in the room came out of those doors. Even us."],"panic":["Panic|I was born in there? It’s so ugly."],"nina":["Nina|No air cover. No aliens. Just us. Strange."]},
}

const TALK := {
	10:{
		"dina":{"about":["Dina-Mite|I came up for Gus’s hotel opening. There was going to be cake."],"news":[["Dina-Mite|Rockets. Bring rockets. If a wall’s in your way, it’s only in your way once.","Dina-Mite|Take out half of one floor and everything above it comes down on its own."],["Dina-Mite|Remote charges for the railyard. Throw it, walk away, press the button. Walk away FIRST."],["Dina-Mite|Whatever’s on that train is heavy. I can feel it in the floor."]],"come":["Dina-Mite|I thought you’d never ask. I packed for this."]},
		"panic":{"about":["Panic|I’m allowed one quiet month a year. This was going to be it."],"news":[["Panic|They took the bakery sign down because the paint was ‘non-original’. I painted that sign."],["Panic|Snap’s gone quiet. Not normal quiet. The other kind."],["Panic|If it goes wrong, we run. Together. Nobody does anything heroic. Snap, I’m looking at you."]],"come":["Panic|Second-luckiest scarf. Let’s go."]},
		"dazzle":{"about":["Dazzle|I’ve been caged by aliens and copied by a projector. I will not be put in a BOX."],"news":[["Dazzle|They were so sure we’d just get in. That’s what scares me. How many towns just got in?"],["Dazzle|Batch zero. I looked it up. The first hundred off the line, every one of them scrapped."],["Dazzle|Whatever happens tonight, we leave with everybody."]],"come":["Dazzle|Lead on."]},
		"snap":{"about":["Snap|You know everything about me that matters.","Snap|…Nearly everything."],"news":[["Snap|They move like soldiers and they shoot like clerks. Use that."],["Snap|Page one. I didn’t think anybody still had that list."],["Snap|Kid. If I tell you to run, you run. Say it back to me.","You|If you tell me to run, I run.","Snap|Good."]]},
		"gus":{"about":["Gus|Fourth hotel. I’m getting quite quick at them."],"news":[["Gus|The vault’s open. Every blaster in the city’s on that stall. Your rack holds four. Swap them whenever you like."],["Gus|Gadgets are free. I’m not charging for gadgets in a war."],["Gus|I’ve put sandbags round the fountain. The fountain! What have we come to."]]},
		"mabel":{"about":["Mabel|I came for a weekend and a building fell on me."],"news":[["Mabel|I gave one of them soup. One of the white caps. He looked at it for a whole minute. Then somebody shouted and he put it down so carefully."],["Mabel|He came back for the soup. Same lad. Wouldn’t tell me his name. Said he’s got a number."],["Mabel|I’ve packed the urn. I’m not saying we’ll lose. I’m saying I’ve packed the urn."]]},
		"nina":{"about":["Nina|Reformed. Mostly."],"news":[["Nina|I’ve been on the wrong side of a siege. The trick is to keep moving and break their things."],["Nina|You came and got us. I won’t make a speech."],["Nina|Nine engines to pull one machine. I’d run. I’m not going to. But I’d run."]],"come":["Nina|Finally. I’ve been stacking sandbags like a civilian."]},
	},
	11:{
		"click":{"about":["Captain Click|Plastic fruit. And, briefly, bricks. I regret the bricks."],"news":[["Captain Click|A very polite toy bought four hundred bricks off me. Paid in full. I should have asked what for."],["Captain Click|I helped knock down a wall! ME! I threw a pear!"],["Captain Click|I’ll mind the stalls. You mind the everything else."]],"come":["Captain Click|I know where every brick is. Some of them are wobbly. On purpose."]},
		"dina":{"about":["Dina-Mite|You know me. I’m the loud one."],"news":[["Dina-Mite|Mortars behind the wall. Sticky bombs on the gate. After that, use your imagination."],["Dina-Mite|They’ve cut the dart line from the desk. We’re down to what’s in our hands."],["Dina-Mite|I don’t like water. I don’t like boats. I LOVE revenge."]],"come":["Dina-Mite|You had me at ‘fort’."]},
		"panic":{"about":["Panic|I crashed a train. I’m not proud of it. I’m a bit proud of it."],"news":[["Panic|Snap would know what to do.","You|He’d tell us to count the doors.","Panic|One. There’s one door. It’s got mortars behind it."],["Panic|I keep turning round to tell him things."],["Panic|Bathtub crew rides again. I’ve named the rafts. Don’t ask."]],"come":["Panic|Right behind you. Well. Beside you. Well. You go first."]},
		"dazzle":{"about":["Dazzle|I found their stop lever in the end. It came off in my hand."],"news":[["Dazzle|The fort’s got a tower in the middle. Whatever they’re proud of, it’s in there."],["Dazzle|Twenty years of the same order. It’s not even cruel. It’s just… stuck."],["Dazzle|Three rafts, one flood, my sister steering. I’ve made my peace."]],"come":["Dazzle|Very well. Try to keep up."]},
		"books":{"about":["Bookseller|All three children are safe. They’re in the dictionary again."],"news":[["Bookseller|They took my books because the spines were cracked. A book with a cracked spine is a GOOD book."],["Bookseller|My youngest asked if she was damaged stock. I told her she was a first edition."],["Bookseller|Go and get your friend back."]]},
		"medic":{"about":["Sparky|Tape. That’s the whole secret. Tape and shouting."],"news":[["Sparky|You’ve got a chip in your shoulder. An actual one. Leave it, it suits you."],["Sparky|One of the white caps let me patch him up. He cried. He said nobody’d ever fixed him before. They just repaint."],["Sparky|I’ve put the good tape in your pack."]]},
		"max":{"about":["Max|I carry things. Today I carried a cannon."],"news":[["Max|Their bricks are glued at the corners. Hit the corners."],["Max|I moved the rubble. It’s a rockery now."],["Max|Boats are in. I carried them. They’re heavier than they look."]]},
		"weaver":{"about":["Brickette|This is still my rug."],"news":[["Brickette|Boot prints. All over the border. In STEP."],["Brickette|I’ll weave this into the edge. The day we chased them off it."],["Brickette|The water’s got the fringe wet. I’m choosing not to look."]]},
	},
	12:{
		"gus":{"about":["Gus|This is my village. That’s my mill. Was my mill. We’ll see."],"news":[["Gus|Four bunkers. Rockets go straight through them. I checked. With a rocket."],["Gus|Grandad built that viaduct with a teaspoon and a grudge. He’d understand."],["Gus|When it comes, go for the sides. Everything I’ve ever built, it’s the sides that go."]],"come":["Gus|I’ll bring biscuits."]},
		"panic":{"about":["Panic|I’ve fallen off a road, a river and a waterfall. I’m running out of things."],"news":[["Panic|He walked past here. He was COUNTING. That means he knew we’d come."],["Panic|I’ll do the charges. I’m good with bows."],["Panic|I’m not scared. My legs are scared. They’re doing it without me."]],"come":["Panic|Yes. Obviously. Let’s go."]},
		"dina":{"about":["Dina-Mite|I’ve been wet for two days."],"news":[["Dina-Mite|Shells land where the rings are. So don’t be where the rings are."],["Dina-Mite|Remote charges, fuel drums, a bridge. It’s like my birthday."],["Dina-Mite|It’s big, it’s slow and it hits like a wardrobe. Stay behind it."]],"come":["Dina-Mite|Point me at something."]},
		"mabel":{"about":["Mabel|The inn’s got three walls. That’s most of a building."],"news":[["Mabel|There’s soup. There’s always soup. They can’t recall soup."],["Mabel|Eleven of the white caps turned up at the back door last night. Caps in their hands. I’ve put them on washing-up."],["Mabel|I’m staying with the kettle. Somebody has to."]]},
		"bolt2":{"about":["Bolt|They burned the lanterns. Every one. I remember all of them. That’s what I’m for."],"news":[["Bolt|I was in a crate for two days with their filing. I have learned some very boring secrets."],["Bolt|The orders don’t change because nobody’s writing them."],["Bolt|When it’s over I’m going to need a lot of paper."]]},
		"hamish":{"about":["Hamish|The sheep are up the tor. They’ve got more sense than us."],"news":[["Hamish|That’s my top field. It had a name. It was called Top Field."],["Hamish|There’s a daisy in the third crater. I’ve put a fence round it."],["Hamish|If it comes this way I’m going to say something very rude to it."]]},
		"soldier":{"about":["No. 4011|I don’t have a name. I’m on a list.","You|What would you like to be called?","No. 4011|…Can I think about it?"],"news":[["No. 4011|I put the soup down. In the city. I wanted to say I’m sorry about the soup."],["No. 4011|There’s a tape in the machine. We all heard it. We just thought it was somebody."],["No. 4011|I thought about it. I’d like to be Kevin. Is that taken?","You|There’s one in Rome. He won’t mind."]]},
	},
	13:{
		"dina":{"about":["Dina-Mite|I brought every blaster in three towns. They’re in the cart. Don’t kick the cart."],"news":[["Dina-Mite|Four chimneys, two halls, one gatehouse. I made a list. It’s a very short list. It says ‘all of it’."],["Dina-Mite|I don’t know what to do with my hands."],["Dina-Mite|Come and see the crater."]],"come":["Dina-Mite|Try and stop me."]},
		"dazzle":{"about":["Dazzle|I was number sixty-two on page nine. ‘Voice: excessive.’"],"news":[["Dazzle|Snap’s in there. He’ll be pretending he’s fine."],["Dazzle|It’s so quiet. I might sing something. Badly."],["Dazzle|Middle of the square."]],"come":["Dazzle|Let’s go and be excessive."]},
		"panic":{"about":["Panic|Hello. It’s me. We live here again!"],"news":[["Panic|I’m holding the city. Somebody has to and I’ve got the scarf for it.","Panic|Bring him home."],["Panic|He came HOME. He told me I’d stacked the sandbags wrong. I hugged him so hard his helmet popped off."],["Panic|Look at it."]],"come":["Panic|I was hoping you’d say that and also hoping you wouldn’t."]},
		"snap2":{"about":["Snap|Batch zero, number seven. That’s all of it. That’s the whole secret.","You|That’s it?","Snap|It was a very heavy one."],"news":[["Snap|…"],["Snap|I counted the doors on the way in and the doors on the way out. Same number. I left them open.","Snap|Eight wanted to know what happens to rejects out here. I said, mostly they get asked to help with the washing-up."],["Snap|Go on. They’re waiting."]]},
		"gus":{"about":["Gus|Foundations are still good. They always are."],"news":[["Gus|I’ve got two hundred builders and half of them used to have caps on. They’re VERY good at straight lines."],["Gus|Hotel number five. I’m putting your name on a brick. A small one."],["Gus|Mind the wet paint."]]},
		"mabel":{"about":["Mabel|The urn came back with me. So did the ladle."],"news":[["Mabel|Eat something. You can’t storm a factory on nothing."],["Mabel|Everybody’s fed. Everybody. I had to borrow a bathtub."],["Mabel|Sit. Down."]]},
		"nina":{"about":["Nina|I know what it’s like to work for something because it said it knew best."],"news":[["Nina|Half those caps will drop the second somebody tells them they’re allowed to."],["Nina|Tim’s teaching them to play cards. They keep following the rules. It’s awful."],["Nina|Best view in the city, from down here."]],"come":["Nina|I’ll take the high ground. Habit."]},
		"rex":{"about":["Rex|I was a birthday party dinosaur. Then a prisoner. Now I’m in an army. I’d like to go back to parties."],"news":[["Rex|Is there going to be shouting? I’m good at the shouting."],["Rex|They want me to open the new playground. ME. I get to do the ROAR."],["Rex|roar."]]},
	},
}
