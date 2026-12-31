extends RefCounted
## The choreography of every skill move: where the ball is, where both feet are, how the
## body turns and leans, and how fast it all travels. The match, the training ground and the
## menus play the same tables, so a foot is always where the ball is.
##
## Everything is written down for a player who leaves to the right. Side -1 mirrors it.
## x is to the right, f is forward, both in metres from the middle of the body and in the
## direction the player faced at the start. Times are seconds.

const RADIUS := .11	# of the ball
const SOLE := .22	# height of a sole on top of it
const EDGE := .150	# from the ankle to the ball when the side of the foot plays it

## name, stars, how it is meant (side, front, turn, over, through), how well it sells,
## how near the opponent should be, slowest and fastest entry, and one sentence.
const LIST := {
	"feint":["Body feint",1,"side",.02,[.9,3.4],[0.0,5.2],"Drop a shoulder one way, leave the other way."],
	"roll":["Ball roll",1,"side",.00,[.6,2.8],[0.0,3.6],"The sole takes the ball across, out of reach."],
	"drag":["Drag back",2,"turn",.03,[.5,2.6],[0.0,3.4],"Sole on top, pull it back and turn away."],
	"stepover":["Stepover",2,"side",.04,[1.0,3.6],[0.0,5.4],"One foot over the ball, the other takes it away."],
	"nutmeg":["Nutmeg",2,"through",.00,[1.0,2.9],[0.0,6.2],"Through the legs and around the other side."],
	"double":["Double stepover",3,"side",.08,[1.1,3.8],[0.0,4.2],"Right, left, and gone."],
	"cruyff":["Cruyff turn",3,"turn",.10,[.7,3.0],[0.0,3.6],"Shape to cross, drag it behind the standing leg."],
	"roulette":["Roulette",3,"front",.06,[.8,2.7],[0.0,4.0],"A full turn with both soles on the ball."],
	"stopgo":["Stop and go",3,"front",.05,[.8,3.8],[2.2,6.4],"Kill the ball, let them stop, and off again."],
	"chop":["Heel chop",4,"turn",.12,[.8,3.4],[2.4,7.2],"At full speed, behind the standing leg to the side."],
	"croqueta":["La croqueta",4,"side",.10,[.7,2.5],[0.0,5.4],"From one foot to the other, through the gap."],
	"heels":["Heel to heel",4,"front",.09,[.9,3.4],[1.6,6.6],"Back off the heel, forward off the other foot."],
	"elastico":["Elastico",5,"side",.17,[.8,3.0],[0.0,4.8],"Out with the outside, back with the inside, in one touch."],
	"reverse":["Reverse elastico",5,"side",.17,[.8,3.0],[0.0,4.8],"In with the inside, out with the outside, in one touch."],
	"mcgeady":["McGeady spin",5,"turn",.15,[.6,2.8],[0.0,3.2],"Spin one way with the sole and leave the other way."],
	"sombrero":["Sombrero flick",5,"over",.10,[1.1,3.0],[0.0,3.2],"Scoop it over their head and run around."],
	"rainbow":["Rainbow flick",5,"over",.12,[1.4,3.8],[.8,4.6],"Up the back of the leg and over everybody."]}
const ORDER := ["feint","roll","stepover","drag","nutmeg","double","cruyff","roulette","stopgo","chop","croqueta","heels","elastico","reverse","mcgeady","sombrero","rainbow"]

# ball: time, x, f, height above the grass, "fly" when it falls freely until here.
# l and r, the feet: "down" from, until, x, f, turned out by degrees
#                    "air" at, x, f, height
#                    "on" sole on top of the ball, "in" and "out" side of the foot, "toe",
#                    "heel": at, and the way they push the ball in degrees (0 ahead, 90 right)
# yaw: time and degrees to the right. body: time, lean right, lean forward, lower, shoulders.
# pace: time, share of the speed on entry, metres per second on top ahead and to the right.
const PLAN := {
	"feint":{"span":.56,"ball":[[0,.06,.48],[.16,.02,.48],[.28,.02,.44],[.56,.40,.72]],
		"l":[["air",.08,-.24,.18,.09],["down",.15,.33,-.36,.24,-12],["air",.46,-.06,.16,.10]],
		"r":[["down",0,.06,.14,.02,6],["air",.16,.12,.00,.09],["out",.28,72],["down",.43,.56,.44,.26,14]],
		"body":[[0,0,0,0,0],[.16,-.30,.10,.10,-.30],[.30,.12,.14,.06,.24],[.56,.06,.08,0,0]],
		"pace":[[0,1,0,0],[.16,.8,0,-.9],[.28,.82,0,1.5],[.56,1.05,0,2.9]]},
	"roll":{"span":.52,"ball":[[0,-.04,.46],[.10,-.09,.44],[.22,.06,.43],[.35,.25,.43],[.52,.16,.56]],
		"l":[["on",.10],["on",.22],["on",.35],["down",.47,.52,.10,.30,0]],
		"r":[["down",0,.10,.17,.12,8],["air",.20,.30,.18,.09],["down",.29,.46,.46,.24,8]],
		"body":[[0,0,0,0,0],[.12,-.12,.06,.06,-.16],[.34,.13,.08,.06,.14],[.52,.04,.05,0,0]],
		"pace":[[0,.9,0,.4],[.10,.60,0,2.3],[.36,.62,0,2.7],[.52,.95,0,1.8]]},
	"stepover":{"span":.58,"ball":[[0,.04,.50],[.22,.02,.47],[.38,.04,.42],[.58,.36,.72]],
		"l":[["air",.07,.07,.33,.19],["air",.14,.05,.66,.23],["air",.21,-.22,.61,.15],["down",.29,.45,-.34,.28,-10],["air",.53,-.08,.20,.09]],
		"r":[["down",0,.25,.16,.26,6],["out",.38,74],["down",.50,.58,.44,.30,14]],
		"body":[[0,0,0,0,0],[.20,-.26,.12,.09,-.32],[.32,-.20,.13,.09,-.12],[.44,.15,.12,.05,.24],[.58,.06,.08,0,0]],
		"pace":[[0,1,0,0],[.20,.85,0,-.5],[.36,.85,0,.9],[.58,1.06,0,2.7]]},
	"double":{"span":.88,"ball":[[0,.02,.50],[.25,.00,.48],[.55,.00,.45],[.70,.02,.42],[.88,.36,.72]],
		"r":[["air",.07,-.07,.33,.19],["air",.14,-.05,.66,.23],["air",.21,.22,.61,.15],["down",.29,.52,.32,.34,10],["out",.70,74],["down",.82,.88,.44,.30,14]],
		"l":[["down",0,.24,-.16,.28,-6],["air",.37,.07,.34,.19],["air",.44,.05,.66,.23],["air",.51,-.22,.61,.15],["down",.59,.76,-.34,.28,-10],["air",.84,-.08,.20,.09]],
		"body":[[0,0,0,0,0],[.20,.24,.12,.08,.30],[.36,.10,.13,.09,0],[.50,-.27,.13,.10,-.32],[.62,-.20,.13,.09,-.12],[.74,.15,.12,.05,.24],[.88,.06,.08,0,0]],
		"pace":[[0,1,0,0],[.20,.82,0,.5],[.46,.74,0,-.7],[.66,.80,0,.9],[.88,1.06,0,2.9]]},
	"drag":{"span":.76,"ball":[[0,.08,.48],[.15,.08,.42],[.28,.08,.20],[.40,.06,-.04],[.54,.02,-.24],[.76,.00,-.60]],
		"r":[["on",.15],["on",.28],["on",.40],["down",.53,.72,-.12,-.10,0]],
		"l":[["down",.02,.42,-.14,.08,0],["air",.52,.10,-.12,.10],["down",.62,.76,.14,-.36,0]],
		"yaw":[[0,0],[.20,10],[.62,180],[.76,180]],
		"body":[[0,0,0,0,0],[.16,0,-.08,.05,0],[.40,.10,.16,.10,.30],[.62,.05,.16,.05,.10],[.76,0,.08,0,0]],
		"pace":[[0,.9,0,0],[.16,.12,0,0],[.38,0,-.5,0],[.76,0,-3.6,.2]]},
	"nutmeg":{"span":.46,"ball":[[0,.06,.50],[.13,.04,.46],[.46,-.40,1.30]],
		"r":[["air",.06,.10,-.06,.10],["toe",.13,0],["down",.27,.38,.18,.22,6]],
		"l":[["down",0,.14,-.13,.18,0],["air",.27,-.04,.06,.10],["down",.38,.46,.04,.34,0]],
		"body":[[0,0,0,0,0],[.14,-.12,.10,.07,-.20],[.30,.18,.16,.05,.10],[.46,.06,.14,0,0]],
		"pace":[[0,1,0,0],[.14,.95,0,.3],[.28,.95,.4,2.8],[.46,1.05,.8,1.9]]},
	"cruyff":{"span":.68,"ball":[[0,-.04,.50],[.31,-.04,.46],[.42,.16,.20],[.68,.52,-.10]],
		"r":[["air",.08,.20,.26,.10],["down",.15,.47,.25,.48,20],["air",.56,.34,.10,.10],["down",.64,.68,.42,-.30,0]],
		"l":[["air",.15,-.20,-.16,.24],["air",.25,-.13,.62,.14],["in",.31,140],["in",.42,130],["down",.55,.66,.24,.14,0]],
		"yaw":[[0,0],[.30,8],[.68,125]],
		"body":[[0,0,0,0,0],[.16,-.08,-.08,.04,.30],[.30,.08,.16,.10,-.20],[.50,.16,.16,.08,.20],[.68,.05,.10,0,0]],
		"pace":[[0,.9,0,0],[.15,.28,0,0],[.32,.12,0,.3],[.46,0,-.7,1.7],[.68,0,-2.2,3.1]]},
	"roulette":{"span":.92,"ball":[[0,-.03,.50],[.14,-.04,.45],[.24,-.02,.24],[.35,.00,.04],[.50,.00,-.02],[.62,.04,.20],[.74,.10,.44],[.92,.14,.62]],
		"l":[["on",.14],["on",.24],["on",.35],["down",.47,.66,.16,-.16,0],["air",.78,.04,.10,.10],["down",.88,.92,-.12,.26,0]],
		"r":[["down",0,.36,.15,.12,0],["on",.50],["on",.62],["on",.74],["down",.85,.92,.16,.20,0]],
		"yaw":[[0,0],[.14,15],[.47,185],[.76,345],[.92,360]],
		"body":[[0,0,0,0,0],[.15,0,-.06,.06,0],[.40,.12,.12,.10,.30],[.62,.12,.12,.09,.20],[.92,.03,.06,0,0]],
		"pace":[[0,.9,0,0],[.15,.55,.2,.3],[.50,.55,.5,1.4],[.92,.95,.6,1.0]]},
	"stopgo":{"span":.82,"ball":[[0,.08,.52],[.15,.07,.40],[.46,.07,.40],[.57,.07,.44],[.82,.06,.98]],
		"r":[["on",.15],["on",.46],["toe",.57,0],["down",.69,.82,.12,.36,0]],
		"l":[["air",.06,-.13,.24,.08],["down",.13,.62,-.15,.10,0],["air",.74,-.10,.10,.10]],
		"body":[[0,0,0,0,0],[.18,0,-.16,.07,.10],[.42,0,-.04,.05,0],[.60,0,.26,.08,-.10],[.82,0,.16,0,0]],
		"pace":[[0,.9,0,0],[.17,.10,0,0],[.46,.05,.1,0],[.60,.45,1.5,0],[.82,1.05,1.4,0]]},
	"chop":{"span":.52,"ball":[[0,.00,.50],[.18,-.02,.14],[.26,-.02,.00],[.52,.52,.08]],
		"r":[["air",.08,.16,.24,.09],["down",.14,.36,.20,.36,24],["air",.46,.34,.12,.10]],
		"l":[["air",.13,-.15,-.26,.18],["in",.26,96],["down",.41,.50,.28,.10,0]],
		"yaw":[[0,0],[.20,8],[.52,92]],
		"body":[[0,0,0,0,0],[.15,-.08,-.12,.02,.24],[.28,.16,.06,.10,-.20],[.52,.10,.12,0,0]],
		"pace":[[0,.95,0,0],[.18,.52,0,0],[.32,.16,0,2.2],[.52,.04,0,4.9]]},
	"croqueta":{"span":.48,"ball":[[0,-.13,.46],[.10,-.18,.44],[.30,.20,.42],[.48,.12,.70]],
		"l":[["in",.10,90],["air",.18,-.10,.36,.08],["down",.27,.42,-.10,.22,0]],
		"r":[["down",0,.14,.15,.14,6],["air",.22,.38,.32,.07],["in",.30,-50],["down",.42,.48,.20,.32,0]],
		"body":[[0,0,0,0,0],[.12,-.10,.10,.08,-.14],[.28,.16,.12,.08,.14],[.48,.03,.10,0,0]],
		"pace":[[0,1,0,.3],[.10,.86,0,2.6],[.32,.92,0,2.6],[.48,1.10,.3,.8]]},
	"heels":{"span":.58,"ball":[[0,.05,.44],[.14,.07,.32],[.28,-.06,-.02],[.58,-.02,.92]],
		"r":[["air",.08,.12,.62,.11],["heel",.14,195],["down",.25,.42,.15,.18,0]],
		"l":[["down",0,.15,-.12,.10,0],["air",.22,-.12,-.26,.08],["in",.28,4],["down",.44,.56,-.10,.30,0]],
		"body":[[0,0,0,0,0],[.14,0,.02,.06,.14],[.30,0,.22,.08,-.16],[.58,0,.18,0,0]],
		"pace":[[0,1,0,0],[.20,.82,0,0],[.36,.95,.8,0],[.58,1.06,1.5,0]]},
	"elastico":{"span":.50,"ball":[[0,-.06,.48],[.08,-.10,.47],[.18,-.27,.50],[.27,-.22,.50],[.50,.36,.70]],
		"l":[["out",.08,-95],["out",.18,-95],["air",.225,-.30,.44,.13],["in",.27,82],["down",.41,.50,.02,.26,0]],
		"r":[["down",0,.24,.15,.26,6],["air",.32,.30,.10,.10],["down",.42,.50,.48,.30,12]],
		"body":[[0,0,0,0,0],[.17,-.32,.12,.11,-.34],[.28,.06,.14,.08,.10],[.50,.08,.10,0,0]],
		"pace":[[0,1,0,0],[.17,.88,0,-1.3],[.28,.88,0,1.3],[.50,1.08,0,3.2]]},
	"reverse":{"span":.50,"ball":[[0,.08,.48],[.08,.06,.47],[.18,-.11,.50],[.27,-.05,.49],[.50,.38,.72]],
		"r":[["in",.08,-95],["in",.18,-95],["air",.225,-.04,.44,.13],["out",.27,78],["down",.41,.50,.46,.30,12]],
		"l":[["down",0,.24,-.16,.26,-4],["air",.32,-.14,.08,.10],["down",.42,.50,-.06,.30,0]],
		"body":[[0,0,0,0,0],[.17,-.30,.12,.11,-.34],[.28,.08,.14,.08,.12],[.50,.08,.10,0,0]],
		"pace":[[0,1,0,0],[.17,.88,0,-1.3],[.28,.88,0,1.3],[.50,1.08,0,3.2]]},
	"mcgeady":{"span":.80,"ball":[[0,.06,.48],[.14,.06,.42],[.26,.05,.20],[.37,.03,.02],[.51,.05,-.02],[.80,.60,.02]],
		"r":[["on",.14],["on",.26],["on",.37],["down",.48,.70,-.10,.16,0]],
		"l":[["down",0,.38,-.14,.10,0],["air",.45,-.14,-.18,.10],["in",.51,90],["down",.66,.78,.36,-.10,0]],
		"yaw":[[0,0],[.14,-15],[.48,-190],[.80,-270]],
		"body":[[0,0,0,0,0],[.16,0,-.08,.06,0],[.40,-.10,.12,.10,-.30],[.60,.06,.16,.07,-.20],[.80,.04,.10,0,0]],
		"pace":[[0,.85,0,0],[.18,.18,0,0],[.50,0,0,1.0],[.80,0,0,3.9]]},
	"sombrero":{"span":.60,"ball":[[0,.05,.48],[.20,.06,.42],[.25,.06,.46,.12],[1.42,-.22,.80,0,"fly"]],
		"r":[["air",.10,.07,.00,.05],["toe",.20,0],["air",.31,.09,.60,.44],["down",.46,.58,.17,.20,0]],
		"l":[["down",0,.36,-.13,.20,0],["air",.52,-.10,.10,.10]],
		"body":[[0,0,0,0,0],[.20,-.05,-.10,.05,0],[.32,-.05,-.20,.02,.10],[.60,.06,.08,0,0]],
		"pace":[[0,.8,0,0],[.22,.40,0,0],[.50,.80,1.3,2.0],[.95,.95,2.0,0],[1.42,1,1.8,-1.7]]},
	"rainbow":{"span":.74,"ball":[[0,.05,.46],[.14,.02,.18],[.22,.00,-.02],[.32,-.02,-.16,.20],[.41,-.06,-.22,.44],[1.60,.02,.95,0,"fly"]],
		"l":[["air",.08,-.10,.44,.10],["down",.15,.32,-.09,.36,0],["air",.41,-.07,-.12,.40],["down",.60,.72,-.12,.28,0]],
		"r":[["air",.10,.07,-.12,.06],["in",.20,0],["air",.32,.02,-.32,.22],["down",.42,.60,.14,.10,0]],
		"body":[[0,0,0,0,0],[.18,0,.10,.06,0],[.38,0,.42,.10,0],[.56,0,.10,.02,0],[.74,0,.05,0,0]],
		"pace":[[0,.9,0,0],[.30,.78,0,0],[.74,.9,1.0,0],[1.60,1.0,1.4,0]]}}

const ABOUT := {"name":0,"stars":1,"kind":2,"sell":3,"near":4,"speed":5,"words":6}
static func about(id: String, what: String): return LIST[id][ABOUT[what]]

static func span(id: String) -> float: return PLAN[id].span
## Until when the ball follows the table. Flicks are in the air for longer than the body acts.
static func rolls(id: String) -> float: return PLAN[id].ball[-1][0]
## When the opponent has to decide, just before the ball goes the other way.
static func turning_point(id: String) -> float: return {"feint":.20,"roll":.12,"stepover":.30,"double":.60,"drag":.20,"nutmeg":.13,"cruyff":.28,"roulette":.30,"stopgo":.30,"chop":.22,"croqueta":.10,"heels":.20,"elastico":.20,"reverse":.20,"mcgeady":.36,"sombrero":.22,"rainbow":.40}[id]

# ---- reading the tables ----

static func _between(rows: Array, t: float) -> Array:
	var last := rows.size()-1
	if t <= rows[0][0]: return [rows[0],rows[0],0.0]
	for k in last: if t < rows[k+1][0]: return [rows[k],rows[k+1],(t-rows[k][0])/(rows[k+1][0]-rows[k][0])]
	return [rows[last],rows[last],0.0]

## The middle of the ball, from the feet of the player: x right, y up, z behind.
static func ball(id: String, side: float, t: float) -> Vector3:
	var it := _between(PLAN[id].ball,t)
	var a: Array = it[0]
	var b: Array = it[1]
	var s: float = it[2]
	var from: float = a[3] if a.size() > 3 else 0.0
	var to: float = b[3] if b.size() > 3 else 0.0
	var y := lerpf(from,to,s)
	if b.size() > 4 and s > 0:
		var long: float = b[0]-a[0]
		y += .5*9.81*long*long*s*(1-s)
	return Vector3(lerpf(a[1],b[1],s)*side,y+RADIUS,-lerpf(a[2],b[2],s))

## How far the body has turned, as an angle around the vertical axis.
static func yaw(id: String, side: float, t: float) -> float:
	if not PLAN[id].has("yaw"): return 0.0
	var it := _between(PLAN[id].yaw,t)
	return -deg_to_rad(lerpf(it[0][1],it[1][1],it[2]))*side

## The turn at the very end, without full circles.
static func leaves(id: String, side: float) -> float:
	var rows: Array = PLAN[id].pace
	var end: Array = rows[-1]
	return -atan2(end[3]*side,3.6*end[1]+end[2])

## Metres per second, x right and z behind, for somebody who came with `entry`.
static func pace(id: String, side: float, t: float, entry: float) -> Vector3:
	var it := _between(PLAN[id].pace,t)
	var a: Array = it[0]
	var b: Array = it[1]
	var s: float = it[2]
	return Vector3(lerpf(a[3],b[3],s)*side,0,-(entry*lerpf(a[1],b[1],s)+lerpf(a[2],b[2],s)))

## Lean to the right, lean forward, lower by, shoulders to the right.
static func body(id: String, side: float, t: float) -> Vector4:
	var it := _between(PLAN[id].body,t)
	var a: Array = it[0]
	var b: Array = it[1]
	var s := smoothstep(0,1,it[2])
	return Vector4(lerpf(a[1],b[1],s)*side,lerpf(a[2],b[2],s),lerpf(a[3],b[3],s),lerpf(a[4],b[4],s)*side)

# ---- the feet ----
static var _feet := {}

## The stations of one foot, 0 left and 1 right: {at, until, place, turn, pitch, firm, stands}.
static func foot(id: String, side: float, which: int) -> Array:
	var key := "%s%d%d"%[id,int(side),which]
	if _feet.has(key): return _feet[key]
	var out := []
	var rows: Array = PLAN[id]["r" if (which == 1) == (side > 0) else "l"]
	for row in rows:
		var kind: String = row[0]
		var at: float = row[1]
		var key_of := {"at":at,"until":at,"turn":0.0,"pitch":0.0,"firm":1.0,"stands":false,"plays":kind not in ["down","air"]}
		if kind == "down":
			key_of.until = row[2]
			key_of.place = Vector3(row[3]*side,0,-row[4])
			key_of.turn = -deg_to_rad(row[5])*side
			key_of.stands = true
		elif kind == "air":
			key_of.place = Vector3(row[2]*side,row[4],-row[3])
			key_of.pitch = -.30
			key_of.firm = .55
		else:
			var it := ball(id,side,at)
			it.y -= RADIUS
			if kind == "on":
				# The ball of the foot is on top, the ankle a hand behind it.
				key_of.place = it+Vector3(0,SOLE-.012,0)
				key_of.behind = .115
				key_of.pitch = .10
			else:
				var angle: float = deg_to_rad(row[2])*side
				var way := Vector3(sin(angle),0,-cos(angle))
				match kind:
					"in","out":
						key_of.place = it-way*EDGE+Vector3(0,.025,0)
						key_of.behind = .055
						key_of.pitch = -.10
					"toe":
						key_of.place = it-way*.255+Vector3(0,.012,0)
						key_of.pitch = -.08
					"heel":
						key_of.place = it-way*.175+Vector3(0,.035,0)
						key_of.pitch = .12
		out.append(key_of)
	_feet[key] = out
	return out
