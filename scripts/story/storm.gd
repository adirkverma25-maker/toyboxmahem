extends RefCounted
## Telegraph landing sites and resolve impacts independently of camera frame rate.
var rocks := []
var next := 0.0
var world
var game
var ride: Node3D
var fallen := 0
var crash := false
var airborne := false
var edge: Node3D

func _init(g,w) -> void:
	game = g
	world = w

func shower(dt: float, active: bool) -> void:
	next -= dt
	if next <= 0:
		next = 0.54 if active else 0.23
		var p := Vector3(world.rng.randf_range(-27,27),0.15,world.rng.randf_range(-28,27))
		if active and world.rng.randf() < 0.27:
			p = game.player.actor.pos
		var start := p+Vector3(-19,43,-12)
		var node: Node3D = world.group(start)
		world.mesh(Geo.sphere(0.68,10,7),world.ember,Vector3.ZERO,node)
		var tail: MeshInstance3D = world.mesh(Geo.cone(0.53,10,10),world.ember,Vector3.ZERO,node)
		tail.position = (start-p).normalized()*4.9
		tail.quaternion = Quaternion(Vector3.UP,tail.position.normalized())
		var ring: MeshInstance3D = world.mesh(Geo.torus(2.65,0.045,5,42),world.ember,p+Vector3.UP*0.07)
		ring.rotation.x = PI/2
		rocks.append({"node":node,"ring":ring,"start":start,"end":p,"age":0.0})
	for r in rocks.duplicate():
		r.age += dt
		var t := clampf(r.age/1.65,0,1)
		r.node.position = r.start.lerp(r.end,t*t)
		r.ring.scale = Vector3.ONE*(1.1-0.2*sin(t*24))
		if t < 1:
			continue
		game.fx.explosion(r.end,Vector3.UP,["#ff9a31","#721a12","#ffd899"],false)
		game.audio.impact("metal",r.end,0.85)
		if active:
			game.arena_events._blast(r.end,3.25,24,0)
		r.node.queue_free()
		r.ring.queue_free()
		rocks.erase(r)

func rescue() -> void:
	ride = world.car(Vector3(0,0,8))
	world.person("princessPanic",Vector3(-0.62,0.72,0),ride).rotation.y = 0
	var passenger: ToyRig = world.person("player",Vector3(0.62,0.72,0),ride)
	passenger.hide()
	passenger.rotation.y = 0
	world.lamp(Vector3(0,4,-1),"#ffc08b",10,4,ride)
	edge = world.group(Vector3(0,0,35))
	world.lamp(Vector3(3,-115,64),"#ffad63",21,12)
	world.lamp(Vector3(-6,-116,59),"#6ae3ef",19,8)
	world.block(Vector3(0,-1.6,0),Vector3(72,3,2),world.wood,edge)
	for side in [-1,1]:
		world.block(Vector3(14*side,-62,0),Vector3(4,124,4),world.wood,edge)
	world.block(Vector3(0,-123.3,13),Vector3(150,2,170),Real.mat("knitted_fleece",{"tint":"#425744"}),edge)
	for i in 85:
		var x: float = world.rng.randf_range(-26,26)
		var z: float = world.rng.randf_range(5,50)
		if absf(x)<4: continue
		world.mesh(Geo.cone(1.7,world.rng.randf_range(9,23),9),Mats.plastic("#21473a"),Vector3(x,-119,z),edge)
	Merge.flatten_by_material(edge)

func film(time: float, dt: float) -> String:
	var cam: Camera3D = game.r.camera
	if time < 8:
		shower(dt,false)
	while fallen < 5 and time > 0.45+fallen*0.83:
		var key: String = ArenaToyCity.BUILDINGS.keys()[fallen]
		game.destruction.collapse(key,0)
		fallen += 1
	var eye: Vector3
	var focus: Vector3
	var text := ""
	if time < 4.8:
		eye = Vector3(23-time*4,24,27)
		focus = Vector3(0,3,-4)
		text = "Panic|Get to the south road! The whole table is going!"
	elif time < 8:
		ride.position.z = lerpf(8,18,smoothstep(4.8,7.2,time))
		ride.rotation.y = PI
		eye = ride.position+Vector3(3.4,2.4,3.8)
		focus = ride.position+Vector3.UP*1.5
		text = "Panic|Get in. No, the other side!"
	else:
		world.cast.player.show()
		var run := clampf((time-8)/3.0,0,1)
		var air := maxf(time-11,0)
		var drop := minf(121.8,1.51*air*air)
		ride.position = Vector3(0,-drop,18+18*run*run+air*3)
		ride.rotation = Vector3(air*0.73,PI+air*0.46,air*0.34)
		var offset := Vector3(5,3,-6)
		if air > 0:
			if not airborne:
				game.audio.punch(true,ride.global_position)
				airborne = true
			offset = Vector3(cos(air*0.75)*7,3+sin(air)*3,7+air)
			if air > 3 and air < 6:
				offset = ride.basis * Vector3(3.9,2.5,-3.4)
			if air < 2.8:
				text = "You|Panic. There’s no road."
			elif air < 5.5:
				text = "Panic|Hold on to my hand!"
			if drop >= 121.8:
				if not crash:
					crash = true
					game.fx.explosion(ride.position,Vector3.UP,["#e46c28","#fff4ac","#5b4c3a"],false)
					game.audio.collapse_land(ride.position)
				ride.rotation = Vector3(-0.16,-0.48,0.42)
				ride.position.z = 63
				offset = Vector3(5,2.5,5)
		eye = ride.position + offset
		focus = ride.position + Vector3.UP
	cam.global_position = eye
	cam.look_at(focus)
	return text
