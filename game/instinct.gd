extends RefCounted
## A nose for goal. The computer knows how good a shot from here would be, whether legs are in
## the way and whether somebody stands better. With a good chance it shoots, above all when
## the pass came from you, and does not play one more pass because an opponent is near.

const ENOUGH := .102	# chance from which somebody shoots
const RIPE := .27	# with grass ahead they carry it until the chance is this good
var g	# the match
var squared := -9.0	# minute of the last pass across to somebody better placed

func _init(game) -> void: g = game

func clear() -> void: squared = -9.0

## The chance of a shot from this place, between 0 and 1, worked out like shoot() does it.
func worth(i: int, at: Vector3) -> float:
	var way: Vector3 = g.forward(i)*52.5-at
	var far := maxf(.1,way.length())
	way /= far
	return .96*exp(-far/11.5)*maxf(.1,way.dot(g.forward(i)))/g.dispersion(i,way,"finishing")*open(i,at)

## How much of the goal can be seen past the defenders. The keeper does not count.
func open(i: int, at: Vector3) -> float:
	var way: Vector3 = g.forward(i)*52.5-at
	var far := way.length()
	way = way.normalized()
	var free := 1.0
	for k in range((1-i/11)*11+1,(1-i/11)*11+11):
		if g.stats[k].reds or g.tackles.down(k): continue
		var gap: Vector3 = g.spot(k)-at
		var along := gap.dot(way)
		if along < .3 or along > minf(far-1.0,12.0): continue
		if (gap-way*along).length() < .55+along*.05: free *= .58
	return free

func served(i: int) -> bool: return g.controlled >= 0 and g.previous == g.controlled and i/11 == g.controlled/11

## How often somebody aims for a corner instead of just at the goal. A good pass is half the finish.
func placed(i: int) -> float:
	return clampf(.18+(float(g.attributes[i].finishing)-72.0)*.009+(.58 if served(i) else 0.0),.0,.90)

## A goalkeeper who has just moved across with a pass is not set yet. The sooner the shot
## comes after it, the less they reach, most of all after a pass that opened the defence.
func surprise(i: int) -> float:
	if i == g.controlled or i%11 == 0 or g.previous < 0 or g.previous/11 != i/11: return 0.0
	# Across from the wing they have to turn and come over to the other side.
	var from: Dictionary = g.shipped
	var across: bool = from.get("by",-1) == g.previous and absf(from.at.z) > 9.0 and absf(from.at.z-g.spot(i).z) > 7.0 and from.at.dot(g.forward(i)) > 30.0
	return smoothstep(2.8,.6,g.hold)*(.38 if served(i) else .38 if across else .27)

## The one on the ball decides. True when it has left the foot, or will in a moment.
func takes(i: int) -> bool:
	if i%11 == 0 or g.throw_in or g.hold < .14 or not g.footwork.swing.is_empty(): return false
	var at: Vector3 = g.spot(i)
	if at.dot(g.forward(i)) < 25.0: return false
	var mine := worth(i,at)
	var far := at.distance_to(g.forward(i)*52.5)
	if mine < RIPE and far > 10.0 and absf(at.z) < 20.0 and clear_run(i): return true	# closer first, nobody is in the way
	if mine < _need(i): return false
	var mate := better(i,mine)
	if mate >= 0:
		squared = g.minute
		g.moment.emit("cutback",i)
		g.footwork.pass_on(i,mate,false,false,true)
		return true
	_shoot(i,at,far)
	return true

## Near the goal somebody would rather shoot from a fair position than play a pass that will
## probably not arrive. True when they do.
func rather(i: int, sure: float) -> bool:
	var at: Vector3 = g.spot(i)
	if i%11 == 0 or sure > .74 or at.dot(g.forward(i)) < 25.0 or not g.footwork.swing.is_empty(): return false
	if worth(i,at) < _need(i)*.60: return false
	_shoot(i,at,at.distance_to(g.forward(i)*52.5))
	return true

## Whether a shot from here is worth giving the ball away for. Against a side that stands well
## and with others on their way, somebody waits for more than half a chance.
func fair(i: int) -> bool:
	if g.assault.quick(i/11) or served(i): return true
	return worth(i,g.spot(i)) > _need(i)*lerpf(.60,.40,g.assault.arrived(i/11))

func _need(i: int) -> float:
	var need: float = ENOUGH*(1.0+.32*(g.rigor(i)-1.0))
	var side := i/11
	if served(i): need *= .64
	var rival: int = g.nearest(1-side,g.spot(i))
	if rival >= 0 and g.spot(rival).distance_to(g.spot(i)) < 2.2: need *= .86	# now or never
	if g.minute > 78 and [g.home,g.away][side] < [g.home,g.away][1-side]: need *= .84
	need *= 1.0-.18*smoothstep(7.0,15.0,g.assault.set_for[side])	# round and round the box, and somebody has a go
	if g.plans[side].recycle: need *= 1.10
	need *= 1.0-g.plans[side].shoot*.03
	# With team mates on their way into the box there is something better to come.
	if not g.assault.quick(side) and not served(i): need *= 1.0+.18*(1.0-g.assault.arrived(side))
	need *= 1.0+.22*smoothstep(18.0,25.0,g.spot(i).distance_to(g.forward(i)*52.5))	# from far out only a really good one
	if g.controlled >= 0 and side != g.controlled/11: need *= 1.12	# whoever plays against you looks twice
	return need*(1.18 if g.slot_for(i) < 6 else 1.0)

func _shoot(i: int, at: Vector3, far: float) -> void:
	var keeper: int = (1-i/11)*11
	g.footwork.shot(i,"chip" if g.spot(keeper).dot(g.forward(i)) < 45.5 and far > 11 else "finesse" if absf(at.z) > 9 else "low" if far < 17 and g.flair.randf() < .22 else "standard")

## Grass ahead and nobody close enough to spoil it.
func clear_run(i: int) -> bool:
	var at: Vector3 = g.spot(i)
	var way: Vector3 = (g.forward(i)*50.0-at).normalized()
	for k in range((1-i/11)*11+1,(1-i/11)*11+11):
		if g.stats[k].reds or g.tackles.down(k): continue
		var gap: Vector3 = g.spot(k)-at
		var along := gap.dot(way)
		if gap.length() < 1.7 or along > -.5 and along < 7.5 and (gap-way*along).length() < 1.6+along*.22: return false
	return true

## Somebody near who only has to push it in, or -1. Once in a move is enough.
func better(i: int, mine: float) -> int:
	if absf(g.minute-squared) < 1.2: return -1
	var pick := -1
	var best := mine*1.5+.05
	for j in range(i/11*11+1,i/11*11+11):
		if j == i or g.stats[j].reds or g.tackles.down(j) or g.ahead_of_line(i,j): continue
		var to: Vector3 = g.spot(j)+g.velocity[j]*.4
		var far := to.distance_to(g.spot(i))
		if far < 4.0 or far > 17.0 or to.dot(g.forward(i)) < 32.0 or not g.lane_open(i,to): continue
		var value := worth(j,to)*(.72 if j == g.previous else .85)
		if value > best:
			best = value
			pick = j
	return pick
