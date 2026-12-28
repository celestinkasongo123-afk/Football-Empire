extends RefCounted
## What people do in staged photographs. Each pose stops one of the recorded
## movements, or sets the arms, and puts things into the hands.

const Props = preload("res://world/props.gd")
# speed, action, share of the action at which the shutter opens, seconds of running before
const MOVES := {"run":[7.6,"",0.0,.62],"strike":[5.0,"instep",.40,.3],"finesse":[4.0,"finesse",.42,.3],"cross":[5.0,"cross",.40,.3],"volley":[2.0,"volley",.34,.2],"scissor":[0.0,"scissor",.36,.1],
	"slide":[5.0,"slide",.40,.2],"tackle":[4.0,"lunge",.44,.2],"header":[2.0,"header",.52,.2],"dive":[0.0,"dive",.30,.1],"stretch":[0.0,"stretch",.30,.1],"catch":[0.0,"claim",.40,.1],
	"wide":[0.0,"celebrate",.42,.1],"salute":[0.0,"celebrate",.42,.1],"wave":[0.0,"celebrate",.45,.1],"knees":[0.0,"celebrate",.45,.1],"dribble":[5.2,"",0.0,.55],
	"down":[0.0,"disappointed",.45,.1],"relief":[0.0,"relief",.45,.1],"argue":[0.0,"argue",.40,.1],"hurt":[0.0,"fall",.62,.1]}
const CHEERS := {"salute":0,"wide":1,"wave":2,"knees":3}

static func strike(p, pose: String, scene: Node3D, rng: RandomNumberGenerator, more: Dictionary) -> void:
	var yaw: float = p.rotation.y
	var at: Vector3 = p.position
	p.watch = 0.0
	if MOVES.has(pose):
		var move: Array = MOVES[pose]
		if CHEERS.has(pose): p.celebration = CHEERS[pose]
		if pose == "dribble": p.carrying = true
		var warm := int(move[3]/.02)+rng.randi()%12
		for i in warm: p.animate(move[0],.02,false)
		if move[1] != "":
			p.action(move[1],-1.0 if rng.randf() < .5 else 1.0)
			if p.HITS.has(move[1]): p.elapsed = 0.0	# with the swing before it
			var span: float = p.length(move[1])*move[2]
			for i in 24: p.animate(move[0],span/24.0,false)
	else:
		for i in 10: p.animate(0.0,.04,false)
	p.position = at
	p.rotation.y = yaw
	var grin := 0.0
	var open := 0.0
	match pose:
		"fists":
			for i in 2: p._aim(i,Vector3(.16,.05,-.16),Vector3(-.03,.24,-.09),1.0)
			p.fist = 1.0
			grin = .85
			open = .34
		"up":
			for i in 2: p._aim(i,Vector3(.15,.235,-.05),Vector3(.03*(i*2-1)*(i*2-1),.265,-.02),1.0)
			p.head.rotation.x += .12
			p.fist = .9
			grin = .95
			open = .30
		"point":
			p._aim(1,Vector3(.10,.22,-.11),Vector3(.03,.26,-.05),1.0)
			p.head.rotation.x += .16
			p.fist = .8
			p.pointing = 1.
			grin = .8
			open = .12
		"fold":
			for i in 2: p._aim(i,Vector3(.055,-.225,-.115),Vector3(-.235,.045 if i else .015,-.085 if i else -.055),1.0)
			p.fist = .7
			grin = .22
		"clap":
			for i in 2: p._aim(i,Vector3(.11,.13,-.20),Vector3(-.15,.20,-.06),1.0)
			p.fist = 0.0
			grin = .55
		"hip":
			for i in 2: p._aim(i,Vector3(.17,-.20,.07),Vector3(-.20,-.21,-.12),1.0)
			grin = .15
		"low":
			p.head.rotation.x -= .42
			p.torso.rotation.x -= .10
			grin = -.6
		"stare","mean": grin = -.12 if pose == "mean" else .14
		"smile": grin = .75
		"scarf":
			for i in 2: p._aim(i,Vector3(.19,.20,-.10),Vector3(.10,.25,-.02),1.0)
			p.fist = .9
			grin = .8
			open = .10
		"hoist","hug":
			p.hoist = 1.0 if pose == "hoist" else .12
			for i in 6: p.animate(0.0,.04,false)
			p.position = at
			p.rotation.y = yaw
			grin = .95
			open = .28 if pose == "hoist" else .10
		"ball":
			p.hoist = 0.0
			for i in 6: p.animate(0.0,.04,false)
			p.position = at
			p.rotation.y = yaw
			grin = .7
		"sign":
			p._aim(1,Vector3(.07,-.19,-.20),Vector3(-.10,-.06,-.255),1.0)
			p._aim(0,Vector3(.08,-.20,-.18),Vector3(-.06,-.08,-.255),1.0)
			p.head.rotation.x -= .16
			p.fist = .7
			grin = .6
		"selfie":
			# One arm holds the camera that takes the picture.
			p._aim(1,Vector3(.10,-.02,-.26),Vector3(.02,.08,-.26),1.0)
			p.head.rotation.z = -.10
			p.fist = .5
			grin = .95
			open = .16
		"thumb":
			p._aim(1,Vector3(.10,-.16,-.19),Vector3(-.04,.20,-.19),1.0)
			p.fist = .9
			grin = .85
		"phone":
			p._aim(1,Vector3(.08,-.21,-.15),Vector3(-.10,.16,-.19),1.0)
			p.fist = .6
			p.head.rotation.x -= .22
			grin = .4
	# The recorded movements have a face of their own.
	if grin != 0.0 or not MOVES.has(pose):
		p.face.set_blend_shape_value(1,maxf(0,grin))
		p.face.set_blend_shape_value(2,maxf(0,-grin))
		p.face.set_blend_shape_value(3,open)
		# Lids that are not wide open look at somebody.
		p.face.set_blend_shape_value(0,.10 if grin > .5 else .20)
		if p.beard: p.beard.material_override.set_shader_parameter("mood",Vector3(maxf(0,grin),maxf(0,-grin),open))
	p._finish(p.gait_speed/8.0)
	_things(p,pose,scene,rng,more)

## Where the right and the left hand go for each way of showing a trophy, seen from
## the chest: to the right, up, forward is negative.
const HOLDS := {
	"show":[Vector3(.080,.150,-.330),Vector3(-.080,.150,-.330)],
	"low":[Vector3(.098,-.075,-.285),Vector3(-.098,-.075,-.285)],
	"lift":[Vector3(.080,.835,-.085),Vector3(-.080,.835,-.085)],
	"face":[Vector3(.300,.430,-.235),Vector3(.155,.350,-.270)],
	"point":[Vector3(-.045,.225,-.330),Vector3(-.250,.235,-.260)],
	"kiss":[Vector3(.165,.385,-.265),Vector3(-.245,-.120,-.080)]}

## Bends an arm so that the palm reaches a point given from the chest.
static func _reach(p, i: int, to: Vector3) -> void:
	const UPPER := .2654
	const LOWER := .3313
	var side := i*2-1
	var way: Vector3 = to-p.shoulders[i].position
	var far := clampf(way.length(),.12,(UPPER+LOWER)*.995)
	var line := way.normalized()
	var pole := Vector3(side*.55,-.75,.35)
	pole = (pole-line*pole.dot(line)).normalized()
	var along := (UPPER*UPPER+far*far-LOWER*LOWER)/(2.0*far)
	var out := sqrt(maxf(0.0,UPPER*UPPER-along*along))
	var elbow := line*along+pole*out
	var lower := line*far-elbow
	p._aim(i,Vector3(elbow.x*side,elbow.y,elbow.z),Vector3(lower.x*side,lower.y,lower.z),1.0)

## Holds a trophy. `share` leads from the first way of holding it to the second.
static func prize(p, cup: Node3D, style := "show", from := "show", share := 1.0) -> void:
	var k := smoothstep(0.0,1.0,share)
	var tall: float = cup.height*cup.scale.y
	# Slim prizes are held closer together, a tall one lower down.
	var narrow := clampf(1.0-(.42-tall)*.35,.86,1.06)
	var palms := []
	for turn in 2:
		p.follow()
		palms.clear()
		for i in 2:
			var a: Vector3 = HOLDS[from][1-i]
			var b: Vector3 = HOLDS[style][1-i]
			var to := a.lerp(b,k)
			if tall > .56 and style in ["show","low"]: to.y -= .06*k
			_reach(p,i,Vector3(to.x*narrow,to.y,to.z))
			palms.append(to)
	if style == "kiss" or style == "face": p.head.rotation = p.head.rotation.lerp(Vector3(-.10 if style == "kiss" else .02,-.42 if style == "kiss" else -.16,.10),k)
	elif style == "point": p.head.rotation = p.head.rotation.lerp(Vector3(.0,.10,0),k)
	p.fist = .42
	p.pointing = lerpf(float(from=="point"),float(style=="point"),k)
	if style == "point": p.fist = lerpf(.42,.62,k)
	p._finish(0.0)
	var one := hand(p,1)
	var two := hand(p,0)
	var body: Basis = p.global_transform.basis.orthonormalized()
	var grip: float = cup.grip*cup.scale.y
	var up := Vector3.UP
	var at := (one+two)*.5
	if style == "point": at = at.lerp(two+body*Vector3(0,.0,-.035),k)
	if style == "face": at = at.lerp((one+two)*.5+body*Vector3(0,.02,-.02),k)
	if style == "kiss":
		# The lips meet the top of it.
		var mouth: Vector3 = p.head.global_transform*Vector3(0,-.030,-.105)
		up = up.lerp((mouth-one).normalized(),k).normalized()
		at = at.lerp(one+body*Vector3(-.02,0,-.02),k)
		grip = lerpf(grip,maxf(.04,tall-(mouth-one).length()+.012),k)
	var side := body.x
	var front := side.cross(up).normalized()
	var turned := Basis(up.cross(front).normalized(),up,front)
	cup.global_transform = Transform3D(turned.rotated(up,cup.get_meta("spin",0.0)).scaled(cup.scale),at-up*grip)

static func hand(p, i: int) -> Vector3: return p.elbows[i].global_transform*Vector3(0,-.33,-.03)

static func _things(p, pose: String, scene: Node3D, rng: RandomNumberGenerator, more: Dictionary) -> void:
	var tones: Array = more.get("tones",[p.strip.shirt,p.strip.trim])
	if tones[0].is_equal_approx(tones[1]): tones = [tones[0],Color.WHITE if tones[0].get_luminance() < .5 else Color("1b2030")]
	if more.get("captain",false): p.armband()
	if more.get("scarf",false): p.torso.add_child(Props.neck_scarf(tones,rng))
	var ball := Vector3.INF
	match pose:
		"scarf": scene.add_child(Props.held_scarf(hand(p,0),hand(p,1),tones))
		"hoist","hug":
			var cup = preload("res://world/trophy.gd").make(more.get("prize","cup"),tones)
			scene.add_child(cup)
			if pose == "hug": cup.scale = Vector3.ONE*.72
			cup.position = p.hands()-Vector3.UP*(cup.height*.20 if pose == "hoist" else cup.height*.44)+Vector3(0,0,.05)
		"phone":
			var phone := Props.phone()
			scene.add_child(phone)
			phone.position = hand(p,1)+Vector3(0,.05,.03)
			phone.rotation = Vector3(-.5,PI,0)
		"sign":
			var desk := Props.box(Vector3(2.6,.06,.8),Color("3d2a1c"),.35)
			scene.add_child(desk)
			desk.position = Vector3(0,.99,.62)
			var panel := Props.box(Vector3(2.6,1.0,.05),Color("2c1d13"),.5)
			scene.add_child(panel)
			panel.position = Vector3(0,.48,.98)
			var paper := Props.box(Vector3(.23,.004,.32),Color("f7f6f1"),.9)
			scene.add_child(paper)
			paper.position = Vector3(.02,1.024,.56)
			var pen := Props.box(Vector3(.008,.13,.008),Color("1b1e27"),.3)
			scene.add_child(pen)
			pen.position = hand(p,1)+Vector3(0,-.01,.05)
			pen.rotation = Vector3(.5,0,.35)
		"strike","finesse","cross":
			var foot: Vector3 = p.feet[p.kicking_leg].global_position
			ball = foot+Vector3(sin(p.rotation.y)*-.34,.02,cos(p.rotation.y)*-.34)
			ball.y = maxf(.11,ball.y)
		"volley","scissor": ball = p.feet[p.kicking_leg].global_position+Vector3(sin(p.rotation.y)*-.20,.12,cos(p.rotation.y)*-.20)
		"run","dribble":
			if more.get("ball",pose == "dribble"): ball = p.position+Vector3(sin(p.rotation.y)*-.75+.12,.11,cos(p.rotation.y)*-.75)
		"header": ball = p.head.global_position+Vector3(sin(p.rotation.y)*-.20,.30,cos(p.rotation.y)*-.20)
		"slide","tackle": if more.get("ball",true): ball = p.feet[p.kicking_leg].global_position+Vector3(sin(p.rotation.y)*-.30,0,cos(p.rotation.y)*-.30)
		"dive","stretch": ball = p.hands()+Vector3(0,.10,.10)
		"catch": ball = p.hands()
		"ball": ball = p.hands()+Vector3(0,.02,.03)
	if pose in ["slide","tackle"] and ball != Vector3.INF: ball.y = .11
	if ball != Vector3.INF:
		var leather = preload("res://world/ball.gd").new()
		scene.add_child(leather)
		leather.position = ball
		leather.rotation = Vector3(rng.randf()*3,rng.randf()*3,rng.randf()*3)
