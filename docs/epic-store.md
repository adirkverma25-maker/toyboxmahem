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

## 4. Build and upload

```sh
sh tools/build_epic.sh       # -> build/epic/ (ToyboxMayhem.exe + EOS DLLs) and build/ToyboxMayhem-Epic.zip
```

Upload `build/epic` with Epic's **BuildPatchTool**. Use the BPT credentials made for your artifact in the portal, not the game client:

```
BuildPatchTool.exe -mode=UploadBinary -OrganizationId="<org>" -ProductId="<product>" -ArtifactId="<artifact>" ^
  -ClientId="<bpt client id>" -ClientSecretEnvVar="BPT_SECRET" -BuildRoot="build/epic" -CloudDir="build/bpt-cloud" ^
  -BuildVersion="2.0.0-beta.7-win64" -AppLaunch="ToyboxMayhem.exe" -AppArgs=""
```

`BuildVersion` must be new for every upload. Then label the binary for the Dev or Live sandbox in the portal.

## 5. Store page checklist

- [ ] Store page: description, key art (portrait + landscape), logo, screenshots, trailer.
- [ ] Age rating: the free IARC questionnaire in the portal.
- [ ] Privacy policy URL (the game has online play and Epic sign-in).
- [ ] Price (or free), languages (English), system requirements (Windows 10/11 64-bit, DirectX 12 GPU).
- [ ] Achievements + stats published to Live.
- [ ] Third-party notices: Godot (MIT), Jolt Physics (MIT), EOSG (MIT, `addons/epic-online-services-godot/LICENSE.md`), Poly Haven textures (CC0), fonts (OFL). The in-game Credits list them.

## Not done yet

- Cloud saves (Player Data Storage).
- Friends list and invites.
- Mac: the EOSG Mac binaries are 108 MB, so the Mac build has no EOS for now.
