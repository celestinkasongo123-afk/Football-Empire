extends SceneTree
# Nothing jumps during a match: the camera when somebody else is controlled, when the ball is
# put down and through whole minutes of play. The player answers the stick quickly, and a
# button shortens the wait for a restart.
const P = preload("res://game/pace.gd")
var g
func _initialize(): call_deferred("run")

func fresh(mode := "ai", luck := 5) -> void:
	if g: g.free()
	g = preload("res://game/match.gd").new()
	g.duration_seconds = 100000.0
	g.configure(mode,74,0)
	root.add_child(g)
	g.set_physics_process(false)
	g.open_play()
	g.delay = 0
	seed(luck)
	g.flair.seed = luck

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	preload("res://game/controls.gd").install()
	await process_frame
	_switch()
	_play()
	_answer()
	_rush()
	print("Smooth: change of player in six cameras, minutes of play without a jump, quick answers, faster restarts on request passed")
	g.free()
	quit()

func _switch():
	for cam in ["Broadcast","Tele","Dynamic","Tactical","Chase","Pro"]:
		fresh("quick")
		g.camera_name = cam
		g.rig.update(g,1.0)
		var t := 0.0
		for i in 22: g.velocity[i] = Vector3.ZERO
		for n in 30: g.rig.update(g,1/60.0)
		# From the centre forward to the full-back forty metres away.
		g.players[2].position = Vector3(-34,0,22)
		g.controlled = 2
		var before: Transform3D = g.view.global_transform
		for n in 150:
			t += 1/60.0
			g.rig.update(g,1/60.0)
			var now: Transform3D = g.view.global_transform
			assert(before.origin.distance_to(now.origin) < 2.6,"%s: %.1f m in a step after %.2f s"%[cam,before.origin.distance_to(now.origin),t])
			before = now
		# And it gets there.
		var last := before.origin
		for n in 30: g.rig.update(g,1/60.0)
		assert(last.distance_to(g.view.global_position) < 1.0,cam)

func _play():
	fresh("quick",7)
	g.camera_name = "Broadcast"
	g.rig.update(g,1.0)
	var calm := {"cut":false}
	g.melting.connect(func(): calm.cut = true)
	var before: Vector3 = g.view.global_position
	var turned: bool = g.turned
	var worst := 0.0
	for n in 60*55:
		g.controlled = maxi(1,g.nearest(0,g.ground())) if n%90 == 0 and g.sets.kind == "" and not g.breaks.waiting() else g.controlled
		var resting: float = g.delay
		g._physics_process(1/60.0)
		var now: Vector3 = g.view.global_position
		# A new kick-off lies behind the wipe, a dead ball melts in.
		if not calm.cut and g.turned == turned and not (resting > 0 and g.delay <= 0):
			worst = maxf(worst,before.distance_to(now))
			assert(before.distance_to(now) < 5.0,"%.1f m, %s %s"%[before.distance_to(now),g.message,g.breaks.kind])
		calm.cut = false
		turned = g.turned
		before = now
	print("  fastest step of the camera in 55 seconds: %.2f m"%worst)

func _answer():
	fresh("player")
	var i: int = g.STAR
	for stat in ["pace","control"]: g.attributes[i][stat] = 75
	g.energy[i] = 1.0
	var other := 7
	for stat in ["pace","control"]: g.attributes[other][stat] = 75
	g.energy[other] = 1.0
	g.controlled = i
	g.possession = -1
	assert(g.nimbleness(i) > g.nimbleness(other)*1.2 and g.quickness(i) > g.quickness(other)*1.08)
	# Turning round from a jog takes about half a second.
	var v := Vector3.RIGHT*5.6
	var t := 0.0
	while v.x > -2.8:
		v = P.step(v,Vector3.LEFT*5.6,1/60.0,g.quickness(i),g.nimbleness(i))
		t += 1/60.0
	assert(t < .60,"%.2f"%t)
	# With the ball it stays a little heavier.
	var free: float = g.nimbleness(i)
	g.possession = i
	assert(g.nimbleness(i) < free and g.nimbleness(i) > g.nimbleness(other))

func _rush():
	var waits := []
	for press in [false,true]:
		fresh("player")
		g.controlled = g.STAR
		for k in range(1,11): g.players[k].position = Vector3(-20,0,(k-5)*4)
		g.ball.position = Vector3(-54,.11,9)
		g.players[0].position = Vector3(-34,0,0)
		g.breaks.begin("Goal kick",0,Vector3(-47,0,0))
		var n := 0
		while g.breaks.waiting() and n < 600:
			if press and n == 15: Input.action_press("pass_ball")
			g._physics_process(1/60.0)
			if press and n == 15: Input.action_release("pass_ball")
			n += 1
		waits.append(n/60.0)
	assert(waits[1] < waits[0],str(waits))
	# At a corner for somebody else as well.
	fresh("player")
	g.breaks.begin("Corner",1,Vector3(-52,0,33))
	g.breaks.rushed = true
	for n in 33: g._physics_process(1/60.0)
	assert(not g.breaks.waiting() and g.sets.kind == "corner")
