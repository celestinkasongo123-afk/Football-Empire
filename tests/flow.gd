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
	app.open_career("player")
	app.profile()
	app.identity.text = "Alex Rivera"
	app.save_name()
	app.train()
	app.tactics()
	await capture("career")
	app.hub("Squad")
	app.start_game("player")
	await physics_frame
	Input.action_press("right")
	for n in 12:
		await physics_frame
	Input.action_release("right")
	assert(app.game.players[9].position.x > -0.6)
	await capture("broadcast")
	app.game.camera_name = "Chase"
	app.game.update_camera(1.0)
	await capture("chase")
	app.game.pass_to(9,app.game.receiver(9),false)
	for i in 240:
		app.game._physics_process(1.0/60)
	await capture("play")
	app.pause()
	var minute = app.game.minute
	await physics_frame
	assert(app.game.minute == minute)
	app.hud()
	app.game.delay = 0
	app.game.minute = 89.999
	await physics_frame
	await physics_frame
	assert(app.page=="result")
	app.leave()
	app.title()
	app.open_career("player")
	assert(app.career.week==2 and app.career.squad()[9].name=="Alex Rivera")
	app.archive_screen()
	app.open_career("manager")
	app.lineup_screen(1)
	var sub = app.career.squad()[12].name
	assert(not app.career.select_starter(0,12))
	app.replace_player(1,12)
	app.open_career("manager")
	assert(app.career.match_squads()[1].name==sub)
	app.simulate()
	assert(app.career.week==2)
	app.start_game("quick")
	app.leave()
	assert(app.page=="title")
	app.queue_free()
	await process_frame
	await process_frame
	print("UI and save flow passed")
	quit()
