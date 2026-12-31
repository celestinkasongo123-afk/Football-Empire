extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	preload("res://game/controls.gd").install()
	var game = preload("res://game/match.gd").new()
	game.configure("player", 70, 0)
	for i in 22:
		game.lineup.append({"rating":70,"style":1,"skin":1,"hair":1,"boots":1,"position":"ST"})
	root.add_child(game)
	assert(game.style == 1)
	game.shoot(9)
	assert(game.flight.x > 30)
	game.players[11].position = Vector3(50,0,0)
	# Right after the shot there is no time to get a hand there.
	game.ball.position = Vector3(49.75,1,0.80)
	game.shot_age = 0.05
	game.move_ball(1.0/60)
	assert(game.saves[1] == 0)
	game.ball.position = Vector3(49.75,1,0.80)
	game.shot_age = 0.5
	game.move_ball(1.0/60)
	assert(game.saves[1] == 1 and game.flight.z > 5 and game.possession < 0)
	game.players[20].position = Vector3(-40,0,2)
	game.give(20,game.spot(20))
	game.award_foul(1)
	assert(game.fouls[0] == 1 and game.message == "Penalty")
	assert(game.ground().x == -41.5)
	game.delay = 0
	game.kickoff(0)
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
	for i in 18000:
		game._physics_process(1.0/60)
	assert(game.over and game.second_half)
	assert(game.ball.position.is_finite())
	assert(game.passes[1] > 0)
	validate_totals(game)
	print("Match complete ", game.home, "-", game.away, " shots ", game.shots, " passes ", game.passes)
	scenarios(game)
	quit()

func validate_totals(game):
	var teams := [0,0]
	for i in 22:
		var row = game.stats[i]
		teams[i/11] += row.goals
		teams[1-i/11] += row.own_goals
		assert(row.shots >= row.on_target and row.on_target >= row.goals)
		assert(row.completed <= row.passes)
		assert(row.xg >= 0 and row.xa >= 0)
		assert(row.rating >= 1 and row.rating <= 10)
		if i == game.STAR:
			# No human input in this run. The player only moves to meet passes.
			assert(row.distance < game.stats[8].distance)
		else:
			assert(row.distance > 0.0)
	assert(teams == [game.home,game.away])
	for team in 2:
		for key in ["shots","passes","fouls","saves","possession"]:
			var sum := 0.0
			for i in range(team*11,team*11+11):
				sum += game.stats[i][key]
			var actual = game.time_on_ball[team] if key=="possession" else game.get(key)[team]
			assert(is_equal_approx(sum,float(actual)))
	assert(game.goals == game.stats[9].goals and game.assists == game.stats[9].assists)

func scenarios(game):
	game.over = false
	game.second_half = false
	game.minute = 44.5
	game.whistle.fresh()
	game.whistle.lost = {"injuries":120.0-game.whistle.base}
	game.kickoff(0)
	game.minute = 44.999
	game._physics_process(1.0/60)
	assert(not game.second_half and game.added_time == 2,"%d"%game.added_time)
	game.kickoff(0)
	game.pass_to(9,8,false)
	var speed = game.flight.length()
	game.kickoff(0)
	game.pass_to(9,8,false,false,true)
	assert(game.flight.length() > speed)
	game.kickoff(0)
	game.pass_to(9,8,true,true)
	assert(game.flight.y > 4 and game.through and game.lead_target.x > game.spot(8).x)
	var intercepts = game.stats[12].interceptions
	game.give(12,game.spot(12))
	assert(game.stats[12].interceptions == intercepts+1)
	var tackles = game.stats[8].tackles
	game.give(8,game.spot(8))
	assert(game.stats[8].tackles == tackles+1)
	game.kickoff(0)
	var before = game.stats[9].duplicate()
	var scorer = game.stats[8].duplicate()
	game.pass_to(9,8,false)
	game.give(8,Vector3(44,0,1))
	game.shoot(8,"finesse")
	assert(absf(game.spin) > 0)
	game.ball.position = Vector3(52.7,1,-1)
	game.boundary()
	assert(game.stats[8].goals == scorer.goals+1)
	assert(game.stats[8].xg > scorer.xg)
	assert(game.stats[9].assists == before.assists+1)
	assert(game.stats[9].completed == before.completed+1)
	assert(is_equal_approx(game.stats[9].xa - before.xa,game.stats[8].xg - scorer.xg))
	game.kickoff(0)
	game.shoot(9,"chip")
	assert(game.flight.y > 6)
	game.kickoff(0)
	game.shoot(9,"power")
	assert(game.flight.length() > 33 and is_equal_approx(game.flight.y,2.4))
	for height in [1.6,0.7]:
		game.kickoff(0)
		game.players[8].position.x = 30
		game.pass_to(9,8,true)
		game.players[8].position = Vector3(42,0,0)
		game.ball.position = Vector3(42,height,0)
		game.flight = Vector3(9,-1,0)
		var attempts = game.stats[8].shots
		game.move_ball(1.0/60)
		assert(game.stats[8].shots == attempts + 1)
		assert(game.players[8].event == ("header" if height>1 else "volley"))
	game.kickoff(0)
	game.stats[12].yellows = 0
	for card in 2:
		game.slide_player = 12
		game.sliding = 0.32
		game.award_foul(12)
		assert(game.stats[12].yellows == card+1)
	assert(game.stats[12].reds == 1 and not game.players[12].visible)
	assert(game.nearest(1,game.spot(12)) != 12)
	assert(game.stats[12].minutes == 46)
	print("Added time, stats, shot types, passes, aerial play, cards passed")
