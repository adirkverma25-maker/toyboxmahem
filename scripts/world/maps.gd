class_name Maps
## The maps: builder, background life, jump pads + ziplines, objective spots, sky.

const Lantern = preload("res://scripts/world/arena_lantern.gd")
const Petals = preload("res://scripts/world/lantern_ambient.gd")
const Crossroads = preload("res://scripts/world/arena_crossroads.gd")
const Whistlestop = preload("res://scripts/world/crossroads_ambient.gd")
const MAP_ORDER := ["bedroom", "rome", "toycity", "valley", "lantern", "crossroads"]


static func get_map(id: String) -> Dictionary:
	match id:
		"crossroads":
			return {
				"id": "crossroads", "name": "Crossroads",
				"blurb": "New. A railway station out on the plains: an acre of farm with berry rows and a hay barn, two railroad tracks, and a clubhouse over the platform. Mind the train.",
				"loading": "Laying the rails", "build": Crossroads.build,
				"ambient": func(arena, phys, _fx, audio): return Whistlestop.new(arena, phys, audio),
				"pads": Crossroads.PADS, "zips": Crossroads.ZIPS, "hillSites": Crossroads.sites(),
				"sectors": Crossroads.sectors(), "homes": Crossroads.HOMES.duplicate(), "highY": 4.2, "blockDrops": false,
				"sky": {"daylight": {"bg": "#efd9ae", "fog": ["#ecd0a0", 60.0, 250.0], "hemi": ["#ffe9c4", "#9a6238"], "power": 1.10, "sun": "#ffd596", "exposure": 1.0},
					"background": "#ecd3a0", "fog": ["#ecd0a0", 60.0, 250.0], "env": 0.55, "exposure": 0.95, "hemi": ["#ffe6c0", "#8f5a34", 0.9]},
				"menuCam": {"r": 34.0, "h": 20.0}, "views": Crossroads.VIEWS,
				"ffaIntro": "Seven toys start up high: the clubhouse roof, the barn and the water tower. When the bell rings, get off the track.",
			}
		"lantern":
			return {
				"id":"lantern", "name":"Lantern Hills",
				"blurb":"An Edo-era festival beneath cherry blossoms. Fight through the fountain court, cross the bamboo riverbanks or climb the twin shrines.",
				"loading":"Lighting the paper lanterns", "build":Lantern.build,
				"ambient":func(arena,_phys,_fx,audio): return Petals.new(audio,arena),
				"pads":Lantern.PADS,"zips":Lantern.ZIPS,"hillSites":Lantern.sites(),
				"sectors":Lantern.sectors(),"homes":[0,3,1],"highY":5.6,"blockDrops":false,
				"sky":{"daylight":{"fog":["#c3d3c7",28.0,108.0],"hemi":["#ffe8c2","#58776d"],"power":1.06,"sun":"#ffe2ae"},"background":"#87b5dc","fog":["#d2dcca",36.0,118.0],"env":.58,"exposure":.98,"hemi":["#ffe7cc","#887956",.9]},
				"menuCam":{"r":32.0,"h":23.0},"views":Lantern.VIEWS,
				"ffaIntro":"Take the tea house roof, cross the shrine lines or slip through the pagodas.",
			}
		"valley":
			return {
				"id": "valley", "name": "Brookhollow",
				"blurb": "New. A model valley: a cottage town on the valley floor, a brook under an old stone bridge, a water mill, a chapel tower and rocky tors up on the hills.",
				"loading": "Filling the brook",
				"build": ArenaValley.build,
				"ambient": func(_arena, _phys, _fx, audio): return ValleyAmbient.new(audio),
				"pads": ArenaValley.pads(), "zips": ArenaValley.zips(),
				"hillSites": ArenaValley.hill_sites(), "sectors": ArenaValley.sectors(), "homes": ArenaValley.HOMES.duplicate(),
				"highY": 7.0, "blockDrops": false,
				"sky": {"background": "#6fa6d6", "fog": ["#cfe0ec", 120.0, 320.0], "env": 0.55, "exposure": 0.95, "hemi": ["#fff4e0", "#6f8a55", 0.9]},
				"menuCam": {"r": 34.0, "h": 26.0},
				"ffaIntro": "Seven toys start up high: on the tors, the bell tower and the rooftops. Jump pads and ziplines get you up there.",
				"views": ArenaValley.VIEWS,
			}
		"rome":
			return {
				"id": "rome", "name": "Restored Reels",
				"blurb": "New. A film studio's tabletop model of ancient Rome: a temple over the forum, a Colosseum you can fight inside, an aqueduct, tall insulae, the baths and a basilica, linked by jump pads and ziplines.",
				"loading": "Restoring the reels",
				"build": ArenaRome.build,
				"ambient": func(_arena, _phys, _fx, audio): return RomeAmbient.new(audio),
				"pads": ArenaRome.PADS, "zips": ArenaRome.ZIPS,
				"hillSites": ArenaRome.HILL_SITES.duplicate(true), "sectors": ArenaRome.sectors(), "homes": ArenaRome.HOMES.duplicate(),
				"highY": 8.0, "blockDrops": false,
				"sky": {"background": "#3a3530", "fog": ["#4a433b", 120.0, 320.0], "env": 0.5, "exposure": 0.95, "hemi": ["#fff0d8", "#8a6f52", 0.9]},
				"menuCam": {"r": 34.0, "h": 30.0},
				"views": [[Vector3(-29, 3, 8), Vector3(-14, 2.5, -9)], [Vector3(27, 22, 30), Vector3(-6, 2, -4)], [Vector3(0, 2.4, 12), Vector3(0, 3, -20)]],
				"ffaIntro": "Seven toys start up high: on the insulae, the baths and the basilica. Jump pads and ziplines get you up there.",
			}
		"toycity":
			return {
				"id": "toycity", "name": "Toy City",
				"blurb": "Ride the lines between seven rooftops, flank through the service tunnels or fight through the construction yard.",
				"loading": "Painting the model city",
				"build": ArenaToyCity.build,
				"ambient": func(_arena, _phys, _fx, audio): return ToyCityAmbient.new(audio),
				"pads": ArenaToyCity.PADS, "zips": ArenaToyCity.ZIPS,
				"hillSites": ArenaToyCity.HILL_SITES.duplicate(true), "sectors": ArenaToyCity.sectors(), "homes": ArenaToyCity.HOMES.duplicate(),
				"highY": 8.0, "blockDrops": false,
				"sky": {"daylight":{"fog":["#efdbc9",48.0,162.0],"power":1.02,"hemi":["#fff1d9","#7686a0"]},"background": "#e9dcc6", "fog": ["#e9dcc6", 62.0, 175.0], "env": 0.5, "exposure": 0.95, "hemi": ["#fff4e0", "#9a7b5a", 0.9]},
				"views":[[Vector3(22,15,32),Vector3(43,7,11)],[Vector3(-29,3,14),Vector3(-42,5,0)],[Vector3(42,-1.95,10),Vector3(42,-2,-10)],[Vector3(39,32,52),Vector3(0,2,0)]],
				"menuCam": {"r": 33.0, "h": 34.0},
				"ffaIntro": "Seven toys start up on the rooftops. Jump pads and ziplines get you up there.",
			}
	return {
		"id": "bedroom", "name": "Bedroom Brawl",
		"blurb": "The original kid's bedroom: bed fortress, desk, closet maze, and a high shelf with a toy train.",
		"loading": "Building the bedroom",
		"build": ArenaBedroom.build,
		"ambient": func(arena, phys, fx, audio): return AmbientBedroom.new(arena, phys, fx, audio),
		"pads": ArenaBedroom.PADS, "zips": ArenaBedroom.ZIPS,
		"hillSites": _bedroom_sites(), "sectors": _bedroom_sectors(), "homes": [0, 2, 4],
		"highY": 20.0, "blockDrops": true,
		"sky": {"background": "#f2e2cc", "fog": ["#f1dfc6", 70.0, 190.0], "env": 0.42, "exposure": 0.98, "hemi": ["#fff1dc", "#7a5a3e", 0.62]},
		"menuCam": {"r": 18.0, "h": 9.0},
		"ffaIntro": "Seven toys are up on the shelves. Jump pads and ziplines lead up there.",
	}


static func _bedroom_sites() -> Array:
	return [
		{"name": "the Play Rug", "pos": Vector3(2, 0, 1), "radius": 5.2, "height": 6.0},
		{"name": "the Bed Fortress", "pos": Vector3(-25.5, 6, -21), "radius": 4.6, "height": 4.0},
		{"name": "the Toy Garage deck", "pos": Vector3(27.5, 4, 30), "radius": 4.2, "height": 4.0},
		{"name": "the Desk Outpost", "pos": Vector3(20.5, 8, -28.5), "radius": 4.6, "height": 4.5},
		{"name": "Dinosaur Kingdom", "pos": Vector3(-15, 0, 26.5), "radius": 5.0, "height": 5.0},
		{"name": "the Brick District", "pos": Vector3(-22, 0.3, 1.5), "radius": 4.6, "height": 5.0},
		{"name": "the Closet Maze", "pos": Vector3(25.5, 0, -3.8), "radius": 4.2, "height": 4.0},
	]


static func _bedroom_sectors() -> Array:
	var h := _bedroom_sites()
	return [
		Modes.sector(h[1], "B", "Bed"), Modes.sector(h[3], "D", "Desk"), Modes.sector(h[6], "C", "Closet"),
		Modes.sector(h[2], "G", "Garage"), Modes.sector(h[4], "K", "Dino"), Modes.sector(h[5], "R", "Bricks"),
	]


## The map chosen in the menu (maps are built once per load; changing it rebuilds the world).
static func selected() -> Dictionary:
	var id: String = Settings.get_v("map")
	if id == "backyard":
		id = "rome"  # Restored Reels replaced the backyard in 2.0
	return get_map(id if MAP_ORDER.has(id) else "bedroom")
