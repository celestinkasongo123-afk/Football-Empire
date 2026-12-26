extends SceneTree

const DT := 1.0/60

func _initialize():
	call_deferred("run")

func run():
	preload("res://game/controls.gd").install()
	var game = preload("res://game/match.gd").new()
	root.add_child(game)
	game.set_physics_process(false)
	assert(game.possession==8 and game.controlled==8 and game.slot_for(8)==game.CENTRE)
	game.controlled = 9
	game.give(9,Vector3.ZERO)
	game.aim = Vector3.RIGHT
	Input.action_press("sprint")
	for tick in 80:
		game.hold += DT
		game.move_player(9,DT)
		game.move_ball(DT)
		assert(game.possession == 9)
	assert(game.stats[9].sprint_distance > 4)
	Input.action_release("sprint")
	# Reverse immediately after a sprint touch. The ball rolls on for a moment and
	# the runner has to reach it, but keeps it.
	game.touch_timer = 0
	game.move_ball(DT)
	game.aim = Vector3.LEFT
	for tick in 85:
		game.move_player(9,DT)
		game.move_ball(DT)
	assert(game.possession == 9 and game.velocity[9].x < -4 and game.stats[9].losses == 0)
	assert(game.ground().distance_to(game.spot(9)) < 1.8)
	game.kickoff(0)
	game.give(9,game.spot(9))
	game.players[8].position = Vector3(33,0,-9)
	game.players[10].position = Vector3(33,0,9)
	game.chase[1] = 16
	game.pressure[1] = 17
	game.assign_marks(1)
	assert(game.marks.count(8)==1 and game.marks.count(10)==1)
	assert(game.marks[16]==-1 and game.marks[17]==-1)
	for crowded in [false,true]:
		game.kickoff(0)
		game.give(9,game.spot(9))
		game.pass_to(9,8,true)
		game.landing = Vector3(47,0,1)
		game.ball.position = Vector3(40,4,1)
		game.flight = Vector3(10,-1,0)
		assert(game.keeper_position(11) == game.landing)
		game.ball.position = Vector3(48.8,1.9,0)
		if crowded:
			game.players[8].position = Vector3(47.4,0,0)
		game.move_ball(DT)
		if crowded:
			assert(game.possession < 0 and game.flight.x < 0 and game.stats[11].punches == 1)
			assert(game.keeper_position(11)==game.spot(11))
		else:
			assert(game.possession == 11 and game.stats[11].claims == 1)
	for team in 2:
		game.last_touch = (1-team)*11+9
		game.ball.position = -game.forward(team*11)*53 + Vector3.BACK*8
		game.boundary()
		assert(game.possession == team*11 and game.ground()==-game.forward(team*11)*47)
	game.mode = "player"
	game.aim = Vector3.ZERO
	for action in ["tackle","lob","shoot"]:
		game.kickoff(0)
		game.players[9].position = Vector3(40,0,0)
		game.players[8].position = Vector3(35,0,16)
		# A deep defender keeps the caller onside.
		game.players[12].position = Vector3(44,0,-20)
		game.give(8,game.spot(8))
		Input.action_press(action)
		await physics_frame
		game.listen(DT)
		game.decide()
		game.footwork.swung(1.0)
		Input.action_release(action)
		assert(game.controlled == 9 and game.possession == -1)
		match action:
			"tackle": assert(game.target == 9 and game.through)
			"lob": assert(game.target == 9 and game.lofted and game.spin != 0)
			"shoot": assert(game.stats[8].shots == 1)
		await physics_frame
	game.kickoff(1)
	game.players[9].position = Vector3(0,0,3)
	Input.action_press("switch")
	game._physics_process(DT)
	Input.action_release("switch")
	assert(game.chase[0] != 9 and game.velocity[9].length() > 0)
	print("Career calls, assisted movement and teammate pressure passed")
	print("Sprinting, loose touches, runner assignments, claims, punches and goal kicks passed")
	quit()
