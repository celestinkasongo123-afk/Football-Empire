extends "res://game/drills/between.gd"
## Six strikers, one after the other, with nobody left but you.

const LANES := [0.0,-9.0,8.0,-3.0,12.0,3.0]
var won := 0
var wide := 0
var shy := 11.0	# how near this one wants to come
var nerve := 5.0	# and how near they let you

func _init():
	super()
	kind = "duels"
	crew = [0,20]
	attempts = 6

func _turn() -> void:
	_afresh()
	set_down(20,Vector3(-17,0,LANES[attempt]),Vector3(-52,0,0))
	velocity[20] = Vector3(-4,0,0)
	hand(20)
	shy = flair.randf_range(7.0,14.0)
	nerve = flair.randf_range(1.5,6.5)
	attempt += 1

func _act(i: int) -> bool:
	if i != 20 or not footwork.swing.is_empty(): return true
	var goal := spot(i).distance_to(Vector3(-52.5,0,0))
	var gap := spot(0).distance_to(spot(i))
	if goal < shy or gap < nerve and goal < 24:
		var out := spot(0).x > -47.0
		footwork.shot(i,"chip" if out and gap > 5.5 and flair.randf() < .45 else "finesse" if flair.randf() < .35 else "standard")
	return true

func _taken(i: int, _from: int, _pass: bool) -> void: if i == 0: _won()

func _won() -> void:
	won += 1
	var low: bool = int(stats[0].smothers) > had[2]
	_done("At the feet" if low else "Held" if possession == 0 else "Saved",2,12 if low else 10)

func _physics_process(dt: float):
	super(dt)
	if phase != "live": return
	if int(stats[0].saves) > had[0] or int(stats[0].smothers) > had[2]: _won()
	elif since > 10.0:
		wide += 1
		_done("Shut out",1,6)

func _foul(offender: int) -> void: _done("Penalty" if offender == 0 else "Foul",0,-4 if offender == 0 else 0)

func _gone(goal: bool, _east: bool) -> void:
	if goal: _done("Beaten",0)
	else:
		wide += 1
		_done("Forced wide",1,6)

func _end() -> void:
	facts = [["Won","%d of 6"%won],["Forced wide",str(wide)],["Points",str(roundi(mark))]]
	super()
