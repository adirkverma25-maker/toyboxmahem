extends Node

var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ",message)

func _ready() -> void:
	var world := Phys.new()
	add_child(world)
	world.box(Vector3(0,-1,0),Vector3(80,1,80),"wood")
	var a := Actor.new({"name":"Runner"},true,world)
	await get_tree().physics_frame
	await get_tree().physics_frame
	for role in ["light","medium","heavy"]:
		for fps in [30,60,120]:
			var dt: float = 1.0 / fps
			var it := Actor.Intent.new()
			a.set_class(role)
			a.spawn(Vector3.UP*.05,0,0)
			it.sprint=true
			it.wish=Vector3.FORWARD
			for i in fps: a.move(it,dt,i*dt)
			check(is_equal_approx(a.speed,Cfg.MOVE.walkSpeed*Cfg.MOVE.sprintMult*a.class_speed),role+" top speed")
			it.crouch=true
			it.crouch_pressed=true
			a.move(it,dt,1.0)
			check(a.sliding,role+" sprint into slide")
			it.crouch_pressed=false
			it.wish=Vector3.BACK
			for i in int(fps*.4): a.move(it,dt,1+(i+1)*dt)
			check(not a.sliding,role+" brake early")
			it.clear()
			it.jump=true
			a.move(it,dt,1.5)
			check(a.vel.y>0 and not a.grounded,role+" jump after slide")
			it.jump=false
			var buffered := false
			var repeated := false
			for i in fps:
				it.jump=not buffered and a.vel.y < -4 and a.pos.y < .55
				if it.jump: buffered=true
				a.move(it,dt,1.5+(i+1)*dt)
				if buffered and a.vel.y>0:
					repeated=true
					break
			check(repeated,role+" buffered jump at "+str(fps))
	a.dispose()
	print("[movement] failures=",failures)
	get_tree().quit(failures)
