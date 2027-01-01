extends RefCounted
## The side with the ball in the other half: who goes into the box and to which place there, and
## who keeps the pitch wide, so that there is always a way round. In real matches there are 1.7
## men in the box while the ball is in the last third, nearly three when it is deep, and two
## thirds of the play there is out wide. See DATA_SOURCES.md.

const LOOK := .3	# seconds between two looks
const FROM := 2.0	# metres beyond the centre line from which it starts

var g	# the match
var rest := 0.0
var past_outside := false	# round the back of the winger, not through the gap inside
var spots := {}	# player -> where they belong now
var names := {}	# player -> what that place is called
var open := [true,true]	# whether the others are out of place, so that it pays to be quick
var set_for := [0.0,0.0]	# seconds for which they have been in place
var up := [1.0,1.0]	# how many of ours have come up, see ready()
var waited := [0.0,0.0]	# seconds spent waiting for them

func _init(game) -> void: g = game

func clear() -> void:
	rest = 0.0
	spots = {}
	names = {}
	open = [true,true]
	set_for = [0.0,0.0]
	up = [1.0,1.0]
	waited = [0.0,0.0]

## Vector3.INF for everybody who has nothing to do there.
func place(i: int) -> Vector3: return spots.get(i,Vector3.INF)

func tick(dt: float) -> void:
	rest -= dt
	if rest > 0.0: return
	rest = LOOK
	look()

## Straight at them, or take your time? Right after the ball has been won, with few of them
## between the ball and their goal, or with the match running away it is quick. With their
## block in place there is no hurry: the others have to arrive first.
func quick(t: int) -> bool: return open[t]

func _weigh_up() -> void:
	var t: int = g.last_touch/11 if g.last_touch >= 0 else -1
	for side in 2:
		if side != t:
			open[side] = true
			set_for[side] = 0.0
			waited[side] = 0.0
			up[side] = 1.0
	if t < 0: return
	var ahead: Vector3 = g.forward(t*11)
	var depth: float = g.ground().dot(ahead)
	var between := 0
	var along := 1
	for k in range((1-t)*11+1,(1-t)*11+11): between += int(not g.stats[k].reds and g.spot(k).dot(ahead) > depth+1.0)
	for j in range(t*11+1,t*11+11): along += int(j != g.possession and not g.stats[j].reds and g.spot(j).dot(ahead) > depth-2.0)
	# A break is on with nearly as many as they have left. Whoever has started one goes on
	# with it as long as it is not hopeless.
	var margin := 1 if open[t] else 2
	var rush: bool = g.turnover > 0.0 or between <= 2 or along >= between+margin and between <= 4 or g.minute > 84.0 and g.mentality(t) > 0 and g.plans[t].lob > -5.0
	# In front near the end nobody runs into a counter-attack.
	if g.mentality(t) < 0 and g.minute > 75.0: rush = between <= 2
	open[t] = rush
	set_for[t] = 0.0 if rush else set_for[t]+LOOK
	_count_up(t)

## How far those who go into the box have got, from 0 to 1. 1 when nobody is on the way.
func arrived(t: int) -> float:
	var many := 0
	var there := 0.0
	for j in spots:
		if j/11 != t or names[j].begins_with("line"): continue
		many += 1
		there += smoothstep(11.0,3.0,g.spot(j).distance_to(spots[j]))
	return there/many if many else 1.0

func look() -> void:
	_weigh_up()
	var before := names
	spots = {}
	names = {}
	var i: int = g.possession if g.possession >= 0 else g.target
	if i < 0 or i%11 == 0 or g.sets.live > 0 or g.throw_in or g.breaks.waiting(): return
	var t := i/11
	var ahead: Vector3 = g.forward(i)
	var at: Vector3 = g.spot(i) if g.possession >= 0 else g.lead_target
	var depth := at.dot(ahead)
	if depth < FROM: return
	var line: float = g.offside_line(i)-.6
	var late := smoothstep(17.0,38.0,depth)	# the nearer the ball is to the corner, the deeper they go
	var side := signf(at.z) if absf(at.z) > 3.0 else 1.0
	var box := []
	if absf(at.z) > 13.0:
		box = [["near",lerpf(39.0,47.0,late),side*lerpf(1.0,3.4,late)],["far",lerpf(38.0,46.5,late),-side*lerpf(9.0,5.8,late)],
			["spot",lerpf(31.0,40.0,late),-side*1.6],["edge",lerpf(22.0,34.5,late),side*lerpf(3.0,4.5,late)]]
	else:
		# On both sides of the one who has it, on the shoulder of the last men, and one who comes late.
		box = [["left",lerpf(38.0,46.0,late),-lerpf(8.0,5.5,late)],["right",lerpf(38.0,46.0,late),lerpf(8.0,5.5,late)],["spot",lerpf(29.0,39.0,late),-side*2.0]]
	for row in box.slice(0,_many(t,depth)): _give(row,i,ahead,line,before,[8,9,10,6,7],1.0)
	_company(i,at,ahead,depth,line,before)
	# Somebody out on the line on both sides, the nearest who has not gone inside.
	for flank in [side,-side]:
		if absf(at.z) > 17.0 and at.z*flank > 0: continue	# the ball is there already
		_give(["line %d"%int(flank),minf(_reached(i,at,ahead,depth+(9.0 if flank == side else 6.0),flank),line-1.0),flank*27.5],i,ahead,line,before,[1,4,8,10] if g.plans[t].get("backs",0) >= 0 else [8,10,6,7],1.6)

## Nobody plays alone out there: one goes past on the outside, one offers a short ball inside.
func _company(i: int, at: Vector3, ahead: Vector3, depth: float, line: float, before: Dictionary) -> void:
	if absf(at.z) < 17.0 or quick(i/11) or depth > 45.0: return
	var side := signf(at.z)
	# Where the winger does not go: round the back, or through the gap inside.
	var outside: bool = absf(at.z) < 24.0 or absf(at.z) < 29.5 and g.possession == i and g.wings.way(i) == "inside"
	past_outside = outside
	var who := [1,4,8,10,6,7] if g.plans[i/11].get("backs",0) >= 0 else [8,10,6,7]	# the full-backs may be told to stay
	_give(["line past",minf(depth+9.0,line-.8),side*(31.0 if outside else 21.5)],i,ahead,line,before,who,1.2)
	_give(["line short",depth-6.0,side*maxf(10.0,absf(at.z)-11.0)],i,ahead,line,before,[1,4,5,6,7],1.0)

## How far up the line somebody has to stand so that the ball gets there: a few metres up or
## back open a way past whoever is in between.
func _reached(i: int, at: Vector3, ahead: Vector3, depth: float, flank: float) -> float:
	if quick(i/11) or g.possession < 0: return depth
	var best := -INF
	var pick := depth
	for step: float in [0.0,-4.0,4.0,-8.0]:
		var there := ahead*(depth+step)+Vector3.BACK*flank*27.0
		var gain: float = minf(g.mind.spare(i,there,false,g.mind.FIRM),3.0)-absf(step)*.10
		if gain > best:
			best = gain
			pick = depth+step
	return pick

## How many go into the box: more when it gets late and they are behind, fewer when they are
## in front or like to stay back.
func _many(t: int, depth: float) -> int:
	var many := 2 if depth < 31.0 else 3
	var plan: Dictionary = g.plans[t]
	if plan.runs > 4.0 or not plan.behind and g.mentality(t) > 0: many += 1
	if plan.behind or g.mentality(t) < 0: many -= 1
	# By the corner one more waits at the edge of the box, where the ball is pulled back to.
	if depth > 36.0 and absf(g.ground().z) > 13.0: many += 1
	return many

func _give(row: Array, i: int, ahead: Vector3, line: float, before: Dictionary, slots: Array, across: float) -> void:
	var to: Vector3 = ahead*minf(row[1],line)+Vector3.BACK*row[2]
	var best := 70.0
	var pick := -1
	for j in range(i/11*11+1,i/11*11+11):
		if j == i or j == g.controlled or spots.has(j) or g.stats[j].reds or g.tackles.down(j) or not g.slot_for(j) in slots: continue
		var gap: Vector3 = to-g.spot(j)
		var home: float = g.SHAPE[g.slot_for(j)].z*ahead.x
		var cost: float = absf(gap.dot(ahead))+absf(gap.z)*across+(1.0-g.energy[j])*7.0
		if g.slot_for(j) == g.CENTRE: cost -= 7.0
		elif g.slot_for(j) >= 8 and slots.has(6): cost -= 3.0
		if absf(home) > 15.0 and home*row[2] < 0.0: cost += 12.0	# nobody changes wings for it
		if before.get(j,"") == row[0]: cost -= 4.0
		if cost < best:
			best = cost
			pick = j
	if pick < 0: return
	spots[pick] = to
	names[pick] = row[0]

## How fast somebody runs with the ball, as a part of what they can. Not flat out into a side
## that stands well, unless there is a way through or somebody at their heels.
func pace(i: int) -> float:
	if quick(i/11) or g.craft.alone(i): return 1.0
	# Nobody in the way down the line, so off they go before the others are back.
	if g.wings.out_there(i):
		var free: float = g.wings.road(i)
		if free > 5.0: return lerpf(.80,1.0,smoothstep(5.0,9.0,free))
	var rival: int = g.nearest(1-i/11,g.spot(i))
	if rival >= 0 and g.spot(rival).distance_to(g.spot(i)) < 2.6: return lerpf(.72,1.0,up[i/11])
	# Up there somebody holds it until the others have come.
	var calm: float = lerpf(.40,.76,up[i/11]) if g.spot(i).dot(g.forward(i)) > 4.0 else .72
	# With grass in front everybody goes for it.
	return lerpf(calm,.94,smoothstep(6.0,11.0,g.mind.grass(i,g.spot(i))))

## Whether enough of them are up for an attack on a side that stands well, from 0 to 1: the
## three in front and the two behind them, on the shoulder of the last men or at least with the ball.
func ready(t: int) -> float: return up[t]

func _count_up(t: int) -> void:
	if quick(t):
		up[t] = 1.0
		return
	var i: int = g.possession if g.possession >= 0 else g.target if g.target >= 0 else t*11+9
	var ahead: Vector3 = g.forward(t*11)
	var depth: float = g.ground().dot(ahead)
	var from := minf(depth+3.0,g.offside_line(t*11+9)-9.0)
	var many := 0.0
	for j in range(t*11+1,t*11+11):
		if j == i or g.stats[j].reds or g.slot_for(j) < 6: continue
		many += smoothstep(from-9.0,from,g.spot(j).dot(ahead))
	var now := smoothstep(1.2,3.0,many)
	# Nobody waits for ever.
	up[t] = maxf(now,smoothstep(4.5,7.5,waited[t]))
	waited[t] = waited[t]+LOOK if depth > 0.0 and now < .8 else 0.0

## True when a pass or a run to this place would be too early: into the last third with nobody
## there to play with. A real chance is never too early.
func early(i: int, to: Vector3, worth: float) -> bool:
	var t := i/11
	if quick(t) or worth > .060: return false
	var ahead: Vector3 = g.forward(i)
	return to.dot(ahead) > 12.0 and (to-g.spot(i)).dot(ahead) > 5.0 and up[t] < .55
