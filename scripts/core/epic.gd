extends Node
## Epic Online Services, the game's side (autoload "Epic"). Nothing in here touches an EOS type: the real calls
## live in epic_backend.gd, which is only loaded when the EOSG native library is present (Windows builds that
## ship addons/epic-online-services-godot) AND eos_credentials.cfg is filled in. Everywhere else (the GitHub
## build, Mac, automated test runs) Epic stays "off" and the game plays exactly as before.
##
## Sign-in, in order:
##  1. started by the Epic Games Launcher (-AUTH_TYPE=exchangecode -AUTH_PASSWORD=<code>): signs in silently;
##  2. --eos-dev=<host:port>:<credential name> (Epic's Dev Auth Tool, for testing before the store build exists);
##  3. a refresh token left by an earlier "Sign in with Epic Games" (persistent auth, silent);
##  4. otherwise the player can press "Sign in with Epic Games" (opens Epic's account portal).
## Once signed in the player's coins, unlocks, stats and achievements live under an "epic:<account id>" profile
## (Accounts.use_epic), achievements are mirrored to Epic and match totals are sent as Epic stats.

## login state or display name changed
signal changed
## sign-in finished one way or the other (menus wait for this at startup when the launcher started us)
signal settled
## Easy Anti-Cheat (see Net): bytes to deliver to a peer; a peer must be removed (or, for a guest, the host
## failed); a peer's auth status changed (2 = verified); this game's own integrity check failed.
signal ac_message(handle: String, data: PackedByteArray)
signal ac_action(handle: String, reason: String)
signal ac_auth(handle: String, status: int)
signal ac_violation(message: String)

const CREDS_PATH := "res://eos_credentials.cfg"
const CREDS_KEYS := ["product_name", "product_id", "sandbox_id", "deployment_id", "client_id", "client_secret", "encryption_key"]
## Epic stat names sent at the end of each match (define them in the Developer Portal: Game Services > Stats,
## aggregation SUM except bestStreak = MAX). Unknown stats are only logged by EOS, never fatal.
const STATS := ["pops", "headshots", "wins", "matches", "revives", "best_streak"]

## off: no EOS in this build / no keys; starting: platform coming up; signing_in; online; ready: EOS up but
## nobody signed in (the button works); failed: EOS could not start (error says why)
var state := "off"
var error := ""
var display_name := ""
var account_id := ""
var product_user_id := ""
var _be: Node = null
var _creds: Dictionary = {}


func _ready() -> void:
	if _automated():
		return
	_creds = read_credentials()
	if _creds.is_empty():
		return
	if not Engine.has_singleton("IEOS"):
		print("[epic] keys found but the EOS library isn't in this build; Epic features are off")
		return
	_be = (load("res://scripts/core/epic_backend.gd") as GDScript).new()
	_be.name = "Backend"
	add_child(_be)
	_start()


static func _automated() -> bool:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--autotest") or a.begins_with("--screen") or a.begins_with("--online"):
			return true
	return DisplayServer.get_name() == "headless" and not "--eos" in OS.get_cmdline_user_args()


## {product_name, product_id, ...} from eos_credentials.cfg, or {} when the file is missing or not filled in.
static func read_credentials() -> Dictionary:
	if not FileAccess.file_exists(CREDS_PATH):
		return {}
	var cf := ConfigFile.new()
	if cf.load(CREDS_PATH) != OK:
		return {}
	var out := {}
	for k in CREDS_KEYS:
		out[k] = str(cf.get_value("eos", k, "")).strip_edges()
	for k in ["product_id", "sandbox_id", "deployment_id", "client_id", "client_secret"]:
		if out[k] == "":
			return {}
	if out.product_name == "":
		out.product_name = "Toybox Mayhem"
	# EOS wants a 64-character hex key; a missing one only matters for Player Data Storage
	if (out.encryption_key as String).length() != 64:
		out.encryption_key = "0".repeat(64)
	return out


## Command-line value of -NAME=value / --NAME=value (the launcher's own arguments come before any "--").
static func arg(name: String) -> String:
	for a in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		var t := (a as String).trim_prefix("--").trim_prefix("-")
		var eq := t.find("=")
		if eq > 0 and t.substr(0, eq).to_lower() == name.to_lower():
			return t.substr(eq + 1)
	return ""


static func launched_by_epic() -> bool:
	return arg("AUTH_TYPE").to_lower() == "exchangecode" and arg("AUTH_PASSWORD") != ""


func available() -> bool:
	return state != "off" and state != "failed"


func signed_in() -> bool:
	return state == "online"


## Still starting up or signing in (menus show "Signing in with Epic Games" meanwhile).
func busy() -> bool:
	return state == "starting" or state == "signing_in"


func _set_state(s: String, err := "") -> void:
	state = s
	error = err
	changed.emit()


func _start() -> void:
	_set_state("starting")
	var err: String = await _be.init_platform(_creds, OS.has_feature("epic"))
	if err == "restart":
		# not started by the launcher: the launcher starts us again (signed in), so this copy quits
		print("[epic] relaunching through the Epic Games Launcher")
		get_tree().quit()
		return
	if err != "":
		print("[epic] EOS could not start: ", err)
		_set_state("failed", err)
		settled.emit()
		return
	var how := ""
	var token := ""
	if launched_by_epic():
		how = "exchange"
		token = arg("AUTH_PASSWORD")
	elif arg("eos-dev") != "":
		how = "dev"
		token = arg("eos-dev")
	else:
		how = "persistent"
	await _sign_in(how, token)
	settled.emit()


## Button on the login screen / main menu.
func sign_in_with_portal() -> void:
	if not available() or busy() or signed_in():
		return
	await _sign_in("portal", "")
	settled.emit()


func _sign_in(how: String, token: String) -> void:
	_set_state("signing_in")
	var r: Dictionary = await _be.login(how, token)
	if not r.get("ok", false):
		if how != "persistent":
			print("[epic] sign-in (%s) failed: %s" % [how, r.get("error", "?")])
		_set_state("ready", "" if how == "persistent" else str(r.get("error", "")))
		return
	account_id = r.account_id
	product_user_id = r.product_user_id
	display_name = _clean_name(str(r.get("display_name", "")))
	print("[epic] signed in as %s" % display_name)
	Accounts.use_epic(account_id, display_name)
	_set_state("online")
	# achievements earned before (offline, or before this build had Epic) go up now; Epic ignores repeats
	unlock(Achievements.unlocked_ids())


func sign_out() -> void:
	if not signed_in():
		return
	await _be.logout()
	account_id = ""
	product_user_id = ""
	display_name = ""
	_set_state("ready")
	Accounts.logout()


## Epic display names can be up to 32 characters of anything; the game's name tags want something shorter.
static func _clean_name(n: String) -> String:
	n = n.strip_edges()
	var out := ""
	for ch in n:
		if ch.unicode_at(0) >= 32:
			out += ch
	if out.length() > 16:
		out = out.substr(0, 16)
	return out if out != "" else "Epic player"


func unlock(ids: Array) -> void:
	if signed_in() and ids.size():
		_be.unlock_achievements(ids)


## End of a match: add this match's numbers to the player's Epic stats.
func record_match(r: Dictionary) -> void:
	if not signed_in():
		return
	var out := {}
	for k in STATS:
		if r.has(k) and int(r[k]) > 0:
			out[k] = int(r[k])
	if out.size():
		_be.ingest_stats(out)


#region Easy Anti-Cheat
## Online matches run Easy Anti-Cheat in peer-to-peer mode when this copy was started through the anti-cheat
## bootstrapper (start_protected_game.exe, how the Epic Games Store starts the game) and is signed in to Epic.
## Net does the handshake over the relay; these just forward to the backend.
## Tests: --acfake (pretend to be protected; peers verify each other through Net) / --acfake=cheat (this copy
## sends a bad message so the other side's anti-cheat asks for it to be removed).

var _ac_fake := ""
var _ac_fake_puid := ""
var _ac_fake_peers := {}


func _ac_fake_mode() -> String:
	if _ac_fake == "":
		for a in OS.get_cmdline_user_args():
			if a == "--acfake":
				_ac_fake = "ok"
			elif a.begins_with("--acfake="):
				_ac_fake = a.trim_prefix("--acfake=")
		if _ac_fake == "":
			_ac_fake = "-"
		_ac_fake_puid = "fakepuid%06d" % (randi() % 1000000)
	return "" if _ac_fake == "-" else _ac_fake


## Protected: started through the bootstrapper and signed in (or --acfake).
func ac_available() -> bool:
	if _ac_fake_mode() != "":
		return true
	return signed_in() and _be != null and _be.ac_available()


func ac_puid() -> String:
	return _ac_fake_puid if _ac_fake_mode() != "" else product_user_id


func ac_begin() -> bool:
	if _ac_fake_mode() != "":
		_ac_fake_peers.clear()
		return true
	return ac_available() and _be.ac_begin()


func ac_end() -> void:
	if _ac_fake_mode() != "":
		_ac_fake_peers.clear()
	elif _be:
		_be.ac_end()


func ac_register(handle: String, puid: String) -> bool:
	if _ac_fake_mode() != "":
		_ac_fake_peers[handle] = puid
		var hi := ("cheat" if _ac_fake == "cheat" else "hi:" + puid).to_utf8_buffer()
		(func(): if _ac_fake_peers.has(handle): ac_message.emit(handle, hi)).call_deferred()
		return true
	return _be != null and _be.ac_register(handle, puid)


func ac_unregister(handle: String) -> void:
	if _ac_fake_mode() != "":
		_ac_fake_peers.erase(handle)
	elif _be:
		_be.ac_unregister(handle)


func ac_receive(handle: String, data: PackedByteArray) -> void:
	if _ac_fake_mode() == "":
		if _be:
			_be.ac_receive(handle, data)
		return
	if not _ac_fake_peers.has(handle):
		return
	# the fake peer "proves" it is the player it said it was: the message names our own id
	if data.get_string_from_utf8() == "hi:" + _ac_fake_puid:
		ac_auth.emit(handle, 2)
	else:
		ac_action.emit(handle, "ClientViolation")

#endregion
