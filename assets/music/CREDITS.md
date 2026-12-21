# Music

## Where each song plays

Each folder is a place in the game. Every song in a folder plays there (shuffled; when one ends the next starts, with a crossfade).

| Folder | Plays on |
| --- | --- |
| `menu/` | the main menu (lobby), sign-in and account screens |
| `select/` | the game picker (Play) and the online / friends lobby |
| `loadout/` | Loadout |
| `settings/` | Settings, Controls and Credits |
| `career/` | Career and achievements |
| `results/` | the results screen after a match |
| `match/` | during a match (a different song each match) |
| `final/` | the last moments of a match (last 30 seconds, or someone about to win); it keeps playing until the match ends |
| `calm/` | Fallen City between fights: talk scenes, camps, walking and puzzles (fights use `match/`) |

An empty folder borrows: `select`, `loadout`, `settings`, `career`, `results` and `calm` use `menu`; `final` uses `match`. Menus opened from the pause menu keep the match music. Going back to a screen carries its song on from where it was.

## Adding songs

1. Drop `.mp3` (or `.wav` / `.ogg` / `.flac` / `.m4a`) files into the folders.
2. Run `sh tools/music.sh`: every new file becomes a loudness-matched `.ogg` (-14 LUFS, so no song is louder than the rest) and the original is deleted.
3. Check: `Godot --headless --path . --script res://tools/test_music.gd`.

Only use music you're allowed to put in a game you hand out (your own, CC0 / public domain, or a licence that allows it).

## Current songs

All CC0 (public domain): no attribution required, credited anyway.

| File | Track | Source |
| --- | --- | --- |
| menu/city_sunshine.ogg | City Sunshine | FreePD.com |
| menu/fresh_focus.ogg | Fresh Focus | FreePD.com |
| match/hit_n_smash.ogg | Hit n Smash | FreePD.com |
| match/behind_enemy_lines.ogg | Behind Enemy Lines | FreePD.com |
| match/video_game_blockbuster.ogg | Video Game Blockbuster | FreePD.com |
| match/release_the_hybrids.ogg | Release the Hybrids | FreePD.com |
| match/high_energy.ogg | High Energy Adventure Theme (full theme) | srg774, OpenGameArt.org |
| match/ascend.ogg | Ascend (Free Rhythm Game Music Pack 1) | tricksntraps, OpenGameArt.org |
| final/epic_boss_battle.ogg | Epic Boss Battle | FreePD.com |
| calm/magic_in_the_garden.ogg | Magic in the Garden | FreePD.com |
| calm/travelers_notebook.ogg | Travelers Notebook | FreePD.com |
| calm/slice_of_life.ogg | Slice of Life | FreePD.com |
| calm/infinite_peace.ogg | Infinite Peace | FreePD.com |
| calm/wisdom_in_the_sun.ogg | Wisdom in the Sun | FreePD.com |

FreePD's tracks are mostly by Kevin MacLeod, who released them to the public domain there. FreePD.com has closed; a mirror of its library is at https://a.ocv.me/pub/stuff/music/freepd/.
