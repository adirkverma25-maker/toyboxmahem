# Motion Shop

Open **Loadout → Skin Shop**. Pick a class or Knife, then select a finish to preview it. Own the base weapon before purchasing. Confirm the coin total, then choose **Equip skin**. You can restore the original appearance or Flutterby for free. A mid-match change takes effect on the next respawn.

All 27 ranged weapons have animated finishes. The five alternate Toy Knife models use their existing draw and inspect animations. Prices are 250, 350 or 500 coins. Ownership and selection follow the current profile. A story loan does not unlock its base weapon in the shop.

**Turn around** shows the reverse side of a finish. **Replay motion** restarts its preview. All-rounder adds 15 coins before difficulty scaling for finishing a match with at least 3 pops and 200 objective points.

| Gun | Finish | Coins |
|---|---|---:|
| Yo-Yo Slinger | Camellia | 250 |
| Roaster | Solar Flare | 350 |
| Mortar | Moonrise | 500 |
| Clockwork | Escapement | 500 |

![Clockwork preview](escapement.png)

The animation can help you read a reload or charge. Finishes share the original weapon stats and hit detection. Reduced Motion freezes the added ranged effects and shop previews.

![Confirming a 500-coin purchase with 825 available](purchase.png)

[Loadout](menu_loadout.png) · [Equipped and 325 remaining](equipped.png) · [Pinwheel](pinwheel.png) · [Hive Fang](hive.png)

![Jackpot in the training range](jackpot.png)

## Melee skins and combos

| Weapon | Skin | Coins |
|---|---|---:|
| Toy Sword | Koi Current | 500 |
| Twin Tacks | Comet Twins | 500 |
| Riot Shield | Rosette | 500 |
| Toy Spear | Lantern Pike | 350 |
| Toy Pickaxe | Geode | 350 |

Hits in a row now step through three different swings per weapon (`MeleeModel.VIEW_KEYS`, then `COMBO`; `ARM_COMBO` is the toy's arm). A pause of 0.9 s starts over. Each skin adds a finisher to the third hit, and each Toy Knife model has its own trick on the third slash (`Knife._trick`). Damage, reach and timing are the same on every swing.

![Third hits](melee_finishers.jpg)
![Koi Current in the shop](melee_shop.jpg)

The models are built by `tools/art/melee_skins.py` into `assets/melee/skins.glb`.

## Reload styles

`scripts/weapons/reload_styles.gd` gives 14 guns their own reload movement, and 10 skins a bigger version of it. Reload times and the moment ammo arrives are untouched. Reduced Motion turns the flourishes off.

![Reloads](reloads.jpg)

`tools/anim_sheet.tscn` draws these sheets: `godot --path . res://tools/anim_sheet.tscn -- --autotest=x --out=<directory> [--only=<text>]`. Needs a window.

## Multiplayer

Protocol 148 carries a flag for the active ranged finish. The local player sees animation and remote players see the resting finish. Third-person Toy Knives keep the shared melee model. Melee skins are the same: only you see yours. Other players see the normal weapon. A 148 build requires a matching relay. See the [online setup checklist](../codex/STORY_AND_ONLINE.md#b1-online-play-already-working) for release coordination.

## Balance

| Attack | Player damage | Cooldown |
|---|---:|---:|
| Toy Knife slash | 30 | 0.20 s |
| Toy Knife stab | 45% to 100% of 150 with charge | 0.50 s |
| Toy Pickaxe | 70 | 0.60 s |

The Pickaxe still deals 360 damage to structures. Throwing Knives keep their existing ranged stats.

## Checks

Run in an imported Godot 4.7 project. The shop test needs a fresh isolated Linux profile.

```sh
XDG_DATA_HOME="$(mktemp -d)/skin-test" godot --headless res://tools/test_skins.tscn
godot --headless --fixed-fps 30 -- --screen=shieldtest
GODOT=godot sh tools/test_classes.sh
GODOT=godot sh tools/test_achievements.sh
```

With a window, append `-- --screen=loadout-skins --shots=<directory>` or `-- --screen=loadout-knife --shots=<directory>` to the Godot command. For two-copy play use the local relay instructions in [CLAUDE.md](../../CLAUDE.md).

## Art source

[Blender collection and design sheets](https://github.com/adirkverma25-maker/toyboxmahem/tree/a47eb12f2abcf9caaad14bc2964a2aac69bf29f4/docs/motion-shop)

The game builds the original weapon, recolors its materials and attaches only the decorative meshes. The Blender exporter groups geometry by animated pivot and samples 49 poses over four seconds. The Godot converter writes compressed scenes under `assets/skins/`. These are already included. To rebuild them from the linked Blender source, run from the repository root.

```sh
blender -b /path/to/Motion-Shop.blend --python-exit-code 1 -P docs/motion-shop/bake/export.py
blender -b --factory-startup -P tools/art/festival_finishes.py
godot --headless --script docs/motion-shop/bake/convert.gd
```
