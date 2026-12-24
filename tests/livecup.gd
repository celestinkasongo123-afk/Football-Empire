extends SceneTree
const Tour = preload("res://career/tournaments.gd")
func _initialize():
	call_deferred("run")
func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c = a.career
	c.begin("manager",12,c.Universe.lists[12].find("be.rsc-anderlecht"))
	c.advance(5,0,0,0)
	var played = {}
	while c.week<c.rounds() and played.size()<2:
		for f in Tour.due(c):
			if not played.has(f.key): played[f.key] = await play(a,c,f)
		c.simulate()
	assert(played.size()==2,"A European night and a national cup: %s"%played)
	print("Domestic and European live lineups, 120 ticks, forced result, reload and duplicate prevention passed")
	quit()

func play(a,c,f):
	var league = c.archive.duplicate(true)
	var week = c.week
	for key in [f.tour]:
		var games = Tour.edition(c)[key].duplicate(true)
		a.global_ui.cups(a,"be.1",1,key)
		await capture("cupentry")
		a.start_game(c.mode,false,f)
		assert(a.game.players.size()==22 and a.rival==f.opponent)
		assert(a.game.lineup[11].id==f.roster[0].id)
		a.game.set_physics_process(false)
		for tick in 120: a.game._physics_process(1.0/60)
		await capture("cupmatch")
		a.game.home=3
		a.game.away=1
		a.game.finished.emit(3,1,0,0)
		assert(a.cup_fixture.booked and (not f.decider or a.cup_fixture.winner==c.club))
		a.leave()
		assert(c.resume("manager") and c.week==week and c.archive==league)
		assert(Tour.fixture(c,key).is_empty() and Tour.edition(c)[key]!=games)
	return true
func capture(title):
	var path = OS.get_environment("FE_CAPTURE")
	if path=="": return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path+"/"+title+".png")
