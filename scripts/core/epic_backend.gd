extends Node
## The real Epic Online Services calls behind Epic (scripts/core/epic.gd), written against the EOSG 3 API
## (addons/epic-online-services-godot/eos.gd, which we use without the plugin's autoloads). Only loaded
## when the EOSG native library is present, so the rest of the game never references an EOS type.

var _up := false
var _eaid := ""
var _puid := ""


func _process(_dt: float) -> void:
	if _up:
		IEOS.tick()


## Start the SDK and create the platform. Returns "" when ready, "restart" when the Epic Games Launcher is
## taking over (the Epic Store build started without it), or an error.
func init_platform(c: Dictionary, epic_build: bool) -> String:
	var io := EOS.Platform.InitializeOptions.new()
	io.product_name = c.product_name
	io.product_version = str(ProjectSettings.get_setting("application/config/version", "1.0"))
	var r: EOS.Result = EOS.Platform.PlatformInterface.initialize(io)
	if not (EOS.is_success(r) or r == EOS.Result.AlreadyConfigured):
		return "initialize: " + EOS.result_str(r)
	IEOS.logging_interface_callback.connect(_on_log)
	EOS.Logging.set_log_level(EOS.Logging.LogCategory.AllCategories, EOS.Logging.LogLevel.Warning)
	var co := EOS.Platform.CreateOptions.new()
	co.product_id = c.product_id
	co.sandbox_id = c.sandbox_id
	co.deployment_id = c.deployment_id
	co.client_id = c.client_id
	co.client_secret = c.client_secret
	co.encryption_key = c.encryption_key
	co.cache_directory = ProjectSettings.globalize_path("user://eos-cache")
	DirAccess.make_dir_recursive_absolute(co.cache_directory)
	# D3D11/12 overlays hook in on their own; the flag covers the OpenGL fallback renderer
	co.flags = EOS.Platform.PlatformFlags.WindowsEnableOverlayOpengl
	co.tick_budget_in_milliseconds = 2
	if not EOS.Platform.PlatformInterface.create(co):
		return "create failed: check the ids in eos_credentials.cfg"
	_up = true
	IEOS.connect_interface_auth_expiration.connect(_on_connect_expiring)
	IEOS.anticheat_client_interface_message_to_peer_callback.connect(_ac_to_peer)
	IEOS.anticheat_client_interface_peer_action_required_callback.connect(_ac_action)
	IEOS.anticheat_client_interface_peer_auth_status_changed_callback.connect(_ac_auth)
	IEOS.anticheat_client_interface_client_integrity_violated_callback.connect(_ac_violated)
	# The store build must run signed in: started straight from its folder, hand over to the launcher.
	if epic_build and Epic.arg("eos-dev") == "" and not "--no-epic-restart" in OS.get_cmdline_user_args():
		var lr: EOS.Result = EOS.Platform.PlatformInterface.check_for_launcher_and_restart()
		if lr == EOS.Result.Success:
			return "restart"
	return ""


## how: exchange (launcher code) | dev (token = "host:port:credential") | persistent (silent) | portal (browser).
## Returns {ok, account_id, product_user_id, display_name} or {ok: false, error}.
func login(how: String, token: String) -> Dictionary:
	var cr := EOS.Auth.Credentials.new()
	match how:
		"exchange":
			cr.type = EOS.Auth.LoginCredentialType.ExchangeCode
			cr.token = token
		"dev":
			var cut := token.rfind(":")
			if cut <= 0:
				return {"ok": false, "error": "--eos-dev wants host:port:credential_name"}
			cr.type = EOS.Auth.LoginCredentialType.Developer
			cr.id = token.substr(0, cut)
			cr.token = token.substr(cut + 1)
		"persistent":
			cr.type = EOS.Auth.LoginCredentialType.PersistentAuth
		_:
			cr.type = EOS.Auth.LoginCredentialType.AccountPortal
	var lo := EOS.Auth.LoginOptions.new()
	lo.credentials = cr
	lo.scope_flags = EOS.Auth.ScopeFlags.BasicProfile | EOS.Auth.ScopeFlags.FriendsList | EOS.Auth.ScopeFlags.Presence
	lo.login_flags = EOS.Auth.LoginFlags.NoUserInterface if how == "persistent" else EOS.Auth.LoginFlags.None
	var ret: Dictionary = await EOS.Auth.AuthInterface.login(lo).completed
	if not EOS.is_success(ret):
		var rc: EOS.Result = ret.result_code
		if how == "persistent" and rc != EOS.Result.NoConnection and rc != EOS.Result.TimedOut and rc != EOS.Result.NotFound:
			# a stale refresh token: forget it so the next start doesn't try again
			var dp := EOS.Auth.DeletePersistentAuthOptions.new()
			await EOS.Auth.AuthInterface.delete_persistent_auth(dp).completed
		return {"ok": false, "error": EOS.result_str(rc)}
	_eaid = str(ret.local_user_id)
	EOS.local_eaid = _eaid
	var puid := await _connect()
	if puid == "":
		return {"ok": false, "error": "game services login failed"}
	return {"ok": true, "account_id": _eaid, "product_user_id": puid, "display_name": await _display_name()}


## Epic account -> EOS game services user (Product User ID), creating it the first time.
func _connect() -> String:
	var tok: Dictionary = EOS.Auth.AuthInterface.copy_user_auth_token(EOS.Auth.CopyUserAuthTokenOptions.new(), _eaid)
	if not EOS.is_success(tok):
		print("[epic] no auth token: ", EOS.result_str(tok))
		return ""
	var lo := EOS.Connect.LoginOptions.new()
	lo.credentials = EOS.Connect.Credentials.new()
	lo.credentials.type = EOS.ExternalCredentialType.Epic
	lo.credentials.token = tok.token.access_token
	var ret: Dictionary = await EOS.Connect.ConnectInterface.login(lo).completed
	if ret.result_code == EOS.Result.InvalidUser and ret.get("continuance_token"):
		var cu := EOS.Connect.CreateUserOptions.new()
		cu.continuance_token = ret.continuance_token
		ret = await EOS.Connect.ConnectInterface.create_user(cu).completed
	if not EOS.is_success(ret):
		print("[epic] game services login: ", EOS.result_str(ret))
		return ""
	_puid = str(ret.local_user_id)
	EOS.local_puid = _puid
	return _puid


func _display_name() -> String:
	var q := EOS.UserInfo.QueryUserInfoOptions.new()
	q.local_user_id = _eaid
	q.target_user_id = _eaid
	var ret: Dictionary = await EOS.UserInfo.UserInfoInterface.query_user_info(q).completed
	if not EOS.is_success(ret):
		return ""
	var c := EOS.UserInfo.CopyUserInfoOptions.new()
	c.local_user_id = _eaid
	c.target_user_id = _eaid
	var info: Dictionary = EOS.UserInfo.UserInfoInterface.copy_user_info(c)
	if not EOS.is_success(info):
		return ""
	var ui = info.get("user_info", {})
	return str(ui.get("display_name", "")) if ui is Dictionary else ""


func _on_connect_expiring(_data: Dictionary) -> void:
	if _eaid != "":
		_connect()


## Sign out and forget the saved sign-in, so the next start doesn't sign in silently.
func logout() -> void:
	if _eaid == "":
		return
	var tok: Dictionary = EOS.Auth.AuthInterface.copy_user_auth_token(EOS.Auth.CopyUserAuthTokenOptions.new(), _eaid)
	var dp := EOS.Auth.DeletePersistentAuthOptions.new()
	if EOS.is_success(tok) and tok.token.refresh_token:
		dp.refresh_token = tok.token.refresh_token
	await EOS.Auth.AuthInterface.delete_persistent_auth(dp).completed
	var lo := EOS.Auth.LogoutOptions.new()
	lo.local_user_id = _eaid
	await EOS.Auth.AuthInterface.logout(lo).completed
	_eaid = ""
	_puid = ""
	EOS.local_eaid = ""
	EOS.local_puid = ""


func unlock_achievements(ids: Array) -> void:
	if _puid == "":
		return
	var o := EOS.AchievementsApi.UnlockAchievementsOptions.new()
	o.user_id = _puid
	o.achievement_ids = ids
	var ret: Dictionary = await EOS.AchievementsApi.AchievementsInterface.unlock_achievements(o).completed
	if not EOS.is_success(ret):
		print("[epic] unlocking %s: %s" % [str(ids), EOS.result_str(ret)])


func ingest_stats(stats: Dictionary) -> void:
	if _puid == "":
		return
	var o := EOS.Stats.IngestStatOptions.new()
	o.local_user_id = _puid
	o.target_user_id = _puid
	o.stats = []
	for k in stats:
		o.stats.append({"stat_name": k, "ingest_amount": int(stats[k])})
	var ret: Dictionary = await EOS.Stats.StatsInterface.ingest_stat(o).completed
	if not EOS.is_success(ret):
		print("[epic] stats: ", EOS.result_str(ret))


#region Easy Anti-Cheat (peer-to-peer; Net carries the messages over the relay)

var _ac_session := false


## True only when the game was started through the anti-cheat bootstrapper (start_protected_game.exe).
func ac_available() -> bool:
	return _up and EOS.AntiCheatClient.AntiCheatClientInterface.is_available()


func ac_begin() -> bool:
	if _puid == "" or not ac_available():
		return false
	if _ac_session:
		ac_end()
	var o := EOS.AntiCheatClient.BeginSessionOptions.new()
	o.local_user_id = _puid
	o.mode = EOS.AntiCheatClientMode.PeerToPeer
	var r: EOS.Result = EOS.AntiCheatClient.AntiCheatClientInterface.begin_session(o)
	if not EOS.is_success(r):
		print("[epic] anti-cheat session: ", EOS.result_str(r))
		return false
	_ac_session = true
	return true


func ac_end() -> void:
	if _ac_session:
		_ac_session = false
		EOS.AntiCheatClient.AntiCheatClientInterface.end_session()


func ac_register(handle: String, puid: String) -> bool:
	if not _ac_session:
		return false
	var o := EOS.AntiCheatClient.RegisterPeerOptions.new()
	o.peer_handle = handle
	o.client_type = EOS.AntiCheatCommonClientType.ProtectedClient
	o.client_platform = EOS.AntiCheatCommonClientPlatform.Windows
	o.authentication_timeout = 60
	o.peer_product_user_id = puid
	var r: EOS.Result = EOS.AntiCheatClient.AntiCheatClientInterface.register_peer(o)
	if not EOS.is_success(r):
		print("[epic] anti-cheat register %s: %s" % [handle, EOS.result_str(r)])
		return false
	return true


func ac_unregister(handle: String) -> void:
	if not _ac_session:
		return
	var o := EOS.AntiCheatClient.UnregisterPeerOptions.new()
	o.peer_handle = handle
	EOS.AntiCheatClient.AntiCheatClientInterface.unregister_peer(o)


func ac_receive(handle: String, data: PackedByteArray) -> void:
	if not _ac_session:
		return
	var o := EOS.AntiCheatClient.ReceiveMessageFromPeerOptions.new()
	o.peer_handle = handle
	o.data = data
	EOS.AntiCheatClient.AntiCheatClientInterface.receive_message_from_peer(o)


func _ac_to_peer(d: Dictionary) -> void:
	var data = d.get("message_data", PackedByteArray())
	Epic.ac_message.emit(str(d.get("client_handle", "")), data if data is PackedByteArray else PackedByteArray())


func _ac_action(d: Dictionary) -> void:
	var reason: int = int(d.get("action_reason", 0))
	var names := EOS.AntiCheatCommonClientActionReason.keys()
	var why: String = names[reason] if reason >= 0 and reason < names.size() else str(reason)
	var details := str(d.get("action_reason_details_string", d.get("action_details", "")))
	Epic.ac_action.emit(str(d.get("client_handle", "")), why + (": " + details if details != "" else ""))


func _ac_auth(d: Dictionary) -> void:
	Epic.ac_auth.emit(str(d.get("client_handle", "")), int(d.get("auth_status", 0)))


func _ac_violated(d: Dictionary) -> void:
	var msg := str(d.get("violation_message", ""))
	if msg == "":
		var t := int(d.get("violation_type", 0))
		var names := EOS.AntiCheatClient.ViolationType.keys()
		msg = names[t] if t >= 0 and t < names.size() else "integrity check failed"
	Epic.ac_violation.emit(msg)

#endregion


func _on_log(msg: Dictionary) -> void:
	print("[eos] %s: %s" % [msg.get("category", ""), msg.get("message", "")])


func _exit_tree() -> void:
	if _up:
		ac_end()
		_up = false
		EOS.Platform.PlatformInterface.release()
		EOS.Platform.PlatformInterface.shutdown()
