extends SceneTree
## Render sounds to .wav files to inspect them (waveforms / spectrograms) without playing the game:
##   Godot --headless --path . --script res://tools/render_sounds.gd -- --out=<dir> [--far]
## Writes gun_<blaster>.wav for every blaster (and gun_<blaster>_far.wav with --far), and reload foley for a few.


func _initialize() -> void:
	var out := "user://sounds"
	var far := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a == "--far":
			far = true
	DirAccess.make_dir_recursive_absolute(out)
	for w in Cfg.WEAPON_ORDER:
		var wav := Synth.to_wav(Synth.render(AudioEngine._r_gunshot(w, false)))
		wav.save_to_wav(out.path_join("gun_%s.wav" % w))
		if far and AudioEngine.GUN_SOUNDS.has(w):
			Synth.to_wav(Synth.render(AudioEngine._r_gunshot(w, true))).save_to_wav(out.path_join("gun_%s_far.wav" % w))
	for w in ["plasti9", "brickbreaker", "bubbleBlaster", "thunderspring"]:
		for part in ["out", "drop", "in", "charge", "shell", "pump", "open", "close"]:
			Synth.to_wav(Synth.render(AudioEngine._r_reload(w, part))).save_to_wav(out.path_join("reload_%s_%s.wav" % [w, part]))
	print("[sounds] wrote %d blasters to %s" % [Cfg.WEAPON_ORDER.size(), out])
	quit()
