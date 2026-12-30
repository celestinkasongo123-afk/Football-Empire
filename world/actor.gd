extends "res://world/athlete.gd"
## A footballer's body that can act: recorded gestures for talking, listening, arguing,
## laughing and sitting, eyes that meet other eyes, and lips that follow a voice.
##
## `play()` chooses what somebody does, `act()` moves them on. Two recordings can run at
## once, one for the legs and one for the upper body, so that a person who sits or walks
## can also talk with their hands. tools/bake_acting.py makes the recordings.

const TAKE := "res://art/athlete/acting.bin"
const FAMILIES := {
	"talk":["talk_a","tell_a","talk_e"],"lively":["talk_b","talk_c","talk_e","talk_a"],"calm":["tell_a","listen_a","talk_d"],"whisper":["whisper","tell_a"],"scold":["scold"],"open":["open","talk_c"],"listen":["listen_a","listen_c","listen_d"],"hip":["listen_b","listen_d"],"grace":["listen_e","listen_a"],
	"angry":["angry_a","angry_b","angry_c"],"point":["point"],"laugh":["laugh_a","laugh_b"],"drink":["drink"],"glass":["glass"],"shrug":["shrug"],"wave":["wave"],"stretch":["stretch"],"bow":["bow"],
	"sit":["sit_cross","sit_up"],"lounge":["sit_cross","sit_side"],"lean":["sit_lean"],"worry":["sit_worry","think"],"chin":["sit_chin","sit_elbow"],"upright":["sit_up"],"sit_talk":["sit_talk","sit_elbow"],"desk":["sit_table"],"bang":["sit_bang"],"rise":["rise"],
	"shake.a":["shake.a"],"shake.b":["shake.b"],"comfort.a":["comfort.a"],"comfort.b":["comfort.b"],"shoulder.a":["shoulder.a"],"shoulder.b":["shoulder.b"],"kneel.a":["kneel.a"],"kneel.b":["kneel.b"]}
const ONCE := ["shrug","wave","bow","rise","stretch","shake.a","shake.b","comfort.a","comfort.b","shoulder.a","shoulder.b","kneel.a","kneel.b"]
const UPRIGHT := ["laugh","bow","stretch","rise","shake.a","shake.b","comfort.a","comfort.b","shoulder.a","shoulder.b","kneel.a","kneel.b","bang"]	# recordings that bend on purpose
const LEGS := [0,3,4,5,8,9,10]
const TRUNK := [1,2,6,7,11,12]
static var film := PackedByteArray()
static var marks := {}
static var fps := 20.0

var lower := {}			# the recording of the whole body, or of the legs
var upper := {}			# the recording of trunk and arms, {} to follow the legs
var seat := -1.0		# height of what somebody sits on, in metres
var walk := 0.0			# metres a second
var eyes := Vector3.INF	# what they look at
var voice := 0.0		# how loud they are right now, 0 to 1
var speaking := false
var heart := 0.0		# -1 sad or angry, 0 calm, 1 happy
var energy := .55		# how large their gestures are
var bowed := 0.0		# how far the head hangs
var bend := 0.0			# towards the listener
var carry := ""			# phone, cup, fold or hip: an arm that keeps doing something
var held: Node3D
var dice := RandomNumberGenerator.new()
var head_yaw := 0.0
var head_pitch := 0.0
var glance_time := 0.0
var glance := Vector2.ZERO
var hold := 0.0
var home := Vector3.ZERO	# where the recording begins, for pairs

static func load_film() -> void:
	if not film.is_empty(): return
	var raw := FileAccess.get_file_as_bytes(TAKE)
	var size := raw.decode_u32(0)
	var head_: Dictionary = JSON.parse_string(raw.slice(4,4+size).get_string_from_utf8())
	marks = head_.clips
	fps = head_.fps
	film = raw.slice(4+size)

static func span(clip: String) -> float: return (int(marks[clip][1])-1)/fps

## family: what they do. top: something else for trunk and arms. at: share of the recording to begin with.
func play(family: String, top := "", at := -1.0) -> void:
	load_film()
	if lower.get("family","") != family or family in ONCE: lower = _begin(lower,family,at)
	if top == "": upper = {} if upper.is_empty() else _begin(upper,"",at)
	elif upper.get("family","") != top or top in ONCE: upper = _begin(upper if not upper.is_empty() else lower,top,at)

func _begin(old: Dictionary, family: String, at: float) -> Dictionary:
	var next := {"family":family,"clip":"","t":0.0,"fade":0.0,"speed":dice.randf_range(.92,1.06)}
	if family != "":
		var list: Array = FAMILIES[family]
		var other := list.filter(func(n): return n != old.get("clip",""))
		next.clip = list[0] if other.is_empty() else other[dice.randi()%other.size()]
		next.t = maxf(0,at)*span(next.clip) if at >= 0 else 0.0 if family in ONCE else dice.randf()*span(next.clip)*.5
	if not old.is_empty() and old.get("clip","") != "":
		next.old = {"clip":old.clip,"t":old.t,"speed":old.speed}
		next.fade = .55
	return next

static func _frame(clip: String, t: float, out: Array[Quaternion]) -> Vector3:
	var row: Array = marks[clip]
	var at := clampf(t*fps,0,int(row[1])-1.001)
	var k := int(at)
	var f := at-k
	var a := (int(row[0])+k)*84
	var b := a+84
	for j in 13:
		var o := 6+j*6
		var p := Vector3(film.decode_s16(a+o),film.decode_s16(a+o+2),film.decode_s16(a+o+4))/32767.0
		var q := Vector3(film.decode_s16(b+o),film.decode_s16(b+o+2),film.decode_s16(b+o+4))/32767.0
		out[j] = Quaternion(p.x,p.y,p.z,sqrt(maxf(0,1-p.length_squared()))).normalized().slerp(Quaternion(q.x,q.y,q.z,sqrt(maxf(0,1-q.length_squared()))).normalized(),f)
	return Vector3(film.decode_s16(a),film.decode_s16(a+2),film.decode_s16(a+4)).lerp(Vector3(film.decode_s16(b),film.decode_s16(b+2),film.decode_s16(b+4)),f)/8192.0

func _sample(take: Dictionary, dt: float, out: Array[Quaternion]) -> Vector3:
	take.t += dt*take.speed
	var long := span(take.clip)
	if take.t > long-.55:
		if take.family in ONCE: take.t = minf(take.t,long)
		else:
			# On to another recording of the same kind.
			var next := _begin(take,take.family,0.0)
			take.merge(next,true)
	var place := _frame(take.clip,take.t,out)
	if take.fade > 0:
		take.fade = maxf(0,take.fade-dt)
		take.old.t += dt*take.old.speed
		var was: Array[Quaternion] = []
		was.resize(13)
		var before := _frame(take.old.clip,take.old.t,was)
		var w := smoothstep(0.0,1.0,take.fade/.55)
		for j in 13: out[j] = out[j].slerp(was[j],w)
		place = place.lerp(before,w)
	return place

## Shoulders and ribs of a narrower or a wider person. 1 is a footballer.
var frame_ := 1.0
func _build() -> void:
	if frame_ == 1.0: return
	var thin := Vector3(frame_,1.0,lerpf(1.0,frame_,.8))
	torso.scale = thin
	head.scale = Vector3.ONE/thin
	for i in 2: shoulders[i].scale = Vector3.ONE/thin

func act(dt: float) -> void:
	dt = clampf(dt,.0005,.1)
	talking = 0.0
	mirth = clampf(heart,0,1)*.62
	animate(walk,dt,false)
	if lower.is_empty(): play("listen")
	var body_turns: Array[Quaternion] = []
	body_turns.resize(13)
	var place := _sample(lower,dt,body_turns)
	var size := body.scale.y
	if walk < .05:
		pelvis.position = place
		for j in 13: pivots[j].quaternion = body_turns[j]
		if lower.family in ["talk","lively","open","angry"]:
			for i in 2: shoulders[i].quaternion = Quaternion(Vector3.BACK,(i*2-1)*.10).slerp(shoulders[i].quaternion,lerpf(.42,1.0,energy))
	elif upper.is_empty():
		for j in TRUNK: pivots[j].quaternion = pivots[j].quaternion.slerp(body_turns[j],.35)
	if not upper.is_empty():
		if upper.clip != "":
			var top: Array[Quaternion] = []
			top.resize(13)
			var _ignored := _sample(upper,dt,top)
			hold = move_toward(hold,1.0,dt*2.4)
			# Somebody who only tells something keeps their hands lower than the actor of the recording.
			for j in TRUNK: pivots[j].quaternion = pivots[j].quaternion.slerp(top[j],hold*((lerpf(.40,.92,energy) if j in [6,11] else .86) if j > 2 else .62))
		elif upper.fade > 0:
			upper.fade = maxf(0,upper.fade-dt)
			var was: Array[Quaternion] = []
			was.resize(13)
			_frame(upper.old.clip,upper.old.t,was)
			hold = move_toward(hold,0.0,dt*2.4)
			for j in TRUNK: pivots[j].quaternion = pivots[j].quaternion.slerp(was[j],hold*.86)
		else:
			upper = {}
			hold = 0.0
	if seat >= 0: _sit_down(size,place)
	if walk < .05 and lower.family not in UPRIGHT:
		# Whoever talks to somebody does not show them the top of their head.
		var tilt := torso.basis.get_euler()
		var under: float = pelvis.basis.get_euler().x
		tilt.x = clampf(tilt.x,(-.34 if seat >= 0 else -.13)-under,(.30 if seat >= 0 else .10)-under)
		tilt.z = clampf(tilt.z,-.14,.14)
		torso.basis = Basis.from_euler(tilt)
	if bend != 0: torso.basis = Basis(Vector3.RIGHT,-bend)*torso.basis
	_arms(dt)
	_look(dt)
	_face(dt)
	_build()
	fist = lerpf(fist,.75 if lower.family == "angry" or carry in ["phone","cup"] else .30,1-exp(-5*dt))
	_finish(0.0)

## The recorded chair and ours differ in height. The hips go where the seat is and the feet stay on the floor.
func _sit_down(size: float, place: Vector3) -> void:
	var hips := pelvis.quaternion
	var feet_at: Array[Vector3] = []
	var soles: Array[Quaternion] = []
	for i in 2:
		var thigh := hips*thighs[i].quaternion
		var shin := thigh*knees[i].quaternion
		feet_at.append(pelvis.position+hips*thighs[i].position+thigh*Vector3(0,-THIGH,0)+shin*Vector3(0,-SHIN,0))
		soles.append(shin*feet[i].quaternion)
	var drop := (seat+.105)/size-pelvis.position.y
	pelvis.position.y += drop
	for i in 2:
		if feet_at[i].y > .24: continue	# a crossed leg hangs from the knee
		var to := feet_at[i]
		# A low seat pushes the feet away, a high one brings them closer.
		to.z -= drop*-.35
		_reach(i,to,soles[i],hips)

func _arms(dt: float) -> void:
	match carry:
		"phone":
			_aim(1,Vector3(.10,-.235,-.115),Vector3(-.085,.245,-.055),1.0)
			head_yaw *= 1-dt
		"cup": _aim(1,Vector3(.07,-.255,-.075),Vector3(-.075,.095,-.235),.9)
		"fold": for i in 2: _aim(i,Vector3(.055,-.225,-.115),Vector3(-.235,.045 if i else .015,-.085 if i else -.055),.94)
		"hip": for i in 2: _aim(i,Vector3(.17,-.20,.07),Vector3(-.20,-.21,-.12),.9)
		"hug": for i in 2: _aim(i,Vector3(.10,-.13,-.22),Vector3(-.20,-.02 if i else .10,-.13),.95)
		"table": for i in 2: _aim(i,Vector3(.07,-.235,-.115),Vector3(-.13,-.005,-.23),.9)

## Head and eyes go to where they look, the eyes first.
func _look(dt: float) -> void:
	own_clock += 0.0
	glance_time -= dt
	if glance_time < 0:
		# Nobody stares. The eyes leave for a moment and come back.
		glance_time = dice.randf_range(.5,2.6)
		glance = Vector2.ZERO if glance.length() > .05 or dice.randf() < .55 else Vector2(dice.randf_range(-.22,.22),dice.randf_range(-.05,.14))
	var trunk := (global_basis.orthonormalized()*pelvis.basis*torso.basis).orthonormalized()
	var yaw := 0.0
	var pitch := 0.0
	if eyes.is_finite():
		var way := trunk.inverse()*(eyes-(head.global_position+global_basis.y*.10))
		yaw = clampf(atan2(-way.x,-way.z),-1.25,1.25)
		pitch = clampf(atan2(way.y,Vector2(way.x,way.z).length()),-.65,.72)
	else:
		yaw = .12*sin(own_clock*.37)
	pitch -= bowed*.75
	var before := Vector2(head_yaw,head_pitch)
	head_yaw = lerpf(head_yaw,yaw*.86,1-exp(-4.6*dt))
	head_pitch = lerpf(head_pitch,pitch*.86,1-exp(-4.6*dt))
	# What the recording does with the head stays as a small part of it.
	var own := head.basis.get_euler()
	head.basis = Basis.from_euler(Vector3(head_pitch+clampf(own.x,-.4,.4)*.18+(.045*sin(own_clock*5.1)*voice),head_yaw,clampf(own.z,-.3,.3)*.45+.03*sin(own_clock*.9)))
	torso.basis = torso.basis*Basis(Vector3.UP,head_yaw*.10)
	var aim := Vector2(clampf((yaw-before.x)*1.1+yaw*.10,-.46,.46),clampf(-(pitch-before.y)*.9,-.30,.30))+glance
	eye_target = eye_target.lerp(aim,1-exp(-24*dt))
	face.material_override.set_shader_parameter("glance",eye_target)

func _face(dt: float) -> void:
	var glad := clampf(heart,0,1)
	var hard := clampf(-heart,0,1)
	var open := voice*.36+(.05*absf(sin(own_clock*9.0)) if speaking and voice < .05 else 0.0)
	if lower.family == "laugh" or upper.get("family","") == "laugh":
		glad = 1.0
		open = .16+.12*absf(sin(own_clock*11.0))
	shout = lerpf(shout,open,1-exp(-26*dt))
	mood = mood.lerp(Vector2(.14+glad*.72,hard*.85+(.12 if speaking else 0.0)),1-exp(-5*dt))
	face.set_blend_shape_value(1,maxf(0,mood.x))
	face.set_blend_shape_value(2,maxf(0,mood.y))
	face.set_blend_shape_value(3,shout)

## Puts something into the right hand, or takes it away.
func give(thing: Node3D, at := Vector3(0,-.335,-.035)) -> void:
	if is_instance_valid(held): held.queue_free()
	held = thing
	if thing:
		elbows[1].add_child(thing)
		thing.position = at
