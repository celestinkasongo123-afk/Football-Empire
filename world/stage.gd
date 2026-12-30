extends Node3D
## One place of a scene with the people in it. It knows who sits where, what somebody does
## while they speak, who looks at whom, and asks the director for the camera.

const FilmSet = preload("res://world/film_set.gd")
const Actor = preload("res://world/actor.gd")
const Cast = preload("res://world/cast.gd")
const Director = preload("res://world/director.gd")
const Props = preload("res://world/props.gd")
# Word in the script: legs when standing, legs when sitting, trunk and arms, heart, energy, what an arm holds.
const MOODS := {
	"":["listen","sit","talk",.12,.50,""],"calm":["listen","sit","calm",.08,.42,""],"warm":["listen","sit","calm",.55,.48,""],"smile":["listen","sit","talk",.75,.52,""],"lively":["lively","sit","lively",.45,.80,""],"open":["open","sit","open",.30,.75,""],
	"proud":["hip","sit","talk",.60,.60,""],"sad":["listen","lean","calm",-.45,.30,""],"worry":["listen","lean","calm",-.40,.40,""],"tired":["listen","lean","calm",-.20,.30,""],"cold":["hip","lounge","calm",-.35,.40,""],"angry":["angry","lean","angry",-.95,.95,""],"scold":["scold","upright","scold",-.70,.85,""],"whisper":["whisper","lean","whisper",.05,.50,""],
	"laugh":["lively","sit","lively",1.0,.62,""],"roar":["laugh","sit","laugh",1.0,.80,""],"shrug":["shrug","sit","shrug",.10,.80,""],"point":["point","upright","point",.10,.80,""],"wave":["wave","upright","wave",.70,.90,""],"drink":["drink","sit","drink",.20,.70,"cup"],"phone":["listen","sit","",.05,.40,"phone"],"fold":["listen","lounge","",-.05,.30,"fold"],"hip":["hip","sit","",.10,.30,""],"hug":["listen","sit","",.55,.40,"hug"],
	"chin":["grace","chin","",.0,.30,""],"lean":["listen","lean","calm",.05,.45,""],"back":["listen","lounge","calm",.25,.45,""],"desk":["listen","desk","calm",.05,.50,"table"],"stretch":["stretch","sit","stretch",.20,.80,""],"still":["listen","upright","",.0,.20,""],"glad":["lively","lean","open",1.0,.85,""]}
const PAIRS := {"shake":["shake.a","shake.b"],"comfort":["comfort.a","comfort.b"],"shoulder":["shoulder.a","shoulder.b"],"kneel":["kneel.a","kneel.b"]}
const CROWDS := {"dressing":["c","d","b"],"tunnel":["b","c","d"],"bus":["b","c","d"],"gym":["b"],"lounge":["c","d","e"],"video":["b","c","d"],"press":["c","d","e","f","g","h"],"restaurant":["d","e"],"classroom":["b","c","d","e","f","g","h","i"],"airport":["c","d","e","f"],"barber":["c"]}

var view := Camera3D.new()
var place: Node3D
var director := Director.new()
var people := {}		# id to actor
var homes := {}			# id to mark
var where := ""
var speaker := ""
var beat := 0
var clock := 0.0
var level := 0.0		# loudness of the voice, 0 to 1
var runner := ""		# somebody walks or runs and the camera goes along
var pace := 0.0
var joy_at := -1.0		# seconds until everybody jumps for joy
var kids := []
var ball: Node3D
var focus := 3.0
var held_on := ""		# whose head the camera keeps in the frame
var head_at := Vector3.ZERO
var grip := 0.0
var career

## script: where (name, or name/up for people who stand), cast ("you coach@b family"), extras, night.
func open(c, script: Dictionary, kit: Dictionary, colours: Array) -> void:
	career = c
	where = script.at.get_slice("/",0)
	var raised: bool = script.at.ends_with("/up")
	place = FilmSet.new()
	add_child(place)
	place.build(where,_deep(colours[0],colours[1]),colours[1] if colours[1].get_luminance() < .95 else Color("eceef2"))
	add_child(view)
	view.near = .06
	view.far = 240.0
	view.current = true
	view.cull_mask = 0xFFFFF & ~(1 << 19)
	view.environment = _air(script)
	var free := ["you","a","b","c","d","e","f","g","h"]
	if script.get("cast","").strip_edges() != "":
		# Seats that are named in the script are taken before anybody chooses one.
		var taken := []
		for word in script.cast.split(" ",false): if "@" in word: taken.append(word.get_slice("@",1))
		for word in script.cast.split(" ",false):
			var id: String = word.get_slice("@",0)
			var wear := ""
			if ":" in id:
				wear = id.get_slice(":",1)
				id = id.get_slice(":",0)
			var spot: String = word.get_slice("@",1) if "@" in word else "you" if id == "you" else ""
			if spot == "": for name in free: if name != "you" and name not in taken and place.marks.has(name):
				spot = name
				break
			free.erase(spot)
			if raised and place.marks.has("up."+spot): spot = "up."+spot
			if place.marks.has(spot): _enter(id,Cast.dress(c,id,where,kit,wear),place.marks[spot])
	if script.get("extras",true) and CROWDS.has(where):
		var n := 0
		for name in CROWDS[where]:
			if name not in free or not place.marks.has(name): continue
			n += 1
			_enter("x%d"%n,Cast.extra(c,n,where,kit),place.marks[name])
	director.enter(place)
	for id in people:
		var p = people[id]
		if p.seat >= 0:
			# Is there a table over the knees?
			var knees: Vector3 = p.position+ahead(id)*.48
			for tree in director.trees: if not tree.intersect_segment(knees+Vector3(0,1.05,0),knees+Vector3(0,p.seat+.10,0)).is_empty(): p.table = true
		p.play(MOODS[""][0] if p.seat < 0 else ["sit","lean","lounge","upright"][absi(hash([id,where]))%4])
	for i in 6: _act(.08)

## Colours too pale for a wall give way to the other colour of the club.
static func _deep(one: Color, two: Color) -> Color: return one if one.get_luminance() < .62 else two if two.get_luminance() < .62 else Color("2a4a86")

func _enter(id: String, look: Dictionary, mark: Array) -> void:
	var p = Actor.new()
	add_child(p)
	p.cinematic = true
	p.dice.seed = hash([id,where])
	p.dice_side = p.dice.randf()*TAU
	p.frame_ = look.frame
	var who: Dictionary = look.profile
	p.setup(0,int(who.get("number",0)),int(who.get("skin",0)) if who.has("skin") else -1,int(who.get("cut",0)) if who.has("cut") else -1,int(who.get("boots",0)) if who.has("skin") else -1,who,who.get("position","") == "GK" and not who.has("civil") and not who.kit.has("suit"))
	p.scale = Vector3.ONE*float(look.size)
	p.position = Vector3(mark[0],mark[1],mark[2])
	p.rotation.y = mark[3]
	p.seat = mark[4]
	p.last_position = p.position
	p.last_yaw = p.rotation.y
	p.watch = 0.0
	people[id] = p
	homes[id] = mark

func _air(script: Dictionary) -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("08090d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var plan: Dictionary = FilmSet.OUTDOORS.get(where,{})
	env.ambient_light_color = Color(plan.get("sky","c8d0e0")).lerp(Color.WHITE,.25)
	env.ambient_light_energy = plan.get("ambient",.40)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 2.6 if plan.is_empty() else 1.9
	env.tonemap_exposure = 1.0
	env.glow_enabled = true
	env.glow_intensity = .42
	env.glow_bloom = .015
	env.glow_hdr_threshold = 1.08
	if script.get("dark",false):
		place.dim(.45,Color("a8b8e0"))
		env.ambient_light_energy *= .7
	return env

func eye(id: String) -> Vector3:
	var p = people[id]
	return p.head.global_position+p.head.global_basis.orthonormalized()*Vector3(0,.068,-.07)*p.scale.y if p.is_inside_tree() else p.position+Vector3(0,1.6,0)

func ahead(id: String) -> Vector3: return -people[id].global_basis.orthonormalized().z

## The next line. row: who, do (moods and a shot), cam, act, to. long: seconds.
func line(row: Dictionary, long: float) -> void:
	speaker = row.get("who","")
	if speaker != "" and not people.has(speaker): speaker = ""
	var words: Array = Array(row.get("do","").split(",",false))
	var kind := ""
	var mood := ""
	for word in words:
		if Director.Kinds.has(word): kind = word
		elif MOODS.has(word): mood = word
	if row.has("act"): _pair(row.act)
	for id in people:
		var p = people[id]
		if id in kids: continue
		p.speaking = id == speaker
		var plan: Array = MOODS[mood if id == speaker else ""]
		var seated: bool = p.seat >= 0
		if id == speaker:
			p.energy = plan[4]
			p.heart = plan[3]
			p.carry = plan[5]
			p.bowed = .14 if mood in ["sad","worry","tired"] else 0.0
			if seated: p.play(plan[1],plan[2])
			elif plan[2] != "" and plan[0] == "listen": p.play("listen",plan[2])
			else: p.play(plan[0])
			_hold(p,plan[5])
		elif not row.has("act"):
			if not id.begins_with("x"):
				p.heart = lerpf(p.heart,.30 if mood in ["smile","laugh","glad","warm"] else -.12 if mood in ["angry","scold","sad"] else .10,.7)
				if p.carry != "" and p.carry not in ["fold"]:
					p.carry = ""
					_hold(p,"")
				p.bowed = 0.0
			p.play(p.lower.get("family","") if seated and p.lower.get("family","") in ["sit","lean","lounge","upright","worry","chin"] else "sit" if seated else ["listen","hip","grace"][absi(hash([id,where]))%3])
	_look(row)
	# A cut hides how somebody got into the next position.
	if runner == "": for i in 11: _act(.09)
	_look(row)
	_frame(row,kind,long)
	beat += 1

func _look(row: Dictionary) -> void:
	var main: Array = people.keys().filter(func(id): return not id.begins_with("x") and id not in kids)
	var target := speaker
	if target == "" and main.size(): target = main[0]
	var to: String = row.get("to","")
	if to == "" or not people.has(to):
		to = ""
		for id in main: if id != target and (id == "you" or to == ""): to = id
	for id in people:
		var p = people[id]
		if id == target: p.eyes = eye(to) if to != "" else p.position+ahead(id)*4.0+Vector3(0,1.5,0)
		elif speaker != "" or main.size() > 1: p.eyes = eye(target)
		else: p.eyes = p.position+ahead(id)*4.0+Vector3(0,1.3,0)

func _frame(row: Dictionary, kind: String, long: float) -> void:
	if runner != "": return
	var main: Array = people.keys().filter(func(id): return not id.begins_with("x") and id not in kids)
	if main.is_empty(): return
	var target: String = speaker if speaker != "" else "you" if people.has("you") else main[0]
	if row.has("on") and people.has(row.on): target = row.on
	var them := ""
	for id in main: if id != target and (them == "" or id == "you"): them = id
	var eyes := main.map(func(id): return eye(id))
	var there: Vector3 = eye(them) if them != "" else eye(target)+ahead(target)*1.6
	var shot: Dictionary = director.plan(kind,eye(target),there,eyes,beat,long,ahead(target) if main.size() == 1 else (ahead(target)*1.2+(ahead(them) if them != "" else Vector3.ZERO)).normalized())
	held_on = target
	head_at = eye(target)
	grip = {"face":1.0,"close":.9,"over":.7,"react":.8,"low":.5}.get(shot.kind,.25)
	if row.has("ask"):
		# The answers need room below the face.
		if shot.kind in ["over","face","wide","two","group"]: shot = director.plan("close",eye(target),there,eyes,beat,long,ahead(target))
		shot.at = shot.at-Vector3(0,.20,0)
		shot.fov += 4.0
	focus = 0.0

func _pair(act: String) -> void:
	var part := act.split(" ",false)
	if part.size() < 3 or not PAIRS.has(part[0]) or not people.has(part[1]) or not people.has(part[2]): return
	var a = people[part[1]]
	var b = people[part[2]]
	var middle: Vector3 = a.position.lerp(b.position,.5)
	var way: Vector3 = b.position-a.position
	var yaw := atan2(-way.x,-way.z)
	for k in 2:
		var p = [a,b][k]
		p.seat = -1.0
		p.position = middle
		p.rotation.y = yaw
		p.last_position = middle
		p.last_yaw = yaw
		p.scale = Vector3.ONE*p.scale.x
		p.carry = ""
		_hold(p,"")
		p.bowed = 0.0
		p.play(PAIRS[part[0]][k])
		p.heart = .55
	a.eyes = eye(part[2])
	b.eyes = eye(part[1])

func _hold(p, what: String) -> void:
	match what:
		"phone":
			var phone := Props.box(Vector3(.072,.148,.009),Color("14161b"),.25)
			phone.rotation = Vector3(.2,.5,.1)
			p.give(phone,Vector3(-.01,-.345,-.055))
		"cup":
			var cup := MeshInstance3D.new()
			var mesh := CylinderMesh.new()
			mesh.top_radius = .036
			mesh.bottom_radius = .030
			mesh.height = .095
			cup.mesh = mesh
			cup.material_override = Props.plain(Color("f0f1f3"),.4)
			p.give(cup,Vector3(0,-.335,-.07))
		_: if is_instance_valid(p.held): p.give(null)

# ---- movement ----

## Somebody walks or runs along a line while the camera goes with them.
func go(id: String, speed: float) -> void:
	runner = id if people.has(id) else ""
	pace = speed
	for other in people: if other.begins_with("x") or other == id: people[other].walk = speed

## Children of a small pitch, all in the shirt of the player.
func play_ball(kit: Dictionary, shirt: int, surname: String) -> void:
	ball = preload("res://world/ball.gd").new()
	add_child(ball)
	for i in 5:
		var id := "kid%d"%i
		_enter(id,{"frame":.86,"size":.64+.05*(i%3),"profile":{"id":50010+i*37,"name":surname,"number":shirt,"shirt":shirt,"age":12,"position":"CM","height_cm":172,"weight_kg":58,"kit":kit}},[0,0,-4,0,-1])
		kids.append(id)

func _run_kids(dt: float) -> void:
	var t := clock*.62
	var way := func(s: float) -> Vector3: return Vector3(sin(s)*3.0,0,-4.6+sin(s*2.0+.6)*1.7)
	var lead: Vector3 = way.call(t)
	ball.position = Vector3(lead.x,.11,lead.z)
	ball.rotation += Vector3(dt*5,0,dt*3)
	for n in kids.size():
		var p = people[kids[n]]
		var side := Vector3(sin(n*2.1)*.75,0,cos(n*1.7)*.65)*(1.0 if n else .15)
		var at: Vector3 = way.call(t-.30-n*.27)+side
		var before: Vector3 = p.position if clock > .1 else way.call(t-.32-n*.27)+side
		p.last_position = before
		p.position = at
		var going := at-before
		if going.length() > .0005: p.rotation.y = lerp_angle(p.rotation.y,atan2(-going.x,-going.z),1.0 if clock <= .1 else minf(1.0,dt*9))
		p.mirth = .9
		p.animate(clampf(going.length()/maxf(dt,.004)/p.scale.x,0.0,7.0),maxf(dt,.0005),false)

func tick(dt: float, t: float, long: float) -> void:
	clock += dt
	if runner != "":
		var p = people[runner]
		for id in people:
			var q = people[id]
			if q.walk > 0:
				q.last_position = q.position
				q.position += ahead(id)*q.walk*dt
		var from := ahead(runner)
		var side := from.cross(Vector3.UP)
		var f := clampf(t/maxf(long,.1),0,1)
		if where == "tunnel":
			view.position = p.position-from*lerpf(2.3,3.0,f)+side*lerpf(.55,.25,f)+Vector3(0,lerpf(1.35,1.62,f),0)
			view.fov = 46
			view.look_at(p.position+from*3.0+Vector3(0,1.42,0))
		else:
			view.position = p.position+from*lerpf(2.4,.9,f)+side*lerpf(2.6,3.4,f)+Vector3(0,lerpf(.75,1.25,f),0)
			view.fov = 38
			view.look_at(p.position+from*.25+Vector3(0,1.12,0))
		focus = view.position.distance_to(p.position+Vector3(0,1.4,0))
	elif not kids.is_empty() and people.size() == kids.size():
		var f := smoothstep(0,1,clampf(t/maxf(long,.1),0,1))
		view.position = Vector3(lerpf(-3.6,-1.4,f),lerpf(.62,1.05,f),lerpf(-.6,-.2,f))
		view.fov = 40
		view.look_at(Vector3(ball.position.x*.5,.72,-4.6))
		focus = view.position.distance_to(ball.position+Vector3(0,.7,0))
	else:
		if held_on != "" and people.has(held_on) and not director.shot.is_empty() and director.shot.kind != "screen":
			# People move while they talk. The camera goes along, a little late.
			var step := (eye(held_on)-head_at)*(1-exp(-3.2*dt))
			head_at += step
			for key in ["from","to","at","focus"]: director.shot[key] += step*grip
		director.apply(view,t)
		if not director.shot.is_empty(): focus = view.position.distance_to(director.shot.focus)
	if joy_at >= 0 and clock >= joy_at:
		joy_at = -1.0
		for id in people:
			people[id].heart = 1.0
			people[id].energy = 1.0
			people[id].play("sit" if people[id].seat >= 0 else "lively","lively" if id != speaker else "open")
	_act(dt)

func _act(dt: float) -> void:
	for id in people:
		if id in kids: continue
		var p = people[id]
		p.voice = level if id == speaker else 0.0
		p.act(dt)
	if not kids.is_empty(): _run_kids(dt)
