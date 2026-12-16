extends Node
## The public queue owns one lookup, then one room connection. Private rooms bypass it.
var game
var public_match := false
var searching := false
var requested := ""
var mode := ""
var pool := false
var began := 0
var publish_at := 0
var start_at := 0
var request: HTTPRequest
var generation := 0
var bonus := 0


func cancel() -> void:
	generation += 1
	searching = false
	public_match = false
	if is_instance_valid(request):
		request.cancel_request()
		request.queue_free()
	request = null


func find(difficulty: String, selection: String) -> void:
	cancel()
	game.leave_online()
	game.difficulty = difficulty
	requested = selection
	mode = Modes.MODE_ORDER.pick_random() if selection == "quick" else selection
	pool = Epic.ac_available()
	searching = true
	public_match = true
	began = Time.get_ticks_msec()
	publish_at = 0
	start_at = 0
	game.menus.finding(selection, bonus)
	bonus = 0
	var base := Net.socket_url(Net.default_server(), "X").get_slice("/ws?", 0)
	var url := base.replace("wss://", "https://").replace("ws://", "http://") + "/match"
	# Stagger simultaneous searches so the first host can advertise before the rest look up.
	var token := generation
	await get_tree().create_timer(randf_range(0.05, 1.1)).timeout
	if token != generation or not searching:
		return
	request = HTTPRequest.new()
	add_child(request)
	request.timeout = 4
	request.body_size_limit = 4096
	request.request_completed.connect(_found.bind(generation))
	var body := {"op": "find", "map": game.map.id, "mode": selection, "protected": pool, "protocol": Net.PROTOCOL_VERSION}
	if request.request(url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(body)) != OK:
		_local.call_deferred(generation)


func _found(result: int, status: int, _headers, body: PackedByteArray, token: int) -> void:
	if token != generation or not searching:
		return
	request.queue_free()
	request = null
	var ticket = JSON.parse_string(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS and status == 200 else null
	if not ticket is Dictionary or ticket.get("role") not in ["host", "guest"]:
		_local(token)
		return
	var role := str(ticket.role)
	var code := Net.new_code()
	if role == "guest":
		mode = str(ticket.get("mode", ""))
		code = Net.clean_code(str(ticket.get("room", "")))
		if code == "" or not Modes.MODE_ORDER.has(mode) or requested not in ["quick", mode]:
			mode = Modes.MODE_ORDER.pick_random() if requested == "quick" else requested
			_local(token)
			return
		game.guest = GuestSession.new(game)
	else:
		game.host = HostSession.new(game, mode, Roster.toy_cap(mode) - 1)
	game._watch_net()
	Net.connect_room(Net.default_server(), game._net_name(), code, role, pool)


func _local(token: int) -> void:
	if token != generation or not searching:
		return
	var elapsed := Time.get_ticks_msec() - began
	if elapsed < 2500:
		await get_tree().create_timer((2500 - elapsed) / 1000.0).timeout
		if token != generation or not searching:
			return
	print("[queue] offline after ", Time.get_ticks_msec() - began, " ms")
	cancel()
	game.leave_online()
	game.start_match(game.difficulty, mode)


func lost() -> void:
	if searching:
		_local.call_deferred(generation)
	elif game.state in ["playing", "paused"]:
		# A partial participation award, capped at the normal completion bonus.
		bonus = mini(Progress.REWARDS.played, ceili(game.match_seconds / 30.0))
		if bonus > 0 and not Engine.has_meta("dev_noinput"):
			Progress.grant(bonus)
		print("[queue] host lost, banked ", bonus)
		game.leave_online()
		game._back_to_menu()
		find(game.difficulty, requested)
	else:
		cancel()
		game.leave_online()


func entered() -> void:
	if searching:
		print("[queue] ", Net.role, " started in ", Time.get_ticks_msec() - began, " ms")
	searching = false
	publish_at = 0


func _process(_delta: float) -> void:
	if not public_match:
		return
	var now := Time.get_ticks_msec()
	if searching and now - began >= 24000:
		_local(generation)
		return
	if Net.status != "online":
		return
	if pool != Net.ac_on:
		if searching:
			_local(generation)
		return
	if not game.host:
		return
	if searching:
		if start_at == 0:
			start_at = now + 6000
		if now >= start_at and (game.host.loading_count() == 0 or now - began >= 18000):
			game.host.lobby.bots = Roster.max_bots(mode, game.host.players().size())
			game.host.start()
	if now >= publish_at:
		publish_at = now + 5000
		var free: int = Roster.max_bots(mode, game.host.players().size()) if searching else game.bots.size()
		if game.state == "results" or (not searching and game.match_.phase == "ended"):
			free = 0
		Net.publish_room(mode, game.map.id, free)
