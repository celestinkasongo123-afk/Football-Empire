extends SceneTree
const Cup = preload("res://career/cups.gd")
func _initialize():
	call_deferred("run")
func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c = a.career
	c.begin("manager",12,c.Universe.lists[12].find("be.rsc-anderlecht"))
	for i in 5: c.advance(5,0,0,0)
	var league = c.archive.duplicate(true)
	for key in ["be.1","Champions League"]:
		var f = Cup.fixture(c,key)
		assert(not f.is_empty())
		a.global_ui.cups(a,"be.1",1,0 if key=="be.1" else 1)
		if key=="Champions League": await capture("cupentry")
		a.start_game(c.mode,false,f)
		assert(a.game.players.size()==22 and a.rival==f.opponent)
		assert(a.game.lineup[11].id==f.roster[0].id)
		a.game.set_physics_process(false)
		for tick in 120: a.game._physics_process(1.0/60)
		if key=="Champions League": await capture("cupmatch")
		a.game.home=3
		a.game.away=1
		a.game.finished.emit(3,1,0,0)
		assert(a.cup_fixture.winner==c.club)
		a.leave()
		assert(c.resume("manager") and c.week==6 and c.archive==league)
		assert(Cup.fixture(c,key).is_empty() and c.cups[1][key].games.size()==4)
	c.simulate()
	assert(c.cups[1]["Champions League"].games.size()==4)
	print("Domestic and European live lineups, 120 ticks, forced result, reload and duplicate prevention passed")
	quit()
func capture(title):
	var path = OS.get_environment("FE_CAPTURE")
	if path=="": return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path+"/"+title+".png")
