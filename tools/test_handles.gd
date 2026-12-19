extends Node

func _ready() -> void:
	var people := [{"id": "1", "name": "sleepyotter"}, {"id": "2", "name": "Pixel42"}]
	for mode in Modes.MODE_ORDER:
		for i in 100:
			var seats := Roster.build_seats(mode, people, 15)
			var used := {}
			for seat in seats:
				var key := str(seat.name).to_lower()
				if used.has(key) or key.is_empty() or key.length() > 14:
					push_error("Invalid or duplicate handle " + key)
					get_tree().quit(1)
					return
				used[key] = true
	print("[handles] passed ", Modes.MODE_ORDER.size() * 100, " rosters")
	get_tree().quit()
