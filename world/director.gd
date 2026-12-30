extends RefCounted
## Finds the camera for a line of dialogue. It knows the shots of television drama: an
## establishing shot, over the shoulder, close, very close, the face of the one who
## listens. It stays on one side of the two people and never films through furniture.

const Kinds := {"wide":44.0,"two":36.0,"over":33.0,"close":29.0,"face":23.0,"react":28.0,"low":36.0,"group":50.0,"long":30.0}
var side := 0.0		# which side of the line between two people the camera has taken
var trees: Array[TriangleMesh] = []
var room := AABB()
var open := false	# outside there are no walls
var noise := FastNoiseLite.new()
var shot := {}
var last := ""

func _init() -> void:
	noise.frequency = .35

## A new place: its furniture and its size.
func enter(place: Node3D) -> void:
	trees = []
	side = 0.0
	last = ""
	room = place.size if "size" in place else AABB(Vector3(-20,0,-20),Vector3(40,10,40))
	open = place.has_meta("open")
	for node in place.get_children():
		if node is MeshInstance3D and node.mesh is ArrayMesh:
			var tree: TriangleMesh = node.mesh.generate_triangle_mesh()
			if tree: trees.append(tree)

func _free(from: Vector3, to: Vector3) -> float:
	# 1 when nothing stands in between, otherwise how far the look gets.
	var best := 1.0
	for tree in trees:
		var hit := tree.intersect_segment(to,from)
		if not hit.is_empty(): best = minf(best,(hit.position as Vector3).distance_to(to)/from.distance_to(to))
	return best

## The same for a whole face, and for people who sit in front of it.
func _seen(from: Vector3, to: Vector3, others: Array) -> float:
	var wide := (to-from).cross(Vector3.UP).normalized()*.13
	var best := minf(_free(from,to),minf(_free(from,to+wide),_free(from,to-wide)))
	var far := from.distance_to(to)
	for e in others:
		var near := Geometry3D.get_closest_point_to_segment(e,from,to)
		var room_: float = near.distance_to(e-Vector3(0,.04,0))
		if near.distance_to(from) < far-.15 and room_ < .24: best = minf(best,.55+room_)
	return best

## A wide picture needs room on both sides: nothing large may stand right beside the lens.
func _roomy(from: Vector3, at: Vector3) -> float:
	var wide := (at-from).cross(Vector3.UP).normalized()*from.distance_to(at)*.42
	return _free(from,at)*.5+_free(from,at+wide)*.25+_free(from,at-wide)*.25

## kind: a name of Kinds or "" to choose. who and them: eye positions. all: everybody's eyes.
## beat: how many lines this place has seen. long: seconds the shot will last.
func plan(kind: String, who: Vector3, them: Vector3, all: Array, beat: int, long: float, forward: Vector3) -> Dictionary:
	if kind == "": kind = _choose(beat,all.size())
	last = kind
	var line := them-who
	line.y = 0
	if line.length() < .2: line = forward
	line = line.normalized()
	var front := (line*.60+forward).normalized()	# where a face can be seen from
	var across := line.cross(Vector3.UP).normalized()
	if side == 0.0:
		# The camera begins where there is more room and where faces can be seen.
		var a := _room(who.lerp(them,.5)+across*2.4)
		var b := _room(who.lerp(them,.5)-across*2.4)
		side = 1.0 if a+across.dot(forward)*3.0 >= b-across.dot(forward)*3.0 else -1.0
	var tries := []
	var at := who+Vector3(0,-.05,0)
	match kind:
		"wide","group":
			var middle := Vector3.ZERO
			for e in all: middle += e
			middle /= maxf(1,all.size())
			var spread := .6
			for e in all: spread = maxf(spread,(e as Vector3).distance_to(middle))
			at = middle+Vector3(0,-.32,0)
			var far := (1.9+spread*1.75)*(1.25 if kind == "group" else 1.0)
			var out := (forward if all.size() == 1 or line.dot(forward) < .35 else across*side)
			for turn in [.35,-.35,.8,-.8,0.0,.55,-.55,1.3,-1.3]: tries.append(middle+out.rotated(Vector3.UP,turn*side)*far+Vector3(0,.18,0))
		"two":
			at = who.lerp(them,.5)+Vector3(0,-.12,0)
			# Side by side they are filmed from the front, face to face from the side.
			var out: Vector3 = forward if absf(line.dot(forward)) < .4 else across*side
			for turn in [.12,-.3,.5,-.6]: tries.append(at+out.rotated(Vector3.UP,turn)*(1.15+who.distance_to(them)*.95)+Vector3(0,.12,0))
		"over":
			# People who sit side by side do not show their faces over a shoulder.
			if who.distance_to(them) > 3.2 or all.size() < 2 or line.dot(forward) < .15: return plan("close",who,them,all,beat,long,forward)
			var back := (them-who)
			back.y = 0
			# Far enough to the side that the shoulder frames the face and does not hide it.
			var gap := maxf(.7,back.length())
			var aside := .43*(.80+gap)/gap
			for s in [1.0,-1.0]: tries.append(them+back.normalized()*.80+across*side*s*aside+Vector3(0,.09,0))
			at += across*side*.10
		"close","react":
			for turn in [.42,-.42,.18,-.18,.75,-.75,0.0,1.1,-1.1]: tries.append(who+front.rotated(Vector3.UP,turn*side)*1.32+Vector3(0,.02,0))
		"face":
			at = who+Vector3(0,.0,0)
			for turn in [.30,-.30,.12,.6,-.6,0.0,.95,-.95]: tries.append(who+front.rotated(Vector3.UP,turn*side)*.86+Vector3(0,.0,0))
		"low":
			for turn in [.35,-.35,.7]: tries.append(who+front.rotated(Vector3.UP,turn*side)*2.1+Vector3(0,-.75,0))
		"long":
			for turn in [.25,-.25,.6,-.6]: tries.append(who+forward.rotated(Vector3.UP,turn)*4.6+Vector3(0,.1,0))
	var from: Vector3 = tries[0]
	var score := -1.0
	var others := all.filter(func(e): return e.distance_to(who) > .05 and (kind != "over" or e.distance_to(them) > .05))
	for spot in tries:
		if not open: spot = _inside(spot)
		var clear := _seen(spot,at,others) if kind not in ["wide","group","two","long"] else _roomy(spot,at)
		if clear > score+.02:
			score = clear
			from = spot if clear >= .99 else at+(spot-at)*maxf(.35,clear*.9)
		if clear >= .99: break
	if not open: from = _inside(from)
	# Slow moves: in, sideways or a breath up.
	var way := (at-from).normalized()
	var drift := Vector3.ZERO
	match (beat+hash(kind))%4:
		0: drift = way*.16
		1: drift = way.cross(Vector3.UP)*side*.12
		2: drift = way*.10+Vector3(0,.03,0)
		3: drift = way.cross(Vector3.UP)*-side*.09
	if kind in ["wide","group","long"]: drift *= 2.6
	shot = {"kind":kind,"from":from,"to":from+drift*clampf(long/4.0,.5,1.6),"at":at,"fov":Kinds[kind],"focus":who if kind not in ["wide","two","group"] else at,"shake":.0045 if kind in ["close","face","react","over"] else .003,"long":long}
	return shot

func _choose(beat: int, many: int) -> String:
	if beat == 0: return "wide"
	if many < 2: return ["close","low","face","close"][beat%4]
	match last:
		"wide","group": return "over"
		"over": return "close" if beat%3 else "over"
		"close": return ["over","face","two","close"][beat%4]
		"face": return "two"
	return "over"

func _room(at: Vector3) -> float: return 9.0 if open else minf(minf(at.x-room.position.x,room.end.x-at.x),minf(at.z-room.position.z,room.end.z-at.z))

## Walls are only seen from inside, but a lens far outside looks odd through windows.
func _inside(at: Vector3) -> Vector3:
	var slack := -.22
	return Vector3(clampf(at.x,room.position.x-slack,room.end.x+slack),clampf(at.y,.35,room.end.y-.25),clampf(at.z,room.position.z-slack,room.end.z+slack))

func apply(view: Camera3D, t: float) -> void:
	if shot.is_empty(): return
	var f := smoothstep(0.0,1.0,clampf(t/maxf(.1,shot.long+.6),0,1))*.6+clampf(t/maxf(.1,shot.long+.6),0,1)*.4
	view.position = (shot.from as Vector3).lerp(shot.to,f)
	var sway: Vector3 = Vector3(noise.get_noise_2d(t*2.2,3.0),noise.get_noise_2d(t*2.0,40.0),0)*float(shot.shake)*2.0
	view.look_at(shot.at)
	view.rotate_object_local(Vector3.RIGHT,sway.x)
	view.rotate_object_local(Vector3.UP,sway.y)
	view.fov = shot.fov
