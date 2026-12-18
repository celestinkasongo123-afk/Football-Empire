extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	preload("res://game/controls.gd").install()
	var game = preload("res://game/match.gd").new()
	game.configure("player", 70, 0)
	root.add_child(game)
	assert(game.players.size() == 22)
	assert(game.possession == game.controlled)
	seed(54)
	game.players[8].position = Vector3(48,0,0)
	game.pass_to(9,8,false)
	assert(8 in game.flagged)
	game.ball.position = Vector3(52.6,1,3.66)
	game.flight = Vector3(29,0,0)
	game.rebound(Vector3(52.2,1,3.66))
	assert(game.flight.x<0)
	game.kickoff(0)
	game.pass_to(9, game.receiver(9), false)
	assert(game.flight.length() > 5)
	assert(game.target >= 0)
	game.last_touch = 9
	game.ball.position = Vector3(52.6,1,1)
	game.boundary()
	assert(game.home == 1 and game.goals == 1)
	for i in 12600:
		game._physics_process(1.0/60)
	assert(game.over and game.second_half)
	assert(game.ball.position.is_finite())
	assert(game.passes[1] > 0)
	print("Match complete ", game.home, "-", game.away, " shots ", game.shots, " passes ", game.passes)
	quit()
