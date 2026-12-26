extends SceneTree
# On the ball: a shot that is called off, one that is hit clean, low hard shots, the first
# touch, and the nets.
const DT := 1.0/60
var g

func _initialize(): run.call_deferred()

func fresh():
	for key in ["shoot","pass_ball","sprint","shield","left","right","up","down","lob"]: Input.action_release(key)
	if g: g.free()
	g = preload("res://game/match.gd").new()
	g.configure("quick",75,0)
	root.add_child(g)
	g.set_physics_process(false)
	g.open_play()
	g.delay = 0
	g.sets.clear()
	seed(3)
	g.flair.seed = 3
	for i in 22: if i%11: g.players[i].position = Vector3(-40+i,0,30 if i < 11 else -30)

func mine(at: Vector3, pace := Vector3.ZERO):
	g.players[9].position = at
	g.facing[9] = Vector3.RIGHT
	g.players[9].rotation.y = -PI*.5
	g.velocity[9] = pace
	g.controlled = 9
	g.give(9,at+Vector3(.4,0,0))
	g.hold = .5

func step(n := 1):
	for t in n:
		await physics_frame
		g._physics_process(DT)

func run():
	preload("res://game/controls.gd").install()
	await called_off()
	await clean()
	low()
	await touch()
	nets()
	print("Fake shots, timing, low shots, first touches and nets passed")
	quit()

func called_off():
	# The leg goes back, Pass calls it off, and the ball rolls to where the stick points.
	var fell := 0
	for n in 12:
		fresh()
		g.flair.seed = n*7
		mine(Vector3(34,0,0),Vector3(3,0,0))
		g.players[14].position = Vector3(36.4,0,.1)
		var seen := [0]
		g.moment.connect(func(kind,_i): if kind == "fake": seen[0] += 1)
		Input.action_press("shoot")
		await step(5)
		Input.action_release("shoot")
		await step(3)
		assert(not g.footwork.swing.is_empty() and g.footwork.swing.shot)
		Input.action_press("down")
		Input.action_press("pass_ball")
		await step(8)
		assert(seen[0] == 1 and g.possession == 9 and g.shot_age < 0 and g.stats[9].shots == 0,"%d %d"%[seen[0],g.possession])
		assert(g.touch_velocity.z > 1.5 and g.passes[0] == 0)
		fell += int(g.cooldown[14] > .3)
	assert(fell >= 4 and fell <= 11,"%d of 12 fell for it"%fell)
	# Also while the power is still growing.
	fresh()
	mine(Vector3(34,0,0))
	Input.action_press("shoot")
	await step(4)
	Input.action_press("pass_ball")
	await step(20)
	assert(g.possession == 9 and g.stats[9].shots == 0 and g.footwork.charging < 0 and g.footwork.faked < 1.0)
	# The computer does it now and then, with somebody in the way.
	var tried := 0
	fresh()
	for n in 60:
		g.footwork.clear()
		g.flair.seed = n
		g.controlled = 5
		g.attributes[20].control = 88
		g.players[20].position = Vector3(-38,0,0)
		g.players[4].position = Vector3(-40.2,0,0)
		g.give(20,Vector3(-38.4,0,0))
		g.footwork.shot(20,"standard")
		tried += int(g.footwork.swing.has("off"))
	assert(tried > 6 and tried < 40,"%d of 60"%tried)
	print("%d of 12 fell for a fake, the computer tried %d of 60"%[fell,tried])

func clean():
	var found := {}
	for wait in range(1,14):
		fresh()
		mine(Vector3(36,0,0))
		Input.action_press("shoot")
		await step(4)
		Input.action_release("shoot")
		await step(wait)
		if g.footwork.swing.is_empty(): break
		Input.action_press("shoot")
		await step(1)
		found[g.footwork.swing.get("timed","kicked") if not g.footwork.swing.is_empty() else "kicked"] = true
		await step(20)
		assert(g.stats[9].shots == 1 and g.footwork.timed == "")
	assert(found.has("early") and found.has("good") and found.has("perfect"),str(found))
	# It helps, and nothing is certain.
	var wide := {"":0.0,"perfect":0.0,"early":0.0}
	for timing in wide:
		for n in 60:
			mine(Vector3(34,0,0))
			g.aim = Vector3(1,0,.9)
			seed(n)
			g.footwork.timed = timing
			g.shoot(9,"standard")
			# Where it crosses the line, from where it was meant to.
			wide[timing] += absf(g.flight.z/g.flight.x*18.1-2.745)
			g.footwork.timed = ""
	assert(wide.perfect < wide[""]*.92 and wide.early > wide[""]*1.03,str(wide))

func low():
	var highest := {"standard":0.0,"low":0.0}
	var fast := {"standard":0.0,"low":0.0}
	for kind in highest:
		for n in 30:
			mine(Vector3(34,0,0))
			g.aim = Vector3(1,0,.9)
			seed(n)
			g.shoot(9,kind)
			highest[kind] += g.flight.y/30.0
			fast[kind] += g.flight.slide(Vector3.UP).length()/30.0
			assert(g.shot_kind == kind)
	assert(highest.low < highest.standard*.62 and fast.low > fast.standard+1,"%s %s"%[highest,fast])
	Input.action_press("sprint")
	Input.action_press("shield")
	assert(g.footwork._kind() == "low")
	Input.action_release("shield")
	assert(g.footwork._kind() == "power")

func touch():
	# Where the stick points, a long one with Sprint, and stopped without a direction.
	var ran := {}
	for way in ["","up","down","sprint"]:
		fresh()
		g.players[9].position = Vector3(10,0,0)
		g.facing[9] = Vector3.LEFT
		g.controlled = 9
		g.players[5].position = Vector3(-6,0,0)
		g.give(5,Vector3(-5.6,0,0))
		g.attributes[9].control = 96
		g.exempt = true	# offside is not the point here
		g.pass_to(5,9,false)
		if way == "sprint":
			Input.action_press("sprint")
			Input.action_press("up")
		elif way != "": Input.action_press(way)
		# The stick only steers the touch here, not the run before it.
		for t in 240:
			if g.possession == 9: break
			g.players[9].position = Vector3(10,0,0)
			g.velocity[9] = Vector3.ZERO
			await step()
		assert(g.possession == 9,"It did not arrive: %s"%way)
		ran[way] = g.touch_velocity
	assert(ran.up.z < -2 and ran.down.z > 2 and absf(ran[""].z) < 1,str(ran))
	assert(ran.sprint.length() > ran.up.length()+1.5,str(ran))
	# The computer takes it away from whoever is close.
	fresh()
	g.controlled = 5
	g.players[20].position = Vector3(0,0,0)
	g.players[6].position = Vector3(0,0,2.0)
	g.flight = Vector3(-9,0,0)
	g.ball.position = Vector3(.5,.11,0)
	assert(g.footwork.takes_along(20,Vector3(-9,0,0)) and g.touch_velocity.z < -1)
	g.players[6].position = Vector3(0,0,9)
	assert(not g.footwork.takes_along(20,Vector3(-9,0,0)))

func nets():
	var ground = g.get_child(0)
	assert(ground.strings.size() == 3 and ground.nets.size() == 2)
	# A goal: the cloth goes out, comes back and is still again, and the ball stays inside.
	fresh()
	mine(Vector3(40,0,0))
	g.players[11].position = Vector3(50,0,-9)
	g.release(9,Vector3(27,5.2,2.0))
	var most := 0.0
	var least := 0.0
	for t in 60*4:
		g._physics_process(DT)
		most = maxf(most,g.netting.out)
		least = minf(least,g.netting.out)
		if g.home: assert(absf(g.ball.position.x) < 55.4 and absf(g.ball.position.z) < 3.75 and g.ball.position.y < 2.5,str(g.ball.position))
	assert(g.home == 1 and most > .4 and least < -.05 and absf(g.netting.out) < .05,"%f %f %f"%[most,least,g.netting.out])
	# Past the post into the side netting: it does not go through.
	fresh()
	mine(Vector3(43.6,0,-9))
	g.count_shot(9,12.0,.1,"standard")
	g.ball.position = Vector3(44,.11,-9)
	g.release(9,Vector3(19,4.6,11.2))
	for t in 60:
		g._physics_process(DT)
		if g.breaks.waiting(): break
		if g.ball.position.x > 52.6 and g.ball.position.x < 54.4: assert(g.ball.position.z < -3.7,str(g.ball.position))
	assert(g.home == 0 and g.netting.age < 3.0)
	# The profile that the picture and the ball share.
	var N = g.netting
	assert(is_equal_approx(N.depth(2.44),.02) and N.depth(.02) > 2.0 and N.roof(.5) > 2.3 and N.roof(3.0) < 0)
