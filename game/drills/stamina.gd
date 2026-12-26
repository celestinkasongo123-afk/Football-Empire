extends "res://game/drills/session.gd"
## Between two lines, with less time for every run. Four team mates run along until
## they cannot any more.

const EAST := 26.0
const WEST := 8.0
const LANES := {5:-5.0,6:-2.5,7:2.5,8:5.0}
const MOST := 30
var line := EAST
var left := 0.0
var span := 0.0
var there := false
var late := 0
var lasts := {}
var tapes := []
var runs := 0

func _init():
	kind = "stamina"
	crew = [5,6,7,8,9]

func time_for(n: int) -> float: return maxf(2.2,4.5-.105*n)

func _build() -> void:
	for x in [WEST,EAST]:
		tapes.append(gear.tape(Vector3(x,0,-7),Vector3(x,0,7),Color("f6f7f2"),.16))
		for z in [-7,7]: gear.cone(Vector3(x,0,z))
	rig.anchor = Vector3((EAST+WEST)*.5,.65,0)
	rig.hold = .85
	for i in LANES: lasts[i] = clampi(roundi(9+(attributes[i].stamina-68)*.28+flair.randf_range(-1.5,1.5)),6,22)

func _turn() -> void:
	set_down(STAR,Vector3(WEST,0,0),Vector3(EAST,0,0))
	for i in LANES: set_down(i,Vector3(WEST,0,LANES[i]),Vector3(EAST,0,LANES[i]))
	line = EAST
	span = time_for(0)
	left = span
	_look()

func _look() -> void:
	tapes[0].albedo_color = gear.LIME if line == WEST else Color("f6f7f2")
	tapes[1].albedo_color = gear.LIME if line == EAST else Color("f6f7f2")
	hide_ball(Vector3(line,0,0))

func _station(i: int) -> Vector3:
	if not LANES.has(i): return Vector3.INF
	if runs >= lasts[i]: return Vector3(12+i,0,(11 if LANES[i] > 0 else -11))
	return Vector3(line,0,LANES[i])

func urgency(i: int) -> float:
	if not LANES.has(i): return super(i)
	if runs >= lasts[i]: return .45
	# Just in time, like somebody who has done this before.
	var way := absf(line-spot(i).x)
	return clampf(way/maxf(.15,left-.25)/5.6,.12,1.6)

func _step(dt: float) -> void:
	hide_ball(Vector3(line,0,0))
	left -= dt
	if not there and absf(spot(STAR).x-line) < .45:
		there = true
		flash = {"text":"In time","good":true,"age":.6}
	if left > 0: return
	audio.cue("whistle2" if late == 1 and not there else "bounce2")
	runs += 1
	if there: award(1,"")
	else:
		late += 1
		award(0,"Too late  %d of 2"%late,false)
	flash.text = flash.text if not there else "Run %d"%roundi(mark)
	if late >= 2 or runs >= MOST:
		_end()
		return
	for i in LANES: if runs == lasts[i]:
		gesture(i,"disappointed")
		flash = {"text":"%s is out"%(str(lineup[i].name).get_slice(" ",str(lineup[i].name).get_slice_count(" ")-1) if lineup.size() == 22 else "Number %d"%(i+1)),"good":true,"age":0.0}
	line = WEST if line == EAST else EAST
	span = time_for(runs)
	left = span
	there = false
	_look()

func boundary(): pass

func _end() -> void:
	facts = [["Shortest time","%.1f s"%span],["Metres",str(roundi(stats[STAR].distance))],["Outlasted","%d of 4"%LANES.keys().filter(func(i): return lasts[i] <= runs).size()]]
	super()
