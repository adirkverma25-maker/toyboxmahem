extends SceneTree
## Music checks: per-screen folders (with fallback), match -> final, resume, and a track rolling into the next.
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
	for s in Music.SLOTS:
		print("  %-8s %d track(s)" % [s, Music.tracks_in(s).size()])
	var m := Music.new()
	root.add_child(m)
	_ok(not Music.tracks_in("menu").is_empty() and not Music.tracks_in("match").is_empty(), "menu and match folders have music")
	m.start()
	await _wait(0.3)
	_ok(m._set == m.resolve("menu") and m._track != "", "lobby plays the menu folder: " + m._track.get_file())
	var lobby_track := m._track
	for scr in ["play", "collection", "settings", "career"]:
		m.set_screen(scr)
		await _wait(0.2)
		var want := m.resolve(Music.SCREENS[scr])
		_ok(m._set == want, "%s plays the %s folder (%s)" % [scr, want, m._track.get_file()])
	m.set_screen("main")
	await _wait(0.2)
	_ok(m._track == lobby_track, "back in the lobby the menu track carries on")
	m.new_song()
	m.set_intensity(1)
	await _wait(0.3)
	_ok(m._set == "match", "match folder at intensity 1: " + m._track.get_file())
	m.set_screen("pause")
	m.set_screen("settings")
	_ok(m._set == "match", "in-match menus keep the match music")
	var first := m._track
	m.set_intensity(2)
	_ok(m._track == first, "intensity 2 keeps the track")
	var p: AudioStreamPlayer = m._players[m._active]
	p.seek(p.stream.get_length() - 2.5)
	await _wait(1.5)
	_ok(m._set == "match" and (m._track != first or Music.tracks_in("match").size() == 1), "rolled into the next match track: " + m._track.get_file())
	m.set_intensity(3)
	await _wait(0.3)
	_ok(m._set == m.resolve("final"), "final folder at intensity 3: " + m._track.get_file())
	m.set_intensity(1)  # match over: phase leaves "playing"
	_ok(m._set == m.resolve("final"), "the final track plays out the match")
	m.set_screen("")
	m.set_intensity(0)
	_ok(m._set == m.resolve("final"), "match end waits for the results screen")
	m.set_screen("results")
	await _wait(2.5)
	_ok(m._set == m.resolve("results"), "results screen plays the %s folder" % m.resolve("results"))
	var live := 0
	for q in m._players:
		live += 1 if q.playing else 0
	_ok(live == 1, "one player left after the crossfade (%d)" % live)
	for s in Music.SLOTS:
		for t in Music.tracks_in(s):
			_ok(m._stream(t) != null and m._stream(t).get_length() > 20, "loads " + t.trim_prefix(Music.DIR))
	print("[music test] %d failures" % fails)
	quit(1 if fails else 0)
