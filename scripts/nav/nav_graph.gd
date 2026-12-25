class_name NavGraph
extends RefCounted
## Navigation graph generated automatically from the physics world (port of src/nav/NavGraph.ts):
## 1. Sample walkable surfaces on a grid (multi-level: floor, under the bed, bed top, desk, ramps...).
## 2. Link neighbours with a walk test (step height, slopes, drops, wall + head clearance).
## 3. Keep the strongly connected region so bots never path to places they can't leave.
## Nodes: {id, pos, links: [{to, cost, jump, pad, zip, blockers, needs}], open, blockers, under}. The built graph
## is cached per map in user://. Breakable pieces are left out of the walk tests; each node/link remembers which
## standing pieces are in its way (`blockers`) and stays closed until they're all broken. Floor panels stay in:
## a node on one remembers it (`under`) and closes when it breaks, and drop links into the room below (`needs`
## = the panel) open only once it has.

const CACHE_VERSION := 8
static var NONE := PackedInt32Array()

var phys: Phys
var nodes: Array = []
var _cell := 4.0
var _hash := {}
var _space: PhysicsDirectSpaceState3D
var _ray := PhysicsRayQueryParameters3D.new()
## breakable pieces (optional)
var destruction: Destruction
## the region kept is the one nearest this point (story sites are far from the middle of the map)
var home := Vector3(-1, 0, 1)
## bumps every time a piece breaks (bots compare it to re-plan)
var revision := 0
## more than 0: build() gives the frame back after this many milliseconds and carries on in the next one (await it)
var slice_ms := 0
var dropped := false
var ready := false
## bodies the walk tests look straight through (breakable walls: they are recorded as blockers instead)
var skip: Array[RID] = []


func _init(p: Phys) -> void:
	phys = p


func _cast(o: Vector3, d: Vector3, max_d: float) -> Dictionary:
	_ray.from = o
	_ray.to = o + d * max_d
	return _space.intersect_ray(_ray)


func _ray_dist(o: Vector3, d: Vector3, max_d: float) -> float:
	_ray.from = o
	_ray.to = o + d * max_d
	var r := _space.intersect_ray(_ray)
	return INF if r.is_empty() else o.distance_to(r.position)


## build() with breakable pieces taken out of the walk tests, then their blockers recorded.
func build_async(bounds: AABB, cache_key := "", step := 1.6, connectors := []) -> void:
	if destruction == null:
		build(bounds, cache_key, step, connectors)
		return
	destruction.set_nav_mode(true)
	await phys.refresh()
	build(bounds, cache_key, step, connectors)
	destruction.set_nav_mode(false)
	await phys.refresh()


## Which standing pieces sit in each node's capsule and each link's corridor (pieces are on Phys.PIECE only).
func _find_blockers() -> void:
	_space = phys.get_world_3d().direct_space_state
	var R: float = Cfg.MOVE.radius
	var cap := CapsuleShape3D.new()
	cap.radius = R - 0.04
	cap.height = Cfg.MOVE.standHalfHeight * 2 + cap.radius * 2
	var q := PhysicsShapeQueryParameters3D.new()
	q.collision_mask = Phys.PIECE
	q.shape = cap
	for n in nodes:
		var p: Vector3 = n.pos
		q.transform = Transform3D(Basis(), p + Vector3(0, cap.height / 2 + 0.06, 0))
		n.blockers = _ids(_space.intersect_shape(q, 8))
	var box := BoxShape3D.new()
	q.shape = box
	var mark := Time.get_ticks_msec()
	for n in nodes:
		if slice_ms > 0 and Time.get_ticks_msec() - mark >= slice_ms:
			await phys.get_tree().process_frame
			if dropped: return
			mark = Time.get_ticks_msec()
		for l in n.links:
			var a: Vector3 = n.pos
			var b: Vector3 = nodes[l.to].pos
			var flat := Vector3(b.x - a.x, 0, b.z - a.z)
			var len := flat.length()
			if len < 0.05:
				l.blockers = NONE
				continue
			var lo := maxf(a.y, b.y) + 0.3
			var hi := maxf(a.y, b.y) + 1.9
			box.size = Vector3(R * 1.2, hi - lo, len)
			var mid := (a + b) / 2
			q.transform = Transform3D(Basis.looking_at(flat / len, Vector3.UP), Vector3(mid.x, (lo + hi) / 2, mid.z))
			l.blockers = _ids(_space.intersect_shape(q, 8))


## Floor panels: the one under each node, then drop links from the nodes round a panel into the room under it.
func _find_floors() -> void:
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = Phys.PIECE
	q.hit_from_inside = false
	for n in nodes:
		var p: Vector3 = n.pos
		q.from = p + Vector3(0, 0.05, 0)
		q.to = p - Vector3(0, 0.25, 0)
		var h := _space.intersect_ray(q)
		var id := destruction.piece_of(h.collider) if not h.is_empty() else -1
		n.under = id if id >= 0 and destruction.pieces[id].floor else -1
	for n in nodes:
		if n.under < 0:
			continue
		# the node straight below (the next surface down, open or not: path() checks that when it's used)
		var below := -1
		var by := -INF
		for bi in _hash.get(_key(n.pos.x, n.pos.z), []):
			var bp: Vector3 = nodes[bi].pos
			if absf(bp.x - n.pos.x) < 0.3 and absf(bp.z - n.pos.z) < 0.3 and bp.y < n.pos.y - 1.5 and bp.y > by:
				by = bp.y
				below = bi
		if below < 0:
			continue
		for l in n.links:
			var a: Dictionary = nodes[l.to]
			if a.under == n.under or absf(a.pos.y - n.pos.y) > 0.3 or l.pad >= 0 or l.zip >= 0:
				continue
			var dup := false
			for al in a.links:
				if al.to == below:
					dup = true
					break
			if not dup:
				var bpos: Vector3 = nodes[below].pos
				a.links.append({"to": below, "cost": (a.pos as Vector3).distance_to(bpos) + 1.5, "jump": false, "pad": -1, "zip": -1,
					"blockers": NONE, "needs": PackedInt32Array([n.under])})


func _ids(hits: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for h in hits:
		var id := destruction.piece_of(h.collider) if destruction else -1
		# stairs are for walking on: they never block
		if id >= 0 and not out.has(id) and not destruction.pieces[id].stair:
			out.append(id)
	return out


## True when nothing standing blocks it.
func clear_of(blockers) -> bool:
	if blockers == null or destruction == null:
		return true
	for id in blockers:
		if not destruction.is_broken(id):
			return false
	return true


func node_open(id: int) -> bool:
	var n: Dictionary = nodes[id]
	var u: int = n.get("under", -1)
	return clear_of(n.get("blockers")) and (u < 0 or not destruction.is_broken(u))


## True when every piece listed is broken (a drop through a floor needs the panel gone).
func all_broken(needs) -> bool:
	if needs == null or needs.is_empty():
		return true
	if destruction == null:
		return false
	for id in needs:
		if not destruction.is_broken(id):
			return false
	return true


func open_piece(_id: int) -> void:
	revision += 1


## connectors: [[from, to, both_ways], ...] jump pads / ziplines. They only count for keeping the areas they
## reach (rooftops, the shelf) when unreachable islands are pruned; the real special links are added later.
func build(bounds: AABB, cache_key := "", step := 1.6, connectors := []) -> void:
	var t0 := Time.get_ticks_msec()
	if cache_key != "" and _load_cache(cache_key):
		ready = true
		print("[nav] %d nodes from cache in %d ms" % [nodes.size(), Time.get_ticks_msec() - t0])
		return
	_space = phys.get_world_3d().direct_space_state
	_ray.collision_mask = Phys.WORLD
	_ray.hit_from_inside = false
	_ray.hit_back_faces = true
	_ray.exclude = skip
	var mn := bounds.position
	var mx := bounds.end
	# The normal walk probe already covers the first metre below grade.
	# Include lower storeys on maps that declare a deeper floor.
	var extra_depth := -mn.y if mn.y < -1.0 else 0.0
	var cands := []
	var x := mn.x + 0.8
	var mark := t0
	while x <= mx.x - 0.8:
		if slice_ms > 0 and Time.get_ticks_msec() - mark >= slice_ms:
			await phys.get_tree().process_frame
			if dropped: return
			mark = Time.get_ticks_msec()
		var z := mn.z + 0.8
		while z <= mx.z - 0.8:
			var y := mx.y - 0.5
			var guard := 0
			while guard < 8 and y > -0.5 - extra_depth:
				guard += 1
				var hit := _cast(Vector3(x, y, z), Vector3.DOWN, y + 1.0 + extra_depth)
				if hit.is_empty():
					break
				var top: float = hit.position.y
				var ny: float = hit.normal.y
				if y - top > 0.001 and ny > 0.72:
					# on slopes the capsule's round bottom would touch the surface, so test a little higher
					var lift := 0.06 + (1 - ny) * 2.4
					if phys.capsule_fits(Vector3(x, top + lift, z), Cfg.MOVE.radius - 0.04, Cfg.MOVE.standHalfHeight, true, skip):
						cands.append(Vector3(x, top, z))
				# continue below what we just hit (rays starting inside a shape skip it)
				y = top - 0.03
			z += step
		x += step
	nodes = []
	for i in cands.size():
		nodes.append({"id": i, "pos": cands[i], "links": [], "open": 0})
	_rehash()
	# links
	var max_d := step * 1.5
	for a in nodes:
		if slice_ms > 0 and Time.get_ticks_msec() - mark >= slice_ms:
			await phys.get_tree().process_frame
			if dropped: return
			mark = Time.get_ticks_msec()
		for bi in near(a.pos, max_d + 0.1):
			if bi == a.id:
				continue
			var b: Dictionary = nodes[bi]
			var ap: Vector3 = a.pos
			var bp: Vector3 = b.pos
			var dxz := Vector2(bp.x - ap.x, bp.z - ap.z).length()
			if dxz > max_d or dxz < 0.1:
				continue
			var wk := _walkable(ap, bp)
			if wk:
				var drop := ap.y - bp.y
				a.links.append({"to": b.id, "cost": ap.distance_to(bp) + (1.5 if drop > 1 else 0.0) + (2.0 if wk == 2 else 0.0), "jump": wk == 2, "pad": -1, "zip": -1})
	for c in connectors:
		var na := nearest(c[0], false, 4)
		var nb := nearest(c[1], false, 4)
		if na >= 0 and nb >= 0 and na != nb:
			nodes[na].links.append({"to": nb, "cost": 1.0, "jump": false, "pad": -1, "zip": -1, "temp": true})
			if c[2]:
				nodes[nb].links.append({"to": na, "cost": 1.0, "jump": false, "pad": -1, "zip": -1, "temp": true})
	_prune_to_main_region()
	for n in nodes:
		n.links = n.links.filter(func(l): return not l.get("temp", false))
		n.open = n.links.size()
	if destruction:
		await _find_blockers()
		if dropped: return
		_find_floors()
	ready = true
	print("[nav] %d nodes in %d ms" % [nodes.size(), Time.get_ticks_msec() - t0])
	if cache_key != "":
		_save_cache(cache_key)


func _cache_path(k: String) -> String:
	return "user://nav-%s-v%d.json" % [k, CACHE_VERSION]


func _save_cache(k: String) -> void:
	var out := []
	for n in nodes:
		var links := []
		for l in n.links:
			links.append([l.to, snappedf(l.cost, 0.001), 1 if l.jump else 0, Array(l.get("blockers", NONE)), Array(l.get("needs", NONE))])
		out.append([snappedf(n.pos.x, 0.0001), snappedf(n.pos.y, 0.0001), snappedf(n.pos.z, 0.0001), links, Array(n.get("blockers", NONE)), n.get("under", -1)])
	var f := FileAccess.open(_cache_path(k), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(out))


func _load_cache(k: String) -> bool:
	if not FileAccess.file_exists(_cache_path(k)):
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(_cache_path(k)))
	if not (data is Array) or data.is_empty():
		return false
	nodes = []
	for i in data.size():
		var d: Array = data[i]
		var links := []
		for l in d[3]:
			links.append({"to": int(l[0]), "cost": float(l[1]), "jump": l[2] == 1, "pad": -1, "zip": -1, "blockers": _ints(l[3] if l.size() > 3 else []), "needs": _ints(l[4] if l.size() > 4 else [])})
		nodes.append({"id": i, "pos": Vector3(d[0], d[1], d[2]), "links": links, "open": links.size(), "blockers": _ints(d[4] if d.size() > 4 else []), "under": int(d[5]) if d.size() > 5 else -1})
	_rehash()
	return true


static func _ints(a: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for v in a:
		out.append(int(v))
	return out


func _rehash() -> void:
	_hash.clear()
	for n in nodes:
		var k := _key(n.pos.x, n.pos.z)
		if not _hash.has(k):
			_hash[k] = []
		_hash[k].append(n.id)


func _key(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x / _cell), floori(z / _cell))


## Node ids whose XZ is within r of p (not ones inside a standing breakable piece).
func near(p: Vector3, r: float) -> Array:
	var out := []
	var x0 := floori((p.x - r) / _cell)
	var x1 := floori((p.x + r) / _cell)
	var z0 := floori((p.z - r) / _cell)
	var z1 := floori((p.z + r) / _cell)
	for i in range(x0, x1 + 1):
		for j in range(z0, z1 + 1):
			var l = _hash.get(Vector2i(i, j))
			if l == null:
				continue
			for id in l:
				var np: Vector3 = nodes[id].pos
				if (np.x - p.x) * (np.x - p.x) + (np.z - p.z) * (np.z - p.z) <= r * r and node_open(id):
					out.append(id)
	return out


## 0 = not walkable, 1 = walk, 2 = needs one jump (step up to ~1.15 m).
func _walkable(a: Vector3, b: Vector3) -> int:
	var dist := Vector2(b.x - a.x, b.z - a.z).length()
	var n := maxi(2, ceili(dist / 0.45))
	var g := a.y
	var px := a.x
	var pz := a.z
	var jumped := false
	var R: float = Cfg.MOVE.radius
	var head: float = Cfg.MOVE.standHalfHeight * 2 + R * 2 - 0.1
	for i in range(1, n + 1):
		var t := float(i) / n
		var x := a.x + (b.x - a.x) * t
		var z := a.z + (b.z - a.z) * t
		# ground below the new sample (probe from high enough to find a jumpable ledge)
		var d := _ray_dist(Vector3(x, g + 1.2, z), Vector3.DOWN, 10)
		if d == INF or d < 0.001:
			return 0
		var ng := g + 1.2 - d
		if ng > g + 1.15:
			return 0
		if ng > g + 0.58:
			if jumped:
				return 0
			jumped = true
		if ng < g - 7:
			return 0  # too big a drop
		# horizontal clearance between samples, measured above the higher of the two grounds
		var base := maxf(g, ng)
		var hx := x - px
		var hz := z - pz
		var hl := Vector2(hx, hz).length()
		if hl > 1e-4:
			var dir := Vector3(hx / hl, 0, hz / hl)
			for h in [0.35, 1.45]:
				if _ray_dist(Vector3(px, base + h, pz), dir, hl + R * 0.6) != INF:
					return 0
		# head clearance at the new spot
		if _ray_dist(Vector3(x, ng + 0.1, z), Vector3.UP, head) != INF:
			return 0
		g = ng
		px = x
		pz = z
	if absf(g - b.y) >= 0.45:
		return 0
	return 2 if jumped else 1


func _prune_to_main_region() -> void:
	# seed: node closest to the middle of the play rug
	var seed := -1
	var best := INF
	for n in nodes:
		var p: Vector3 = n.pos
		var d := (p.x - home.x) * (p.x - home.x) + (p.z - home.z) * (p.z - home.z) + (p.y - home.y - 3.6) * (p.y - home.y - 3.6) * 4
		if p.y < home.y + 0.5 and d < best:
			best = d
			seed = n.id
	if seed < 0:
		return
	var fwd := {seed: true}
	var q := [seed]
	while q.size():
		var c: int = q.pop_back()
		for l in nodes[c].links:
			if not fwd.has(l.to):
				fwd[l.to] = true
				q.append(l.to)
	var rev := {}
	for n in nodes:
		for l in n.links:
			if not rev.has(l.to):
				rev[l.to] = []
			rev[l.to].append(n.id)
	var back := {seed: true}
	q.append(seed)
	while q.size():
		var c: int = q.pop_back()
		for p in rev.get(c, []):
			if not back.has(p):
				back[p] = true
				q.append(p)
	var keep := nodes.filter(func(n): return fwd.has(n.id) and back.has(n.id))
	var remap := {}
	for i in keep.size():
		remap[keep[i].id] = i
	var out := []
	for i in keep.size():
		var n: Dictionary = keep[i]
		var links := []
		for l in n.links:
			if remap.has(l.to):
				links.append({"to": remap[l.to], "cost": l.cost, "jump": l.jump, "pad": -1, "zip": -1, "temp": l.get("temp", false)})
		out.append({"id": i, "pos": n.pos, "open": 0, "links": links})
	nodes = out
	_rehash()


func _score(p: Vector3, id: int) -> float:
	var n: Vector3 = nodes[id].pos
	var dy := n.y - p.y
	return (n.x - p.x) * (n.x - p.x) + (n.z - p.z) * (n.z - p.z) + dy * dy * 6


## Closest node on roughly the same level, optionally requiring line of sight.
func nearest(p: Vector3, require_los := true, max_r := 8.0) -> int:
	var ids := near(p, max_r)
	ids.sort_custom(func(a, b): return _score(p, a) < _score(p, b))
	for id in ids:
		if not node_open(id):
			continue
		if require_los:
			var np: Vector3 = nodes[id].pos
			if not phys.los(Vector3(p.x, p.y + 0.6, p.z), Vector3(np.x, np.y + 0.6, np.z), true):
				continue
		return id
	if require_los:
		return nearest(p, false, max_r * 2)
	return -1


## A* path: node ids from start to goal (inclusive), or [] when there is none.
func path(start: int, goal: int) -> Array:
	if start < 0 or goal < 0:
		return []
	if start == goal:
		return [start]
	var N := nodes.size()
	var g := PackedFloat32Array()
	g.resize(N)
	g.fill(INF)
	var f := PackedFloat32Array()
	f.resize(N)
	f.fill(INF)
	var came := PackedInt32Array()
	came.resize(N)
	came.fill(-1)
	var closed := PackedByteArray()
	closed.resize(N)
	var heap := []
	var goal_pos: Vector3 = nodes[goal].pos
	g[start] = 0
	f[start] = (nodes[start].pos as Vector3).distance_to(goal_pos)
	_push(heap, f, start)
	var iter := 0
	while heap.size() and iter < 20000:
		iter += 1
		var c := _pop(heap, f)
		if c == goal:
			var out := [c]
			var k := c
			while came[k] >= 0:
				k = came[k]
				out.append(k)
			out.reverse()
			return out
		if closed[c]:
			continue
		closed[c] = 1
		for l in nodes[c].links:
			var to: int = l.to
			if closed[to]:
				continue
			if not clear_of(l.get("blockers")) or not node_open(to) or not all_broken(l.get("needs")):
				continue
			var ng: float = g[c] + l.cost
			if ng < g[to]:
				g[to] = ng
				came[to] = c
				f[to] = ng + (nodes[to].pos as Vector3).distance_to(goal_pos)
				_push(heap, f, to)
	return []


static func _push(heap: Array, f: PackedFloat32Array, id: int) -> void:
	heap.append(id)
	var i := heap.size() - 1
	while i > 0:
		var p := (i - 1) >> 1
		if f[heap[p]] <= f[heap[i]]:
			break
		var t = heap[p]
		heap[p] = heap[i]
		heap[i] = t
		i = p


static func _pop(heap: Array, f: PackedFloat32Array) -> int:
	var top: int = heap[0]
	var last: int = heap.pop_back()
	if heap.size():
		heap[0] = last
		var i := 0
		while true:
			var l := 2 * i + 1
			var r := l + 1
			var m := i
			if l < heap.size() and f[heap[l]] < f[heap[m]]:
				m = l
			if r < heap.size() and f[heap[r]] < f[heap[m]]:
				m = r
			if m == i:
				break
			var t = heap[m]
			heap[m] = heap[i]
			heap[i] = t
			i = m
	return top


## Jump pad (one way, pad -> landing) or zipline (both ways) between the nodes nearest two points.
func add_special(from: Vector3, to: Vector3, kind: String, id: int, cost: float, both_ways: bool) -> bool:
	var na := nearest(from, false, 4)
	var nb := nearest(to, false, 4)
	if na < 0 or nb < 0 or na == nb:
		return false
	var a: Dictionary = nodes[na]
	var b: Dictionary = nodes[nb]
	if absf(a.pos.y - from.y) > 1.5 or absf(b.pos.y - to.y) > 1.5:
		return false
	a.links.append({"to": nb, "cost": cost, "jump": false, "pad": id if kind == "pad" else -1, "zip": id if kind == "zip" else -1})
	if both_ways:
		b.links.append({"to": na, "cost": cost, "jump": false, "pad": -1, "zip": id if kind == "zip" else -1})
	return true


func link_between(a: int, b: int):
	if a < 0 or a >= nodes.size():
		return null
	for l in nodes[a].links:
		if l.to == b:
			return l
	return null


func random(filter := Callable()) -> int:
	for i in 40:
		var id := randi() % nodes.size()
		if node_open(id) and (not filter.is_valid() or filter.call(nodes[id])):
			return id
	return randi() % nodes.size()


## Pick well-spread spawn points (farthest point sampling). Never in a pocket that unbroken pieces seal off
## (a toy born behind a ring of shoe boxes can't path out and stands there all match).
func spawn_points(count: int, filter := Callable()) -> Array:
	var cand := nodes.filter(func(n): return n.open >= 6) if not filter.is_valid() else nodes.filter(filter)
	var sealed := sealed_nodes()
	cand = cand.filter(func(n): return node_open(n.id) and not sealed.has(n.id))
	if cand.is_empty():
		return [Vector3.ZERO]
	var out := [cand[cand.size() / 2].pos]
	while out.size() < count:
		var best = null
		var best_d := -1.0
		for n in cand:
			var dmin := INF
			for o in out:
				dmin = minf(dmin, (n.pos as Vector3).distance_squared_to(o))
			if dmin > best_d:
				best_d = dmin
				best = n
		if best == null:
			break
		out.append(best.pos)
	return out


## Nodes in sealed pockets: groups you can walk around with every piece still standing that are smaller than the
## biggest such group and only cut off from the rest by unbroken pieces (a rooftop, cut off by height and reached
## by a jump pad, is not sealed).
func sealed_nodes() -> Dictionary:
	var adj := {}
	for n in nodes:
		if not node_open(n.id):
			continue
		for l in n.links:
			if node_open(l.to) and clear_of(l.get("blockers")) and all_broken(l.get("needs")):
				if not adj.has(n.id):
					adj[n.id] = []
				if not adj.has(l.to):
					adj[l.to] = []
				adj[n.id].append(l.to)
				adj[l.to].append(n.id)
	var comp := {}
	var sizes := []
	for n in nodes:
		if comp.has(n.id) or not node_open(n.id):
			continue
		var c := sizes.size()
		var stack := [n.id]
		comp[n.id] = c
		var size := 0
		while stack.size():
			var id: int = stack.pop_back()
			size += 1
			for to in adj.get(id, []):
				if not comp.has(to):
					comp[to] = c
					stack.append(to)
		sizes.append(size)
	if sizes.is_empty():
		return {}
	var biggest: int = sizes.max()
	# groups with a way out that only a broken piece opens
	var walled := {}
	for n in nodes:
		if not comp.has(n.id):
			continue
		for l in n.links:
			if comp.get(l.to, -1) != comp[n.id] and not clear_of(l.get("blockers")):
				walled[comp[n.id]] = true
	var out := {}
	for id in comp:
		var c: int = comp[id]
		if sizes[c] < biggest and walled.has(c):
			out[id] = true
	return out
