extends RefCounted
## What good players do without thinking: play it first time, give and go, pull it back from
## the goal line, switch to the free side, and take somebody on. The computer uses all of it
## for both teams. How often depends on how good they are and how the team plays.

var g	# the match
var runs := [{},{}]	# who keeps running after a pass, of each side: {by, left}
var wish := -1	# who wants the ball back from the pass that is about to be played
var brave := {}	# who has decided to take on an opponent: {by, at, until}
var asked := -1	# who has already thought about playing this ball first time
var sweeping := false

func _init(game) -> void: g = game

func clear() -> void:
	runs = [{},{}]
	offers = [{},{}]
	asked = -1
	wish = -1
	brave = {}

## Whether a side has the ball in its own half with nothing pressing.
func calm(t: int) -> bool:
	var i: int = g.possession if g.possession >= 0 else g.target if g.target >= 0 else -1
	if i < 0 or i/11 != t or g.turnover > 0 or g.lofted: return false
	if g.minute > 80 and [g.home,g.away][t] < [g.home,g.away][1-t]: return false
	return g.ground().dot(g.forward(i)) < 4.0

## With an opponent in front not everybody looks for the pass. Good dribblers go for it,
## mostly on the wing and near the goal.
func dares(i: int) -> bool:
	if brave.get("by",-1) != i or g.hold < brave.at:
		var a: Dictionary = g.attributes[i]
		var depth: float = g.spot(i).dot(g.forward(i))
		var nerve: float = clampf((a.control-64)*.018+(a.pace-70)*.006,0,.55)
		if g.slot_for(i) in [8,10] or absf(g.spot(i).z) > 18: nerve = nerve*1.35+.06
		if depth > 14: nerve += .08
		if depth < -4: nerve *= .30
		if depth < -22: nerve = 0.0
		brave = {"by":i,"at":g.hold,"until":g.hold+g.flair.randf_range(.8,1.9) if g.flair.randf() < nerve else 0.0}
	return g.hold < brave.until

## How much a player out on the wing with room around them is worth looking for.
func outside(j: int) -> float:
	var at: Vector3 = g.spot(j)
	if absf(at.z) < 17 or at.dot(g.forward(j)) < -12: return 0.0
	var rival: int = g.nearest(1-j/11,at)
	return 1.0+clampf(g.spot(rival).distance_to(at)-3.0 if rival >= 0 else 5.0,0,5)*.9

func tick(dt: float) -> void:
	if g.possession != brave.get("by",-1): brave = {}
	_offer(dt)
	for t in 2:
		if runs[t].is_empty(): continue
		runs[t].left -= dt
		var mine: bool = g.possession >= 0 and g.possession/11 == t or g.possession < 0 and g.last_touch >= 0 and g.last_touch/11 == t
		if runs[t].left <= 0 or not mine or g.possession == runs[t].by: runs[t] = {}

func dashes(i: int) -> bool: return runs[i/11].get("by",-1) == i

## Where somebody runs who has just given the ball away and wants it back.
func dash(i: int) -> Vector3:
	var ahead: Vector3 = g.forward(i)
	# On the shoulder of the last man. Some go a moment too early, the better ones seldom.
	var run: Dictionary = runs[i/11]
	if not run.has("eager"): run.eager = g.flair.randf_range(-.9,.95-(g.attributes[i].control-70)*.012) if i != g.controlled else -.8
	# With you on the ball they take care, nobody wants to spoil your pass.
	var limit: float = g.offside_line(i)+(minf(run.eager,-.25) if g.possession == g.controlled else run.eager)
	if run.has("z"): return ahead*minf(limit,46.0)+Vector3.BACK*float(run.z)
	var x := minf(g.spot(i).dot(ahead)+9.0,minf(limit,46.0))
	return Vector3(ahead.x*x,0,g.spot(i).z*(.82 if x > 25 else .95))

## The computer has passed. Midfielders and forwards do not stand and watch.
func passed(i: int, j: int) -> void:
	if wish == i:
		wish = -1
		runs[i/11] = {"by":i,"left":3.4,"sure":true}
		return
	if i == g.controlled or i%11 == 0 or g.throw_in or g.slot_for(i) < 5 or g.energy[i] < .35: return
	if g.spot(i).distance_to(g.spot(j)) > 22: return
	var keen: float = .15+(.10 if g.plans[i/11].recycle else 0.0)+g.plans[i/11].runs*.012+(.10 if g.spot(i).dot(g.forward(i)) > 8 else 0.0)
	if g.flair.randf() < keen: runs[i/11] = {"by":i,"left":2.3}

# ---- without the ball ----

var offers := [{},{}]	# who comes short for the one on the ball, of each side: {by, at, left}
var ideas := [0.0,0.0]	# seconds until somebody has the next idea

func offers_to(i: int) -> bool: return offers[i/11].get("by",-1) == i

func offer_at(i: int) -> Vector3: return offers[i/11].at

## Somebody comes towards the ball into a gap, and now and then somebody goes behind the
## defence. Without that the one on the ball has nobody to play with.
func _offer(dt: float) -> void:
	var i: int = g.possession
	for t in 2:
		if i < 0 or i/11 != t or i%11 == 0 or g.throw_in or g.keeper_holds() or g.sets.live > 0:
			offers[t] = {}
			ideas[t] = minf(ideas[t],.5)
			continue
		ideas[t] -= dt
		var now: Dictionary = offers[t]
		if not now.is_empty():
			now.left -= dt
			if now.left <= 0 or now.by == i or g.tackles.down(now.by) or g.stats[now.by].reds: offers[t] = {}
		if ideas[t] > 0: continue
		# With you on the ball in their half somebody always has an idea.
		var yours: bool = i == g.controlled and g.spot(i).dot(g.forward(i)) > -4.0
		ideas[t] = g.flair.randf_range(.7,1.3) if yours else g.flair.randf_range(1.3,2.3)
		var short := _short(i)
		if not short.is_empty(): offers[t] = short
		# More runs where they hurt, and for teams that like them.
		var depth: float = g.spot(i).dot(g.forward(i))
		if not runs[t].is_empty(): continue
		if g.flair.randf() < (.86 if yours else clampf(.46+g.plans[t].runs*.03,.2,.75)) and _channel(i): continue
		if g.flair.randf() < clampf(.24+depth*.012+g.plans[t].runs*.02,.06,.62): _behind(i)

func _short(i: int) -> Dictionary:
	var at: Vector3 = g.spot(i)
	var ahead: Vector3 = g.forward(i)
	var pick := -1
	var best := 26.0
	for j in range(i/11*11+1,i/11*11+11):
		if j == i or j == g.controlled or g.slot_for(j) in [2,3] or g.stats[j].reds or g.tackles.down(j) or dashes(j): continue
		var far: float = absf(g.spot(j).distance_to(at)-15.0)+(3.0 if g.slot_for(j) == 9 else 0.0)
		if far < best:
			best = far
			pick = j
	if pick < 0: return {}
	# The most open place around the ball that is on the way.
	var place := Vector3.INF
	var most := -INF
	for n in 10:
		var way := ahead.rotated(Vector3.UP,(n-4.5)*.42)
		var to: Vector3 = at+way*g.flair.randf_range(8.5,13.0)
		if absf(to.x) > 49 or absf(to.z) > 31.5: continue
		var rival: int = g.nearest(1-i/11,to)
		var room: float = g.spot(rival).distance_to(to) if rival >= 0 else 9.0
		var value: float = minf(room,7.0)+way.dot(ahead)*1.4-g.spot(pick).distance_to(to)*.22+(1.5 if g.lane_open(i,to) else -2.5)
		if value > most:
			most = value
			place = to
	if place == Vector3.INF: return {}
	return {"by":pick,"at":place,"left":g.flair.randf_range(1.5,2.4)}

## The gap between two of their defenders, and somebody who goes into it. Only while the one
## on the ball has time to see it, and with grass behind the line.
func _channel(i: int) -> bool:
	var ahead: Vector3 = g.forward(i)
	var at: Vector3 = g.spot(i)
	var depth := at.dot(ahead)
	var line: float = g.offside_line(i)
	if depth < -18.0 or depth > 35.0 or 52.5-line < 12.5 or line-depth > 31.0: return false
	var rival: int = g.nearest(1-i/11,at)
	if rival >= 0 and g.spot(rival).distance_to(at) < 1.9: return false
	var wall: Array[float] = [-29.0,29.0]
	for k in range((1-i/11)*11+1,(1-i/11)*11+11):
		if not g.stats[k].reds and g.spot(k).dot(ahead) > line-4.5: wall.append(g.spot(k).z)
	wall.sort()
	var best := 1.5
	var pick := -1
	var lane := 0.0
	for j in range(i/11*11+5,i/11*11+11):
		if j == i or j == g.controlled or g.stats[j].reds or g.tackles.down(j) or offers_to(j) or g.energy[j] < .30: continue
		var place: float = g.spot(j).dot(ahead)
		if place > line+.2 or line-place > (15.0 if g.slot_for(j) >= 8 else 10.0): continue
		for n in wall.size()-1:
			var room := wall[n+1]-wall[n]
			if room < 5.0: continue
			var z := clampf(g.spot(j).z,wall[n]+room*.35,wall[n+1]-room*.35)
			var value: float = minf(room,14.0)*.55-absf(z-g.spot(j).z)*.38-absf(z)*.07-absf(z-at.z)*.05-(line-place)*.12+g.flair.randf()*2.0+(1.5 if g.slot_for(j) >= 8 else 0.0)
			if value > best:
				best = value
				pick = j
				lane = z
	if pick < 0: return false
	runs[i/11] = {"by":pick,"left":3.3,"off":true,"z":lane}
	return true

## Somebody is on the shoulder of the last man, and there is a way through. Good passers see
## it more often, and nobody sees it with an opponent on their feet.
func _through(i: int) -> bool:
	var run: Dictionary = runs[i/11]
	if not run.has("z") or run.by == i or g.throw_in or g.hold < .22: return false
	var j: int = run.by
	run.look = float(run.get("look",0.0))-g.tick
	if run.look > 0: return false
	run.look = .16
	var ahead: Vector3 = g.forward(i)
	var line: float = g.offside_line(i)
	var place: float = g.spot(j).dot(ahead)
	# The ball is on its way for a moment, so it leaves before they are there.
	if place < line-1.0-minf(4.5,maxf(0.0,g.velocity[j].dot(ahead))*.7) or not _onside(i,j): return false
	var rival: int = g.nearest(1-i/11,g.spot(i))
	if rival >= 0 and g.spot(rival).distance_to(g.spot(i)) < 1.3: return false
	if g.flair.randf() > .34+(g.attributes[i].passing-70)*.014: return false
	var far: float = g.spot(i).distance_to(g.spot(j))
	if far < 8.0 or far > 42.0: return false
	var to: Vector3 = g.spot(j)+ahead*clampf(far*.32,3.5,9.5)
	var keeper: int = (1-i/11)*11
	if to.dot(ahead) > 49.0 or g.spot(keeper).distance_to(to) < g.spot(j).distance_to(to)+1.5: return false
	var open: bool = g.lane_open(i,to)
	if not open and (far < 17.0 or 52.5-line < 19.0 or g.mind.spare(i,to,true) < 1.5): return false	# over the top needs room to drop
	g.footwork.pass_on(i,j,not open,true)
	return true

func _behind(i: int) -> void:
	var ahead: Vector3 = g.forward(i)
	var line: float = g.offside_line(i)
	var pick := -1
	var best := 0.0
	for j in range(i/11*11+5,i/11*11+11):
		if j == i or j == g.controlled or g.stats[j].reds or g.tackles.down(j) or offers_to(j) or g.energy[j] < .34: continue
		var depth: float = g.spot(j).dot(ahead)
		if depth > line+.3 or line-depth > 21 or g.spot(j).distance_to(g.spot(i)) > 36: continue
		var value: float = g.flair.randf()*3.0+g.energy[j]*2.0+(1.5 if g.slot_for(j) >= 8 else 0.0)
		if value > best:
			best = value
			pick = j
	if pick >= 0: runs[i/11] = {"by":pick,"left":2.1,"off":true}

## You have asked for a one-two: the one who passes keeps going, and gets it back if there
## is a way.
func goes(i: int) -> void: wish = i

## You send somebody: the best one for a run in the direction of the stick.
func send(i: int) -> bool:
	var ahead: Vector3 = g.forward(i)
	var line: float = g.offside_line(i)
	var best := -INF
	var pick := -1
	for j in range(i/11*11+1,i/11*11+11):
		if j == i or g.stats[j].reds or g.tackles.down(j) or g.slot_for(j) < 5 and g.slot_for(j) not in [1,4]: continue
		var gap: Vector3 = g.spot(j)-g.spot(i)
		var depth: float = g.spot(j).dot(ahead)
		if gap.length() > 34 or gap.dot(ahead) < -9 or depth > line+.5: continue
		var value: float = g.energy[j]*4.0-gap.length()*.16+(4.0 if g.slot_for(j) >= 8 else 0.0)-absf(line-depth)*.08
		if g.aim.length() > .3: value += 9.0*gap.normalized().dot(g.aim.normalized())
		if value > best:
			best = value
			pick = j
	if pick < 0: return false
	runs[i/11] = {"by":pick,"left":3.2,"off":true}
	g.gesture(i,"call")
	g.moment.emit("sent",pick)
	var called: String = g.lineup[pick].get("name","") if g.lineup.size() == 22 else ""
	g.say(called+" makes the run" if called != "" else "Off they go",.9)
	return true

# ---- with the ball ----

## True when something has been done with it. Called every step while the computer has it.
func play(i: int) -> bool:
	if g.throw_in or i%11 == 0: return false
	if g.hold < .09:
		if asked == i: return false
		asked = i
		return _first_time(i)
	asked = -1
	if _through(i): return true
	if _return(i): return true
	if _switch(i): return true
	_take_on(i)
	return false

func _first_time(i: int) -> bool:
	if g.previous < 0 or g.ball.position.y > .55: return false
	var a: Dictionary = g.attributes[i]
	var goal: float = g.spot(i).distance_to(g.forward(i)*52.5)
	var eager: float = .12+(a.finishing-68)*.010+(.34 if g.instinct.served(i) else 0.0)
	if goal < 15.0 and absf(g.spot(i).z) < 11 and g.facing[i].dot(g.forward(i)) > -.2 and g.instinct.open(i,g.spot(i)) > .6 and g.flair.randf() < eager:
		g.footwork.shot(i,"finesse" if g.flair.randf() < .4 else "standard",0.0,.12)
		return true
	var depth: float = g.spot(i).dot(g.forward(i))
	if depth < -22: return false
	# With your pass in front of the goal they take a touch and look up first.
	if depth > 14 and g.instinct.served(i) and not (dashes(g.previous) and runs[i/11].has("sure")): return false
	var rival: int = g.nearest(1-i/11,g.spot(i))
	var close: bool = rival >= 0 and g.spot(rival).distance_to(g.spot(i)) < 4.0
	var keen: float = .02+(a.passing+a.control-140)*.003+(.10 if g.plans[i/11].recycle else 0.0)+(.12 if close else 0.0)
	if runs[i/11].has("sure") and dashes(g.previous): keen += .45
	if g.flair.randf() > keen: return false
	# Back to the one who is already running, or on to whoever is worth it. Nobody plays it
	# away at once with grass in front of them.
	var j: int = g.previous if dashes(g.previous) and _onside(i,g.previous) else -1
	if j < 0:
		var next: Dictionary = g.mind.pass_for(i)
		if next.to < 0 or next.high or next.sure < .80 or next.ev < g.mind.value(i,g.spot(i))*(.92 if close else 1.08): return false
		if next.forward < 0.0 and g.mind.grass(i,g.spot(i)) > 6.0: return false
		j = next.to
	if j < 0 or j%11 == 0 or g.spot(j).distance_to(g.spot(i)) > 21 or g.spot(j).distance_to(g.spot(i)) < 4: return false
	var run := dashes(j)
	# A runner leaves the marker behind, somebody standing still needs some room.
	if not run and g.keeper_margin(i,j,false) < -1.0 or not g.lane_open(i,g.spot(j)+g.velocity[j]*.5): return false
	if run: g.moment.emit("onetwo",j)
	g.footwork.pass_on(i,j,false,run,false,false,.05)
	return true

func _onside(i: int, j: int) -> bool: return not g.ahead_of_line(i,j)

func _return(i: int) -> bool:
	var it: Dictionary = runs[i/11]
	if it.is_empty() or it.by == i or it.left > (2.9 if it.has("sure") else 1.9) or it.get("off",false) or not _onside(i,it.by): return false
	var gap: Vector3 = g.spot(it.by)-g.spot(i)
	if gap.length() < 5 or gap.length() > 24 or gap.dot(g.forward(i)) < -2 or g.velocity[it.by].dot(g.forward(i)) < (3.5 if not it.has("sure") else 2.0): return false
	var to: Vector3 = g.spot(it.by)+g.velocity[it.by]*.8
	# Thought about once for every run.
	if not it.has("seen"):
		it.seen = true
		it.off = g.flair.randf() > .45 and not it.has("sure")
	if it.off or not g.lane_open(i,to): return false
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
	var stars: int = g.tricks.stars[i]
	if rest > 0 or stars < 2 or not g.footwork.swing.is_empty() or g.spot(i).dot(g.forward(i)) < -8: return
	var rival: int = g.nearest(1-i/11,g.spot(i)+g.facing[i]*1.2)
	if rival < 0: return
	var gap: Vector3 = g.spot(rival)-g.spot(i)
	var before: float = gap.dot(g.facing[i])
	var daring: float = [0.0,.35,.85,1.6,2.3][stars-1]*(1.0+(a.control-74)*.02)*(1.4 if g.slot_for(i) in [8,10] else 1.0)
	# The full-back stands off and waits: now is the moment.
	if g.wings.stood[1-i/11] > .35 and g.wings.out_there(i): daring *= 1.9
	# In front of goal most of them look for the shot or the pass.
	if g.spot(i).dot(g.forward(i)) > 28 and absf(g.spot(i).z) < 15: daring *= .35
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
