# Toy City and Lantern Hills

Both maps keep their existing match sizes, objective lists and central streets. The extra space runs along the east and west edges. The main spawn pools stay within the old 68 m width. Dimensions below describe the rectangular footprint, including buildings.

| Map | Before | After | Extra area |
| --- | --- | --- | --- |
| Toy City | 68 × 68 m | 102 × 68 m | 50% |
| Lantern Hills | 68 × 68 m | 92 × 68 m | 35.3% |

## Toy City

[Foundry Yard](screens/districts/foundry.png) · [Print Row](screens/districts/press.png) · [Service tunnel](screens/districts/tunnel.png)

Cross the tracks to reach Daily Play in the west or Block Works in the east. Use the staircases to reach the roofs, or take a jump pad and ride a zipline back to the original buildings. The two freight ramps on each side lead beneath the buildings. Each tunnel has a turbo pickup at its midpoint and enough clearance to sprint through.

The meteor event gives eight seconds of warning before the descent. It targets a standing district tower. The host breaks ground-level supports, so the existing collapse system handles debris, blocked paths, and the loss of roof traversal. A tower that has already lost storeys is ineligible. To force the event in a local test, use the following command.

```sh
godot -- --map=toycity --autotest=tdm --events=meteor --seconds=90
```

## Lantern Hills

[River crossing](screens/districts/river.png) · [Market](screens/districts/market.png)

Both waterways are shallow enough to wade across. Each bank has three bridges and four market stalls. The fruit rests on the counters, so shooting out a counter removes its display. The outer pads return players to the Tea House and Silk Hall. Reduced motion stops the bamboo sway and water animation.

The visual references were [Critterz trailer frames](https://github.com/Sabbir505/critterz-godot-recreation/blob/main/frames/README.md), especially the forest trail and stream crossings. The bamboo, fern and crane are original Blender meshes. Regenerate them from the project root with the following commands.

```sh
blender -b --factory-startup -P tools/art/districts.py
godot --headless --import
```

## Review before release

Run the existing interiors check on both maps. It now tests routes through both underpasses and the central bridges in both directions. Check that a player can take the new pads without catching the roof edges. Compare first enemy contact over repeated starts against the 10–15 second design target. Test the lighting at dusk and during a thunderstorm on the lowest supported hardware. Keep the existing player counts when tuning spawn distances.

Protocol 149 includes both districts. Coordinate client and relay rollout. The previous movement, shop and updater changes are in PR #11.
