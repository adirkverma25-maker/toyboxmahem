extends Control
## Three copper plates in the Lantern Library. Register the correct ink at each
## crossing to reveal one stroke. A missed stroke leaves the other ink intact.
const HEAD := ["The river skiff","The buried crown","Toy City"]
const INKS := ["River","Ember","Pine"]
const TONES := [Color("#186184"),Color("#aa4229"),Color("#237052")]
const EDGE := Color("#253e41")
const PAPER := Color("#f6ebc5")
const PATHS := [
	[[43,139],[321,139],[281,184],[92,184],[43,139],[86,139],[112,117],[170,117],[170,26],[170,117],[288,117],[170,26],[61,117],[158,117],[158,136],[285,136],[321,139],[281,184],[92,184]],
	[[70,73],[124,123],[180,43],[236,123],[290,73],[264,164],[96,164],[70,73],[96,164],[96,187],[264,187],[264,164],[207,164],[180,133],[153,164],[180,187],[207,164],[180,133],[153,164]],
	[[17,182],[17,108],[70,108],[70,63],[95,30],[120,63],[120,182],[120,91],[164,91],[164,56],[204,56],[204,91],[236,91],[236,182],[236,103],[285,71],[334,103],[334,182],[17,182]]
]
var plate: int
var ink := 0
var stroke := 0
var progress := 0.0
var miss := 0.0
var stamp := 0.0
var speed: float

func _init(index: int) -> void:
	plate=index
	speed=1.0/(5.7-index*0.35)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	custom_minimum_size=Vector2(650,352)

func wanted(i: int) -> int:
	return (i*2+plate+i/3)%3

func mark() -> float:
	return [0.57,0.81,0.68,0.91,0.62][(stroke+2*plate)%5]

func tick(s,dt: float,use: bool,cycle: bool,key: String,swap: String) -> bool:
	progress=fmod(progress+dt*speed,1.0)
	stamp=maxf(0,stamp-dt)
	miss=maxf(0,miss-dt)
	if cycle: ink=(ink+1)%3
	if use:
		if absf(progress-mark())<=0.091 and ink==wanted(stroke):
			stroke+=1
			s.g.audio.countdown(true)
			stamp=0.36
			progress=0
		else:
			miss=0.65
	s.heading.text="LANTERN LIBRARY   /   PRINTING PLATE %d OF 3"%[plate+1]
	s.goal.text=HEAD[plate]+"    /    %02d of 18 strokes"%stroke
	s.hint.text="%s   Change ink     /     %s   Stamp inside the gold band"%[swap,key]
	queue_redraw()
	return stroke==18

func text_at(p: Vector2,value: String,px: int,color: Color) -> void:
	draw_string(UI.BOLD,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func _draw() -> void:
	draw_rect(Rect2(-4096,-4096,8192,8192),Color(0.02,0.04,0.08,0.62))
	draw_rect(Rect2(0,0,650,352),EDGE)
	draw_rect(Rect2(5,5,640,342),PAPER)
	draw_rect(Rect2(14,14,622,324),Color("#af9055"),false,1.4)
	for i in 17:
		draw_line(Vector2(38+22*i,48),Vector2(38+22*i,246),Color(EDGE,0.12))
	for j in 10:
		draw_line(Vector2(38,48+22*j),Vector2(390,48+22*j),Color(EDGE,0.12))
	text_at(Vector2(37,38),"BROOKHOLLOW     /     ARCHIVE   0%d"%(plate+1),14,EDGE)
	for i in 18:
		var a: Array=PATHS[plate][i]
		var b: Array=PATHS[plate][i+1]
		var p := Vector2(a[0]+37,a[1]+42)
		var q := Vector2(b[0]+37,b[1]+42)
		if i>=stroke: draw_dashed_line(p,q,Color(EDGE,0.36),1.3,4.5)
		else: draw_line(p,q,TONES[wanted(i)],3,true)
		if i==stroke:
			draw_circle(q,8,TONES[wanted(i)],false,2.0,true)
			draw_line(p,q,Color(TONES[wanted(i)],0.7),2,true)
	draw_line(Vector2(417,32),Vector2(417,251),Color(EDGE,0.35))
	text_at(Vector2(442,54),"REQUIRED INK",15,EDGE)
	text_at(Vector2(442,86),INKS[wanted(stroke)].to_upper(),24,TONES[wanted(stroke)])
	for i in 3:
		var y := 111+i*42
		if ink==i: draw_rect(Rect2(435,y,178,37),EDGE)
		draw_circle(Vector2(453,y+18),9,TONES[i],true,-1,true)
		text_at(Vector2(472,y+24),INKS[i],18,PAPER if ink==i else EDGE)
	draw_rect(Rect2(37,273,574,18),EDGE)
	draw_rect(Rect2(37+574*(mark()-0.091),273,574*0.182,18),Color("#e4ac36"))
	draw_rect(Rect2(34+574*progress,267,6,30),Color("#ed5033"))
	var msg := "Waiting for the red needle"
	if miss>0: msg="Missed. Check your ink and timing."
	elif stamp>0: msg="Impression set"
	elif ink!=wanted(stroke): msg="Switch to "+INKS[wanted(stroke)]+" ink"
	elif absf(progress-mark())<=0.091: msg="Stamp now!"
	text_at(Vector2(37,321),msg,17,EDGE)
