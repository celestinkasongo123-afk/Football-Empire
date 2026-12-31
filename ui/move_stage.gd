extends "res://ui/player_preview.gd"
## Shows a skill move again and again: a few steps with the ball, the move past a plastic
## defender, a few steps more. Feet and ball follow the same tables as in a match.

const Moves := preload("res://world/moves.gd")
const Trickery := preload("res://world/trickery.gd")
const Gear := preload("res://world/drill_kit.gd")
const RUN := .95
const AFTER := .80
var id := "stepover"
var side := -1.0
var clock := 0.0
var entry := 3.4
var gear
var grass: MeshInstance3D
var follow := Vector3.ZERO
var tone := Color("1c5a3c")
var speed := 1.0

func play(which: String) -> void:
	id = which
	side = -1.0
	_again()

func _again() -> void:
	clock = -RUN
	side = -side
	if model == null: return
	var limits: Array = Moves.about(id,"speed")
	entry = clampf(3.5,limits[0],minf(limits[1],4.6))
	if entry < .5: entry = 2.2
	model.position = Vector3.ZERO
	model.rotation.y = 0.0
	model.last_position = Vector3.ZERO
	model.last_yaw = 0.0
	model.event = ""
	model._reset_contact()
	follow = Vector3.ZERO
	if ball == null:
		ball = StudioBall.new()
		stage.add_child(ball)
	ball.visible = true
	if grass == null:
		grass = MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(26,40)
		grass.mesh = plane
		var look := ShaderMaterial.new()
		look.shader = preload("res://world/shaders/studio_grass.gdshader")
		grass.material_override = look
		stage.add_child(grass)
	(grass.material_override as ShaderMaterial).set_shader_parameter("tone",tone)
	if gear: gear.queue_free()
	gear = Gear.new()
	stage.add_child(gear)
	# He stands where the move is meant to be played.
	var at := Vector3(0,0,-RUN*entry)
	var t := 0.0
	while t < Moves.turning_point(id):
		t += .01
		at += Moves.pace(id,side,t,entry)*.01
	var near: Array = Moves.about(id,"near")
	gear.dummy(at+Vector3(0,0,-lerpf(near[0],near[1],.42)),Color("ffc61a"),0.0)

func _process(delta):
	if not model: return
	if gear == null: _again()
	delta = minf(delta,.05)*speed
	var until := maxf(Moves.rolls(id),Moves.span(id))
	var before := clock
	clock += delta
	if clock > until+AFTER: _again()
	var move := Vector3(0,0,-entry)
	var at: Vector3
	if clock < 0:
		# Two touches before it starts.
		var t := fposmod(clock,.48)/.48
		at = Moves.ball(id,side,0)+Vector3(0,0,-.34*t*(1-t)*2.0)
	else:
		if before < 0: Trickery.begin(model,id,side,0.0)
		move = Moves.pace(id,side,minf(clock,until),entry)
		at = Moves.ball(id,side,minf(clock,Moves.rolls(id)))
		if clock > until:
			var way := move.normalized()
			at = at.lerp(way*.55+Vector3(0,Moves.RADIUS,0)+way*.30*absf(sin((clock-until)*6.0)),smoothstep(0,.35,clock-until))
		model.rotation.y = Moves.yaw(id,side,minf(clock,Moves.span(id)))
	model.position += move*delta
	model.locomotion(true,false)
	model.wish = move
	model.wish_yaw = model.rotation.y
	model.gaze = ball.position if clock > .1 or clock < -.5 else model.position+Vector3(0,1.4,-4)
	model.animate(move.length(),delta,false)
	var old: Vector3 = ball.position
	ball.position = model.position+at
	var rolled := (ball.position-old).slide(Vector3.UP)
	if rolled.length() < .5 and rolled.length() > .0001: ball.basis = Basis(Vector3.UP.cross(rolled).normalized(),rolled.length()/Moves.RADIUS)*ball.basis
	if shadows == null:
		shadows = ContactShadows.batch(ContactShadows.PER_PLAYER+1)
		stage.add_child(shadows)
	var pool := shadows.multimesh
	pool.visible_instance_count = ContactShadows.PER_PLAYER+1
	ContactShadows.feet(pool,0,model,Transform3D.IDENTITY,.84,0.0)
	var shade := 1.0-smoothstep(.11,1.6,ball.position.y)
	pool.set_instance_transform(ContactShadows.PER_PLAYER,Transform3D(Basis.IDENTITY.scaled(Vector3(.42,1.0,.42)),Vector3(ball.position.x,0,ball.position.z)))
	pool.set_instance_custom_data(ContactShadows.PER_PLAYER,Color(shade,0,0,0))
	shadows.visible = true
	# The camera runs along. In and out it fades.
	var to: Vector3 = model.position*Vector3(.75,0,1)
	follow = to if clock < -RUN+.02 else follow.lerp(to,1-exp(-9*delta))
	camera.fov = 31
	camera.position = follow+Vector3(3.1,1.35,2.9)
	camera.look_at(follow+Vector3(0,.80,-.75))
	grass.position = Vector3(0,0,follow.z-3)
	modulate.a = smoothstep(-RUN,-RUN+.16,clock)*(1-smoothstep(until+AFTER-.16,until+AFTER,clock))
