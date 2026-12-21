# Fallen City

Start in **Lobby → Story → Begin**. First clears lead into the next chapter. Pause to restart the current checkpoint. Continuing from the lobby resumes the last saved objective. Chapter select restarts the chapter route. Completed chapters replay their field missions with separate, temporary checkpoints. The campaign retains collected gear and completed village jobs.

Fallen City has seven chapters, 27 field missions and 153 field checkpoints. The first 24 mission designs each combine six assignments. Three additional missions have their own three-part mechanics. The game uses original procedural scenery, the existing toy rigs, game sounds and material library. The Sandpit is a new interpretation of the described location.

## Controls

| Action | Keyboard | Controller |
|---|---|---|
| Talk, salvage, confirm, craft | T | D-pad left |
| Cycle campaign weapons | 1 | Y |
| Cycle shop item, seal or construction piece | 2 or Q | RB |
| Activate field skill or stamp the press | T | D-pad left |
| Choose skill or ink | 2 or Q | RB |
| Steer the skiff | A and D | Left stick |
| Skip a cinematic | Space | Jump |

These are the default bindings. The HUD follows remapped actions.

## Field missions

Follow the bearing to the transmitter. Each assignment saves on completion and restores your health. A first mission clear pays 12 brass and one rank. Rank increases damage and starting charges. Every fourth kill restores a charge, up to four.

* **Pulse** damages nearby enemies. Use it when leeches surround the crawler.
* **Patch** heals you and restores the generator. Save a charge for a missed interception.
* **Freeze** stops drones for six seconds. Projectiles already in the air keep moving.

Look for gold scouts and retrieve their flight records. Carry nest cores back to the transmitter. Stay inside the moving signal or escort radius to make progress. Some assignments swap the firefight for a memory test, a switchboard, a searchlight route, a laser sweep or first aid.

## Route

1. **Thirty seconds.** Survive the full 30 seconds in Toy City as Medium with 160 HP and the ATM. Score at least three eliminations in that life. Missing either condition restarts the encounter. Look for the orange impact rings. Panic arrives as the buildings come down.
2. **Into the pile.** Start beside the wreck with the Toy Knife. Strike the spiders, recover a PLASTI-9 and Foam Fury, follow the beacons and meet Panic and Snap at the gate. Find the route to Brookhollow.
3. **The Lantern Library.** Ask Snap and Gus about the pods. Start at any of four green beacons. Catch the relay pulses, roll the spindle to the mill, solve the wax seal and clear the ink nest. Each job pays 40 brass once. The armory in the square reserves 50 for the binding. Go upstairs to the library. Match the required ink and stamp inside the gold band to print the skiff, crown and city plates. Bind the Truth Scroll for 50 brass, recover the motors, mast and sail, then assemble the skiff.
4. **All hands.** Walk across the deck to steer through twelve rings on each of three legs. Shoot the fighters and avoid incoming blasts. Bring three market vendors to the green shelter. If they fall behind, return for them. The shelter restores health during combat. The guard provides covering fire as the raiders land.
5. **Under the sand.** Move out of the Warden’s impact circle and fire after it strikes. Jump the shockwaves and dodge the rotating beams. Break four crystals at the first shield and five at the second. Open the cage, free Duchess Dazzle and take the keystone.
6. **The long way home.** Escort Dazzle, Panic, Snap, Dina-Mite and Bolt Buddy back along the forest trail. Protect the party and recover survey tools.
7. **Raise the city.** The fire station has already been saved. Match the Scroll’s pieces to the foundations. Protect three generators by intercepting 14 warheads at each site. Step back for a clear view. Four impacts destroy a full generator. Dodge Nina’s blast rings and Tim’s sightline, finish the last two districts and return the keystone to the plaza.

Brass, weapons, materials and checkpoint state stay with this campaign and profile. The seven first clears award 500 regular coins in total. No weapon becomes owned in multiplayer. The previous save namespace remains untouched.

## Pacing and test coverage

Run `GODOT=godot sh tools/test_fallen_city.sh` with Godot 4.7 after importing the project. It uses an isolated profile, exercises checkpoint storage and rewards, then runs each chapter from a fresh state. The regression check counts distinct stages and checks the simulated clock against a five-minute tolerance at the two-hour Scroll target and ten minutes at the four-hour ending target.

The scripted run reached the Scroll in **2h 00m 12s** and the ending in **4h 01m 18s** of simulated game time. These numbers combine separate chapter runs. The driver advances the clock, follows direct paths during assignments, teleports between story objectives, refills health and injects hits. It excludes two intentional opener failures. Rank and inventory differ from a continuous playthrough. Those shortcuts leave player pace, ammunition management, navigation and combat difficulty unverified.

For a human timing pass, start with a fresh profile. Record the clock at binding and after the plaza scene, along with retries, stretches of repetition, unclear bearings and any collision that blocks a route. Pause and resume from the lobby during flight and at a printing plate to check checkpoint recovery. Repeat with a controller. Windows performance and Epic integration still need separate checks.

For visual checks use `godot -- --screen=story:2 --shots=/existing/folder` and substitute the chapter number from 0 through 6.

## Screens from Godot

![Story menu](../codex/screens/story/story_menu.png)
![Toy City](../codex/screens/story/fallen_start_0.png)
![Over the edge](../codex/screens/story/fallen_film_0_59.png)
![Carpet forest](../codex/screens/story/fallen_start_1.png)
![Field mission](../codex/screens/story/fallen_mission_1.png)
![Library approach](../codex/screens/story/fallen_event_2.png)
![Printing the skiff plate](../codex/screens/story/fallen_atlas.png)
![Skiff flight](../codex/screens/story/fallen_flight.png)
![Bedroom market](../codex/screens/story/fallen_start_3.png)
![Warden](../codex/screens/story/fallen_event_4.png)
![Shield crystals](../codex/screens/story/fallen_shields.png)
![City air defense](../codex/screens/story/fallen_raid.png)
![Restored plaza](../codex/screens/story/fallen_film_6_15.png)
