extends RefCounted

const STUD := .081
const PIVOT := Vector3(0.0,-.044055,-.149309)
const FLEX := .7

static func roll(sole: Quaternion,height: float) -> float:

	var pitch := asin(clampf((sole*Vector3.BACK).y,-1.0,1.0))
	return clampf(pitch/FLEX,0.0,1.0)*(1.0-smoothstep(.18,.3,height))

static func clearance(sole: Quaternion,toe: float,foot: int) -> float:

	var up := sole.inverse()*Vector3.UP
	var x := up.x*(foot*2-1)
	var edge := absf(x)
	var heel := .045*up.z-.027*edge
	var ball := -.135*up.z+minf(-.023*x,.051*x)
	var low := minf(heel,ball)-STUD*up.y
	var local := up.rotated(Vector3.RIGHT,-toe*FLEX)
	var front := up.dot(PIVOT)-(STUD+PIVOT.y)*local.y
	var side := minf(-.013*x,.042*x)
	front += minf(minf(-.008*local.z,-.02*local.z)+side,-.042*local.z+minf(.011*x,.018*x))
	return maxf(STUD,-minf(low,front))
