# Hold for Applause · First playable chapter

Open the project in Godot 4.7, run the main scene and choose **Story** from the lobby. **Begin** starts the prologue. **Continue** returns to the current checkpoint. The chapter buttons restart a chapter. The opening episodes use Bedroom Brawl. Starting Story from another map loads Bedroom Brawl and selects it in the lobby.

Use the displayed binding to skip a scene. Approach the gold marker for each task. For gadgets, equip the indicated slot, then press and release fire. Use Inspect three times near the carton. Walk into the floating question marks to keep scraps. Pause offers Restart checkpoint. Your first clear pays 25 coins for the prologue and 75 for chapter one. Replays pay zero. The two local story achievements are worth 10 XP each. Toybox Terror is now 60 XP, keeping the catalog at 1,000.

## In-engine captures

[Lobby](../codex/screens/story/story_lobby.png) · [Story menu](../codex/screens/story/story_menu.png) · [Paddles](../codex/screens/story/beat_0_0_0.png) · [Wall passage](../codex/screens/story/beat_1_3_0.png)

| Closing time | Results |
|---|---|
| ![Soldier, Bolt and Panic](../codex/screens/story/scene_0_0.png) | ![Bolt in the carton](../codex/screens/story/scene_0_1.png) |
| Reset | Five points |
| ![The empty desk](../codex/screens/story/scene_1_0.png) | ![Film return](../codex/screens/story/scene_1_1.png) |

## Scope for review

The runner uses the regular solo game loop with the untimed training rules. Each chapter defines its loan kits, set locations, objectives and lines. The opening is a compact playable adaptation. Stage changes use cuts. The wall passage is a constructed set inside Bedroom Brawl. Several props are scripted, including the gate and drawer. Some gadget objectives detect use near the marker, without evaluating the resulting placement. The runner checks the launch height and the desk fight separately. This version has no recorded voices. Later chapters, decisions and bosses remain in the [script](HOLD_FOR_APPLAUSE.md).

## Verification

After importing the project, run these from the repository root.

```sh
godot --headless -- --screen=story:prologue
godot --headless -- --screen=story:1
GODOT=godot sh tools/test_classes.sh
GODOT=godot sh tools/test_achievements.sh
XDG_DATA_HOME="$(mktemp -d)/story-test" godot --headless res://tools/test_story_save.tscn
```

The last check is Linux-only and requires a fresh isolated data directory. It simulates a first Epic profile switch locally. The objective tests accelerate interludes, position the actor and exercise game callbacks. They do not measure player completion time. For screenshots, omit `--headless` and append `--shots=/absolute/path/to/existing/directory`. The menu selectors are `story:lobby` and `story:menu`.
