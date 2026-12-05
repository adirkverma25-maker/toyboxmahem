<p align="center"><img src="assets/icon/toybox_icon.png" width="128" alt="Toybox Mayhem icon"></p>

# Toybox Mayhem

A first-person arena shooter where living toys battle across a kid's bedroom, a tabletop Toy City, Restored Reels (a film studio's model of ancient Rome) and Brookhollow (a model valley with a cottage town, a brook, an old stone bridge and rocky tors on the hills). Play against bots, or online with up to 8 friends.

**[⬇ Download for Windows (ToyboxMayhem-Setup.exe)](https://github.com/adirkverma25-maker/toyboxmahem/releases/latest/download/ToyboxMayhem-Setup.exe)**

**[⬇ Download for Mac (ToyboxMayhem-mac.zip)](https://github.com/adirkverma25-maker/toyboxmahem/releases/latest/download/ToyboxMayhem-mac.zip)**

## Install

You need Windows 10 or 11 (64-bit) and about 250 MB of space.

1. Download **ToyboxMayhem-Setup.exe** from the link above, or from the [Releases page](https://github.com/adirkverma25-maker/toyboxmahem/releases/latest).
2. Open the downloaded file.
3. Windows may show a blue box saying **"Windows protected your PC"**. This appears because the game isn't from a big publisher with a paid code-signing certificate. Click **More info**, then **Run anyway**.
   - If your browser warns that the file "isn't commonly downloaded", choose **Keep** (in Edge: click **…** → **Keep** → **Keep anyway**).
4. Follow the setup wizard. Click **Next** and **Install**. It installs just for you, so it doesn't ask for an admin password.
5. Start the game from the desktop shortcut or the Start menu (**Toybox Mayhem**).

**Updating:** download the latest Setup.exe and run it. It installs over the old version and keeps your progress.

**Uninstalling:** go to Windows **Settings → Apps → Installed apps**, find **Toybox Mayhem**, then **Uninstall**. Your progress is kept in `%APPDATA%\Godot\app_userdata\Toybox Mayhem`. Delete that folder too if you want a completely fresh start.

### Mac

Works on Intel and Apple Silicon Macs (macOS 11 or newer).

1. Download **ToyboxMayhem-mac.zip** from the link above and double-click it to unzip.
2. Drag **Toybox Mayhem** into your **Applications** folder.
3. Double-click **Toybox Mayhem**. The first time, macOS blocks it, because the game isn't signed with a paid Apple certificate:
   - **macOS 15 (Sequoia) or newer:** click **Done**, then open **System Settings → Privacy & Security**, scroll down to *"Toybox Mayhem" was blocked* and click **Open Anyway**, then **Open Anyway** again and enter your password.
   - **Older macOS:** **right-click** (or Control-click) the app, choose **Open**, then **Open** again.
   - If macOS says the app is **"damaged"** or nothing above works, open **Terminal** and run `xattr -cr "/Applications/Toybox Mayhem.app"`, then double-click it again.
4. After the first time it opens with a normal double-click.

Your progress is kept in `~/Library/Application Support/Godot/app_userdata/Toybox Mayhem`.

## Play with friends online

1. Everyone installs the game (see above).
2. One person clicks **Multiplayer → Host a room**. The game shows a 5-letter room code.
3. Everyone else clicks **Multiplayer**, types the code, and presses **Join**.
4. The host picks the mode, the map and how many bots fill the empty spots, then presses **Start match**.

Up to 8 players per room. Everyone needs the same version of the game.

## Modes

Walls, cover and glass can be shot and blown apart: blast your own way into a building. Every window breaks with one shot, and a frag grenade or explosive mine blows a hole in the wall it hits. The floors inside buildings break too: a frag or mine on the floor (or three swings of the pickaxe) opens a hole, and anyone standing on it drops to the storey below.

## Classes

Pick a class in **Loadout**:

- **Light:** 110 health and fast. Blasters: Rapid Rascal, Bubble Blaster, Thunderspring, Plunger Longbow, Plasti-9, Tumbleweed (a burst pistol: three shells of three bullets, loaded by hand), or the Toy Sword instead. Ability: Wind-Up Dash or Spring Hook. Gadget: Frag Grenade, Flashbang, Glitch Jug, Portal or Launch Pad.
- **Medium:** 160 health. Blasters: Brickbreaker, Popcorn Popper, Jack-in-the-Blaster, Pebble Pinger (a quick slingshot), Starlight Zapper, Ranger (a five-shot revolver that spins round your finger after every shot: one headshot pops a Light, two pop anyone), or the Toy Spear instead. Ability: Mesh Shield (a hex-wire dome round you that keeps out shots from outside), Cloak, or Gravity Vortex (hold it to open a black hole where you aim that sucks in every enemy nearby and glitches them while they are caught, then let go to collapse it in a 90-damage burst). Gadget: Explosive Mine, Pyro Grenade, Turret or Health Infuser.
- **Heavy:** 200 health, big and slow. Blasters: Foam Fury, Walloper, Crayon Cannon, Sizzler (a burning shotgun), Harpooner (a harpoon gun with no spread, even from the hip: 70 a hit, 140 to the head, and every hit reels the enemy 3.5 m toward you and glitches them for half a second), or the Toy Pickaxe instead. Ability (pick one): Winch Claw (a chain that hooks an enemy up to 20 m away, drags them right in front of you and stuns them for a second), Iron Hide (for 5 seconds every bullet, blast or swing that hits you bounces back and does its full damage to whoever sent it; you can't attack meanwhile) or Wrecking Rush (charge through walls, bowling over anyone in the way). Gadget: Pyro Mine, Glitch Mine, Sticky Bomb, Barricade or Remote Charge.

You carry one weapon, one ability and one gadget. Your weapon and gadget sit in two slots (bottom right): switch with **1** / **2**, the **mouse wheel** or **F** (gadget). With the gadget out, hold fire to aim and let go to throw.

**Toy Pickaxe** (the Heavy's melee weapon): 60 a hit, breaks a wall in two hits.

**Gadgets:**

- **Frag Grenade / Explosive Mine:** big blast that blows a hole in the wall it hits.
- **Pyro Grenade / Pyro Mine:** leaves the ground burning.
- **Flashbang:** whites out the screen of every enemy who sees it.
- **Sticky Bomb:** sticks to a wall or floor and blows 2 seconds later, tearing through walls.
- **Remote Charge** (Heavy): throw it and it sticks where it lands; press the gadget key again, from anywhere on the map, to blow it. One out at a time.
- **Glitch Mine:** a mine that glitches enemies who walk near it (half speed, no abilities or gadgets).
- **Barricade** (Heavy): a big hex-wire wall that soaks 500 damage from enemies for 20 seconds; your team shoots through it.
- **Glitch Jug:** takes 25 health from every enemy it catches, halves their speed, stops their abilities and gadgets for a few seconds, and shakes their screen hard.
- **Portal:** first use marks the spot you aim at; use it again to open a portal. It works both ways: walk into either end and you come out of the other.
- **Launch Pad:** a springy pad that throws anyone who steps on it about 9 m up.
- **Turret:** fires bullets at enemies it can see.
- **Health Infuser:** heals you and teammates close by.

- **Free-for-All:** everyone for themselves. First to 30 pops wins.
- **Team Deathmatch:** 4 v 4, first team to 50.
- **Toy Box Takeover:** hold the moving toy box to wind up your team's key.
- **Conquest:** three teams fight over six sectors.
- **Training Range:** practise on any map against toys that don't shoot back, and try any blaster.

## Controls

| Action | Keyboard / mouse | Controller |
| --- | --- | --- |
| Move | W A S D | Left stick |
| Look | Mouse | Right stick |
| Jump | Space | A |
| Crouch / slide | Ctrl or C | B |
| Sprint | Shift | Left stick click |
| Fire / aim | Left click / Right click | RT / LT |
| Reload | R | X |
| Revive teammate, grab a zipline | E | X |
| Ability | Q | RB |
| Switch slot: weapon / gadget | 1 2, mouse wheel | Y |
| Gadget slot (with it out: hold fire to aim, let go to throw) | F | LB |
| Scoreboard | Tab | View |
| Pause | Esc | Menu |

Every key can be changed in **Settings → Controls**.

## Graphics

**Settings → Graphics quality** has four presets. The world uses real photo-scanned materials (wood, fabric, plaster) while the toys stay plastic.

- **Low:** for older laptops. No shadows or effects, flat textures.
- **Medium** (default): soft shadows, glow, surface detail.
- **High:** adds ambient occlusion and sharper shadows.
- **Ultra:** adds bounce lighting and global illumination. Meant for gaming PCs.

---

## For developers

The game is made in **Godot 4.7** (GDScript, Jolt physics). Everything (maps, toys, sounds, music) is built in code, so there are no imported art or audio files.

- **Run it:** open `project.godot` in Godot 4.7 and press Play.
- **Build the installer:** install the Godot 4.7 Windows export templates and Inno Setup (`winget install JRSoftware.InnoSetup`), then run `sh tools/build_installer.sh`. It creates `build/ToyboxMayhem.exe` and `build/ToyboxMayhem-Setup.exe`. The version comes from `config/version` in `project.godot`.
- **Online server:** a small relay running on Cloudflare Workers routes messages between players (the host's game runs the match). See [server/README.md](server/README.md) for how to run it locally and how to deploy it.
- **Code layout:** `scripts/game.gd` runs a match; maps live in `scripts/world/`, online play in `scripts/net/`, and the menus in `scripts/ui/`.
