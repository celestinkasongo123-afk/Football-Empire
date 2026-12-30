extends SceneTree
# Photographs the game for two tiles of the title screen: the lift of a trophy and a
# number ten of 1970. tools/grade_modes.py turns the frames into menu art.
# godot --rendering-driver opengl3 --resolution 1920x1080 --script tools/bake_modes.gd -- <folder> [cup|great]
var app
var folder: String

func _initialize() -> void: call_deferred("run")

func shoot(id: String) -> void:
	for k in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(id+".png"))

func run() -> void:
	folder = OS.get_cmdline_user_args()[0]
	var which := OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else "cup great"
	app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	root.scaling_3d_scale = 1.5
	app.options.quality = 2
	var U = app.classics_ui
	var R = U.Rules
	if "cup" in which:
		app.options.weather = 4
		var f: Dictionary = U.fixture(app,R.find("final22"),1)
		# Nobody real: eleven invented players in a shirt of the game's own.
		for i in 11:
			var p := {"name":"Player","position":app.career.ROLES[i],"rating":80,"age":26}
			R.Development.initialize(p,500+i*37,false)
			p.merge({"number":[1,2,3,4,5,6,7,8,9,10,11][i],"nation":["England","Brazil","Spain","Nigeria","France"][i%5]},true)
			f.sides[0][i] = p
		f.kits[0] = {"shirt":Color("1c3fa8"),"trim":Color("f0c452"),"shorts":Color("16307f"),"socks":Color("1c3fa8"),"pattern":"sash","cut":0,"names":false,"keeper":Color("2fae74")}
		f.badges[0] = {"id":3}
		app.open_match.play(app,f)
		app.hud()
		app.game.set_physics_process(false)
		app.ceremony.open(app,{"kind":"World Cup","name":"World Cup","title":"","season":0})
		for i in 240: app.ceremony.tick(app,1/24.0)
		app.canvas.visible = false
		var g = app.game
		app.page = "photo"	# nobody else moves the camera now
		for node in app.ceremony.stage.get_children(): if node is Label3D: node.visible = false
		g.view.position = Vector3(.95,.95,-.75)
		g.view.fov = 50
		g.view.look_at(Vector3(-.95,2.24,-4.1))
		await shoot("cup")
	if "great" in which:
		app.options.weather = 0
		var f: Dictionary = U.fixture(app,R.find("carlosalberto"),0)
		app.open_match.play(app,f)
		app.hud()
		var g = app.game
		g.set_physics_process(false)
		app.canvas.visible = false
		g.cursor.visible = false
		var man = g.players[9]
		for i in 22: g.players[i].visible = i == 9
		man.position = Vector3(4,0,2)
		man.rotation.y = -PI*.5-.35
		for i in 26: man.animate(2.2,1.0/60,false)
		g.ball.visible = true
		g.ball.position = man.position-man.basis.z*.55+Vector3(0,.11,0)+man.basis.x*.16
		g.view.position = man.position+man.basis.z*2.5+man.basis.x*-1.05+Vector3(0,.95,0)
		g.view.fov = 40
		g.view.look_at(man.position-man.basis.z*4+Vector3(0,1.55,0)+man.basis.x*-.5)
		await shoot("great")
	quit()
