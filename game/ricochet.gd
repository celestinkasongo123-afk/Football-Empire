extends RefCounted
## Balls that hit somebody on their way: a shot against a leg, a cross that is charged down,
## a tackle by the line that sends it into the stands. This is where corners, throw-ins and
## the wrong-footed goalkeeper come from.

var g	# the match
var struck := {}	# who has been hit by the present shot

func _init(game) -> void: g = game

func clear() -> void: struck = {}

func _roll() -> float: return g.flair.randf()

## Somebody near sticks a leg out or turns away as the shot comes.
func shot(i: int) -> void:
	struck = {}
	if g.penalty_kick: return
	var way: Vector3 = g.forward(i)*52.5-g.spot(i)
	for k in range((1-i/11)*11+1,(1-i/11)*11+11):
		if g.stats[k].reds or g.tackles.down(k) or k == g.controlled: continue
		var gap: Vector3 = g.spot(k)-g.spot(i)
		if gap.length() < 4.2 and gap.length() > .9 and gap.angle_to(way) < .55 and g.players[k].get("event") == "": g.gesture(k,"reach" if gap.length() < 2.6 else "lunge")

## Called after every step of a free ball. True when it has hit somebody.
func meets(before: Vector3) -> bool:
	if g.shot_age < .03 or g.shot_age > 1.6 or g.flight.length() < 12 or g.last_touch < 0 or g.sets.live > 0: return false
	var i: int = g.last_shot
	if i < 0 or g.last_touch != i: return false
	for k in range((1-i/11)*11+1,(1-i/11)*11+11):
		if struck.has(k) or g.stats[k].reds: continue
		var body: Vector3 = g.spot(k)
		var tall := .45 if g.tackles.down(k) else 1.55
		if g.ball.position.y > tall: continue
		var near := Geometry3D.get_closest_point_to_segment(Vector3(body.x,0,body.z),Vector3(before.x,0,before.z),g.ground())
		# The own marker is never in the way for the first half metre.
		if near.distance_to(body) > .50+(.14 if g.players[k].get("event") in ["reach","lunge","slide"] else 0.0): continue
		struck[k] = true
		_hit(k,i)
		return true
	return false

func _hit(k: int, i: int) -> void:
	var v: Vector3 = g.flight
	var flat := v.slide(Vector3.UP)
	var aside := 1.0 if flat.cross(g.ground()-g.spot(k)).y > 0 else -1.0
	g.audio.cue("thud",-3.0)
	if g.players[k].has_method("shove"): g.players[k].shove(flat.normalized()*2.6)
	g.cooldown[k] = maxf(g.cooldown[k],.35)
	g.spin = 0.0
	g.dip = 0.0
	if _roll() < .36:
		# Only brushed: it goes on somewhere else, and the goalkeeper has to think again.
		var bent: Vector3 = flat.rotated(Vector3.UP,aside*g.flair.randf_range(.10,.42))*g.flair.randf_range(.72,.92)
		g.flight = bent+Vector3.UP*(maxf(v.y,0)*.6+g.flair.randf_range(.4,3.4))
		g.veil = maxf(g.veil,g.shot_age-.05)
		# Off target it is the defender's ball, on target it stays the shot it was.
		var eta: float = (g.forward(i).x*52.5-g.ball.position.x)/(g.flight.x if absf(g.flight.x) > .1 else .1)
		var z: float = g.ball.position.z+g.flight.z*eta
		var y: float = g.ball.position.y+g.flight.y*eta-4.9*eta*eta
		if eta < 0 or absf(z) > 3.66 or y > 2.44: g.last_touch = k
		g.moment.emit("deflect",k)
		return
	var normal: Vector3 = (g.ground()-g.spot(k)).slide(Vector3.UP)
	normal = normal.normalized() if normal.length() > .05 else -flat.normalized()
	var back := flat.bounce(normal) if flat.dot(normal) < 0 else flat.rotated(Vector3.UP,aside*1.4)
	loose(k,back.normalized().rotated(Vector3.UP,g.flair.randf_range(-.6,.6))*g.flair.randf_range(3.5,9.0)+Vector3.UP*g.flair.randf_range(.5,4.2))
	g.stats[k].blocks += 1
	g.moment.emit("block",k)

## The ball belongs to nobody and was last touched by `k`.
func loose(k: int, push: Vector3) -> void:
	g.possession = -1
	g.target = -1
	g.previous = -1
	g.last_touch = k
	g.shot_age = -1.0
	g.lofted = push.y > .8
	g.rolling_pass = not g.lofted
	g.spin = 0.0
	g.dip = 0.0
	g.flagged.clear()
	g.through = false
	g.flight = push
	g.landing = g.ground()+push.slide(Vector3.UP)*(push.y/4.9)

## A cross with a defender right in front of it.
func cross(i: int) -> void:
	var way: Vector3 = g.flight.slide(Vector3.UP).normalized()
	for k in range((1-i/11)*11+1,(1-i/11)*11+11):
		if g.stats[k].reds or g.tackles.down(k): continue
		var gap: Vector3 = g.spot(k)-g.spot(i)
		var along := gap.dot(way)
		if along < .5 or along > 3.0 or (gap-way*along).length() > .95: continue
		if _roll() > .52: return
		g.gesture(k,"reach")
		g.audio.cue("thud",-4.0)
		var ahead: Vector3 = g.forward(i)
		var out := Vector3(0,0,signf(g.ball.position.z))
		var roll := _roll()
		var push: Vector3 = ahead*g.flair.randf_range(10,14)+out*g.flair.randf_range(-1.0,4.0) if roll < .48 else out*g.flair.randf_range(10,13)+ahead*g.flair.randf_range(-3,3) if roll < .75 else -way*g.flair.randf_range(3,6)+out*g.flair.randf_range(-3,3)
		loose(k,push+Vector3.UP*g.flair.randf_range(1.0,5.0))
		g.cooldown[k] = .4
		g.stats[k].blocks += 1
		g.moment.emit("block",k)
		return

## Beside the touchline a won ball often ends up behind it. Returns the way it goes.
func by_the_line(way: Vector3) -> Vector3:
	var z: float = g.ground().z
	if absf(z) < 25.5 or _roll() > .30+(absf(z)-25.5)*.05: return way
	return (way.normalized()*.55+Vector3(0,0,signf(z))).normalized()*maxf(way.length(),5.5)

## A pass that a stretched leg only just gets to. Better readers of the game keep it more
## often. True when it runs on as a loose ball.
func toe(k: int) -> bool:
	if g.target < 0 or k/11 == g.target/11 or g.flight.length() < 7.5 or k%11 == 0 or g.throw_in: return false
	var far: float = g.ground().distance_to(g.spot(k))
	var chance: float = .20+clampf(far-.45,0,.6)*.55-(g.attributes[k].defending-70)*.006+(.16 if absf(g.ground().z) > 25 else 0.0)
	if k == g.controlled: chance *= .5
	if _roll() > chance: return false
	var v: Vector3 = g.flight.slide(Vector3.UP)
	var side := signf(v.cross(g.ground()-g.spot(k)).y)
	if side == 0: side = 1.0
	if absf(g.ground().z) > 22 and _roll() < .7: side = signf(v.cross(Vector3(0,0,signf(g.ground().z))).y)
	loose(k,v.rotated(Vector3.UP,side*g.flair.randf_range(.30,1.15))*g.flair.randf_range(.38,.72)+Vector3.UP*g.flair.randf_range(0,1.6))
	g.cooldown[k] = .28
	if g.players[k].get("event") == "": g.gesture(k,"poke")
	g.audio.cue("kick",-9.0)
	g.moment.emit("deflect",k)
	return true

## Pressed near the own corner, and nobody free: into the stands with it.
func to_touch(i: int) -> bool:
	var at: Vector3 = g.spot(i)
	if absf(at.z) < 11 or _roll() > .20+absf(at.z)*.012: return false
	var way: Vector3 = (g.forward(i)*g.flair.randf_range(.5,1.3)+Vector3(0,0,signf(at.z))).normalized()
	g.gesture(i,"instep")
	g.release(i,way*g.flair.randf_range(15,20)+Vector3.UP*g.flair.randf_range(4,7.5))
	g.target = -1
	g.previous = -1
	g.lofted = true
	g.flagged.clear()
	g.landing = g.ground()+way*16
	g.moment.emit("clear",i)
	return true
