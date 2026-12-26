extends RefCounted
## What feet do with a ball between two decisions: the backswing before a kick, the power
## of a shot, playing it first time, tricks, touches on the run, and shoulders that meet.

var g	# the match

func _init(game) -> void: g = game

func clear() -> void:
	swing = {}
	charging = -1.0
	weighing = {}
	eager = {}

# ---- kicks take a moment ----

# Seconds between the decision and the ball leaving the foot.
const BACKSWING := {"inside":.12,"outside":.12,"heel":.15,"instep":.19,"cross":.20,"finesse":.21,"strike":.25}
var swing := {}	# who is about to kick, in how many seconds, and what happens then
var released := -1	# whose swing meets the ball right now

func busy(i: int) -> bool: return not swing.is_empty() and swing.by == i

func _play(i: int, motion: String, way: Vector3, hurry: float, what: Callable) -> void:
	if g.possession != i or not swing.is_empty(): return
	way = way.slide(Vector3.UP)
	if g.throw_in or g.cradled == i or way.length_squared() < .01:
		what.call()
		return
	var lead := maxf(.06,BACKSWING[motion]-hurry)
	swing = {"by":i,"left":lead,"lead":lead,"what":what,"motion":motion,"way":way.normalized(),"shot":motion in ["strike","finesse"]}
	var p = g.players[i]
	if not p.has_method("prepare"): return
	var angle: float = g.facing[i].signed_angle_to(way,Vector3.UP)
	var strong: int = p.kicking_leg
	var leg := strong
	if motion == "inside" and absf(angle) > .35:
		# The inside of the left foot plays to the right and the other way round. The
		# weaker one is only trusted when it is much easier.
		var better := 1 if angle > 0 else 0
		if better == strong or absf(angle) > .9: leg = better
		else: motion = "outside"
	p.prepare(motion,lead,clampf(angle,-1.9,1.9),leg)

func pass_on(i: int, j: int, lob: bool, lead := false, driven := false, crossing := false, hurry := 0.0) -> void:
	if j < 0 or j == i: return
	var way: Vector3 = g.spot(j)-g.spot(i)
	var motion := "cross" if crossing else "instep" if lob or driven else "outside" if lead else "inside"
	# Nobody turns round for a short ball to somebody behind them.
	if not lob and not driven and not lead and way.length() < 17 and g.facing[i].angle_to(way) > 2.2: motion = "heel"
	var game = g	# the function must not hold on to this object
	_play(i,motion,way,hurry,func(): game.pass_to(i,j,lob,lead,driven,crossing))

func shot(i: int, kind: String, push := 0.0, hurry := 0.0) -> void:
	var motion := "finesse" if kind == "finesse" else "strike" if kind != "chip" and g.velocity[i].length() > 2.6 else "instep"
	var game = g
	_play(i,motion,g.forward(i)*52.5-g.ground(),hurry,func(): game.shoot(i,kind,push))
	if swing.is_empty(): return
	swing.shot = true
	if i != g.controlled and _tempted(i): swing.off = maxf(0.0,swing.left-.13)

## Counts down to the kick. True while somebody is in the middle of one.
func swung(dt: float) -> bool:
	if swing.is_empty(): return false
	if swing.by != g.possession:
		swing = {}
		return false
	swing.left -= dt
	if swing.by == g.controlled: _second_thoughts()
	if swing.has("off") and swing.left <= swing.off:
		_fake(swing.by)
		return true
	if swing.left > 0: return true
	var now := swing
	swing = {}
	released = now.by
	timed = now.get("timed","")
	now.what.call()
	timed = ""
	released = -1
	if g.grass != null and (now.shot or now.motion == "instep"): g.grass.spray(g.ground(),now.way,.35 if now.shot else .2)
	if now.by == g.controlled and now.shot: feel(.25,.45,.10)
	return true

# ---- second thoughts ----
## How well the shot was timed: a second press of the button as the foot meets the ball.
var timed := ""
var faked := 99.0	# seconds since the last one

func _second_thoughts() -> void:
	if swing.has("off"): return
	# The leg is up, and Pass calls it off. For crosses and long balls as well.
	if (swing.shot or swing.motion in ["cross","instep"]) and Input.is_action_just_pressed("pass_ball"):
		swing.off = maxf(0.0,swing.left-.05)
	elif swing.shot and not swing.has("timed") and swing.left < swing.lead-.03 and Input.is_action_just_pressed("shoot"):
		swing.timed = "perfect" if swing.left <= .045 else "good" if swing.left <= .085 else "early"

## The computer fakes a shot when somebody stands right in the way, and not every time.
func _tempted(i: int) -> bool:
	if faked < 7.0 or g.attributes[i].control < 74 or g.throw_in or g.sets.kind != "": return false
	var way: Vector3 = g.forward(i)*52.5-g.spot(i)
	var k: int = g.nearest(1-i/11,g.spot(i)+way.normalized()*1.4)
	if k < 0 or k%11 == 0: return false
	var gap: Vector3 = g.spot(k)-g.spot(i)
	return gap.length() < 2.9 and gap.length() > .9 and gap.angle_to(way) < .8 and g.flair.randf() < .16+(g.attributes[i].control-74)*.012

func _fake(i: int) -> void:
	swing = {}
	charging = -1.0
	eager = {}
	var goal: Vector3 = g.forward(i)*52.5-g.spot(i)
	var rival: int = g.nearest(1-i/11,g.spot(i))
	var way: Vector3 = g.aim if i == g.controlled and g.aim.length() > .3 else Vector3.ZERO
	if way == Vector3.ZERO:
		# Past the side where nobody stands.
		way = goal.normalized().rotated(Vector3.UP,PI*.42)
		if rival >= 0 and way.dot(g.spot(rival)-g.spot(i)) > 0: way = goal.normalized().rotated(Vector3.UP,-PI*.42)
	way = way.slide(Vector3.UP).normalized()
	var angle: float = g.facing[i].signed_angle_to(way,Vector3.UP)
	var side := -1.0 if angle > 0 else 1.0
	_begin(i,"drag" if absf(angle) > 2.1 else "roll",side,.56,.8)
	g.velocity[i] = (g.velocity[i]*.30+way*2.6).limit_length(5.0)
	g.touch_velocity = way*4.3
	g.touch_timer = .30
	g.touch_span = .30
	g.hold = maxf(.09,minf(g.hold,.12))
	g.moment.emit("fake",i)
	_fall_for_it(i,goal)
	faked = 0.0

## Whoever wanted to block it has a leg in the air now, and needs a moment.
func _fall_for_it(i: int, goal: Vector3) -> void:
	var stale := .5 if faked < 4.0 else 1.0
	for k in range((1-i/11)*11+1,(1-i/11)*11+11):
		if g.stats[k].reds or g.tackles.down(k) or g.cooldown[k] > .2 or k == g.controlled: continue
		var gap: Vector3 = g.spot(k)-g.spot(i)
		if gap.length() > 4.8 or gap.length() > 1.6 and gap.angle_to(goal) > 1.15: continue
		if g.flair.randf() > (.50+(g.attributes[i].control-g.attributes[k].defending)*.012+.15*g.perk(i,"trick"))*stale: continue
		g.cooldown[k] = g.flair.randf_range(.50,.78)
		g.velocity[k] *= .30
		g.gesture(k,"reach" if gap.length() < 2.6 else "lunge")
	var keeper: int = (1-i/11)*11
	if goal.length() < 18.0 and not g.gloves.mine(keeper) and g.cooldown[keeper] <= 0 and g.flair.randf() < (.26+(g.attributes[i].finishing-g.attributes[keeper].defending)*.010)*stale:
		# Down too early.
		g.cooldown[keeper] = .55
		g.gesture(keeper,"block",1.0 if g.flair.randf() < .5 else -1.0)

# ---- the shot button ----
# A tap shoots with a well judged pace. Holding it puts more and more power in.
const FULL := .72	# seconds until the shot goes off by itself
var charging := -1.0

func power() -> float: return clampf((charging-.14)/(FULL-.20),0,1) if charging >= 0 else reach()

func _kind() -> String:
	if Input.is_action_pressed("switch"): return "chip"
	if Input.is_action_pressed("shield") and Input.is_action_pressed("sprint"): return "low"
	if Input.is_action_pressed("shield"): return "finesse"
	if Input.is_action_pressed("sprint"): return "power"
	return "standard"

func charge(i: int, dt: float) -> bool:
	if charging < 0: return false
	charging += dt
	if Input.is_action_just_pressed("pass_ball"):
		# Only the backswing, then the ball goes somewhere else.
		charging = -1.0
		shot(i,"standard")
		if not swing.is_empty(): swing.off = maxf(0.0,swing.left-.12)
		return true
	if Input.is_action_pressed("shoot") and charging < FULL: return true
	var push := power()
	var hurry := minf(.08,charging)
	charging = -1.0
	shot(i,_kind(),push,hurry)
	return true

# ---- the pass buttons ----
# A tap finds somebody near. Held, it looks for somebody further away, and a cross goes to
# the far post. With the switch button held a pass is the first half of a one-two.
const REACH := .46
var weighing := {}	# {key, age, lead, low} while it is held

func begin_pass(key: String) -> void:
	weighing = {"key":key,"age":0.0,"lead":Input.is_action_pressed("switch"),"low":Input.is_action_pressed("sprint")}
	beckon = -1.0

func reach() -> float: return clampf((weighing.age-.14)/(REACH-.14),0,1) if not weighing.is_empty() else 0.0

## Who would get the ball if the button were let go now.
func finds(i: int) -> int:
	if weighing.is_empty(): return -1
	var high: bool = weighing.key == "lob"
	if high and not weighing.lead:
		var runner: int = g.cross_target(i,reach())
		if runner >= 0: return runner
	return g.receiver(i,high and weighing.lead,reach() if not (high and weighing.lead) else -1.0,high)

func weigh(i: int, dt: float) -> bool:
	if weighing.is_empty(): return false
	weighing.age += dt
	if Input.is_action_pressed(weighing.key) and weighing.age < REACH: return true
	var it := weighing
	var far := reach()
	var to := finds(i)
	var hurry := minf(.09,it.age)
	weighing = {}
	if it.key == "pass_ball":
		pass_on(i,to,false,false,Input.is_action_pressed("sprint") or far > .6,false,hurry)
		if it.lead: g.craft.goes(i)
	elif it.lead: pass_on(i,to,true,true,false,false,hurry)
	elif g.cross_target(i,far) >= 0:
		# Low and hard along the ground, or in the air.
		if it.low: pass_on(i,to,false,false,true,false,hurry)
		else: pass_on(i,to,true,false,false,true,hurry)
	else: pass_on(i,to,true,false,false,false,hurry)
	return true

# ---- sending somebody ----
# A tap on the switch button with the ball at your feet and nothing else pressed.
var beckon := -1.0

func beckons(i: int, dt: float) -> void:
	if Input.is_action_just_pressed("switch"): beckon = 0.0
	if beckon < 0: return
	beckon += dt
	for key in ["pass_ball","lob","shoot","tackle"]: if Input.is_action_pressed(key): beckon = -1.0
	if beckon > .32: beckon = -1.0
	if beckon >= 0 and not Input.is_action_pressed("switch"):
		beckon = -1.0
		g.craft.send(i)

## No longer on the ball: whatever was being held is forgotten.
func let_go() -> void:
	charging = -1.0
	weighing = {}
	beckon = -1.0

# ---- first time ----
# A button pressed while the pass is still rolling is played as soon as it arrives.
const PATIENCE := 1.0
var eager := {}

func look_ahead(dt: float) -> void:
	faked += dt
	if not eager.is_empty():
		eager.age += dt
		if eager.age > PATIENCE or g.possession >= 0 and g.possession != g.controlled: eager = {}
	if g.possession >= 0 or g.target < 0 or g.target > 10 or g.controlled < 0: return
	if g.mode == "player" and g.target != g.controlled: return	# then it is a call for the ball
	for key in ["pass_ball","tackle","lob","shoot"]:
		if Input.is_action_just_pressed(key): eager = {"key":key,"age":0.0}

## Pressed now, or just before the ball came.
func asked(key: String) -> bool: return Input.is_action_just_pressed(key) or first_time(key)

func first_time(key: String) -> bool: return eager.get("key","") == key

# ---- tricks ----
var rest := 0.0
var knocked := 0.0

## The stick decides: ahead a step over or a turn on the ball, to the side a roll, back a
## drag of the sole, and at full speed the ball is knocked past everybody.
func trick(i: int, way: Vector3) -> void:
	if g.throw_in or i%11 == 0 or not swing.is_empty(): return
	var p = g.players[i]
	var pace: float = g.velocity[i].length()
	var rival: int = g.nearest(1-i/11,g.spot(i)+g.facing[i]*1.2)
	var gap: Vector3 = g.spot(rival)-g.spot(i) if rival >= 0 else Vector3(99,0,0)
	var before: float = gap.dot(g.facing[i])
	var ahead: bool = before > 0 and (gap.length() < 3.4 or before < 7.5 and (gap-g.facing[i]*before).length() < 2.2)
	var angle: float = g.facing[i].signed_angle_to(way,Vector3.UP) if way.length() > .3 else 0.0
	var side := -1.0 if angle > 0 else 1.0
	if absf(angle) > 2.1:
		_begin(i,"drag",side,.62,1.5)
		g.velocity[i] *= .35
		g.touch_velocity = way.normalized()*3.4
		g.touch_timer = .36
	elif absf(angle) > .55:
		_begin(i,"roll",side,.52,1.2)
		var across: Vector3 = way.normalized()
		g.velocity[i] = (g.velocity[i]*.55+across*3.0).limit_length(maxf(pace,3.4))
		g.touch_velocity = g.velocity[i]+across*.9
		g.touch_timer = .26
	elif ahead and gap.length() < 2.1 and pace > 1.2:
		g.spin_move(i)
		return
	elif not ahead and pace > 5.4:
		# Grass ahead: a long touch, and after it.
		_begin(i,"",1.0,.2,2.2)
		g.touch_velocity = g.facing[i]*(pace+4.4)
		g.touch_timer = .82
		knocked = .82
		guide(i,g.ball.position,.02,g.facing[i])
		return
	else:
		side = 1.0 if (gap.dot(p.basis.x) < 0) == (g.flair.randf() < .8) else -1.0
		_begin(i,"stepover",side,.60,1.0)
	_sell(i,side)

func _begin(i: int, action: String, side: float, protected: float, wait: float) -> void:
	g.skill_by = i
	g.skill_time = protected
	g.skill_rest = wait
	g.moment.emit("skill",i)
	if action != "": g.gesture(i,action,side)

# Defenders close by may fall for it: they lean the wrong way and need a moment.
func _sell(i: int, side: float) -> void:
	for k in range((1-i/11)*11+1,(1-i/11)*11+11):
		if g.stats[k].reds or g.cooldown[k] > 0: continue
		var gap: Vector3 = g.spot(k)-g.spot(i)
		if gap.length() > 3.4: continue
		var chance: float = .34+(g.attributes[i].control-g.attributes[k].defending)*.011+.15*g.perk(i,"trick")
		if g.flair.randf() > chance: continue
		g.cooldown[k] = g.flair.randf_range(.30,.52)
		g.velocity[k] = g.velocity[k]*.45-g.players[i].basis.x*side*1.3
		if g.players[k].has_method("shove"): g.players[k].shove(-g.players[i].basis.x*side*1.6)

# ---- in the hands ----
static var shake := true

## Lets the controllers tremble: the light and the heavy motor from 0 to 1.
func feel(light: float, heavy: float, seconds: float) -> void:
	if not shake: return
	for pad in Input.get_connected_joypads(): Input.start_joy_vibration(pad,light,heavy,seconds)

# ---- the first touch ----

## Takes a ball that comes in along with them: where the stick points, a long one with Sprint.
## The computer takes it away from whoever is close. False when it is simply stopped.
func takes_along(i: int, incoming: Vector3) -> bool:
	if i%11 == 0 or g.throw_in or g.ball.position.y > 1.3: return false
	var mine: bool = i == g.controlled
	var rival: int = g.nearest(1-i/11,g.spot(i))
	var gap: Vector3 = g.spot(rival)-g.spot(i) if rival >= 0 else Vector3(99,0,0)
	var way := Vector3.ZERO
	var far := false
	if mine:
		if g.aim.length() < .35: return false
		way = g.aim.normalized()
		far = Input.is_action_pressed("sprint") and not Input.is_action_pressed("shield")
	else:
		if gap.length() > 3.2: return false
		way = (-gap.normalized()*.9+g.forward(i)*(.55 if g.spot(i).dot(g.forward(i)) < 40 else .1)).normalized()
		var to: Vector3 = g.spot(i)+way*4.0
		if absf(to.z) > 32.5 or absf(to.x) > 50.5: return false
	var sloppy: float = maxf(0.0,96.0-g.attributes[i].control)*.0055*(1.0+incoming.length()*.012)
	way = way.rotated(Vector3.UP,g.flair.randf_range(-sloppy,sloppy))
	var along: float = maxf(0.0,g.velocity[i].dot(way))
	var pace := clampf(along+3.4,5.4,9.6) if far else clampf(along*.85+1.9,2.6,6.0)
	g.touch_timer = .46 if far else .24
	g.touch_span = g.touch_timer
	g.touch_velocity = way*pace
	g.velocity[i] = g.velocity[i].lerp(way*maxf(along,2.4),.38)
	if far: knocked = .40
	# On the wrong foot: the marker thought it would go the other way.
	if gap.length() < 2.5 and way.dot(gap.normalized()) < .25 and incoming.normalized().angle_to(way) > .8:
		if g.cooldown[rival] <= 0 and rival%11 and g.flair.randf() < .26+(g.attributes[i].control-g.attributes[rival].defending)*.012:
			g.cooldown[rival] = g.flair.randf_range(.24,.42)
			g.velocity[rival] *= .55
	return true

# ---- touches and shoulders ----

## Leads the nearer foot to the ball.
func guide(i: int, at: Vector3, seconds: float, way: Vector3) -> void:
	var p = g.players[i]
	if not "touch_at" in p: return
	if not p.touch_at.is_finite(): p.touch_foot = -1
	p.touch_at = at
	p.touch_in = seconds
	p.touch_way = way

var bumped := PackedFloat32Array()

## Two bodies met. Both feel it, the one who was slower a little more.
func bump(i: int, j: int, dt: float) -> void:
	if i/11 == j/11: return
	if bumped.is_empty(): bumped.resize(22)
	if bumped[i] > 0 or bumped[j] > 0: return
	var rush: Vector3 = g.velocity[i]-g.velocity[j]
	if rush.length() < 1.8: return
	bumped[i] = .45
	bumped[j] = .45
	for pair in [[i,-1.0],[j,1.0]]:
		if g.players[pair[0]].has_method("shove"): g.players[pair[0]].shove(rush*.42*pair[1])
	if rush.length() > 4.5 and not (g.air.fights(i) and g.air.fights(j)):
		var hit := i if g.velocity[i].length() < g.velocity[j].length() else j
		if g.players[hit].event == "" and g.velocity[hit].length() > 2.0: g.gesture(hit,"stumble",1.0 if g.flair.randf() < .5 else -1.0)

## Runners side by side lean into each other.
func duels(dt: float) -> void:
	for k in bumped.size(): bumped[k] -= dt
	for i in 22: if "duel" in g.players[i]: g.players[i].duel = 0.0
	var i: int = g.possession if g.possession >= 0 else g.target
	if i < 0 or g.throw_in or g.keeper_holds(): return
	var k: int = g.nearest(1-i/11,g.spot(i))
	if k < 0 or not "duel" in g.players[i]: return
	var gap: Vector3 = g.spot(k)-g.spot(i)
	var close := smoothstep(1.35,.92,gap.length())
	if close <= 0 or g.velocity[i].length() < 2.0 or g.velocity[i].dot(g.velocity[k]) < 2.0: return
	for pair in [[i,gap],[k,-gap]]:
		var across: float = g.players[pair[0]].basis.x.dot(pair[1])/maxf(.1,gap.length())
		if absf(across) > .45: g.players[pair[0]].duel = signf(across)*close
