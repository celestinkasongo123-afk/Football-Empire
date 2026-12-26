extends SceneTree
func _initialize():
	call_deferred("run")

func capture(id):
	var path = OS.get_environment("FE_CAPTURE")
	if DisplayServer.get_name()!="headless" and path!="":
		await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(path+"/"+id+".png")==OK)

func run():
	var app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	app.start_game("practice")
	var g = app.game
	g.set_physics_process(false)
	g.rig.zoom = 1.1
	seed(41)
	for i in 8:
		await physics_frame
		assert(g.waiting and g.attempt==i+1)
		assert(is_equal_approx(g.rig.zoom,1.1))
		assert(g.spot(g.crosser).z * (-1 if i%2==0 else 1)>16)
		g._physics_process(1.0/60)
		assert(g.waiting)
		if i==0:
			await capture("practice")
		Input.action_press("lob")
		await physics_frame
		g._physics_process(1.0/60)
		assert(not g.waiting)
		Input.action_release("lob")
		await physics_frame
		g._physics_process(1.0/60)
		assert(g.footwork.busy(g.crosser))
		for tick in 15: g._physics_process(1.0/60)
		assert(g.target==9 and g.lofted)
		for frame in 450:
			g._physics_process(1.0/60)
			if i==3 and frame==42:
				await capture("cross")
			if g.over or g.waiting:
				break
		await process_frame
	# Most crosses find a team mate. Defenders cut out some of the long ones.
	assert(app.page=="practice_results" and g.deliveries in range(4,9))
	assert(g.deliveries+g.stats.slice(11).reduce(func(sum,row): return sum+row.interceptions,0) >= 7)
	print("Practice: ",g.deliveries," of 8 crosses, ",g.home," goals")
	await capture("practice_results")
	app.retry_drill()
	assert(app.game.attempt==1 and app.game.deliveries==0)
	app.pause()
	app.hud()
	app.leave()
	assert(app.page=="training" and not app.drill)
	quit()
