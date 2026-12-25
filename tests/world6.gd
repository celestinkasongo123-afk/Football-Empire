extends SceneTree
const U = preload("res://career/universe.gd")
func _initialize():
	call_deferred("run")
func capture(name):
	if DisplayServer.get_name()=="headless" or OS.get_environment("FE_CAPTURE").is_empty(): return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(OS.get_environment("FE_CAPTURE")+"/"+name+".png")==OK)
func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c = a.career
	assert(U.groups.size()==27 and U.keys.size()==478)
	for i in range(3,U.groups.size()):
		c.begin("manager",i,1,false)
		assert(c.world.size()==23)
		var seen = {}
		for r in c.rounds():
			var teams = []
			for f in c.fixtures(r+1):
				assert(f[0]!=f[1] and f[0] not in teams and f[1] not in teams)
				teams.append_array(f)
				var pair = Vector2i(f[0],f[1])
				assert(not seen.has(pair))
				seen[pair] = true
			assert(teams.size()==c.CLUBS.size())
		assert(not c.match_date().is_empty())
	c.begin("manager",3,0)
	assert(c.rounds()==38)
	var id = c.world["de.1"].rosters[0][8].id
	assert(U.sign_player(c,"de.1",0) and c.resume("manager"))
	assert(c.squad()[16].id==id and not U.sign_player(c,"de.1",0))
	for i in 12: c.simulate()
	assert(c.resume("manager") and c.world["en.2"].round>0)
	a.hub()
	await capture("league")
	a.global_ui.show_panel(a,0,2)
	await capture("history")
	a.global_ui.show_panel(a,1,0)
	await capture("world")
	a.global_ui.show_panel(a,1,3)
	await capture("scouting")
	a.club_ui.calendar(a)
	await capture("fixtures")
	for i in 26: c.simulate()
	assert(c.season==2 and c.week==1 and c.archive.size()==380 and c.resume("manager"))
	c.simulate()
	assert(c.world["br.1"].legacy.honours.size()>=1)
	a.selection.sides = [36,37]
	a.selection.choose(a,"quick")
	await capture("selection")
	c.begin("player",3,0)
	c.set_origin(0,"Right","England")
	a.start_game("player",true)
	assert(a.page=="global" and not a.game)
	c.simulate()
	assert(not c.legacy.lifetime.has(10))
	c.set("trust",42)
	c.squad()[9].age = 18
	c.fitness = 65
	a.start_game("player",true)
	assert(a.game.minute==75 and a.game.stats[9].minutes==15)
	await capture("bench")
	a.leave()
	print("World schedules, overseas signing, 38 rounds, migration-free reload and selection passed")
	quit()
