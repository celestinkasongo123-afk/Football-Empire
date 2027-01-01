extends RefCounted
## Defending with a head, as much as somebody has. Good defenders stay between the ball and the
## goal, wait until somebody covers them, and stand where the pass would go. Weak ones dive in
## too early, stand a step or two off and notice runs late. All of it hangs on `defending`.

const COVERED := 7.0	# metres within which a second man makes a tackle safe
const LOOK := .25	# seconds between two looks for the cover

var g	# the match
var cover := [-1,-1]	# who stands behind the one that goes to the ball, of each side
var held := [0.0,0.0]	# seconds for which somebody has held up the one on the ball
var _rest := 0.0
var _slips := {}	# player -> [offset, seconds left]

func _init(game) -> void: g = game

func clear() -> void:
	cover = [-1,-1]
	held = [0.0,0.0]
	_rest = 0.0
	_slips = {}

## From 0 for somebody who has never learned it to 1 for the best there are.
func wits(i: int) -> float: return smoothstep(48.0,90.0,g.attributes[i].defending)

func tick(dt: float) -> void:
	var i: int = g.possession
	for t in 2:
		var k: int = g.chase[t]
		var near: bool = i >= 0 and i/11 != t and k >= 0 and g.spot(k).distance_to(g.spot(i)) < 3.4
		held[t] = held[t]+dt if near else 0.0
	_rest -= dt
	if _rest > 0.0: return
	_rest = LOOK
	for t in 2: cover[t] = _covers(t)
	for k in range(1,22):
		if k%11 == 0: continue
		var slip: Array = _slips.get(k,[Vector3.ZERO,0.0])
		slip[1] -= LOOK
		if slip[1] <= 0.0:
			# Every now and then somebody stands a little wrong, the weak ones more and for longer.
			var much: float = (1.0-wits(k))*3.8
			var way: float = g.flair.randf()*TAU
			slip = [Vector3(cos(way),0,sin(way))*much*g.flair.randf_range(.3,1.0),g.flair.randf_range(1.0,2.6)]
		_slips[k] = slip

## How far off their right place somebody stands at the moment.
func slip(k: int) -> Vector3: return _slips[k][0] if _slips.has(k) else Vector3.ZERO

## How dangerous it is to let somebody shoot from there, from 0 to 1.
func danger(i: int) -> float:
	var far: float = g.spot(i).distance_to(g.forward(i)*52.5)
	return smoothstep(27.0,17.0,far)*smoothstep(24.0,13.0,absf(g.spot(i).z))

# ---- one against one ----

## Whether the one who goes to the ball waits on their feet instead of going in.
func jockeys(k: int) -> bool:
	var i: int = g.possession
	var t := k/11
	if i < 0 or i/11 == t or i%11 == 0 or g.chase[t] != k or k == g.controlled or g.tackles.going.has(k): return false
	if g.wings.out_there(i): return g.wings.jockeys(k)
	var ahead: Vector3 = g.forward(i)
	if g.spot(i).dot(ahead) < 6.0 or g.since_loss[t] < g.plans[t].counter: return false
	var gap: Vector3 = g.spot(k)-g.spot(i)
	if gap.length() > 6.5 or gap.dot(ahead) < -.2 or g.facing[i].dot(ahead) < .1: return false
	# A touch that is too long is theirs.
	if g.ground().distance_to(g.spot(i)) > 1.25: return false
	var patience: float = lerpf(.05,1.5,wits(k))
	if covered(t): patience *= .30
	return held[t] < patience

func covered(t: int) -> bool:
	var i: int = g.possession
	var k: int = cover[t]
	return k >= 0 and i >= 0 and g.spot(k).distance_to(g.spot(i)) < COVERED and (g.spot(k)-g.spot(i)).dot(g.forward(i)) > .5

## Between the ball and the goal, close when a shot is on.
func hold_up(k: int) -> Vector3:
	var i: int = g.possession
	if g.wings.out_there(i): return g.wings.hold_up(k)
	var at: Vector3 = g.spot(i)+g.velocity[i]*.26
	var home: Vector3 = (g.forward(i)*51.0-at).normalized()
	return at+home*lerpf(1.9,1.25,danger(i))

# ---- the second man ----

func _covers(t: int) -> int:
	var i: int = g.possession
	if i < 0 or i/11 == t or i%11 == 0 or g.sets.live > 0 or g.spot(i).dot(g.forward(i)) < 12.0: return -1
	var to := behind(i)
	var best := 9.0
	var pick := -1
	for k in range(t*11+1,t*11+11):
		if k == g.chase[t] or k == g.pressure[t] or k == g.swarm[t] or k == g.controlled or g.stats[k].reds or g.tackles.down(k) or g.slot_for(k) > 7: continue
		if wits(k) < .22: continue	# does not see it
		var cost: float = g.spot(k).distance_to(to)-(1.5 if k == cover[t] else 0.0)
		# Nobody leaves a man alone in front of the goal for it.
		var runner: int = g.marks[k]
		if runner >= 0 and runner/11 != t and g.spot(runner).distance_to(g.forward(i)*52.5) < 17.0: cost += 5.0
		if cost < best:
			best = cost
			pick = k
	return pick

## A few steps behind the duel, on the way to the goal.
func behind(i: int) -> Vector3:
	var at: Vector3 = g.spot(i)+g.velocity[i]*.35
	var way: Vector3 = g.forward(i)*50.0-at
	return at+way.normalized()*minf(5.2,way.length()*.5)

# ---- where they stand ----

## The place of block.gd as this player finds it: a little wrong, or in the way of the pass.
func stands(k: int, place: Vector3) -> Vector3:
	var t := k/11
	if g.possession < 0 or g.possession/11 == t or k%11 == 0: return place
	if cover[t] == k: return behind(g.possession)+slip(k)*.5
	var out := place+slip(k)
	var runner: int = g.marks[k]
	if runner >= 0 and runner/11 != t and g.spot(runner).distance_to(place) < 6.0:
		# Half a step towards the ball, where the pass has to come through.
		var way: Vector3 = g.ground()-g.spot(runner)
		if way.length() > 6.0: out += way.normalized()*.9*wits(k)
	return out.clamp(Vector3(-51,0,-33),Vector3(51,0,33))
