# Toybox Mayhem: brief for Codex

You are taking over a working game. Your job is to turn it into a destruction-heavy, team objective game show
with its own **glass** identity, then add matchmaking and a story mode.

**Originality rule.** Take the genre and the mechanics: classes, heavy destruction, team cash-grab objectives, show
presentation. Everything a player sees or hears stays ours: names, characters, guns, gadget looks, maps, UI, music,
voice lines, logos. Never copy assets, map layouts, names or screenshots from another game.

## 1. What exists today

Godot 4.7, GDScript, Jolt physics. Windows and Mac. Players are toys fighting on tabletop-sized maps.

- **Maps:** bedroom, Restored Reels (`rome`, a film-set model of ancient Rome), Toy City, Brookhollow (`valley`,
  real terrain).
- **Modes:** Free For All, Team Deathmatch, Toy Box Takeover, Conquest, Duo Showdown, Training Range.
- **Classes** (one weapon, one ability, two gadgets):

| Class | HP | Weapons | Abilities | Gadgets |
|---|---|---|---|---|
| Light | 110 | Rapid Rascal, Bubble Blaster, Thunderspring, Plunger Longbow, Plasti-9, Tumbleweed, Toy Sword | Dash, Spring Hook, Rewind | Glitch Jug, Portal, Frag, Flashbang, Launch Pad, Smoke Bomb, Motion Sensor |
| Medium | 160 | Brickbreaker, Popcorn Popper, Jack Blaster, Pebble Pinger, Starlight Zapper, Ranger, Repeater, Spear | Mesh Shield, Cloak, Gravity Vortex, Bounce Burst | Turret, Health Infuser, Explosive Mine, Pyro Grenade, Foam Canister, Air Blaster |
| Heavy | 200 | Foam Fury, Walloper, Crayon Cannon, Sizzler, Harpooner, Pickaxe | Winch Claw, Iron Hide, Wrecking Rush | Pyro Mine, Glitch Mine, Sticky Bomb, Barricade, Remote Charge, Bottle Rocket, Melter |

- **Destruction:** walls, floors, roofs and columns break in pieces. A storey that loses half its support brings
  down everything above it.
- **Also in:** jump pads, ziplines, bots with difficulty levels, squad picker, online play over a relay (host runs
  the match), achievements, accounts, an Epic build with Epic Online Services and Easy Anti-Cheat.

## 2. See it for yourself before designing anything

Read `CLAUDE.md` first. It is the map of the code, the test commands and the traps. Then:

```sh
G="C:/Users/adive/Downloads/Godot_v4.7-stable_win64.exe/Godot_v4.7-stable_win64_console.exe"
sh tools/check.sh                      # compile every script (also grep the output for SCRIPT ERROR)
"$G" --path .                          # play it
"$G" --path . -- --screen=main    --shots=shots/menu      # also play, loadout, settings, career
"$G" --path . -- --screen=views   --map=valley  --shots=shots/valley
"$G" --path . -- --screen=destruct --map=toycity --shots=shots/destruct
"$G" --path . -- --screen=guntest --shots=shots/guns
"$G" --path . -- --screen=gadgettest --map=toycity --shots=shots/gadgets
"$G" --path . -- --screen=board:tdm --shots=shots/board
"$G" --headless --path . -- --autotest=tdm --seconds=60 --map=toycity   # bots play; prints a report
```

Screenshot runs need a window. Open and look at the images. Your first deliverable is one page saying what already
works, what feels weak, and why, with screenshots.

## 3. The glass twist

The world is a glass showpiece: a game show staged inside a giant display case.

- **Destruction is the star.** Panes crack in stages, then burst into shards that catch the light and tinkle. Solid
  walls show glass-fibre edges where they break.
- **Look:** blown-glass and candy-acrylic accents, bright rims, clean reflections, coloured light through broken
  windows. Vaults, pickups and objective stations are glowing glass objects.
- **UI:** frosted-glass panels with a soft blur and thin bright edges, replacing the current solid slabs.
- **Readability wins.** Toys and enemy outlines stay opaque and high-contrast. Smoke, glass and glare never hide a
  player unintentionally.
- **Performance.** Real transparency and refraction are expensive on the target laptop. Fake it with opaque
  materials, fresnel rims and reflections; keep true screen-space refraction for a few hero objects. Low and Medium
  quality must run as fast as they do now. Measure with `--exp=transp`.

Deliver a look test (one building, one toy, one HUD panel, before and after) and get it approved before restyling
everything.

## 4. Phases

Each phase ends playable, tested and on its own branch. Do them in order.

1. **Glass look.** Materials, shatter effects and sounds, frosted UI.
2. **Cash mode** (working name "Gem Run"). Four teams of three. Open a vault, carry the gem jar to a bank station,
   defend it while it counts down; others can steal it. Carried jars can be thrown and dropped. Add the mode in
   `scripts/match/`, teach bots to play it, show it on the HUD, sync it online.
3. **Revives and team wipes.** A popped toy becomes a carryable figurine. Teammates revive it where they set it
   down. A full team wipe costs cash and a long respawn.
4. **Arena life.** Throwable canisters and barrels, timed map events (crane swing, low gravity, power cut), an
   original announcer and crowd.
5. **One Play button.** Bots get believable usernames. Single player and online merge into one queue: find
   players, fill the empty seats with bots, start within 30 seconds even when nobody else is on.
6. **Story mode.** Script and chapter outline first, for approval. Toys are contestants on the glass show and
   uncover who runs it. Uses all four maps plus new areas and routes linking them, every class, weapon, ability and
   gadget, in-engine cutscenes, and boss fights. Story progress saves per account.

**Matchmaking default:** build it on our Cloudflare relay (`server/`), so the GitHub, Mac and Epic builds can all
play together. Epic Online Services exists only in the Epic build; use it there for friends and identity, not as
the only way to find a match. Ask the owner before changing this.

## 5. Rules

- Build everything in code, as the project does now.
- Keep the class duel balance check passing (`sh tools/test_classes.sh`).
- After destruction or map changes run `sh tools/test_destruction.sh`, `sh tools/destruct_all.sh`, and
  `--screen=interiors` on `toycity` and `valley`.
- Online-visible changes need a protocol bump (`server/worker.js`, `server/test-relay.mjs`,
  `scripts/net/net_client.gd`) and the two-copy online test in `CLAUDE.md`.
- Never commit `eos_credentials.cfg` or anything in `eac/` (it holds a private key). The repo is public.
- Don't publish releases or deploy the relay. Open a pull request and let the owner decide.
- Report what you tested and what you did not. Include screenshots for anything visual.

## 6. Ask the owner

1. How far should the glass look go: accents (recommended), or whole buildings and toys made of glass?
2. Cash mode name, and team count if four teams of three feels crowded on these maps.
3. Should matchmaking mix protected (anti-cheat) and unprotected players? Today a protected host removes
   unprotected guests.
