extends "res://game/drills/between.gd"
## The first pass of an attack: eight balls out of your hands to whoever is in the light.

const POSTS := {1:[-31,-25],2:[-39,-15],3:[-39,15],4:[-31,25],5:[-22,-5],6:[-9,-15],7:[-9,15]}
const TURN := [3,1,5,7,2,4,6,5]
var lit := 1
var halo := 0
var found := 0
var fast := 0
var let_go := -1.0

func _init():
	super()
	kind = "throws"
	crew = [0,1,2,3,4,5,6,7,18,20]
	attempts = 8

func _build() -> void: halo = gear.halo()

func _turn() -> void:
	_afresh()
	set_down(0,Vector3(-48.5,0,0))
	for i in POSTS: set_down(i,Vector3(POSTS[i][0],0,POSTS[i][1]),Vector3(-50,0,0))
	lit = TURN[attempt]
	gear.shift(halo,spot(lit))
	gear.light(halo)
	# Two in bibs who close the easy ways.
	set_down(18,Vector3(-33,0,-6 if attempt%2 else 6),spot(0))
	set_down(20,Vector3(-24,0,12 if attempt%2 else -12),spot(0))
	hand(0)
	cradled = 0
	let_go = -1.0
	attempt += 1

func _station(i: int) -> Vector3:
	if POSTS.has(i): return Vector3.INF if i == target else spot(i)
	if i >= 11: return ground().lerp(Vector3(POSTS[lit][0],0,POSTS[lit][1]),.62 if i == 18 else .85) if possession == 0 and since > 1.2 else spot(i)
	return Vector3.INF

func running_speed(i: int, sprint: bool, cautious: bool) -> float: return super(i,sprint,cautious)*(.5 if i >= 11 else 1.0)

func _act(_i: int) -> bool: return true

func _physics_process(dt: float):
	super(dt)
	if phase != "live": return
	if let_go < 0 and possession != 0: let_go = since
	if since > 9.0: _done("Too slow",0)

func _taken(i: int, from: int, _pass: bool) -> void:
	if from != 0 or i == 0: return
	if i == lit:
		found += 1
		var quick := let_go >= 0 and let_go < 2.2
		fast += int(quick)
		_done("Found"+(", quickly" if quick else ""),2,10+(5 if quick else 0))
	elif i < 11: _done("The wrong one",1,3)
	else: _done("Lost",0)

func _foul(_offender: int) -> void: _again("Foul, one more")

func _gone(_goal: bool, _east: bool) -> void: _done("Out",0)

func _end() -> void:
	facts = [["Found","%d of 8"%found],["Within two seconds",str(fast)],["Points",str(roundi(mark))]]
	super()
