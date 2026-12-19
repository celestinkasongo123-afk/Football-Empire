extends SceneTree

# Real match, deterministic input. Step at 60 Hz independently of GPU speed.
func _initialize():
	call_deferred("run")

func run():
	var output := OS.get_environment("FE_FRAMES")
	assert(DisplayServer.get_name()!="headless" and output!="")
	var app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	app.start_game("quick")
	var g = app.game
	g.set_physics_process(false)
	g.camera_name = "Chase"
	g.update_camera(1)
	seed(26)
	Input.action_press("up")
	Input.action_press("sprint")
	for frame in 200:
		if frame==27:
			Input.action_press("pass_ball")
		if frame==28:
			Input.action_release("pass_ball")
		if frame==40:
			g.camera_name = "Dynamic"
			g.update_camera(1)
		if frame==130:
			g.camera_name = "Broadcast"
			g.update_camera(1)
		if frame>=40:
			for action in ["left","right","down","up","tackle","switch","shoot"]:
				Input.action_release(action)
			var gap = g.ground() - g.spot(g.controlled)
			var direction = gap.normalized()
			if g.possession==g.controlled:
				direction = (Vector3(52.5,0,0)-g.ground()).normalized()
				if g.ground().x>34: Input.action_press("shoot")
			elif gap.length()>8 and frame%20==0:
				Input.action_press("switch")
			elif gap.length()<1.8 and g.possession>=11:
				Input.action_press("tackle")
			if absf(direction.x)>0.1: Input.action_press("right" if direction.x>0 else "left",absf(direction.x))
			if absf(direction.z)>0.1: Input.action_press("down" if direction.z>0 else "up",absf(direction.z))
		for tick in 3:
			g._physics_process(1.0/60)
		await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_jpg(output+"/%04d.jpg"%frame,0.94)==OK)
	assert(g.minute>4 and g.passes[0]>0)
	print("Captured 600 ticks • passes ",g.passes," • shots ",g.shots)
	quit()
