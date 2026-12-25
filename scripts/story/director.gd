extends RefCounted
## Cutscenes made of shots, played in the middle of a chapter. A shot is a dictionary:
##   t      seconds                     from, to   camera path          at, at2   what it looks at, start and end
##   fov    lens (52)                   say        "Name|line"          keep      leave the last shot's cast standing
##   cast   [[toy id, position, look at]]          walk  {toy id: where it walks to}
##   army   [[count, place of the first rank, columns, walk]]            the Recall, in step
##   prop   [[sheet, model, position, yaw, moves to]]
##   do     [[second, "boom", position, size], [second, "fall", struct, level], [second, "shake", amount],
##           [second, "flash"], [second, "pop", toy id], [second, "sound", name]]
## Jump skips the film. Everything it breaks stays broken, watched or skipped.
const Camp = preload("res://scripts/story/campaign.gd")
var r
var on := false
var shots := []
var i := 0
var t := 0.0
var then := Callable()
var stage := []
var cast := {}
var walkers := []
var movers := []
var cues := []
var hidden := []
var seen := {}

func _init(runner) -> void:
	r=runner

func play(list: Array, after: Callable) -> void:
	shots=list
	then=after
	on=true
	i=0
	hidden.clear()
	for id in r.world.cast: hide(r.world.cast[id])
	for h in r.hub_people: hide(h.rig)
	for al in r.allies: hide(al.rig)
	r.g.hud.show_hud(false)
	r.g.r.set_viewmodel_visible(false)
	r.heading.get_parent().get_parent().hide()
	r.field_bar.hide()
	r.point.hide()
	for b in r.bars: b.show()
	for bc in r.g.beacons.values(): bc.node.visible=false
	for bot in r.g.bots:
		if bot.actor.alive and bot.actor.model: hide(bot.actor.model)
	open()

func hide(n) -> void:
	if is_instance_valid(n) and n.visible:
		n.hide()
		hidden.append(n)

func strike_set() -> void:
	for n in stage: if is_instance_valid(n): n.queue_free()
	stage.clear()
	cast.clear()
	walkers.clear()
	movers.clear()

func toy(id: String, p: Vector3, look: Vector3) -> ToyRig:
	var recall := id.begins_with("recall:")
	var base := id.trim_prefix("recall:")
	var rig := ToyRig.new(Camp.recall_def(base) if recall else Chars.CHARACTERS[base])
	if recall: Camp.uniform(rig,base)
	r.world.add_child(rig)
	r.world.animators.append(rig)
	rig.position=Vector3(p.x,r.brood.floor_y(p) if p.y<6 else p.y,p.z)
	var d := look-rig.position
	rig.rotation.y=atan2(d.x,d.z)
	rig.set_meta("face_at",look)
	rig.set_meta("face_until",INF)
	stage.append(rig)
	return rig

func open() -> void:
	t=0.0
	var s: Dictionary=shots[i]
	if not s.get("keep",false): strike_set()
	for c in s.get("cast",[]): cast[c[0]]=toy(c[0],c[1],c[2])
	for a in s.get("army",[]):
		var step: Vector3=a[3]
		var fwd := step.normalized() if step.length()>0.01 else Vector3.BACK
		var side := fwd.cross(Vector3.UP)
		for n in int(a[0]):
			var p: Vector3=a[1]+side*((n%int(a[2]))-(int(a[2])-1)*0.5)*1.5-fwd*float(n/int(a[2]))*1.7
			var rig := toy("recall:"+Camp.RANKS[(n*5)%Camp.RANKS.size()],p,p+fwd*50)
			if step.length()>0.01: walkers.append([rig,rig.position+step,step.length()/maxf(0.1,float(s.t))])
	for q in s.get("prop",[]):
		var n := StoryProps.put(r.world,q[0],q[1],q[2],q[3] if q.size()>3 else 0.0)
		stage.append(n)
		if q.size()>4: movers.append([n,q[2],q[4],float(s.t)])
	var walk: Dictionary=s.get("walk",{})
	for id in walk:
		if cast.has(id): walkers.append([cast[id],walk[id],cast[id].position.distance_to(walk[id])/maxf(0.1,float(s.t))])
	cues=s.get("do",[]).duplicate()
	r.say(s.get("say",""),float(s.t)+0.2)
	aim()

func aim() -> void:
	var s: Dictionary=shots[i]
	var k := smoothstep(0.0,1.0,clampf(t/float(s.t),0,1))
	var cam: Camera3D=r.g.r.camera
	var from: Vector3=s.from.lerp(s.get("to",s.from),k)
	var at: Vector3=s.at.lerp(s.get("at2",s.at),k)
	if from.distance_to(at)<0.1: return
	cam.global_position=from+shiver()
	cam.look_at(at)
	cam.fov=float(s.get("fov",52))

var shake := 0.0
func shiver() -> Vector3:
	if shake<0.01: return Vector3.ZERO
	return Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))*shake*0.16

func tick(dt: float) -> void:
	if r.g.input.act_pressed("jump"): dt=9999.0
	r.g.r.set_viewmodel_visible(false)  # the game shows it again every frame
	for a in r.g.actors: if a.model and not a.is_player: a.model.hide()
	t+=dt
	shake=maxf(0.0,shake-minf(dt,1.0)*1.4)
	while on:
		var s: Dictionary=shots[i]
		for c in cues.duplicate():
			if t>=float(c[0]):
				cues.erase(c)
				cue(c,dt>100.0)
		for w in walkers:
			if not is_instance_valid(w[0]): continue
			var p: Vector3=w[0].position
			var q: Vector3=p.move_toward(Vector3(w[1].x,p.y,w[1].z),float(w[2])*minf(dt,5.0))
			q.y=r.brood.floor_y(q)
			w[0].set_meta("pace",float(w[2])*1.4 if p.distance_to(q)>0.0001 else 0.0)
			if p.distance_to(q)>0.001: w[0].set_meta("face_at",q+(q-p).normalized()*20)
			w[0].position=q
		for m in movers:
			if is_instance_valid(m[0]): m[0].position=m[1].lerp(m[2],clampf(t/m[3],0,1))
		if t<float(s.t):
			aim()
			return
		t-=float(s.t)
		if i+1>=shots.size():
			finish()
			return
		var left := t
		i+=1
		open()
		t=left

func cue(c: Array, quiet: bool) -> void:
	var g=r.g
	match c[1]:
		"boom":
			g.arena_events._blast(c[2],float(c[3]),0.0,2400.0)
			if quiet: return
			g.fx.explosion(c[2],Vector3.UP,["#ffb347","#ff6b2b","#fff1c1","#4a4a4a"],false)
			g.audio.explosion(c[2])
			shake=maxf(shake,0.6)
		"fall":
			g.destruction.collapse(c[2],int(c[3]) if c.size()>3 else 0)
			if not quiet: shake=1.0
		"shake": shake=float(c[2])
		"pop":
			if cast.has(c[2]) and is_instance_valid(cast[c[2]]):
				var rig: ToyRig=cast[c[2]]
				if not quiet:
					g.fx.break_apart(rig.position,rig.def.colors,false)
					g.audio.eliminated(rig.position)
				rig.hide()
		"fire":
			if not quiet:
				g.fx.tracer(c[2],c[3],"#ffd27a",0.06,0.2)
				g.audio.gunshot(c[4] if c.size()>4 else "repeater",c[2])
		"horn":
			if not quiet: g.audio.countdown(true)

func stop() -> void:
	on=false
	strike_set()
	hidden.clear()
	cues.clear()

func finish() -> void:
	on=false
	strike_set()
	for n in hidden: if is_instance_valid(n): n.show()
	hidden.clear()
	for b in r.bars: b.hide()
	r.g.hud.show_hud(true)
	r.g.r.set_viewmodel_visible(true)
	r.g.hud.top_row.hide()
	r.g.hud.mini.hide()
	r.heading.get_parent().get_parent().show()
	r.say("")
	var go := then
	then=Callable()
	if go.is_valid(): go.call()
