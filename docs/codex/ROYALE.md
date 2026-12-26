# Crossroads • Battle Royale

Choose **Play → Mode → Battle Royale → Play Battle Royale** to enter a solo match against 19 bots. Each toy starts as a Medium with a Plasti-9. All equipment is temporary. Eliminated toys stay out until the next round.

## Getting around

| West | Center | East |
|---|---|---|
| Carpet Woods | Brookhollow | Lantern Hills |
| Restored Reels | Toy City | Bedroom Brawl |
| Railyard | Backlot | Sandpit |

These are compact districts on one shared terrain. Follow the railway south from the forest to the train yard, cut through the ruins into Toy City, or follow the river to one of five bridges. Jump pads and zip lines link the central rooftops with the bedroom.

The white arrow marks your position and facing. Gold dots show nearby crates. The purple ring shows the moving storm edge. Head for the gold circle before it closes. Each of the six stages gives 13 seconds of warning and 23 seconds of movement. The final circle closes completely.

## Equipment

Press **E** near a crate to reveal its contents. Press it again to take the item, or leave it for another toy. Each crate rolls once. Bots can claim revealed items, too.

| Chance | Drop | Default controls |
|---|---|---|
| 48% | Weapon | **1** or **2**. When full, select the weapon to replace before taking a new one. A duplicate refreshes that gun. |
| 20% | Ability | **Q** uses the current ability. |
| 22% | Gadget | **3** or **F** equips it. Aim and release fire to use it. |
| 10% | Supplies | Immediately restores up to 70 HP and refills reserve ammo. |

The wheel or controller Y cycles occupied slots. On a controller use X at crates, LB for the gadget and RB for the ability. After elimination, use fire or jump to watch the next survivor and aim to go back.

## Reproducing the checks

Use a disposable Godot profile for match tests. They use the regular results and rewards code.

```sh
godot --headless --fixed-fps 25 -- --screen=royaletest --weather=sunny --full-round
godot -- --map=island --screen=postcards --weather=sunny --hour=16 --shots=/absolute/path/to/existing/folder
```

The first round checks spawns, loot, swaps, spectating and an accelerated final storm. The optional full round selects Play again, checks that the state reset and lets bots play to completion with no time skip. The local mode bypasses the online queue and leaves the regular map rotation and match sizes alone.
