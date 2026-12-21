# Lantern Hills

Select **Lantern Hills** in the game picker. This 68-metre square arena imagines an early Edo festival as a toy diorama. The two shrines stand above a central fountain. Paper lanterns hang outside the shops, and stone lanterns follow the paths uphill.

## Routes

- **North and south** — Walk through the torii to either shrine. The broad approach climbs six metres. Use the flanks to approach through cherry trees or the jump pads to reach the terraces.
- **East and west** — The Silk Hall and Tea House have staircases, roof hatches and destructible storeys. Cross from the roofs to the hills by zipline.
- **Outer lanes** — Pass under the five-tier pagodas or blast through garden walls to shorten the route.
- **Fountain Court** — The centre is a rotating objective. Conquest uses the two shrines, the two shops and both pagodas.

## Art

[Download the editable Blender model sheet](../../tools/art/LanternHills.blend.zip). The archive keeps the source out of Godot’s automatic Blender importer. The game loads the exported [glTF kit](../../assets/lantern/festival.glb). The arena places repeated meshes in batches. The fountain spray and falling petals stop when reduced motion is enabled.

Rebuild the kit with Blender 4.3 from the repository root. Set `LANTERN_BLEND` to a path outside the project if you also want an editable copy.

```sh
blender -b -t 2 --factory-startup -P tools/art/lantern.py
godot --headless --editor --import
```

## Playtest

```sh
godot -- --map=lantern --screen=views --weather=sunny --hour=17 --shots=/existing/folder
godot -- --map=lantern --screen=postcards --weather=sunny --hour=19.2 --shots=/existing/folder
godot --headless -- --map=lantern --screen=interiors
godot --headless -- --map=lantern --screen=destruct
```

The interiors check temporarily removes traversal links and tests both hilltop routes in both directions. Destruction checks include a bot crossing a breached wall and dropping through a broken floor. Online rooms need a matching game and relay protocol.

## Godot captures


![Twin hills and the pagodas](screens/lantern/postcard_lantern_0.png)
![Fountain Court](screens/lantern/postcard_lantern_1.png)
![Stairs and shrine](screens/lantern/postcard_lantern_2.png)
![East pagoda](screens/lantern/postcard_lantern_3.png)
![Lanterns along the tea house](screens/lantern/postcard_lantern_4.png)
![Fountain Court at dusk](screens/lantern/dusk_1.png)
![Shrine at dusk](screens/lantern/dusk_2.png)
![Paper lanterns at dusk](screens/lantern/dusk_4.png)
