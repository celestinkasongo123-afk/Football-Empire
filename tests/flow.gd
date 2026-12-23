extends SceneTree
var app
func _initialize():
	call_deferred("run")

func capture(id):
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var path = OS.get_environment("FE_CAPTURE")
	if path != "":
		assert(root.get_texture().get_image().save_png(path+"/"+id+".png")==OK)

func run():
	assert(OS.get_environment("FE_TEST")=="1","Use isolated data and FE_TEST=1")
	app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	await capture("menu")
	assert(app.first.has_focus())
	assert(app.first.find_valid_focus_neighbor(SIDE_RIGHT).photo==1)
	assert(app.first.find_valid_focus_neighbor(SIDE_TOP).tab)
	app.options.panel(app)
	app.options.change(app,"quality")
	await capture("settings")
	app.open_career("player")
	assert(app.page=="profile")
	app.creator.name_field.text = "Alex Rivera"
	app.creator.step("shade",3)
	app.creator.step("cut")
	app.creator.step("style")
	await process_frame
	for frame in 3:
		await process_frame
	await capture("creation")
	app.creator.preview.zoom()
	await process_frame
	await process_frame
	await capture("portrait")
	app.creator.draw(3)
	app.creator.step("foot")
	app.creator.step("height_cm")
	app.creator.step("shirt")
	await process_frame
	await process_frame
	await capture("biography")
	app.creator.save()
	assert(app.career.squad()[9].foot=="Left")
	app.club_ui.transfers(app)
	await capture("transfers")
	assert(not app.career.offers.is_empty())
	app.club_ui.checkpoint(app)
	app.club_ui.sign_offer(app,0)
	assert(app.career.club_id!=0)
	app.club_ui.calendar(app)
	await capture("calendar")
	app.club_ui.development(app)
	await capture("development")
	app.simulate()
	app.simulate()
	app.train()
	app.tactics()
	assert(app.page=="tactics" and app.first.has_focus())
	await capture("tactics")
	app.tactics_ui.shift(app,1)
	assert(app.career.tactic!=0 and app.first.has_focus())
	app.hub()
	await process_frame
	await process_frame
	await capture("career")
	assert(app.first.has_focus() and app.first.find_valid_focus_neighbor(SIDE_TOP).tab)
	app.hub("League")
	await capture("table")
	app.hub("Season")
	await capture("season")
	app.hub("Squad")
	assert(app.page=="formation" and app.formation.cards[9].has_focus())
	await capture("club")
	app.formation.cards[9].pressed.emit()
	app.formation.cards[15].grab_focus()
	assert(app.formation.selected==9 and app.formation.cards[9].pinned)
	await capture("comparison")
	# The overall is rolled in the creator. A trusted player starts whatever came up.
	app.career.trust = 100
	app.career.fitness = 100
	app.career.skill = maxf(app.career.skill,85)
	app.career.squad()[9].rating = 85
	app.start_game("player",true)
	await process_frame
	await capture("stadium")
	assert(app.game.minute==0)
	app.reports.lineups(app)
	await capture("lineups")
	app.preview_match()
	app.hud()
	await physics_frame
	Input.action_press("right")
	for n in 12:
		await physics_frame
	Input.action_release("right")
	assert(app.game.controlled==9)
	assert(app.game.stats[9].distance > 0.0)
	await capture("broadcast")
	app.game.camera_name = "Chase"
	app.game.update_camera(1.0)
	await capture("chase")
	app.game.pass_to(9,app.game.receiver(9),false)
	for i in 240:
		app.game._physics_process(1.0/60)
	await capture("play")
	app.pause()
	app.start_replay()
	assert(app.page=="replay")
	await capture("replay")
	app.stop_replay()
	app.show_stats()
	await capture("ratings")
	app.return_from_stats()
	var initial_plan = app.game.strategy
	app.change_plan()
	assert(app.game.strategy != initial_plan)
	var minute = app.game.minute
	await physics_frame
	assert(app.game.minute == minute)
	app.hud()
	# Play through full time using the same fixed step as the match.
	seed(321)
	for tick in 18000:
		if app.game.over: break
		app.game._physics_process(1.0/60)
		if app.game.message=="Half time" and not app.interval_seen:
			app._process(0)
			if app.page=="replay":
				# A chance just before the break is shown first.
				app.stop_replay()
				app._process(0)
			assert(app.page=="pause")
			await capture("halftime")
			app.hud()
	assert(app.interval_seen)
	assert(app.page=="result")
	await capture("result")
	app.show_stats()
	await capture("statistics")
	app.return_from_stats()
	assert(app.career.week==4)
	app.leave()
	app.title()
	app.open_career("player")
	assert(app.career.week==4 and app.career.squad()[9].style==1 and app.career.squad()[9].name=="Alex Rivera")
	app.archive_screen()
	for n in range(app.career.week,app.career.rounds()+1):
		app.career.simulate()
	assert(app.career.season==2)
	for tab in ["Legacy","Rankings","Awards","News"]:
		app.legacy_ui.show_panel(app,tab)
		await capture(tab.to_lower())
	app.club_ui.restore(app,false)
	assert(app.career.club_id==0 and app.career.week==1)
	app.open_career("manager")
	await capture("manager")
	app.hub("Squad")
	var replacement = app.career.squad()[13].id
	app.formation.cards[1].pressed.emit()
	app.formation.cards[13].pressed.emit()
	app.open_career("manager")
	assert(app.career.squad()[1].id==replacement)
	app.lineup_screen(1)
	var sub = app.career.squad()[12].name
	assert(not app.career.select_starter(0,12))
	app.replace_player(1,12)
	app.open_career("manager")
	assert(app.career.match_squads()[1].name==sub)
	app.simulate()
	assert(app.career.week==2)
	app.start_game("manager")
	app.game.minute = 55.0
	app.pause()
	app.club_ui.bench(app,3)
	await capture("substitutions")
	app.club_ui.make_change(app,3,13)
	assert(app.game.used_reserves==[13])
	app.leave()
	app.selection.choose(app,"quick")
	app.selection.cycle(app,0,true)
	app.selection.cycle(app,1,true)
	app.selection.cycle(app,1,true)
	await process_frame
	await process_frame
	await capture("kits")
	app.selection.confirm(app)
	assert(app.match_ids==[56,81])
	app.hud()
	await physics_frame
	await capture("exhibition")
	app.leave()
	assert(app.page=="title")
	app.queue_free()
	await process_frame
	await process_frame
	print("UI and save flow passed")
	quit()
