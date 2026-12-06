extends SceneTree
## Music checks: menu -> match -> final, and a track rolls into the next one near its end.
## Run: Godot --headless --path . --script res://tools/test_music.gd

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _wait(s: float) -> void:
	await create_timer(s).timeout


func _run() -> void:
	if AudioServer.get_bus_index("Music") < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Music")
	Engine.set_meta("dev_noinput", true)
	var m := Music.new()
	root.add_child(m)
	m.start()
	await _wait(0.3)
	_ok(m._set == "menu" and Music.MENU.has(m._track), "menu track at intensity 0: " + m._track)
	m.new_song()
	m.set_intensity(1)
	await _wait(0.3)
	_ok(m._set == "match" and Music.MATCH.has(m._track), "match track at intensity 1: " + m._track)
	var first: String = m._track
	m.set_intensity(2)
	_ok(m._track == first, "intensity 2 keeps the track")
	var p: AudioStreamPlayer = m._players[m._active]
	p.seek(p.stream.get_length() - 2.5)
	await _wait(1.5)
	_ok(m._set == "match" and m._track != first, "rolled into the next match track: " + m._track)
	m.set_intensity(3)
	await _wait(0.3)
	_ok(m._set == "final", "final track at intensity 3: " + m._track)
	m.set_intensity(1)  # match over: phase leaves "playing"
	_ok(m._set == "final", "final track plays out the match")
	m.set_intensity(0)
	await _wait(2.5)
	_ok(m._set == "menu", "back to menu music")
	var live := 0
	for q in m._players:
		live += 1 if q.playing else 0
	_ok(live == 1, "one player left after the crossfade (%d)" % live)
	for t in Music.MENU + Music.MATCH + Music.FINAL:
		_ok(m._stream(t) != null and m._stream(t).get_length() > 60, "loads " + t)
	print("[music test] %d failures" % fails)
	quit(1 if fails else 0)
