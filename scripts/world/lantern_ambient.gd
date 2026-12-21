extends Node3D
## A single draw call for drifting petals and one for the fountain spray.
var ambience_on := false
var audio
var reduced := false
var clock := 0.0
var next_bird := 4.0
var petals: MultiMesh
var spray: MultiMesh

func group(count: int,size: Vector3,color: String) -> MultiMesh:
	var node := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.instance_count=count
	mm.mesh=Geo.icosahedron(1,0).scale(size.x,size.y,size.z).to_mesh(Mats.std(color,.45))
	node.multimesh=mm
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return mm

func _init(aud) -> void:
	audio=aud
	petals=group(320,Vector3(.075,.018,.043),"#ffaccc")
	spray=group(84,Vector3(.045,.065,.045),"#aaf4ff")

func update(dt: float,_actors := [],_hurt := Callable(),listener := Vector3.ZERO) -> void:
	if ambience_on and audio:
		next_bird-=dt
		if next_bird<=0:
			next_bird=7
			audio.bird(listener+Vector3(8,7,9))
	if reduced and clock>0: return
	clock+=dt
	for i in petals.instance_count:
		var t := clock+i*8.21
		var p := Vector3(fposmod(i*17.46+clock*.6+sin(t),58)-29,12-fposmod(i*.63+clock*.84,12),sin(i*7.91)*27+cos(t))
		petals.set_instance_transform(i,Transform3D(Basis.from_euler(Vector3(t,t*.4,0)),p))
	for i in spray.instance_count:
		var t := fmod(i*.137+clock*.85,1)
		var p := Vector3(sin(i*7.6)*t*2,2.95+4.2*t-6.6*t*t,cos(i*7.6)*t*2)
		spray.set_instance_transform(i,Transform3D(Basis(),p))

func block_drop(_nav=null,_count:=8,_spots=null) -> Array: return []
func clear_blocks() -> void: pass
func start_sounds() -> void: ambience_on=true
func stop_sounds() -> void: ambience_on=false
func set_reduced_motion(value: bool) -> void: reduced=value
