extends "res://game/drills/session.gd"
## Six attacks on your goal: four alone against one, two with a team mate against two.

const STARTS := [0.0,-11.0,12.0,-3.0,8.0,-9.0]
const PATIENCE := 11.0
var since := 0.0
var free := 0.0
var won := 0
var stopped := 0
var cut := 0.0	# side of the feint, once he has decided

func _init():
	kind = "defending"
	crew = [0,2,9,19,20]
	attempts = 6

func _build() -> void:
	rig.anchor = Vector3(-34,.65,0)
	rig.hold = .35
	gear.tape(Vector3(-10,0,-16),Vector3(-10,0,16),Color("f6f7f2"),.08)

func pair() -> bool: return attempt > 4

func _turn() -> void:
	attempt += 1
	var z: float = STARTS[attempt-1]
	set_down(20,Vector3(-6,0,z),Vector3(-52,0,0))
	set_down(STAR,Vector3(-25,0,z*.7),spot(20))
	cut = 0.0
	set_down(0,Vector3(-50.3,0,0))
	for i in [2,19]:
		stats[i].reds = 0 if pair() else 1
		players[i].visible = pair()
	if pair():
		set_down(19,Vector3(-9,0,z-signf(z)*14),Vector3(-52,0,0))
		set_down(2,Vector3(-25,0,z*.7-signf(z)*11),spot(19))
	else:
		players[2].position = AWAY
		players[19].position = AWAY+Vector3(0,0,2)
	hand(20)
	since = 0.0
	free = 0.0

func _station(i: int) -> Vector3:
	if i == 19 and possession != 19 and target != 19:
		# Level with the man on the ball, and a little ahead of him near the box.
		return Vector3(clampf(ground().x-3,-44,-5),0,spot(19).z*.6+signf(spot(19).z)*3)
	if i == 2 and possession != 2 and target != 2:
		var man := 19 if possession != 19 else 20
		return spot(man).lerp(Vector3(-51,0,0),.12)
	return Vector3.INF

## He goes past you on the side you are leaving, not through you.
func dribble_line(i: int) -> Vector3:
	var way := super(i)
	if i != 20: return way
	var gap := spot(STAR)-spot(20)
	if gap.x > .6 or gap.length() > 6.5:
		cut = 0.0
		return way
	if cut == 0.0 and gap.length() < 4.6:
		var drift: float = velocity[STAR].z*.35+gap.z
		cut = -signf(drift) if absf(drift) > .15 else (1.0 if flair.randf() < .5 else -1.0)
		if absf(spot(20).z+cut*4) > 24: cut = -cut
		if flair.randf() < .35: spin_move(20)
	if cut == 0.0: return way
	return Vector3(-.75,0,cut).normalized()*8.0

## Standing in the way is not enough. The ball is won with a tackle at the right time.
func wins_ball(i: int, manual: bool, sliding_now: bool, trailing: bool) -> bool:
	if i == STAR and not manual and not sliding_now and flair.randf() < .72: return false
	return super(i,manual,sliding_now,trailing)

func _act(i: int) -> bool:
	if i < 11: return true
	if i == 20 and pair() and hold > .8 and spot(STAR).distance_to(spot(20)) < 3.6 and lane_open(20,spot(19)):
		pass_to(20,19,false)
		return true
	return false

func _step(dt: float) -> void:
	since += dt
	if possession >= 0 and possession < 11 or possession < 0 and last_touch >= 0 and last_touch < 11 and shot_age < 0 and target < 0:
		free += dt
		# Yours for a moment, not only touched.
		if free > .35 or possession >= 0 and hold > .2: _win(possession if possession >= 0 else last_touch)
	else: free = 0.0
	if phase == "live" and since > PATIENCE: _done("Held up",1,5)

func _win(i: int) -> void:
	if i == 0:
		stopped += 1
		_done("Keeper's ball",1,3)
		return
	var early := ground().x > -36
	won += int(i == STAR)
	_done(("Won" if i == STAR else "Won together")+(", outside the box" if early else ""),2 if i == STAR else 1,(10 if i == STAR else 5)+(5 if early else 0))

func _gone(goal: bool, east: bool) -> void:
	if goal and not east: _done("Goal against you",0)
	else:
		stopped += 1
		_done("No goal",1,3)

func _foul(offender: int) -> void: _done("Foul",0,-5 if offender == STAR else 0)

func _end() -> void:
	facts = [["Balls you won",str(won)],["Other attacks stopped",str(stopped)],["Goals against",str(away)]]
	super()
