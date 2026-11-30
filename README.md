<p align="center"><img src="assets/icon/toybox_icon.png" width="128" alt="Toybox Mayhem icon"></p>

# Toybox Mayhem

A first-person arena shooter where living toys battle across a kid's bedroom, the backyard sandbox and a tabletop Toy City. Play against bots, or online with up to 8 friends.

**[⬇ Download for Windows (ToyboxMayhem-Setup.exe)](https://github.com/adirkverma25-maker/toyboxmahem/releases/latest/download/ToyboxMayhem-Setup.exe)**

**[⬇ Download for Mac (ToyboxMayhem-mac.zip)](https://github.com/adirkverma25-maker/toyboxmahem/releases/latest/download/ToyboxMayhem-mac.zip)**

## Install

You need Windows 10 or 11 (64-bit) and about 150 MB of space.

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
3. The first time, **right-click** (or Control-click) the app and choose **Open**, then **Open** again. The game isn't signed with a paid Apple certificate, so a normal double-click is blocked.
   - If macOS says the app is "damaged", open **Terminal** and run `xattr -cr "/Applications/Toybox Mayhem.app"`, then try again.

Your progress is kept in `~/Library/Application Support/Godot/app_userdata/Toybox Mayhem`.

## Play with friends online

1. Everyone installs the game (see above).
2. One person clicks **Multiplayer → Host a room**. The game shows a 5-letter room code.
3. Everyone else clicks **Multiplayer**, types the code, and presses **Join**.
4. The host picks the mode, the map and how many bots fill the empty spots, then presses **Start match**.

Up to 8 players per room. Everyone needs the same version of the game.

## Modes

Walls, cover and glass can be shot and blown apart: blast your own way into a building. Every window breaks with one shot, and a frag grenade or explosive mine blows a hole in the wall it hits.

## Classes

Pick a class in **Loadout**:

- **Light:** 100 health and faster. Blasters: Foam Fury, Rapid Rascal, Bubble Blaster, Thunderspring, Plunger Longbow, Starlight Zapper, Plasti-9, Tumbleweed (a burst pistol: three shells of three bullets, loaded by hand), or the Toy Sword instead. Ability: Wind-Up Dash or Spring Hook. Gadget: Frag Grenade, Pyro Grenade, Flashbang, Glitch Jug, Portal or Launch Pad.
- **Medium:** 150 health but slower. Blasters: Brickbreaker, Popcorn Popper, Crayon Cannon, Jack-in-the-Blaster, Walloper, Sizzler (a burning shotgun), Pebble Pinger (a quick slingshot), or the Toy Spear or Toy Pickaxe instead. Ability: Mesh Shield or Cloak. Gadget: Explosive Mine, Pyro Mine, Turret or Health Infuser.

You carry one weapon, one ability and one gadget. Your weapon, gadget, wood and brick sit in four slots (bottom right): switch with **1-4**, the **mouse wheel** or **F** (gadget). With the gadget out, hold fire to aim and let go to throw.

**Materials:** break walls, furniture and fences with a frag grenade, an explosive mine or the Toy Pickaxe (a Medium melee weapon that breaks a wall in two hits) to collect wood (soft things) and brick (hard walls). Spend them building.

**Building:** with wood (slot 3) or brick (slot 4) out, pick a piece with **Z** wall, **X** floor, **C** stairs or **V** roof (each key also gets your wood out), and click to build where you're looking. Hold the click to keep building as you move and turn. Each piece costs 10. Pieces snap to a grid, start weak and fill up as they build: wood is quick (150 health in a second), brick is slower but tougher (300 health). Anything can shoot or blow them down (bots don't build yet, but their shots still break your walls).

**Gadgets:**

- **Frag Grenade / Explosive Mine:** big blast that blows a hole in the wall it hits.
- **Pyro Grenade / Pyro Mine:** leaves the ground burning.
- **Flashbang:** whites out the screen of every enemy who sees it.
- **Glitch Jug:** takes 25 health from every enemy it catches, stops their abilities and gadgets for a few seconds, and shakes their screen hard.
- **Portal:** first use marks the spot you aim at; use it again to open a portal that takes anyone who walks in to the mark.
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
| Crouch / slide | Ctrl | B |
| Sprint | Shift | Left stick click |
| Fire / aim | Left click / Right click | RT / LT |
| Reload | R | X |
| Revive teammate, grab a zipline | E | X |
| Ability | Q | RB |
| Switch slot: weapon / gadget / wood / brick | 1 2 3 4, mouse wheel | Y |
| Gadget slot (with it out: hold fire to aim, let go to throw) | F | LB |
| Build: wall / floor / stairs / roof | Z / X / C / V | D-pad ↑ / ↓ / → |
| Scoreboard | Tab | View |
| Pause | Esc | Menu |

Every key can be changed in **Settings → Controls**.

---

## For developers

The game is made in **Godot 4.7** (GDScript, Jolt physics). Everything (maps, toys, sounds, music) is built in code, so there are no imported art or audio files.

- **Run it:** open `project.godot` in Godot 4.7 and press Play.
- **Build the installer:** install the Godot 4.7 Windows export templates and Inno Setup (`winget install JRSoftware.InnoSetup`), then run `sh tools/build_installer.sh`. It creates `build/ToyboxMayhem.exe` and `build/ToyboxMayhem-Setup.exe`. The version comes from `config/version` in `project.godot`.
- **Online server:** a small relay running on Cloudflare Workers routes messages between players (the host's game runs the match). See [server/README.md](server/README.md) for how to run it locally and how to deploy it.
- **Code layout:** `scripts/game.gd` runs a match; maps live in `scripts/world/`, online play in `scripts/net/`, and the menus in `scripts/ui/`.
