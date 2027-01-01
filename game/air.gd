extends RefCounted
## High balls in open play. One of each side goes to where the ball comes down to head
## height, both jump in time, and one of them gets it: a clearance, a nod to a team mate, a
## flick into the path of a runner or a header on goal. Without an opponent near, a high
## ball is still taken down with the chest or the foot.

const HEAD := 1.98	# where a jump meets the ball
const ARM := 1.05

var g	# the match
var at := Vector3.ZERO	# where that is
var eta := -1.0	# seconds until then, negative while there is nothing to go for
var who := [-1,-1]	# who goes, of each side
var contested := false
var jumped := {}
var rest := 0.0
var told := false
var tried := -1	# who has already thought about throwing themselves at this ball
var rng := RandomNumberGenerator.new()

func _init(game) -> void:
	g = game
	rng.randomize()

## For a new kick-off.
func reset() -> void:
	diving = {}
	tried = -1
	rest = 0.0
	clear()

func clear() -> void:
	eta = -1.0
	who = [-1,-1]
	contested = false
	jumped = {}

func fights(i: int) -> bool: return i >= 0 and eta > 0 and contested and who[i/11] == i

func place(i: int) -> Vector3: return at-g.forward(i)*.22

func tall(i: int) -> float: return float(g.lineup[i].get("height_cm",182)) if i < g.lineup.size() else 182.0

func look(dt: float) -> void:
	rest -= dt
	_dive(dt)
	if g.possession >= 0: tried = -1
	if g.possession >= 0 or not g.lofted or g.rolling_pass or rest > 0:
		if eta > 0 or not jumped.is_empty(): clear()
		return
	_foresee()
	if eta < 0 and g.shipped.get("cross",false) and g.target >= 0: _skims()
	if eta < 0:
		clear()
		return
	if g.sets.live > 0:
		# Corners have their own rules for who wins it. Here they only leave the ground.
		if eta < .36: for i in 22:
			if i%11 != 0 and not g.stats[i].reds and i != g.sets.taker and g.spot(i).distance_to(at) < 1.55: _jump(i)
		return
	var far := [INF,INF]
	for t in 2:
		var pick := -1
		for i in range(t*11+1,t*11+11):
			if g.stats[i].reds or g.tackles.down(i) or g.cooldown[i] > eta: continue
			var gap: float = g.spot(i).distance_to(at)
			# They all start from a different run, and nobody flies.
			if gap > eta*6.4+1.0: continue
			var worth: float = gap-(1.4 if i == who[t] else 0.0)-(2.0 if i == g.target else 0.0)+(1.5 if i == g.controlled and i != g.target else 0.0)
			if worth < far[t]:
				far[t] = worth
				pick = i
		who[t] = pick
	contested = who[0] >= 0 and who[1] >= 0
	if contested and not told:
		# Their high ball: the one who can get there is yours.
		told = true
		if g.controlled >= 0 and g.last_touch >= 11 and g.team_can_switch(): g.controlled = who[0]
	if not contested:
		# Alone in front of goal it is still met with the head.
		var t: int = g.last_touch/11
		if eta < .36 and who[t] == g.target and g.target >= 0 and g.spot(g.target).distance_to(at) < 1.0 and _to_goal(g.target) < 15 and (g.target != g.controlled or Input.is_action_pressed("shoot")): _jump(g.target)
		return
	if eta < .36: for i: int in who: if g.spot(i).distance_to(at) < 1.5: _jump(i)

func _to_goal(i: int) -> float: return at.distance_to(g.forward(i)*52.5)

func _jump(i: int) -> void:
	if jumped.has(i): return
	jumped[i] = true
	var p = g.players[i]
	if p.has_method("prepare") and p.event not in p.LYING: p.prepare("header",eta,0.0)

# The way down, with the same air and the same curl as the real thing.
func _foresee() -> void:
	var was := eta
	eta = -1.0
	var p: Vector3 = g.ball.position
	var v: Vector3 = g.flight
	if p.y <= HEAD and v.y <= 0 or v.y > 0 and p.y+v.y*v.y/19.62 < HEAD+.35: return
	var step := .04
	var drag := exp(-g.AIR_DRAG*step)
	var curl: float = g.spin
	for n in 90:
		v = v.rotated(Vector3.UP,curl*step)
		v.y -= (9.81+g.dip)*step
		v += g.elements.push(g.AIR_DRAG,step)
		v *= drag
		var next := p+v*step
		if v.y < 0 and next.y <= HEAD:
			var part := clampf((p.y-HEAD)/maxf(.001,p.y-next.y),0,1)
			var spot := p.lerp(next,part)
			if absf(spot.x) > 52 or absf(spot.z) > 33.6: return
			eta = maxf(.01,(n+part)*step)
			at = Vector3(spot.x,0,spot.z)
			if was < 0:
				jumped = {}
				told = false
				tried = -1
			return
		p = next

## A cross that does not climb high enough for a jump is fought for all the same, where it
## comes down to the height of a head or a chest.
func _skims() -> void:
	var way: Vector3 = g.flight.slide(Vector3.UP)
	var left: Vector3 = (g.landing-g.ground()).slide(Vector3.UP)
	if way.length() < 5.0 or left.dot(way) <= 0.0 or g.ball.position.y < .9 and g.flight.y < 0.0: return
	eta = maxf(.01,left.length()/way.length()-.10)
	at = g.landing-way.normalized()*.8
	at.y = 0.0

# ---- the moment itself ----

func strength(i: int, gap: float) -> float:
	var value: float = g.sets.ability(i,"header")*.045+(1-gap/ARM)*.65+rng.randf()*2.2
	# Whoever comes on to the ball jumps higher than somebody waiting under it.
	value += clampf(g.velocity[i].length(),0,6)*.07
	if i == g.target: value += .25
	elif i/11 != g.last_touch/11:
		value += .45	# facing the ball
		if i != g.controlled and g.last_touch != g.controlled and g.target != g.controlled: value += .28*smoothstep(20.0,13.0,at.distance_to(-g.forward(i)*52.5))	# and goal side in their own box
	if i == g.controlled:
		var key: Dictionary = g.footwork.eager
		# A button pressed as the ball comes down is a jump well timed.
		if not key.is_empty(): value += 1.7*(1-smoothstep(.15,.75,key.age))
		elif Input.is_action_pressed("shoot") or Input.is_action_pressed("pass_ball") or Input.is_action_pressed("tackle"): value += .5
	return value

## A low cross just out of reach: somebody at full speed throws themselves at it. They leave
## the ground before the ball is there.
const DIVE := .33
var diving := {}	# {by, left}

func _dive(dt: float) -> void:
	if not diving.is_empty():
		var by: int = diving.by
		diving.left -= dt
		# In the air nobody slows down.
		g.velocity[by] = diving.way
		if diving.left > .11: return
		var ball: Vector3 = g.ball.position
		var head: Vector3 = g.spot(by)+g.velocity[by].normalized()*.85+Vector3.UP*lerpf(.72,1.0,clampf(diving.left/.11,0,1))
		var near := ball.distance_to(head)
		var next: float = (ball+g.flight*dt).distance_to(head+g.velocity[by]*dt)
		if g.possession >= 0 or g.sets.live > 0 or by in g.flagged or diving.left < -.12:
			diving = {}
			return
		# At the nearest point of its way, if that is near enough.
		if next < near: return
		diving = {}
		if near > .80: return
		rest = .35
		g.give(by,g.ground())
		g.ball.position.y = ball.y
		g.header = true
		g.crowded = rng.randf_range(1.4,2.6)
		g.shoot(by)
		g.crowded = 1.0
		g.header = false
		g.struck = -1
		g.footwork.eager = {}
		return
	var i: int = g.target
	if i < 0 or g.possession >= 0 or g.last_touch < 0 or i/11 != g.last_touch/11 or i%11 == 0 or not g.lofted or i == tried and i != g.controlled: return
	if g.sets.live > 0 or g.flight.length() < 7 or g.cooldown[i] > 0 or g.tackles.down(i): return
	var pace: float = g.velocity[i].length()
	if pace < 3.2 or g.spot(i).distance_to(g.forward(i)*52.5) > 14.0 or g.velocity[i].dot(g.forward(i)) < 1.0: return
	var at_then: Vector3 = g.ball.position+g.flight*DIVE+Vector3.DOWN*4.9*DIVE*DIVE
	if at_then.y < .55 or at_then.y > 1.30: return
	var gap: Vector3 = at_then-g.spot(i)-g.velocity[i]*DIVE
	gap.y = 0
	if gap.length() < .42 or gap.length() > 1.25 or gap.normalized().dot(g.velocity[i]/pace) < .30: return
	if i == g.controlled:
		if not Input.is_action_pressed("shoot") and not g.footwork.first_time("shoot"): return
	else:
		tried = i
		if rng.randf() > .5: return
	g.velocity[i] = (g.velocity[i]*.5+gap/DIVE*.35).limit_length(maxf(pace,5.0))
	g.velocity[i] = g.velocity[i].normalized()*maxf(pace,4.2)
	diving = {"by":i,"left":DIVE,"way":g.velocity[i]}
	if g.players[i].has_method("prepare"): g.players[i].prepare("plunge",DIVE,0.0)
	g.tackles.floored[i] = 1.55
	g.cooldown[i] = 1.55

## True when somebody has headed it.
func duel() -> bool:
	if eta < 0 or not contested or g.sets.live > 0 or rest > 0: return false
	var ball: Vector3 = g.ball.position
	if g.flight.y > 0 or ball.y > HEAD+.14 or ball.y < 1.30: return false
	var under: Vector3 = g.ground()
	var best := -1
	var top := -INF
	var there := 0
	for i: int in who:
		if i < 0 or g.stats[i].reds or g.cooldown[i] > 0 or g.tackles.down(i): continue
		var gap: float = g.spot(i).distance_to(under)
		if gap > ARM or ball.y > 2.34+(tall(i)-182)*.01: continue
		there += 1
		var value := strength(i,gap)
		if value > top:
			top = value
			best = i
	if best < 0: return false
	var other: int = who[1-best/11]
	var beaten: bool = other >= 0 and g.spot(other).distance_to(under) < 1.7
	if there < 2 and not beaten and best == g.target and best == g.controlled and g.footwork.eager.is_empty(): return false	# free to take it down
	rest = .35
	_meet(best,other if beaten else -1)
	return true

func _meet(i: int, other: int) -> void:
	var height: float = g.ball.position.y
	if i in g.flagged:
		rest = 0.0
		g.lofted = false
		return	# The normal reception judges offside.
	if other >= 0:
		g.stats[i].aerials += 1
		g.moment.emit("aerial",i)
		_shoulder(i,other)
	var before: int = g.last_touch
	g.give(i,g.ground())
	g.ball.position.y = height
	clear()
	if other >= 0 and other != g.controlled and before/11 == i/11 and rng.randf() < .035*(1.4 if g.attributes[other].defending < 62 else 1.0) and g.spot(i).dot(g.forward(i)) < 34:
		g.foul(other)	# A push in the back.
		return
	if i == g.controlled: _yours(i,height)
	else: _theirs(i,height,other)
	g.footwork.eager = {}

func _shoulder(i: int, other: int) -> void:
	var way: Vector3 = g.spot(other)-g.spot(i)
	way.y = 0
	way = way.normalized() if way.length() > .05 else g.forward(other)
	for row in [[other,way*1.5],[i,-way*.6]]: if g.players[row[0]].has_method("shove"): g.players[row[0]].shove(row[1])
	g.velocity[other] = g.velocity[other]*.6+way*.8
	g.cooldown[other] = maxf(g.cooldown[other],.42)
	if "event" in g.players[other] and g.players[other].event == "header": g.players[other].event = "jump"
	g.audio.cue("thud",-14.0)
	if i == g.controlled or other == g.controlled: g.footwork.feel(.25,.35,.12)

func _yours(i: int, height: float) -> void:
	var f = g.footwork
	var near: float = g.ground().distance_to(g.forward(i)*52.5)
	if f.asked("shoot") or Input.is_action_pressed("shoot"):
		if near < 24: _at_goal(i,rng.randf_range(1.5,2.8))
		else: _away(i,true)
	elif f.asked("lob"): _flick(i,height)
	elif f.asked("pass_ball") or f.asked("tackle"): _nod(i,g.receiver(i),height)
	elif g.spot(i).dot(g.forward(i)) < -24: _away(i,g.aim.length() > .3)
	elif near < 12: _at_goal(i,rng.randf_range(2.0,3.2))
	else: _nod(i,_free_mate(i),height)

func _theirs(i: int, height: float, other: int) -> void:
	var deep: float = g.spot(i).dot(g.forward(i))
	var near: float = g.ground().distance_to(g.forward(i)*52.5)
	if near < 14.5 and absf(g.ground().z) < 14:
		_at_goal(i,rng.randf_range(1.9,3.6) if other >= 0 else rng.randf_range(1.2,2.0))
		return
	var mate := _free_mate(i)
	if deep < -30 or mate < 0 or deep < -16 and rng.randf() < .55:
		_away(i,false)
		return
	if g.slot_for(i) >= 8 and deep > -6 and rng.randf() < .45 and _flick(i,height): return
	_nod(i,mate,height)

# Somebody close with room around them, rather ahead than behind.
func _free_mate(i: int) -> int:
	var pick := -1
	var best := 2.2
	for j in range(i/11*11+1,i/11*11+11):
		if j == i or g.stats[j].reds or g.tackles.down(j): continue
		var gap: Vector3 = g.spot(j)-g.spot(i)
		var far := gap.length()
		if far < 3.0 or far > 17.0: continue
		var rival: int = g.nearest(1-i/11,g.spot(j))
		var room: float = g.spot(rival).distance_to(g.spot(j)) if rival >= 0 else 9.0
		var value := minf(room,7.0)-absf(far-8.0)*.25+gap.normalized().dot(g.forward(i))*1.2
		if i == g.controlled and g.aim.length() > .3: value += 6*gap.normalized().dot(g.aim.normalized())
		if value > best:
			best = value
			pick = j
	return pick

func _show(i: int, kind: String) -> void:
	var p = g.players[i]
	if not "event" in p: return
	if p.event in ["header","jump","flickon"]: p.event = kind if kind != "nod" else "header"
	else: g.gesture(i,kind)

func _at_goal(i: int, crowd: float) -> void:
	_show(i,"header")
	g.header = true
	g.crowded = crowd
	g.shoot(i)
	g.crowded = 1.0
	g.header = false

func _nod(i: int, j: int, height: float) -> void:
	if j < 0:
		_away(i,g.aim.length() > .3 and i == g.controlled)
		return
	_show(i,"header")
	var gap: float = g.spot(j).distance_to(g.ground())
	_send(i,j,clampf(.40+gap/15.0,.5,1.25),height)

# On with the back of the head, for somebody who runs behind the defence.
func _flick(i: int, height: float) -> bool:
	var ahead: Vector3 = g.forward(i)
	var line: float = g.offside_line(i)
	var pick := -1
	var best := -INF
	for j in range(i/11*11+1,i/11*11+11):
		if j == i or g.stats[j].reds or g.tackles.down(j) or g.spot(j).dot(ahead) > line: continue
		var gap: Vector3 = g.spot(j)-g.spot(i)
		if gap.length() < 4 or gap.length() > 24 or gap.dot(ahead) < -5: continue
		var value: float = g.velocity[j].dot(ahead)*.8+gap.dot(ahead)*.2-absf(gap.length()-11)*.2
		if value > best:
			best = value
			pick = j
	if pick < 0:
		if i == g.controlled: _away(i,true)
		return i == g.controlled
	_show(i,"flickon")
	g.moment.emit("flick",pick)
	var run: Vector3 = ahead*clampf(4.0+g.velocity[pick].dot(ahead)*.5,4.0,8.0)
	_send(i,pick,clampf(.65+(g.spot(pick)+run-g.ground()).length()/17.0,.8,1.6),height,run)
	return true

func _send(i: int, j: int, seconds: float, height: float, run := Vector3.ZERO) -> void:
	var miss: float = clampf((86.0-g.sets.ability(i,"header"))*.03,.2,1.3)
	var goal: Vector3 = g.spot(j)+(run if run != Vector3.ZERO else g.velocity[j]*seconds*.8)+Vector3(rng.randf_range(-miss,miss),0,rng.randf_range(-miss,miss))
	goal = goal.clamp(Vector3(-51,0,-33),Vector3(51,0,33))
	g.stats[i].passes += 1
	g.sender = i
	g.passes[i/11] += 1
	g.target = j
	g.lead_target = goal
	g.read_pass(i,(goal-g.ground()).length()/seconds)
	var drag: float = (1-exp(-g.AIR_DRAG*seconds))/g.AIR_DRAG
	var push: Vector3 = (goal-g.ground()-g.elements.drift(g.AIR_DRAG,seconds)*g.elements.allows(i))/drag
	push.y = (.3-height)/seconds+4.95*seconds
	g.release(i,push)
	g.lofted = true
	g.landing = goal

## As far away as possible, or where the stick points.
func _away(i: int, aimed: bool) -> void:
	_show(i,"header")
	var ahead: Vector3 = g.forward(i)
	var side := signf(g.ball.position.z) if absf(g.ball.position.z) > 2 else (1.0 if rng.randf() < .5 else -1.0)
	var way: Vector3 = (ahead+Vector3(0,0,side*rng.randf_range(.05,.75 if absf(g.ball.position.z) < 14 else 1.7))).normalized()
	if i == g.controlled and aimed and g.aim.length() > .3: way = g.aim.normalized()
	var push := way*rng.randf_range(9.5,14.0)+Vector3.UP*rng.randf_range(4.2,6.6)
	g.release(i,push)
	g.lofted = true
	g.target = -1
	g.previous = -1
	g.flagged.clear()
	g.shot_age = -1.0
	g.landing = g.ground()+push.slide(Vector3.UP)*1.1
	if g.spot(i).dot(ahead) < -20: g.moment.emit("clear",i)
