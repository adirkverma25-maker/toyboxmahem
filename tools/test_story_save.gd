extends Node
## Use a new isolated XDG_DATA_HOME directory named story-test. Never write a player's saves.
const Story = preload("res://scripts/story/runner.gd")
const Save = preload("res://scripts/story/save.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	print("ok  " if ok else "FAIL ",label)
	if not ok:
		failures += 1

func complete(index: int) -> int:
	var run := Story.new()
	run.episode = index
	run.chapter = Story.BOOK[index]
	run.data = Save.read()
	run.scene = 1
	run.finish_scene()
	run.overlay.free()
	return run.award

func check_kits() -> void:
	var missing := {}
	for role in Cfg.CLASSES:
		for group in ["guns", "melees", "abilities", "gadgets"]:
			for item in Cfg.CLASSES[role][group]:
				missing[role + "/" + item] = true
	for chapter in Story.BOOK:
		for beat in chapter.BEATS:
			var kit: Array = beat.kit
			var role: Dictionary = Cfg.CLASSES[kit[0]]
			var slots := [role.guns + role.melees, role.abilities, role.gadgets, role.gadgets]
			for i in slots.size():
				var id: String = kit[i+1]
				if id == "" and i >= 2:
					continue
				if not slots[i].has(id):
					check(false, "Invalid loan in " + kit[0] + " slot " + str(i) + " / " + id)
				missing.erase(kit[0] + "/" + id)
	check(missing.is_empty(), "All class items on loan. Missing " + str(missing.keys()))

func _ready() -> void:
	var base := OS.get_environment("XDG_DATA_HOME")
	if not base.ends_with("/story-test") or not OS.get_user_data_dir().begins_with(base+"/") or Store.has(Save.KEY) or DisplayServer.get_name() != "headless":
		print("Use an empty isolated story-test directory in headless mode.")
		get_tree().quit(1)
		return
	check_kits()
	var fresh := Save.read()
	check(fresh.checkpoint == -1, "first play includes intro")
	var before := Progress.owned.duplicate()
	var coins := Progress.coins
	check(complete(0) == 25 and complete(0) == 0, "prologue pays once")
	var state := Save.read()
	state.checkpoint = 2
	state.collectibles = [0,1]
	state.choices = {"channel":"open"}
	Save.write(state)
	Store._loaded = false
	Store._data = {}
	Accounts.use_epic("test_one","Tester")
	check(Save.read().checkpoint == 2 and Save.read().choices.channel == "open" and Save.read().collectibles.has(1),"first sign-in carries checkpoint, choices and scraps")
	check(complete(0) == 0 and complete(1) == 75 and complete(1) == 0,"first clear survives disk reload and transfer")
	check(Progress.coins == coins+100 and Progress.owned == before,"coins only")
	for i in range(2,7):
		check(complete(i) == Story.BOOK[i].COINS and complete(i) == 0, "first clear only for episode "+str(i))
	check(Progress.coins == coins+500 and Progress.owned == before, "campaign total and temporary kits")
	complete(0)
	check(Save.read().chapter == 6, "replay preserves campaign position")
	Accounts.use_epic("test_two","Another")
	check(Save.read().cleared.is_empty(),"separate Epic profiles")
	Accounts.play_as_guest()
	check(Save.read().cleared == [0] and Save.read().checkpoint == 2,"guest unchanged")
	print("[story-save] failures=",failures)
	get_tree().quit(failures)
