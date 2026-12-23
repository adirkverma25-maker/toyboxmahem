extends Node
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		print("FAIL ", message)
		failures += 1

class Silent:
	var music = null
	func fanfare(_won): pass

func press(menu: Menus, caption: String) -> void:
	for b in menu.root.find_children("*","Button",true,false):
		if b.text.begins_with(caption) and not b.disabled:
			b.pressed.emit()
			return
	check(false,"Missing shop button " + caption)

func test_buttons() -> void:
	var menu := Menus.new({},Silent.new(),null)
	add_child(menu)
	UI.click_sound = Callable()
	UI.hover_sound = Callable()
	menu.skins("main","atm")
	var before := Progress.coins
	press(menu,"BUY SKIN")
	press(menu,"CANCEL")
	check(Progress.coins == before and not Progress.owns("skin:atm"),"cancel purchase")
	press(menu,"BUY SKIN")
	press(menu,"CONFIRM PURCHASE")
	check(Progress.coins == before - 500 and Finishes.selected("atm") == "","purchase only")
	check(not Progress.unlock("skin:atm") and Progress.coins == before - 500, "no duplicate payment")
	press(menu,"EQUIP SKIN")
	check(Finishes.selected("atm") == "atm","equip from shop")
	press(menu,"RESTORE ORIGINAL")
	check(Finishes.selected("atm") == "","remove from shop")
	menu.skins("main","xeno")
	check(menu.preview.knife.kind == "xeno", "knife preview")
	menu.free()

func test_viewmodel() -> void:
	var vm := Viewmodel.new()
	add_child(vm)
	for gun in Cfg.WEAPON_ORDER:
		vm.set_weapon(gun,true)
		var ws := WeaponState.new(gun)
		var context := {"ws":ws,"ads":0.0,"sprint":0.0,"speed":0.0,"grounded":true,"crouch":0.0,"mouseDX":0,"mouseDY":0,"now":1.0,"reducedMotion":false,"infinite":false,"sliding":false,"charge":0.0,"cloaked":false}
		check(vm.current.has_meta("finish"), "viewmodel " + gun)
		vm.inspect()
		vm.update(0.1,context)
		vm.cancel_inspect()
		ws.last_shot = 1.0
		vm.update(0.016,context)
		context.cloaked = true
		vm.update(0.016,context)
		context.cloaked = false
		vm.update(0.016,context)
		if not ws.is_energy() and not ws.endless():
			ws.mag = 1
			ws.reloading = true
			vm.update(0.016,context)
	Finishes.equip("atm","")
	vm.set_weapon("atm",true)
	check(not vm.current.has_meta("finish"),"stock after switching")
	Finishes.equip("atm","atm")
	vm.set_weapon("atm",true)
	check(vm.current.has_meta("finish"), "re-equip cached model")
	vm.set_weapon("")
	for m in vm.models.values():
		m.free()
	for detached in [vm.hand_l,vm.hand_r,vm.flash]:
		detached.free()
	vm.free()

func _ready() -> void:
	var base := OS.get_environment("XDG_DATA_HOME")
	if not base.ends_with("/skin-test") or not OS.get_user_data_dir().begins_with(base + "/") or Store.has(Progress.KEY) or DisplayServer.get_name() != "headless":
		print("Use an isolated empty XDG_DATA_HOME ending in /skin-test")
		get_tree().quit(1)
		return
	check(not Progress.unlock("skin:atm") and not Finishes.equip("atm","atm"), "locked")
	Progress.grant(100000)
	check(not Progress.unlock("skin:unknown") and not Progress.unlock("skin:brickbreaker"), "validate id and ownership")
	var match_data := {"kills":3,"objective":200,"headshots":0,"revives":0,"bestStreak":3,"won":false,"place":4,"difficulty":"normal"}
	var earned := Progress.award(match_data)
	match_data.kills=2
	var below := Progress.award(match_data)
	check(earned.total-below.total==Progress.REWARDS.perPop+15,"all-rounder threshold")
	test_buttons()
	for gun in Cfg.WEAPON_ORDER:
		check(Finishes.LIST.has(gun),gun)
	for id in Finishes.LIST:
		var gun := Finishes.weapon(id)
		var key: String = "skin:" + id
		if id == "atm":
			Finishes.equip("atm","atm")
			continue
		if not Progress.owns(gun):
			check(Progress.unlock(gun),gun)
		var before := Progress.coins
		check(Progress.unlock(key) and not Progress.unlock(key),key)
		check(Progress.coins == before - Finishes.LIST[id].cost, "price")
		check(Finishes.equip(gun,id) and Finishes.selected(gun) == id,"equip " + key)
		if gun == "knife":
			var knife := Knife.new(Node3D.new())
			knife.draw_out(id)
			knife.update(1.5, Vector2.ZERO, 0)
			knife.inspect()
			knife.update(0.5, Vector2.ZERO, 0)
			check(knife.kind == id and knife.inspect_t > 0, id)
			knife.free()
			continue
		var model := WeaponModel.build(id)
		var orig := model.muzzle.transform
		var skin := Finishes.new()
		skin.mount(model, id)
		var ws := WeaponState.new(id)
		var context := {"ws":ws, "charge":0.5, "now":0.0, "speed":3.0, "reducedMotion":false}
		check(skin.tracks.size() > 0, id)
		var pose := skin.tracks[0].transform
		skin.update(0.01,id,context,1.8,0)
		check(skin.tracks[0].transform != pose, "motion " + id)
		context.reducedMotion = true
		skin.update(0.01,id,context,1.8,0)
		check(skin.tracks[0].transform.is_equal_approx(pose) and model.muzzle.transform == orig, "rest " + id)
		model.free()
	test_viewmodel()
	check(not Finishes.equip("atm","plasti9"), "incompatible")
	Accounts.use_epic("skin_one","Tester")
	var profile: String = Accounts.current().id
	check(Finishes.selected("atm") == "atm" and Finishes.selected("knife") == "overdrive", "profile transfer")
	Settings.use_profile("other")
	Progress.use_profile("other")
	check(Finishes.selected("atm") == "" and not Progress.owns("skin:atm"), "isolation")
	Settings.use_profile(profile)
	Progress.use_profile(profile)
	check(Finishes.selected("atm") == "atm", "restore")
	check(Finishes.equip("knife","") and Finishes.selected("knife") == "" and Settings.get_v("knife") == "butterfly", "restore Flutterby")
	check(Finishes.equip("atm","") and Finishes.selected("atm") == "" and Progress.owns("skin:atm"), "remove")
	await get_tree().process_frame
	print("[skins] ", Finishes.LIST.size(), " finishes, failures=", failures)
	get_tree().quit(1 if failures else 0)
