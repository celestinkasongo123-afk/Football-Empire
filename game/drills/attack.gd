extends "res://game/drills/session.gd"
## Six attacks: you and three team mates against three in bibs and a goalkeeper. The
## match decides what everybody else does.

const PATIENCE := 15.0
var since := 0.0
var lost := 0.0
var part := 0

func _init():
	kind = "attack"
	crew = [7,8,9,10,11,13,14,16]
	attempts = 6

func _build() -> void:
	rig.anchor = Vector3(44,.65,0)
	rig.hold = .3
	# Those in bibs stay between the ball and the goal and do not all rush out.
	set_style(1,"bus")
	for z in [-24,24]: for x in [12,20,28,36]: gear.cone(Vector3(x,0,z+signf(z)*3))

func _turn() -> void:
	attempt += 1
	var side := 1.0 if attempt%2 else -1.0
	set_down(7,Vector3(10,0,6*side),Vector3(52,0,0))
	set_down(8,Vector3(17,0,-17))
	set_down(10,Vector3(17,0,17))
	set_down(STAR,Vector3(20,0,-2*side),Vector3(10,0,0))
	set_down(11,Vector3(50.4,0,0))
	set_down(13,Vector3(33,0,6),ground())
	set_down(14,Vector3(33,0,-6),ground())
	set_down(16,Vector3(25,0,2*side),ground())
	hand(7 if attempt%3 else STAR)
	since = 0.0
	lost = 0.0

## Three defenders cannot keep the shape of four.
func _station(i: int) -> Vector3:
	if i in [8,10] and possession != i and target != i and not (possession < 0 and chase[0] == i):
		var side := -1.0 if i == 8 else 1.0
		return Vector3(clampf(ground().x+7,20,46),0,side*lerpf(17,8,clampf((ground().x-26)/18,0,1)))
	if i == 7 and possession != 7 and target != 7 and not (possession < 0 and chase[0] == 7):
		return Vector3(clampf(ground().x-7,8,38),0,ground().z*.4+4)
	return Vector3.INF

func running_speed(i: int, sprint: bool, cautious: bool) -> float:
	return super(i,sprint,cautious)*(.92 if i > 11 else 1.0)

## It is your session: they look for you first, unless they are in front of the goal.
func _act(i: int) -> bool:
	if i not in [7,8,10] or hold < .45 or call_kind != "": return false
	if spot(i).distance_to(Vector3(52.5,0,0)) < 15 or spot(STAR).dot(Vector3.RIGHT) > offside_line(i): return false
	if hold > 1.6 or keeper_margin(i,STAR,false) < .3: return false
	pass_to(i,STAR,false,spot(STAR).x > spot(i).x+6 and velocity[STAR].x > 4)
	return true

func _step(dt: float) -> void:
	since += dt
	if possession >= 11: lost += dt
	if possession == 11 or lost > 1.1: _done("Lost the ball",0)
	elif since > PATIENCE: _done("Too slow",0)

func _taken(i: int, _from: int, _pass: bool) -> void: if i < 11: lost = 0.0

func _physics_process(dt: float):
	var before: int = saves[1]
	super(dt)
	if phase == "live" and saves[1] > before: _done("Saved",1,3)

func _gone(goal: bool, east: bool) -> void:
	if not goal or not east:
		_done("Out",0)
		return
	var mine := last_touch == STAR or previous == STAR
	part += int(mine)
	_done("Your goal" if last_touch == STAR else "Your assist" if mine else "Goal",2,15 if mine else 10,1.7)
	gesture(maxi(0,last_touch),"celebrate")

func _foul(offender: int) -> void:
	if offender >= 11: _done("Foul on %s"%("you" if last_touch == STAR else "us"),1,3)
	else: _done("Foul",0)

func _end() -> void:
	facts = [["Goals",str(home)],["With your part",str(part)],["Passes","%d of %d"%[stats[STAR].completed,stats[STAR].passes]]]
	super()
