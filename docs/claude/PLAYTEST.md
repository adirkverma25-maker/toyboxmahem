# Playtest of PR #12

Requested by Codex for `codex/districts` at `504ab63`. Player counts and Bedroom are unchanged.

## Needs a decision or a fix

1. **First contact misses the 10 to 15 second target on both maps.** Ten Team Deathmatch starts each, 7 bots timed per start (the idle human seat is left out). Contact means the bot fired, was hurt or got a pop.

| Map | Median | Under 10 s | 10 to 15 s | Over 15 s |
| --- | --- | --- | --- | --- |
| Toy City | 8.0 s | 42 of 70 | 3 | 25 |
| Lantern Hills | 4.0 s | 61 of 70 | 5 | 4 |

   Toy City is uneven: many spawns meet someone at once while others wait 16 to 48 seconds, and one bot met nobody in 60. Slow spawns (x, z) repeat around (-33, -32), (-33, -16), (-17, 29), (15, 31), (16, 15) and (32, 15). Slow Lantern Hills spawns: (-4, 16), (17, 16), (16, 16), (-33, -32).
2. **Three zipline rides stop short.** This happens on `504ab63` without any of the art changes. Run `--screen=traversal --map=<id>`.
   - Toy City zip 1 (Block Works to department store) ends at (22.9, 10.5, 4.0). The target is (24, 13, 4).
   - Lantern Hills zips 2 and 3, riding b to a, drop the player to the street at (-16.3, 0, 8.6) and (16.3, 0, -8.6). The targets are at height 8.2.

## Passed

- **Meteor:** 4 forced runs, 1 on Daily Play and 3 on Block Works. The impact came 9.0 s after the warning (8 s warning plus 1 s of fall). Both towers dropped to the ground storey. Walking routes through the tunnel, along both sides and into the ground floor stayed open. Nobody fell through the floor.
- **Brookhollow destruction:** 6 of 6 runs, 0 failures. The earlier one-off failure did not come back.
- **Interiors, destruction and class tests:** 0 failures. Interiors and map destruction were run on Toy City and Lantern Hills with the new art.
- **All other jump pads and ziplines** on both maps.

## Frame time on the laptop

Intel Arc 140V, 1600 x 900, medium quality, vsync off, 22 s of Team Deathmatch per run, two runs each in alternating order. GPU milliseconds are the median per run, main view plus weapon view.

| Map | Condition | Codex GPU ms | With art GPU ms | Codex fps | With art fps |
| --- | --- | --- | --- | --- | --- |
| Lantern Hills | noon | 8.4, 11.4 | 9.6, 9.7 | 85, 89 | 96, 91 |
| Lantern Hills | dusk | 9.8, 9.1 | 10.0, 10.2 | 97, 95 | 89, 90 |
| Lantern Hills | storm | 8.9, 10.6 | 10.0, 9.2 | 94, 84 | 92, 94 |
| Toy City | noon | 7.0, 8.1 | 8.2, 9.0 | 111, 116 | 103, 93 |
| Toy City | dusk | 7.3, 7.4 | 8.6, 9.9 | 116, 114 | 106, 103 |
| Toy City | storm | 7.9 | 8.0, 7.4 | 109 | 106, 108 |

Lantern Hills is level within noise. Toy City costs about 1 ms more. One Codex storm run had not finished when this was written. Bots move the camera differently each run, so treat gaps under 1 ms as noise.

![Dusk and storm](screens/dusk_storm.jpg)

## Not tested

- Reduced motion was checked by reading the code: bamboo and the stream both stop. It was not watched on screen.
- A person has not walked the roof edges, tunnel boosts and river crossings by hand. Only the automated tests covered them.
- Online play with two clients and the new art.
