extends RefCounted
## A separate namespace leaves previous campaigns and multiplayer purchases intact.
const KEY := "toybox-mayhem.fallen-city.v1"

## Old checkpoint -> new checkpoint, per save layout and chapter (1 = up to 16.16, 2 = 16.17).
const MOVED := {
	1:{1:{10:9,11:10},2:{8:7,9:8,10:9,11:10},3:{5:4,6:5,7:5,8:6},5:{2:1,3:2,4:3,5:4,6:5},6:{5:4,6:5},7:{9:8}},
	2:{2:{7:9,8:10},3:{2:4,3:5,4:6},5:{1:3,2:4,3:5},6:{2:3,3:5},7:{1:2,2:3,3:4,4:5,5:6,6:7,7:8}},
}

static func key(id: String) -> String:
	return KEY if id == "" else KEY + ":" + id

static func fresh() -> Dictionary:
	return {"chapter":0,"checkpoint":0,"cleared":[],"guns":[],"active":"knife","jobs":[],"credits":0,"operations":{},"seconds":0.0,"to_scroll":0.0,"rank":0,"skill":0,"flags":{},"layout":4,"abilities":[],"ability":"","companion":""}

static func read() -> Dictionary:
	var stored = Store.get_json(key(Accounts.current().id))
	var result := fresh()
	if stored is Dictionary:
		result.merge(stored.duplicate(true),true)
		var layout := int(stored.get("layout",1))
		if layout<3:
			# Story steps were merged and split again: move the checkpoint to the same place in the new route.
			var moved: Dictionary=MOVED[layout].get(int(result.chapter),{})
			result.checkpoint=int(moved.get(int(result.checkpoint),int(result.checkpoint)))
			if layout==2: result.operations={}  # 16.17 numbered its missions differently
			result.layout=3
		if int(result.layout)<4:
			# 16.20 rebuilt chapters 2-4 as journeys (new beats): start those chapters again from the top.
			if int(result.chapter) in [2,3,4]: result.checkpoint=0
			result.layout=4
		for field in ["cleared","jobs"]:
			result[field] = result[field].map(func(v): return int(v))
	return result

static func write(data: Dictionary) -> void:
	if not Engine.has_meta("dev_noinput"):
		Store.set_json(key(Accounts.current().id),data)

static func transfer(id: String) -> void:
	if not Store.has(key(id)):
		Store.set_json(key(id),read())
