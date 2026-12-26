extends "res://game/drills/session.gd"
## Eight balls from three team mates, a goalkeeper and one lit corner.

const BALLS := [[7,false],[8,false],[10,false],[8,true],[10,true],[7,false],[8,true],[10,false]]
const START := [[35,0],[37,3],[37,-3],[38,0],[38,1],[31,-4],[38,-1],[36,4]]
const PATIENCE := 7.0
var lit := [0.0,0.0]
var since := 0.0
var served := false
var had := false
var quick := false
var corners := 0
var firsts := 0
var server := 7

func _init():
	kind = "finishing"
	crew = [7,8,9,10,11]
	attempts = 8

func _build() -> void:
	gear.dummy(Vector3(43,0,-6.5),Color("ffc61a"),PI/2)
	gear.dummy(Vector3(43,0,6.5),Color("ffc61a"),PI/2)
	rig.anchor = Vector3(48,.65,0)
	rig.hold = .45

func _turn() -> void:
	var ball_of: Array = BALLS[attempt]
	set_down(7,Vector3(20,0,5),Vector3(52,0,0))
	set_down(8,Vector3(41 if ball_of[1] else 33,0,-25),Vector3(40,0,0))
	set_down(10,Vector3(41 if ball_of[1] else 33,0,25),Vector3(40,0,0))
	set_down(STAR,Vector3(START[attempt][0],0,START[attempt][1]),spot(ball_of[0]))
	set_down(11,Vector3(50.6,0,0))
	server = ball_of[0]
	hand(server)
	# Smaller towards the end.
	_aim(1.1 if attempt < 4 else 1.7)
	attempt += 1

## Lights one side of the goal and clears what was noted about the last ball.
func _aim(narrow: float) -> void:
	var side := 1.0 if flair.randf() < .5 else -1.0
	lit = [side*narrow,side*3.6]
	gear.goal(lit[0],lit[1])
	since = 0.0
	served = false
	had = false
	quick = false

func _station(i: int) -> Vector3:
	if i in [7,8,10]: return spot(i)
	return Vector3.INF

func high() -> bool: return BALLS[attempt-1][1]

func _act(i: int) -> bool:
	if i not in [7,8,10]: return i%11 != 0
	if hold > 1.0 or hold > .35 and call_kind != "":
		call_kind = ""
		served = true
		pass_to(i,STAR,high(),false,false,high())
	return true

func listen(dt: float):
	super(dt)
	if message.begins_with("You"): message = ""

func _step(dt: float) -> void:
	if served: since += dt
	if since > PATIENCE: _done("Too slow",0)
	elif possession >= 0 and possession%11 == 0: _done("Kept out",0)

func _taken(i: int, from: int, _pass: bool) -> void:
	if i == STAR: had = true
	elif i%11 != 0 and from == STAR: _done("Back to the server",0)

func count_shot(i: int, range_m: float, chance: float, how: String) -> void:
	quick = i == STAR and (header or volley or hold < .55)
	super(i,range_m,chance,how)

func _physics_process(dt: float):
	var before: int = saves[1]
	super(dt)
	if phase == "live" and saves[1] > before: _done("Saved",1,3)

func _gone(goal: bool, _east: bool) -> void:
	if not goal or last_touch != STAR:
		_done("Wide" if had else "Missed the ball",0)
		return
	var inside := ground().z*signf(lit[1]) >= absf(lit[0])-.1
	corners += int(inside)
	firsts += int(quick)
	_done(_title(inside),2,_score(inside),1.5)
	gesture(STAR,"celebrate")

func _score(inside: bool) -> float: return 10+(5 if inside else 0)+(5 if quick else 0)

func _title(inside: bool) -> String: return "Goal"+(", lit corner" if inside else "")+(", first time" if quick else "")

func _close() -> void: super._end()

func _end() -> void:
	facts = [["Goals","%d of 8"%home],["In the lit corner",str(corners)],["With the first touch",str(firsts)]]
	_close()
