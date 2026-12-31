extends RefCounted
## Puts the feet and the body of a footballer where a skill move wants them. The tables are
## in moves.gd. A foot on the grass stays where it was put down, whatever the body does.

const Moves := preload("res://world/moves.gd")
const IN := .09	# seconds until the feet have left their stride
const STEP := .10	# a foot that is still in the air when a move begins comes down in this time
const FAR := .58	# further than this from the hips no foot stays on the grass
const OUT := .11	# and until they are back in it

## Starts a move. `yaw` is where the player faced, `side` 1 to the right.
static func begin(p, id: String, side: float, yaw: float) -> void:
	p.action("trick",side)
	p.trick = {"id":id,"side":signf(side),"yaw":yaw,"feet":[{},{}]}

static func turned(p) -> float: return p.trick.yaw+Moves.yaw(p.trick.id,p.trick.side,p.elapsed)

## Trunk, hips and arms, on top of the stride.
static func pose(p, t: float) -> void:
	if p.trick.is_empty(): return
	var now := Moves.body(p.trick.id,p.trick.side,p.elapsed)
	var w := smoothstep(0,.14,t)*(1-smoothstep(.80,1,t))
	p.torso.rotation.z -= now.x*.75
	p.torso.rotation.x -= now.y*.8
	p.torso.rotation.y -= now.w
	p.pelvis.rotation.z -= now.x*.30
	p.pelvis.rotation.y += now.w*.35
	p.pelvis.position.y -= now.z
	p.pelvis.position.x += now.x*.16
	p.pelvis.position.z -= now.y*.10
	# The eyes stay level and look for the ball and the opponent.
	p.head.rotation.x += now.y*.5-.10*w
	p.head.rotation.z += now.x*.7
	p.head.rotation.y += now.w*.6
	# The arm on the outside goes wide for balance.
	for i in 2:
		var side: float = i*2-1
		var wide := clampf(-now.x*side*2.2,-.4,1.0)
		p._aim(i,Vector3(.20+.10*maxf(0,wide),-.17+.09*maxf(0,wide),.03-now.w*side*.20),Vector3(.12+.06*maxf(0,wide),-.09,-.20),w*.72)

## Where a foot belongs now: its place seen from the player, how much that counts, the way
## the sole faces and whether it carries weight. `natural` is where the stride would have it.
static func foot(p, i: int, natural: Vector3) -> Dictionary:
	var plan: Array = Moves.foot(p.trick.id,p.trick.side,i)
	var t: float = p.elapsed
	var mind: Dictionary = p.trick.feet[i]
	var frame := Basis(Vector3.UP,p.trick.yaw)
	var here := Basis(Vector3.UP,p.rotation.y)
	if mind.is_empty():
		mind.from = frame.inverse()*(here*natural)
		mind.pin = -1
		mind.left = {}
		mind.gone = {}
		mind.down = natural.y < .05 and Vector2(natural.x,natural.z).length() < .42	# it stays where it is
	var last := -1
	for k in plan.size(): if t >= plan[k].at: last = k
	var place: Vector3
	var turn := 0.0
	var pitch := 0.0
	var firm := 1.0
	var stands := false
	var now := frame.inverse()*here	# from the way the player faces now to the way at the start
	if last >= 0 and plan[last].stands and t < plan[last].until and not mind.gone.has(last):
		turn = plan[last].turn
		if plan[last].at <= 0 and not mind.down and t < STEP:
			# Still on its way down.
			var s := smoothstep(0,1,t/STEP)
			place = mind.from.lerp(plan[last].place,s)
			place.y += .05*sin(PI*s)
		else:
			if mind.pin != last:
				mind.pin = last
				mind.world = p.position+frame*(mind.from if plan[last].at <= 0 and mind.down else plan[last].place)
			place = frame.inverse()*(mind.world-p.position)
			place.y = 0
			stands = true
			# Faster than planned: it leaves the grass before the leg is torn apart.
			if Vector2(place.x,place.z).length() > FAR and t > plan[last].at+.05: mind.gone[last] = t
		mind.left[last] = place
	elif last == plan.size()-1:
		place = mind.left.get(last,_place(plan[last],now))
		turn = plan[last].turn
	else:
		var a: Dictionary = plan[last] if last >= 0 else {"at":0.0,"until":0.0,"turn":0.0,"pitch":0.0,"firm":.5,"stands":natural.y < .03}
		var b: Dictionary = plan[last+1]
		var from: Vector3 = mind.left.get(last,_place(a,now)) if last >= 0 else mind.from
		var to := _place(b,now)
		var since: float = mind.gone.get(last,a.until)
		var long: float = maxf(.01,b.at-since)
		var s: float = clampf((t-since)/long,0,1)
		# Through a station the foot goes on moving, on the grass it stops.
		var out := Vector3(0,1.3,0) if a.stands else _through(plan,last,now,mind)
		var into := Vector3(0,-.7,0) if b.stands else _through(plan,last+1,now,mind)
		var s2 := s*s
		var s3 := s2*s
		place = from*(2*s3-3*s2+1)+out*long*(s3-2*s2+s)+to*(3*s2-2*s3)+into*long*(s3-s2)
		place.y = maxf(place.y,0)
		turn = lerp_angle(a.turn,b.turn,s)
		pitch = lerpf(a.pitch,b.pitch,s)
		firm = lerpf(a.firm,b.firm,s)
	var end: float = mind.gone.get(plan.size()-1,plan[-1].until)
	var w: float = smoothstep(0,IN,t)*(1-smoothstep(end,end+OUT,t))
	return {"place":here.inverse()*(frame*place),"weight":w,"turn":turn,"pitch":pitch,"firm":firm,"stands":stands}

# Contact is at the middle of the foot, the tables of the match know the ankle.
static func _place(station: Dictionary, now: Basis) -> Vector3:
	return station.place+now*Vector3(0,0,station.behind) if station.has("behind") else station.place

static func _through(plan: Array, k: int, now: Basis, mind: Dictionary) -> Vector3:
	if k < 0: return Vector3.ZERO
	if k+1 >= plan.size(): return Vector3.ZERO
	var before: Vector3 = mind.from if k == 0 else mind.left.get(k-1,_place(plan[k-1],now))
	var early: float = 0.0 if k == 0 else plan[k-1].until
	return ((_place(plan[k+1],now)-before)/maxf(.05,plan[k+1].at-early)).limit_length(6.0)
