extends "res://game/drills/between.gd"
## Ten shots from ten places. Nobody says when they come.

const SPOTS := [[-37,2],[-35,-7],[-32,5],[-40,-9],[-30,-2],[-37,10],[-41,4],[-28,3],[-38,-12],[-33,0]]
const MEN := [18,19,20,21]
var shooter := 18
var patience := 1.0

func _init():
	super()
	kind = "stops"
	crew = [0]+MEN
	attempts = 10

func _turn() -> void:
	_afresh()
	var from: Array = SPOTS[attempt]
	shooter = MEN[attempt%4]
	for i in MEN:
		var n := MEN.find(i)
		if i != shooter: set_down(i,Vector3(from[0]+5+n*1.6,0,from[1]+(n-1.5)*5.5),Vector3(-52,0,0))
	set_down(shooter,Vector3(from[0]+.6,0,from[1]),Vector3(-52,0,0))
	hand(shooter)
	patience = flair.randf_range(.8,1.9)
	attempt += 1

func _station(i: int) -> Vector3: return spot(i) if i in MEN and i != possession else Vector3.INF

func _act(i: int) -> bool:
	if i == shooter and hold > patience and footwork.swing.is_empty(): footwork.shot(i,"finesse" if flair.randf() < .25 else "standard",flair.randf_range(0,.35))
	velocity[i] *= .8
	return true

func _physics_process(dt: float):
	super(dt)
	if phase != "live": return
	if int(stats[0].saves) > had[0]:
		stopped += 1
		var held: bool = possession == 0
		firm += int(held)
		_done("Held" if held else "Pushed away",2 if held else 1,12 if held else 8)
	elif possession == 0: _again("Not on target, one more")
	elif since > 7.0: _again("Once more")

func _gone(goal: bool, _east: bool) -> void:
	if goal: _done("Beaten",0)
	else: _again("Wide, one more")

func _end() -> void:
	facts = [["Saves","%d of 10"%stopped],["Held",str(firm)],["Pushed away",str(stopped-firm)]]
	super()
