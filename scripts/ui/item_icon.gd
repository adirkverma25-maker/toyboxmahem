class_name ItemIcon
extends Control
## A flat white pictogram for an ability, gadget or playstyle, drawn in a 100 x 100 space.

var id := ""
var tint := Color.WHITE


func _init(item := "", col := Color.WHITE, side := 56.0) -> void:
	id = item
	tint = col
	custom_minimum_size = Vector2(side, side)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _line(pts: Array, w := 8.0, closed := false) -> void:
	var p := PackedVector2Array(pts)
	if closed:
		p.append(pts[0])
	draw_polyline(p, tint, w, true)


func _ring(c: Vector2, r: float, w := 8.0, from := 0.0, to := TAU) -> void:
	draw_arc(c, r, from, to, 40, tint, w, true)


func _dot(c: Vector2, r: float) -> void:
	draw_circle(c, r, tint, true, -1.0, true)


func _shape(pts: Array) -> void:
	draw_colored_polygon(PackedVector2Array(pts), tint)


## spiky burst round a point
func _star(c: Vector2, outer: float, inner: float, n: int) -> void:
	var pts := []
	for i in n * 2:
		var a := PI * i / n - PI / 2
		pts.append(c + Vector2(cos(a), sin(a)) * (outer if i % 2 == 0 else inner))
	_shape(pts)


## a round grenade with a cap and a mark on it
func _bomb() -> void:
	_ring(Vector2(50, 58), 28)
	draw_rect(Rect2(40, 14, 20, 14), tint)
	_line([Vector2(60, 18), Vector2(76, 26)], 6)


func _mine() -> void:
	_shape([Vector2(14, 72), Vector2(28, 52), Vector2(72, 52), Vector2(86, 72)])
	_line([Vector2(10, 82), Vector2(90, 82)], 7)


func _draw() -> void:
	var s := minf(size.x, size.y) / 100.0
	draw_set_transform((size - Vector2(100, 100) * s) / 2, 0.0, Vector2(s, s))
	match id:
		"dash":
			for x in [20, 46]:
				_line([Vector2(x, 24), Vector2(x + 30, 50), Vector2(x, 76)], 10)
		"grapple":
			_line([Vector2(18, 84), Vector2(62, 38)])
			_ring(Vector2(68, 34), 18, 9, -PI, PI * 0.45)
		"rewind":
			_ring(Vector2(52, 52), 30, 9, -PI * 0.85, PI * 0.7)
			_shape([Vector2(10, 30), Vector2(38, 26), Vector2(24, 54)])
		"shield":
			_line([Vector2(50, 10), Vector2(84, 24), Vector2(76, 68), Vector2(50, 90), Vector2(24, 68), Vector2(16, 24)], 8, true)
		"cloak":
			_line([Vector2(12, 50), Vector2(32, 30), Vector2(68, 30), Vector2(88, 50), Vector2(68, 70), Vector2(32, 70)], 7, true)
			_line([Vector2(20, 82), Vector2(80, 18)], 9)
		"vortex":
			for i in 3:
				_ring(Vector2(50, 50), 14.0 + i * 12, 7, i * 2.1, i * 2.1 + PI * 1.4)
		"burst", "airBlaster":
			_dot(Vector2(24, 50), 12)
			for r in [28, 46, 64]:
				_ring(Vector2(24, 50), r, 7, -0.6, 0.6)
		"winch":
			for i in 3:
				_ring(Vector2(20 + i * 17, 80 - i * 17), 10, 6)
			_ring(Vector2(70, 30), 18, 9, -PI, PI * 0.5)
		"hide":
			_line([Vector2(50, 10), Vector2(84, 24), Vector2(76, 68), Vector2(50, 90), Vector2(24, 68), Vector2(16, 24)], 8, true)
			_star(Vector2(50, 48), 22, 9, 5)
		"rush":
			_line([Vector2(72, 14), Vector2(72, 86)], 12)
			for y in [30, 50, 70]:
				_line([Vector2(14, y), Vector2(54, y)])
		"glitchJug":
			_line([Vector2(30, 34), Vector2(70, 34), Vector2(70, 86), Vector2(30, 86)], 8, true)
			_line([Vector2(40, 34), Vector2(40, 16), Vector2(60, 16), Vector2(60, 34)])
			_line([Vector2(56, 44), Vector2(42, 62), Vector2(58, 62), Vector2(44, 80)], 6)
		"portal":
			for x in [32, 68]:
				draw_set_transform((size - Vector2(100, 100) * s) / 2 + Vector2(x, 50) * s, 0.0, Vector2(s * 0.45, s))
				_ring(Vector2.ZERO, 36, 14)
		"fragGrenade", "pyroGrenade":
			_bomb()
			if id == "pyroGrenade":
				_shape([Vector2(50, 42), Vector2(64, 62), Vector2(50, 74), Vector2(36, 62)])
			else:
				_line([Vector2(30, 58), Vector2(70, 58)], 6)
		"flashbang":
			_star(Vector2(50, 50), 42, 14, 8)
		"launchPad":
			_line([Vector2(18, 82), Vector2(82, 82)], 12)
			for y in [28, 50]:
				_line([Vector2(28, y + 18), Vector2(50, y - 6), Vector2(72, y + 18)], 9)
		"smokeBomb":
			_dot(Vector2(34, 62), 20)
			_dot(Vector2(54, 44), 24)
			_dot(Vector2(70, 64), 18)
		"motionSensor":
			_dot(Vector2(50, 70), 9)
			for r in [24, 42]:
				_ring(Vector2(50, 70), r, 7, PI * 1.2, PI * 1.8)
			_line([Vector2(24, 86), Vector2(76, 86)])
		"turret":
			draw_rect(Rect2(28, 28, 34, 26), tint)
			_line([Vector2(60, 38), Vector2(90, 38)], 10)
			_line([Vector2(45, 54), Vector2(24, 86)])
			_line([Vector2(45, 54), Vector2(68, 86)])
		"healthInfuser":
			draw_rect(Rect2(40, 14, 20, 72), tint)
			draw_rect(Rect2(14, 40, 72, 20), tint)
		"explosiveMine", "pyroMine", "glitchMine":
			_mine()
			if id == "pyroMine":
				_shape([Vector2(50, 12), Vector2(66, 34), Vector2(50, 44), Vector2(34, 34)])
			elif id == "glitchMine":
				_line([Vector2(58, 10), Vector2(42, 28), Vector2(58, 28), Vector2(44, 46)], 6)
			else:
				_star(Vector2(50, 28), 20, 8, 7)
		"foamCanister":
			for c in [Vector2(34, 62), Vector2(52, 40), Vector2(68, 62), Vector2(50, 70)]:
				_ring(c, 17, 6)
		"barricade":
			for y in [22, 44, 66]:
				draw_rect(Rect2(12, y, 36, 18), tint)
				draw_rect(Rect2(52, y, 36, 18), tint)
		"stickyBomb":
			_bomb()
			_dot(Vector2(50, 58), 11)
		"remoteCharge":
			draw_rect(Rect2(22, 46, 56, 36), tint)
			_line([Vector2(34, 46), Vector2(34, 18)], 6)
			for r in [12, 24]:
				_ring(Vector2(34, 18), r, 6, -0.9, 0.9)
		"bottleRocket":
			_shape([Vector2(78, 12), Vector2(70, 40), Vector2(50, 22)])
			_line([Vector2(60, 30), Vector2(34, 62)], 18)
			_line([Vector2(34, 62), Vector2(14, 88)], 6)
		"stinkBomb":
			_dot(Vector2(50, 66), 24)
			draw_rect(Rect2(42, 32, 16, 14), tint)
			for x in [30, 50, 70]:
				_line([Vector2(x, 28), Vector2(x + 6, 20), Vector2(x - 4, 14), Vector2(x + 2, 6)], 5)
		"sonarBall":
			_dot(Vector2(50, 50), 12)
			for r in [24, 38]:
				_ring(Vector2(50, 50), r, 6, -0.9, 0.9)
				_ring(Vector2(50, 50), r, 6, PI - 0.9, PI + 0.9)
		"vanishBomb":
			for i in 8:
				_ring(Vector2(50, 52), 32, 7, i * TAU / 8, i * TAU / 8 + 0.45)
			_dot(Vector2(40, 48), 6)
			_dot(Vector2(60, 48), 6)
		"bugZapper":
			draw_rect(Rect2(26, 12, 48, 10), tint)
			draw_rect(Rect2(26, 78, 48, 10), tint)
			for x in [30, 70]:
				_line([Vector2(x, 22), Vector2(x, 78)], 5)
			_line([Vector2(56, 28), Vector2(42, 50), Vector2(58, 50), Vector2(44, 72)], 7)
		"pocketZip":
			_line([Vector2(10, 22), Vector2(90, 46)], 6)
			_dot(Vector2(50, 34), 9)
			_line([Vector2(50, 38), Vector2(50, 60)], 6)
			_line([Vector2(34, 86), Vector2(50, 60), Vector2(66, 86)], 8)
		"floatCube":
			_line([Vector2(28, 62), Vector2(72, 62), Vector2(72, 92), Vector2(28, 92)], 8, true)
			for x in [30, 50, 70]:
				_line([Vector2(x - 9, 30), Vector2(x, 18), Vector2(x + 9, 30)], 6)
				_line([Vector2(x, 20), Vector2(x, 48)], 6)
		"melter":
			_shape([Vector2(50, 10), Vector2(74, 50), Vector2(66, 68), Vector2(34, 68), Vector2(26, 50)])
			_line([Vector2(16, 84), Vector2(36, 78), Vector2(56, 86), Vector2(84, 78)])
		_:
			_line([Vector2(30, 46), Vector2(30, 32), Vector2(40, 20), Vector2(60, 20), Vector2(70, 32), Vector2(70, 46)])
			draw_rect(Rect2(22, 46, 56, 40), tint)
