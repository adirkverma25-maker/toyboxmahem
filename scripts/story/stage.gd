extends Node3D
## Reusable miniature sets. Colliders live under the set and leave with it.
var cast := {}
var target := Node3D.new()
var scrap := Node3D.new()
var stamp: Label3D
var props := Node3D.new()
var wheel := Node3D.new()
var bubbles := []
var foam := Node3D.new()
var pads := []
var shoe := Node3D.new()
var carton := Node3D.new()
var parcel_label: Label3D
var fringe := Node3D.new()
var floor_body := StaticBody3D.new()
var ink := "#262042"
var gold := "#ffba21"
var mint := "#02cfaf"

func block(p: Vector3, size: Vector3, color: String, solid := false, parent: Node3D = null) -> MeshInstance3D:
	var mesh := Geo.rounded_box(size.x, size.y, size.z, 2, minf(size[size.min_axis_index()] * 0.3, 0.13)).mesh_instance(Mats.plastic(color), p)
	(parent if parent else self).add_child(mesh)
	if solid:
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = size
		floor_body.add_child(shape)
		shape.position = p
	return mesh

func sign_at(s: String, p: Vector3, scale_px: float, parent: Node3D = null) -> Label3D:
	var label := Label3D.new()
	(parent if parent else self).add_child(label)
	label.position = p
	label.font = UI.DISPLAY
	label.text = s
	label.font_size = 72
	label.pixel_size = scale_px
	label.outline_size = 12
	label.modulate = UI.SUN
	return label

func build(episode: int, beat: int, wall: bool) -> void:
	add_child(floor_body)
	floor_body.set_meta("mat","plastic")
	add_child(props)
	add_child(wheel)
	add_child(foam)
	add_child(fringe)
	add_child(shoe)
	shoe.hide()
	if episode < 2:
		build_props(episode,beat)
	var width := 8 if wall else 16
	var palettes := [["#5a397f","#664798"],["#166e83","#1a8494"],["#bc6941","#de9368"],["#186980","#227d92"],["#734338","#955539"],["#6a4147","#855551"],["#282042","#483777"]]
	if episode == 1:
		palettes[1] = [["#166e83","#1a8494"],["#843654","#af465d"],["#a5603c","#c7854b"],["#372655","#543574"]][beat]
	block(Vector3(0,-0.4,0), Vector3(width,0.8,21), ink, true)
	for i in 10:
		block(Vector3(0,-0.035,9-i*2), Vector3(width-0.5,0.1,1.94), palettes[episode][i%2])
		for side in [-1,1]:
			block(Vector3(side*(width/2.0-0.65),0.03,9-i*2), Vector3(0.35,0.06,1.3), gold if i % 2 else mint)
	for side in [-1,1]:
		var x: float = side*(width/2.0-0.1)
		block(Vector3(x,0.38,0), Vector3(0.24,0.76,21), mint, true)
		if wall:
			block(Vector3(x,3,0), Vector3(0.3,6,21), "#9b5147", true)
			for z in range(-9,11,3):
				block(Vector3(x-side*0.18,3,z), Vector3(0.45,6,0.45), "#ffc17a")
				block(Vector3(x-side*0.2,4.1,z), Vector3(0.15,0.18,3.1), gold)
	if wall:
		block(Vector3(0,6,0),Vector3(8,0.3,21),ink,true)
		for j in 13:
			block(Vector3((j-6)*0.55,2.75,-6.4),Vector3(0.47,5.4,0.08),gold if j%2 else "#d34767",false,fringe)
		for j in 3:
			var x := 2.5 if j%2 else -2.5
			block(Vector3(x,0.85,3-j*3), Vector3(2.8,1.7,1), "#e88c48",true,props)
	block(Vector3(0,2.45,-10), Vector3(width,5,0.45),ink,true)
	block(Vector3(0,4.82,-9.7), Vector3(width,0.14,0.12),mint)
	if episode < 2:
		sign_at("ON AIR    /    01" if episode == 0 else ("FILM RETURN" if wall else "THE CHEAP SEATS"),Vector3(0,3.8,-9.68),0.011)
	for j in 9:
		block(Vector3(j-4,3,-9.68),Vector3(0.42,0.18,0.14), gold if j%3 else mint)
	for j in 3:
		var x := (j-1)*2.8
		block(Vector3(x,1,-9.38),Vector3(2.65,2,0.6),"#ba6c42")
		block(Vector3(x,1,-9.02),Vector3(0.45,2,0.08),"#f8c57c")
		sign_at("%02d" % (j+1),Vector3(x,1.2,-8.9),0.012)
	add_child(carton)
	block(Vector3(0,0.42,0), Vector3(1.8,0.83,1.42), "#db813f",false,carton)
	block(Vector3(0,0.45,0.73), Vector3(0.34,0.9,0.06), "#ffe6a2",false,carton)
	parcel_label = sign_at("THIS SIDE UP",Vector3(0,0.43,0.8),0.003,carton)
	carton.position = Vector3(3,0,-6)
	for id in ["player","boltBuddy","princessPanic"]:
		var rig := ToyRig.new(Chars.CHARACTERS[id])
		add_child(rig)
		cast[id] = rig
		rig.rotation.y = 0
		rig.arm_r.rotation.x = -1.1
	cast.player.position = Vector3(-1.7,0,0)
	cast.princessPanic.position = Vector3(1.6,0,0)
	cast.boltBuddy.position = Vector3.ZERO
	cast.boltBuddy.visible = episode == 0
	add_child(target)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.69
	torus.outer_radius = 0.88
	ring.mesh = torus
	ring.rotation.x = PI/2
	ring.material_override = Mats.plastic(gold,{"emissive":gold,"emissive_intensity":0.5})
	target.add_child(ring)
	block(Vector3.ZERO,Vector3(1.2,1.2,0.18),ink,false,target).rotation.z = PI/4
	stamp = sign_at("1",Vector3(0,0,0.14),0.011,target)
	add_child(scrap)
	scrap.position = Vector3(-3,1.2,4)
	block(Vector3.ZERO,Vector3(0.88,1.1,0.08),"#fff2ba",false,scrap)
	sign_at("?", Vector3(0,0,0.08),0.01,scrap)
	for x in [-3,3]:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color("#ffd5a5" if x < 0 else "#99ecff")
		lamp.omni_range = 14
		lamp.light_energy = 6
		lamp.position = Vector3(x,4,2)
		add_child(lamp)

func build_props(episode: int, beat: int) -> void:
	if episode == 0:
		block(Vector3(0,0.12,0),Vector3(1.4,0.22,2.3),"#e94670",false,shoe)
		block(Vector3(0,0.38,0.68),Vector3(1.4,0.7,1.1),"#ff7997",false,shoe)
		block(Vector3(0,0.68,0.2),Vector3(1.45,0.2,0.3),"#ffeadd",false,shoe)
		if beat == 0:
			for p in [Vector3(-3,1.6,-4),Vector3(3,1.6,-4),Vector3(0,1.8,-7)]:
				var paddle := Node3D.new()
				props.add_child(paddle)
				paddle.position = p-Vector3(0,0,0.25)
				block(Vector3.ZERO,Vector3(1.92,1.92,0.26),mint,false,paddle)
				block(Vector3(0,-1,0),Vector3(0.2,1.8,0.16),gold,false,paddle)
				pads.append(paddle)
			for x in [-1.9,1.9]:
				block(Vector3(x,1.8,0),Vector3(0.26,3.6,0.26),"#e94670",false,props)
			block(Vector3(0,3.6,0),Vector3(4,0.35,0.4),gold,false,props)
		else:
			for side in [-1,1]:
				var cloud := Node3D.new()
				props.add_child(cloud)
				bubbles.append(cloud)
				for i in 12:
					var ball := MeshInstance3D.new()
					ball.mesh = SphereMesh.new()
					ball.material_override = Mats.translucent("#79ddff" if i%2 else "#ff95dc",0.6)
					cloud.add_child(ball)
					ball.position = Vector3(side*(0.52+i%4),0.6+floori(i/4.0),-1.65)
					ball.scale = Vector3.ONE*1.15
	elif beat == 0:
		wheel.position = Vector3(-3,2,-6.4)
		for i in 8:
			var angle := i*TAU/8
			var p := Vector3(cos(angle),sin(angle),0)*1.4
			block(p,Vector3(0.8,0.95,0.25),gold if i%2 else "#ff5371",false,wheel).rotation.z = angle
		for i in 16:
			block(Vector3(1.4,0.07,7-i*0.9), Vector3(0.9 if i%4==0 else 0.46,0.05,0.07), gold)
	elif beat == 1:
		block(Vector3(0,1.4,-7),Vector3(10,2.8,1.4),"#b26442")
		block(Vector3(0,1.4,-6.25),Vector3(9.4,2.3,0.07),"#ffd699")
		block(Vector3(0,1.4,-6.15),Vector3(3,0.42,0.19),ink)
	elif beat == 2:
		for i in 6:
			block(Vector3(-4+i*0.75,1.5,-5),Vector3(0.23,3,0.23),gold)
			block(Vector3(-3.5+(i%3)*1.3,0.55+floori(i/3.0),-4.3),Vector3(1.29,1.1,1),"#cfecff",false,foam)
	else:
		for i in 22:
			block(Vector3(-0.57 if i%2 else 0.57,0.065,8-i*0.8),Vector3(0.2,0.04,0.34),"#fff4cd")
