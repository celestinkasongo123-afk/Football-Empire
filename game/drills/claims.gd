extends "res://game/drills/between.gd"
## Eight crosses into a crowded box. Come for them or stay, but decide.

const WINGS := [19,21]
var server := 19
var served := false
var caught := 0
var fists := 0

func _init():
	super()
	kind = "claims"
	crew = [0,2,3,18,19,20,21]
	attempts = 8

func _turn() -> void:
	_afresh()
	server = WINGS[attempt%2]
	var side := -1.0 if server == 19 else 1.0
	set_down(server,Vector3(-41-attempt%3*2,0,side*25),Vector3(-48,0,0))
	set_down(WINGS[1-attempt%2],Vector3(-30,0,-side*18),Vector3(-48,0,0))
	set_down(20,Vector3(-37,0,side*2),Vector3(-52,0,0))
	set_down(18,Vector3(-36,0,-side*5),Vector3(-52,0,0))
	set_down(2,Vector3(-42,0,side*3),spot(server))
	set_down(3,Vector3(-43,0,-side*4),spot(server))
	hand(server)
	served = false
	attempt += 1

func _station(i: int) -> Vector3: return spot(i) if i in WINGS else Vector3.INF

func _act(i: int) -> bool:
	if i == server and not served:
		if hold > 1.1:
			served = true
			# Between the small area and the spot, where it is not clear whose ball it is.
			var j := 20 if flair.randf() < .6 else 18
			target = j
			lead_target = Vector3(flair.randf_range(-47.6,-44.4),0,flair.randf_range(-4.2,4.2))
			loft(i,lead_target-ground(),true)
		return true
	if i >= 11 and spot(i).x < -36 and hold > .2: footwork.shot(i,"standard")
	return true

func _taken(i: int, from: int, _pass: bool) -> void:
	if i == 0:
		if int(stats[0].saves) > had[0]:
			stopped += 1
			_done("Header held",1,6)
		else:
			caught += 1
			_done("Yours",2,10)
	elif i in [2,3] and served: _done("Cleared by your defence",1,3)
	elif i in WINGS and served and from != i: _done("Still in play",0)

func _physics_process(dt: float):
	super(dt)
	if phase != "live": return
	var now := _count()
	if now[1] > had[1]:
		fists += 1
		_done("Punched clear",2,7)
	elif now[0] > had[0]:
		stopped += 1
		_done("Saved",1,6)
	elif served and since > 7.0: _done("Too late",0)

func _foul(offender: int) -> void: _done("Penalty",0,-4) if offender == 0 else _again("Foul, one more")

func _gone(goal: bool, _east: bool) -> void:
	if goal: _done("Headed in",0)
	elif int(stats[0].punches) > had[1]: _done("Punched clear",2,7)
	else: _done("Behind",1,2)

func _end() -> void:
	facts = [["Claimed","%d of 8"%caught],["Punched",str(fists)],["Saves",str(stopped)]]
	super()
