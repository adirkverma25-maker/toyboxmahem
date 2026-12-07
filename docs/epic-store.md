# Epic Games Store and Epic Online Services

How the Epic version of Toybox Mayhem is put together, and the steps that happen in the Epic Developer Portal.

## What's in the game

- **EOSG 3.0.0** (MIT, by 3ddelano) in `addons/epic-online-services-godot/`: Windows binaries only. We use its `eos.gd` API directly. The plugin's autoloads are not used: `eos.gd` is patched so the signed-in ids live in `EOS.local_puid` / `EOS.local_eaid` instead of the `EOSGRuntime` / `HAuth` autoloads, and its inner classes `Achievements` and `UI` are renamed `AchievementsApi` and `UiApi` (the game already has an `Achievements` autoload and a `UI` class).
- **`Epic` autoload** (`scripts/core/epic.gd`):
  - Reads `eos_credentials.cfg` and starts EOS only when the native library loaded (`Engine.has_singleton("IEOS")`).
  - All EOS calls are in `scripts/core/epic_backend.gd`, which is loaded only then.
  - Off in automated runs (`--autotest`, `--screen`, `--online`, headless).
- **Sign-in order:**
  1. The Epic Games Launcher's exchange code (`-AUTH_TYPE=exchangecode -AUTH_PASSWORD=...`).
  2. `--eos-dev=host:port:credential` (Dev Auth Tool).
  3. A saved sign-in (persistent auth).
  4. Otherwise the **Sign in with Epic Games** button on the login screen.
- **Epic profile:** a signed-in player plays on the profile `epic:<account id>`, which keeps coins, unlocks, stats, settings and achievements. The first sign-in carries on from the guest or local account in use, but never from another Epic player.
- **The store build** (`custom_features="epic"`) calls `EOS_Platform_CheckForLauncherAndRestart`. If it was started straight from its folder, the launcher starts it again, signed in. `--no-epic-restart` skips that while testing.
- **Achievements** (`Achievements` autoload, `scripts/core/achievements.gd`) work offline for everyone and are saved per account. When signed in, every unlock goes to Epic, and on sign-in everything already earned is sent too (Epic ignores repeats).
- **Stats** are sent at the end of each match (`Epic.STATS`).
- **Easy Anti-Cheat** protects online matches (section 4).
- **The GitHub installer and the Mac zip** exclude the addon and the keys, so they behave exactly as before.

## 1. Keys: `eos_credentials.cfg`

Copy `eos_credentials.cfg.example` to `eos_credentials.cfg`, next to `project.godot`. Git ignores this file, so never commit it: the repo is public. Fill it in from the Developer Portal, under your product:

| Key | Where |
| --- | --- |
| `product_id` | Product Settings > General: Product ID |
| `sandbox_id`, `deployment_id` | Product Settings > Sandboxes / Deployments. Use the **Live** pair for the store build. The **Dev** pair is for testing. |
| `client_id`, `client_secret` | Product Settings > Clients: a client with the **GameClient** policy |
| `encryption_key` | any 64 hex characters (only Player Data Storage uses it). Generate one with `python -c "import secrets;print(secrets.token_hex(32))"` |

Under **Epic Account Services**:
- Link that client to your application.
- Turn on the permissions **Basic Profile**, **Online Presence** and **Friends**.

Until brand review is approved, only members of your organization can sign in.

## 2. Test before the store build exists

- **Dev Auth Tool** (in the EOS SDK's `Tools` folder):
  1. Start it on a port (e.g. 6547).
  2. Log in.
  3. Name the credential (e.g. `me`).
  4. Run the game with `-- --eos-dev=localhost:6547:me`.
- **Or** press **Sign in with Epic Games** on the login screen. It opens Epic's sign-in page.
- The console prints `[epic] signed in as <name>`. EOS warnings show as `[eos] ...`.

## 3. Achievements and stats in the portal

- **Achievements:** Game Services > Achievements. Create one per row of `docs/epic_achievements.csv`. The id must match exactly. Name, description and XP are in the file, and the XP adds up to 1,000.
- **Icons:** `Godot --path . -- --screen=achicons --shots=build/achievement_icons` draws them: 1024 × 1024 PNGs, `<id>.png` unlocked and `<id>_locked.png` locked.
- **Stats:** Game Services > Stats. Add `pops`, `headshots`, `wins`, `matches` and `revives` (aggregation **SUM**) and `best_streak` (**MAX**). Leaderboards can be built on these later.
- **Publish:** achievements and stats have to be published to the sandbox you test in (Dev first, Live for release).

## 4. Easy Anti-Cheat

**How it works in the game:**
- Online play is host + guests over the relay, so anti-cheat runs in **peer-to-peer** mode. The host checks every guest and each guest checks the host. The anti-cheat messages ride the relay (`Net`, `scripts/net/net_client.gd`, section "Easy Anti-Cheat handshake").
- A game is **protected** when it was started through the bootstrapper (`start_protected_game.exe`, which the store launches) and is signed in to Epic.
- **A protected host:**
  - removes a guest that isn't protected, or that doesn't say within 15 s;
  - removes a guest that anti-cheat flags. The host tells the guest why, and the relay drops them half a second later (`{t:"kick"}`, protocol 131).
- **A guest** whose anti-cheat flags the host leaves the match.
- **An unprotected host** (the GitHub build, Mac, or the store build started straight from its folder) plays as before. Its lobby says it isn't protected.
- The lobby shows "Protected by Easy Anti-Cheat".
- **Tests:** `--acfake` pretends a copy is protected, and `--acfake=cheat` makes it fail the other side's check. Run them with the usual two-copy online test (`CLAUDE.md`). All five combinations are checked: protected / unprotected / cheating host or guest.

**Steps in the Developer Portal:**
1. Your product > **Anti-Cheat**: accept the terms and turn it on. Use the **peer-to-peer** setup (there's no dedicated server).
2. Download the Anti-Cheat tools for the product. Unzip them into `eac/` (next to `project.godot`; git-ignored) so it holds `start_protected_game.exe`, the `EasyAntiCheat` folder, the integrity tool (`anticheat_integritytool*.exe`) and the certificate / key files.
   - **The private key must never be committed or shipped.** `eac/` is git-ignored, and the build script leaves out every `*.key` / `*private*` file.
3. Under **Artifacts**, set the launch executable to `start_protected_game.exe`, so the store starts the game through anti-cheat.

**What `sh tools/build_epic.sh` does with `eac/`:**
1. Copies `start_protected_game.exe` and `EasyAntiCheat/` into `build/epic/`.
2. Writes `EasyAntiCheat/Settings.json` (title, `executable` = `ToyboxMayhem.exe`, product / sandbox / deployment ids from `eos_credentials.cfg`; it keeps any other keys the kit's file had).
3. Runs the integrity tool over `build/epic`. **Re-run it for every build**: the hashes must match the exact files.
4. Without `eac/` it builds with no anti-cheat and says so.

**Testing a protected copy:** start `build/epic/start_protected_game.exe` (the first time it installs the anti-cheat service, with one admin prompt). Pass test sign-in arguments after it, e.g. `start_protected_game.exe -- --eos-dev=localhost:6547:me --no-epic-restart`. The console prints `[online] anti-cheat on (host)` / `(guest)` when you join a room. Started any other way, `[online] anti-cheat` never shows and the copy counts as unprotected.

Not checked yet (needs the real tools, so check on the first protected build):
- the integrity tool's exact options (`-productid=<id> -target_game_dir <dir>` is what the script runs);
- the bootstrapper passing the launcher's arguments through to the game.

## 5. Build and upload

```sh
sh tools/build_epic.sh       # -> build/epic/ (ToyboxMayhem.exe + EOS DLLs) and build/ToyboxMayhem-Epic.zip
```

Upload `build/epic` with Epic's **BuildPatchTool**. Use the BPT credentials made for your artifact in the portal, not the game client:

```
BuildPatchTool.exe -mode=UploadBinary -OrganizationId="<org>" -ProductId="<product>" -ArtifactId="<artifact>" ^
  -ClientId="<bpt client id>" -ClientSecretEnvVar="BPT_SECRET" -BuildRoot="build/epic" -CloudDir="build/bpt-cloud" ^
  -BuildVersion="2.0.0-beta.8.2-win64" -AppLaunch="start_protected_game.exe" -AppArgs=""
```

`BuildVersion` must be new for every upload. Then label the binary for the Dev or Live sandbox in the portal.

## 6. Store page checklist

- [ ] Store page: description, key art (portrait + landscape), logo, screenshots, trailer.
- [ ] Age rating: the free IARC questionnaire in the portal.
- [ ] Privacy policy URL (the game has online play and Epic sign-in).
- [ ] Price (or free), languages (English), system requirements (Windows 10/11 64-bit, DirectX 12 GPU).
- [ ] Achievements + stats published to Live.
- [ ] Anti-Cheat turned on, the tools in `eac/`, the artifact launching `start_protected_game.exe`; the store page mentions Easy Anti-Cheat (Epic asks for the EAC notice / EULA link).
- [ ] Third-party notices: Godot (MIT), Jolt Physics (MIT), EOSG (MIT, `addons/epic-online-services-godot/LICENSE.md`), Poly Haven textures (CC0), fonts (OFL). The in-game Credits list them.

## Not done yet

- Cloud saves (Player Data Storage).
- Friends list and invites.
- Mac: the EOSG Mac binaries are 108 MB, so the Mac build has no EOS for now.
