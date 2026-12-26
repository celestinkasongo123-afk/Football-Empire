extends RefCounted
## What good players do without thinking: play it first time, give and go, pull it back from
## the goal line, switch to the free side, and take somebody on. The computer uses all of it
## for both teams. How often depends on how good they are and how the team plays.

var g	# the match
var runs := [{},{}]	# who keeps running after a pass, of each side: {by, left}
var asked := -1	# who has already thought about playing this ball first time
var sweeping := false

func _init(game) -> void: g = game

func clear() -> void:
	runs = [{},{}]
	asked = -1

func tick(dt: float) -> void:
	for t in 2:
		if runs[t].is_empty(): continue
		runs[t].left -= dt
		var mine: bool = g.possession >= 0 and g.possession/11 == t or g.possession < 0 and g.last_touch >= 0 and g.last_touch/11 == t
		if runs[t].left <= 0 or not mine or g.possession == runs[t].by: runs[t] = {}

func dashes(i: int) -> bool: return runs[i/11].get("by",-1) == i

## Where somebody runs who has just given the ball away and wants it back.
func dash(i: int) -> Vector3:
	var ahead: Vector3 = g.forward(i)
	var x := minf(g.spot(i).dot(ahead)+9.0,minf(g.offside_line(i)-.8,46.0))
	return Vector3(ahead.x*x,0,g.spot(i).z*(.82 if x > 25 else .95))

## The computer has passed. Midfielders and forwards do not stand and watch.
func passed(i: int, j: int) -> void:
	if i == g.controlled or i%11 == 0 or g.throw_in or g.slot_for(i) < 5 or g.energy[i] < .35: return
	if g.spot(i).distance_to(g.spot(j)) > 22: return
	var keen: float = .34+(.22 if g.plans[i/11].recycle else 0.0)+g.plans[i/11].runs*.02
	if g.flair.randf() < keen: runs[i/11] = {"by":i,"left":2.3}

# ---- with the ball ----

## True when something has been done with it. Called every step while the computer has it.
func play(i: int) -> bool:
	if g.throw_in or i%11 == 0: return false
	if g.hold < .09:
		if asked == i: return false
		asked = i
		return _first_time(i)
	asked = -1
	if _return(i): return true
	if _cut_back(i): return true
	if _switch(i): return true
	_take_on(i)
	return false

func _first_time(i: int) -> bool:
	if g.previous < 0 or g.ball.position.y > .55: return false
	var a: Dictionary = g.attributes[i]
	var goal: float = g.spot(i).distance_to(g.forward(i)*52.5)
	if goal < 15.0 and absf(g.spot(i).z) < 11 and g.facing[i].dot(g.forward(i)) > -.2 and g.flair.randf() < .12+(a.finishing-68)*.010:
		g.footwork.shot(i,"finesse" if g.flair.randf() < .4 else "standard",0.0,.12)
		return true
	var depth: float = g.spot(i).dot(g.forward(i))
	if depth < -22: return false
	var rival: int = g.nearest(1-i/11,g.spot(i))
	var close: bool = rival >= 0 and g.spot(rival).distance_to(g.spot(i)) < 4.0
	var keen: float = .06+(a.passing+a.control-140)*.006+(.16 if g.plans[i/11].recycle else 0.0)+(.14 if close else 0.0)
	if g.flair.randf() > keen: return false
	# Back to the one who is already running, or on to the next.
	var j: int = g.previous if dashes(g.previous) and _onside(i,g.previous) else g.receiver(i)
	if j < 0 or j%11 == 0 or g.spot(j).distance_to(g.spot(i)) > 21 or g.spot(j).distance_to(g.spot(i)) < 4: return false
	var run := dashes(j)
	# A runner leaves the marker behind, somebody standing still needs some room.
	if not run and g.keeper_margin(i,j,false) < -1.0 or not g.lane_open(i,g.spot(j)+g.velocity[j]*.5): return false
	if run: g.moment.emit("onetwo",j)
	g.footwork.pass_on(i,j,false,run,false,false,.05)
	return true

func _onside(i: int, j: int) -> bool: return g.spot(j).dot(g.forward(i)) <= g.offside_line(i)

func _return(i: int) -> bool:
	var it: Dictionary = runs[i/11]
	if it.is_empty() or it.by == i or it.left > 1.9 or not _onside(i,it.by): return false
	var gap: Vector3 = g.spot(it.by)-g.spot(i)
	if gap.length() < 5 or gap.length() > 24 or gap.dot(g.forward(i)) < -2 or g.velocity[it.by].dot(g.forward(i)) < 3.5: return false
	var to: Vector3 = g.spot(it.by)+g.velocity[it.by]*.8
	if g.flair.randf() > .10 or not g.lane_open(i,to): return false
	runs[i/11] = {}
	g.moment.emit("onetwo",it.by)
	g.footwork.pass_on(i,it.by,false,true)
	return true

# From beside the goal back to the edge of the six-yard box or the penalty spot.
func _cut_back(i: int) -> bool:
	var ahead: Vector3 = g.forward(i)
	var at: Vector3 = g.spot(i)
	if at.dot(ahead) < 42.5 or absf(at.z) < 6.5 or absf(at.z) > 21: return false
	var best := .5
	var pick := -1
	for j in range(i/11*11+1,i/11*11+11):
		if j == i or g.stats[j].reds or g.tackles.down(j): continue
		var to: Vector3 = g.spot(j)+g.velocity[j]*.45
		var depth := to.dot(ahead)
		if depth < 33 or depth > at.dot(ahead)+.3 or absf(to.z) > 12 or not g.lane_open(i,to): continue
		var rival: int = g.nearest(1-i/11,to)
		var value: float = minf(4,g.spot(rival).distance_to(to) if rival >= 0 else 4.0)-absf(to.z)*.14
		if value > best:
			best = value
			pick = j
	if pick < 0: return false
	g.moment.emit("cutback",i)
	g.footwork.pass_on(i,pick,false,false,true)
	return true

# Everybody is on this side, so over it goes to the other one.
func _switch(i: int) -> bool:
	var at: Vector3 = g.spot(i)
	if g.hold < .5 or absf(at.z) < 9 or absf(at.dot(g.forward(i))) > 34 or g.attributes[i].passing < 70: return false
	var liking: float = .22+g.plans[i/11].wide*.05+(g.attributes[i].passing-70)*.012
	if g.flair.randf() > g.tick*liking: return false
	for j in range(i/11*11+1,i/11*11+11):
		var to: Vector3 = g.spot(j)
		if j == i or g.stats[j].reds or to.z*at.z > 0 or absf(to.z) < 14 or not _onside(i,j): continue
		var far := to.distance_to(at)
		if far < 26 or far > 50 or (to-at).dot(g.forward(i)) < -8: continue
		var rival: int = g.nearest(1-i/11,to)
		if rival >= 0 and g.spot(rival).distance_to(to) < 8.5: continue
		g.footwork.pass_on(i,j,true)
		return true
	return false

# One against one. The better the feet, the more they dare, and hardly ever near their own goal.
func _take_on(i: int) -> void:
	var a: Dictionary = g.attributes[i]
	var rest: float = g.skill_rest
	if rest > 0 or a.control < 69 or not g.footwork.swing.is_empty() or g.spot(i).dot(g.forward(i)) < -8: return
	var rival: int = g.nearest(1-i/11,g.spot(i)+g.facing[i]*1.2)
	if rival < 0: return
	var gap: Vector3 = g.spot(rival)-g.spot(i)
	var before: float = gap.dot(g.facing[i])
	var daring: float = (a.control-66)*.055*(1.5 if g.slot_for(i) in [8,10] else 1.0)
	if gap.length() > 3.3 or g.flair.randf() > g.tick*daring: return
	var way: Vector3 = g.facing[i]
	if before < .3:
		# Somebody at the back while running to the line: drag it round.
		if absf(g.spot(i).z) < 24 or g.facing[i].z*g.spot(i).z < 0: return
		way = -g.facing[i]
	elif g.flair.randf() < .5:
		var aside: float = g.players[i].basis.x.dot(gap)
		var side := -1.0 if aside > 0 else 1.0
		if absf(g.spot(i).z) > 28: side = -signf(g.spot(i).z)*signf(g.players[i].basis.x.z+.0001)
		way = g.facing[i]*.45+g.players[i].basis.x*side
	g.footwork.trick(i,way)

# ---- goalkeepers off their line ----

## Whether nobody but the keeper stands between the one on the ball and the goal.
func alone(i: int) -> bool:
	var ahead: Vector3 = g.forward(i)
	var at: Vector3 = g.spot(i)
	if absf(at.z) > 17 or g.velocity[i].dot(ahead) < 2.0: return false
	for k in range((1-i/11)*11+1,(1-i/11)*11+11):
		if g.stats[k].reds or g.tackles.down(k): continue
		var gap: Vector3 = g.spot(k)-at
		if gap.dot(ahead) > -.4 and absf(g.spot(k).z-at.z*.6) < 7.5: return false
	return true

## A ball played behind the defence that the keeper reaches first. INF when it is not one.
func sweep(k: int) -> Vector3:
	if g.possession >= 0 or g.lofted or not g.rolling_pass or g.last_touch < 0 or g.last_touch/11 == k/11: return Vector3.INF
	var own: Vector3 = -g.forward(k)
	if g.flight.dot(own) < 3.0: return Vector3.INF
	var way: Vector3 = g.flight.normalized()
	var pace: float = g.flight.length()
	for n in range(1,16):
		var t := minf(n*.16,pace/g.ROLL_DECEL)
		var at: Vector3 = g.ground()+way*(pace*t-.5*g.ROLL_DECEL*t*t)
		if at.dot(own) < 36.5 or absf(at.z) > 19 or at.dot(own) > 51.5: continue
		if g.spot(k).distance_to(at) > t*6.0+.4: continue
		var rival: int = g.nearest(1-k/11,at)
		if rival >= 0 and g.spot(rival).distance_to(at) < t*7.2+1.0: return Vector3.INF
		return at
	return Vector3.INF

# ---- who to switch to ----

## The team mate the switch button would pick: near the way of the ball and behind it. With
## the stick held, somebody in that direction.
func next_man() -> int:
	var to: Vector3 = g.ground()
	if g.possession >= 11: to += g.velocity[g.possession]*.55
	elif g.air.eta > 0: to = g.air.at
	elif g.possession < 0: to += g.flight.slide(Vector3.UP)*.35
	var best := INF
	var pick := -1
	for i in range(1,11):
		if i == g.controlled or g.stats[i].reds or g.tackles.down(i): continue
		var gap: Vector3 = to-(g.spot(i)+g.velocity[i]*.25)
		var cost := gap.length()
		if gap.x < -1.0: cost += minf(6.0,-gap.x*.7)	# already beaten
		if g.aim.length() > .4:
			var there: Vector3 = g.spot(i)-g.spot(g.controlled)
			cost -= 9.0*there.normalized().dot(g.aim.normalized())
		if cost < best:
			best = cost
			pick = i
	return pick
