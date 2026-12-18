extends SceneTree

func _initialize():
	call_deferred("play")

func play():
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.start_game("quick")
	for i in 120:
		await physics_frame
	if app.game.players.size()!=22 or app.game.minute<=0:
		printerr("No match play detected")
		quit(1)
		return
	print("Embedded match running with ",app.game.players.size()," players, minute ",app.game.minute)
	quit()
