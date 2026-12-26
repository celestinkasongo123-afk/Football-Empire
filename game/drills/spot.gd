extends "res://game/drills/between.gd"
## Eight penalties. Watch the eyes, wait, and jump.

const MEN := [18,19,20,21,17,16]
var off := 0
var struck_at := -1.0

func _init():
	super()
	kind = "spot"
	crew = [0]+MEN
	attempts = 8

func _turn() -> void:
	_afresh()
	set_down(0,Vector3(-52.2,0,0))
	struck_at = -1.0
	last_touch = -1
	sets.begin("penalty",1,Vector3(-41.5,0,0))
	sets.taker = MEN[attempt%MEN.size()]
	attempt += 1

func _act(_i: int) -> bool: return true

func _taken(i: int, _from: int, _pass: bool) -> void: if i == 0 and int(stats[0].saves) > had[0]: _kept()

func _kept() -> void:
	stopped += 1
	firm += int(possession == 0)
	_done("SAVED",2,1,1.6)

func _physics_process(dt: float):
	super(dt)
	if phase != "live" or sets.kind != "": return
	if int(stats[0].saves) > had[0]: _kept()
	elif since > 12.0 or possession >= 0: _done("Over",0)

func _gone(goal: bool, _east: bool) -> void:
	off += int(not goal)
	_done("Scored" if goal else "Missed",0 if goal else 1,0,1.4)

func _end() -> void:
	facts = [["Saved","%d of 8"%stopped],["Held",str(firm)],["Missed the goal",str(off)]]
	super()
