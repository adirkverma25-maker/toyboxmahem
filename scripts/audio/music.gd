class_name Music
extends Node
## Music: recorded tracks on the "Music" bus, crossfaded by two players. Each place in the game has a folder
## under assets/music/ and plays the tracks in it (shuffled; a track that ends rolls into the next one):
##   menu      the lobby (main menu), sign-in, account
##   select    the game picker (Play), online / friends lobby
##   loadout   Loadout
##   settings  Settings, Controls, Credits
##   career    Career + achievements
##   results   the results screen after a match
##   match     during a match
##   final     the last moments of a match (last 30 s / someone about to win); stays on until the match ends
## An empty folder falls back: select / loadout / settings / career / results -> menu, final -> match.
## Drop .mp3 / .ogg / .wav in a folder, then `sh tools/music.sh` loudness-matches them (see assets/music/CREDITS.md).
## Same calls as before: set_intensity (0 = out of a match, 1-2 match, 3 final), start, stop, new_song;
## the menus call set_screen(Menus.current) every frame (only used out of a match).

const DIR := "res://assets/music/"
const SLOTS := ["menu", "select", "loadout", "settings", "career", "results", "match", "final", "calm"]
## calm = Fallen City between fights (camps, talks, walking)
const FALLBACK := {"select": "menu", "loadout": "menu", "settings": "menu", "career": "menu", "results": "menu", "final": "match", "calm": "menu"}
## Menus.current -> slot. Screens not listed (loading, in-match screens) keep what's playing.
const SCREENS := {
	"main": "menu", "account": "menu", "login": "menu", "epic": "menu",
	"play": "select", "online": "select", "connecting": "select", "lobby": "select",
	"collection": "loadout", "squad": "select", "settings": "settings", "controls": "settings", "credits": "settings",
	"career": "career", "results": "results",
}
const LEVEL := -7.0  # player volume (dB); the files are matched to -14 LUFS
const FINAL_BOOST := 1.0
const LATE_BOOST := 1.5  # dB on top of a match track at intensity 2
const FADE := 1.8  # seconds

var intensity := 0
var screen := "main"
var _playing := false
var _set := ""  # the folder playing now (after fallback)
var _track := ""
var _files := {}  # slot -> shuffled paths
var _pos := {}  # slot -> index in _files
var _resume := {}  # slot -> [path, seconds]: going back to a screen carries on where it was
var _players: Array[AudioStreamPlayer] = []
var _active := 0
var _gain := [0.0, 0.0]
var _goal := [0.0, 0.0]
var _cache := {}


func _init() -> void:
	name = "Music"
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		p.volume_db = -80.0
		add_child(p)
		_players.append(p)
	for s in SLOTS:
		var list := tracks_in(s)
		list.shuffle()
		_files[s] = list
		_pos[s] = 0


## Every track in a slot's folder (works in exported builds too: list_directory sees imported files).
static func tracks_in(slot: String) -> Array:
	var out := []
	var d := DIR + slot + "/"
	if not DirAccess.dir_exists_absolute(d):
		return out
	for f in ResourceLoader.list_directory(d):
		if f.get_extension().to_lower() in ["ogg", "mp3", "wav"]:
			out.append(d + f)
	out.sort()
	return out


## The folder that actually plays for a slot (an empty one falls back).
func resolve(slot: String) -> String:
	var s := slot
	while (_files.get(s, []) as Array).is_empty() and FALLBACK.has(s):
		s = FALLBACK[s]
	return s


func set_intensity(level: int) -> void:
	var was := intensity
	intensity = level
	story_mood = ""
	if not _playing:
		return
	if level == 0:
		if SCREENS.has(screen):  # otherwise wait for the menus to open a screen (set_screen)
			_go(SCREENS[screen])
	elif level == 3:
		_go("final")
	elif _set != resolve("final") or was == 0:  # once the final track is on it plays out the match
		_go("match")


## Fallen City picks its own music each frame: "fight" (match tracks), "calm" (the calm folder) or "quiet"
## (fade out and let the map's ambience play). Only switches when the mood changes.
var story_mood := ""
func set_story(mood: String) -> void:
	if mood == story_mood:
		return
	story_mood = mood
	if not _playing:
		return
	_go({"fight": "match", "calm": "calm"}.get(mood, "quiet"))


## Which menu screen is showing (Menus.current); picks that screen's music when out of a match.
func set_screen(s: String) -> void:
	if s == screen:
		return
	screen = s
	if _playing and intensity == 0 and SCREENS.has(s):
		_go(SCREENS[s])


func start() -> void:
	if _playing:
		return
	_playing = true
	_set = ""
	set_intensity(intensity)


func stop() -> void:
	_playing = false
	_goal = [0.0, 0.0]


## Next match track (a new match starts).
func new_song() -> void:
	var n := (_files["match"] as Array).size()
	if n:
		_pos["match"] = (int(_pos["match"]) + 1) % n
	_resume.erase("match")
	_resume.erase("final")
	if _set == "match":
		_set = ""


## Crossfade to slot `slot` (after fallback; nothing happens if that folder is already playing).
func _go(slot: String) -> void:
	var s := resolve(slot)
	if s == _set:
		return
	var p := _players[_active]
	if _set != "" and p.playing and _track != "":
		_resume[_set] = [_track, p.get_playback_position()]
	_set = s
	var names: Array = _files.get(s, [])
	if names.is_empty():
		_fade_out()
		return
	var at := 0.0
	var path: String = names[int(_pos[s]) % names.size()]
	if _resume.has(s):
		path = _resume[s][0]
		at = _resume[s][1]
		_resume.erase(s)
	_play(path, at)


func _fade_out() -> void:
	_goal[_active] = 0.0
	_track = ""


func _play(path: String, at := 0.0) -> void:
	var st := _stream(path)
	if st == null:
		return
	if at > st.get_length() - FADE * 2:
		at = 0.0
	_track = path
	_goal[_active] = 0.0
	_active = 1 - _active
	var p := _players[_active]
	p.stream = st
	_gain[_active] = 0.0
	_goal[_active] = 1.0
	p.volume_db = -80.0
	p.play(at)
	if Engine.has_meta("dev_noinput"):
		print("[music] %s (%s, %.0f s)" % [path.get_file(), _set, st.get_length()])


func _stream(path: String) -> AudioStream:
	if not _cache.has(path):
		var st = load(path)
		if st is AudioStream and "loop" in st:
			st.set("loop", false)
		_cache[path] = st
	return _cache[path]


func _process(dt: float) -> void:
	Prof.begin("music")
	var step := dt / FADE
	var level := LEVEL
	if _set == "final":
		level += FINAL_BOOST
	elif _set == "match" and intensity == 2:
		level += LATE_BOOST
	for i in 2:
		var p := _players[i]
		_gain[i] = move_toward(_gain[i], _goal[i], step)
		if _gain[i] <= 0.0:
			if p.playing:
				p.stop()
			continue
		p.volume_db = level + linear_to_db(_gain[i])
	# roll into the next track of the folder before this one runs out
	var a := _players[_active]
	if _playing and _track != "" and a.stream and (not a.playing or a.get_playback_position() > a.stream.get_length() - FADE):
		var names: Array = _files[_set]
		_pos[_set] = (int(_pos[_set]) + 1) % names.size()
		_play(names[int(_pos[_set])])
	Prof.end("music")
