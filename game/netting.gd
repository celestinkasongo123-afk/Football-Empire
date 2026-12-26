extends RefCounted
## The cloth of the goals. The ball pushes it out, it swings back, and a wave runs through it.
## Also what happens when the ball meets it from outside: the side netting and the roof.
## The picture is made by world/shaders/net.gdshader from three points that the stadium keeps
## (`strings`), so that replays can show it again.

const SIDE := 3.7	# half the width
# Behind the line and height, from the bar to the ground, as in stadium.gd.
const PROFILE := [Vector2(.02,2.44),Vector2(.9,2.38),Vector2(1.28,1.55),Vector2(1.66,.8),Vector2(2.08,.02)]

var g
var way := Vector3.RIGHT
var out := 0.0	# metres the cloth is pushed out
var speed := 0.0
var age := 99.0
var strings: Array = []

func _init(game) -> void: g = game

## Depth of the cloth behind the line at a height.
static func depth(y: float) -> float:
	for n in PROFILE.size()-1:
		var a: Vector2 = PROFILE[n]
		var b: Vector2 = PROFILE[n+1]
		if y <= a.y and y >= b.y: return lerpf(b.x,a.x,inverse_lerp(b.y,a.y,y))
	return PROFILE[0].x if y > 2.4 else PROFILE[-1].x

## Height of the roof at a depth behind the line, -1 behind the goal.
static func roof(x: float) -> float:
	for n in PROFILE.size()-1:
		var a: Vector2 = PROFILE[n]
		var b: Vector2 = PROFILE[n+1]
		if x >= a.x and x <= b.x: return lerpf(a.y,b.y,inverse_lerp(a.x,b.x,x))
	return 2.44 if x < PROFILE[0].x and x > -.1 else -1.0

## Something hits it at a place, with a push in metres per second.
func touch(at: Vector3, push: Vector3) -> void:
	if push.length() < 1.0: return
	way = push.normalized()
	speed = maxf(speed,push.length()*.42)
	if age > .25: age = 0.0
	if strings.is_empty() and "strings" in g.get_child(0): strings = g.get_child(0).strings
	if strings.size(): strings[0].position = at

func tick(dt: float) -> void:
	if age > 6.0: return
	age += dt
	speed -= (out*230.0+speed*5.5)*dt
	out = clampf(out+speed*dt,-.32,.76)
	if strings.size():
		strings[1].position = way*out
		strings[2].position.x = age

## The ball is in the goal. It leans into the cloth, drops, and comes to rest.
func caught(dt: float) -> void:
	var ball: Node3D = g.ball
	g.flight.y -= 9.81*dt
	ball.position += g.flight*dt
	var side := signf(ball.position.x)
	var far: float = absf(ball.position.x)-52.5
	var wall := depth(clampf(ball.position.y,.02,2.4))-.10
	var give := lerpf(.30,.70,smoothstep(.1,.9,ball.position.y))	# near the ground it is pegged down
	if far > wall:
		var deep := far-wall
		if g.flight.x*side > 1.0: touch(Vector3(side*(52.6+wall),ball.position.y,ball.position.z),Vector3(g.flight.x,g.flight.y*.12,g.flight.z*.2))
		elif strings.size(): strings[0].position = Vector3(side*(52.6+wall),ball.position.y,ball.position.z)
		# The cloth lies around the ball as long as it leans into it.
		out = maxf(out,minf(deep,give)+.06)
		# A spring that gives most of it away as heat.
		g.flight.x -= side*(deep*300.0+maxf(0.0,g.flight.x*side)*10.0)*dt
		if g.flight.x*side < 0: g.flight.x = maxf(g.flight.x*side,-2.2)*side
		g.flight.z *= exp(-6.0*dt)
		g.flight.y *= exp(-5.0*dt) if g.flight.y > 0 else 1.0
		if deep > give: ball.position.x = side*(52.5+wall+give)
	if absf(ball.position.z) > SIDE-.14:
		if absf(g.flight.z) > 2.0: touch(ball.position,Vector3(0,0,g.flight.z))
		ball.position.z = signf(ball.position.z)*(SIDE-.14)
		g.flight.z *= -.12
	if ball.position.y < g.RADIUS:
		ball.position.y = g.RADIUS
		g.flight.y = -g.flight.y*.35 if g.flight.y < -.8 else 0.0
		g.flight.x *= .9
		g.flight.z *= .9
	elif ball.position.y > roof(maxf(0.0,far))-.1 and far > 0 and far < .9:
		ball.position.y = roof(far)-.1
		if g.flight.y > 2.0: touch(ball.position,Vector3(0,g.flight.y,0))
		g.flight.y = minf(g.flight.y,0)
	ball.rotate(Vector3.BACK,-g.flight.x*dt/g.RADIUS)

## From outside. True when the ball has met the cloth on its way from `before`.
func outside(before: Vector3) -> bool:
	var at: Vector3 = g.ball.position
	var side := signf(at.x)
	var far := absf(at.x)-52.5
	if far < .05 or far > 2.15 or at.y > 2.75: return false
	var top := roof(far)
	if absf(before.z) >= SIDE and absf(at.z) < SIDE+.1 and at.y < top:
		touch(Vector3(at.x,at.y,signf(at.z)*SIDE),Vector3(0,0,g.flight.z))
		g.ball.position.z = signf(at.z)*(SIDE+.12)
		g.flight = Vector3(g.flight.x*.25,minf(g.flight.y,0)*.4,-g.flight.z*.10)
		g.audio.cue("net")
		return true
	if absf(at.z) < SIDE+.1 and at.y < top+.11 and before.y >= top:
		# On the roof, and down behind the goal.
		touch(Vector3(at.x,top,at.z),Vector3(0,minf(g.flight.y,-1.2),0))
		g.ball.position.y = top+.12
		g.flight = Vector3(side*maxf(1.4,absf(g.flight.x)*.22),absf(g.flight.y)*.16,g.flight.z*.35)
		g.audio.cue("net")
		return true
	return false
