extends SceneTree
# Goals, big saves and near misses are shown again without touching the match.
const DT := 1.0/60

func _initialize():
	call_deferred("run")

func play(g,seconds):
	for t in int(seconds/DT): g._physics_process(DT)

# A shot from `from` that leaves with `flight`, with everybody else far away.
func shoot(g,from,flight):
	g.kickoff(0)
	g.delay = 0
	g.restart = -1
	for i in 22: g.players[i].position = Vector3(-30+i,0,-30)
	g.players[9].position = from
	g.give(9,from)
	play(g,.5)
	g.players[9].position = from
	g.give(9,from)
	g.shoot(9)
	g.ball.position = from+Vector3(0,.2,0)
	g.flight = flight
	g.spin = 0.0

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.start_game("quick")
	a.hud()
	var g = a.game
	g.set_physics_process(false)
	var seen := []
	g.scene_ready.connect(func(kind,span): seen.append([kind,span]))
	# A goal: the ball ends up in the net, then the replay starts.
	shoot(g,Vector3(38,0,0),Vector3(24,2,2))
	play(g,1.0)
	assert(g.home==1 and g.message=="GOAL!")
	play(g,1.4)
	assert(seen.is_empty())	# The scorer celebrates first.
	play(g,1.2)
	assert(seen.size()==1 and seen[0][0]=="goal" and seen[0][1]>1.8)
	assert(absf(g.ball.position.x)>52.5 and absf(g.ball.position.x)<54.5 and g.ball.position.y<.5)
	assert(a.reel.kind=="goal" and a.reel.shooter==9)
	var minute = g.minute
	var before = g.players[9].position
	var ball = g.ball.position
	a._process(DT)
	assert(a.page=="replay" and a.automatic and g.process_mode==Node.PROCESS_MODE_DISABLED)
	assert(g.rig._passes.size()==2)
	var shown := 0.0
	var steps := 0
	while a.page=="replay" and steps<1200:
		var now = g.rig.progress()
		assert(now>=shown-.001)
		shown = now
		a._process(DT)
		steps += 1
	assert(steps>120 and steps<900 and shown>.95)
	assert(a.page=="match" and g.minute==minute and g.players[9].position==before and g.ball.position==ball and g.home==1)
	# Play waits a moment, then goes on.
	assert(g.process_mode==Node.PROCESS_MODE_DISABLED)
	for t in 40: a._process(DT)
	assert(g.process_mode==Node.PROCESS_MODE_INHERIT and a.page=="match")

	# Over the bar: a goal kick, never a goal, and a replay once it is dead.
	a.since_replay = 99.0
	shoot(g,Vector3(36,0,0),Vector3(26,7.6,1))
	play(g,1.6)
	assert(g.home==1 and seen.size()==2 and seen[1][0]=="miss",str(seen))
	assert(g.breaks.kind=="Goal kick" or g.possession==11)
	assert(a.reel.kind=="miss")
	a._process(DT)
	assert(a.page=="replay")
	for t in 30: a._process(DT)
	# Pass skips it.
	Input.action_press("pass_ball")
	await process_frame
	Input.action_press("pass_ball")
	a._process(DT)
	Input.action_release("pass_ball")
	if a.page=="replay": a.stop_replay()
	assert(a.page=="match" and not a.automatic)

	# Off means off, and goals only leaves out the rest.
	a.options.replays = 2
	a.keep_chance("goal",3.0)
	assert(a.reel.is_empty())
	a.options.replays = 1
	a.since_replay = 99.0
	a.keep_chance("save",3.0)
	assert(a.reel.is_empty())
	a.keep_chance("goal",3.0)
	assert(not a.reel.is_empty())
	a.reel = {}
	a.options.replays = 0
	# Two chances in quick succession only show one.
	a.since_replay = 3.0
	a.keep_chance("save",3.0)
	assert(a.reel.is_empty())
	# The pause menu's own replay still returns to the pause menu.
	a.pause()
	a.start_replay()
	assert(a.page=="replay" and not a.automatic)
	a.stop_replay()
	assert(a.page=="pause")
	print("Replays of goals and near misses, skipping and settings passed")
	quit()
