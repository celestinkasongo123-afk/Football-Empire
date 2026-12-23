extends SceneTree

# Opens every menu screen with a prepared career and saves a picture of each.
# FE_CAPTURE names the output folder. FE_VIEWS limits the set, comma separated.
var app
var views := PackedStringArray()

func _initialize():
	call_deferred("run")

func shot(id: String, open: Callable):
	if not views.is_empty() and id not in views: return
	open.call()
	await process_frame
	var guard := 0
	while app.faces.active and (app.faces.current != "" or not app.faces.queue.is_empty()) and guard < 240:
		guard += 1
		await process_frame
	for i in 3: await process_frame
	var path := OS.get_environment("FE_CAPTURE")
	if path != "" and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(path+"/"+id+".png")==OK)
	print("screen ",id)

func need(ids: Array) -> bool:
	return views.is_empty() or ids.any(func(id): return id in views)

func play(minutes: float):
	seed(321)
	for tick in 60*240:
		if app.game.over or app.game.minute >= minutes: break
		app.game._physics_process(1.0/60)

func run():
	assert(OS.get_environment("FE_TEST")=="1","Use isolated data and FE_TEST=1")
	views = OS.get_environment("FE_VIEWS").split(",",false)
	app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	await shot("home_new",app.title)
	await shot("settings",app.options.panel.bind(app))
	await shot("controls",app.guide.bind(app.title))
	await shot("select_quick",func():
		app.selection.sides = [0,7]
		app.selection.choose(app,"quick"))
	await shot("select_player",func():
		app.selection.sides = [13,1]
		app.selection.choose(app,"player"))
	await shot("existing",func(): app.selection.players(app))
	app.selection.sides = [0,1]
	app.career.use_new_slot("player")
	app.career.begin("player",0,0,false)
	await shot("create_look",app.profile.bind(true))
	await shot("create_bio",func():
		app.profile(true)
		app.draw_profile(1))
	app.profile(true)
	app.identity.text = "Alex Rivera"
	app.save_name()
	var c = app.career
	await shot("season_new",app.hub.bind("Season"))
	for i in 6:
		c.train(1)
		c.simulate()
	await shot("home",app.title)
	await shot("central",app.hub)
	await shot("league",app.hub.bind("League"))
	await shot("results",app.hub.bind("Results"))
	await shot("squad",app.hub.bind("Squad"))
	await shot("compare",func():
		app.hub("Squad")
		app.formation.cards[9].pressed.emit()
		app.formation.cards[15].grab_focus())
	await shot("calendar",func(): app.club_ui.calendar(app))
	await shot("development",func(): app.club_ui.development(app))
	await shot("transfers",func():
		c.week = 13
		c.Market.recruit(c)
		app.club_ui.transfers(app))
	await shot("review",func():
		if c.offers.is_empty(): app.club_ui.transfers(app)
		else: app.club_ui.review(app,0))
	await shot("log",func(): app.club_ui.log_screen(app))
	c.week = 7
	await shot("saves",func(): app.club_ui.saves(app))
	await shot("confirm",func(): app.club_ui.confirm_load(app,false))
	await shot("edit",app.profile)
	if need(["preview","lineups","hud","pause","report","timeline","replay","result","result_report"]):
		app.options.venue = 1
		app.options.weather = 4
		app.start_game("player",true)
		await shot("preview",app.preview_match)
		await shot("lineups",func(): app.reports.lineups(app))
		app.preview_match()
		app.hud()
		play(31.0)
		await shot("hud",func(): app._process(.016))
		await shot("pause",app.pause)
		await shot("report",app.show_stats)
		await shot("timeline",func(): app.reports.timeline(app))
		app.return_from_stats()
		app.hud()
		for frame in 150:
			app.game._physics_process(1.0/60)
			app.game.update_camera(1.0/60)
		app.pause()
		await shot("replay",app.start_replay)
		app.stop_replay()
		app.hud()
		app.interval_seen = true
		if need(["result","result_report"]):
			play(200.0)
		await shot("result",func(): pass)
		if app.page=="result":
			await shot("result_report",app.show_stats)
			app.return_from_stats()
			app.leave()
		else:
			app.leave()
	if need(["night","goal","halftime","quick_result"]):
		app.options.venue = 1
		app.options.weather = 4
		app.selection.sides = [0,6]
		app.selection.kind = "quick"
		app.start_game("quick",true)
		app.hud()
		play(12.0)
		await shot("night",func(): app._process(.016))
		var g = app.game
		g.set_physics_process(false)
		await shot("goal",func():
			g.home += 1
			g.stats[8].goals += 1
			g.record_event("goal",8)
			g.say("GOAL!",3.0)
			app._process(.016)
			app._process(.016))
		g.set_physics_process(true)
		app.interval_seen = false
		for tick in 60*400:
			if app.page=="pause" or g.over: break
			g._physics_process(1.0/60)
			app._process(1.0/60)
		await shot("halftime",func(): pass)
		app.hud()
		if need(["quick_result"]): play(200.0)
		await shot("quick_result",func(): pass)
		app.leave()
	if need(["practice","practice_results"]):
		app.options.weather = 0
		app.start_game("practice")
		await shot("practice",func(): app._process(.016))
		await shot("practice_results",func(): app.drill_results(7,3))
		app.leave()
	if need(["shootout","kick"]):
		await _shootout()
	await shot("absent",app.global_ui.absent.bind(app))
	await shot("retirement",func(): app.club_ui.retirement(app))
	await shot("error",func():
		app.career = c.get_script().new()
		var file = FileAccess.open(c.slot_path("player",7),FileAccess.WRITE)
		file.store_string("damaged")
		file.close()
		app.open_career("player",7))
	app.career = c
	if need(["season","records","awards","legacy","rankings","news","archive","world","cups","worldresults","international","clubcups"]):
		while c.season<3 or c.week<9: c.simulate()
	await shot("season",app.hub.bind("Season"))
	await shot("records",app.hub.bind("Records"))
	await shot("archive",app.archive_screen)
	for id in ["Legacy","Rankings","Awards","News"]:
		await shot(id.to_lower(),func(): app.legacy_ui.show_panel(app,id))
	await shot("world",func(): app.global_ui.show_panel(app))
	await shot("worldresults",func(): app.global_ui.show_panel(app,1,1))
	await shot("cups",func(): app.global_ui.cups(app,c.competition_key,2,0))
	await shot("international",func(): app.global_ui.international(app,c.competition_key))
	await shot("clubcups",func(): app.global_ui.club_record(app,c.competition_key))
	await shot("search",func(): app.global_ui.archive(app))
	await shot("select_saves",func(): app.selection.choose(app,"player"))
	if need(["biography","abroad"]):
		var real = preload("res://career/career.gd").new()
		var place = real.Universe.keys.find("es.real-madrid-cf")
		app.selection.start_registered(app,place,8)
		await shot("biography",func(): app.selection.biography(app))
		await shot("abroad",func():
			var career = app.career
			career.week = 1
			career.skill = 82.0
			for index in range(1,career.world.size()+1):
				var key = career.world.keys()[index-1]
				for n in career.world[key].rosters.size():
					if not career.Universe.terms(career,key,n).is_empty():
						app.global_ui.offer(app,index,n,3)
						return)
	if need(["manager","xi","bench","scouting","exchange","select_club"]):
		await shot("select_club",func():
			app.selection.sides = [30,31]
			app.selection.kind = "manager"
			app.selection.panel(app))
		app.career = preload("res://career/career.gd").new()
		app.career.use_new_slot("manager")
		app.career.begin("manager",0,3)
		await shot("manager",app.hub)
		await shot("xi",app.lineup_screen.bind(1))
		await shot("scouting",func(): app.global_ui.show_panel(app,1,2))
		await shot("exchange",func(): app.global_ui.offer(app,1,0,2))
		if need(["bench"]):
			app.start_game("manager")
			app.game.minute = 55.0
			app.pause()
			await shot("bench",func(): app.club_ui.bench(app,3))
			app.leave()
	print("Screen captures complete")
	quit()

func _shootout():
	var held = app.career
	app.career = held.get_script().new()
	app.career.use_new_slot("player")
	app.career.begin("player",12,app.career.Universe.lists[12].find("be.rsc-anderlecht"))
	app.career.set_origin(2,"Right","DR Congo","ST")
	for i in 5: app.career.simulate()
	app.start_game("player",false,preload("res://career/cups.gd").fixture(app.career,"Africa Cup of Nations"))
	if app.game==null or app.cup_fixture.is_empty():
		print("no cup fixture for a shootout")
	else:
		var g = app.game
		g.set_physics_process(false)
		g.second_half = true
		for n in 3:
			g.delay = 0
			g.minute = 90+15*n
			g._physics_process(1.0/60)
		app.shootout.rng.seed = 411
		for scored in [true,true,false,true,true]: app.shootout.record(scored)
		app.shootout.panel(app)
		await shot("shootout",func(): pass)
		app.shootout.kick(app,2)
		for i in 78: app.shootout.tick(app,1.0/60)
		await shot("kick",func(): pass)
		app.leave()
	app.career = held
