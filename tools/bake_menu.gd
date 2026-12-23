extends SceneTree
# Photographs the game itself for the menu: the empty bowl at night and a cross
# on the practice pitch. tools/grade_menu.py turns the frames into menu art.
# godot --rendering-driver opengl3 --resolution 1920x1080 --script tools/bake_menu.gd -- <folder>
var app
var folder: String

func _initialize() -> void:
	call_deferred("run")

func shoot(id: String) -> void:
	for k in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(id+".png"))

func stage(weather: int, mode: String):
	app.options.venue = 1
	app.options.weather = weather
	app.options.quality = 2
	seed(41)
	app.start_game(mode)
	var g = app.game
	g.set_physics_process(false)
	app.canvas.visible = false
	for p in g.players: p.visible = false
	g.cursor.visible = false
	g.ball.visible = false
	return g

func run() -> void:
	folder = OS.get_cmdline_user_args()[0]
	app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	root.scaling_3d_scale = 2.0
	var g = stage(4,"quick")
	g.view.position = Vector3(-33,.62,32.6)
	g.view.fov = 37
	g.view.look_at(Vector3(26,11.6,-36))
	await shoot("bowl")
	app.leave()
	g = stage(0,"practice")
	var man = g.players[8]
	man.position = Vector3(30,0,-9)
	man.rotation.y = -PI*.5-.42
	g.view.position = Vector3(33.1,.55,-7.9)
	g.view.fov = 42
	g.view.look_at(Vector3(29.7,1.02,-9.35))
	# Hold the trees still, so only the player differs between the frames.
	for i in 3: await process_frame
	Engine.time_scale = 0.
	await shoot("field")
	man.visible = true
	man.action("cross")
	for i in 11: man.animate(5.5,1.0/60,false)
	g.ball.visible = true
	var boot: Vector3 = man.feet[0].global_position if man.feet[0].global_position.y>man.feet[1].global_position.y else man.feet[1].global_position
	g.ball.position = boot-man.basis.z*.42+Vector3(0,.16,0)
	await shoot("cross")
	quit()
