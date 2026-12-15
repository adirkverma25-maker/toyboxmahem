# Story mode, matchmaking and online setup

Two parts. **Part A** is the work order for the coding agent (Codex). **Part B** is the checklist only the owner can
do, because it needs their accounts.

---

# Part A: for Codex

## A0. Before you start

- Read `CLAUDE.md` (code map, test commands, traps), then `AGENTS.md`.
- Start from `main` once 2.0 Beta 12 is on it (Gem Run, weather, mid-match events, the shop, playstyles, the new
  Loadout screen, protocol 137).
- This file replaces phases 5 and 6 of `BRIEF.md`. The glass restyle in that brief is **cancelled**.
- Keep everything original: names, characters, maps, UI, music, voice lines. Take genre ideas, never assets or
  layouts from another game.
- One branch and one pull request per milestone. Don't publish releases or deploy the relay.

## A1. Bot usernames

- A generator for believable handles (word + word or word + number), from our own word lists. No real people,
  brands or slurs. Unique within a match, stable for the whole match.
- Used on the scoreboard, kill feed, name tags and results. Toy characters keep their looks; only the shown name
  changes. Training dummies keep their names.
- Keep a setting to show the old toy names.

## A2. One Play button (single player and online merged)

Player flow: **Play** -> pick a mode (or Quick Play) -> "Finding players" -> match starts within 30 seconds, even
if nobody else is online. No room codes on this path. "Play with friends" (room codes) stays.

- **Matchmaker** on our relay (`server/worker.js`): a second Durable Object class behind `/match`. Hosts
  register `{room, mode, map, region, free seats, protected, protocol}` and refresh every 5 s; entries expire
  after 15 s of silence. A searching client gets the best open room, or is told to host one.
- Add the new class to `server/wrangler.toml` under a new migration tag (`v2`, `new_sqlite_classes`).
- The host fills every empty seat with a bot.
- **Join in progress** (new): a player arriving mid-match takes a bot's seat, team and score line. Today a late
  guest waits for the next match (`guest_session.gd`, `"start"`). The joiner needs the current broken pieces,
  gadgets, match state, weather and any running event.
- **Host leaves:** today the room ends. At minimum, return everyone to the queue with their coins banked for the
  time played. Host migration is a later improvement.
- **Offline or relay unreachable:** start a local bot match after a few seconds, with no error wall.
- A protected host currently removes unprotected guests. Keep protected and unprotected players in separate
  queues; ask the owner before changing that.
- Matchmaking runs on the relay, not Epic Online Services, so the GitHub, Mac and Epic builds can meet. Use EOS
  for identity and friends in the Epic build.

Tests: extend `server/test-relay.mjs` for `/match`; a two-copy and a three-copy headless run where the late copy
replaces a bot; a run with the relay stopped.

## A3. Story mode

**Stop after the script.** Deliver the chapter outline and script for the owner's approval before building levels.

Premise to develop (improve on it if you can): when the lights go out, the toys are entered in a game show run by
a host nobody has seen. Each night the arena is rebuilt, and losers are boxed up and not seen again. The player's
toy soldier and two friends go looking for whoever runs it.

- **Structure:** prologue, five chapters, finale. 2 to 3 hours in total.
- **Places:** all four maps, each in a story state (weather, damage, time of day), plus new areas and the routes
  between them (inside the walls, the toy shop back room, the show's control booth).
- **Coverage:** every class, weapon, ability and gadget gets a moment where it is the answer. The story lends the
  gear it needs, whether or not the player owns it, and never changes their shop unlocks. Ask the owner whether
  chapter rewards should unlock items for good.
- **Missions:** vary them: assault, defend, escort, chase on ziplines, demolition (bring a building down on
  something), stealth with Cloak, and boss fights with their own patterns.
- **Events and weather:** reuse `match/arena_events.gd` and `world/weather.gd` for set pieces.
- **Telling it:** in-engine cutscenes (camera paths, posed toys, subtitles, skippable), short dialogue in play,
  collectibles that fill in the host's past. Text and subtitles first; voice is optional and must be ours.
- **Code:** `scripts/story/` with a mission runner (objectives, triggers, checkpoints, spawns) driven by data, one
  file per chapter. It sits beside `match/match.gd` and does not fork it.
- **Saves:** per account through `Store` / `Accounts` (key `toybox-mayhem.story.v1[:profile]`): chapter,
  checkpoint, collectibles, choices. An Epic profile's first sign-in carries it over, like `Progress.copy_to_profile`.
- **Progression:** chapters pay coins through `Progress`; add story achievements to `achievements.gd` and
  `docs/epic_achievements.csv`, keeping the total at or under 1,000 XP (rebalance the others).
- **Menu:** a Story card in the lobby with Continue and chapter select.
- **Later:** two-player co-op, only after single player is finished.

Tests: `--screen=story:<chapter>` that plays each chapter's objectives automatically and prints failures, and
screenshots of every cutscene.

## A4. Order

1. Bot usernames. 2. Matchmaker, join in progress, one Play button. 3. Story script (approval).
4. Story runner and chapter 1 (approval). 5. The remaining chapters. 6. Bosses, cutscenes, achievements, polish.

Report what you tested and what you did not, with screenshots for anything visual.

---

# Part B: for the owner (online setup)

Details for the Epic steps are in `docs/epic-store.md`.

## B1. Online play (already working)

The relay runs on Cloudflare. It has to be updated whenever the game's protocol number changes:

```sh
cd server
npm install            # first time only
npx wrangler login     # first time only: opens the browser
npm run deploy         # publishes and tests it
```

Check it: <https://toybox-mayhem-relay.toybox-mayhem-relay.workers.dev/health> shows the protocol number. After a
deploy, only players on the new version can play online. Claude or Codex can run the deploy if you ask.

## B2. Epic sign-in (not set up yet)

`eos_credentials.cfg` has `product_id`, `sandbox_id`, `deployment_id`, `client_id` and `client_secret` empty.

1. Sign up at <https://dev.epicgames.com/portal>, create an organization, then a product.
2. Product Settings > Clients: add a client with the **GameClient** policy.
3. Epic Account Services: create the application, link that client, turn on Basic Profile, Online Presence and
   Friends, and submit brand review.
4. Copy the five values into `eos_credentials.cfg` (Dev sandbox and deployment to test, Live to release).
   **Never commit or share this file.**
5. Test: run the game and press **Sign in with Epic Games**.

## B3. Achievements and stats

Portal > Game Services. Create each row of `docs/epic_achievements.csv` (ids must match), add the stats listed in
`docs/epic-store.md` section 3, then publish to the sandbox.

## B4. Easy Anti-Cheat

1. Portal > your product > Anti-Cheat: accept the terms, peer-to-peer setup.
2. Download the tools and unzip them into `eac/`. It contains a **private key**: never commit or send it.
3. Under Artifacts, set the launch executable to `start_protected_game.exe`.

## B5. Build, upload and store page

1. `sh tools/build_epic.sh`
2. Upload `build/epic` with Epic's BuildPatchTool (command in `docs/epic-store.md` section 5).
3. Store page checklist in section 6: art, screenshots, trailer, age rating questionnaire, privacy policy URL,
   price, system requirements. Epic charges a submission fee per product; check the current amount in the portal.

## B6. Order that works

B2 -> B3 -> B4 -> one test build -> B5. None of it is needed for the GitHub download or for playing with friends
by room code.
