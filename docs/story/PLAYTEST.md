# Hold for Applause · Campaign playtest

Open the project in Godot 4.7, run the main scene and choose **Story** from the lobby. **Begin** starts the prologue. **Continue** resumes at the checkpoint. The chapter buttons restart a chapter. Replaying an earlier chapter preserves your later checkpoint. A chapter that changes arenas selects its map in the lobby.

The story uses the regular solo movement, weapons, physics and combat loop. Your current kit is on loan until you leave. Collect question marks for the scrapbook. Use the displayed binding to skip a scene. For gadgets, equip the indicated slot, then press and release fire near the ring. At a fork, stand on a pad and press Inspect to confirm. Walk away to reconsider. Pause offers **Restart checkpoint**.

| Episode | First clear | Playtest focus |
|---|---:|---|
| Prologue · Two short, one long | 25 | Hit the paddles, dash through the gate and ride a launch pad to the shelf. |
| 1 · The cheap seats | 75 | Guard the desk, open the drawer, knock three times and cut through the wall passage. |
| 2 · Take two | 75 | Cloak before the red line. Wait for the clapboard to reopen. Choose the radio feed. |
| 3 · Express service | 75 | Face the parcel and grab each cable. Stay near the moving carton and complete both portal placements. |
| 4 · A house for a house | 75 | Use Winch Claw on the collector. Trigger the latch to bring down the model toll house. |
| 5 · Every single one | 75 | Hold the slingshot at full draw. Collect the drop and hold the scale. |
| Finale · House lights | 100 | Dodge the rotating drum, rewind and choose the stage or the train. |

The first clear of each episode pays coins once per profile, totaling **500**. The radio choice changes a later callout. Both finale choices have a dedicated closing scene. Replaying lets you change the choice without earning another payment. The seven story achievements share 80 XP. The full 31-achievement catalog totals 1,000 XP. Changes to existing values affect Toybox Terror, Playroom Champion, Grown-Up Mode and Every Game in the Box. Live Epic configuration is separate.

## In-engine captures

[Finale badge](../codex/screens/story/house_lights.png) · [Locked badge](../codex/screens/story/house_lights_locked.png)

[Lobby](../codex/screens/story/story_lobby.png) · [Chapter select](../codex/screens/story/story_menu.png) · [Paddles](../codex/screens/story/beat_0_0_0.png) · [Wall passage](../codex/screens/story/beat_1_3_0.png)

| Episode | Opening | Closing |
|---|---|---|
| Prologue | ![Closing time](../codex/screens/story/scene_0_0.png) | ![Results](../codex/screens/story/scene_0_1.png) |
| 1 | ![Reset](../codex/screens/story/scene_1_0.png) | ![Five points](../codex/screens/story/scene_1_1.png) |
| 2 | ![Places](../codex/screens/story/scene_2_0.png) | ![The edit](../codex/screens/story/scene_2_1.png) |
| 3 | ![Special delivery](../codex/screens/story/scene_3_0.png) | ![Open here](../codex/screens/story/scene_3_1.png) |
| 4 | ![Water damage](../codex/screens/story/scene_4_0.png) | ![Under the wheel](../codex/screens/story/scene_4_1.png) |
| 5 | ![Stock check](../codex/screens/story/scene_5_0.png) | ![Display model](../codex/screens/story/scene_5_1.png) |
| Finale | ![In person](../codex/screens/story/scene_6_0.png) | ![One more](../codex/screens/story/scene_6_3.png) |

[Open stage](../codex/screens/story/scene_6_1.png) · [First service](../codex/screens/story/scene_6_2.png)

## Boss rules

Watch the red lane and the countdown. Step clear before contact. A hit in the lane costs 34 health unless protected. Weapon targets accept hits during the open interval. Each cleared phase has its own checkpoint.

- [The Second Assistant](../codex/screens/story/boss_2.png) fakes two claps before closing. Light both gloves and use the vortex.
- [The Counterweight](../codex/screens/story/boss_4.png) swings forward on the fifth beat. Use Iron Hide during the approach and hit the bell on recovery.
- [Last Call](../codex/screens/story/boss_6.png) attacks across the deck. Move forward or back to clear the stripe. Hold the bow at full draw before releasing.

## Scope

This is a compact playable adaptation of [the script](HOLD_FOR_APPLAUSE.md). The project uses miniature sets over existing arenas, hard cuts between some locations, staged props and subtitled scenes. The toll house tips as a single prop. Some gadget tasks check use near a marker. The script's estimated runtime is a writing target. A timed human playthrough, recorded voices and co-op are outstanding.

## Verification

After importing the project, run these from the repository root. The last command requires Linux and an empty isolated data directory.

```sh
for chapter in prologue 1 2 3 4 5 finale; do
  godot --headless --fixed-fps 30 -- --screen=story:$chapter || exit 1
done
godot --headless --fixed-fps 30 -- --screen=story:2 --right
godot --headless --fixed-fps 30 -- --screen=story:finale --right
GODOT=godot sh tools/test_classes.sh
GODOT=godot sh tools/test_achievements.sh
XDG_DATA_HOME="$(mktemp -d)/story-test" godot --headless res://tools/test_story_save.tscn
```

The driver positions actors and accelerates interludes. Save tests check class and slot assignments for every loan, then simulate local account switches and a first Epic profile transfer. To render the full locked and unlocked icon set, run `godot -- --screen=achicons --shots=/absolute/path/to/existing/directory` with a display. For captures, omit `--headless` and append `--shots=/absolute/path/to/existing/directory`. Use `--gallery` for scene stills or `--boss-view` for the first boss deck. The menu selectors are `story:lobby` and `story:menu`.
