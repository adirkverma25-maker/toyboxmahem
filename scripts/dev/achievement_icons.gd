class_name AchievementIcons
extends Node
## Draws the Epic achievement icons (1024 x 1024 PNG, unlocked + locked) in the game's own style and fonts:
##   Godot --path . -- --screen=achicons --shots=<dir>      (needs a window: it renders)
## writes <dir>/<id>.png and <dir>/<id>_locked.png for every Achievements.LIST entry, ready for the
## Developer Portal (Game Services > Achievements).

const SIZE := 1024
## [big glyph, caption, colour]
const ART := {
	"three_knocks": ["30", "SECONDS", "teal"], "cheap_seats": ["01", "WOODS", "orange"],
	"take_two": ["02", "SCROLL", "pink"], "express_service": ["03", "MARKET", "teal"],
	"counterweight": ["04", "SAND", "green"], "every_single_one": ["05", "CONVOY", "orange"],
	"house_lights": ["06", "CITY", "sun"], "lantern_lights": ["07", "LANTERNS", "orange"],
	"false_city": ["08", "REELS", "pink"], "first_snow": ["09", "SNOW", "teal"],
	"the_recall": ["10", "RECALL", "pink"], "rug_war": ["11", "RUG WAR", "orange"], "scorched_valley": ["12", "STAMPER", "sun"], "return_to_sender": ["FIN", "RETURNS", "green"],
	"first_pop": ["1", "POP", "orange"], "pops_100": ["100", "POPS", "orange"], "pops_1000": ["1K", "POPS", "orange"],
	"headshots_50": ["50", "HEADSHOTS", "pink"], "streak_5": ["x5", "STREAK", "pink"], "streak_10": ["x10", "STREAK", "pink"],
	"first_win": ["1st", "WIN", "sun"], "wins_25": ["25", "WINS", "sun"], "hard_win": ["HARD", "WIN", "sun"],
	"all_modes": ["4/4", "MODES", "sun"], "all_maps": ["ALL", "MAPS", "teal"], "all_classes": ["3/3", "CLASSES", "teal"],
	"untouchable": ["0", "POPPED", "sun"], "medic": ["+25", "REVIVES", "green"], "melee_25": ["25", "MELEE", "pink"],
	"gadgets_10": ["10", "GADGETS", "orange"], "iron_reflect": ["IRON", "HIDE", "pink"], "harpoon_20": ["20", "HARPOON", "orange"],
	"long_shot": ["50m", "HEADSHOT", "pink"], "zips_50": ["50", "ZIPLINES", "teal"], "all_blasters": ["ALL", "BLASTERS", "teal"],
	"coins_10000": ["10K", "COINS", "sun"], "online_match": ["GG", "ONLINE", "green"], "matches_50": ["50", "MATCHES", "teal"],
	"pops_5000": ["5K", "POPS", "orange"], "headshots_500": ["500", "HEADSHOTS", "pink"], "wins_100": ["100", "WINS", "sun"], "hard_wins_25": ["25", "HARD WINS", "sun"],
	"streak_15": ["x15", "STREAK", "pink"], "flawless_hard": ["MINT", "HARD", "sun"], "pops_25_match": ["25", "ONE MATCH", "orange"], "chain_4": ["x4", "6 SECONDS", "pink"],
	"melee_match_12": ["12", "MELEE", "pink"], "long_shots_25": ["25", "50 M SHOTS", "pink"], "arsenal": ["ALL", "WEAPONS", "teal"], "smash_25": ["25", "SMASHES", "orange"],
	"lunge_25": ["25", "LUNGES", "teal"], "fox_50": ["50", "FOX LAMP", "teal"], "gumball_50": ["50", "GUMBALLS", "green"],
}
const COLORS := {
	"orange": [Color("#ff7a1a"), Color("#b3500c")], "pink": [Color("#ff5d8f"), Color("#a3264c")], "sun": [Color("#ffd23f"), Color("#d39a00")],
	"teal": [Color("#1fb5ad"), Color("#0f7a74")], "green": [Color("#4ade80"), Color("#1f8a4c")],
}
const GREY_SHADER := "shader_type canvas_item;\nvoid fragment() {\n\tfloat l = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11));\n\tCOLOR = vec4(vec3(0.1, 0.08, 0.16) + vec3(l * 0.5), COLOR.a);\n}\n"


class Badge extends Control:
	var glyph := ""
	var caption := ""
	var col := Color.WHITE
	var dark := Color.BLACK

	func _draw() -> void:
		var s := size.x
		var c := size / 2
		draw_rect(Rect2(Vector2.ZERO, size), UI.GRAPE)
		draw_circle(c, s * 0.47, UI.GRAPE2)
		# the menu's starburst, big
		var poly := [50, 0, 61, 15, 79, 8, 80, 27, 98, 30, 89, 47, 100, 61, 82, 69, 84, 88, 66, 85, 55, 100, 43, 87, 25, 95, 22, 77, 3, 72, 12, 55, 0, 40, 18, 32, 16, 13, 35, 15]
		var pts := PackedVector2Array()
		var sh := PackedVector2Array()
		var k := s * 0.86
		for i in range(0, poly.size(), 2):
			var p := c + Vector2((poly[i] / 100.0 - 0.5) * k, (poly[i + 1] / 100.0 - 0.5) * k)
			pts.append(p)
			sh.append(p + Vector2(0, s * 0.025))
		draw_colored_polygon(sh, dark)
		draw_colored_polygon(pts, col)
		draw_circle(c, s * 0.3 + 18, UI.PAPER)
		draw_circle(c, s * 0.3, UI.INK)
		var f: Font = UI.DISPLAY
		var gs := 250
		while gs > 60 and f.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, gs).x > s * 0.5:
			gs -= 6
		var g := f.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, gs)
		var gp := Vector2(c.x - g.x / 2, c.y + gs * 0.30)
		draw_string_outline(f, gp + Vector2(0, 10), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, gs, 18, dark)
		draw_string(f, gp + Vector2(0, 10), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, gs, dark)
		draw_string_outline(f, gp, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, gs, 18, UI.INK)
		draw_string(f, gp, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, gs, col)
		var cs := 66
		while cs > 30 and f.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, cs).x > s * 0.46:
			cs -= 2
		var cz := f.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, cs)
		draw_string(f, Vector2(c.x - cz.x / 2, c.y + s * 0.2), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, cs, UI.PAPER)


static func run(g: Node, dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var grey := ShaderMaterial.new()
	grey.shader = Shader.new()
	grey.shader.code = GREY_SHADER
	var n := 0
	for d in Achievements.LIST:
		var art: Array = ART.get(d.id, ["?", d.name.to_upper(), "sun"])
		for locked in [false, true]:
			var vp := SubViewport.new()
			vp.size = Vector2i(SIZE, SIZE)
			vp.transparent_bg = false
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			var b := Badge.new()
			b.glyph = art[0]
			b.caption = art[1]
			b.col = COLORS[art[2]][0]
			b.dark = COLORS[art[2]][1]
			b.size = Vector2(SIZE, SIZE)
			if locked:
				b.material = grey
			vp.add_child(b)
			g.add_child(vp)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			img.save_png("%s/%s%s.png" % [dir, d.id, "_locked" if locked else ""])
			vp.queue_free()
			n += 1
	print("[achicons] wrote %d icons to %s" % [n, dir])
