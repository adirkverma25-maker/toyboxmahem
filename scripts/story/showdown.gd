extends RefCounted
## Each mechanism advertises its danger zone before contact. Its target is
## exposed during recovery. The previous step remains latched across cycles.
var kind: String
var body := Node3D.new()
var part := Node3D.new()
var warning := Node3D.new()
var readout: Label3D
var clock := 0.0
var duration := 0.0
var contact := 0.0
var lane := 0.0
var vulnerable := false
var struck := false
var last_beat := -1
var stage

func _init(set_node, type: String) -> void:
	stage = set_node
	kind = type
	stage.add_child(body)
	body.add_child(part)
	stage.add_child(warning)
	body.position = Vector3(0,2.4,-8.25)
	readout = stage.sign_at("",Vector3(0,2.9,0.25),0.008,body)
	match kind:
		"clap":
			contact = 2.6
			stage.block(Vector3.ZERO,Vector3(9.4,2.45,0.6),"#110f22",false,body)
			for i in 12:
				stage.block(Vector3((i-5.5)*0.75,-0.4,0),Vector3(0.72,0.78,0.67),"#fff6cd" if i%2 else "#24213d",false,part)
			for x in [-3,3]:
				stage.block(Vector3(x,-0.26,0.5),Vector3(1.6,1.3,0.6),"#fd4668",false,body)
		"ram":
			contact = 3.2
			for i in 16:
				var a := TAU*i/16
				stage.block(Vector3(sin(a),cos(a),0)*2.1,Vector3(0.86,0.52,0.48),stage.gold,false,part).rotation.z=-a
			stage.block(Vector3.ZERO,Vector3(2.6,2.6,1.3),"#aa5326",false,body)
			for x in [-1.6,1.6]:
				stage.block(Vector3(x,0,0.1),Vector3(0.46,1.9,1.8),"#ffe198",false,body)
		"drum":
			contact = 3.0
			var drum := Geo.cylinder(1.9,1.9,6,24).mesh_instance(Mats.plastic("#191537"))
			drum.rotation.z = PI/2
			part.add_child(drum)
			for i in 12:
				var a := TAU*i/12
				stage.block(Vector3(0,sin(a),cos(a))*1.91,Vector3(6.1,0.16,0.18),stage.gold if i%3==0 else stage.mint,false,part).rotation.x=-a
	duration = contact + 3.2
	for x in [-0.5,0,0.5]:
		var strip = stage.block(Vector3(x*3,0.2,0),Vector3(0.92,0.055,18),"#ee2445",false,warning)
		strip.material_override = Mats.glow("#ff264a",1.25)
	for x in [-0.57,0.57]:
		stage.block(Vector3(x,0.18,2.05),Vector3(0.36,0.48,0.21),stage.gold,false,body)

func tick(dt: float, g, actor: Actor, objective: String) -> void:
	if clock == 0:
		var local: Vector3 = actor.pos-stage.position
		lane = clampf(local.x if kind != "drum" else local.z,-6,6)
		warning.rotation.y = PI/2 if kind == "drum" else 0.0
		warning.position = Vector3(0,0,lane) if kind == "drum" else Vector3(lane,0,0)
	clock += dt
	var remaining := contact-clock
	var beat := int(clock/(contact/5.0))
	if remaining > 0 and beat != last_beat:
		last_beat = beat
		g.audio.impact("metal",body.global_position,0.75)
	match kind:
		"clap":
			# Two false closes, then a snap across the marked lane.
			part.position.y = 1.7 + 0.9*absf(cos(clock*PI*2.5/contact)) if remaining > 0 else 1.22
			part.rotation.z = 0.12 if remaining > 0 else 0.0
		"ram":
			part.rotation.z = TAU*minf(clock/contact,1.0)
			body.position.z = -8.25 + 4.0*maxf(0,1-absf(remaining)*2.7)
		"drum":
			part.rotation.x = TAU*smoothstep(0,contact,clock)
	warning.visible = remaining > 0
	vulnerable = remaining <= -0.25
	if remaining <= 0 and not struck:
		struck = true
		g.audio.punch(true,actor.pos)
		var here: Vector3 = actor.pos-stage.position
		if absf((here.z if kind == "drum" else here.x)-lane) < 2 and actor.hide_until <= g.time:
			g.combat.apply_damage(actor,null,34.0,false,actor.chest_pos(),"block",Vector3.DOWN)
	var cue := {"clap":"CLAP","ram":"STAMP","drum":"ROTATE"}[kind] as String
	if vulnerable:
		cue = "OPEN   /   %0.1f" % (duration-clock)
	else:
		cue += "   /   %d" % maxi(1,5-beat)
	readout.text = cue
	stage.target.visible = vulnerable or objective not in ["charge","shot"]
	if clock >= duration:
		clock = 0
		last_beat = -1
		struck = false
		vulnerable = false
