extends SceneTree

# Renders comparison views of the match and menus from fixed setups.
# FE_CAPTURE names the output folder. FE_VIEWS limits the set, comma separated.
var app
var views := PackedStringArray()

func _initialize():
	call_deferred("run")

func wanted(id: String) -> bool:
	return views.is_empty() or id in views

func capture(id: String):
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var path := OS.get_environment("FE_CAPTURE")
	if path != "" and DisplayServer.get_name() != "headless":
		assert(root.get_texture().get_image().save_png(path+"/"+id+".png")==OK)

func begin(venue: int, weather: int, home := 0, away := 7):
	if app.game:
		app.game.queue_free()
		app.game = null
		await process_frame
	app.options.venue = venue
	app.options.weather = weather
	app.options.quality = 2
	app.selection.sides = [home,away]
	seed(41)
	app.start_game("quick")
	app.game.set_physics_process(false)

func advance(ticks: int):
	for i in ticks: app.game._physics_process(1.0/60)

func frame(camera: String):
	app.game.camera_name = camera
	app.game.update_camera(1.0)

func place(at: Vector3, focus: Vector3, fov: float):
	var view: Camera3D = app.game.view
	view.position = at
	view.fov = fov
	view.look_at(focus)

func strike():
	# A right-footed strike in front of the stand with defenders closing in.
	var g = app.game
	var at := Vector3(24,0,6)
	var others := {13:Vector3(30,0,2.5),14:Vector3(20.3,0,1.6),17:Vector3(18,0,-7),8:Vector3(17.2,0,-3.2),10:Vector3(29,0,-9),12:Vector3(36,0,-6)}
	g.players[9].position = at
	g.players[9].basis = Basis.looking_at(Vector3(.75,0,.66))
	for i in others:
		g.players[i].position = others[i]
		g.players[i].basis = Basis.looking_at((at-others[i]).normalized())
	for i in others.keys()+[9]:
		for step in 40: g.players[i].animate(5.4 if i!=9 else 4.5,1.0/60,false)
	g.players[9].action("instep")
	for step in 7: g.players[9].animate(3.,1.0/60,false)
	g.ball.position = at+Vector3(1.05,.24,1.02)
	g.cursor.visible = false

func run():
	assert(OS.get_environment("FE_TEST")=="1","Use isolated data and FE_TEST=1")
	views = OS.get_environment("FE_VIEWS").split(",",false)
	app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	if wanted("menu"): await capture("menu")
	if wanted("bowl"):
		await begin(1,4)
		app.canvas.visible = false
		place(Vector3(-50,21,43),Vector3(14,3,-10),68)
		await capture("bowl")
	if wanted("strike"):
		await begin(1,4)
		app.canvas.visible = false
		strike()
		place(Vector3(26.6,.75,9.6),Vector3(23.9,1.12,5.3),52)
		await capture("strike")
	if wanted("tackle"):
		await begin(4,4,1,0)
		app.canvas.visible = false
		strike()
		app.game.players[13].position = Vector3(26.3,0,5.3)
		app.game.players[13].action("slide")
		for step in 22: app.game.players[13].animate(4,1.0/60,false)
		place(Vector3(27.6,.42,8.5),Vector3(24.1,.85,5.6),58)
		await capture("tackle")
	for entry in [["broadcast","Broadcast",1,4],["tele","Tele",2,0],["dynamic","Dynamic",3,3],["chase","Chase",1,4],["pro","Pro",4,2],["tactical","Tactical",1,0],["day","Broadcast",5,0]]:
		if not wanted(entry[0]): continue
		await begin(entry[2],entry[3])
		app.canvas.visible = true
		advance(150)
		frame(entry[1])
		app._process(0.016)
		await capture(entry[0])
	app.canvas.visible = true
	if wanted("preview"):
		if app.game: app.game.queue_free()
		await process_frame
		app.options.weather = 4
		app.options.venue = 1
		app.start_game("quick",true)
		await capture("preview")
	print("Visual captures complete")
	quit()
