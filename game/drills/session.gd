extends "res://game/match.gd"
## What all drills share: a few players on an empty training pitch, a countdown, a
## mark, tries one after the other and the end. Running, passing, shooting, tackling
## and the ball are those of a match.
##
## Whoever is not needed counts as sent off, so nothing in the match asks for them.

signal session_complete(first: int, scored: int)
const Gear = preload("res://world/drill_kit.gd")
const AWAY := Vector3(-50,0,-33)	# where the others are parked
var kind := ""
var crew: Array = [9]
var gear
var mark := 0.0
var clock := 0.0	# seconds since the start, only while the ball is live
var limit := 0.0	# seconds of the whole drill, 0 without one
var attempt := 0
var attempts := 0
var phase := "ready"	# "ready", "live" or "after" a try
var rest := 0.0
var netted := false
var streak := 0
var tries: Array[int] = []	# 0 missed, 1 fair, 2 good, one for each try
var flash := {"text":"","good":true,"age":9.0}
var facts: Array = []	# lines for the end: words and value
var count := 0.0

func _ready():
	sets.enabled = false
	super()
	box.set_process(false)
	gear = Gear.new()
	add_child(gear)
	for i in 22:
		if i in crew: continue
		stats[i].reds = 1
		players[i].visible = false
		players[i].position = AWAY+Vector3(0,0,i*.9)
	role_slot = CENTRE if STAR != 0 else 0
	message = ""
	audio.size = .12
	_build()
	_turn()
	update_camera(1.0)

## The cones, lamps and lines.
func _build() -> void: pass
## Puts everybody in place for the next try.
func _turn() -> void: pass
## Every frame while the ball is live.
func _step(_dt: float) -> void: pass
## What a team mate or somebody in a bib does with the ball. True when it is decided.
func _act(_i: int) -> bool: return false
## Where a player wants to be, or INF to leave it to the match.
func _station(_i: int) -> Vector3: return Vector3.INF
## The ball has gone out of play or into a goal.
func _gone(_goal: bool, _east: bool) -> void: _done("Out",0)
func _foul(_offender: int) -> void: _done("Foul",0)
## Somebody has the ball at the feet: who, and who had it before.
func _taken(_i: int, _from: int, _pass: bool) -> void: pass

func open_play() -> void:
	if opened: return
	opened = true
	phase = "count"
	count = 3.0

func set_down(i: int, at: Vector3, look := Vector3.INF) -> void:
	players[i].position = at
	velocity[i] = Vector3.ZERO
	cooldown[i] = 0.0
	facing[i] = (look-at).normalized() if look != Vector3.INF and look.distance_to(at) > .1 else forward(i)
	players[i].basis = Basis.looking_at(facing[i])

## The ball at somebody's feet without counting as a pass.
func hand(i: int) -> void:
	last_touch = -1
	target = -1
	call_kind = ""
	loose_by = -1
	turnover = 0
	sliding = -1
	parried = 99.0
	super.give(i,spot(i)+facing[i]*.5)

func award(points: float, words: String, good := true) -> void:
	mark = maxf(0,mark+points)
	flash = {"text":words+("" if points == 0 else "   %+d"%roundi(points)),"good":good,"age":0.0}

## The end of a try. 0 missed, 1 fair, 2 good.
func _done(words: String, grade: int, points := 0.0, wait := 1.25) -> void:
	if phase != "live": return
	award(points,words,grade > 0)
	if attempts: tries.append(grade)
	phase = "after"
	rest = wait

func _next() -> void:
	netted = false
	beyond = -1.0
	shot_age = -1.0
	highlight = ""
	message = ""
	if attempts and attempt >= attempts:
		_end()
		return
	phase = "live"
	_turn()
	if attempts: energy[STAR] = maxf(energy[STAR],minf(fresh,.9))

func _end() -> void:
	if over: return
	over = true
	audio.cue("whistle3")
	session_complete.emit(roundi(mark),home)

func _physics_process(dt: float):
	if over: return
	flash.age += dt
	if phase == "ready": return
	if phase == "count":
		var before := ceili(count)
		count -= dt
		if ceili(count) != before or before == 3 and count > 2.98: audio.cue("bounce1")
		_idle(dt)
		if count <= 0:
			phase = "live"
			audio.cue("whistle")
			count = 0
		return
	if phase == "after":
		if Input.is_action_just_pressed("camera"): rig.cycle(self)
		_settle(dt)
		rest -= dt
		if rest <= 0: _next()
		return
	minute = 10
	added_time = 0
	clock += dt
	_step(dt)
	if over or phase != "live": return
	super(dt)
	if phase == "live": _solid()
	if limit > 0 and clock >= limit and not over:
		clock = limit
		_end()

func _idle(dt: float) -> void:
	for i in crew:
		players[i].animate(0.0,dt,false)
		senses(i)
	show_ball(dt)
	update_camera(dt)

## Everybody slows down, the ball rolls on for a moment.
func _settle(dt: float) -> void:
	for i in crew:
		velocity[i] = velocity[i].move_toward(Vector3.ZERO,7*dt)
		players[i].position += velocity[i]*dt
		if players[i].has_method("locomotion"): players[i].locomotion(false,false)
		players[i].animate(velocity[i].length(),dt,false)
		senses(i)
	netting.tick(dt)
	if netted: into_net(dt)
	elif possession < 0:
		flight.y -= 9.81*dt
		ball.position += flight*dt
		if ball.position.y < RADIUS:
			ball.position.y = RADIUS
			flight.y = -flight.y*.45 if flight.y < -1 else 0.0
			flight = flight.move_toward(Vector3.ZERO,ROLL_DECEL*dt)
		ball.position.x = clampf(ball.position.x,-58,58)
		ball.position.z = clampf(ball.position.z,-39,39)
	show_ball(dt)
	update_camera(dt)

## Plastic defenders stop players and the ball.
func _solid() -> void:
	for at in gear.dummies:
		for i in crew:
			var gap: Vector3 = spot(i)-at
			if gap.length() < .62: players[i].position = at+(gap.normalized() if gap.length() > .01 else Vector3.BACK)*.62
		var off: Vector3 = ground()-at
		if possession < 0 and ball.position.y < 1.7 and off.length() < .36 and flight.dot(off) < 0:
			flight = flight.slide(Vector3.UP).bounce(off.normalized())*.42+Vector3.UP*flight.y*.4
			ball.position += off.normalized()*(.38-off.length())
			rolling_pass = ball.position.y < .3
			lofted = false

# ---- the match, with fewer people ----

func offside_line(_i: int) -> float: return 99.0

func destination(i: int) -> Vector3:
	var at := _station(i)
	return super(i) if at == Vector3.INF else at

func decide():
	if possession != controlled and _act(possession): return
	super()

func give(i: int, point: Vector3):
	var from := last_touch
	var passed := target >= 0
	super(i,point)
	if phase == "live": _taken(i,from,passed)

func foul(offender: int) -> void: award_foul(offender)

func award_foul(offender: int):
	if phase != "live": return
	gesture(possession,"fall")
	audio.cue("whistle")
	_foul(offender)

func boundary():
	if phase != "live": return
	var at := ground()
	var goal := absf(at.x) > 52.5 and absf(at.z) < 3.66 and ball.position.y < 2.44 and not missed
	if goal:
		netted = true
		if at.x > 0: home += 1
		else: away += 1
		audio.cue("net")
	_gone(goal,at.x > 0)

## Out of the way for drills without a ball. It waits where the eyes should be.
func hide_ball(at: Vector3) -> void:
	possession = -1
	target = -1
	last_touch = -1
	flight = Vector3.ZERO
	ball.visible = false
	ball.position = at+Vector3.UP*.9
	for i in crew: cooldown[i] = 1.0

func staffed() -> bool: return false
