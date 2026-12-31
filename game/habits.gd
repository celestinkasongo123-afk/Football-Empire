extends RefCounted
## The other side learns what you do. Whoever keeps attacking on the same side finds a second
## man there after a while, and the midfield a step closer. Do something else and they lose
## the trail again. Not on the two easy levels.

const SOON := 3.5	# so many attacks before anybody draws a conclusion

var g	# the match
var seen := {-1:0.0,0:0.0,1:0.0}	# your attacks on the left, in the middle and on the right of the pitch
var lane := 0	# where they expect you
var sure := 0.0	# how sure they are, 0 to 1
var held := 0.0	# seconds of the present run
var booked := false
var told := false

func _init(game) -> void: g = game

func clear() -> void:
	seen = {-1:0.0,0:0.0,1:0.0}
	lane = 0
	sure = 0.0
	held = 0.0
	booked = false
	told = false

static func lane_of(z: float) -> int: return 0 if absf(z) < 10.0 else int(signf(z))

func awake() -> bool:
	return g.mode != "ai" and g.staffed() and g.controlled > 0 and g.controlled < 11 and not (g.mode == "player" and g.STAR == 0) and g.hardness >= 2

func tick(dt: float) -> void:
	if not awake(): return
	if g.possession != g.controlled:
		if g.possession >= 0:
			held = 0.0
			booked = false
		return
	held += dt
	# Ends change at half-time, so the lane is counted from where you attack.
	if booked or held < .5 or g.spot(g.controlled).dot(g.forward(g.controlled)) < 8.0: return
	booked = true
	note(1.0)

## `much` counts more when something came of it.
func note(much: float) -> void:
	var here := lane_of(g.spot(g.controlled).z*g.forward(g.controlled).x)
	for key in seen: seen[key] *= .86
	seen[here] += much
	_conclude()

func hear(kind: String, i: int) -> void:
	if awake() and i == g.controlled and kind in ["shot","goal","beat","cross"]: note(.9 if kind == "goal" else .4)

func _conclude() -> void:
	var all: float = seen[-1]+seen[0]+seen[1]
	var most := 0
	for key in seen: if seen[key] > seen[most]: most = key
	lane = most
	sure = clampf((seen[most]/maxf(.01,all)-.52)*2.6,0.0,1.0)*smoothstep(SOON-1.5,SOON+1.0,all)
	if sure > .55 and not told:
		told = true
		g.say("They have worked you out. Try another way" if lane != 0 else "They close the middle for you. Try the wing",2.0)

## Whether a second man goes to you now.
func doubles() -> bool:
	return awake() and sure > .5 and g.possession == g.controlled and g.spot(g.controlled).dot(g.forward(g.controlled)) > 2.0 and lane_of(g.spot(g.controlled).z*g.forward(g.controlled).x) == lane

## Metres by which their midfield leans to where they expect you.
func lean(i: int) -> float:
	if sure <= 0.0 or i/11 == 0 or not awake() or not g.slot_for(i) in [5,6,7]: return 0.0
	return float(lane)*g.forward(0).x*3.2*sure
