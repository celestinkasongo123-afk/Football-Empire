extends "res://game/drills/session.gd"
## With the ball through twelve gates and into an empty goal, against the clock.

const GATES := [0,4,-3,4,-4,3,8,2,-5,-9,-3,4]
const HALF := 1.4	# from the middle of a gate to a cone
const LAST := 60.0
var gate := 0
var fallen := 0
var before := Vector3.ZERO
var shown := 0.0

func _init():
	kind = "control"
	crew = [9]

func _at(k: int) -> Vector3: return Vector3(-14+k*4.4,0,GATES[k])

func _build() -> void:
	for k in GATES.size():
		for side in [-1,1]: gear.cone(_at(k)+Vector3(0,0,side*HALF))
	gear.tape(Vector3(-19,0,-3),Vector3(-19,0,3))

func _turn() -> void:
	set_down(STAR,Vector3(-20,0,0),Vector3(0,0,0))
	hand(STAR)
	before = ground()
	_show()

func _show() -> void:
	for i in gear.cones.size(): gear.tint(i,i/2 == gate and gear.cones[i].down == 0)
	gear.point(_at(gate) if gate < GATES.size() else Vector3(50.5,0,0))
	if gate == GATES.size(): gear.goal(-3.6,3.6)

func _station(_i: int) -> Vector3: return Vector3.INF

func _step(_dt: float) -> void:
	mark = clock+fallen
	var now := ground()
	if gate < GATES.size():
		var at := _at(gate)
		if (before.x-at.x)*(now.x-at.x) <= 0 and before.x != now.x:
			var z := lerpf(before.z,now.z,inverse_lerp(before.x,now.x,at.x))
			if absf(z-at.z) < HALF:
				gate += 1
				tries.append(2)
				audio.cue("bounce2")
				flash = {"text":"Gate %d"%gate if gate < GATES.size() else "Now the goal","good":true,"age":0.0}
				_show()
	before = now
	for i in gear.cones.size():
		var c: Dictionary = gear.cones[i]
		if c.down > 0: continue
		var off: Vector3 = c.at-now
		if ball.position.y < .4 and off.length() < .27 or c.at.distance_to(spot(STAR)) < .34:
			gear.knock(i,off if off.length() < .4 else c.at-spot(STAR))
			fallen += 1
			audio.cue("bounce1")
			flash = {"text":"Cone   +1 s","good":false,"age":0.0}
	if clock+fallen >= LAST:
		mark = LAST
		_finish()

func _finish() -> void:
	facts = [["Gates",str(gate)],["Cones hit",str(fallen)],["Running time","%.1f s"%clock]]
	mark = snappedf(minf(LAST,clock+fallen),.1)
	_end()

func _gone(goal: bool, east: bool) -> void:
	if goal and east and gate >= GATES.size():
		_finish()
		return
	netted = false
	if goal: home = 0
	# A new ball at the edge of the box, or where it went out.
	fallen += 2
	flash = {"text":"Out   +2 s" if not goal else "Gates first   +2 s","good":false,"age":0.0}
	var back := Vector3(clampf(ground().x,-40,38),0,clampf(ground().z,-20,20))
	set_down(STAR,back if gate >= GATES.size() else _at(gate)-Vector3(3,0,0),Vector3(52,0,0))
	hand(STAR)
	before = ground()

func move_ball(dt: float):
	super(dt)
	# Nobody else is there, so a ball that got away is his again as soon as he reaches it.
	if possession < 0 and shot_age > 1.6 and ground().distance_to(spot(STAR)) < 1.0 and flight.length() < 12: give(STAR,ground())
