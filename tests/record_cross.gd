extends SceneTree

func _initialize():
	call_deferred("run")

# Record the first two attempts of the playable session in real simulation time.
func run():
	var path = OS.get_environment("FE_FRAMES")
	assert(DisplayServer.get_name()!="headless" and path!="")
	var app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	app.start_game("practice")
	var g = app.game
	g.set_physics_process(false)
	seed(41)
	var frame = 0
	var ready_frames = 0
	while g.attempt<=2 and frame<330:
		if g.waiting:
			ready_frames+=1
			if ready_frames==12:
				Input.action_press("lob")
				ready_frames = 0
		for tick in 3:
			g._physics_process(1.0/60)
		Input.action_release("lob")
		await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_jpg(path+"/%04d.jpg"%frame,0.94)==OK)
		frame+=1
	assert(g.deliveries==2)
	print("Captured ",frame," frames with ",g.deliveries," deliveries")
	quit()
