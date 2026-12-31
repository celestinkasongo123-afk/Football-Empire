extends RefCounted
## Skill moves in a match: which one, how it is played, and what it does to whoever stands
## in the way. The movements are in world/moves.gd, stars and favourites in career/flair.gd.
##
## Nothing here is magic. A move only works on somebody who is near enough to believe it,
## the same one again works less, and a ball in the middle of it can still be won.

const Moves := preload("res://world/moves.gd")
const Trickery := preload("res://world/trickery.gd")
const Flair := preload("res://career/flair.gd")
const BURST := .95	# seconds of extra pace after a move that worked

var g	# the match
var act := {}	# the move that is being played: by, id, side, t, yaw, entry, slack, rival ...
var stars := PackedInt32Array()
var weak := PackedInt32Array()
var liked := []	# four favourites of each player
var worn := {}	# team and move, how often lately
var hot := -1	# who has just gone past somebody
var heat := 0.0
var last := ["",""]	# the move each team played last
var school := false	# in the drill nobody is fooled by luck, only by the right distance
var dazed := {}	# who has been sent the wrong way, and for how long
var stick := [false,false,false,false,false,false,false,false]

func _init(game) -> void: g = game

## A new match has new people.
func enrol(i: int, profile: Dictionary) -> void:
	if stars.size() < 22:
		stars.resize(22)
		weak.resize(22)
		liked.resize(22)
	stars[i] = Flair.stars(profile)
	weak[i] = Flair.weak(profile)
	liked[i] = Flair.loadout(profile)

## The created player brings stars and favourites of the career, also to youth and national teams.
func know(i: int, flair: Dictionary) -> void:
	stars[i] = clampi(int(flair.stars),1,5)
	weak[i] = clampi(int(flair.weak),1,5)
	liked[i] = Flair.loadout({"flair":flair})

func clear() -> void:
	act = {}
	dazed = {}

func on(i: int) -> bool: return not act.is_empty() and act.by == i
## The ball is above the heads or on its way there. Nobody wins it with a foot.
func aloft() -> bool: return not act.is_empty() and Moves.about(act.id,"kind") == "over" and act.t > Moves.turning_point(act.id)-.05 and g.ball.position.y > .55
## What the weaker foot costs, from one star to five.
func clumsy(i: int) -> float: return [.40,.33,.25,.14,.02][clampi(weak[i],1,5)-1] if i < weak.size() else .25
func knows(i: int, id: String) -> bool: return i < stars.size() and stars[i] >= Moves.about(id,"stars")

# ---- what is asked for ----

## One of the four favourites: the number keys or the right stick. -1 when nothing was pressed.
func asked() -> int:
	for k in 4: if Input.is_action_just_pressed("move%d"%(k+1)): return k
	for pad in Input.get_connected_joypads().slice(0,2):
		var at := Vector2(Input.get_joy_axis(pad,JOY_AXIS_RIGHT_X),Input.get_joy_axis(pad,JOY_AXIS_RIGHT_Y))
		var n: int = 0 if pad == 0 else 4
		var was: bool = stick[n]
		if at.length() < .38: stick[n] = false
		elif at.length() > .72 and not was:
			stick[n] = true
			return (1 if at.x > 0 else 3) if absf(at.x) > absf(at.y) else 0 if at.y < 0 else 2
	return -1

func favourite(i: int, slot: int) -> bool:
	var list: Array = liked[i]
	return slot < list.size() and list[slot] != "" and start(i,list[slot],g.aim)

## Buttons during a move. Somebody who asks for a pass or a shot does not have to wait for
## the end of it, only until the ball is free. True when the move is over.
func yields(i: int) -> bool:
	for key in ["shoot","pass_ball","lob","tackle"]: if Input.is_action_just_pressed(key): act.next = key
	var slot := asked()
	if slot >= 0 and act.t > Moves.span(act.id)*.4: act.then = slot
	elif Input.is_action_just_pressed("skill") and act.t > Moves.span(act.id)*.4: act.then = 9
	if not act.has("next") or act.t < Moves.turning_point(act.id)+.09 or g.ball.position.y > .6: return false
	var key: String = act.next
	finish(true)
	g.footwork.eager = {"key":key,"age":0.0}
	return true

# ---- which one ----

func _rival(i: int) -> int: return g.nearest(1-i/11,g.spot(i)+g.facing[i]*1.2)

## The move that fits: where the stick points, who is in the way, and what this player can do.
func choose(i: int, way: Vector3) -> String:
	if school: return liked[i][0]
	var pace: float = g.velocity[i].length()
	var rival := _rival(i)
	var gap: Vector3 = g.spot(rival)-g.spot(i) if rival >= 0 else Vector3(99,0,0)
	var before: float = gap.dot(g.facing[i])
	var ahead: bool = before > .2 and gap.length() < 3.9 and gap.angle_to(g.facing[i]) < 1.1
	var angle: float = absf(g.facing[i].signed_angle_to(way,Vector3.UP)) if way.length() > .3 else 0.0
	var kinds := {}
	if angle > 2.1: kinds = {"drag":3.0,"cruyff":2.0}
	elif angle > 1.0: kinds = {"chop":3.0,"cruyff":1.6,"mcgeady":1.8,"roll":1.2,"croqueta":1.0,"elastico":.8}
	elif angle > .35: kinds = {"roll":1.2,"stepover":1.6,"croqueta":2.2,"elastico":2.2,"reverse":1.8,"double":1.2,"feint":1.0}
	elif ahead: kinds = {"stepover":1.4,"double":1.6,"feint":1.2,"roulette":1.8,"stopgo":1.0,"heels":1.3,"elastico":1.7,"reverse":1.5,"croqueta":1.4,"nutmeg":1.2 if gap.length() < 2.8 and _faces(rival,i) else 0.0,"rainbow":.35,"sombrero":.35 if pace < 3.4 else 0.0}
	else: kinds = {"stepover":2.0,"feint":1.0,"double":1.0,"stopgo":.6}
	var list := []
	var sum := 0.0
	for id in kinds:
		var range_of: Array = Moves.about(id,"speed")
		if not knows(i,id) or kinds[id] <= 0 or pace < range_of[0]-.3 or pace > range_of[1]+2.2: continue
		var value: float = kinds[id]*(1+.35*Moves.about(id,"stars"))
		if id in liked[i]: value *= 2.2
		if last[i/11] == id: value *= .25
		list.append([id,value])
		sum += value
	if list.is_empty(): return "drag" if angle > 2.1 and knows(i,"drag") else "roll" if angle > .35 else "feint"
	var pick: float = g.flair.randf()*sum
	for row in list:
		pick -= row[1]
		if pick <= 0: return row[0]
	return list[-1][0]

func _faces(k: int, i: int) -> bool: return k >= 0 and k%11 != 0 and g.facing[k].dot((g.spot(i)-g.spot(k)).normalized()) > .35

# ---- playing it ----

func start(i: int, id: String, way: Vector3) -> bool:
	if g.possession != i or i%11 == 0 or g.throw_in or g.cradled == i or not act.is_empty() or g.skill_rest > 0 or not g.footwork.swing.is_empty() or g.ball.position.y > .55 or g.ground().distance_to(g.spot(i)) > 1.7: return false
	var pace: float = g.velocity[i].length()
	var limits: Array = Moves.about(id,"speed")
	# Some moves need speed. Standing there, the simple brother of it is played.
	if pace < limits[0]-.6: id = {"chop":"cruyff" if knows(i,"cruyff") else "drag","stopgo":"feint","heels":"feint","rainbow":"sombrero" if knows(i,"sombrero") else "drag"}.get(id,id)
	if not knows(i,id): return false
	limits = Moves.about(id,"speed")
	var kind: String = Moves.about(id,"kind")
	var rival := _rival(i)
	var gap: Vector3 = g.spot(rival)-g.spot(i) if rival >= 0 else Vector3(99,0,0)
	var yaw: float = g.players[i].rotation.y
	var angle: float = g.facing[i].signed_angle_to(way,Vector3.UP) if way.length() > .3 else 0.0
	var side := 1.0
	if absf(angle) > .30: side = -1.0 if angle > 0 else 1.0
	elif gap.length() < 6.0 and absf(gap.dot(g.players[i].basis.x)) > .25: side = -signf(gap.dot(g.players[i].basis.x))
	else: side = -1.0 if g.flair.randf() < .5 else 1.0
	# Nobody dribbles over the line on purpose.
	var out: Vector3 = g.spot(i)+g.players[i].basis.x*side*3.0
	if absf(out.z) > 33.4 or absf(out.x) > 52.0: side = -side
	if kind in ["through","over","front"] and gap.length() < 4.5 and gap.angle_to(g.facing[i]) < .75:
		# Straight at them.
		yaw = lerp_angle(yaw,atan2(-gap.x,-gap.z),.8 if kind == "through" else .5)
	var frame := Basis(Vector3.UP,yaw)
	var slack: Vector3 = frame.inverse()*(g.ball.position-g.spot(i))-Moves.ball(id,side,0)
	act = {"by":i,"id":id,"side":side,"t":0.0,"yaw":yaw,"entry":clampf(pace,limits[0],limits[1]),"slack":slack,"rival":rival,"sold":false,"beat":0,"fails":false}
	act.fails = g.flair.randf() < _slip(i,id,gap.length())
	g.skill_by = i
	g.skill_time = Moves.rolls(id)*.9
	g.skill_rest = 9.0
	g.hold = maxf(g.hold,.3)
	g.stats[i].moves += 1
	last[i/11] = id
	if g.players[i].has_method("animate") and "trick" in g.players[i]:
		g.players[i].touch_at = Vector3.INF
		Trickery.begin(g.players[i],id,side,yaw)
	g.energy[i] = maxf(0,g.energy[i]-.012)
	g.moment.emit("skill",i)
	return true

# Even the best lose the ball in the middle of a move now and then.
func _slip(i: int, id: String, near: float) -> float:
	if school: return .02
	var hard: int = Moves.about(id,"stars")
	var value: float = .015+.012*hard+(76-g.attributes[i].control)*.003+.03*maxi(0,hard-stars[i]+1)+(1-g.energy[i])*.04
	if near < 1.0: value += .05
	if g.raining: value += .02
	return clampf(value*(1-.5*g.perk(i,"trick")),.01,.22)

## Moves the player for one step. The feet follow by themselves.
func steer(i: int, dt: float) -> void:
	act.t += dt
	var frame := Basis(Vector3.UP,act.yaw)
	var want: Vector3 = frame*Moves.pace(act.id,act.side,act.t,act.entry)
	# From the run into the move without a jolt.
	g.velocity[i] = g.velocity[i].move_toward(want,(34.0 if act.t < .2 else 46.0)*dt)
	var metres: float = g.velocity[i].length()*dt
	g.stats[i].distance += metres
	var p = g.players[i]
	p.position += g.velocity[i]*dt
	p.position = g.spot(i).clamp(Vector3(-54,0,-35.5),Vector3(54,0,35.5))
	p.rotation.y = act.yaw+Moves.yaw(act.id,act.side,act.t)
	g.facing[i] = -p.basis.z
	g.energy[i] = clampf(g.energy[i]-dt*.03,0,1)
	if p.has_method("locomotion"): p.locomotion(true,false)
	g.senses(i)
	if "wish" in p:
		p.wish = want
		p.wish_yaw = p.rotation.y
	p.animate(g.velocity[i].length(),dt,false)
	if not act.sold and act.t >= Moves.turning_point(act.id):
		act.sold = true
		_sell(i)

## Where the ball is during a move. It always belongs to the feet or falls freely.
func carry(dt: float) -> void:
	var i: int = act.by
	var frame := Basis(Vector3.UP,act.yaw)
	var place: Vector3 = Moves.ball(act.id,act.side,act.t)+act.slack*(1-smoothstep(0,.16,act.t))
	var to: Vector3 = g.spot(i)+frame*place
	to.y = maxf(to.y,g.RADIUS)
	var before: Vector3 = g.ball.position
	g.ball.position = to
	g.touch_velocity = ((to-before)/maxf(dt,.001)).slide(Vector3.UP).limit_length(11)
	g.falling = 0.0
	if act.has("blocked") and act.t >= act.blocked: _lose(i,act.get("legs",-1))
	elif act.t >= Moves.rolls(act.id): finish(false)

## Out of the move and away.
func finish(early: bool) -> void:
	if act.is_empty(): return
	var i: int = act.by
	var then: int = act.get("then",-1)
	var beat: int = act.beat
	act = {}
	g.touch_timer = .13
	g.touch_span = .13
	g.touch_velocity = g.velocity[i]*1.02
	if g.ball.position.y > g.RADIUS+.02: g.falling = minf(g.falling,-.5)
	g.skill_time = .28 if beat else .10
	g.skill_rest = .30 if i == g.controlled else g.flair.randf_range(1.6,3.6)-.25*stars[i]
	if early: g.skill_rest = maxf(g.skill_rest,.4)
	if beat:
		hot = i
		heat = BURST
	if i == g.controlled and then >= 0 and not early:
		# One after the other, for those who press again in time.
		g.skill_rest = 0.0
		if then == 9: start(i,choose(i,g.aim),g.aim)
		else: favourite(i,then)

## Whoever has just beaten somebody is a little faster for a moment, and whoever was beaten
## has to turn round first.
func boost(i: int) -> float: return (1.075 if i == g.controlled else 1.02) if i == hot and heat > 0 else lerpf(1.0,.22,clampf(dazed[i]*2.5,0,1)) if dazed.has(i) else 1.0

func _daze(k: int, seconds: float) -> void:
	# Computer players make room for a pass or a cross with it, they do not walk through a defence.
	if act.get("by",-1) != g.controlled: seconds *= .55
	g.tackles.going.erase(k)	# the foot that was on its way comes too late
	g.cooldown[k] = seconds
	dazed[k] = seconds

func tick(dt: float) -> void:
	heat -= dt
	for k in dazed.keys():
		dazed[k] -= dt
		if dazed[k] <= 0: dazed.erase(k)
	for key in worn: worn[key] = maxf(0,worn[key]-dt*.016)
	if not act.is_empty() and (g.possession != act.by or g.delay > 0 or g.breaks.waiting() or g.tackles.down(act.by)): drop()

## The ball is gone or play has stopped.
func drop() -> void:
	if act.is_empty(): return
	var p = g.players[act.by]
	act = {}
	g.skill_time = 0.0
	g.skill_rest = 1.0
	if "event" in p and p.event == "trick": p.event = ""

# ---- what it does to the others ----

func _sell(i: int) -> void:
	var id: String = act.id
	var kind: String = Moves.about(id,"kind")
	var key := "%d%s"%[i/11,id]
	var stale: float = 1.0/(1.0+.55*worn.get(key,0.0))
	worn[key] = worn.get(key,0.0)+1.0
	if kind == "through":
		_between_the_legs(i,stale)
		return
	if act.fails:
		act.blocked = act.t+.05
		return
	var near: Array = Moves.about(id,"near")
	var out: Vector3 = Basis(Vector3.UP,act.yaw)*Vector3(act.side,0,0)
	for k in range((1-i/11)*11+1,(1-i/11)*11+11):
		if g.stats[k].reds or g.cooldown[k] > .25 or g.tackles.down(k) or k == g.controlled: continue
		var gap: Vector3 = g.spot(k)-g.spot(i)
		var far := gap.length()
		if far > near[1]+1.4: continue
		# Only somebody who looks at it can believe it. A turn also leaves those behind.
		if kind != "turn" and gap.angle_to(g.facing[i]) > 1.35 and far > 1.2: continue
		var fit: float = 1.0 if far >= near[0] and far <= near[1] else .55 if far < near[0] else 1.0-(far-near[1])/1.4
		var chance: float = (.40+Moves.about(id,"sell")+(g.attributes[i].control-g.attributes[k].defending)*.011+(stars[i]-3)*.05+.15*g.perk(i,"trick"))*fit*stale
		if school: chance = 1.0 if fit >= 1.0 else fit*.7
		if g.flair.randf() > clampf(chance,.03,1.0 if school else .90): continue
		act.beat += 1
		g.stats[i].fooled += 1
		var deep: float = g.flair.randf()
		var wrong: Vector3 = -out if kind != "front" else out
		if deep < (.10+Moves.about(id,"sell")*.9)*(1.0 if i == g.controlled else .5):
			# Completely the wrong way.
			_daze(k,g.flair.randf_range(1.0,1.35))
			g.velocity[k] = g.velocity[k]*.20+wrong*1.5
			g.gesture(k,"stumble" if g.flair.randf() < .6 else "stumble2",1.0 if g.players[k].basis.x.dot(wrong) > 0 else -1.0)
			g.stats[i].floored += 1
			g.moment.emit("ankles",i)
		else:
			_daze(k,g.flair.randf_range(.42,.78))
			g.velocity[k] = g.velocity[k]*.40+wrong*1.5
			if g.players[k].has_method("shove"): g.players[k].shove(wrong*2.0)
	if act.beat: g.moment.emit("flick" if kind == "over" else "beat",i)

func _between_the_legs(i: int, stale: float) -> void:
	var k: int = act.rival
	if k < 0 or not _faces(k,i): return
	var gap: Vector3 = g.spot(k)-g.spot(i)
	if gap.length() > 3.3 or gap.angle_to(g.facing[i]) > .5: return
	if k == g.controlled and Input.is_action_pressed("shield"): stale *= .5	# legs together
	var chance: float = clampf((.46+(g.attributes[i].control-g.attributes[k].defending)*.012+(stars[i]-2)*.05+.15*g.perk(i,"trick"))*stale,.06,.88)
	if act.fails or g.flair.randf() > (.95 if school else chance):
		# Into the shins.
		act.blocked = act.t+maxf(.03,(gap.length()-.75)/7.5)
		act.legs = k
		return
	act.beat += 1
	_daze(k,g.flair.randf_range(.85,1.2))
	g.velocity[k] *= .30
	if g.flair.randf() < .5: g.gesture(k,"stumble2",-act.side)
	g.stats[i].fooled += 1
	g.stats[i].megs += 1
	g.moment.emit("nutmeg",i)

# The ball gets away, off a shin or off the own foot.
func _lose(i: int, legs: int) -> void:
	var way: Vector3 = Basis(Vector3.UP,act.yaw)*Vector3(g.flair.randf_range(-.8,.8),0,-1)
	if legs >= 0: way = (way*-.35+g.players[legs].basis.x*g.flair.randf_range(-1,1)).normalized()
	drop()
	g.possession = -1
	g.loose_by = i
	g.last_touch = legs if legs >= 0 else i
	g.rolling_pass = true
	g.lofted = false
	g.flight = way.normalized()*g.flair.randf_range(2.2,4.2)
	g.cooldown[i] = .32
	g.ball.position.y = minf(g.ball.position.y,.4)
	g.falling = 0.0
	g.moment.emit("slip",i)
	if i == g.controlled: g.say("Lost it",.8)
