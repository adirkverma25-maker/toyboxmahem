# Fallen City

Start in **Lobby → Story → Begin**. First clears lead into the next chapter. Pause to restart the current checkpoint. Continuing from the lobby resumes the last saved objective. Chapter select starts that chapter over.

This is a compressed, playable campaign. The two-hour Scroll milestone and four-hour ending are pacing goals for a larger production. Neither has been reached or measured in a human playthrough. The game uses original procedural scenery, the existing toy rigs, game sounds and material library. The Sandpit is a new interpretation of the described location.

## Controls

| Action | Keyboard | Controller |
|---|---|---|
| Talk, salvage, confirm, craft | T | D-pad left |
| Cycle campaign weapons | 1 | Y |
| Cycle shop item, seal or construction piece | 2 or Q | RB |
| Skip a cinematic | Space | Jump |

These are the default bindings. The HUD follows remapped actions.

## Route

1. **Thirty seconds.** Survive the full 30 seconds in Toy City as Medium with 160 HP and the ATM. Score at least three eliminations in that life. Missing either condition restarts the encounter. Look for the orange impact rings. Panic arrives as the buildings come down.
2. **Into the pile.** Start beside the wreck with the Toy Knife. Strike the spiders, recover a PLASTI-9 and Foam Fury, follow the beacons and meet Panic and Snap at the gate. Find the route to Brookhollow.
3. **The Lantern Library.** Ask Snap and Gus about the pods. Start at any of four green beacons. Catch the relay pulses, roll the spindle to the mill, solve the wax seal and clear the ink nest. Each job pays 40 brass once. The armory in the square reserves 50 for the binding. Go upstairs to the library, make the Scroll, recover the motors, mast and sail, then assemble the skiff.
4. **All hands.** Bring three market vendors to the green shelter. If they fall behind, return for them. The shelter restores health during combat. The guard provides covering fire as the raiders land.
5. **Under the sand.** Move out of the Warden’s impact circle and fire after it strikes. Its attack cycle shortens twice as health falls. Open the cage, free Duchess Dazzle and take the keystone.
6. **The long way home.** Escort Dazzle, Panic, Snap, Dina-Mite and Bolt Buddy back along the forest trail. Protect the party and recover survey tools.
7. **Raise the city.** The fire station has already been saved. Match the Scroll’s pieces to the foundations. Dodge Nina’s blast rings and Tim’s sightline, finish the last two districts and return the keystone to the plaza.

Brass, weapons, materials and checkpoint state stay with this campaign and profile. The seven first clears award 500 regular coins in total. No weapon becomes owned in multiplayer. The previous save namespace remains untouched.

## Automated coverage

Run `GODOT=godot sh tools/test_fallen_city.sh` with Godot 4.7 after importing the project. The tests use scripted inputs, reposition the player and inject damage to progress through fights. They exercise objective logic, the arena load, selected combat paths and awards. They cannot assess natural route finding, difficulty, duration or story quality. For visual checks use `godot -- --screen=story:2 --shots=/existing/folder` and substitute the chapter number from 0 through 6.

## Screens from Godot

![Story menu](../codex/screens/story/story_menu.png)
![Toy City](../codex/screens/story/fallen_start_0.png)
![Over the edge](../codex/screens/story/fallen_film_0_59.png)
![Carpet forest](../codex/screens/story/fallen_start_1.png)
![Library approach](../codex/screens/story/fallen_event_2.png)
![Bedroom market](../codex/screens/story/fallen_start_3.png)
![Warden](../codex/screens/story/fallen_event_4.png)
![Restored plaza](../codex/screens/story/fallen_film_6_15.png)
