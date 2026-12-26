extends RefCounted
## Going up for a high ball: bend, take off with the arms, arch the back, meet the ball at
## the top and come down on bent legs. Angles are written by hand because the recordings
## only hold a header from the spot, which is used as "nod".

const HIT := .40	# seconds until the ball is met
const SEAT := .45	# thigh and shin, metres
# time, height, torso, head, thighs left right, knees left right, arms forward, arms out, elbows
# Leaning back is positive for the torso, forward for the thighs. Knees bend negative.
const JUMP := [
	[.00, .00,-.08, .06, .22, .12,-.36,-.24,-.20,.28,.50],
	[.11, .00,-.32, .24, .74, .58,-1.20,-1.02,-.95,.34,.30],
	[.21, .07,-.02, .16, .02, .66,-.10,-1.25,.52,.52,.72],
	[.31, .35, .27, .20,-.34,-.08,-1.30,-1.05,.08,.92,.78],
	[.40, .43,-.12,-.04, .06, .16,-.95,-.72,-.06,.98,.82],
	[.48, .37,-.46,-.26, .46, .36,-.50,-.40,-.30,.88,.95],
	[.62, .02,-.26,-.06, .30, .16,-.40,-.28,.05,.74,.60],
	[.73, .00,-.30, .08, .70, .54,-1.10,-.92,.12,.48,.55],
	[.95, .00,-.06, .02, .10, .06,-.20,-.14,.02,.16,.36]]
# The ball goes on behind: the back stays arched and the chin comes up.
const FLICK := {4:[.24,.34],5:[.20,.42]}
# Up against somebody without getting to it: arms closer, no snap.
const MISS := {4:[.02,.16],5:[-.10,.06]}

static func pose(p, kind: String, at: float) -> void:
	var n := 0
	while n < JUMP.size()-2 and JUMP[n+1][0] <= at: n += 1
	var a: Array = JUMP[n]
	var b: Array = JUMP[n+1]
	var u := clampf((at-a[0])/(b[0]-a[0]),0,1)
	u = u*u*(3-2*u)
	var row := []
	for k in range(1,a.size()): row.append(lerpf(a[k],b[k],u))
	var twist: Dictionary = FLICK if kind == "flickon" else MISS if kind == "jump" else {}
	for k in 2:
		var from: float = twist[n][k] if twist.has(n) else a[k+2]
		var to: float = twist[n+1][k] if twist.has(n+1) else b[k+2]
		row[k+1] = lerpf(from,to,u)
	if kind == "jump":
		row[0] *= .86
		row[8] *= .86
	var w := smoothstep(0,.07,at)*(1-smoothstep(.76,.95,at))
	var first := 0 if p.uneven > 0 else 1
	var folded := INF
	for i in 2:
		var side: int = 0 if i == first else 1
		var thigh: float = row[3+side]
		var knee: float = row[5+side]
		folded = minf(folded,2-cos(thigh)-cos(thigh+knee))
		p._toward(p.thighs[i],Vector3(thigh,0,(i*2-1)*.10),w)
		p._toward(p.knees[i],Vector3(knee,0,0),w)
		p._toward(p.shoulders[i],Vector3(row[7],0,(i*2-1)*row[8]),w)
		p._toward(p.elbows[i],Vector3(row[9],0,0),w)
		# Toes point down in the air.
		p._toward(p.feet[i],Vector3(-.55*smoothstep(.05,.30,row[0]),0,0),w)
	p._toward(p.torso,Vector3(row[1],0,0),w)
	p._toward(p.head,Vector3(row[2],0,0),w)
	# On the ground the bent legs carry the body lower.
	var standing := 1-smoothstep(.0,.10,row[0])
	p.pelvis.position.y += (row[0]-folded*SEAT*standing)*w
