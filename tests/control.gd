extends SceneTree

# Close control, first touches, challenges and calls for the ball.
const DT := 1.0/60
var g

func _initialize():
	call_deferred("run")

func tap(name: String):
	Input.action_press(name)
	await physics_frame
	g.listen(DT)
	Input.action_release(name)
	await physics_frame

func fresh(skill := 75):
	if g: g.free()
	g = preload("res://game/match.gd").new()
	g.configure("player",skill,0)
	root.add_child(g)
	g.set_physics_process(false)
	# Everyone else waits at the far end.
	for i in 22:
		if i != 9: g.players[i].position = Vector3(-50+i%11*2,0,30 if i<11 else -30)

func carry(ticks: int) -> float:
	var widest := 0.0
	for tick in ticks:
		var before: Vector3 = g.ball.position
		g.hold += DT
		g.move_player(9,DT)
		g.move_ball(DT)
		assert(g.possession == 9,"The dribbler lost the ball without an opponent")
		assert(before.distance_to(g.ball.position) < 0.40,"The ball jumped")
		widest = maxf(widest,g.ground().distance_to(g.spot(9)))
	return widest

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	preload("res://game/controls.gd").install()
	# Sprint, cut, reverse and stop at random. The ball never runs away.
	for skill in [55,75,95]:
		fresh(skill)
		seed(skill)
		g.players[9].position = Vector3.ZERO
		g.give(9,Vector3.ZERO)
		var widest := 0.0
		for turn in 40:
			g.aim = Vector3.RIGHT.rotated(Vector3.UP,randf()*TAU) if turn%7 != 6 else Vector3.ZERO
			if absf(g.spot(9).x) > 30 or absf(g.spot(9).z) > 18: g.aim = -g.spot(9).normalized()
			if turn%3: Input.action_press("sprint")
			else: Input.action_release("sprint")
			widest = maxf(widest,carry(randi_range(12,45)))
		Input.action_release("sprint")
		# Nobody calls back a long touch at full sprint, but it never gets away for good.
		assert(widest < 3.0 and g.stats[9].losses == 0)
		print("Control %d: 40 turns, ball at most %.2f m away"%[skill,widest])

	# Ordinary passes are killed almost every time, hard ones under pressure less.
	fresh()
	var ground_pass := Vector3(8.5,0,0)
	assert(g.touch_risk(9,ground_pass,0.11) < 0.03)
	g.players[12].position = g.spot(9)+Vector3(0.8,0,0.4)
	var hard: float = g.touch_risk(9,Vector3(24,-3,0),1.0)
	assert(hard > 0.2 and hard <= 0.5)
	Input.action_press("shield")
	assert(g.touch_risk(9,Vector3(24,-3,0),1.0) < hard)
	Input.action_release("shield")

	# A ball out of the air drops to the feet instead of snapping to the ground.
	fresh(99)
	seed(4)
	g.players[9].position = Vector3.ZERO
	g.kickoff(0)
	g.last_touch = 8
	g.target = 9
	g.possession = -1
	g.lofted = true
	g.landing = Vector3(0.4,0,0)
	g.players[9].position = Vector3.ZERO
	g.ball.position = Vector3(-0.8,1.05,0)
	g.flight = Vector3(9,-2,0)
	g.aim = Vector3.ZERO
	g.move_ball(DT)
	assert(g.possession == 9 and g.ball.position.y > 0.8)
	carry(70)
	assert(is_equal_approx(g.ball.position.y,g.RADIUS))

	# A call made while the ball travels to a team mate is answered on arrival.
	fresh()
	g.kickoff(0)
	for i in range(11,22): g.players[i].position = Vector3(40+(i%11)*0.8,0,-30)
	g.players[8].position = Vector3(-10,0,-8)
	g.players[6].position = Vector3(-14,0,8)
	g.players[9].position = Vector3(4,0,6)
	g.give(6,g.spot(6))
	g.pass_to(6,8,false)
	assert(g.target == 8 and g.possession == -1)
	await tap("pass_ball")
	assert(g.call_kind == "feet")
	for tick in 240:
		g.move_player(8,DT)
		g.move_ball(DT)
		if g.possession == 8: break
	assert(g.possession == 8)
	g.decide()
	g.footwork.swung(1.0)
	assert(g.target == 9 and g.possession == -1 and g.call_kind == "")

	# The pass meets a runner who keeps going, and one who lets go of the stick.
	for released in [false,true]:
		for heading in [Vector3.RIGHT,Vector3(0.6,0,-0.8),Vector3(-0.7,0,0.7)]:
			fresh()
			g.kickoff(0)
			for i in range(11,22): g.players[i].position = Vector3(48,0,-32+i%11)
			g.players[8].position = Vector3(-12,0,4)
			g.players[9].position = Vector3(2,0,-2)
			g.give(8,g.spot(8))
			g.aim = heading
			Input.action_press("sprint")
			for tick in 30: g.move_player(9,DT)
			g.call_kind = "feet"
			g.decide()
			g.footwork.swung(1.0)
			assert(g.target == 9)
			if released: g.aim = Vector3.ZERO
			for tick in 200:
				g.move_player(9,DT)
				g.move_ball(DT)
				if g.possession == 9 or g.loose_by == 9: break
			# A heavy touch is bad luck. The pass has arrived all the same.
			assert(g.possession == 9 or g.loose_by == 9,"The pass missed its runner")
			Input.action_release("sprint")

	# A blocked lane goes over the top. An offside caller has to come back.
	fresh()
	g.kickoff(0)
	for i in range(11,22): g.players[i].position = Vector3(30,0,-32+i%11)
	g.players[8].position = Vector3(-10,0,0)
	g.players[9].position = Vector3(6,0,0)
	g.players[14].position = Vector3(-2,0,0)
	g.give(8,g.spot(8))
	g.hold = 1.0
	g.call_kind = "feet"
	assert(not g.lane_open(8,g.spot(9)))
	g.decide()
	g.footwork.swung(1.0)
	assert(g.target == 9 and g.lofted)
	g.kickoff(0)
	g.players[9].position = Vector3(44,0,0)
	g.players[8].position = Vector3(10,0,0)
	for i in range(11,22): g.players[i].position = Vector3(30,0,-32+i%11)
	g.give(8,g.spot(8))
	g.call_kind = "feet"
	g.call_age = 0.0
	g.decide()
	g.footwork.swung(1.0)
	assert(g.possession == 8 and g.call_kind == "feet")
	g.players[9].position = Vector3(26,0,3)
	g.decide()
	g.footwork.swung(1.0)
	assert(g.target == 9 and g.flagged.is_empty())

	# Challenges are contests, and control and shielding win some of them.
	fresh()
	var won := [0,0,0]
	for kind in 3:
		seed(9)
		for n in 400:
			g.players[9].position = Vector3.ZERO
			g.give(9,Vector3(0.6,0,0))
			g.players[14].position = Vector3(1.2,0,0)
			g.attributes[9].control = 60.0 if kind == 0 else 80.0
			if kind == 2: Input.action_press("shield")
			won[kind] += int(g.wins_ball(14,false,false,false))
			Input.action_release("shield")
	assert(won[0] > won[1]+40 and won[1] > won[2]+40 and won[2] > 10)
	print("Tackles won from 400: weak control %d, strong control %d, shielding %d"%won)
	print("Close control, first touch, remembered calls, led passes, blocked lanes, offside calls and challenges passed")
	quit()
