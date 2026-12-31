extends SceneTree

func _initialize():
	call_deferred("run")

func shot(title):
	if DisplayServer.get_name() != "headless" and OS.get_environment("FE_CAPTURE") != "":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("FE_CAPTURE")+"/"+title+".png")

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var settings = app.options
	assert(settings.weather==4) # Matches start under floodlights.
	settings.weather = 0
	settings.panel(app)
	await shot("options")
	for key in ["aa","shadows","render_scale","weather","venue","vsync","borderless","crowd"]:
		settings.change(app,key,false)
	var restored = preload("res://ui/settings.gd").new()
	restored.restore(app)
	assert(restored.aa==1 and restored.render_scale==1 and restored.weather==1 and !restored.vsync and restored.borderless)
	assert(root.msaa_3d==Viewport.MSAA_DISABLED)
	assert(is_equal_approx(root.scaling_3d_scale,.85))
	var groom = preload("res://world/groom.gd")
	settings.detail = 1
	settings.player_detail = 3
	settings.keep()
	restored.restore(app)
	assert(restored.values().player_detail=="High" and restored.values().detail=="Low" and groom.quality==2)
	restored.panel(app,"player_detail")
	assert(app.first.has_focus())
	var config = ConfigFile.new()
	assert(config.load(settings.PATH)==OK)
	config.erase_section_key("game","player_detail")
	assert(config.save(settings.PATH)==OK)
	restored.restore(app)
	assert(restored.player_detail==1 and groom.quality==0)
	settings.detail = 0
	settings.player_detail = 0
	settings.render_scale = 0
	settings.aa = 0
	settings.shadows = 0
	settings.crowd = 0
	settings.quality = 2
	app.start_game("quick")
	var arena = app.game.get_child(0)
	assert(arena.venue==1 and arena.capacity>arena.attendance and arena.attendance>0)
	app.game.view.position = Vector3(21,7,17)
	app.game.view.look_at(Vector3(-27,3,-19))
	app.game.process_mode = Node.PROCESS_MODE_DISABLED
	for weather in settings.Climate.CHOICES.size():
		settings.weather = weather
		settings.apply(app)
		var sky: Dictionary = settings.Climate.choice(weather)
		assert((arena.air.falling!=null and arena.air.falling.visible) == (sky.rain+sky.snow>0))
		await shot("venue"+str(weather))
	arena.set_atmosphere(.3)
	app.game.away = 1
	arena.set_atmosphere(.8)
	assert(arena.cheers.y == 1. and arena.screens[0].text.ends_with("1"))
	for n in range(2,8):
		var ground = preload("res://world/stadium.gd").new()
		ground.venue = n
		root.add_child(ground)
		assert(ground.venue_name == settings.Stadium.VENUES[n])
		assert((ground.capacity==0)==(n==6))
		ground.free()
	app.queue_free()
	await process_frame
	await process_frame
	print("Display settings, weather, venues and crowd reactions passed")
	quit()
