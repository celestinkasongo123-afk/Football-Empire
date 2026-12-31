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

func club(key: String) -> int:
	return app.career.Universe.keys.find(key)

func begin(mode: String, key: String):
	var u = app.career.Universe
	var d = u.locate(club(key))
	app.career = preload("res://career/career.gd").new()
	app.career.use_new_slot(mode)
	app.career.begin(mode,d,club(key)-u.offsets[d])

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
		app.selection.sides = [club("de.borussia-dortmund"),club("de.fc-bayern-munchen")]
		app.selection.choose(app,"quick"))
	await shot("select_player",func():
		app.selection.sides = [club("it.ac-milan"),37]
		app.selection.choose(app,"player"))
	await shot("leagues",func(): app.selection.leagues(app,0))
	await shot("existing",func(): app.selection.players(app))
	app.selection.sides = [36,37]
	app.career.use_new_slot("player")
	app.career.begin("player",3,1,false)
	await shot("create_look",app.profile.bind(true))
	await shot("create_shape",func():
		app.profile(true)
		app.creator.value.shade = 5
		app.creator.value.cut = 11
		app.creator.value.area = 2
		app.creator.pulls[9] = .6
		app.creator.pulls[12] = -.4
		app.creator.draw(1))
	await shot("create_hair",func():
		app.profile(true)
		app.creator.value.merge({"shade":6,"cut":13,"beard":8,"hair_colour":0,"look":3},true)
		app.creator.draw(2))
	await shot("create_body",func():
		app.profile(true)
		app.creator.draw(3))
	await shot("create_kit",func():
		app.profile(true)
		app.creator.name_field.text = "Alex Rivera"
		app.creator.value.merge({"shirt":76,"boot_tone":7,"boot_accent":9,"sleeves":1,"headband":1,"cut":6,"beard":4},true)
		app.creator.draw(4))
	await shot("create_bio",func():
		app.profile(true)
		app.creator.draw(5))
	app.profile(true)
	app.creator.name_field.text = "Alex Rivera"
	app.creator.save()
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
		app.selection.sides = [club("de.borussia-dortmund"),club("de.fc-bayern-munchen")]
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
	if need(["season","records","awards","awards_race","awards_awards","awards_evenings","awards_months","awards_records","tailor","legacy","rankings","news","archive","world","cups","worldresults","international","clubcups"]):
		while c.season<3 or c.week<9: c.simulate()
	await shot("season",app.hub.bind("Season"))
	await shot("records",app.hub.bind("Records"))
	await shot("archive",app.archive_screen)
	for id in ["Legacy","Rankings","Awards","News"]:
		await shot(id.to_lower(),func(): app.legacy_ui.show_panel(app,id))
	for id in app.awards_ui.TABS: await shot("awards_"+id.to_lower(),func(): app.awards_ui.show(app,id))
	await shot("tailor",func(): app.life_ui.open(app,"Suits"))
	await shot("world",func(): app.global_ui.show_panel(app))
	await shot("worldresults",func(): app.global_ui.show_panel(app,1,1))
	await shot("cups",func(): app.global_ui.cups(app,c.competition_key,2))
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
			app.selection.sides = [club("es.fc-barcelona"),37]
			app.selection.kind = "manager"
			app.selection.panel(app))
		app.career = preload("res://career/career.gd").new()
		app.career.use_new_slot("manager")
		app.career.begin("manager",6,3)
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
	await _career()
	await _academy()
	await _match_day()
	print("Screen captures complete")
	quit()

## Contract talks, agent, loans, inbox and the manager's free agent market.
func _career():
	var held = app.career
	if need(["contract","inbox","coach","training","talks","agent","country","milestones","loan","bid","incentive"]):
		begin("player","be.rsc-anderlecht")
		var c = app.career
		c.set_origin(2,"Right","DR Congo","ST")
		await shot("contract",func(): app.club_ui.review(app,0,3,true))
		for i in 2: c.simulate()
		await shot("training",func(): app.club_ui.pathway(app,0))
		await shot("talks",func(): app.club_ui.pathway(app,1))
		await shot("agent",func(): app.club_ui.pathway(app,2))
		await shot("country",func(): app.club_ui.pathway(app,3))
		await shot("coach",func():
			app.club_ui.Coach.start(c,true)
			c.trust = 80
			c.advance(2,0,1,1)
			c.advance(1,1,0,0)
			app.club_ui.coach_review(app))
		await shot("inbox",func(): app.club_ui.inbox(app))
		await shot("milestones",func(): app.club_ui.pathway(app,4))
		begin("player","be.rsc-anderlecht")
		c = app.career
		c.set_origin(2,"Right","DR Congo","ST")
		c.Pathway.loan(c,c.Pathway.hosts(c)[0],true)
		c.trust = 90
		for i in 2: c.advance(1,0,1,0)
		await shot("loan",func(): app.club_ui.loan_report(app))
		for i in 2: c.advance(2,0,1,1)
		await shot("bid",func(): app.club_ui.loan_report(app))
	if need(["agents","manager_hub"]):
		begin("manager","de.borussia-dortmund")
		await shot("manager_hub",app.hub)
		await shot("agents",func(): app.club_ui.agents(app,2,0))
	app.career = held

func _academy():
	if not need(["academy_hub","academy","mentors","trial","academy_table","academy_fixtures","academy_squads","golden_boot","graduates","academy_history","academy_contract","academy_round","youth_hub","graduate_hub","academy_cup"]): return
	var held = app.career
	begin("player","de.borussia-dortmund")
	var c = app.career
	c.set_origin(0,"Right","Germany","ST")
	var ui = app.academy_ui
	await shot("academy_hub",app.hub)
	await shot("mentors",func(): ui.mentors(app))
	ui.enrol(app,0)
	for i in 2: c.simulate([3,1,1,0])
	c.fitness = 90
	await shot("youth_hub",app.hub)
	await shot("academy",func(): ui.show(app))
	for i in 5:
		c.train()
		c.simulate([2,0,1,1] if i%2 else [1,1,0,0])
	await shot("trial",func(): ui.trial(app))
	await shot("academy_table",func(): ui.details(app,true))
	await shot("academy_history",func(): ui.details(app,false))
	await shot("academy_fixtures",func(): ui.calendar(app))
	await shot("academy_squads",func(): ui.scouts(app))
	await shot("golden_boot",func(): ui.leaders(app))
	await shot("academy_contract",func(): ui.contract(app))
	await shot("academy_round",app.simulate)
	if need(["graduates","graduate_hub","academy_cup"]):
		while c.week<c.rounds(): c.simulate([3,0,1,0])
		await shot("academy_cup",func(): ui.calendar(app))
		c.simulate([3,0,1,0])
		app.Academy.promote(c)
		for i in 3: c.simulate()
		await shot("graduates",func(): ui.graduates(app))
		await shot("graduate_hub",app.hub)
	app.career = held

## League colours, club grounds and kit choice around a match.
func _match_day():
	if not need(["ground","kits","kits_keepers","ground_end","hud_pl","hud_es","hud_de","hud_it","academy_ground","cup_brand","trial_result","objectives","objectives_result"]): return
	var held = app.career
	app.options.venue = 0
	app.options.weather = 4
	app.selection.kind = "quick"
	for item in [["hud_pl","en.liverpool-fc","en.manchester-city-fc"],["hud_es","es.real-madrid-cf","es.fc-barcelona"],["hud_de","de.borussia-dortmund","de.fc-bayern-munchen"],["hud_it","it.ac-milan","it.juventus-fc"]]:
		var extra = ["ground","ground_end","kits","kits_keepers"] if item[0]=="hud_de" else []
		if not need([item[0]]+extra): continue
		app.selection.sides = [club(item[1]),club(item[2])]
		app.start_game("quick",true)
		if extra:
			await shot("ground",func(): pass)
			await shot("ground_end",app.next_angle)
			await shot("kits",func(): app.wardrobe.open(app))
			await shot("kits_keepers",func(): app.wardrobe.toggle(app))
		app.hud()
		play(8.0)
		await shot(item[0],func(): app._process(.016))
		app.leave()
	if need(["academy_ground","trial_result"]):
		begin("player","en.chelsea-fc")
		var c = app.career
		c.set_origin(0,"Right","England","AM")
		for i in 4: c.simulate([3,0,1,0])
		app.options.weather = 0
		app.start_game("player",true,app.Academy.fixture(c))
		await shot("academy_ground",func(): pass)
		app.leave()
		app.start_game("player",true,app.Academy.trial_fixture(c))
		app.hud()
		app.game.stats[9].completed = 6
		app.game.over = true
		await shot("trial_result",func(): app.result(1,2,0,0))
		app.leave()
		app.options.weather = 4
	if need(["objectives","objectives_result","cup_brand"]):
		begin("player","be.rsc-anderlecht")
		var c = app.career
		c.set_origin(2,"Right","DR Congo","ST")
		c.trust = 80
		app.start_game("player",false)
		play(9.0)
		await shot("objectives",func(): app._process(.016))
		var line = app.game.stats[9]
		line.completed = 5
		line.on_target = 1
		app.game.over = true
		await shot("objectives_result",func(): app.result(app.game.home,app.game.away,app.game.goals,app.game.assists))
		app.leave()
		while c.week<6: c.simulate()
		await shot("cup_brand",func(): app.global_ui.cups(app,c.competition_key,1,"World Cup"))
	app.career = held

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
			g.whistle.at_once()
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
