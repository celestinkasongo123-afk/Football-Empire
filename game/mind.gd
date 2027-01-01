extends RefCounted
## What somebody does with the ball. Running with it, every team mate along the ground, through
## the air or into their run, and getting rid of it are all compared by one measure: how near
## a goal it brings the side when it works, and how near one the others when it does not.
## The shape of place() and what professionals do when nobody is close come from a study of
## real matches, see DATA_SOURCES.md. The numbers here are rounded by hand.

const THINK := .12	# seconds between two looks up
const STRIDE := 5.7	# metres a second with the ball
const TURNS := [0.0,.45,-.45,.95,-.95,1.6,-1.6,2.5,-2.5]
const PACE := 13.0	# metres a second of a ball along the ground, on its way
const FIRM := 16.8	# and of one that is hit firmly
const CROSS := .022	# a place beside the box with team mates in it
const LINE := .024	# and what it is worth more by the goal line, where everybody has to turn round
const WING := 2.1	# what a free man out wide is worth when they all stand in the middle
const KEEP := .056	# what it is worth to have the ball in their half, with time to look for a way

var g	# the match
var who := -1
var rest := 0.0
var way := Vector3.ZERO	# where the one on the ball runs
var age := 9.0
var looks := 0.0	# seconds on the ball before they have seen what is on
var more := 0.0	# how many besides the nearest could reach the ball of the last spare()
var last := {}	# the last decision and what it was compared with

func _init(game) -> void: g = game

func clear() -> void:
	who = -1
	rest = 0.0
	way = Vector3.ZERO
	age = 9.0
	last = {}

## How near a goal the ball is at this place. `depth` counts from the centre line towards the
## goal that is attacked, `wide` from the middle.
static func place(depth: float, wide: float) -> float:
	var short := maxf(0.0,52.5-depth)
	var far := maxf(.5,Vector2(short,wide).length())
	return .0115*exp(.0185*depth)*(1.0-.22*pow(minf(1.0,absf(wide)/34.0),1.5))+.42*exp(-far/7.0)*(.35+.65*short/far)

## Where the one on the ball runs, with a small step round whoever is right in the way.
func course(i: int) -> Vector3:
	var push := Vector3.ZERO
	for k in range((1-i/11)*11+1,(1-i/11)*11+11):
		if g.stats[k].reds or g.tackles.down(k): continue
		var gap: Vector3 = g.spot(k)-g.spot(i)
		var ahead := gap.dot(way)
		if ahead < .3 or ahead > 4.5: continue
		var aside := gap-way*ahead
		if aside.length() > 2.0: continue
		push += (-aside.normalized() if aside.length() > .15 else Vector3(0,0,1 if g.spot(i).z < 0 else -1))*(1-ahead/4.5)*(1.1-aside.length()*.35)
	var line := (way+push).normalized()
	if absf(g.spot(i).z) > 30.5 and signf(line.z) == signf(g.spot(i).z): line.z = 0.0
	return line*8.0

func value(i: int, at: Vector3) -> float: return place(at.dot(g.forward(i)),at.z)

## What it costs to lose it there: the others are that far on their way, and we are not in place.
func loss(i: int, at: Vector3) -> float:
	var cost := place(-at.dot(g.forward(i)),at.z)*.92+.001
	cost *= 1.0+.6*smoothstep(-16.0,-36.0,at.dot(g.forward(i)))	# a square pass in front of the own goal
	if not g.assault.quick(i/11): cost *= 1.5	# they are all in place, so no gifts
	return cost*(1.0-.22*g.mentality(i/11))*(1.0-1.1*g.plans[i/11].forward)

## Metres of grass towards goal before somebody of the others stands there, 16 at most.
func grass(i: int, at: Vector3) -> float:
	var ahead: Vector3 = (g.forward(i)*56.0-at).normalized()
	var free := 16.0
	for k in range((1-i/11)*11+1,(1-i/11)*11+11):
		if g.stats[k].reds or g.tackles.down(k): continue
		var gap: Vector3 = g.spot(k)-at
		var along := gap.dot(ahead)
		if along > -.5 and along < free and (gap-ahead*along).length() < 2.2+along*.42: free = maxf(0.0,along)
	return free

func room(i: int, at: Vector3) -> float:
	var rival: int = g.nearest(1-i/11,at)
	return g.spot(rival).distance_to(at) if rival >= 0 else 20.0

## A place with somebody of ours on the ball: where it is, how much room there is, and the
## grass in front, for that is ground already won.
func stand(i: int, at: Vector3, space: float) -> float:
	var on: Vector3 = at+(g.forward(i)*52.5-at).limit_length(1.0)*minf(grass(i,at),14.0)*.36
	return (value(i,on)+keeping(i,at)+_byline(i,at))*(.86+.24*smoothstep(.5,7.0,space))*pow(.88,maxf(0.0,crowd(i,at)-1.0))

## Beside the box a place is worth a cross as well, the more of ours have arrived in there.
func _byline(i: int, at: Vector3) -> float:
	if g.assault.quick(i/11) or absf(at.z) < 13.0: return 0.0
	var depth: float = at.dot(g.forward(i))
	return (CROSS*smoothstep(20.0,38.0,depth)*smoothstep(13.0,20.0,absf(at.z))+LINE*smoothstep(37.0,46.0,depth)*smoothstep(29.0,23.0,absf(at.z)))*(.35+.65*g.assault.arrived(i/11))

## Near their box having the ball is worth something in itself, as long as there is time:
## the next chance comes from it. Not in a break, when only the goal counts.
func keeping(i: int, at: Vector3) -> float:
	return 0.0 if g.assault.quick(i/11) else KEEP*smoothstep(-16.0,6.0,at.dot(g.forward(i)))

## How many of the others are around a place, those between it and the goal most of all.
func crowd(i: int, at: Vector3) -> float:
	var ahead: Vector3 = g.forward(i)
	var many := 0.0
	for k in range((1-i/11)*11+1,(1-i/11)*11+11):
		if g.stats[k].reds or g.tackles.down(k): continue
		var gap: Vector3 = g.spot(k)-at
		var far := gap.length()
		if far < 8.0: many += smoothstep(8.0,4.0,far)*(1.0 if gap.dot(ahead) > -1.0 else .45)
	return many

## Whether nobody disturbs the one on the ball and there is somewhere to go.
func unhindered(i: int) -> bool: return room(i,g.spot(i)) > 4.0 and grass(i,g.spot(i)) > 7.0

# ---- running with it ----

## Seconds until the first opponent could be there when somebody runs that way.
func _met(i: int, toward: Vector3) -> Array:
	var at: Vector3 = g.spot(i)
	var lag: float = .15*(1.0-g.facing[i].dot(toward))
	var stride: float = STRIDE*g.assault.pace(i)
	var first := 9.0
	var by := -1
	for k in range((1-i/11)*11+1,(1-i/11)*11+11):
		if g.stats[k].reds or g.tackles.down(k): continue
		# Whoever goes for the ball sprints, the others keep an eye on their place.
		var hunts: bool = k == g.chase[1-i/11] and not g.contain[1-i/11] or k == g.pressure[1-i/11] or k == g.swarm[1-i/11]
		var slow: float = clampf(g.cooldown[k],0.0,1.2)+(.10 if hunts else .34)
		var quick := 7.0 if hunts else 5.2
		var from: Vector3 = g.spot(k)
		if from.distance_squared_to(at) > 420.0: continue
		for n in range(1,9):
			var t := n*.18
			if t >= first: break
			var there: Vector3 = at+toward*stride*maxf(0.0,t-lag)
			if from.distance_to(there) < 1.25+quick*maxf(0.0,t-slow):
				first = t
				by = k
				break
	return [first,by]

## Where a run leads: to the goal, and from out wide down the line first, until there is an
## angle for the ball inside.
func _aim(i: int, at: Vector3) -> Vector3:
	var depth := at.dot(g.forward(i))
	if g.craft.alone(i): return g.forward(i)*50.5
	# Beside the middle straight on, and towards the goal only when it gets near.
	if absf(at.z) < g.wings.WIDE: return g.forward(i)*50.5+Vector3.BACK*at.z*.8*smoothstep(6.0,11.0,absf(at.z))*smoothstep(30.0,14.0,depth)
	return g.wings.aim(i)

func _run(i: int) -> Dictionary:
	var at: Vector3 = g.spot(i)
	var goal: Vector3 = (_aim(i,at)-at).normalized()
	var best := {"ev":-INF,"way":goal,"met":0.0,"by":-1}
	var here := value(i,at)+keeping(i,at)*.22
	# The longer somebody keeps it with others in front, the better they are placed.
	var stride: float = STRIDE*g.assault.pace(i)
	var slow := .28*smoothstep(.6,2.2,g.hold)*smoothstep(12.0,6.0,maxf(grass(i,at),g.wings.road(i)*1.4 if g.wings.out_there(i) else 0.0))+.30*smoothstep(2.8,1.1,room(i,at))+.22*smoothstep(3.0,6.5,g.hold)
	for turn in TURNS:
		var toward := goal.rotated(Vector3.UP,turn)
		var there := at+toward*STRIDE*1.3
		if absf(there.x) > 51.3 or absf(there.z) > 32.6: continue
		var meets := _met(i,toward)
		var spare: float = meets[0]-.38
		var ev := 0.0
		if spare > .28 or meets[1] < 0:
			# Free to run for that long, and there is still time for a pass afterwards.
			var to := at+toward*stride*minf(spare,1.35)
			ev = .985*stand(i,to,clampf((spare-.3)*5.0,0.0,6.0))-.015*loss(i,to)
		else:
			var win := duel(i,meets[1],toward)
			var past := at+toward*4.6
			ev = win*stand(i,past,3.0)-(1.0-win)*loss(i,at)
		# With somebody on them in a moment the next pass is a bad one, so not that far.
		ev -= here*.42*smoothstep(.95,.40,meets[0])
		# Straight at the space, not along it.
		ev += here*(.09+.26*(cos(turn)-1.0)+.05*g.facing[i].dot(toward)+(.05 if way.dot(toward) > .9 else 0.0)-slow)
		if ev > best.ev: best = {"ev":ev,"way":toward,"met":meets[0],"by":meets[1]}
	return best

## The chance of getting past somebody who is there in time.
func duel(i: int, k: int, toward: Vector3) -> float:
	var gap: Vector3 = g.spot(k)-g.spot(i)
	var chance: float = .46+(g.attributes[i].control-g.attributes[k].defending)*.010
	if gap.dot(toward) < -.3: chance += .22*smoothstep(2.4,.6,g.hold)	# from behind they follow, for a while
	if g.craft.dares(i): chance += .24
	# Past one there is the next.
	chance -= .13*maxf(0.0,crowd(i,g.spot(i)+toward*4.0)-1.0)
	return clampf(chance,.12,.93)

# ---- giving it to somebody ----

## Metres to spare for a ball to this place, over everybody who could reach it on its way.
func spare(i: int, to: Vector3, high: bool, pace := PACE) -> float:
	var from: Vector3 = g.ground()
	var length := from.distance_to(to)
	var travel: float = g.loft_time(length) if high else length/pace
	var free := 12.0
	more = -1.0
	for k in range((1-i/11)*11,(1-i/11)*11+11):
		if g.stats[k].reds or g.tackles.down(k): continue
		var at: Vector3 = g.spot(k)+g.velocity[k]*.18
		if at.distance_squared_to(from) > 3600.0: continue
		var own := 12.0
		if not high:
			var near := Geometry3D.get_closest_point_to_segment(at,from,to)
			var along := near.distance_to(from)
			own = near.distance_to(at)-.75-maxf(0.0,along/pace-.16)*4.6
		own = minf(own,at.distance_to(to)-(1.3+maxf(0.0,travel-.25)*(3.6 if high else 4.6)))
		free = minf(free,own)
		more += smoothstep(1.6,-.6,own)
	more = maxf(0.0,more)
	return free

## How sure this ball arrives.
func arrives(i: int, to: Vector3, high: bool, room_for: float) -> float:
	var length: float = g.ground().distance_to(to)
	var feet: float = (g.attributes[i].passing-74)*.022
	var near := room(i,g.spot(i))
	if not high: room_for -= more*.85	# two of them reach more than one
	var hurry := .30*smoothstep(3.0,1.0,near)+.35*maxf(0.0,-g.facing[i].dot((to-g.spot(i)).normalized()))
	var sure := (2.1+minf(room_for,5.0)*.68 if not high else -1.15+minf(room_for,7.0)*.33+.55*smoothstep(6.0,10.0,room_for)-length*.008)+feet-hurry
	return 1.0/(1.0+exp(-sure+g.elements.trouble(length,high)))

## Every team mate, along the ground, into the run or high. The best one, with what it is worth.
func pass_for(i: int) -> Dictionary:
	var best := {"ev":-INF,"to":-1}
	var side := i/11
	var ahead: Vector3 = g.forward(i)
	var at: Vector3 = g.spot(i)
	var here := value(i,at)
	var plan: Dictionary = g.plans[side]
	var front := grass(i,at)
	var line: float = g.offside_line(i)
	var alone := room(i,at)
	var through: bool = g.craft.alone(i)
	for j in range(side*11,side*11+11):
		if j == i or g.stats[j].reds or g.tackles.down(j) or not g.exempt and g.ahead_of_line(i,j): continue
		var gap: Vector3 = g.spot(j)-at
		var far := gap.length()
		if far < 4.5 or far > 52.0: continue
		var keeper := j%11 == 0
		if keeper and (at.dot(ahead) > -12.0 or far > 32.0): continue
		var moves: Vector3 = g.velocity[j]
		var shapes := [[false,false],[true,false]]
		if not keeper and moves.dot(ahead) > 1.8 and line-g.spot(j).dot(ahead) < 9.0 and line < 40.0 and g.slot_for(j) >= 5: shapes.append([false,true])
		# Down the line, for somebody who comes past on the wing.
		elif g.assault.names.get(j,"") == "line past" and moves.dot(ahead) > 2.4 and g.spot(j).dot(ahead) > at.dot(ahead)-5.0 and g.spot(j).dot(ahead) < 41.0: shapes.append([false,true])
		for shape in shapes:
			var high: bool = shape[0]
			var lead: bool = shape[1]
			if high and (far < 22.0 or keeper) or not high and far > 36.0: continue
			var to: Vector3 = g.spot(j)+moves*(minf(1.1,far/14.0) if not high else minf(1.6,g.loft_time(far)))*.8
			if lead: to = g.spot(j)+ahead*clampf(far*.32,3.5,9.5)
			var firm := false
			to = to.clamp(Vector3(-51,0,-33),Vector3(51,0,33))
			var over := spare(i,to,high)
			var sure := arrives(i,to,high,over)
			if not high and not lead and far > 14.0:
				# Hit firmly it gets past more of them, but it is harder to play and to take.
				var past := spare(i,to,false,FIRM)
				var then: float = arrives(i,to,false,past)-.03-(80.0-g.attributes[i].passing)*.0012
				if then > sure+.02:
					firm = true
					sure = then
					over = past
			if not through and g.assault.early(i,to,g.instinct.worth(j,to)*sure): continue
			# Past somebody who stands in the way it works more often than it looks. Nobody plays it.
			if not high and not g.lane_open(i,to): sure *= .72
			if lead and over < -.4 or high and over < 1.5: continue
			var gain := stand(i,to,maxf(0.0,room(i,to)-far/13.0*2.0))
			if to.dot(ahead) > 30.0 and absf(to.z) < 17.0: gain = maxf(gain,.62*g.instinct.worth(j,to))
			if keeper: gain *= .75
			var forward := (to-at).dot(ahead)
			# Nobody goes back while there is grass ahead and nobody near.
			if forward < -2.0 and through: continue
			if forward < -2.0: gain *= 1.0-.30*smoothstep(4.0,10.0,front)*smoothstep(2.0,5.0,alone)
			var ev := sure*gain-(1.0-sure)*loss(i,to)
			ev += here*_taste(i,j,plan,far,forward,high)
			if ev > best.ev: best = {"ev":ev,"to":j,"high":high,"lead":lead,"sure":sure,"spare":over,"far":far,"forward":forward,"firm":firm}
	return best

## What this side likes, in parts of what the ball is worth now.
func _taste(i: int, j: int, plan: Dictionary, far: float, forward: float, high: bool) -> float:
	var taste: float = -absf(far-plan.reach)*(.009 if plan.recycle else .004)+plan.forward*clampf(forward,-15.0,25.0)*.020
	if high: taste += plan.lob*.026-.20
	var slot: int = g.slot_for(j)
	if slot in [1,4,8,10]: taste += plan.wide*.012+g.craft.outside(j)*.018
	elif slot == g.CENTRE: taste += plan.target*.014
	# Through the middle there is no way when they all stand there. The free one out wide is it.
	if absf(g.spot(j).z) > 17.0 and not g.assault.quick(i/11) and g.spot(j).dot(g.forward(i)) > -6.0:
		# Not back to them while there is still grass ahead.
		var free: float = smoothstep(2.0,5.5,room(j,g.spot(j)))*maxf(smoothstep(-5.0,1.0,forward),smoothstep(8.0,4.0,grass(i,g.spot(i)))*.6)
		taste += (WING+plan.wide*.02)*(1.0+plan.get("focus",0.0))*free*smoothstep(.2,1.6,crowd(i,g.spot(i)+g.forward(i)*6.0))*(1.0 if absf(g.spot(i).z) < 15.0 else .60)
		# Over to the other side, for those who can hit it.
		if high and far > 24.0: taste += .30*smoothstep(6.0,10.0,room(j,g.spot(j)))*smoothstep(66.0,80.0,g.attributes[i].passing)
	# One side comes first when they have been told so.
	if plan.get("side",0) != 0 and absf(g.spot(j).z) > 12.0: taste += .40 if signf(g.spot(j).z*g.forward(i).x) == plan.side else -.25
	taste += (g.energy[j]-.6)*.05
	# Whoever keeps running after a pass wants it back, most of all when you have asked for it.
	if g.craft.dashes(j): taste += .9 if g.craft.runs[i/11].has("sure") else .08
	if j == g.previous and g.hold < 1.6 and not g.craft.dashes(j): taste -= .10
	if g.mode == "player" and j == g.STAR and i < 11 and i != g.controlled:
		# They look for you when you are free. Near goal nobody gives it straight back, unless
		# you have kept running.
		if g.previous == j and g.spot(i).dot(g.forward(i)) > 14.0 and not g.craft.dashes(j): taste -= .20
		else: taste += clampf(room(j,g.spot(j))-1.8,0.0,4.0)*(.072+g.bond*.03)+g.bond*.08+(.08 if i == g.friend else 0.0)
	return taste

# ---- the decision ----

## True when the ball is on its way, or will be in a moment.
func choose(i: int) -> bool:
	if who != i:
		who = i
		rest = 0.0
		way = Vector3.ZERO
		looks = g.hold+_glance(i)
	rest -= g.tick
	age += g.tick
	if rest > 0.0: return false
	# On the easy levels the other side sees things a little later.
	rest = THINK*(1.0+.45*maxf(0.0,2.0-g.hardness) if i >= 11 and g.staffed() else 1.0)
	var at: Vector3 = g.spot(i)
	var here := value(i,at)
	var run := _run(i)
	way = run.way
	age = 0.0
	var give := pass_for(i)
	var cross: Dictionary = g.wings.delivery(i)
	var plan: Dictionary = g.plans[i/11]
	var near := room(i,at)
	var hurried: bool = run.met < .55 or near < 1.8
	# Before anybody is close they look first. A side that keeps the ball lets go sooner.
	# Nobody reads it perfectly, least of all those who cannot pass.
	give.ev += here*g.flair.randf_range(-1.0,1.0)*clampf(.10-(g.attributes[i].passing-60.0)*.0025,.02,.12)
	var wait: float = 0.0 if hurried else here*(.02+.14*clampf(1.0-g.hold/maxf(.4,plan.patience),0.0,1.0))
	if g.turnover > 0 and g.hold > .45: wait *= .4
	# With the others in place a moment more for the one who has it. A side that lives on
	# quick passes needs less of it.
	elif not hurried and not g.assault.quick(i/11): wait += (here+keeping(i,at)*.5)*.34*clampf(1.0-g.hold/(.8 if plan.recycle else 1.5),0.0,1.0)
	last = {"by":i,"run":run,"pass":give,"near":near,"hurried":hurried,"what":"run","here":here}
	if hurried and at.dot(g.forward(i)) < -17.0 and not g.craft.alone(i) and maxf(run.ev,give.ev) < _away(i,at): return _rid(i,near)
	# Sides that like it direct look for their striker when the short way is not on.
	if plan.lob >= 5.0 and at.dot(g.forward(i)) < 2.0 and g.hold > plan.patience*.4 and not unhindered(i) and (give.to < 0 or give.forward < 5.0 or give.sure < .84):
		var striker: int = g.at_slot(i/11,g.CENTRE)
		if not g.flagged_ahead(i,striker) and (g.spot(striker)-at).dot(g.forward(i)) > 16.0:
			last.what = "direct"
			g.footwork.pass_on(i,striker,true)
			return true
	# A ball into the middle as soon as it is the best there is, but nobody hits it into a leg.
	if cross.to >= 0 and g.hold > .30 and cross.ev > maxf(run.ev,give.ev)+wait*.5 and not g.wings.goes_on(i,cross):
		if g.instinct.rather(i,cross.sure):
			last.what = "shot"
			return true
		last.what = cross.kind
		g.wings.deliver(i,cross)
		return true
	# You have asked for it back and are on your way: no looking around, if it can get there.
	var owed: bool = give.to >= 0 and g.craft.dashes(give.to) and g.craft.runs[i/11].has("sure") and give.sure > .55 and g.hold > .12
	if not owed:
		if g.hold < looks and near > 1.6 and not through_on(give): return false
		if give.to < 0 or give.ev <= run.ev+wait: return false
	if g.instinct.rather(i,give.sure):
		last.what = "shot"
		return true
	last.what = "pass"
	g.footwork.pass_on(i,give.to,give.high,give.lead,not give.high and not give.lead and (give.firm or hurried and give.far > 12.0))
	return true

## How long somebody looks before they pass. Professionals need 1.2 seconds in the middle from
## receiving it to playing it, one with an opponent close, and a quarter of them less than half.
func _glance(i: int) -> float:
	var sharp: float = clampf((g.attributes[i].passing+g.attributes[i].control-130.0)*.010,-.1,.45)
	var time: float = pow(g.flair.randf(),1.35)*1.55*(1.12-sharp)
	if g.assault.quick(i/11): time *= .62
	if g.plans[i/11].recycle: time *= .68
	return time*lerpf(.55,1.0,smoothstep(1.5,4.5,room(i,g.spot(i))))

## Somebody is through behind the defence. That is seen at once.
func through_on(give: Dictionary) -> bool: return give.get("lead",false) and give.get("sure",0.0) > .7

## Out of danger: mostly the others get it, but a long way from our goal.
func _away(i: int, at: Vector3) -> float:
	var there: Vector3 = at+g.forward(i)*32.0
	return .30*value(i,there)-.70*loss(i,there)

func _rid(i: int, near: float) -> bool:
	last.what = "clear"
	if near < 3.0 and g.ricochet.to_touch(i): return true
	var pick := -1
	var most := -INF
	for k in range(i/11*11+1,i/11*11+11):
		if g.flagged_ahead(i,k) or (g.spot(k)-g.spot(i)).dot(g.forward(i)) < 10.0: continue
		var worthy: float = room(i,g.spot(k))+absf(g.spot(k).z)*.06+(g.spot(k)-g.spot(i)).dot(g.forward(i))*.12
		if worthy > most:
			most = worthy
			pick = k
	if pick < 0: return false
	g.footwork.pass_on(i,pick,true)
	return true
