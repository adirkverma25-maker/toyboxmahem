extends RefCounted

const KEY := "toybox-mayhem.story.v1"

static func key(id: String) -> String:
	return KEY if id == "" else KEY + ":" + id

static func read() -> Dictionary:
	var data = Store.get_json(key(Accounts.current().id))
	var defaults := {"chapter": 0, "checkpoint": -1, "collectibles": [], "choices": {}, "cleared": []}
	if data is Dictionary:
		defaults.merge(data.duplicate(true), true)
		for field in ["collectibles","cleared"]:
			defaults[field] = defaults[field].map(func(v): return int(v))
	return defaults

static func write(data: Dictionary) -> void:
	if not Engine.has_meta("dev_noinput"):
		Store.set_json(key(Accounts.current().id), data)

static func transfer(id: String) -> void:
	if not Store.has(key(id)):
		Store.set_json(key(id), read())
