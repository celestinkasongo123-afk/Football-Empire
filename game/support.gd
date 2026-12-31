extends RefCounted
## Team mates of the one on the ball do not wait in the shadow of an opponent. The nearest ones
## take a few steps to where a pass can reach them, and somebody is always there to go back to.

const LOOK := .35	# seconds between two looks
const NEAR := 5	# how many of them help
const STEP := 5.0	# metres they leave their place for it
const LEAST := 7.5	# nobody comes closer to the ball than this

var g	# the match
var rest := 0.0
var steps := {}	# player -> how far they stand off their usual place

func _init(game) -> void: g = game

func clear() -> void:
	rest = 0.0
	steps = {}

func shift(i: int) -> Vector3: return steps.get(i,Vector3.ZERO)

func tick(dt: float) -> void:
	rest -= dt
	if rest > 0.0: return
	rest = LOOK
	var i: int = g.possession if g.possession >= 0 else g.target
	if i < 0 or g.throw_in or g.sets.live > 0 or g.keeper_holds() or g.breaks.waiting():
		steps = {}
		return
	var side := i/11
	var ball: Vector3 = g.spot(i)+g.velocity[i]*.5
	var close := []
	for j in range(side*11+1,side*11+11):
		if j == i or j == g.controlled or g.stats[j].reds or g.tackles.down(j) or g.craft.dashes(j) or g.craft.offers_to(j): continue
		var far: float = g.station(j).distance_to(ball)
		if far < 36.0: close.append([far,j])
	close.sort()
	var next := {}
	var taken: Array[Vector3] = []
	for pair in close.slice(0,NEAR):
		var place := _open(i,pair[1],ball,taken)
		if place == Vector3.INF: continue
		next[pair[1]] = place-g.station(pair[1])
		taken.append(place)
	steps = next

## The best place around where they belong: the ball gets there, there is room, and it is not far.
func _open(i: int, j: int, ball: Vector3, taken: Array[Vector3]) -> Vector3:
	var home: Vector3 = g.station(j)
	var ahead: Vector3 = g.forward(i)
	var line: float = g.offside_line(i)
	var before := shift(j)
	var best := -INF
	var place := Vector3.INF
	for n in 9:
		var step := Vector3.ZERO if n == 0 else Vector3.RIGHT.rotated(Vector3.UP,(n-1)*PI/4)*STEP
		var to := home+step
		if absf(to.x) > 50.0 or absf(to.z) > 32.0 or to.dot(ahead) > line-.5 and n > 0: continue
		var far := to.distance_to(ball)
		var worth: float = clampf(g.mind.spare(i,to,false),-3.0,2.5)*.55+minf(g.mind.room(i,to),7.0)*.22-step.length()*.10
		if far < LEAST: worth -= (LEAST-far)*.7
		for other in taken: worth -= maxf(0.0,8.0-other.distance_to(to))*.25
		if before.distance_to(step) < 1.0: worth += .55	# nobody changes their mind all the time
		if worth > best:
			best = worth
			place = to
	return place
