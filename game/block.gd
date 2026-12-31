extends RefCounted
## How the side without the ball stands: a back line that moves together, a midfield between
## the ball and the goal, wingers who come back. And who goes where in the box when the
## other side has got the ball out wide. Depths are metres in the direction a side attacks,
## so the own goal is at -52.5 and theirs at 52.5.

const DEEPEST := -44.5

var g
var lines := [-31.0,-31.0]	# where the back four of each side stands
var stepped := [false,false]	# up together, to leave somebody offside

func _init(game) -> void: g = game

const LOOSE := .55

## A user in goal wants something to do. The four in front of them are a little more generous,
## and the others shoot from further out, see match.decide().
func keen(t: int) -> bool: return t == 0 and g.gloves.active()

func clear() -> void:
	hunter = [-1,-1]
	for t in 2: lines[t] = -31.0

func tick(dt: float) -> void:
	for t in 2: _line(t,dt)

## Where the ball will be in a moment when it is carried or played towards the goal of side t.
## Nobody waits for it to arrive before they start to run.
func soon(t: int) -> Vector3:
	var ahead: Vector3 = g.forward(t*11)
	var pace: Vector3 = g.velocity[g.possession] if g.possession >= 0 else g.flight.slide(Vector3.UP)*.6
	return g.ground()+ahead*clampf(pace.dot(ahead)*.9,-8.0,0.0)+Vector3.BACK*clampf(pace.z*.4,-3.0,3.0)

## The race back. Whoever is far from where they belong while the others come runs as fast as
## they can, as long as there is something left in the legs.
func hurries(i: int) -> bool:
	if i%11 == 0 or i == g.controlled or g.last_touch < 0 or g.energy[i] < .22: return false
	var ahead: Vector3 = g.forward(i)
	if g.last_touch/11 == i/11:
		if g.possession < 0 or g.possession == i or g.possession%11 == 0 or g.slot_for(i) < 6 or g.energy[i] < .36: return false
		var run: Vector3 = g.heading_for(i)-g.spot(i)
		# Forwards up to the last man after the ball has been won, everybody into the box while
		# the winger still has it.
		if g.ground().dot(ahead) > 24.0 and absf(g.ground().z) > 13.0: return run.dot(ahead) > 3.0 or run.length() > 7.0
		return g.slot_for(i) >= 8 and run.dot(ahead) > 6.0 and g.ground().dot(ahead) > -34.0
	if g.ground().dot(ahead) > 12.0 or g.keeper_holds(): return false
	var way: Vector3 = g.heading_for(i)-g.spot(i)
	return way.dot(ahead) < (-8.5 if keen(i/11) else -4.5) or way.length() > (12.0 if keen(i/11) else 8.5)

func _line(t: int, dt: float) -> void:
	var ahead: Vector3 = g.forward(t*11)
	var depth: float = soon(t).dot(ahead)
	stepped[t] = false
	if g.last_touch >= 0 and g.last_touch/11 == t:
		# With the ball it is only kept up to date with where they really are.
		var sum := 0.0
		var many := 0
		for k in range(t*11+1,t*11+11):
			if g.slot_for(k) <= 4 and not g.stats[k].reds:
				sum += g.spot(k).dot(ahead)
				many += 1
		if many: lines[t] = lerpf(lines[t],sum/many,minf(1.0,dt*3.0))
		return
	var plan: Dictionary = g.plans[t]
	var wish: float = -23.0+depth*.60+plan.line+g.mentality(t)*4.0
	var carrier: int = g.possession
	if carrier >= 0 and depth < 20:
		var rival: int = g.nearest(t,g.spot(carrier))
		var gap: float = g.spot(rival).distance_to(g.spot(carrier)) if rival >= 0 else 9.0
		var turned: bool = g.facing[carrier].dot(ahead) > .25	# with the back to our goal
		if turned or gap < 1.7 and depth > -30: wish += 2.4	# nothing can come now, so up
		elif gap > 4.0 and depth > -36: wish -= clampf((gap-4.0)*.8,0,3.4)	# they can pick a pass, so back
		stepped[t] = turned
	# Never in front of the ball for long, and never into the goalkeeper.
	wish = clampf(minf(wish,depth-3.5),DEEPEST,4.0)
	lines[t] = move_toward(lines[t],wish,dt*(6.4 if wish < lines[t] else 3.4))

## Where somebody belongs while the others have the ball. `shape` is the old formation, which
## still decides for everything that is far from the own goal.
func place(i: int, shape: Vector3) -> Vector3:
	var t := i/11
	var ahead: Vector3 = g.forward(i)
	var s: float = ahead.x
	var slot: int = g.slot_for(i)
	var plan: Dictionary = g.plans[t]
	var ball: Vector3 = soon(t)
	var depth := ball.dot(ahead)
	var back: float = lines[t]
	if t == 0: back += g.gloves.back_line*4.5+(1.6*g.perk(0,"boss") if g.STAR == 0 else 0.0)
	var home: Vector3 = g.SHAPE[slot]*s
	var x: float = shape.dot(ahead)
	var z: float = shape.z
	if slot <= 4:
		x = back
		z = home.z*.74*plan.narrow+ball.z*(.36 if absf(home.z) < 15 else .30)
		if home.z*ball.z < 0 and depth < 0: z = move_toward(z,0,3.5)	# the far one tucks in
	elif slot <= 7:
		# The holding one in front of the centre-backs, the other two a few steps further up.
		var gap := 7.5 if slot == 5 else 4.0
		x = clampf(minf(x,depth-gap),back+(5.5 if slot == 5 else 8.0),maxf(back+9.0,x))
		z = home.z*.85*plan.narrow+ball.z*.42
	elif slot != g.CENTRE:
		var near := home.z*ball.z > 0
		if depth < 12:
			var stay: float = 7.0 if plan.counter == 0.0 and plan.runs > 6.0 and not near else 0.0	# somebody waits for the break
			x = clampf(minf(x,depth+(-1.5 if near else 3.0)+stay),back+(8.0 if near else 11.0),maxf(back+11.0,x))
		z = home.z*(.94 if near else .72)*plan.narrow+ball.z*(.18 if near else .26)
	else:
		# One stays up, on the side of the ball, so that there is somebody to find.
		x = clampf(maxf(x,depth+(20.0 if plan.runs > 6.0 else 14.0)),back+14.0,22.0)
		z = ball.z*.45
	if plan.behind and slot >= 6: x = minf(x,depth-(5.0 if slot < 8 else 1.0))
	if g.possession >= 0 and g.marks[i] >= 0 and not g.stats[g.marks[i]].reds:
		var runner: int = g.marks[i]
		var at: Vector3 = g.spot(runner)+g.velocity[runner]*.4
		var there := at.dot(ahead)
		var hot := smoothstep(-14.0,-33.0,there)*(LOOSE if keen(t) else 1.0)	# the nearer to the goal, the closer to the man
		var inside := at.z-signf(at.z)*minf(1.1,absf(at.z)*.2)
		if slot <= 4:
			z = lerpf(z,inside,.30+.66*hot)
			if there < -28.0: x = minf(there-1.1,back) if there < back else lerpf(back,maxf(there-1.1,back),smoothstep(-28.0,-36.0,there))	# goal side in the box, whatever the line does
			elif there < back and g.velocity[runner].dot(ahead) < -3.0 and there > back-7.0 and not stepped[t]: x = lerpf(back,there-1.0,.65)	# somebody goes, one goes along
		else:
			z = lerpf(z,inside,.25+.60*hot)
			x = lerpf(x,minf(there-1.3,x+4.0),.25+.65*hot)
	return ahead*clampf(x,-46.0,46.0)+Vector3.BACK*clampf(z,-31.0,31.0)

# ---- the other side of it ----

## Ball out wide near their box: who attacks which part of it. Vector3.INF for everybody else.
func fill(i: int) -> Vector3:
	var ahead: Vector3 = g.forward(i)
	var ball: Vector3 = g.ground()
	var depth := ball.dot(ahead)
	if g.possession < 0 or g.possession/11 != i/11 or g.possession%11 == 0 or depth < 24.0 or absf(ball.z) < 13.0: return Vector3.INF
	var slot: int = g.slot_for(i)
	var side := signf(ball.z)
	var far: bool = g.SHAPE[slot].z*ahead.x*side < 0
	var line: float = g.offside_line(i)-.6
	var late := smoothstep(24.0,38.0,depth)	# the nearer the ball is to the corner, the deeper they go
	match slot:
		9: return ahead*minf(lerpf(38.0,47.0,late),line)+Vector3.BACK*side*lerpf(1.0,3.4,late)	# near post
		8,10: if far: return ahead*minf(lerpf(37.0,46.5,late),line)-Vector3.BACK*side*lerpf(10.0,5.8,late)	# far post
		6,7: if far: return ahead*minf(lerpf(28.0,40.5,late),line)-Vector3.BACK*side*1.6	# penalty spot
		5: return ahead*minf(lerpf(20.0,31.0,late),line)+Vector3.BACK*side*2.0	# what is cleared
	return Vector3.INF

# ---- who goes to the ball ----

var hunter := [-1,-1]	# who has stepped out, of each side

## The one who can meet the runner soonest, not the one who happens to be nearest and runs
## after them. Centre-backs leave their line last, until it gets dangerous.
func steps_out(team: int, near: int, exclude := -1) -> int:
	var i: int = g.possession
	var at: Vector3 = g.spot(i)
	var path: Vector3 = g.velocity[i]
	if path.length() < 2.0:
		hunter[team] = near
		return near
	var danger: bool = at.dot(g.forward(i)) > 20.0
	var best := INF
	var pick := near
	for k in range(team*11+1,team*11+11):
		if k == exclude or g.stats[k].reds or g.tackles.down(k): continue
		var from: Vector3 = g.spot(k)
		if from.distance_squared_to(at) > 1200.0: continue
		var pace: float = 7.6 if g.energy[k] > .14 else 5.0
		var wait: float = clampf(g.cooldown[k],0.0,1.5)+.15
		var time := 6.0
		for n in range(1,16):
			var t := n*.25
			if from.distance_to(at+path*t) < .9+pace*maxf(0.0,t-wait):
				time = t
				break
		time += from.distance_to(at)*.02
		if not danger and g.slot_for(k) in [2,3]: time += .55
		if k == hunter[team]: time -= .30	# they do not take turns every moment
		if time < best:
			best = time
			pick = k
	hunter[team] = pick
	return pick
