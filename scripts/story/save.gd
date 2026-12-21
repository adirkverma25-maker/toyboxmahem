extends RefCounted
## A separate namespace leaves previous campaigns and multiplayer purchases intact.
const KEY := "toybox-mayhem.fallen-city.v1"

static func key(id: String) -> String:
	return KEY if id == "" else KEY + ":" + id

static func fresh() -> Dictionary:
	return {"chapter":0,"checkpoint":0,"cleared":[],"guns":[],"active":"knife","jobs":[],"credits":0,"operations":{},"seconds":0.0,"to_scroll":0.0,"rank":0,"skill":0,"flags":{}}

static func read() -> Dictionary:
	var stored = Store.get_json(key(Accounts.current().id))
	var result := fresh()
	if stored is Dictionary:
		result.merge(stored.duplicate(true),true)
		for field in ["cleared","jobs"]:
			result[field] = result[field].map(func(v): return int(v))
	return result

static func write(data: Dictionary) -> void:
	if not Engine.has_meta("dev_noinput"):
		Store.set_json(key(Accounts.current().id),data)

static func transfer(id: String) -> void:
	if not Store.has(key(id)):
		Store.set_json(key(id),read())
