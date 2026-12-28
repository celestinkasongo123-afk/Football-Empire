extends SceneTree
## Render an outfield pass signal from a saved clip. Run on a display,
## optionally against an extracted Windows executable with --main-pack.

func _initialize():
	call_deferred("check")

func close_camera(camera: Camera3D, player: Node3D) -> void:
	camera.global_position = player.head.global_position + Vector3.BACK*1.35
	camera.look_at(player.head.global_position)
	camera.fov = 29.
	# A cut must discard the broadcast camera's previous frustum.
	camera.reset_physics_interpolation()
	await process_frame
	player.frame_detail(camera)

func check():
	if DisplayServer.get_name()=="headless" or OS.get_environment("FE_TEST")!="1":
		printerr("Close replay requires a display and FE_TEST=1")
		quit(1)
		return
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.start_game("quick")
	var game = app.game
	app.set_process(false)
	game.process_mode = Node.PROCESS_MODE_DISABLED
	var player = game.players[9]
	game.rig.forget()
	await close_camera(game.view,player)
	assert(game.players.size()==22 and player.close_up and player.body.get_bone_count()==51)
	player.action("call")
	player.animate(3.,.44,false)
	game.rig._record(game)
	player.animate(3.,.05,false)
	game.rig._record(game)
	var clip = game.rig.clip(1.)
	for i in 12:
		player.animate(3.,.1,false)
		game.rig._record(game)
	var before := PackedVector4Array()
	player.record_detail(before)
	assert(before[0].y==0.)
	var started = game.rig.start_replay(game,clip)
	assert(started and player.pointing>.95)
	player.visible = true
	await close_camera(game.view,player)
	await RenderingServer.frame_post_draw
	var finger = player.body.find_bone("RightIndex1")
	assert(finger>=0 and player.body.get_bone_pose_rotation(finger).get_angle()<.1)
	game.rig.stop_replay(game)
	var after := PackedVector4Array()
	player.record_detail(after)
	assert(before==after)
	print("Replay with 22 players, 51 bones, raised index and restored live detail passed")
	quit()
