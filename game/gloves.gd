extends RefCounted
## The goalkeeper in the hands of the user: where they stand, dives, high balls, going down
## at somebody's feet, shouting at the defence, and the quiet minutes in between.
##
## A save is geometry. A dive moves the body sideways and stretches it out, and the ball
## has to meet that body on its way. Nobody is pulled to the ball.

const VIEW := "Keeper"	# the camera behind the goal, see cameras.gd
const POST := 3.66
const BAR := 2.44
const LINE := -52.5
const SPAN := .30	# seconds until the arms are stretched out
const FALL := .52	# after that a dive comes down
const UP := 1.12	# and then they are on their feet again

## How much the game does for you: 0 nothing, 1 it keeps you on the right line and shows where
## a shot goes, 2 it also comes out and dives when you do not.
static var help := 1

var g	# the match
var dive := {}	# {age, way, side, spring, stretch, high, block}
var jump := {}	# {age, punch} for a high ball
var low := {}	# {age, way} down at somebody's feet
var ready := {}	# a dive that waits for the right moment: {stick, share}
var shot := {}	# the shot on its way: {at, eta, goal, guess, noise, age}
var rushing := false	# on the way out to the ball
var skipping := false	# fast forward while nothing happens here
var quiet := 0.0	# for how long nothing has
var back_line := 0	# where the user wants the defence: -1 deep, 1 high
var pace := 1.0	# how fast time goes by
var glance := ""
var tell := 0.0	# the side a penalty taker seems to look at, -1 or 1
var told := false
var rest := 0.0
var grab := 0.0	# seconds until the hands try to take a ball at somebody's feet again
var ring: MeshInstance3D
var rng := RandomNumberGenerator.new()

func _init(game) -> void:
	g = game
	rng.randomize()

## Whether the user stands in goal.
func active() -> bool: return g.STAR == 0 and g.mode == "player" and g.controlled == 0 and g.stats.size() > 0 and not g.stats[0].reds

func mine(i: int) -> bool: return i == 0 and active()

## In the air or on the grass. The legs do not decide then.
## Whether the ball belongs to an opponent, or came off these hands, near enough to use them.
func hands() -> bool:
	var at: Vector3 = g.spot(0)
	return at.x < -35.5 and absf(at.z) < 20.5 and (g.last_touch >= 11 or g.last_touch == 0 or g.lofted)

func busy(i: int) -> bool: return i == 0 and not (dive.is_empty() and jump.is_empty() and low.is_empty())

func skill(key: String) -> float:
	var a: Dictionary = g.attributes[0]
	var own := {"diving":"cat","handling":"mitts","reflexes":"nerves"}
	return clampf((float(a.get(key,a.defending))-48.0)/47.0+(.14*g.perk(0,own[key]) if own.has(key) else 0.0)+(.06 if g.style == 1 and key == "reflexes" else 0.0),0,1.15)

func clear() -> void:
	dive = {}
	jump = {}
	low = {}
	ready = {}
	shot = {}
	rushing = false
	skipping = false
	tell = 0.0
	told = false
	glance = ""
	pace = 1.0
	if ring: ring.visible = false

# ---- time ----

## Steps of the match in one picture, and how long each of them is.
func steps() -> int: return 3 if skipping else 1

func stretch(dt: float) -> float: return dt*(1.2 if skipping else pace)

## Nothing here needs a goalkeeper.
func calm() -> bool:
	if g.possession == 0 or g.target == 0 or not shot.is_empty() or g.over or "phase" in g: return false
	if g.breaks.waiting() and g.breaks.kind == "Goal kick" and g.breaks.team == 0: return false
	if g.sets.kind != "" and g.sets.team == 1 and g.sets.at.x < 4: return false
	var x: float = g.ground().x
	var theirs: bool = g.possession >= 11 or g.possession < 0 and g.last_touch >= 11
	return x > (-10.0 if theirs else -28.0)

func toggle_skip() -> void:
	skipping = not skipping
	quiet = 0.0
	if skipping: g.say("Skipping ahead",.8)

## The camera while time flies is the one of the television.
func picture(name: String) -> String: return "Broadcast" if skipping and name == "Keeper" else name

# ---- every step ----

func tick(dt: float) -> void:
	if not active():
		if skipping or not shot.is_empty(): clear()
		return
	rest -= dt
	grab -= dt
	_watch(dt)
	if calm(): quiet += dt
	else:
		quiet = 0.0
		if skipping:
			skipping = false
			g.say("Here they come" if g.possession != 0 and g.target != 0 else "Your ball",.9)
	for state: Dictionary in [dive,jump,low]: if not state.is_empty(): state.age += dt
	if not dive.is_empty() and dive.age > UP: dive = {}
	if not jump.is_empty() and jump.age > .74: jump = {}
	if not low.is_empty() and low.age > .95: low = {}
	_keys(dt)
	if not ready.is_empty():
		# Off the ground so that the arms are out when the ball comes.
		if shot.is_empty(): ready = {}
		elif shot.eta < SPAN+.05:
			var it := ready
			ready = {}
			_launch(it.stick,it.share)
	_mark()

func _keys(dt: float) -> void:
	var held: bool = g.possession == 0
	var pressed := func(key: String) -> bool: return Input.is_action_just_pressed(key)
	if skipping:
		if pressed.call("tackle") or pressed.call("shoot") or g.aim.length() > .5:
			skipping = false
			quiet = 0.0	# the same press must not start it again in the next step
		return
	rushing = false
	if held or busy(0): return
	if pressed.call("switch"):
		back_line = [1,-1,0][[0,1,-1].find(back_line)]
		g.say(["You keep the defence deep","Normal line","You push the defence up"][back_line+1],1.1)
		g.gesture(0,"direct")
	var high: bool = _high_ball()
	var near: float = g.spot(0).distance_to(g.ground())
	# The jump lasts half a second, so what counts is how near the ball will come in that time.
	var way: Vector3 = g.flight.slide(Vector3.UP)*.32
	var soon: float = minf(near,g.spot(0).distance_to(Geometry3D.get_closest_point_to_segment(g.spot(0),g.ground(),g.ground()+way)))
	if pressed.call("tackle"):
		if calm() and quiet > .4:
			toggle_skip()
			return
		if high and soon < 2.6: _leap(false)
	elif pressed.call("lob") and high and soon < 2.8: _leap(true)
	elif pressed.call("shoot") and _theirs():
		if not shot.is_empty() or _penalty(): _throw(g.aim)
		elif g.possession >= 11 and near < 3.4 or g.possession < 0 and near < 3.0 and g.ball.position.y < .9: _go_down()
		elif near < 40: _throw(g.aim)
	if busy(0): return
	rushing = Input.is_action_pressed("tackle") and _theirs() and not calm() and not _penalty()
	_instinct()

func _theirs() -> bool: return g.possession >= 11 or g.possession < 0 and g.last_touch >= 11 or _penalty()

func _penalty() -> bool: return g.sets.kind == "penalty" and g.sets.team == 1 or g.shot_age >= 0 and g.shot_kind == "penalty"

func _high_ball() -> bool: return g.possession < 0 and shot.is_empty() and g.ball.position.y > .8 and g.flight.length() > 2 and (g.lofted or g.sets.live > 0)

# What the body does by itself. A ball close by is always within reach of the hands, and with
# full help they throw themselves as well.
func _instinct() -> void:
	if shot.is_empty() or not shot.goal or _penalty(): return
	var aside: float = absf(shot.at.z-g.spot(0).z)
	if help == 2 and shot.eta < .21 and aside > .5 and aside < 1.7+skill("reflexes")*.8: _throw(Vector3.ZERO,.78)
	elif help == 1 and shot.eta < .15 and aside > .5 and aside < .80+skill("reflexes")*.30: _throw(Vector3.ZERO,.62)

# ---- reading a shot ----

## Where the ball goes, with the same air, curl and bounce as the real thing.
func _path() -> Dictionary:
	var p: Vector3 = g.ball.position
	var v: Vector3 = g.flight
	if v.x > -3.5 or p.x < LINE: return {}
	var curl: float = g.spin
	var dip: float = g.dip
	var plane := minf(g.spot(0).x,p.x-.05)
	var step := 1.0/60
	var out := {}
	for n in 150:
		var before := p
		if g.rolling_pass: v = v.move_toward(Vector3.ZERO,g.ROLL_DECEL*step)
		else:
			v = v.rotated(Vector3.UP,curl*step)
			curl *= exp(-step*.3)
			v.y -= (9.81+dip)*step
			v += g.elements.push(g.AIR_DRAG if g.lofted else .065,step)
			v *= exp(-(g.AIR_DRAG if g.lofted else .065)*step)
		p += v*step
		if p.y < g.RADIUS:
			p.y = g.RADIUS
			dip = 0.0
			v.y = -v.y*.53 if v.y < -1.0 else 0.0
		if not out.has("at") and p.x <= plane:
			var part := clampf((before.x-plane)/maxf(.001,before.x-p.x),0,1)
			out.at = before.lerp(p,part)
			out.eta = (n+part)*step
		if p.x <= LINE:
			out.goal = absf(p.z) < POST+.12 and p.y < BAR+.08
			out.end = p
			break
		if v.x > -1.0: break
	if not out.has("end") or not out.has("at"): return {}
	return out

func _watch(dt: float) -> void:
	var coming: bool = g.possession < 0 and g.shot_age >= 0 and g.last_shot >= 11 and g.flight.x < -3.5 and g.delay <= 0
	var now := _path() if coming else {}
	if now.is_empty() or absf(now.end.z) > 6.5 or now.end.y > 4.5:
		if not shot.is_empty() and not coming or shot.has("age"): shot = {}
	else:
		if shot.is_empty():
			# At first nobody knows exactly where it goes.
			var doubt := lerpf(1.35,.40,skill("positioning"))
			shot = {"age":0.0,"noise":Vector3(0,rng.randf_range(-.5,.5),rng.randf_range(-1,1))*doubt,"whole":maxf(.12,now.eta),"power":g.flight.length()}
			shot.guess = now.at+shot.noise
		shot.merge(now,true)
		shot.age += dt
		var sure := clampf(shot.age/maxf(.10,shot.whole*.55),0,1)
		var eye := 1.0-exp(-14.0*dt)
		shot.guess = shot.guess.lerp(shot.at+shot.noise*(1.0-sure),eye)
	# Time slows down for somebody with good reflexes.
	var slow := 1.0
	if not shot.is_empty() and help > 0 and shot.eta > .02 and dive.is_empty() and not _penalty() and absf(shot.end.z) < 4.6: slow = lerpf(.74,.52,skill("reflexes"))-(.08 if help == 2 else 0.0)
	pace = move_toward(pace,slow,dt*(9.0 if slow < pace else 3.2))

# The ring in the air where the ball will be.
func _mark() -> void:
	var seen: bool = help > 0 and not shot.is_empty() and shot.eta > .03 and not _penalty() and dive.is_empty()
	if ring == null:
		if not seen or not g.is_inside_tree(): return
		ring = MeshInstance3D.new()
		var mesh := TorusMesh.new()
		mesh.inner_radius = .20
		mesh.outer_radius = .26
		mesh.rings = 28
		mesh.ring_segments = 6
		ring.mesh = mesh
		ring.rotation.z = PI/2
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.no_depth_test = true
		ring.material_override = paint
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(ring)
	ring.visible = seen
	if not seen: return
	var at: Vector3 = shot.guess
	at.y = clampf(at.y,.16,3.0)
	ring.position = at
	var close := clampf(1.0-shot.eta/maxf(.15,shot.whole),0,1)
	ring.scale = Vector3.ONE*lerpf(1.9,.85,close)
	ring.material_override.albedo_color = Color("c6ff3d").lerp(Color("ff8a3d"),close*float(shot.goal)) if shot.goal else Color(1,1,1,.55)

# ---- the four things hands can do ----

## Throws themselves to a side. Without a direction it is where the ball seems to go.
func _throw(stick: Vector3, share := 1.0) -> void:
	if busy(0): return
	if help > 0 and not shot.is_empty() and shot.eta > SPAN+.05 and not _penalty(): ready = {"stick":stick,"share":share}
	else: _launch(stick,share)

func _launch(stick: Vector3, share: float) -> void:
	var to: Vector3 = g.ground()-g.spot(0)
	to = to.normalized() if to.length() > .4 else Vector3.RIGHT
	var across := (Vector3(-to.z,0,to.x)+Vector3.BACK*1.2).normalized()
	var side := 0.0
	var known := not shot.is_empty()
	if absf(stick.dot(across)) > .3: side = signf(stick.dot(across))
	elif known and (help > 0 or share < 1.0) and absf(shot.at.z-g.spot(0).z) > .45: side = signf(shot.at.z-g.spot(0).z)
	var q: float = skill("diving")*(.88+.12*g.energy[0])
	var high := clampf(float(shot.at.y) if known else rng.randf_range(.4,1.2),.15,2.4)
	dive = {"age":0.0,"way":across*side,"side":side,"spring":lerpf(1.6,4.3,q)*share,"stretch":lerpf(.58,1.42,q)*lerpf(.72,1.0,share),"high":high,"block":side == 0.0}
	if side == 0.0:
		g.gesture(0,"block" if high < .9 else "catch",1.0 if rng.randf() < .5 else -1.0)
		return
	# Nobody flies past a ball that is near: the body goes as far as the arms still need it to.
	if known and help > 0:
		var need: float = (shot.at-g.spot(0)).dot(dive.way)
		var time := clampf(float(shot.eta),.16,SPAN+.05)
		if need > 0: dive.spring = minf(dive.spring,maxf(1.0,(need-.42-dive.stretch*.8)/time+2.5*time))
	var p = g.players[0]
	if "reach_height" in p: p.reach_height = clampf(high/2.3,0,1)
	if "grab" in p: p.grab = g.ball.position
	g.velocity[0] = across*side*dive.spring
	var kind := "smother" if high < .5 and g.flair.randf() < .5 else "fly" if high > 1.25 and g.flair.randf() < .6 else "dive" if g.flair.randf() < .5 else "stretch"
	g.gesture(0,kind,signf(p.basis.x.dot(dive.way)))
	g.footwork.feel(.15,.25,.12)

## Up for a cross, with two hands or a fist.
func _leap(punch: bool) -> void:
	if busy(0): return
	jump = {"age":0.0,"punch":punch}
	g.gesture(0,"claim")

## Down at the feet of somebody with the ball.
func _go_down() -> void:
	if busy(0): return
	var way: Vector3 = g.ground()+(g.velocity[g.possession] if g.possession >= 0 else g.flight.slide(Vector3.UP))*.16-g.spot(0)
	way.y = 0
	way = way.normalized() if way.length() > .1 else Vector3.RIGHT
	low = {"age":0.0,"way":way,"met":false}
	g.velocity[0] = way*(lerpf(5.0,6.8,skill("diving"))+.8*g.perk(0,"brave"))
	var side: float = g.players[0].basis.x.dot(way)
	g.save_gesture(0,"smother",side if absf(side) > .1 else 1.0)

## Speed while they fly, fall and lie there.
func glide(dt: float) -> Vector3:
	var v: Vector3 = g.velocity[0]
	if not dive.is_empty(): return v.move_toward(Vector3.ZERO,(5.0 if dive.age < SPAN else 16.0)*dt)
	if not low.is_empty(): return v.move_toward(Vector3.ZERO,(7.0 if low.age < .22 else 17.0)*dt)
	# Under a high ball they still go a step with it.
	var gap: Vector3 = g.ground()+g.flight.slide(Vector3.UP)*.12-g.spot(0)
	gap.y = 0
	return v.move_toward(gap.limit_length(1.0)*3.6 if jump.age < .4 else Vector3.ZERO,22*dt)

# ---- where the user steers ----

## The angle: on the line from the ball to the middle of the goal, a little further out the
## nearer the ball is, and back again right before the goal.
func place() -> Vector3:
	var p: Vector3 = g.ground()
	var goal := Vector3(LINE,0,0)
	var gap := p-goal
	var far := gap.length()
	var out := clampf(far*.13,1.1,3.4) if far < 32 else clampf(3.4+(far-32)*.22,3.4,12.0)
	if g.sets.kind in ["corner","wide"] or g.sets.live > 0 and g.sets.struck in ["corner","wide"]: return goal+Vector3(1.2,0,clampf(p.z*.1,-1.2,1.2))
	var at := goal+gap.normalized()*out
	at.x = maxf(at.x,LINE+.55)
	return at

func drive() -> Vector3:
	if not ready.is_empty(): return Vector3(0,0,signf(ready.stick.z)*.8) if absf(ready.stick.z) > .3 else Vector3.ZERO	# the last little step
	if rushing: return _out()
	if g.aim.length() > .15: return g.aim
	if Input.is_action_pressed("shield"): return g.steer_to(0,place())
	if help == 2: return g.steer_to(0,g.heading_for(0,true))
	if help == 1: return g.steer_to(0,place())
	return Vector3.ZERO

func _out() -> Vector3:
	var to: Vector3 = g.ground()
	if g.possession >= 11: to += g.velocity[g.possession]*clampf(g.spot(0).distance_to(to)/14.0,.05,.6)
	elif g.air.eta > 0 and g.air.at.x < -30: to = g.air.at	# where it can be reached with the hands
	elif g.lofted and g.landing.x < -30 and (g.landing-g.ground()).dot(g.flight) > 0: to = g.landing
	else: to += g.flight.slide(Vector3.UP)*clampf(g.spot(0).distance_to(to)/16.0,.05,.7)
	to = Vector3(clampf(to.x,LINE+.4,-22.0),0,clampf(to.z,-24,24))
	return g.steer_to(0,to)

# ---- body and ball ----

## How far the ball passes from the body on its way from `a` to `b`, less what the hands cover.
## Below zero they touch it.
func gap(a: Vector3, b: Vector3) -> float:
	var at: Vector3 = g.spot(0)
	at.y = 0
	if not low.is_empty():
		var tip: Vector3 = at+low.way*lerpf(.5,1.55,smoothstep(.02,.24,low.age))+Vector3.UP*.25
		return _between(a,b,at+Vector3.UP*.35,tip)-.44
	if not jump.is_empty():
		if jump.age < .05 or jump.age > .56: return _between(a,b,at,at+Vector3.UP*1.7)-.40
		var arms: float = lerpf(1.02,1.32,skill("handling"))+.22*g.perk(0,"air")
		var ball := (a+b)*.5
		if ball.y > 2.95: return 9.0
		if ball.y < .75: return _between(a,b,at,at+Vector3.UP*1.2)-.46	# it dropped under the hands, the legs are still there
		return Vector2(ball.x-at.x,ball.z-at.z).length()-arms
	if not dive.is_empty() and not dive.block:
		var out: float = smoothstep(.02,SPAN,dive.age)
		var down := smoothstep(FALL,FALL+.24,dive.age)
		# The arms go to the height of the ball, as long as the body is in the air.
		var most := lerpf(2.52,.42,down)
		var hand := clampf(b.y,.14,most)
		var hip := lerpf(.95,.30,maxf(down,out*.35))
		# They do not reach further than the ball either.
		var tip: Vector3 = at+dive.way*clampf((b-at).dot(dive.way),.10,.42+dive.stretch*out)+Vector3.UP*hand
		return _between(a,b,at-dive.way*.35*down+Vector3.UP*hip,tip)-lerpf(.20,.32,skill("reflexes"))
	# On their feet: the body, and the arms as far as they come in that moment.
	var slow: bool = g.flight.length() < 10
	var arm := lerpf(.50,.66,skill("reflexes"))+(.32 if slow else .12 if dive.get("block",false) else 0.0)
	if g.shot_age >= 0 and g.last_shot >= 11 and not slow and b.y < 1.7:
		# Close to the shooter, arms and legs wide, there is not much goal left to see.
		arm += lerpf(.14,.36,skill("diving"))*smoothstep(8.0,4.0,at.distance_to(g.spot(g.last_shot)))*smoothstep(1.2,2.6,at.x-LINE)
	return _between(a,b,at+Vector3.UP*.1,at+Vector3.UP*(2.15 if slow else 2.25))-arm

func _between(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> float:
	var near := Geometry3D.get_closest_points_between_segments(a,b,c,d)
	return near[0].distance_to(near[1])

## After every step of a ball that belongs to nobody. True when the hands got something of it.
func first(before: Vector3) -> bool:
	if not active() or g.possession >= 0 or g.delay > 0 or rest > 0 or g.last_touch >= 0 and g.last_touch < 11 and g.last_touch != 0 and g.shot_age < 0 and not g.lofted: return false
	if g.last_touch == 0 and (rest > -.35 or g.target >= 0): return false	# not the own pass
	var at: Vector3 = g.spot(0)
	if at.x > -35.5 or absf(at.z) > 20.5 or g.ground().x > -34.0: return false
	if gap(before,g.ball.position) > 0: return false
	if g.lofted and g.shot_age < 0 and (g.ball.position.y > 1.3 or not jump.is_empty()): _cross()
	else: _stop()
	return true

func _stop() -> void:
	var by: int = g.last_shot if g.shot_age >= 0 and g.last_shot >= 11 else -1
	var speed: float = g.flight.length()
	var saved: bool = by >= 0 and (shot.is_empty() and absf(g.ground().z) < POST+.3 or shot.get("goal",false))
	var row: Dictionary = g.stats[0]
	var penalty: bool = by >= 0 and g.shot_kind == "penalty"
	var stretched: float = clampf(g.spot(0).distance_to(g.ground())/2.2,0,1)
	if saved:
		g.saves[0] += 1
		row.saves += 1
		row.worth += clampf(.16+stretched*.30+(speed-16)*.012+maxf(0,18-g.shot_from)*.012,.10,.75)+(.55 if penalty else 0.0)
		if penalty: row.pen_saves += 1
		if by == g.last_touch: g.stats[by].on_target += 1
	# Whether it sticks in the gloves.
	var grip: float = 1.02-maxf(0,speed-13)*.034+(skill("handling")-.5)*.55-stretched*.42-(.25 if low.is_empty() and g.ball.position.y > 2.1 else 0.0)
	var holds: bool = speed < 7 or rng.randf() < grip
	var side: float = signf(g.ground().z-g.spot(0).z)
	if side == 0: side = 1.0
	if holds:
		var age: float = g.shot_age
		if low.is_empty() and dive.is_empty(): g.save_gesture(0,"catch" if g.ball.position.y < 1.7 else "claim",g.players[0].basis.x.dot(g.ground()-g.spot(0)))
		if not low.is_empty(): row.smothers += 1
		if saved:
			_praise(stretched,speed,penalty)
			g.moment.emit("save" if stretched > .4 or speed > 22 else "gather",0)
		elif by < 0 and low.is_empty(): row.claims += int(g.lofted)
		g.parried = 0.0 if saved else g.parried
		g.receive(0)
		if g.keeper_holds():
			g.cradled = 0
			g.gathers = 5.0 if g.ball.position.y < .6 else 14.0
		if saved and stretched > .4: g.feature("save",.5,age)
	else:
		if saved:
			_praise(stretched+.25,speed,penalty)
			g.moment.emit("save",0)
			g.parried = 0.0
			g.feature("save",1.2)
		if dive.is_empty() and low.is_empty(): g.save_gesture(0,"block" if g.ball.position.y < 1.0 else "catch",side)
		# Pushed away. Good hands, or the stick, send it wide of the goal.
		var steer: bool = absf(g.aim.z) > .3
		var wide: float = signf(g.aim.z) if steer else side
		var safe: float = .42+.42*skill("handling")+(.12 if steer else 0.0)
		if stretched > .35 and rng.randf() < safe:
			if absf(g.ground().z) > 1.4 and wide == signf(g.ground().z) and rng.randf() < .55: g.flight = Vector3(-5.0,1.6,wide*12.5)
			elif g.ball.position.y > 1.6: g.flight = Vector3(-6.0,5.5,wide*2.0)
			else: g.flight = Vector3(3.0,2.0,wide*11.0)
		else: g.flight = Vector3(rng.randf_range(4,8),rng.randf_range(1.5,3.5),wide*rng.randf_range(2.0,6.5))
		g.last_touch = 0
		g.shot_age = -1.0
		g.spin = 0.0
		g.dip = 0.0
		g.lofted = false
		g.rolling_pass = false
		g.target = -1
		g.previous = -1
		g.flagged.clear()
		g.cooldown[0] = .30
		rest = .30
	g.audio.cue("save")
	g.footwork.feel(.4,.6 if saved else .2,.16)
	shot = {}

func _praise(stretched: float, speed: float, penalty: bool) -> void:
	g.say("PENALTY SAVED!" if penalty else "What a save!" if stretched > .85 and speed > 19 else "SAVE!",1.6)

func _cross() -> void:
	var row: Dictionary = g.stats[0]
	var crowd := 0
	for k in range(12,22): if not g.stats[k].reds and g.spot(k).distance_to(g.spot(0)) < 1.9: crowd += 1
	var punch: bool = jump.get("punch",false)
	var sure: float = .90+skill("handling")*.22+.10*g.perk(0,"air")-crowd*(.10 if punch else .17)-(0.0 if not jump.is_empty() else .12)
	g.audio.cue("save")
	g.footwork.feel(.3,.4,.12)
	if jump.is_empty(): g.save_gesture(0,"claim" if g.ball.position.y > 1.5 else "catch")
	if not punch and rng.randf() < sure:
		row.claims += 1
		row.worth += .10+.09*crowd
		g.say("Claimed" if crowd else "Yours",.9)
		g.sets.clear()
		g.receive(0)
		if g.keeper_holds(): g.cradled = 0
		g.moment.emit("claim",0)
		return
	var clean: bool = punch and rng.randf() < sure+.12
	var out: Vector3 = g.aim if g.aim.length() > .3 and g.aim.x > -.2 else Vector3(1,0,signf(g.ground().z)*.45)
	if clean:
		row.punches += 1
		row.worth += .07+.07*crowd
		g.flight = out.normalized()*rng.randf_range(13,17)+Vector3.UP*5.5
		g.say("Punched clear",.9)
		g.moment.emit("punch",0)
	else:
		row.fumbles += 1
		g.flight = Vector3(rng.randf_range(2,5),rng.randf_range(1,2.5),rng.randf_range(-4,4))
		g.say("It slips through!",1.1)
	g.last_touch = 0
	g.target = -1
	g.previous = -1
	g.flagged.clear()
	g.spin = 0.0
	g.dip = 0.0
	g.lofted = clean
	g.rolling_pass = false
	g.shot_age = -1.0
	g.landing = g.ground()+g.flight.slide(Vector3.UP)*1.1
	g.cooldown[0] = .35
	rest = .35
	g.sets.zones.clear()
	g.sets.marks.clear()

## Against somebody who has the ball at their feet. True when it is decided.
func challenge(carrier: int) -> bool:
	var at: Vector3 = g.spot(0)
	var away: float = g.ground().distance_to(at)
	if low.is_empty():
		# Whatever is played right into the hands is theirs, if they are awake.
		if busy(0) or grab > 0 or away > .74+.18*skill("reflexes") or at.x > -36 or absf(at.z) > 20.1: return false
		grab = .55
		if rng.randf() > .10+.26*skill("reflexes")+(.25 if g.ground().distance_to(g.spot(carrier)) > .85 else 0.0): return false
		g.stats[0].smothers += 1
		g.tackles._keeper_dives_in(0,carrier)
		return true
	if low.met or low.age < .04 or low.age > .62: return false
	if gap(g.ball.position,g.ball.position) <= 0:
		low.met = true
		# A long touch is easy to take. A good dribbler who has it close may still go past.
		var loose: float = g.ground().distance_to(g.spot(carrier))
		var sure: float = .34+.28*skill("diving")+smoothstep(.60,1.15,loose)*.30-(g.attributes[carrier].control-72)*.010-smoothstep(.22,.55,low.age)*.18+.12*g.perk(0,"brave")
		if rng.randf() > sure:
			var past: Vector3 = low.way.rotated(Vector3.UP,PI*.5)*(1.0 if rng.randf() < .5 else -1.0)
			g.velocity[carrier] = (g.forward(carrier)*4.0+past*3.4)
			g.touch_velocity = g.forward(carrier)*4.6+past*3.6
			g.touch_timer = .30
			g.gesture(carrier,"roll",1.0 if g.players[carrier].basis.x.dot(past) > 0 else -1.0)
			g.say("Past you",.8)
			return false
		g.stats[0].smothers += 1
		g.stats[0].worth += .30
		g.tackles._keeper_dives_in(0,carrier)
		g.say("Down at their feet",1.0)
		g.moment.emit("smother",0)
		return true
	# The man and not the ball.
	var hit: float = _between(g.spot(carrier)+Vector3.UP*.3,g.spot(carrier)+Vector3.UP*.5,at+Vector3.UP*.3,at+low.way*1.3+Vector3.UP*.3)
	if hit < .42 and low.age > .10:
		low.met = true
		if rng.randf() < .55-.35*g.perk(0,"brave"):
			g.foul(0)
			return true
	return false

# ---- penalties ----

## On the line until the ball is struck, with a step to either side.
func on_the_line(dt: float) -> void:
	if busy(0):
		g.velocity[0] = glide(dt)
	else:
		var goal: Vector3 = g.spot(0)
		goal.x = LINE+.28
		goal.z = clampf(goal.z+g.aim.z*2.4*dt*6.0,-1.6,1.6) if absf(g.aim.z) > .2 else goal.z
		var gap_: Vector3 = goal-g.spot(0)
		g.velocity[0] = (gap_*8.0).limit_length(2.6)
	g.players[0].position += g.velocity[0]*dt
	g.sets._face(0,g.ground(),minf(1,8*dt))
	var p = g.players[0]
	if p.has_method("locomotion"): p.locomotion(false,false)
	if "watch" in p: p.watch = 1.0
	g.senses(0)
	p.animate(g.velocity[0].length(),dt,false)

## The taker has made up their mind. Somebody who reads people well often sees it.
func reads(z: float) -> void:
	if told: return
	told = true
	var right := absf(z) > .7
	var honest: bool = rng.randf() < lerpf(.08,.42,skill("positioning"))+.25*g.perk(0,"mind")
	tell = signf(z) if honest and right else [-1.0,1.0][rng.randi()%2]
	glance = "A glance to the %s"%("right" if tell > 0 else "left") if help > 0 else ""	# ui/dead_ball.gd shows it under the name
