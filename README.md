<p align="center"><img src="assets/icon/toybox_icon.png" width="128" alt="Toybox Mayhem icon"></p>

# Toybox Mayhem

A first-person arena shooter where living toys battle across a kid's bedroom, a tabletop Toy City, Restored Reels (a film studio's model of ancient Rome) and Brookhollow (a model valley with a cottage town, a brook, an old stone bridge and rocky tors on the hills). Play against bots, or online with up to 8 human players total.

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

**Updating on Windows** — Open **Game updates** in the lobby or **Check for Toybox Mayhem updates** in the Windows Start menu. Choose **Download update**, then **Close game and run Setup**. Setup uses your existing installation folder. No uninstall is needed. If you have an older version without this screen, run the latest Setup over the existing installation once after the updater ships.

The startup button cycles through **Check only** (default), **Download automatically** and **Off**. Automatic downloads are verified and wait for you to install. Updates come from published GitHub releases. Unreleased changes on a branch are excluded. Epic builds use the Epic launcher.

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

For GitHub updates on Mac, use **Game updates** in the lobby, download the update and select **Close game and open zip**. Replace the application in Applications. Your progress is kept in `~/Library/Application Support/Godot/app_userdata/Toybox Mayhem`.

## Play with friends online

1. Everyone installs the game (see above).
2. One person clicks **Multiplayer → Host a room**. The game shows a 5-letter room code.
3. Everyone else clicks **Multiplayer**, types the code, and presses **Join**.
4. The host picks the mode, the map and how many bots fill the empty spots, then presses **Start match**.

Up to 8 players per room. Everyone needs the same version of the game.

## Modes

**Gem Run** pits four squads of three against each other. Pick **Play → Gem Run** to start. Online rooms fill the remaining seats with bots by default. Your host can change the bot count.

1. Hold the yellow vault ring uncontested for three seconds. Touch the gem to carry it.
2. Follow the bank marker. Use **Inspect** (default **T** or D-pad left) to pass the gem. Crouch and press Inspect to drop it. A popped carrier drops it automatically.
3. Enter the bank ring to start a 30-second countdown. Rivals can steal control by holding it uncontested for 3.5 seconds. The countdown keeps running through a steal.
4. The squad in control at zero earns $10,000 in match points. First to $20,000 wins. If the ten-minute clock expires during a deposit countdown, the bank finishes in overtime before scores are compared.

[See the Gem Run playtest and screenshots](docs/codex/GEM_RUN.md).

Walls, cover and glass can be shot and blown apart: blast your own way into a building. Every window breaks with one shot, and a frag grenade or explosive mine blows a hole in the wall it hits. The floors inside buildings break too: a frag or mine on the floor (or three swings of the pickaxe) opens a hole, and anyone standing on it drops to the storey below.

## Classes

Choose one weapon, one ability and two gadgets in **Loadout**. Switch with **1**, **2**, **3**, the mouse wheel, or **F** and **G** for the gadgets.

| Class | HP | Weapons | Abilities |
|---|---|---|---|
| Light | 110 | Plasti-9, Slipstream, Throwing Knives, Rapid Rascal, Bubble Blaster, Thunderspring, Plunger Longbow, Tumbleweed, Fireworks, Toy Sword, Toy Knife and more (12) | Wind-Up Dash, Spring Hook, Rewind |
| Medium | 160 | ATM, Pike, Starlight Zapper, Popcorn Popper, Jack-in-the-Blaster, Ranger, Repeater, Brickbreaker, Toy Spear, Riot Shield, Fox Lamp and more (12) | Mesh Shield, Cloak, Gravity Vortex, Bounce Burst |
| Heavy | 200 | Foam Fury, Slugger, Pebble Pinger, Walloper, Crayon Cannon, Sizzler, Harpooner, Gumballer, Toy Pickaxe and more (12) | Winch Claw, Iron Hide, Wrecking Rush |

Each class starts with one free gun: Plasti-9 (Light), ATM (Medium) and Foam Fury (Heavy). Everything else is bought with coins, and buying a playstyle unlocks its gun, ability and both gadgets. The **Riot Shield** (Medium melee) does 45 a bash. Hold right click to raise it: it blocks shots from the front, bounces half of each blaster hit back at whoever fired it, and you only slow down a little (85% speed).

**Toy Pickaxe** (Heavy melee): 70 a hit, breaks a wall in two hits. Hold aim for 3 seconds and let go for a 160 damage smash that brings the wall down at once.

**Toy Sword** (Light melee): hold aim and let go to lunge 6.5 m for 90.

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
- **Stink Bomb** (every class): a green gas cloud, 20 damage a second to enemies for 8 seconds.
- **Sonar Ball** (every class): four pulses that mark every enemy within 14 m through walls and give away anyone invisible.
- **Vanish Bomb** (Light): you and teammates within 5 m go invisible for 5 seconds, or until you attack.
- **Bug Zapper** (Medium): shoots enemy grenades, mines, rockets, fireworks and arrows out of the air within 8 m, up to 8 of them.
- **Pocket Zipline** (Medium): strings a zipline from you to what you aim at, 5 to 40 m away, for 40 seconds. Anyone can ride it.
- **Gravity Cube** (Heavy): turns gravity off 5 m around for 7 seconds. Everyone in it floats up.

Every class carries ten gadgets: eight of its own, plus the Stink Bomb and the Sonar Ball.

**Pike** (Medium): a repeating crossbow. 45 a bolt, 3 bolts a second, 15 in the magazine, no falloff.

**Fox Lamp** (Medium melee): hold fire to swing, 26 a swipe with a blue flame that burns for 12 more. Aim throws five foxfires that chase toys and stun them. Reload dashes; hold it to charge a beam that does up to 75.

**Gumballer** (Heavy): a six-shot grenade launcher. Gumballs bounce off walls, floors and toys and go off after 2.5 seconds: 97 to everyone within 4 m.

**Fireworks** (Light): seven rockets in a paper bag, thrown by hand. A 6 m burst, 92 damage in the middle and 65 at the edge. They need 3 m of flight to arm and go off by themselves at 24 m. Reload to grab a new bag.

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
