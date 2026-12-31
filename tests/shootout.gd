extends SceneTree
const Shootout = preload("res://game/shootout.gd")
func _initialize():
	call_deferred("run")
func capture(name):
	var path = OS.get_environment("FE_CAPTURE")
	if path=="": return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path+"/"+name+".png")
var frames = OS.get_environment("FE_FRAMES")
var index = 0
func movie():
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(frames+"/%04d.jpg"%index,0.94)
	index+=1

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var s = Shootout.new()
	for i in 6: s.record(i%2==0)
	assert(s.complete and s.scores==[3,0])
	s=Shootout.new()
	for i in 11: s.record(true)
	assert(not s.complete)
	s.record(false)
	assert(s.complete and s.scores==[6,5])
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c = a.career
	c.begin("player",12,c.Universe.lists[12].find("be.rsc-anderlecht"))
	c.set_origin(2,"Right","DR Congo","ST")
	c.cups[c.season] = {}	# a season with the tournaments of versions before 0.24.0
	for i in 5: c.simulate()
	var key = "Africa Cup of Nations"
	a.start_game("player",false,preload("res://career/cups.gd").fixture(c,key))
	var g = a.game
	g.set_physics_process(false)
	g.second_half=true
	for n in 3:
		g.delay=0
		g.minute=90+15*n
		g.whistle.at_once()
		g._physics_process(1.0/60)
		if n<2:
			assert(g.extra_period==n+1 and not g.over)
			if n==1: await capture("extra")
	assert(g.over and a.page=="shootout" and g.stats[9].minutes==120)
	a.set_process(false)
	await capture("spot")
	a.shootout.rng.seed=411
	var event = InputEventJoypadButton.new()
	event.pressed = true
	event.button_index = JOY_BUTTON_A
	assert(a.pad.handle(a,event) and a.shootout.active)
	a.shootout.kick(a,2)
	assert(a.shootout.aim==1)
	for i in 150:
		if i%3==0 and frames!="": await movie()
		if i==58: assert(is_equal_approx(g.ball.position.x,41.5))
		if a.shootout.active: a._process(1.0/60)
		if i==83:
			assert(g.ball.position.x>41.5 and a.shootout.active)
			await capture("strike")
	assert(a.shootout.side==1)
	await capture("shootout")
	for attempt in 100:
		if a.shootout.complete: break
		a.shootout.kick(a,0)
		for i in 150:
			if i%3==0 and frames!="" and index<100: await movie()
			if a.shootout.active: a._process(1.0/60)
	assert(a.page=="result")
	await capture("penalties")
	var winner = a.cup_fixture.winner
	assert(winner==(a.home_name if a.shootout.scores[0]>a.shootout.scores[1] else a.rival))
	a.leave()
	assert(c.resume("player") and c.week==6)
	var cup = c.cups[1][key]
	assert(cup.games[0][4]==winner and cup.games[0].size()==6)
	assert(cup.internationals[0].goals==0)
	for case in ["league","regulation","extra"]:
		var match_node = preload("res://game/match.gd").new()
		root.add_child(match_node)
		match_node.set_physics_process(false)
		match_node.knockout = case!="league"
		match_node.second_half = true
		match_node.minute = 90
		match_node.whistle.at_once()
		if case=="regulation": match_node.home=1
		match_node._physics_process(1.0/60)
		if case=="extra":
			match_node.away=1
			for limit in [105,120]:
				match_node.delay=0
				match_node.whistle.at_once()
				match_node.minute=limit
				match_node._physics_process(1.0/60)
			assert(match_node.extra_period==2)
		else: assert(match_node.extra_period==0)
		assert(match_node.over)
		match_node.queue_free()
	print("Extra periods, early clinch, sudden death, live shootout and saved winner passed")
	quit()
