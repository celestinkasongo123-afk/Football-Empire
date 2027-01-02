extends RefCounted
## Challenges. Somebody goes in, the foot arrives a moment later, and only then it shows
## who gets the ball. A slide takes it away, but nobody plays on lying down. The man on
## the ball jumps, stumbles or falls, and after a foul the pitch stays alive for a moment
## before the free kick is set up.

var g	# the match

func _init(game) -> void: g = game

func clear() -> void:
	for i in floored: if "stay_down" in g.players[i]: g.players[i].stay_down = false
	if stopped(): for p in g.players: if "loose" in p: p.loose = false
	going = {}
	floored = {}
	slide = {}
	scene = {}
	pending = {}

# Seconds until the foot is there. A poke comes out of standing, a lunge out of a run, a
# hook from the side and the long one for a ball that is nearly gone.
const LEAD := {"poke":.12,"lunge":.16,"hook":.15,"reach":.19}
var going := {}	# who -> {kind, left, manual, way}
var instinct := 0.0	# seconds until the controlled player tries something unasked again
var floored := {}	# who lies on the grass -> seconds until they can play again

const SLIDE := .72	# seconds on the way
const RISE := -.52	# and until they stand again, on the same clock
var slide := {}	# {by, age, way, manual, met, fate}

func down(i: int) -> bool: return floored.has(i)

# ---- every step of the match ----

## Decides about all challenges. Returns early when the referee has stopped play.
func challenge(dt: float) -> void:
	for i in floored.keys():
		floored[i] -= dt
		if floored[i] <= 0: floored.erase(i)
	instinct -= dt
	if not pending.is_empty() and _wait_and_see(dt): return
	_mind_the_legs()
	if _on_the_ground(dt): return
	for i in going.keys(): if _arrives(i,dt): return
	var carrier: int = g.possession
	if carrier < 0 or g.throw_in or g.hold < .26 or g.keeper_holds() or g.tricks.aloft(): return
	var other: int = 1-carrier/11
	for i in range(other*11,other*11+11):
		if g.stats[i].reds or g.cooldown[i] > 0 or going.has(i) or down(i): continue
		var relative: Vector3 = g.spot(i)-g.spot(carrier)
		var trailing := relative.dot(g.facing[carrier]) < -.65
		if g.dribble_rival < 0 and not trailing and relative.length() < 1.8:
			g.dribble_rival = i
			# Good dribblers in the other teams know the trick as well.
			if carrier != g.controlled and g.tricks.stars[carrier] >= 3 and g.flair.randf() < .10+.05*g.tricks.stars[carrier]: g.footwork.trick(carrier,g.facing[carrier])
		if i == g.dribble_rival and trailing and relative.length() > 2.1:
			g.stats[carrier].dribbles += 1
			g.dribble_rival = -1
		if g.gloves.mine(i):
			if g.gloves.challenge(carrier): return
			continue
		if i%11 == 0:
			if g.ground().distance_to(g.spot(i)) < 1.5+(g.attributes[i].defending-g.attributes[carrier].control)*.004:
				_keeper_dives_in(i,carrier)
				return
			continue
		var manual: bool = i == g.controlled and Input.is_action_just_pressed("tackle")
		# Where both will be when the foot arrives.
		var gap: Vector3 = g.ground()+g.velocity[carrier]*.13-g.spot(i)-g.velocity[i]*.13
		if manual: _go_in(i,carrier,gap,true)
		elif i == g.controlled:
			# Your own player only takes what rolls into their feet. The rest is up to you.
			if instinct <= 0 and not trailing and g.ground().distance_to(g.spot(i)) < .88: _go_in(i,carrier,gap,false)
		elif gap.length() < _reach(i,carrier,trailing)+.05 and _moment(i,carrier,dt): _go_in(i,carrier,gap,false)
		elif _tempted(i,carrier,trailing,dt): start_slide(i,false)

# Defenders stay on their feet and wait for a long touch. Good ones wait more patiently.
func _moment(i: int, carrier: int, dt: float) -> bool:
	return g.ground().distance_to(g.spot(carrier)) > .92 or g.flair.randf() < dt*(7.5-(g.attributes[i].defending-60)*.09)

func _reach(i: int, carrier: int, trailing: bool) -> float:
	var reach: float = .95+(g.attributes[i].defending-g.attributes[carrier].control)*.004
	if i != g.controlled and g.since_loss[i/11] < g.plans[i/11].counter: reach += .22
	if carrier == g.controlled and Input.is_action_pressed("shield") and trailing: reach *= .5
	# A run with somebody on the shoulder does not go on for ever.
	if carrier != g.controlled: reach += .30*smoothstep(1.4,3.2,g.hold)
	return reach

# Whoever runs towards somebody on the grass jumps over them, and two who lie there do not
# lie in each other.
func _mind_the_legs() -> void:
	# Somebody who is about to stand is walked around, not jumped over.
	if floored.is_empty(): return
	var flying: int = slide.by if not slide.is_empty() and slide.age < .28 else -1
	var lying := []
	for k in floored: if floored[k] > .55 and k != flying: lying.append(k)
	for i in lying:
		for k in 22:
			if k == i or g.stats[k].reds: continue
			var gap: Vector3 = g.spot(i)-g.spot(k)
			if gap.length() > 1.9: continue
			if k in lying:
				if gap.length() < .95: g.players[i].position += gap.normalized()*.02 if gap.length() > .01 else Vector3(.02,0,0)
				continue
			var p = g.players[k]
			if g.velocity[k].length() > 3.2 and gap.dot(g.velocity[k].normalized()) > .55 and gap.slide(g.velocity[k].normalized()).length() < .75 and "event" in p and p.event == "" and not g.footwork.busy(k):
				g.gesture(k,"hurdle",_coin())

# ---- on two legs ----

func _go_in(i: int, carrier: int, gap: Vector3, manual: bool) -> void:
	var p = g.players[i]
	var pace: float = g.velocity[i].length()
	var beside: float = p.basis.x.dot(g.spot(carrier)-g.spot(i))
	var together: bool = pace > 3.0 and g.velocity[carrier].length() > 2.0 and g.velocity[i].normalized().dot(g.velocity[carrier].normalized()) > .7
	var kind := "hook" if together and absf(beside) > .45 else "reach" if gap.length() > 1.15 else "poke" if pace < 2.4 else "lunge"
	var way: Vector3 = gap.normalized() if gap.length() > .15 else g.facing[i]
	going[i] = {"kind":kind,"left":LEAD[kind],"manual":manual,"way":way}
	if p.has_method("prepare"):
		p.prepare(kind,LEAD[kind],clampf(g.facing[i].signed_angle_to(way,Vector3.UP),-1.2,1.2),1 if p.basis.x.dot(way) > 0 else 0)
		p.lateral = signf(beside) if absf(beside) > .1 else 1.0

func _arrives(i: int, dt: float) -> bool:
	var it: Dictionary = going[i]
	it.left -= dt
	var carrier: int = g.possession
	if carrier < 0 or carrier/11 == i/11 or g.keeper_holds() or g.throw_in:
		# The ball has gone before the foot came.
		if it.left <= 0:
			going.erase(i)
			g.cooldown[i] = maxf(g.cooldown[i],.22)
		return false
	g.footwork.guide(i,g.ball.position+g.velocity[carrier]*maxf(0,it.left)*.8,maxf(0,it.left),it.way)
	if it.left > 0:
		# The last step is a long one, at the ball.
		var to: Vector3 = (g.ground()-g.spot(i)).normalized()
		g.velocity[i] = g.velocity[i].move_toward(to*clampf(g.velocity[i].length()+.6,3.2,7.4),20*dt)
		return false
	going.erase(i)
	return _meets(i,carrier,it.kind,it.manual)

func _meets(i: int, carrier: int, kind: String, manual: bool) -> bool:
	var relative: Vector3 = g.spot(i)-g.spot(carrier)
	var trailing := relative.dot(g.facing[carrier]) < -.65
	var closing: float = (g.velocity[i]-g.velocity[carrier]).dot(g.facing[carrier])
	var reckless: bool = i != g.controlled and closing > 4.5 and g.velocity[i].length() > 7.2
	if (manual or reckless) and relative.length() < 1.25 and trailing:
		g.foul(i)
		return true
	var reach := _reach(i,carrier,trailing)+(1.05 if manual else .28)+(.25 if kind == "reach" else 0.0)
	var unasked: bool = i == g.controlled and not manual
	if unasked: instinct = .55
	if g.ground().distance_to(g.spot(i)) > reach:
		if not unasked: g.cooldown[i] = g.flair.randf_range(.30,.55)
		return false
	if g.wins_ball(i,manual,false,trailing):
		_won(i,carrier,kind)
		return false
	if unasked: return false	# no harm done, and you can still tackle
	if g.mistimed(i,trailing):
		g.foul(i)
		return true
	# Beaten. The defender has to recover before trying again, a good one is back sooner.
	g.cooldown[i] = g.flair.randf_range(.55,.92)*(1.0 if i == g.controlled else lerpf(1.45,.80,g.guard.wits(i)))
	g.velocity[i] *= .60
	if i == g.controlled or carrier == g.controlled: g.footwork.feel(.25,.0,.10)
	var p = g.players[carrier]
	if "event" in p and p.event == "" and g.velocity[carrier].length() > 3.2 and relative.length() < 1.5 and g.flair.randf() < .55: g.gesture(carrier,"hop",_coin())
	return false

func _won(i: int, carrier: int, kind: String) -> void:
	var rush: Vector3 = g.velocity[i]-g.velocity[carrier]
	var away: Vector3 = (g.ground()-g.spot(carrier)).normalized()
	g.give(i,g.ground())
	g.cooldown[carrier] = .38
	if randf() < (.52 if kind == "reach" else .30)+(.25 if absf(g.ground().z) > 27 else 0.0):
		# Poked away rather than won cleanly: anyone's ball.
		g.possession = -1
		g.rolling_pass = true
		g.flight = g.ricochet.by_the_line(away.rotated(Vector3.UP,randf_range(-.9,.9))*randf_range(3.5,6.0))
		g.cooldown[i] = .12
	if i == g.controlled or carrier == g.controlled: g.footwork.feel(.35,.55,.16)
	_shaken(carrier,rush,.55 if kind in ["hook","reach"] else .25)

func _coin() -> float: return 1.0 if g.flair.randf() < .5 else -1.0

# ---- how it feels to be tackled ----

## `hard` from 0 to 1. Fast runners lose their balance more easily.
func _shaken(k: int, rush: Vector3, hard: float) -> void:
	var p = g.players[k]
	if p.has_method("shove"): p.shove(rush*(.30+.25*hard))
	var pace: float = g.velocity[k].length()
	var roll: float = g.flair.randf()
	if pace > 4.2 and roll < (.07+.20*hard)*(.5 if k == g.controlled else 1.0): drop(k,rush.dot(g.facing[k]) > 0)
	elif pace > 2.4 and roll < .72:
		g.gesture(k,"stumble" if g.flair.randf() < .5 else "stumble2",_coin())
		g.velocity[k] *= .80

## Down on the grass without a foul, and up again.
func drop(k: int, forwards: bool, seconds := 1.4) -> void:
	g.gesture(k,"tumble" if forwards else "fall")
	var p = g.players[k]
	if "tempo" in p: p.tempo = p.length(p.event)/(seconds+.30)
	floored[k] = seconds
	g.cooldown[k] = seconds
	g.audio.cue("thud",-6.0)
	if k == g.controlled and g.mode != "player": g.controlled = g.nearest(0,g.ground(),k)

# A goalkeeper throws themselves on the ball at somebody's feet.
func _keeper_dives_in(i: int, carrier: int) -> void:
	var gap: Vector3 = g.ground()-g.spot(i)
	var side: float = g.players[i].basis.x.dot(gap)
	g.save_gesture(i,"smother" if absf(side) > .45 or g.velocity[carrier].length() > 4.0 else "scoop",side)
	g.give(i,g.ground())
	if g.keeper_holds():
		g.cradled = i
		g.gathers = 4.2
	g.cooldown[carrier] = .7
	if g.velocity[carrier].length() > 2.5: g.gesture(carrier,"hurdle" if g.flair.randf() < .7 else "stumble",_coin())

# ---- along the grass ----

## Somebody slides for the ball.
func start_slide(i: int, manual: bool) -> void:
	if i%11 == 0 or down(i) or not slide.is_empty(): return
	var carrier: int = g.possession
	var moving: Vector3 = g.velocity[carrier]*.32 if carrier >= 0 and carrier/11 != i/11 else g.flight.slide(Vector3.UP)*.28
	var gap: Vector3 = g.ground()+moving-g.spot(i)
	gap.y = 0
	var angle: float = g.facing[i].signed_angle_to(gap,Vector3.UP) if gap.length() > .3 else 0.0
	# Nobody slides backwards.
	var way: Vector3 = g.facing[i].rotated(Vector3.UP,clampf(angle,-1.5,1.5)).normalized()
	var pace := clampf(g.velocity[i].length()+1.8,6.6,9.0)
	g.velocity[i] = g.velocity[i].lerp(way*pace,.85)
	g.slide_player = i
	g.sliding = SLIDE
	floored[i] = SLIDE-RISE
	g.cooldown[i] = SLIDE-RISE
	going.erase(i)
	slide = {"by":i,"age":0.0,"way":way,"manual":manual,"met":false,"fate":""}
	g.gesture(i,"slide")
	var p = g.players[i]
	if "tempo" in p:
		p.tempo = 1.28
		p.leg_used = 1 if p.basis.x.dot(gap) > 0 else 0
	g.audio.cue("slide")
	if manual: g.footwork.feel(.35,.0,.45)

## Speed of whoever is sliding: a moment in the air, then the grass brakes.
func glide(dt: float) -> Vector3:
	return g.velocity[g.slide_player].move_toward(Vector3.ZERO,(4.0 if slide.get("age",1.0) < .16 else 13.0)*(1.0-.38*minf(1.0,g.elements.slick))*dt)

func _on_the_ground(dt: float) -> bool:
	if slide.is_empty(): return false
	var i: int = slide.by
	if g.slide_player != i or g.sliding <= RISE:
		slide = {}
		return false
	slide.age += dt
	var hip: Vector3 = g.spot(i)
	var way: Vector3 = slide.way
	if g.grass != null and slide.age > .15 and g.velocity[i].length() > .6: g.grass.skid(hip-way*.10,way,g.velocity[i].length())
	if slide.met or slide.age < .08 or g.sliding < .05: return false
	var ball: Vector3 = g.ground()
	var gap := ball.distance_to(Geometry3D.get_closest_point_to_segment(ball,hip+way*.15,hip+way*1.10))
	var carrier: int = g.possession
	if carrier >= 0 and carrier/11 == i/11: return false
	if carrier < 0:
		# A loose ball, a pass or a shot is cut out.
		if gap < .60 and g.ball.position.y < .60 and g.last_touch >= 0 and g.last_touch/11 != i/11:
			slide.met = true
			g.stats[i].interceptions += 1
			g.last_touch = i
			g.shot_age = -1.0
			_send(i,way)
		return false
	if g.throw_in or g.keeper_holds() or g.hold < .12: return false
	var man: Vector3 = g.spot(carrier)
	var body := man.distance_to(Geometry3D.get_closest_point_to_segment(man,hip+way*.15,hip+way*1.05))
	var trailing: bool = (hip-man).dot(g.facing[carrier]) < -.65
	var near := .58+(.17 if slide.manual else 0.0)
	var rush := maxf(2.0,(g.velocity[i]-g.velocity[carrier]).length())
	if slide.fate == "" and minf(gap-near,body-.30)/rush < .17: _fate(i,carrier,trailing)
	if gap < near:
		slide.met = true
		# Through the man to get to the ball.
		if trailing and body < .40 and ball.distance_to(hip) > man.distance_to(hip)+.25: slide.fate = "foul"
	elif body < .32: slide.met = true
	else: return false
	if slide.fate == "": _fate(i,carrier,trailing)
	match slide.fate:
		"foul":
			g.foul(i)
			return true
		"won": _swept(i,carrier)
		_:
			# Nothing but grass.
			g.stats[carrier].dribbles += 1
			g.cooldown[i] = 1.1
	return false

# What comes of it is known a moment before the leg is there: that is when people jump.
func _fate(i: int, carrier: int, trailing: bool) -> void:
	var late: float = (.26 if trailing else .13)-(g.attributes[i].defending-72)*.003
	if g.wins_ball(i,slide.manual,true,trailing): slide.fate = "won"
	elif g.flair.randf() < late*1.5: slide.fate = "foul"
	else: slide.fate = "over"
	slide.jump = slide.fate == "over" or slide.fate == "won" and g.flair.randf() < .42
	if slide.jump and g.velocity[carrier].length() > 1.6: g.gesture(carrier,"hurdle",_coin())

func _swept(i: int, carrier: int) -> void:
	var rush: Vector3 = g.velocity[i]-g.velocity[carrier]
	g.give(i,g.ground())
	g.cooldown[i] = .95
	g.cooldown[carrier] = .45
	_send(i,slide.way)
	if i == g.controlled or carrier == g.controlled: g.footwork.feel(.5,.85,.22)
	if slide.jump: return
	if g.velocity[carrier].length() > 1.6 and g.flair.randf() < (.30 if carrier == g.controlled else .52): drop(carrier,rush.dot(g.facing[carrier]) > 0)
	else: _shaken(carrier,rush,.0)

## The ball is knocked away, if possible to somebody in the same shirt and not in front of
## the own goal.
func _send(i: int, way: Vector3) -> void:
	# It leaves from the foot, not from under the body.
	var ahead_of: float = (g.ground()-g.spot(i)).dot(way)
	if ahead_of < .85: g.ball.position += way*minf(.85-ahead_of,.45)
	var goes: Vector3 = way.rotated(Vector3.UP,g.flair.randf_range(-.5,.5))
	var best := .95
	for j in range(i/11*11+1,i/11*11+11):
		if j == i or g.stats[j].reds: continue
		var gap: Vector3 = g.spot(j)-g.ground()
		if gap.length() < 3 or gap.length() > 17: continue
		var angle := goes.angle_to(gap)
		if angle < best:
			best = angle
			way = gap.normalized()
	if best < .95: goes = goes.slerp(way,.65)
	var ahead: Vector3 = g.forward(i)
	if g.ground().dot(ahead) < -26 and goes.dot(ahead) < .1: goes = (goes+ahead*1.1).normalized()
	# And never back through whoever lies there.
	if goes.dot(slide.get("way",goes)) < .35: goes = goes.slerp(slide.way,.6) if goes.angle_to(slide.way) < 3.0 else slide.way
	g.possession = -1
	g.target = -1
	g.lofted = false
	g.rolling_pass = true
	g.spin = 0.0
	g.flight = g.ricochet.by_the_line(goes*g.flair.randf_range(5.5,8.5))
	g.audio.cue("kick",-7.0)

# The computer slides when somebody is about to get away, rarely with a card on its back
# and hardly ever in its own area.
func _tempted(i: int, carrier: int, trailing: bool, dt: float) -> bool:
	if g.friendly or g.sliding > -1.4 or g.stats[i].yellows or g.velocity[i].length() < 5.0: return false
	var gap: Vector3 = g.ground()+g.velocity[carrier]*.30-g.spot(i)
	if gap.length() < 1.5 or gap.length() > 3.3 or g.facing[i].dot(gap.normalized()) < .72: return false
	var depth: float = g.spot(carrier).dot(g.forward(carrier))
	var rate := .22+.75*smoothstep(-5.0,30.0,depth)
	if trailing: rate *= .12
	if depth > 35.5 and absf(g.spot(carrier).z) < 20.5: rate *= .30
	return g.flair.randf() < rate*dt

# ---- the moment after a foul ----
# The one who was brought down rolls over, the other one shows clean hands, some come
# running. Only then the free kick is set up.
var scene := {}

func stopped() -> bool: return not scene.is_empty()

func whistle(offender: int) -> void:
	var victim: int = g.possession
	if victim < 0 or stopped(): return
	var promising := _promising(offender,victim)
	g.bring_down(offender,victim)
	var what: Dictionary = g.book_foul(offender,victim)
	if promising >= 0 and not what.painful and not what.off and not what.penalty:
		_play_on(offender,victim,what,promising)
		return
	_stop(offender,victim,what,g.spot(victim))

# Everybody stops. Late when play went on for a moment first.
func _stop(offender: int, victim: int, what: Dictionary, at: Vector3, late := false) -> void:
	pending = {}
	var angry := []
	if what.card != "" or what.penalty or what.painful:
		# The two nearest team mates have something to say about it.
		var crowd := range(victim/11*11+1,victim/11*11+11).filter(func(k): return k != victim and not g.stats[k].reds and g.spot(k).distance_to(g.spot(offender)) < 17)
		crowd.sort_custom(func(a,b): return g.spot(a).distance_to(g.spot(offender)) < g.spot(b).distance_to(g.spot(offender)))
		angry = crowd.slice(0,2)
	scene = {"offender":offender,"victim":victim,"what":what,"at":at,"age":0.0,"told":late,"shown":[],"angry":angry,
		"left":1.7+(.8 if what.card != "" else 0.0)+(.9 if what.painful else 0.0)}
	if what.painful and "stay_down" in g.players[victim]: g.players[victim].stay_down = true
	if late:
		g.say("Free kick"+what.card,2.4)
		g.audio.cue("whistle")
	g.officials.free_kick(victim/11,what.penalty)
	if what.card != "": g.officials.caution(offender,_colours(offender,what))
	g.footwork.clear()
	going = {}
	g.possession = -1
	g.rolling_pass = true
	g.lofted = false
	g.flight = (g.ground()-g.spot(offender)).normalized()*2.0+g.velocity[victim]*.35 if not late else g.flight*.3
	if not late: g.audio.cue("thud",-4.0)
	if offender == g.controlled or victim == g.controlled: g.footwork.feel(.6,.9,.28)

## Runs instead of the match while something is left of it.
func aftermath(dt: float) -> bool:
	if scene.is_empty(): return false
	scene.age += dt
	scene.left -= dt
	g.sliding -= dt
	for i in floored.keys():
		floored[i] -= dt
		if floored[i] <= 0: floored.erase(i)
	if scene.age > .17 and not scene.told:
		scene.told = true
		g.announce_foul(scene.offender,scene.victim,scene.what)
	# Nobody has to watch it to the end.
	if scene.age > .7: for key in ["pass_ball","shoot","lob","tackle"]: if Input.is_action_just_pressed(key):
		scene.left = 0.0
		g.officials.hurry()
	if not slide.is_empty(): slide.age += dt
	for i in 22: if not g.stats[i].reds or i == scene.offender: _linger(i,dt)
	var next: Vector3 = g.flight.move_toward(Vector3.ZERO,g.ROLL_DECEL*dt)
	g.ball.position += (g.flight+next)*.5*dt
	g.ball.position.y = maxf(g.RADIUS,g.ball.position.y-3.0*dt)
	g.flight = next
	g.show_ball(dt)
	g.update_camera(dt)
	g.cursor.visible = g.officials.view.is_empty()
	if scene.left <= .2 and not scene.has("cut") and not g.officials.showing():
		scene.cut = true
		# A set piece near the goal is seen from another place.
		if g.breaks.on and (scene.what.penalty or g.sets.fits(scene.victim/11,scene.at,false,false) != ""):
			scene.left = .2
	if scene.left <= 0 and not g.officials.showing():
		var it := scene
		clear()
		if "stay_down" in g.players[it.victim]: g.players[it.victim].stay_down = false
		g.possession = it.victim
		if g.breaks.on and (it.what.penalty or g.sets.fits(it.victim/11,it.at,false,false) != ""):
			# The last picture is kept before anybody is moved.
			g.melting.emit()
			g.rig.melted = true
		g.place_foul(it.offender,it.victim,it.what,it.at,true)
	return true

# ---- advantage ----
# The fouled side has the ball in a good place: play goes on. If nothing comes of it, the
# free kick is given after all. A caution waits until play has stopped.
var pending := {}

# A team mate who gets to the ball first, or -1.
func _promising(offender: int, victim: int) -> int:
	if not g.breaks.on or not pending.is_empty() or victim%11 == 0 or g.last_man(offender): return -1
	var at: Vector3 = g.spot(victim)
	var ahead: Vector3 = g.forward(victim)
	if at.dot(ahead) < -12 or at.dot(ahead) > 36 and absf(at.z) < 20.2: return -1
	var mate: int = g.nearest(victim/11,g.ground(),victim)
	if mate < 0 or g.spot(mate).distance_to(g.ground()) > 7.5 or (g.spot(mate)-at).dot(ahead) < -6: return -1
	var rival: int = g.nearest(1-victim/11,g.ground(),offender)
	if rival >= 0 and g.spot(rival).distance_to(g.ground()) < g.spot(mate).distance_to(g.ground())+1.5: return -1
	return mate if g.flair.randf() < .85 else -1

func _play_on(offender: int, victim: int, what: Dictionary, mate: int) -> void:
	pending = {"offender":offender,"victim":victim,"what":what,"at":g.spot(victim),"left":2.8}
	floored[victim] = 1.5
	g.cooldown[victim] = 1.5
	g.cooldown[offender] = 1.4
	if victim == g.controlled and g.team_can_switch(): g.controlled = mate
	var way: Vector3 = g.spot(mate)+g.velocity[mate]*.35-g.ground()
	way.y = 0
	g.possession = -1
	g.last_touch = victim
	g.target = mate
	g.lofted = false
	g.rolling_pass = true
	g.flight = way.normalized()*clampf(way.length()*1.5+2.5,4.0,10.0)
	g.say("Advantage",1.6)
	g.officials.advantage()
	g.moment.emit("advantage",victim)
	g.audio.cue("thud",-4.0)

func _wait_and_see(dt: float) -> bool:
	pending.left -= dt
	if g.possession >= 0 and g.possession/11 != pending.victim/11: return recall()
	if pending.left <= 0 or g.shot_age >= 0:
		var it := pending
		pending = {}
		if it.what.card != "":
			var who: String = g.lineup[it.offender].get("name","") if g.lineup.size() == 22 else ""
			g.breaks.late.append([it.offender,_colours(it.offender,it.what),"Yellow card"+("   /   "+who if who != "" else "")])
	return false

## Back to where the foul was. False when there was none.
func recall() -> bool:
	if pending.is_empty(): return false
	var it := pending
	g.moment.emit("advantage.back",it.victim)
	_stop(it.offender,it.victim,it.what,it.at,true)
	return true

func _colours(offender: int, what: Dictionary) -> Array:
	if not what.off: return ["yellow"]
	return ["yellow","red"] if g.stats[offender].yellows >= 2 else ["red"]

func _linger(i: int, dt: float) -> void:
	var p = g.players[i]
	var goal := Vector3.ZERO
	var victim: int = scene.victim
	var there: Vector3 = g.spot(scene.offender)
	if i == g.slide_player and g.sliding > 0 and not slide.is_empty(): g.velocity[i] = glide(dt)
	elif i == victim or floored.has(i): g.velocity[i] = g.velocity[i].move_toward(Vector3.ZERO,(5.0 if scene.age < .3 else 11.0)*dt)
	else:
		if i in scene.angry and scene.age > .35:
			var gap: Vector3 = there-g.spot(i)
			gap.y = 0
			# Once the card is out, everybody stays where they are.
			if gap.length() > 1.9: goal = gap.normalized()*minf(4.4,1.2+gap.length()*.6) if g.officials.view.is_empty() else Vector3.ZERO
			elif i not in scene.shown and p.has_method("action"):
				scene.shown.append(i)
				g.gesture(i,"argue")
		elif scene.age < .45: goal = g.velocity[i]*.8
		g.velocity[i] = g.Pace.step(g.velocity[i],goal,dt,.7,.6)
	p.position += g.velocity[i]*dt
	p.position = p.position.clamp(Vector3(-53,0,-34.5),Vector3(53,0,34.5))
	var look: Vector3 = g.velocity[i] if g.velocity[i].length() > .8 else (there if i in scene.angry else g.spot(victim))-g.spot(i)
	if i != victim and not (i == g.slide_player and g.sliding > RISE and not slide.is_empty()) and look.length() > .3:
		p.rotation.y += clampf(angle_difference(p.rotation.y,atan2(-look.x,-look.z))*minf(1,6*dt),-6*dt,6*dt)
		g.facing[i] = -p.basis.z
	if i == scene.offender and i not in scene.shown and scene.age > (.62 if slide.is_empty() or slide.by != i else 1.25):
		# "I never touched him", or a hand up to say sorry.
		scene.shown.append(i)
		g.gesture(i,"sorry" if scene.what.painful or g.flair.randf() < .35 else "innocent")
	if p.has_method("locomotion"): p.locomotion(false,false)
	g.senses(i)
	if "gaze" in p:
		p.gaze = g.spot(victim)+Vector3(0,.5,0)
		p.loose = scene.age > .5
	if "wish" in p:
		p.wish = goal
		p.wish_yaw = INF
	p.animate(g.velocity[i].length(),dt,false)
