extends RefCounted
## How a footballer gains, loses and turns speed. Nobody reaches a sprint in one step:
## the first metres are quick, the last bit of speed takes a second, a fast run bends
## into a curve, and who wants to go back has to brake first.

const PUSH := 14.0	# metres per second squared off the mark
const LAST := 2.2	# what is left of it close to top speed
const TOP := 8.8
const BRAKE := 15.0
const TURN := 16.0

## The speed one moment later. `quick` is for getting faster, `nimble` for stopping and turning.
static func step(now: Vector3, goal: Vector3, dt: float, quick := 1.0, nimble := 1.0) -> Vector3:
	var speed := now.length()
	if speed < .6: return now.move_toward(goal,PUSH*quick*dt)
	var way := now/speed
	var change := goal-now
	var along := change.dot(way)
	var side := change-way*along
	if along > 0: along = minf(along,(LAST+(PUSH-LAST)*maxf(0,1-speed/TOP))*quick*dt)
	else: along = maxf(along,-BRAKE*nimble*(.55+.45*smoothstep(.3,3.0,speed))*dt)	# to rest softly
	return now+way*along+side.limit_length(TURN*nimble*lerpf(1.0,.72,minf(1,speed/9.0))*dt)

## How far somebody gets in this time who heads for `goal` from now on.
static func distance(now: Vector3, goal: Vector3, seconds: float, quick := 1.0, nimble := 1.0) -> Vector3:
	var out := Vector3.ZERO
	var left := seconds
	while left > 0:
		if now.is_equal_approx(goal): return out+goal*left
		var dt := minf(.1,left)
		var next := step(now,goal,dt,quick,nimble)
		out += (now+next)*.5*dt
		now = next
		left -= dt
	return out
