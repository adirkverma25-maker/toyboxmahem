class_name GemRun
extends RefCounted
## Host-owned. All positions are floor points, except while the prize is in flight.
const OPEN := 3.0
const STEAL := 3.5
const PAYOUT := 30.0
const VALUE := 10000
const RADIUS := 3.6
var stage := "vault"
var pos := Vector3.ZERO
var bank := Vector3.ZERO
var carrier: Actor
var owner := -1
var challenger := -1
var progress := 0.0
var remaining := PAYOUT
var contested := false
var _velocity := Vector3.ZERO
var _loose_time := 0.0
var _lock := 0.0
var _phys: Phys


func _init(p: Phys, vault_pos: Vector3, bank_pos: Vector3) -> void:
	_phys = p
	pos = vault_pos
	bank = bank_pos


func event(kind: String) -> Dictionary:
	return {"gem": kind, "team": owner, "at": Snapshot.v3(pos)}


func target(a: Actor) -> Vector3:
	return bank if carrier == a or stage == "bank" else pos


func _floor(p: Vector3) -> Vector3:
	var start := p + Vector3.UP * 0.6
	var d := _phys.ray_dist(start, Vector3.DOWN, 60, true)
	return start + Vector3.DOWN * d if d != INF else p


func settle() -> void:
	bank = _floor(bank)
	if stage == "bank":
		pos = bank
	elif stage == "vault" or (stage == "loose" and _velocity == Vector3.ZERO):
		pos = _floor(pos)


func release(a: Actor, drop := false) -> void:
	if a == null or carrier != a:
		return
	stage = "loose"
	carrier = null
	pos = a.eye_pos()
	if not a.alive or drop:
		_velocity = Vector3.DOWN
		_lock = 1.0 if a.alive else 0.0
	else:
		_velocity = U.yaw_fwd(a.yaw) * 14 + Vector3.UP * (5 + 7 * sin(a.pitch))
		_lock = 0.42
	_loose_time = 0


func _near(a: Actor, p: Vector3, radius: float) -> bool:
	if not a.alive or a.team < 0 or absf(a.pos.y - p.y) > 2.4 or a.pos.distance_to(p) > radius:
		return false
	var delta := p + Vector3.UP - a.eye_pos()
	return delta.length() < 0.1 or _phys.ray_dist(a.eye_pos(), delta.normalized(), delta.length(), true) == INF


func _channel(dt: float, actors: Array) -> void:
	var team := -1
	contested = false
	for a in actors:
		if _near(a, pos, RADIUS):
			if team >= 0 and team != a.team:
				contested = true
				break
			team = a.team
	if contested or team == owner:
		team = -1
	if challenger != team:
		challenger = team
		progress = 0
	if team < 0:
		return
	progress += dt
	if progress < (OPEN if stage == "vault" else STEAL):
		return
	if stage == "vault":
		stage = "loose"
	else:
		owner = team
	progress = 0
	challenger = -1


## Return the scoring team once. Match rotates the sites after each payout.
func tick(dt: float, actors: Array) -> int:
	match stage:
		"vault":
			_channel(dt, actors)
		"loose":
			_loose_time += dt
			_lock -= dt
			if _velocity != Vector3.ZERO:
				_velocity.y -= 22 * dt
				var step := _velocity * dt
				var hit := _phys.ray_dist(pos, step.normalized(), step.length() + 0.2, true)
				if hit == INF:
					pos += step
				else:
					pos = _floor(pos)
					_velocity = Vector3.ZERO
			if _lock <= 0:
				for a in actors:
					if _near(a, pos, 2.7):
						carrier = a
						stage = "carry"
						_velocity = Vector3.ZERO
						break
		"carry":
			if not carrier.alive or not actors.has(carrier):
				release(carrier)
			else:
				pos = carrier.pos
				if _near(carrier, bank, RADIUS):
					owner = carrier.team
					stage = "bank"
					carrier = null
					pos = bank
		"bank":
			_channel(dt, actors)
			remaining -= dt
			if remaining <= 0:
				return owner
	return -1


func stranded() -> bool:
	return stage == "loose" and _loose_time > 30


func pack(actors: Array) -> Array:
	return [stage, Snapshot.v3(pos), Snapshot.v3(bank), actors.find(carrier), owner, challenger,
		Snapshot.r2(progress), Snapshot.r2(remaining), contested]


func unpack(data: Array, actors: Array) -> void:
	stage = data[0]
	pos = Snapshot.vec(data[1])
	bank = Snapshot.vec(data[2])
	var seat := int(data[3])
	carrier = actors[seat] if seat >= 0 and seat < actors.size() else null
	owner = int(data[4])
	challenger = int(data[5])
	progress = data[6]
	remaining = data[7]
	contested = data[8]
