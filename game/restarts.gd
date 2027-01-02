extends RefCounted
## The time between two bits of play. The ball runs out or a flag goes up, somebody goes
## to get it, the others walk to where they are needed, and it goes on. Nobody freezes and
## nobody jumps to another place.

const LONG := 6.0	# nobody waits longer than this

var g	# the match
var on := true	# drills put the ball where they want it
var kind := ""	# "Throw in", "Goal kick", "Corner", "Offside" or "Free kick"
var team := 0
var taker := -1
var at := Vector3.ZERO	# where play goes on
var age := 0.0
var rushed := false	# somebody has pressed a button because it takes too long
var late := []	# cautions kept until play stopped: [offender, colours, text]

func _init(game) -> void: g = game

func clear() -> void:
	kind = ""
	taker = -1

func waiting() -> bool: return kind != ""

func begin(what: String, side: int, place: Vector3, who := -1) -> void:
	kind = what
	team = side
	at = place
	age = 0.0
	rushed = false
	g.whistle.restart(side)
	taker = who if who >= 0 else side*11 if what == "Goal kick" else g.nearest(side,place)
	if taker < 0: taker = side*11
	g.footwork.clear()
	g.tackles.going = {}
	g.possession = -1
	g.target = -1
	g.lofted = false
	g.shot_age = -1.0
	g.throw_in = false
	g.flagged.clear()
	g.last_touch = side*11+5	# everybody moves as if this side had the ball
	for t in 2:
		g.chase[t] = -1
		g.pressure[t] = -1
		g.swarm[t] = -1
	if g.team_can_switch() and side == 0 and what != "Goal kick": g.controlled = taker
	g.say(what)
	if g.get_meta("hint",false) and what in ["Goal kick","Corner"] and not (g.mode == "player" and taker == g.STAR):
		# Once in a match, so that people find it.
		g.set_meta("hint",false)
		g.say(what+"   •   press a kick button to speed it up",2.4)
	if what in ["Throw in","Goal kick","Corner"]: g.officials.ball_out(what,side,g.ground())
	if not late.is_empty():
		var row: Array = late.pop_front()
		if not g.stats[row[0]].reds:
			g.officials.caution(row[0],row[1])
			g.say(row[2],2.4)

## One step of it. False when play is on.
func tick(dt: float) -> bool:
	if kind == "": return false
	age += dt
	if not g.changes.showing() and age > .35: g.changes.start()
	_roll(dt)
	for i in 22:
		if g.stats[i].reds or g.changes.takes(i): continue
		if i == taker: _fetch(dt)
		else: g.move_player(i,dt)
	g.part_bodies()
	g.show_ball(dt)
	g.update_camera(dt)
	if g.changes.play(dt): return true
	if kind == "": return true
	g.cursor.visible = g.officials.view.is_empty()
	if g.officials.showing():
		if age > .7: for key in ["pass_ball","shoot","lob","tackle"]: if Input.is_action_just_pressed(key): g.officials.hurry()
		if g.officials.showing(): return true
	var gap: Vector3 = g.spot(taker)-_place()
	gap.y = 0
	var there := gap.length() < .75
	# A kick button means: get on with it. Only for restarts that somebody else takes.
	if age > .2 and g.mode != "ai" and ["pass_ball","shoot","lob"].any(func(key): return Input.is_action_just_pressed(key)): rushed = true
	var slow := 1.0 if g.whistle.wastes(team) and taker != g.controlled and not rushed else 0.0	# nobody in a hurry
	match kind:
		"Corner":
			if age > (.5 if rushed else .95): _go_on()
		"Goal kick": if age > (.3 if rushed else .55+slow) and there or age > (2.0 if rushed else LONG): _go_on()
		"Throw in": if age > .35+slow and there and g.ground().distance_to(_place()) < .9 or age > LONG: _go_on()
		_: if age > .5 and there and (age > 2.4 or _room() or _asked()) or age > LONG: _go_on()
	return true

# Opponents have gone far enough away.
func _room() -> bool:
	for i in range((1-team)*11,(1-team)*11+11):
		if not g.stats[i].reds and g.spot(i).distance_to(at) < 5.5: return false
	return true

func _asked() -> bool: return taker == g.controlled and (Input.is_action_just_pressed("pass_ball") or Input.is_action_just_pressed("lob"))

# The ball runs out of steam behind the line, or wherever play was stopped.
func _roll(dt: float) -> void:
	var b: Node3D = g.ball
	var outside: bool = absf(b.position.z) > 34 or absf(b.position.x) > 52.5
	g.flight.y -= 9.81*dt
	var flat: Vector3 = g.flight.slide(Vector3.UP).move_toward(Vector3.ZERO,(16.0 if outside else 6.0)*dt)
	g.flight = Vector3(flat.x,g.flight.y,flat.z)
	b.position += g.flight*dt
	if b.position.y < g.RADIUS:
		b.position.y = g.RADIUS
		g.flight.y = -g.flight.y*.4 if g.flight.y < -1.2 else 0.0
	if kind == "Throw in" and age > .55:
		# Somebody behind the line rolls it back.
		var back: Vector3 = _place()-b.position
		back.y = 0
		if back.length() > .3: g.flight = Vector3(0,g.flight.y,0)+back.normalized()*clampf(back.length()*2.6,1.6,7.0)
	# The boards.
	var edge := 36.9
	if absf(b.position.z) > edge:
		b.position.z = signf(b.position.z)*edge
		g.flight.z *= -.25
	if absf(b.position.x) > 57.3:
		b.position.x = signf(b.position.x)*57.3
		g.flight.x *= -.2
	if flat.length() > .05: b.rotate(Vector3.UP.cross(flat).normalized(),flat.length()*dt/g.RADIUS)

func _place() -> Vector3:
	if kind == "Throw in": return Vector3(at.x,0,signf(at.z)*34.15)
	return at

func _fetch(dt: float) -> void:
	var p = g.players[taker]
	var gap: Vector3 = _place()-g.spot(taker)
	gap.y = 0
	var far := gap.length()
	# Not in a hurry when they are nearly there, but nobody waits for long either.
	var speed := clampf(maxf(far*1.5,far/maxf(.3,(1.3 if rushed else 2.6)-age)),1.4,9.2 if rushed else 8.2)
	var want := gap.normalized()*minf(speed,far*5.0) if far > .12 else Vector3.ZERO
	if kind == "Corner": want = want.limit_length(4.6)
	g.velocity[taker] = g.Pace.step(g.velocity[taker],want,dt,1.15,1.2)
	p.position += g.velocity[taker]*dt
	var look: Vector3 = g.velocity[taker] if g.velocity[taker].length() > 1.2 and far > 1.5 else -at if kind == "Throw in" else g.forward(taker)
	look.y = 0
	p.rotation.y += clampf(angle_difference(p.rotation.y,atan2(-look.x,-look.z))*minf(1,9*dt),-9*dt,9*dt)
	g.facing[taker] = -p.basis.z
	if p.has_method("locomotion"): p.locomotion(false,false)
	g.senses(taker)
	if "wish" in p:
		p.wish = want
		p.wish_yaw = atan2(-look.x,-look.z)
	p.animate(g.velocity[taker].length(),dt,false)

func _go_on() -> void:
	var what := kind
	var who := taker
	var side := team
	clear()
	if what == "Corner":
		# The last picture is kept before anybody is put to the flag.
		g.melting.emit()
		g.rig.melted = true
		g.restart_ball("Corner",side,at,g.nearest(side,at))
		return
	g.restart_ball(what,side,Vector3(at.x,0,signf(at.z)*34.15) if what == "Throw in" else at,who)
