extends RefCounted
## The deck is the local physics frame. The horizon, gates and contrails move
## relative to it so the player can walk, jump, aim and reload normally.
const ORIGIN := Vector3(310,68,0)
const NAMES := ["Thread the cloud banks","Run the blockade","Line up for the market"]
const CALLS := ["Panic|Walk left and right on deck to steer. Fly through the teal rings.","Snap|Fighters above the clouds. I’ll watch our tail. Take the ones in front.","Dina-Mite|You’re on my radar. Follow the lights down to the rug."]
var scenery: Node3D
var ring: Node3D
var shift := 0.0
var lane := 0.0
var approach := 0.0
var passed := 0
var strikes := 0
var stage := 0
var speed := 0.0
var course := []
var streaks := []
var deck: Node3D
var previous := 0
var leg := 0
var rng := RandomNumberGenerator.new()

func _init(w,root: Node3D,part: int) -> void:
	stage=part
	rng.seed=240+stage
	speed=[10.0,12.0,14.0][stage]
	scenery=w.group(ORIGIN,root)
	w.skiff(ORIGIN-Vector3.UP*1.45)
	deck=w.ship
	deck.reparent(root)
	# Keep the mast behind the gunner.
	deck.rotation.y=PI
	for i in range(w.hull.size()-2,w.hull.size()): w.hull[i].position.z=-4.4
	for side in [-1,1]:
		w.block(Vector3(2.34*side,1.91,0),Vector3(0.12,0.16,9.0),w.brass,deck)
		for z in [-4,-2,0,2,4]:
			w.block(Vector3(2.34*side,1.66,z),Vector3(0.12,0.52,0.12),w.steel,deck)
		w.block(Vector3(2.36*side,1.98,0),Vector3(0.05,0.03,8.9),w.beacon,deck)
	# The rails and deck are removed with this stage, including on retry.
	var body := StaticBody3D.new()
	body.collision_layer=Phys.WORLD
	root.add_child(body)
	for entry in [[Vector3(0,-0.25,0),Vector3(5,0.5,9.6)],[Vector3(-2.6,1.6,0),Vector3(0.2,4,10)],[Vector3(2.6,1.6,0),Vector3(0.2,4,10)],[Vector3(0,1.6,-4.8),Vector3(5,4,0.2)],[Vector3(0,1.6,4.8),Vector3(5,4,0.2)]]:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size=entry[1]
		shape.shape=box
		body.add_child(shape)
		shape.position=ORIGIN+entry[0]
	# Sky and low carpet haze are independent of the enclosing Bedroom walls.
	var sky := ShaderMaterial.new()
	sky.shader=preload("res://scripts/story/flight.gdshader")
	sky.set_shader_parameter("sunset",float(stage)*0.45)
	w.mesh(Geo.sphere(148,42,24),sky,Vector3.ZERO,scenery)
	var cloud := Mats.std("#e9d7bd" if part==2 else "#d0dae2",0.97)
	var cotton := Real.mat("polar_fleece",{"tint":"#b2c8d4","scale":5})
	for i in 54:
		var body_ = w.group(Vector3(rng.randf_range(-72,72),rng.randf_range(-24,-11),rng.randf_range(-104,9)),scenery)
		for j in 5:
			var p := Vector3(rng.randf_range(-7,7),rng.randf_range(-2,2),rng.randf_range(-6,6))
			w.mesh(Geo.sphere(1,10,7),cloud if j%2 else cotton,p,body_).scale=Vector3(9,4,8)*rng.randf_range(0.62,1.52)
		Merge.flatten_by_material(body_)
		course.append(body_)
	for i in 34:
		var p := Vector3(rng.randf_range(8,24)*(-1 if i%2 else 1),rng.randf_range(-4,16),rng.randf_range(-96,4))
		streaks.append(w.block(p,Vector3(0.04,0.04,rng.randf_range(0.8,4.2)),w.beacon,scenery))
	ring=w.group(Vector3.ZERO,scenery)
	for radius in [5.2,5.7]:
		w.mesh(Geo.torus(radius,0.16,6,64),w.beacon if radius<5.5 else w.steel,Vector3.ZERO,ring)
	for i in 12:
		var a := i*TAU/12
		w.block(Vector3(cos(a),sin(a),0)*5.5,Vector3(1.3,0.42,0.54),w.brass,ring).rotation.z=a
	Merge.flatten_by_material(ring)
	next_gate()

func next_gate() -> void:
	approach=0
	lane=[-10,0,10,0,10,-10,0,-10,10][(leg+stage*2)%9]
	leg+=1

func tick(f,s,dt: float,use: bool) -> bool:
	var a: Actor=s.actor
	if a.pos.y<ORIGIN.y-1: a.teleport(ORIGIN+Vector3.UP)
	if use: f.power()
	f.elapsed+=dt
	f.cooldown-=dt
	f.pulse-=dt
	f.until_spawn-=dt
	f.until_impact-=dt
	if f.until_spawn<=0 and f.units.size()<3:
		f.spawn("drone")
		f.until_spawn=9.0-stage*2
	if stage>0 and f.until_impact<=0:
		f.attack(a.pos+Vector3(-6,8,-16),false)
		f.until_impact=6.0-stage
	f.move_units(dt)
	f.impacts(dt)
	var wanted := clampf((a.pos.x-ORIGIN.x)*6.1,-12,12)
	shift=move_toward(shift,wanted,dt*4.6)
	scenery.position.x=ORIGIN.x-shift
	if not Settings.get_v("reducedMotion"):
		scenery.rotation.z=lerpf(scenery.rotation.z,(wanted-shift)*0.006,clampf(dt*2,0,1))
	for cloud in course:
		cloud.position.z+=dt*speed
		if cloud.position.z>14: cloud.position.z-=119
	for trail in streaks:
		trail.position.z+=dt*speed*1.7
		if trail.position.z>6: trail.position.z-=100
	approach+=dt
	ring.position=Vector3(lane,1.7,-(10-approach)*speed*0.77)
	if approach>=10:
		if absf(lane-shift)<5.2:
			passed+=1
			s.g.audio.countdown(true)
			a.health=minf(a.max_health,a.health+18)
		else:
			strikes+=1
			s.g.player.add_trauma(0.33)
			s.say("Snap|We missed that marker. I’ll find another approach.",2)
		next_gate()
	f.progress=f.duration*passed/12.0
	s.goal.text=NAMES[stage]+"    %d / 12"%passed
	var direction := "Steady" if absf(lane-shift)<5.2 else ("← Move left" if lane<shift else "Move right →")
	s.hint.text="%s   /   Gate in %.1f s   /   %d fighters" % [direction,10-approach,f.units.size()]
	return passed>=12 and a.alive
