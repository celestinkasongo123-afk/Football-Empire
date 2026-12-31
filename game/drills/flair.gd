extends "res://game/drills/session.gd"
## Eight times one against one. Every time another move is called, the harder ones too that
## the player does not know yet. It has to be the right move, from the right distance.

const Flair := preload("res://career/flair.gd")
const Moves := preload("res://world/moves.gd")
const LINE := 6.0	# where he waits
const PATIENCE := 9.0
var call_id := ""
var calls := []
var since := 0.0
var played := false
var perfect := 0
var beaten := 0
var right := 0
var before_school := 2	# stars of the player outside of this drill
var fresh_ones := 0	# moves of the next star that worked
var lane := 0.0

func _init():
	kind = "flair"
	crew = [9,14]
	attempts = 8

func _build() -> void:
	rig.anchor = Vector3(LINE,.65,0)
	rig.hold = .10
	rig.closer = 1.7
	for z in [-7.0,7.0]:
		for k in 5: gear.cone(Vector3(LINE-14+k*7.0,0,z))
	gear.tape(Vector3(LINE+5,0,-7),Vector3(LINE+5,0,7),Color("f6f7f2"),.10)
	before_school = tricks.stars[STAR]
	# The school teaches one star more.
	tricks.stars[STAR] = mini(5,before_school+1)
	tricks.school = true
	var pool: Array = Flair.known(tricks.stars[STAR]).filter(func(id): return id != "feint")
	# First those that are still new, and nothing twice as long as there is something else.
	pool.shuffle()
	pool.sort_custom(func(a,b): return Moves.about(a,"stars") > Moves.about(b,"stars"))
	var some: Array = pool.slice(0,mini(pool.size(),4))
	var rest_of: Array = pool.slice(some.size())
	rest_of.shuffle()
	calls = some+rest_of.slice(0,4)
	while calls.size() < attempts: calls.append(pool[calls.size()%pool.size()])
	calls.shuffle()

func _turn() -> void:
	attempt += 1
	since = 0.0
	played = false
	lane = [0.0,-2.5,2.5,0.0,-3.5,3.5,1.0,-1.0][(attempt-1)%8]
	call_id = calls[attempt-1]
	set_down(STAR,Vector3(LINE-15.5,0,lane),Vector3(LINE,0,lane))
	set_down(14,Vector3(LINE,0,lane),spot(STAR))
	tricks.clear()
	tricks.worn = {}
	tricks.liked[STAR] = [call_id,call_id,call_id,call_id]
	skill_rest = 0.0
	hand(STAR)

## What the board says: the move and how to play it.
func called() -> String: return Moves.about(call_id,"name") if call_id != "" else ""
func is_new() -> bool: return call_id != "" and Moves.about(call_id,"stars") > before_school
## 1 when this is the distance for it, less the further away from it.
func timing() -> float:
	var far := spot(14).distance_to(spot(STAR))
	var near: Array = Moves.about(call_id,"near")
	return 1.0 if far >= near[0] and far <= near[1] else 0.0 if far > near[1] else -1.0

func _station(i: int) -> Vector3:
	if i != 14: return Vector3.INF
	# In front of the man with the ball, and he only comes out when somebody is close.
	var me := spot(STAR)
	var z := clampf(me.z+velocity[STAR].z*.25,-6.0,6.0)
	if possession == STAR and me.distance_to(spot(14)) < 1.9 and not tricks.on(STAR): return ground()
	return Vector3(clampf(me.x+3.0,LINE-3.0,LINE+1.5),0,z) if me.x < LINE+1.0 else me

func _step(dt: float) -> void:
	since += dt
	if tricks.on(STAR) and not played:
		played = true
		if tricks.act.id == call_id:
			right += 1
			var near: Array = Moves.about(call_id,"near")
			var far: float = spot(14).distance_to(spot(STAR))
			if far >= near[0]-.15 and far <= near[1]+.35:
				perfect += 1
				award(6,"Right distance")
			else: award(3,"Too early" if far > near[1] else "Too late")
		else: award(0,"Not the one that was called",false)
	if possession == 14 or possession < 0 and last_touch == 14 and hold <= 0 and since > 1.0 and ground().distance_to(spot(STAR)) > 3.0: _done("He has it",0 if not played else 1)
	elif possession == STAR and spot(STAR).x > LINE+5.0 and ground().x > LINE+4.6:
		if not played: _done("Without a move",1,1)
		else:
			beaten += 1
			if is_new(): fresh_ones += 1
			_done("Past him",2,6)
	elif since > PATIENCE: _done("Too slow",0 if not played else 1)

func _act(i: int) -> bool: return i == 14
func _gone(_goal: bool, _east: bool) -> void: _done("Off the pitch",0 if not played else 1)
func _foul(offender: int) -> void: _done("Foul on you" if offender == 14 else "Foul",1 if offender == 14 else 0,4 if offender == 14 else 0)

func _end() -> void:
	facts = [["Right move, right distance","%d of 8"%perfect],["Went past him","%d of 8"%beaten],["Moves you do not know yet",str(fresh_ones)]]
	super()
