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
	run.data = Save.read()
	run.finish()
	run.overlay.free()
	return run.award

func _ready() -> void:
	var base := OS.get_environment("XDG_DATA_HOME")
	if not base.ends_with("/story-test") or not OS.get_user_data_dir().begins_with(base+"/") or Store.has(Save.KEY) or DisplayServer.get_name() != "headless":
		print("Use an empty isolated story-test directory in headless mode.")
		get_tree().quit(1)
		return
	var fresh := Save.read()
	check(fresh.checkpoint == 0, "first play includes intro")
	var before := Progress.owned.duplicate()
	var coins := Progress.coins
	check(complete(0) == 25 and complete(0) == 0, "prologue pays once")
	var state := Save.read()
	state.checkpoint = 2
	state.jobs = [0,1]
	state.rank=3
	state.operations={"0":6,"1":6,"2":6,"3":4}
	state.seconds=1923.75
	state.skill=2
	state.guns = ["atm"]
	Save.write(state)
	Store._loaded = false
	Store._data = {}
	Accounts.use_epic("test_one","Tester")
	check(Save.read().checkpoint == 2 and Save.read().guns.has("atm") and Save.read().jobs.has(1),"first sign-in carries checkpoint, guns and jobs")
	var saved := Save.read()
	check(saved.operations["3"]==4 and saved.rank==3 and saved.skill==2 and saved.seconds==1923.75,"field stage and play clock survive restart and transfer")
	check(complete(0) == 0 and complete(1) == 75 and complete(1) == 0,"first clear survives disk reload and transfer")
	check(Progress.coins == coins+100 and Progress.owned == before,"coins only")
	var total := 100
	for i in range(2,Story.BOOK.size()):
		total += int(Story.BOOK[i].COINS)
		check(complete(i) == Story.BOOK[i].COINS and complete(i) == 0, "first clear only for episode "+str(i))
	check(Progress.coins == coins+total and Progress.owned == before, "campaign total and temporary kits")
	complete(0)
	check(Save.read().chapter == Story.BOOK.size()-1, "replay preserves campaign position")
	Accounts.use_epic("test_two","Another")
	check(Save.read().cleared.is_empty(),"separate Epic profiles")
	Accounts.play_as_guest()
	check(Save.read().cleared == [0] and Save.read().checkpoint == 2,"guest unchanged")
	print("[story-save] failures=",failures)
	get_tree().quit(failures)
