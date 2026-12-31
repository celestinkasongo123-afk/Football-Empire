extends SceneTree
# Recorded movement, the ball in a goalkeeper's hands, saves that start before
# the ball arrives, the spin move and the run after a goal.

const Motion := preload("res://world/motion.gd")
const DT := 1.0/60

func _initialize():
	call_deferred("run")

func run():
	var pose: Array[Quaternion] = []
	pose.resize(Motion.JOINTS)
	Motion.clip("walk")
	var names: Array = Motion.clips.keys()
	assert(names.size() >= 39)
	for key in names:
		var clip := Motion.clip(key)
		assert(clip.count > 12 and clip.hips.size() == clip.count and clip.turns.size() == clip.count*Motion.JOINTS)
		for step in clip.count*2:
			var hips := Motion.sample(clip,step*.5,false,step%2 == 0,pose)
			assert(hips.is_finite() and hips.y > .08 and hips.y < 1.6)
			for q in pose: assert(absf(q.length()-1) < .01)
	# Faster gaits cover more ground a cycle, and a mirrored pose swaps the legs.
	assert(Motion.clip("walk").span < Motion.clip("jog").span and Motion.clip("jog").span < Motion.clip("sprint").span)
	var other: Array[Quaternion] = pose.duplicate()
	Motion.sample(Motion.clip("jog"),4,true,false,pose)
	Motion.sample(Motion.clip("jog"),4,true,true,other)
	assert(absf(pose[3].x-other[8].x) < .0001 and absf(pose[3].y+other[8].y) < .0001)

	# Feet travel backwards at the speed the body moves forwards.
	var man := preload("res://world/athlete.gd").new()
	root.add_child(man)
	man.setup(0,10,0,1,2,{"height_cm":182,"weight_kg":76})
	for speed in [1.2,3.0,5.5,8.0]:
		man.position = Vector3.ZERO
		var before := [null,null]
		var sum := 0.0
		var count := 0
		for frame in 300:
			man.position.z -= speed*DT
			man.animate(speed,DT,false)
			for i in 2:
				var sole: Vector3 = man.feet[i].global_transform*Vector3(0,-.06,-.10)
				var at := Vector2(sole.z-man.position.z,sole.y)
				if frame > 90 and before[i] != null and at.y < .045 and before[i].y < .045:
					sum += (at.x-before[i].x)/DT
					count += 1
				before[i] = at
		assert(count > 20 and absf(sum/count-speed) < speed*.2)
	man.queue_free()

	preload("res://game/controls.gd").install()
	seed(5)
	var game := preload("res://game/match.gd").new()
	game.configure("player",80,0)
	root.add_child(game)
	game.set_physics_process(false)
	# A shot into the corner: the goalkeeper goes before it gets there.
	clear_out(game)
	game.players[11].position = Vector3(50.5,0,0)
	shoot_at(game,Vector3(32,.4,0),Vector3(26,3.4,4.5))
	var left := 9.0
	for frame in 60:
		game._physics_process(DT)
		if game.players[11].event in game.players[11].DIVES:
			left = (50.5-game.ball.position.x)/26.0
			break
	assert(left > .05 and left < .4)

	# Straight at him: caught, carried in the hands, then thrown or kicked away.
	clear_out(game)
	game.players[11].position = Vector3(50.5,0,0)
	shoot_at(game,Vector3(36,.3,0),Vector3(15,3.2,0))
	for frame in 80:
		game._physics_process(DT)
		if game.cradled == 11: break
	assert(game.possession == 11 and game.cradled == 11 and game.stats[11].saves == 1)
	for frame in 40: game._physics_process(DT)
	var drawn: Node3D = game.ball.get_child(0)
	assert(drawn.global_position.distance_to(game.players[11].hands()) < .05)
	assert(drawn.global_position.y > .5 and game.ball.position.y < .2)
	assert(game.ground().distance_to(game.spot(11)) < .8)
	for frame in 700:
		game._physics_process(DT)
		if game.possession != 11: break
	assert(game.possession != 11 and game.cradled == -1)
	for frame in 30: game._physics_process(DT)
	assert(drawn.position.length() < .001)

	# The spin needs a run, helps against a tackle and has to recover.
	clear_out(game)
	game.controlled = 9
	game.players[9].position = Vector3.ZERO
	game.give(9,Vector3.ZERO)
	game.skill_rest = 0.0
	game.velocity[9] = Vector3.ZERO
	game.tricks.stars[9] = 4
	game.spin_move(9)
	assert(game.skill_by != 9)
	game.velocity[9] = Vector3(5,0,0)
	game.spin_move(9)
	assert(game.skill_by == 9 and game.players[9].event == "trick" and game.tricks.act.id == "roulette" and game.skill_time > .5)
	var won := [0,0]
	for round in 2:
		game.skill_time = .7 if round else -1.0
		seed(11)
		for n in 400: won[round] += int(game.wins_ball(16,false,false,false))
	assert(won[1] < won[0]*.7)
	game.skill_time = -1.0
	game.tricks.drop()
	assert(game.players[9].event == "" and game.skill_rest > 0)
	game.spin_move(9)
	assert(game.players[9].event == "")

	# Scorers run to the corner with team mates after them. Kick-off resets it.
	clear_out(game)
	game.players[9].position = Vector3(44,0,3)
	game.players[8].position = Vector3(36,0,8)
	game.last_touch = 9
	game.possession = -1
	game.shot_age = .3
	game.ball.position = Vector3(52.9,.6,0)
	game.flight = Vector3(12,0,0)
	var metres: float = game.stats[9].distance
	game.boundary()
	assert(game.message == "GOAL!" and game.stats[9].goals == 1)
	for frame in 100: game._physics_process(DT)
	assert(game.spot(9).distance_to(Vector3(44,0,3)) > 3 and game.spot(8).distance_to(game.spot(9)) < 6)
	assert(game.stats[9].distance == metres)
	for frame in 190: game._physics_process(DT)
	assert(game.message != "GOAL!" and game.spot(9).length() < 20)

	# Both devices reach the new action.
	assert(InputMap.has_action("skill"))
	var kinds := InputMap.action_get_events("skill").map(func(e): return e.get_class())
	assert("InputEventKey" in kinds and "InputEventJoypadMotion" in kinds)
	print("Recorded movement, early saves, held ball, spin move and goal run passed")
	quit()

func clear_out(game) -> void:
	game.kickoff(0)
	for i in 22:
		game.players[i].event = ""
		if i%11: game.players[i].position = Vector3(-30+i,0,-22+i*1.8)
	game.players[0].position = Vector3(-50,0,0)

func shoot_at(game, from: Vector3, speed: Vector3) -> void:
	game.give(9,from)
	game.last_touch = 9
	game.possession = -1
	game.cooldown[9] = 1.0
	game.shot_age = 0.0
	game.lofted = false
	game.rolling_pass = false
	game.ball.position = from
	game.flight = speed
