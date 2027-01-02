extends RefCounted
## Dead balls in a match: free kicks within range, wide free kicks, corners and
## penalties. While one is prepared the match clock rests, everybody walks to a
## place, and the taker aims. After the kick this file still looks after the wall,
## the runs into the box and the duels in the air until the ball is under control.
##
## Places are written for a team that attacks +X: depth towards the goal line at
## 52.5, and side as Z.

const Motion := preload("res://world/motion.gd")
const DISTANCE := 9.15
const PATIENCE := 16.0	# seconds a human taker has
const GOAL := 52.5
const STEP := 1.0/60.0
const HEAD := 1.88

var g	# the match
var enabled := true
var kind := ""	# "free", "wide", "corner" or "penalty" while one is being prepared
var team := 0
var taker := -1
var at := Vector3.ZERO
var age := 0.0
var wait := 2.0	# before the computer takes it
var places := {}	# player -> where to stand
var looks := {}	# player -> what to look at, the ball otherwise
var wall: Array[int] = []
var marks := {}	# defender -> attacker
var short_man := -1

# Aiming.
var reticle := Vector3.ZERO	# on the goal plane, or on the grass for a delivery
var power := 0.0
var charging := false
var bend := 0.0
var dipping := false
var run := -1.0	# seconds since the taker set off
var start := Vector3.ZERO
var order := {}	# what will be struck when the foot arrives
var rng := RandomNumberGenerator.new()

# After the kick.
var live := 0.0
var struck := ""	# kind of the last kick while the ball is still loose
var zones := {}	# attacker -> where to attack the ball
var jumps := {}	# wall player -> seconds until take off
var blocked := false
var fought := 0.0
var since := 99.0	# seconds since the last kick, and what it was
var origin := ""
var brave := false	# the goalkeeper comes for the delivery
var view := {}	# camera for the rig: at, look and fov
var leave := -1.0	# seconds until the match camera takes over again
var watching := false	# the view shows the box while somebody else takes it

func _init(game) -> void:
	g = game
	rng.randomize()

# ---- when there is one ----

## What a foul or a ball behind the line leads to, or "" for a simple restart.
func fits(side: int, spot: Vector3, corner := false, penalty := false) -> String:
	if not enabled: return ""
	if penalty: return "penalty"
	if corner: return "corner"
	var depth: float = spot.x*(1 if side == 0 else -1)
	var far := Vector2(GOAL-depth,spot.z).length()
	if far <= 30.5 and absf(spot.z) < 21 and depth < 50: return "free"
	if depth > 17 and absf(spot.z) >= 13 and far < 47: return "wide"
	return ""

func begin(what: String, side: int, spot: Vector3) -> void:
	kind = what
	team = side
	at = spot
	age = 0.0
	run = -1.0
	live = 0.0
	struck = ""
	charging = false
	power = 0.0
	bend = 0.0
	dipping = false
	order = {}
	view = {}
	leave = -1.0
	taker = choose_taker(side,what)

func clear() -> void:
	kind = ""
	struck = ""
	live = 0.0
	zones.clear()
	marks.clear()
	wall.clear()
	jumps.clear()
	if not view.is_empty() and (leave < 0 or leave > .12): leave = .12
	for p in g.players:
		p.position.y = 0.0
		if "shielding" in p: p.shielding = false

func side_x() -> float: return 1.0 if team == 0 else -1.0

func place(depth: float, side: float) -> Vector3: return Vector3(depth*side_x(),0,side)

func depth_of(spot: Vector3) -> float: return spot.x*side_x()

## Quality of a player for each job, from their attributes.
func ability(i: int, job: String) -> float:
	var a: Dictionary = g.attributes[i]
	match job:
		"free": return a.finishing*.5+a.passing*.3+a.control*.2
		"penalty": return a.finishing*.75+a.control*.25
		"corner","wide": return a.passing*.75+a.control*.25
		"header":
			var tall := float(g.lineup[i].get("height_cm",182)) if i < g.lineup.size() else 182.0
			var trade: float = maxf(a.finishing,a.defending)
			return trade*.55+45.0*.45+(tall-182.0)*.9+9.0*g.perk(i,"header")
	return 70.0

## Ids of the takers of team 0, by job. Empty when ability decides.
var named := {}
var patient := -1	# the player of a career, who waits for a turn

func assign(order: Dictionary, star := -1) -> void:
	named = order
	patient = star

func choose_taker(side: int, job: String) -> int:
	var pick := -1
	var top := -INF
	var chosen: int = named.get("corner" if job == "wide" else job,-1) if side == 0 else -1
	for i in range(side*11+1,side*11+11):
		if g.stats[i].reds: continue
		var value := ability(i,job)
		if side == 0 and i < g.lineup.size():
			var id: int = g.lineup[i].get("id",-2)
			if id == chosen: value += 500.0
			elif id == patient and not named.is_empty(): value -= 500.0
		if value > top:
			top = value
			pick = i
	return pick

## True while the person at the keyboard takes it.
func human() -> bool: return kind != "" and team == 0 and taker == g.controlled

# ---- everybody into position ----

func _arrange() -> void:
	if g.stats[taker].reds: taker = choose_taker(team,kind)
	g.last_touch = -1
	g.give(taker,at)
	g.exempt = kind == "corner"
	if team == 0 and g.mode != "player": g.controlled = taker
	places.clear()
	looks.clear()
	marks.clear()
	zones.clear()
	wall.clear()
	jumps.clear()
	blocked = false
	short_man = -1
	var mine: Array = range(team*11+1,team*11+11).filter(func(i): return i != taker and not g.stats[i].reds)
	var theirs: Array = range((1-team)*11+1,(1-team)*11+11).filter(func(i): return not g.stats[i].reds)
	places[team*11] = place(-46,0)
	match kind:
		"penalty": _for_penalty(mine,theirs)
		"free": _for_free_kick(mine,theirs)
		_: _for_delivery(mine,theirs)
	_stand_behind()
	# A cut, as on television. Everyone is nearly there and jogs the last steps.
	for i in places:
		if i == taker or i == _free_star(): continue
		places[i] = _legal(i,places[i])
		var goal: Vector3 = places[i]
		var gap: Vector3 = g.spot(i)-goal
		var from := _legal(i,goal+gap.limit_length(rng.randf_range(.3,1.0) if i in wall else rng.randf_range(1.5,4.5)))
		g.players[i].position = from.clamp(Vector3(-52.3,0,-33.8),Vector3(52.3,0,33.8))
		g.velocity[i] = Vector3.ZERO
	var star := _free_star()
	if star >= 0 and places.has(star): g.players[star].position = places[star]
	for i in 22:
		if not g.stats[i].reds: _face(i,g.ground(),1.0)
	wait = rng.randf_range(1.9,2.7)
	_aim_first()
	_camera()
	if kind in ["free","wide"]: g.moment.emit("freekick" if kind == "free" else "freekick.wide",taker)

## Opponents keep their distance from the ball.
func _legal(i: int, spot: Vector3) -> Vector3:
	var gap := spot-at
	if i/11 == team or gap.length() >= DISTANCE: return spot
	return at+(gap.normalized() if gap.length() > .1 else Vector3(side_x(),0,0))*DISTANCE

## The player of a career moves on their own unless they take it.
func _free_star() -> int:
	return g.STAR if g.mode == "player" and not g.stats[g.STAR].reds and taker != g.STAR else -1

func _keeper() -> int: return (1-team)*11

func _nearest_first(list: Array, spot: Vector3) -> Array:
	var out := list.duplicate()
	out.sort_custom(func(x,y): return g.spot(x).distance_squared_to(spot) < g.spot(y).distance_squared_to(spot))
	return out

func _best_first(list: Array, job: String) -> Array:
	var out := list.duplicate()
	out.sort_custom(func(x,y): return ability(x,job) > ability(y,job))
	return out

func _for_penalty(mine: Array, theirs: Array) -> void:
	places[_keeper()] = place(52.25,0)
	# Everyone else waits outside the area and the arc.
	var row := 0
	for list in [mine,theirs]:
		for n in list.size():
			var side: float = (n-(list.size()-1)*.5)*3.3+row*1.4
			places[list[n]] = place(34.6-.9*row-(1.6 if absf(side) < 8 else 0.0)-rng.randf()*.5,side)
		row += 1

func _for_free_kick(mine: Array, theirs: Array) -> void:
	var goal := place(GOAL,0)
	var far := at.distance_to(goal)
	# The wall covers the near post, the goalkeeper the other side.
	var near := signf(at.z) if absf(at.z) > 1.0 else (1.0 if rng.randf() < .5 else -1.0)
	var count := 5 if far < 21 else 4 if far < 26 else 3
	var line := (place(GOAL,near*3.5)-at).normalized()
	var across := Vector3(-line.z,0,line.x)
	if across.z*near > 0: across = -across
	var free := theirs.filter(func(i): return i != _free_star())
	var first := at+line*DISTANCE
	var chosen: Array = _nearest_first(free,first).slice(0,count)
	chosen.sort_custom(func(x,y): return ability(x,"header") > ability(y,"header"))
	for n in chosen.size():
		wall.append(chosen[n])
		places[chosen[n]] = first+across*(n*.54-.30)
	places[_keeper()] = place(51.6,-near*.45)
	# Attackers on the last line, with a marker each.
	var rest: Array = theirs.filter(func(i): return i not in wall)
	var runners: Array = _best_first(mine,"header").slice(0,4)
	var last := clampf(depth_of(at)+7.5,34,43)
	var spots := [place(last,near*-4.5),place(last,near*-8.5),place(last-.6,near*8.0),place(last-1.0,near*-13.0)]
	for n in runners.size():
		places[runners[n]] = spots[n]
		zones[runners[n]] = place(47.0-n*.8,[-near*3.0,-near*6.0,near*4.0,-near*8.0][n])
	_mark(runners,rest)
	var helpers: Array = mine.filter(func(i): return i not in runners)
	helpers = _nearest_first(helpers,at)
	for n in helpers.size():
		# One next to the ball for a lay-off, the others guard against the break.
		places[helpers[n]] = [at+place(-1.0,near*-5.5),place(depth_of(at)-9,near*-14.0),place(4,-10),place(4,10),place(-8,0)][mini(n,4)]
		if n == 0: short_man = helpers[n]

func _for_delivery(mine: Array, theirs: Array) -> void:
	var near := signf(at.z)
	var corner := kind == "corner"
	var last := 41.0 if corner else clampf(depth_of(at)+4.0,34,42)
	var runners: Array = _best_first(mine,"header").slice(0,5)
	# Zones: near post, middle, far post, penalty spot, deep behind everyone.
	var goals := [place(47.4,near*3.2),place(46.6,-near*.4),place(47.2,-near*4.6),place(42.4,near*.6),place(45.4,-near*8.6)]
	var starts := [place(last,near*4.5),place(last-1.2,-near*.8),place(last-.4,-near*4.2),place(last-3.4,near*1.6),place(last-1.0,-near*8.4)]
	if corner: starts = [place(43.6,near*3.6),place(41.2,-near*.6),place(42.4,-near*3.8),place(38.2,near*1.2),place(41.0,-near*8.0)]
	for n in runners.size():
		places[runners[n]] = starts[n]
		zones[runners[n]] = goals[n]
	var rest: Array = theirs.duplicate()
	var free_star := _free_star()
	places[_keeper()] = place(51.3,-near*.6)
	var posts: Array = _nearest_first(rest.filter(func(i): return i != free_star),place(50,0))
	var zonal := [place(51.6,near*3.3),place(47.6,near*2.4),place(47.6,-near*1.8)] if corner else [place(last+.4,near*7.5),place(47.8,0)]
	for n in mini(zonal.size(),posts.size()):
		places[posts[n]] = zonal[n]
		rest.erase(posts[n])
	_mark(runners,rest)
	var helpers: Array = _nearest_first(mine.filter(func(i): return i not in runners),at)
	for n in helpers.size():
		places[helpers[n]] = [at+(place(38,near*24)-at).normalized()*8.5,place(33.5,near*3.0),place(2,near*6),place(-6,-near*8)][mini(n,3)]
		if n == 0: short_man = helpers[n]

## Every runner gets the nearest free defender on the goal side. Those left over
## close down the short option and stay up for a break.
func _mark(runners: Array, rest: Array) -> void:
	for runner in runners:
		if rest.is_empty(): break
		var spot: Vector3 = places[runner]
		var who: int = _nearest_first(rest,spot)[0]
		rest.erase(who)
		marks[who] = runner
		places[who] = spot+(place(GOAL,0)-spot).normalized()*.95+Vector3(0,0,.25)
	for n in rest.size():
		places[rest[n]] = [at+(place(40,0)-at).normalized()*DISTANCE*1.1,place(33,-signf(at.z)*4),place(6,0),place(12,-14)][mini(n,3)]

## Where the taker waits before the run-up, a little to the side of the ball.
func _stand_behind() -> void:
	var way := _direction()
	var left: bool = g.attributes[taker].left
	var aside := Vector3(-way.z,0,way.x)*(1.0 if left else -1.0)
	start = at-way*(2.9 if kind != "corner" else 2.3)+aside*(1.25 if kind != "corner" else .8)
	places[taker] = start
	g.players[taker].position = start
	g.velocity[taker] = Vector3.ZERO
	_face(taker,at,1.0)

func _direction() -> Vector3:
	var goal := place(GOAL,0) if kind in ["free","penalty"] else reticle if reticle != Vector3.ZERO else place(46,0)
	return Vector3(goal.x-at.x,0,goal.z-at.z).normalized()

func _face(i: int, spot: Vector3, share: float) -> void:
	var look: Vector3 = spot-g.spot(i)
	look.y = 0
	if look.length_squared() < .01: return
	g.players[i].rotation.y = lerp_angle(g.players[i].rotation.y,atan2(-look.x,-look.z),share)
	g.facing[i] = -g.players[i].basis.z

func _aim_first() -> void:
	var near := signf(at.z) if absf(at.z) > 1.0 else 1.0
	match kind:
		"penalty": reticle = Vector3(GOAL*side_x(),.7,0)
		"free": reticle = Vector3(GOAL*side_x(),1.7,near*1.9)
		"corner": reticle = place(46.6,-near*.5)
		_: reticle = place(45.0,-near*2.0)

# ---- while it is prepared ----

func tick(dt: float) -> void:
	if age == 0.0: _arrange()
	age += dt
	for i in 22:
		if g.stats[i].reds or i == taker: continue
		if i == _free_star() and i == g.controlled and kind == "penalty" and i == _keeper(): g.gloves.on_the_line(dt)
		elif i == _free_star() and i == g.controlled and g.gloves.busy(i): g.gloves.on_the_line(dt)
		elif i == _free_star() and i == g.controlled: _roam(i,dt)
		elif places.has(i): _walk(i,places[i],dt)
		else: g.players[i].animate(0.0,dt,false)
	if run >= 0:
		_run_up(dt)
		return
	_stand_still(dt)
	if human():
		_keys(dt)
		if age > PATIENCE: _go({"what":"shot" if kind in ["free","penalty"] else "cross"})
	elif age > wait: _decide()

func _walk(i: int, goal: Vector3, dt: float) -> void:
	# Markers shuffle along with a runner who will not stand still.
	if marks.has(i):
		var spot: Vector3 = g.spot(marks[i])
		goal = _legal(i,spot+(place(GOAL,0)-spot).normalized()*.95)
	var gap: Vector3 = goal-g.spot(i)
	gap.y = 0
	var pace := minf(3.4 if gap.length() > 1.2 else 1.5,gap.length()*2.4)
	g.velocity[i] = g.velocity[i].move_toward(gap.normalized()*pace if gap.length() > .06 else Vector3.ZERO,14*dt)
	g.players[i].position += g.velocity[i]*dt
	var look: Vector3 = g.spot(i)+g.velocity[i] if g.velocity[i].length() > 1.9 else g.ground()
	_face(i,look,minf(1,8*dt))
	var p = g.players[i]
	if p.has_method("locomotion"): p.locomotion(false,false)
	if "watch" in p: p.watch = 1.0 if i == _keeper() else 0.0
	if "shielding" in p: p.shielding = i in wall and gap.length() < .5
	g.senses(i)
	p.animate(g.velocity[i].length(),dt,false)

## In a career you choose your own place in the box, or in defence.
func _roam(i: int, dt: float) -> void:
	var wish: Vector3 = g.aim*(6.6 if Input.is_action_pressed("sprint") else 4.2)
	g.velocity[i] = g.velocity[i].move_toward(wish,20*dt)
	var next: Vector3 = g.spot(i)+g.velocity[i]*dt
	next = next.clamp(Vector3(-51.5,0,-33.5),Vector3(51.5,0,33.5))
	var gap := next-at
	gap.y = 0
	if team == 1 and gap.length() < DISTANCE+.2: next = at+gap.normalized()*(DISTANCE+.2)
	elif gap.length() < 1.6: next = at+gap.normalized()*1.6
	if kind == "penalty" and depth_of(next) > 34.0: next.x = 34.0*side_x()
	g.players[i].position = next
	_face(i,next+g.velocity[i] if g.velocity[i].length() > .5 else g.ground(),minf(1,10*dt))
	var p = g.players[i]
	if p.has_method("locomotion"): p.locomotion(false,false)
	g.senses(i)
	p.animate(g.velocity[i].length(),dt,false)
	if team == 0 and i == g.STAR:
		for call in ["pass_ball","lob","shoot","tackle"]:
			if Input.is_action_just_pressed(call):
				wanted = true
				g.gesture(i,"call")
				g.say("You ask for the delivery",1.0)

## The stick, seen through the camera of a set piece.
func steer(stick: Vector2) -> Vector3:
	var ahead := _camera_ahead()
	return Vector3(-ahead.z,0,ahead.x)*stick.x-ahead*stick.y

var wanted := false	# the player of a career asked for the delivery

func _stand_still(dt: float) -> void:
	_face(taker,at+_direction()*20 if kind in ["free","penalty"] else at+_direction()*10,minf(1,6*dt))
	g.senses(taker)
	g.players[taker].animate(0.0,dt,false)

# ---- the person at the keyboard ----

func _keys(dt: float) -> void:
	var stick := Input.get_vector("left","right","up","down")
	var turn := Input.get_axis("switch","skill")
	for pad in Input.get_connected_joypads():
		var right := Input.get_joy_axis(pad,JOY_AXIS_RIGHT_X)
		if absf(right) > .2: turn = right
	if kind in ["free","penalty"]:
		reticle.z = clampf(reticle.z+stick.x*side_x()*3.4*dt,-4.6,4.6)
		reticle.y = clampf(reticle.y-stick.y*2.3*dt,.15,3.2)
		if kind == "free": bend = clampf(bend+turn*side_x()*1.5*dt,-1,1)
		dipping = Input.is_action_pressed("sprint")
		if Input.is_action_just_pressed("shoot") and age > .35: charging = true
		if charging:
			power = minf(1.0,power+dt/1.05)
			if not Input.is_action_pressed("shoot"): _go({"what":"shot"})
		elif kind == "free" and Input.is_action_just_pressed("pass_ball"): _go({"what":"short"})
		elif kind == "free" and Input.is_action_just_pressed("lob"): _go({"what":"cross","spot":place(46.0,-signf(at.z if absf(at.z) > 1 else 1.0)*4.0)})
		return
	# The camera looks from the corner into the box: up is away from it, right follows.
	var ahead := _camera_ahead()
	var right_way := Vector3(-ahead.z,0,ahead.x)
	reticle += (right_way*stick.x-ahead*stick.y)*8.0*dt
	reticle.x = clampf(depth_of(reticle),35.0,50.5)*side_x()
	reticle.z = clampf(reticle.z,-15,15)
	reticle.y = 0
	bend = clampf(bend+turn*1.5*dt,-1,1)
	dipping = Input.is_action_pressed("sprint")
	if age > .35:
		if Input.is_action_just_pressed("lob") or Input.is_action_just_pressed("shoot"): _go({"what":"cross"})
		elif Input.is_action_just_pressed("pass_ball") or Input.is_action_just_pressed("tackle"): _go({"what":"short"})

func _camera_ahead() -> Vector3:
	var to: Vector3 = view.get("look",place(45,0))-view.get("at",at)
	to.y = 0
	return to.normalized()

# ---- the computer ----

func _decide() -> void:
	match kind:
		"penalty":
			var hard: bool = g.gloves.mine(_keeper())	# against you they aim nearer to the post
			reticle = Vector3(GOAL*side_x(),rng.randf_range(.25,1.75),(rng.randf_range(2.1,3.2) if hard else rng.randf_range(1.9,3.1))*(1 if rng.randf() < .5 else -1))
			power = rng.randf_range(.45,.85)
			if g.gloves.mine(_keeper()):
				if not g.gloves.dive.is_empty(): reticle.z = absf(reticle.z)*-signf(g.gloves.dive.side+.01)	# too early, they have seen it
				g.gloves.reads(reticle.z)
			_go({"what":"shot"})
		"free":
			if at.distance_to(place(GOAL,0)) < 29.5 and absf(at.z) < 17 and rng.randf() < .86: _plan_shot()
			else:
				_pick_delivery()
				_go({"what":"cross"})
		_:
			if short_man >= 0 and rng.randf() < .13: _go({"what":"short"})
			else:
				_pick_delivery()
				_go({"what":"cross"})

## Tries a handful of ways over and around the wall and keeps one that is clear.
func _plan_shot() -> void:
	var best := -INF
	var chosen := []
	var keeper_z: float = g.spot(_keeper()).z
	for k in 9:
		var target := Vector3(GOAL*side_x(),rng.randf_range(.5,2.25),rng.randf_range(1.6,3.3)*(1 if rng.randf() < .5 else -1))
		var curl := rng.randf_range(-1,1)
		var push := rng.randf_range(.25,.75)
		var v := solve(at+Vector3.UP*g.RADIUS,target,_speed(push,false),curl*CURL,0.0)
		var room := _clearance(v,curl*CURL,0.0)
		var value := minf(room,.5)*3.0+absf(target.z-keeper_z)*.35+push+rng.randf()*.6
		if value > best:
			best = value
			chosen = [target,curl,push]
	reticle = chosen[0]
	bend = chosen[1]
	power = chosen[2]
	_go({"what":"shot"})

## Metres between the path of the ball and the nearest head of the wall. Negative
## values hit somebody who does not jump.
func _clearance(v: Vector3, curl: float, dip: float) -> float:
	var room := 9.0
	for spot in trace(at+Vector3.UP*g.RADIUS,v,curl,dip,1.0):
		for i in wall:
			var who: Vector3 = places[i]
			var gap := Vector2(spot.x-who.x,spot.z-who.z).length()
			if gap < .75: room = minf(room,maxf(spot.y-HEAD-.15,gap-.42))
	return room

func _pick_delivery() -> void:
	var best := -INF
	for i in zones:
		if g.stats[i].reds: continue
		var value := ability(i,"header")*.05+rng.randf()*2.2
		if i == g.STAR and team == 0 and g.mode == "player": value += 2.6 if wanted else .3
		if value > best:
			best = value
			reticle = zones[i]
			order.target = i
	var star := _free_star()
	if wanted and star >= 0 and team == 0 and not zones.has(star):
		reticle = g.spot(star).lerp(place(46.5,0),.4)
		order.target = star
	bend = (.75 if rng.randf() < .6 else -.6)*signf(at.z)*side_x()
	wanted = false

# ---- run-up and kick ----

func _go(what: Dictionary) -> void:
	order.merge(what,true)
	if what.has("spot"): reticle = what.spot
	charging = false
	run = 0.0
	if order.what == "short": return
	_face(taker,at,1.0)

const JOG := .62	# seconds before the recorded steps begin
const SKIP := .13	# into the recording, which starts from standing
const SPAN := 23.0/30.0

func _run_up(dt: float) -> void:
	run += dt
	var p = g.players[taker]
	if order.what == "short":
		# Two steps are enough to roll it to somebody.
		if run >= .25:
			_strike()
		else: p.animate(1.2,dt,false)
		return
	var way := _direction() if kind in ["free","penalty"] else Vector3(reticle.x-at.x,0,reticle.z-at.z).normalized()
	var aside := Vector3(-way.z,0,way.x)
	var left: bool = g.attributes[taker].left
	var foot := -1.0 if left else 1.0
	# The hips at contact: just behind the ball, on the standing foot's side.
	var contact := at-way*.46-aside*.13*foot
	var clip: Dictionary = Motion.clip("approach") if "elapsed" in p else {}
	if clip.is_empty():
		p.position = start.lerp(contact,minf(1,run/(JOG+SPAN-SKIP)))
	else:
		var hips: PackedVector3Array = clip.hips
		var last := hips[hips.size()-1]
		var place_at := func(t: float) -> Vector3:
			var f := clampf(t/SPAN,0,1)*(hips.size()-1)
			var h := hips[int(f)].lerp(hips[mini(int(f)+1,hips.size()-1)],f-int(f))-last
			return contact+way*(-h.z)+aside*h.x*foot
		if run < JOG:
			var f := run/JOG
			p.position = start.lerp(place_at.call(SKIP),f*f*(3-2*f)*.6+f*.4)
			_face(taker,at+way*3,minf(1,9*dt))
		else:
			if p.event != "approach":
				p.action("approach")
				p.elapsed = SKIP
			p.position = place_at.call(SKIP+run-JOG)
			_face(taker,at+way*8,minf(1,12*dt))
	p.position.y = 0
	if run >= JOG+SPAN-SKIP:
		_strike()
		return
	p.animate(2.6 if run < JOG else 1.6,dt,false)

const CURL := .30

func _speed(push: float, dip: bool) -> float: return lerpf(17.5,31.0,push)+(1.5 if dip else 0.0)

## Seconds a delivery is in the air.
func _airtime(far: float) -> float: return (.62+far*.0265)*(.78 if dipping else 1.0)

func _strike() -> void:
	var i := taker
	var from: Vector3 = at+Vector3.UP*g.RADIUS
	g.ball.position = from
	g.players[i].position.y = 0
	struck = kind
	origin = kind
	since = 0.0
	live = .0001
	fought = 0.0
	match order.what:
		"short":
			var j: int = short_man if short_man >= 0 else g.receiver(i)
			kind = ""
			view = {}
			live = 0.0
			struck = ""
			g.cursor.visible = true
			g.pass_to(i,j,false)
		"cross":
			_deliver(i,from)
			# The camera is back where play is seen from before the ball comes down.
			leave = .12
		_:
			_shoot(i,from)
	kind = ""
	for w in wall:
		if g.STAR == w and g.mode == "player": continue
		if rng.randf() < .8: jumps[w] = rng.randf_range(.10,.24)
	if "event" in g.players[i] and g.players[i].event == "approach": g.players[i].action("instep")

func _shoot(i: int, from: Vector3) -> void:
	if struck == "penalty" and g.gloves.mine(_keeper()) and g.gloves.dive.get("age",0.0) > .13 and rng.randf() < .62:
		# Whoever jumps too early shows them the other corner.
		reticle.z = absf(reticle.z)*(-1.0 if g.gloves.dive.side > 0 else 1.0)
	var skill := ability(i,"penalty" if struck == "penalty" else "free")
	var far := from.distance_to(place(GOAL,0))
	var over := maxf(0,power-.88)*5.0
	# Even specialists miss by half a metre from 25 metres.
	var spread := lerpf(1.15,.34,clampf((skill-52)/42.0,0,1))*(.8 if struck == "penalty" else far/24.0)*(1+over)*(1.25 if dipping else 1.0)*(1+.25*absf(bend))
	spread *= 1.0+.22*g.rigor()-.22
	spread *= .76 if i == g.controlled else 1.4
	spread *= 1.0-.30*g.perk(i,"dead")
	var target := reticle+Vector3(0,rng.randfn(0,spread*.62)+over*.7,rng.randfn(0,spread))
	if i != g.controlled: target -= g.elements.drift(.065,far/25.0)*g.elements.allows(i)
	target.y = maxf(.12,target.y)
	var chance := .76 if struck == "penalty" else clampf(.115-(far-18)*.006,.02,.13)
	g.penalty_kick = struck == "penalty"
	g.gamble = 0
	if struck == "penalty" and not g.gloves.mine(_keeper()): g.gamble = 1 if rng.randf() < .47 else -1
	if struck == "penalty": g.stats[i].pens += 1
	g.count_shot(i,far,chance,"penalty" if struck == "penalty" else "free kick")
	var curl := bend*CURL
	var dip := 4.6 if dipping else 0.0
	var v := solve(from,target,_speed(power if power > .06 else .4,dipping),curl,dip)
	g.release(i,v)
	g.spin = curl
	g.dip = dip
	# The view behind the wall costs the goalkeeper a moment.
	g.veil = (.13 if i == g.controlled else .05) if wall.size() >= 3 else 0.0

func _deliver(i: int, from: Vector3) -> void:
	var skill := ability(i,"corner")
	var goal := reticle
	goal.y = 0
	var far := from.distance_to(goal)
	var spread: float = lerpf(1.9,.55,clampf((skill-52)/42.0,0,1))*(far/32.0)*(.8 if i == g.controlled else 1.0)*(1.0-.30*g.perk(i,"dead"))
	goal += Vector3(rng.randfn(0,spread),0,rng.randfn(0,spread))
	var time := _airtime(far)
	if i != g.controlled: goal -= g.elements.drift(g.AIR_DRAG,time)*g.elements.allows(i)
	var curl := bend*CURL*.8
	var v := float_to(from,goal+Vector3.UP*1.95,time,curl)
	# Whoever attacks that zone goes for it.
	var j := -1
	if order.has("target") and not g.stats[order.target].reds: j = order.target
	else:
		var near := INF
		for k in zones:
			var gap: float = zones[k].distance_to(goal)
			if gap < near and not g.stats[k].reds:
				near = gap
				j = k
	g.stats[i].passes += 1
	g.sender = i
	g.passes[i/11] += 1
	g.target = j
	g.through = false
	g.lofted = true
	g.rolling_pass = false
	g.landing = goal
	g.lead_target = goal
	if j >= 0: zones[j] = goal
	var out: float = goal.distance_to(g.spot(_keeper()))
	brave = depth_of(goal) > 45.0 and rng.randf() < clampf(1.2-out*.17+(g.attributes[_keeper()].defending-74)*.012,.04,.85)
	g.release(i,v)
	g.lofted = true
	g.spin = curl
	g.moment.emit("delivery",i)
	if team == 0 and g.mode != "player" and j >= 0: g.controlled = j

# ---- ballistics: the same steps as the ball in match.gd ----

static func step(v: Vector3, curl: float, dip: float, drag: float) -> Vector3:
	v = v.rotated(Vector3.UP,curl*STEP)
	v.y -= (9.81+dip)*STEP
	return v*exp(-drag*STEP)

func trace(from: Vector3, v: Vector3, curl: float, dip: float, seconds: float, drag := .065) -> PackedVector3Array:
	var out := PackedVector3Array([from])
	var p := from
	for n in int(seconds/STEP):
		v = step(v+g.elements.push(drag,STEP),curl,dip,drag)	# you see what the wind makes of it
		curl *= exp(-STEP*.3)
		p += v*STEP
		if p.y < g.RADIUS: break
		out.append(p)
	return out

## Launch velocity of the given speed that passes through `target`.
func solve(from: Vector3, target: Vector3, speed: float, curl: float, dip: float) -> Vector3:
	var flat := Vector3(target.x-from.x,0,target.z-from.z)
	var far := flat.length()
	var way := flat/far
	var right := Vector3(-way.z,0,way.x)
	var time := far/speed*1.04
	var up := (target.y-from.y)/time+.5*(9.81+dip)*time
	var yaw := -curl*time*.5
	for round_no in 7:
		up = clampf(up,-2.0,speed*.62)
		var v := way.rotated(Vector3.UP,yaw)*sqrt(speed*speed-up*up)+Vector3.UP*up
		var p := from
		var c := curl
		var t := 0.0
		while (p-from).dot(way) < far and t < 3.0:
			v = step(v,c,dip,.065)
			c *= exp(-STEP*.3)
			p += v*STEP
			t += STEP
		var past := ((p-from).dot(way)-far)/maxf(1,v.dot(way))
		p -= v*past
		up += (target.y-p.y)/maxf(.2,t)
		yaw += (p-target).dot(right)/far
	return way.rotated(Vector3.UP,yaw)*sqrt(maxf(1,speed*speed-up*up))+Vector3.UP*up

## Launch velocity that is at `target` after `time`.
func float_to(from: Vector3, target: Vector3, time: float, curl: float) -> Vector3:
	var v := (target-from)/time+Vector3.UP*.5*9.81*time
	for round_no in 6:
		var p := from
		var w := v
		var c := curl
		for n in int(time/STEP):
			w = step(w,c,0.0,g.AIR_DRAG)
			c *= exp(-STEP*.3)
			p += w*STEP
		v += (target-p)/time
	return v

## The path the ball would take now, for the line on the screen.
func preview() -> PackedVector3Array:
	if not human() or run >= 0: return PackedVector3Array()
	var from: Vector3 = at+Vector3.UP*g.RADIUS
	if kind in ["free","penalty"]:
		var dip := 4.6 if dipping else 0.0
		return trace(from,solve(from,reticle,_speed(power if charging else .42,dipping),bend*CURL,dip),bend*CURL,dip,1.7)
	var goal := reticle
	return trace(from,float_to(from,goal+Vector3.UP*1.95,_airtime(from.distance_to(goal)),bend*CURL*.8),bend*CURL*.8,0.0,2.4,g.AIR_DRAG)

# ---- after the kick ----

func follow(dt: float) -> void:
	since += dt
	linger(dt)
	if live <= 0: return
	live += dt
	fought -= dt
	hop(dt)
	var settled: bool = g.possession >= 0 and live > .1
	if settled or live > 4.2 or g.delay > 0:
		clear()
		return
	if leave < 0 and (live > 1.4 or g.beyond > 0) and struck in ["free","penalty"]: leave = .1
	if live > .9:
		for i in wall:
			if "shielding" in g.players[i]: g.players[i].shielding = false

## Holds the view for a moment, so that nobody misses what comes of the kick.
func linger(dt: float) -> void:
	if view.is_empty(): return
	if leave >= 0:
		leave -= dt
		if leave < 0: view = {}
	g.cursor.visible = view.is_empty() or watching

## The wall goes up, and always comes down again.
func hop(dt: float) -> void:
	for i in jumps:
		jumps[i] -= dt
		var t: float = -jumps[i]/.56
		g.players[i].position.y = .42*4*t*(1-t) if t > 0 and t < 1 else 0.0

## Where a player runs while the delivery is in the air, or INF for normal play.
func errand(i: int) -> Vector3:
	if live <= 0 or struck in ["penalty",""]: return Vector3.INF
	if i in wall and live < .8: return g.spot(i)
	if struck == "free" and g.shot_age >= 0:
		# Follow up in case the goalkeeper drops it.
		return zones[i] if zones.has(i) else Vector3.INF
	if zones.has(i): return zones[i]
	if marks.has(i) and zones.has(marks[i]):
		var goal: Vector3 = zones[marks[i]]
		return goal+(place(GOAL,0)-goal).normalized()*.55
	if places.has(i) and i/11 != team and live < 2.0: return places[i]
	return Vector3.INF

func hurry(i: int) -> bool: return live > 0 and live < 2.2 and (zones.has(i) or marks.has(i))

## The ball against the bodies of the wall. True when it was stopped.
func hits_wall(before: Vector3) -> bool:
	if live <= 0 or live > 1.4 or struck != "free" or blocked: return false
	var now: Vector3 = g.ball.position
	for i in wall:
		if g.stats[i].reds: continue
		var feet: Vector3 = g.players[i].position
		var near := Geometry3D.get_closest_points_between_segments(before,now,feet,feet+Vector3.UP*(HEAD-.26))
		var gap := near[0].distance_to(near[1])
		if gap > .36: continue
		blocked = true
		g.ball.position = near[0]
		var way: Vector3 = g.flight
		g.last_touch = i
		g.shot_age = -1.0
		g.spin = 0.0
		g.dip = 0.0
		g.veil = 0.0
		g.target = -1
		g.flagged.clear()
		if gap > .27:
			# A touch on the shoulder: slower, and somewhere else.
			g.flight = way.rotated(Vector3.UP,rng.randf_range(-.5,.5))*rng.randf_range(.45,.7)+Vector3.UP*rng.randf_range(1,4)
		else:
			g.flight = -way.slide(Vector3.UP).rotated(Vector3.UP,rng.randf_range(-1.1,1.1))*rng.randf_range(.16,.34)+Vector3.UP*rng.randf_range(1.5,4)
		for w in wall: g.cooldown[w] = maxf(g.cooldown[w],.35)
		g.audio.cue("save")
		g.say("Into the wall",1.2)
		g.moment.emit("wall",i)
		leave = .2
		return true
	return false

## Who gets their head, or their hands, to a delivery. True when somebody did.
func duel() -> bool:
	if live <= .25 or struck not in ["corner","wide","free"] or not g.lofted or fought > 0: return false
	var p: Vector3 = g.ball.position
	if g.flight.y > 1.0 or p.y > 2.72 or p.y < 1.05: return false
	var under := Vector3(p.x,0,p.z)
	var best := -1
	var top := -INF
	for i in 22:
		if g.stats[i].reds or i == taker or g.cooldown[i] > 0: continue
		var spot: Vector3 = g.spot(i)
		spot.y = 0
		var keeper := i%11 == 0
		if g.gloves.mine(i) and i/11 != team: continue	# the user comes for it or stays
		if keeper and (i/11 == team or depth_of(spot) < 41 or not brave and spot.distance_to(under) > .9): continue
		var arm := 1.5 if keeper else 1.02
		var gap := spot.distance_to(under)
		var tall := float(g.lineup[i].get("height_cm",182)) if i < g.lineup.size() else 182.0
		if gap > arm or p.y > (2.72 if keeper else 2.32+(tall-182)*.01): continue
		var value := ability(i,"header")*.045+(1-gap/arm)*1.5+rng.randf()*1.9
		if keeper: value += 2.2 if depth_of(spot) > 46 else .8
		if i/11 != team and not keeper: value += 1.2	# facing the ball
		if i == g.controlled and Input.is_action_pressed("shoot"): value += .8
		if value > top:
			top = value
			best = i
	if best < 0: return false
	fought = .3
	if best%11 == 0: _claim(best)
	elif best/11 == team: _head(best)
	else: _clear(best)
	return true

func _claim(i: int) -> void:
	if rng.randf() < .66:
		g.stats[i].claims += 1
		g.save_gesture(i,"claim")
		g.receive(i)
		g.moment.emit("claim",i)
		return
	g.stats[i].punches += 1
	g.save_gesture(i,"claim")
	_away(i,Vector3(13,5.5,0))
	g.moment.emit("punch",i)

func _head(i: int) -> void:
	var height: float = g.ball.position.y
	g.give(i,g.ground())
	g.ball.position.y = height
	g.air._show(i,"header")
	if g.spot(i).distance_to(g.forward(i)*GOAL) < 17:
		g.header = true
		# Jumping with a marker on the shoulder, few of them go where they should.
		g.crowded = rng.randf_range(2.8,5.2) if i != g.controlled else rng.randf_range(2.4,4.1)
		g.shoot(i)
		g.crowded = 1.0
		g.header = false
	else: g.pass_to(i,g.receiver(i),false)
	clear()

func _clear(i: int) -> void:
	g.air._show(i,"header")
	g.stats[i].interceptions += 1
	if rng.randf() < .16 and absf(g.ground().x) > 44:
		# Off the wrong side of the head, and behind.
		_away(i,Vector3(-9,3,0))
	else: _away(i,Vector3(rng.randf_range(9,14),rng.randf_range(4,6.5),0))
	g.moment.emit("clear",i)

func _away(i: int, push: Vector3) -> void:
	g.flight = g.forward(i)*push.x+Vector3(0,push.y,rng.randf_range(-6,6))
	g.last_touch = i
	g.target = -1
	g.previous = -1
	g.flagged.clear()
	g.spin = 0
	g.dip = 0
	g.lofted = true
	g.rolling_pass = false
	g.shot_age = -1.0
	g.landing = g.ground()+g.flight.slide(Vector3.UP)*1.1
	g.cooldown[i] = .45
	g.audio.cue("kick")
	zones.clear()
	marks.clear()

# ---- camera ----

func _camera() -> void:
	view = {}
	watching = not human() and kind not in ["free","penalty"]
	# Somebody in goal wants to see it from there.
	if g.gloves.mine(_keeper()) and g.camera_name == g.gloves.VIEW:
		watching = true
		return
	# From the side, the way the match is shown, with the whole box in it. So is a ball from the
	# far side: from behind it left and right would change places.
	var stand := -1.0 if g.turned else 1.0
	var upfield: bool = g.camera_name in ["Chase","Pro",g.gloves.VIEW]
	if not watching and not upfield and kind in ["corner","wide"] and at.z*stand < -4.0:
		view = {"at":Vector3(side_x()*36.5,13.0,25*stand),"look":place(46.0,-9.0*stand)+Vector3.UP*.6,"fov":41.0}
		return
	if watching:
		view = {"at":Vector3(side_x()*39.5,14.5,31*stand),"look":Vector3(side_x()*44.5,.8,-1.0*stand),"fov":40.0}
		return
	var way := _direction() if kind in ["free","penalty"] else (place(45.5,0)-at).normalized()
	var aside := Vector3(-way.z,0,way.x)
	var left: bool = g.attributes[taker].left
	var free_side := (1.0 if left else -1.0)*-1.0
	match kind:
		"penalty": view = {"at":at-way*7.0+aside*.5*free_side+Vector3.UP*1.75,"look":place(GOAL,0)+Vector3.UP*1.0,"fov":38.0}
		"free": view = {"at":at-way*7.6+aside*.45*free_side+Vector3.UP*2.15,"look":place(GOAL,at.z*.12)+Vector3.UP*1.15,"fov":clampf(860.0/at.distance_to(place(GOAL,0)),28,42)}
		"wide": view = {"at":at-way*7.0+Vector3.UP*6.0,"look":place(43.5,signf(at.z)*1.5)+Vector3.UP*.6,"fov":40.0}
		_: view = {"at":at-way*6.0+Vector3.UP*7.2,"look":place(45.6,signf(at.z)*4.0)+Vector3.UP*.8,"fov":33.0}
