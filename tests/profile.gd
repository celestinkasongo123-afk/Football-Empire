extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	app.start_game("quick")
	var g = app.game
	g.set_physics_process(false)
	seed(115)
	for level in [0,1,2]:
		app.options.quality = level
		app.options.apply(app)
		for i in 6:
			await process_frame
		var start = Time.get_ticks_usec()
		var sim_usec = 0
		for frame in 24:
			var tick = Time.get_ticks_usec()
			g._physics_process(1.0/60)
			sim_usec += Time.get_ticks_usec()-tick
			await process_frame
		var elapsed = Time.get_ticks_usec()-start
		print("quality %d / %d frames / %.2f FPS / %.3f ms simulation per tick / %.1f MiB Godot static / %d calls"%[
			level,24,24000000.0/elapsed,sim_usec/24000.0,OS.get_static_memory_usage()/1048576.0,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	quit()
