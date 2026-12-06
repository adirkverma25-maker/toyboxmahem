class_name Music
extends Node
## Music: recorded tracks (CC0, see assets/music/CREDITS.md) on the "Music" bus, crossfaded by two players.
## Same calls as the old procedural engine: set_intensity(0 menu / 1 match / 2 late / 3 final moments),
## start(), stop(), new_song() (next match track). A track that ends rolls into the next one of the same set.

const DIR := "res://assets/music/"
const MENU := ["menu_city_sunshine", "menu_fresh_focus"]
const MATCH := ["match_hit_n_smash", "match_behind_enemy_lines", "match_high_energy", "match_ascend",
		"match_video_game_blockbuster", "match_release_the_hybrids"]
const FINAL := ["final_epic_boss_battle"]
## Player volume (dB) per set; the files are loudness-matched (menu -16, match -14, final -13 LUFS).
const LEVEL := {"menu": -5.0, "match": -7.0, "final": -6.0}
const LATE_BOOST := 1.5  # dB on top of a match track at intensity 2
const FADE := 1.8  # seconds

var intensity := 0
var _playing := false
var _set := ""  # menu / match / final: what's playing now
var _track := ""
var _order := {}  # set -> shuffled names
var _pos := {}  # set -> index in _order
var _players: Array[AudioStreamPlayer] = []
var _active := 0
var _gain := [0.0, 0.0]  # linear fade per player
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
	for s in ["menu", "match", "final"]:
		var names: Array = (_list(s) as Array).duplicate()
		names.shuffle()
		_order[s] = names
		_pos[s] = 0


static func _list(s: String) -> Array:
	return MENU if s == "menu" else (FINAL if s == "final" else MATCH)


func set_intensity(level: int) -> void:
	var was := intensity
	intensity = level
	if not _playing:
		return
	if level == 0:
		_go("menu")
	elif level == 3:
		_go("final")
	elif _set != "final" or was == 0:  # once the final track is on it plays out the match
		_go("match")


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
	_pos["match"] = (int(_pos["match"]) + 1) % (_order["match"] as Array).size()
	if _set == "match":
		_set = ""


## Crossfade to the current track of set `s` (no-op if it's already playing).
func _go(s: String) -> void:
	if s == _set:
		return
	_set = s
	var names: Array = _order[s]
	_play(names[int(_pos[s]) % names.size()])


func _play(track: String) -> void:
	var st := _stream(track)
	if st == null:
		return
	_track = track
	_goal[_active] = 0.0
	_active = 1 - _active
	var p := _players[_active]
	p.stream = st
	_gain[_active] = 0.0
	_goal[_active] = 1.0
	p.volume_db = -80.0
	p.play()
	if Engine.has_meta("dev_noinput"):
		print("[music] %s (%s, %.0f s)" % [track, _set, st.get_length()])


func _stream(track: String) -> AudioStream:
	if not _cache.has(track):
		var st = load(DIR + track + ".ogg")
		if st is AudioStreamOggVorbis:
			(st as AudioStreamOggVorbis).loop = false
		_cache[track] = st
	return _cache[track]


func _process(dt: float) -> void:
	Prof.begin("music")
	var step := dt / FADE
	var level: float = LEVEL.get(_set, -6.0) + (LATE_BOOST if intensity == 2 and _set == "match" else 0.0)
	for i in 2:
		var p := _players[i]
		_gain[i] = move_toward(_gain[i], _goal[i], step)
		if _gain[i] <= 0.0:
			if p.playing:
				p.stop()
			continue
		p.volume_db = level + linear_to_db(_gain[i])
	# roll into the next track of the set before this one runs out
	var a := _players[_active]
	if _playing and _set != "" and a.stream and (not a.playing or a.get_playback_position() > a.stream.get_length() - FADE):
		var names: Array = _order[_set]
		_pos[_set] = (int(_pos[_set]) + 1) % names.size()
		_play(names[int(_pos[_set])])
	Prof.end("music")
