extends SceneTree
const Cup = preload("res://career/cups.gd")
func _initialize():
	call_deferred("run")
func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c = a.career
	for key_name in Cup.NATIONAL:
		for country in Cup.NATIONAL[key_name]: assert(a.Kits.NATIONAL.has(country))
	c.begin("player",12,c.Universe.lists[12].find("be.rsc-anderlecht"))
	c.set_origin(2,"Right","DR Congo","ST")
	c.customize("Junior",1,1,1,1)
	for i in 5: c.simulate()
	var club = c.squad().duplicate(true)
	var key = "Africa Cup of Nations"
	a.hub()
	await capture("callup")
	var fixture = Cup.fixture(c,key)
	assert(fixture.country=="DR Congo")
	a.start_game("player",false,fixture)
	assert(a.game.players.size()==22 and a.home_name=="DR Congo")
	assert(a.game.lineup[9].id==10 and a.game.lineup[9].name=="Junior")
	for i in 22: assert(a.game.lineup[i].nation==(fixture.country if i<11 else fixture.opponent))
	a.game.set_physics_process(false)
	for tick in 150: a.game._physics_process(1.0/60)
	await capture("national")
	var frames = OS.get_environment("FE_FRAMES")
	if frames!="":
		Input.action_press("switch")
		for frame in 100:
			for tick in 3: a.game._physics_process(1.0/60)
			await process_frame
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_jpg(frames+"/%04d.jpg"%frame,0.93)==OK)
		Input.action_release("switch")
	a.game.home=3
	a.game.away=1
	a.game.finished.emit(3,1,2,1)
	assert(a.cup_fixture.winner=="DR Congo")
	a.leave()
	assert(c.resume("player") and c.squad()==club and c.week==6)
	assert(Cup.fixture(c,key).is_empty())
	c.simulate()
	var rows = Cup.record(c)
	assert(rows.size()==1 and rows[0].played and rows[0].goals==2 and rows[0].assists==1)
	a.global_ui.international(a,c.competition_key)
	await capture("caps")
	print("Live AFCON, pro identity, independent stats, reload and duplicate guard passed")
	quit()
func capture(title):
	var path = OS.get_environment("FE_CAPTURE")
	if path=="": return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path+"/"+title+".png")
