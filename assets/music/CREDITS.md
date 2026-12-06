# Music

Every track here is CC0 (public domain): no attribution required, credited anyway. The files were loudness-matched (EBU R128) and re-encoded to Ogg Vorbis.

| File | Track | Source |
| --- | --- | --- |
| menu_city_sunshine.ogg | City Sunshine | FreePD.com (CC0) |
| menu_fresh_focus.ogg | Fresh Focus | FreePD.com (CC0) |
| match_hit_n_smash.ogg | Hit n Smash | FreePD.com (CC0) |
| match_behind_enemy_lines.ogg | Behind Enemy Lines | FreePD.com (CC0) |
| match_video_game_blockbuster.ogg | Video Game Blockbuster | FreePD.com (CC0) |
| match_release_the_hybrids.ogg | Release the Hybrids | FreePD.com (CC0) |
| final_epic_boss_battle.ogg | Epic Boss Battle | FreePD.com (CC0) |
| match_high_energy.ogg | High Energy Adventure Theme (full theme) | srg774, OpenGameArt.org (CC0) |
| match_ascend.ogg | Ascend (Free Rhythm Game Music Pack 1) | tricksntraps, OpenGameArt.org (CC0) |

FreePD's tracks are mostly by Kevin MacLeod, who released them to the public domain there. FreePD.com has closed; a mirror of its library is at https://a.ocv.me/pub/stuff/music/freepd/.

To swap a track:
1. Convert it: `ffmpeg -i in.mp3 -af loudnorm=I=-14:TP=-1.5:LRA=11 -ar 44100 -c:a libvorbis -q:a 5 assets/music/match_<name>.ogg` (menu tracks use -16).
2. Add its name to `MENU` / `MATCH` / `FINAL` in `scripts/audio/music.gd`.
3. Run `Godot --headless --path . --import`.
