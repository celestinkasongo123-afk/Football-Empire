extends RefCounted
## The watch of the referee: what has cost time, how much is added, and when a half is over.
##
## What counts follows Law 7 and the guidance of the Premier League: substitutions, injuries,
## cards and penalties with the time they take, a goal only with what goes beyond half a
## minute, somebody who plays for time as the referee sees it. Throw-ins, corners and goal
## kicks are part of the game and cost nothing. Everything is counted in seconds of the
## match, so a short match and a long one get the same board.
##
## Nobody blows the whistle in the middle of an attack. When the time is up and somebody is
## close to goal, or on the way there with nobody in front, they may finish it. It is over
## when the ball is in the net, held, cleared, won or out of play.

const GRACE := 30.0	# seconds for a celebration that nobody counts
const THIRD := 17.5	# from here on it is the last third
const PATIENCE := 11.0	# seconds that a last attack may take without coming closer
const LONGEST := 24.0	# and at the very most

var g	# the match
var rng := RandomNumberGenerator.new()
var lost := {}	# reason -> seconds of the match, in this half
var base := 0.0	# all the small things that nobody writes down
var up := false	# the board has been shown
var more := 0.0	# seconds lost since then
var board := 0.0	# how long it is still on the screen
var last := {}	# the attack that may be finished: {team, age, calm, chances, piece}
var why := ""	# what ended the half: goal, saved, cleared, out, neutral or long
var late := false	# whether the half ended with a last attack
var impatient := false	# tests end a half on the second
var quiet := false	# changes at a kick-off cost nothing
var changed := [-9.0,-9.0]	# minute of the last change of each side
var closing := 0.0	# after the final whistle
var linger := 2.8	# how long that is

func _init(game) -> void:
	g = game
	rng.randomize()
	if OS.has_environment("FE_TEST"): linger = 0.0	# tests ask for the result at once
	fresh()

## A new half with a new page in the notebook.
func fresh() -> void:
	lost = {}
	more = 0.0
	impatient = false
	up = false
	board = 0.0
	last = {}
	base = rng.randf_range(50,115) if not g.second_half else rng.randf_range(20,45) if g.extra_period > 0 else rng.randf_range(80,130)
	g.added_time = 0

## The half has `minutes` left and nothing else is added. For matches that begin near the end.
func agree(minutes: int) -> void:
	up = true
	more = 0.0
	last = {}
	g.added_time = minutes

## No waiting for anything: the half ends as soon as the clock says so.
func at_once() -> void:
	agree(0)
	impatient = true

func limit() -> float: return 90.0+15*g.extra_period if g.second_half else 45.0
func due() -> float: return limit()+g.added_time+more/60.0
func time_up() -> bool: return up and g.minute >= due()
## Beyond the 45, the 90, the 105 or the 120.
func overtime() -> float: return maxf(0.0,g.minute-limit())
## Goals between the two, over both legs.
func lead() -> int: return absi(g.home+g.carry[0]-g.away-g.carry[1])
func _ahead(side: int) -> int: return (g.home+g.carry[0]-g.away-g.carry[1])*(1 if side == 0 else -1)
func total() -> float: return lost.values().reduce(func(sum,x): return sum+x,base)

## 45+2, 90+4 or simply 67.
func label(minute := -1.0) -> String:
	var now := ceili(g.minute if minute < 0 else minute)
	var end := int(limit())
	return "%d+%d"%[end,now-end] if now > end else str(maxi(1,now))

# ---- the notebook ----

func _cost(reason: String, from: float, to: float) -> void:
	var seconds := rng.randf_range(from,to)
	lost[reason] = lost.get(reason,0.0)+seconds
	# The board says how much at least. What happens after it comes on top.
	# In the last attack nothing comes on top any more.
	if up and lead() < 3 and not time_up(): more += seconds*.8

## Listens to the match.
func note(kind: String, i: int) -> void:
	if quiet or g.over or i < 0: return
	var side: int = i/11
	match kind:
		"goal","own_goal":
			var scored: int = side if kind == "goal" else 1-side
			var now := _ahead(scored)
			# Whoever is still behind fetches the ball. After the fifth nobody dances for long.
			if now < 0: _cost("goals",0,8)
			elif now >= 3: _cost("goals",2,14)
			else: _cost("goals",48.0-GRACE,88.0-GRACE)
		"sub":
			# Several at once cost little more than one.
			if g.minute-changed[side] < .6: _cost("changes",4,10)
			elif g.second_half and _ahead(side) > 0 and g.minute > 75: _cost("changes",34,56)
			elif g.second_half and _ahead(side) < 0 and g.minute > 75: _cost("changes",12,22)
			else: _cost("changes",22,38)
			changed[side] = g.minute
		"injury": _cost("injuries",65,140)
		"yellow": _cost("cards",16,32)
		"red": _cost("cards",50,95)
		"penalty": _cost("penalties",50,90)

## Somebody who is one goal ahead late in the match takes their time.
func wastes(side: int) -> bool: return g.second_half and _ahead(side) in [1,2] and g.minute > (75.0 if _ahead(side) == 1 else 84.0)

func restart(side: int) -> void: if wastes(side): _cost("time wasting",3,8)

## Minutes for the board. The notebook decides, and at the end of a match the score has a
## say: nobody needs five more minutes at six to nothing.
func minutes() -> int:
	var sum := total()
	var gap := lead()
	if g.second_half and g.extra_period == 0:
		if gap >= 4: return clampi(roundi(sum*.20/60.0),0,2)
		if gap == 3: return clampi(roundi(sum*.36/60.0),1,2)
		if gap == 2: return clampi(roundi(sum*.75/60.0),2,5)
		return clampi(roundi((sum+45.0)/60.0),3,9)
	if g.extra_period > 0: return clampi(roundi(sum/60.0),0 if gap >= 2 else 1,3)
	return clampi(roundi(sum*(.6 if gap >= 4 else 1.0)/60.0),1,6)

func _announce() -> void:
	up = true
	g.added_time = minutes()
	board = 4.2
	g.moment.emit("added",-1)

## Every step, whatever is going on.
func tick(dt: float) -> void:
	board = maxf(0.0,board-dt)
	if not up and g.minute >= limit()-.40 and g.message != "GOAL!": _announce()

## Minutes that pass in a step. A last attack is shown in real seconds, or a board of three
## would end after seven.
func pace(dt: float) -> float: return dt/60.0 if not last.is_empty() else dt*90.0/g.duration_seconds

# ---- the last attack ----

## Whether the referee ends the half now, while the ball is in play.
func blows(dt: float) -> bool:
	if not time_up():
		last = {}
		return false
	if last.is_empty():
		for side in 2: if not impatient and _alive(side):
			_let_go_on(side)
			return false
		why = "neutral"
		return true
	last.age += dt
	var near: bool = _box(last.team) or g.shot_age >= 0 and g.shot_age < 1.6
	if near and not last.near: last.chances = mini(2,last.chances+1)
	last.near = near
	if _alive(last.team): last.calm = 0.0
	else:
		last.calm += dt
		var held: bool = g.possession >= 0 and g.possession/11 != last.team
		if last.calm > (.30 if held else .55):
			why = "saved" if held and g.possession%11 == 0 else "cleared"
			return true
	if last.age > LONGEST and g.shot_age < 0 or not near and last.age > PATIENCE+5.0*last.chances:
		why = "long"
		return true
	return false

func _let_go_on(side: int) -> void:
	last = {"team":side,"age":0.0,"calm":0.0,"chances":0,"near":false}
	g.moment.emit("last",side*11+9)
	g.officials.sign_of(0,"watch",Vector3.ZERO,1.5)

func _box(side: int) -> bool:
	var at: Vector3 = g.ground()
	return at.dot(g.forward(side*11)) > 35.0 and absf(at.z) < 20.5

## Somebody of this side is close to goal with the ball, has just played it there, or runs
## towards it with hardly anybody in front.
func _alive(side: int) -> bool:
	var ahead: Vector3 = g.forward(side*11)
	var depth: float = g.ground().dot(ahead)
	var line := THIRD-(5.0 if last.get("team",-1) == side else 0.0)
	if g.shot_age >= 0 and g.last_shot >= 0 and g.last_shot/11 == side and g.shot_age < 2.0 and g.possession < 0: return true
	if g.possession >= 0:
		if g.possession/11 != side: return false
		return depth > line or _free_run(side,depth)
	if g.last_touch < 0: return false
	var theirs: bool = g.last_touch/11 != side
	if depth > line:
		# A ball that drops in front of goal belongs to nobody yet. One that is hit away does.
		var away: float = -g.flight.dot(ahead)
		if theirs and away > 9.0: return false
		var mine: int = g.nearest(side,g.ground())
		var other: int = g.nearest(1-side,g.ground())
		return not theirs or mine >= 0 and (other < 0 or g.spot(mine).distance_to(g.ground()) < g.spot(other).distance_to(g.ground())+1.0)
	return not theirs and depth > -15.0 and g.flight.dot(ahead) > 7.0 and depth+g.flight.dot(ahead)*1.1 > THIRD

func _free_run(side: int, depth: float) -> bool:
	var i: int = g.possession
	if depth < -14.0 or i%11 == 0 or g.velocity[i].dot(g.forward(i)) < 2.6: return false
	var between := 0
	for k in range((1-side)*11+1,(1-side)*11+11):
		if not g.stats[k].reds and g.spot(k).dot(g.forward(i)) > depth-.5: between += 1
	return between <= 3

## The ball is dead. Goal kicks, throw-ins and fouls far from goal end it. One last corner or
## free kick is taken, and a penalty always.
func stops_here() -> bool:
	if not time_up() or g.officials.showing() or g.changes.showing(): return false
	if g.breaks.waiting():
		if g.breaks.age < .45: return false
		var what: String = "corner" if g.breaks.kind == "Corner" else g.sets.fits(g.breaks.team,g.breaks.at) if g.breaks.kind == "Free kick" else ""
		if what != "" and grants(what,g.breaks.team,g.breaks.at): return false
	elif g.sets.kind != "":
		if grants(g.sets.kind,g.sets.team,g.sets.at): return false
	why = "out"
	return true

func grants(what: String, side: int, at: Vector3) -> bool:
	if what == "penalty": return true
	if last.is_empty(): _let_go_on(side)
	if last.team != side: return false
	var name := "%s %d"%["corner" if what == "corner" else "free kick",roundi(at.z/8.0)]
	if not last.has("piece"): last.piece = name
	return last.piece == name

## A goal in the last attack. There is no kick-off any more.
func after_goal() -> bool:
	if not time_up(): return false
	why = "goal"
	return true

# ---- after the final whistle ----

## Everybody stops. Some lift their arms, others look at the grass. Any button ends it.
func farewell(dt: float) -> bool:
	closing -= dt
	if closing < linger-.6: for key in ["pass_ball","shoot","lob","tackle"]: if Input.is_action_just_pressed(key): closing = 0.0
	for i in 22:
		if g.stats[i].reds: continue
		g.velocity[i] = g.velocity[i].move_toward(Vector3.ZERO,6*dt)
		g.players[i].position += g.velocity[i]*dt
		if g.players[i].has_method("locomotion"): g.players[i].locomotion(false,false)
		g.players[i].animate(g.velocity[i].length(),dt,false)
	if g.possession < 0 and g.ball.position.y <= g.RADIUS+.01: g.ball.position += g.flight.slide(Vector3.UP).limit_length(3.0)*dt*clampf(closing,0,1)
	else: g.ball.position.y = maxf(g.RADIUS,g.ball.position.y-6.0*dt)
	g.show_ball(dt)
	g.update_camera(dt)
	return closing <= 0

func final() -> void:
	closing = linger
	g.officials.sign_of(0,"end",Vector3.ZERO,2.6)
	if linger <= 0: return
	var side := 0 if _ahead(0) > 0 else 1
	for i in 22:
		if g.stats[i].reds or i%11 == 0 and rng.randf() < .5: continue
		if lead() == 0: if rng.randf() < .35: g.gesture(i,"disappointed")
		elif i/11 == side: if rng.randf() < .62: g.gesture(i,"celebrate" if rng.randf() < .5 else "relief")
		elif rng.randf() < .7: g.gesture(i,"disappointed")
