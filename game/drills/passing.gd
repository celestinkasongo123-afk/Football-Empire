extends "res://game/drills/session.gd"
## You in the middle, five team mates around, one of them in the light, and first one,
## then two in bibs who want the ball.

const MIDDLE := Vector3(16,0,0)
const RING := [5,6,7,8,10]
const WIDE := 10.5
var lit := -1
var halo := 0
var chain := 0
var longest := 0
var found := 0
var lost := 0
var fast := false
var again := -1.0	# seconds until a new ball comes in

func _init():
	kind = "passing"
	crew = [5,6,7,8,9,10,13,14]
	limit = 45.0

func _home(i: int) -> Vector3:
	var turn := TAU*RING.find(i)/RING.size()+.3
	return MIDDLE+Vector3(cos(turn),0,sin(turn))*WIDE

func _build() -> void:
	halo = gear.halo()
	for k in 20: gear.cone(MIDDLE+Vector3(cos(TAU*k/20),0,sin(TAU*k/20))*(WIDE+2.2),Color("f2f4ee") if k%2 else gear.ORANGE)
	rig.anchor = MIDDLE+Vector3.UP*.65
	rig.hold = .85

func _turn() -> void:
	for i in RING: set_down(i,_home(i),MIDDLE)
	set_down(STAR,MIDDLE,_home(6))
	set_down(13,MIDDLE+Vector3(4.5,0,-3),MIDDLE)
	set_down(14,MIDDLE+Vector3(WIDE+5,0,-6),MIDDLE)
	hand(6)
	_light()

func _light() -> void:
	var others := RING.filter(func(i): return i != lit and i != possession and i != last_touch)
	lit = others[flair.randi()%others.size()]
	gear.light(halo)

func _station(i: int) -> Vector3:
	if i in RING:
		if i == target or possession < 0 and target < 0 and chase[0] == i and last_touch != i: return Vector3.INF
		# A step to the side when the way to the middle is closed.
		return _home(i)
	if i >= 11 and again >= 0: return MIDDLE+Vector3(0,0,-3 if i == 13 else 5)
	if i == 13: return Vector3.INF if chase[1] == 13 else ground().lerp(spot(lit),.35)
	if i == 14:
		if clock < 18: return MIDDLE+Vector3(WIDE+5,0,-6)
		return ground().lerp(spot(lit),.5) if possession != 14 else spot(14)
	return Vector3.INF

func running_speed(i: int, sprint: bool, cautious: bool) -> float:
	return super(i,sprint,cautious)*(.52 if i >= 11 else 1.0)

func _act(i: int) -> bool:
	if i not in RING: return true
	var near := spot(nearest(1,spot(i))).distance_to(spot(i)) < 2.6
	if hold < (.15 if near or call_kind != "" else .35): return true
	if keeper_margin(i,STAR,false) > -.7 or call_kind != "" and lane_open(i,spot(STAR)):
		call_kind = ""
		pass_to(i,STAR,false)
	elif near or hold > .7:
		# The way to the middle is closed, so the ball goes around the ring.
		var k := RING.find(i)
		var best := -1
		var spare := -.6
		for step in [1,4,2,3]:
			var j: int = RING[(k+step)%5]
			var free := keeper_margin(i,j,false)-(1.0 if step in [2,3] else 0.0)
			if free > spare:
				spare = free
				best = j
		if best >= 0: pass_to(i,best,false)
		elif hold > 1.6: pass_to(i,STAR,true)
	return true

func listen(dt: float):
	super(dt)
	if message.begins_with("You"): message = ""

func _step(dt: float) -> void:
	gear.shift(halo,spot(lit))
	if possession == STAR: fast = hold < 1.0
	if again >= 0:
		again -= dt
		if again < 0:
			var best := 5
			for i in RING: if spot(i).distance_to(spot(13)) > spot(best).distance_to(spot(13)): best = i
			hand(best)

func _lose(words: String) -> void:
	lost += 1
	chain = 0
	award(-3,words,false)
	again = .9

func _taken(i: int, from: int, passed: bool) -> void:
	if again >= 0: return
	if i >= 11:
		if from == STAR: _lose("Lost")
		else:
			# Not your fault. The next ball comes in.
			flash = {"text":"Next ball","good":false,"age":0.0}
			again = .8
		return
	if from != STAR or i == STAR or not passed: return
	if i == lit:
		found += 1
		chain += 1
		longest = maxi(longest,chain)
		var points := 5+(2 if fast else 0)+(5 if chain%5 == 0 else 0)
		award(points,"%d in a row"%chain if chain%5 == 0 else "Quick" if fast else "Found")
		_light()
	else:
		chain = 0
		award(1,"The other one",false)

func _gone(_goal: bool, _east: bool) -> void:
	flight = Vector3.ZERO
	ball.position = ball.position.clamp(Vector3(-50,RADIUS,-32),Vector3(50,RADIUS,32))
	if again < 0: _lose("Out")

func _foul(_offender: int) -> void: hand(STAR)

func _end() -> void:
	facts = [["Lit man found",str(found)],["Longest run",str(longest)],["Lost balls",str(lost)]]
	super()
