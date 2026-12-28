extends SceneTree

func _initialize():
	call_deferred("run")

func capture(title: String):
	var path := OS.get_environment("FE_CAPTURE")
	if path == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(path + "/" + title + ".png") == OK)

# The visible body must match its joints, not only the joints the recording.
func skinned(player) -> bool:
	for i in player.pivots.size():
		var bone: Transform3D = player.body.get_bone_pose(player.drives[i])
		if not bone.is_equal_approx(player.pivots[i].transform):
			return false
	return true

func run():
	preload("res://game/controls.gd").install()
	var game = preload("res://game/match.gd").new()
	game.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(game)
	var rig = game.rig
	var player: Node3D = game.players[game.controlled]
	var initial: int = game.controlled
	assert(not rig.start_replay(game))
	for mode in rig.MODES:
		assert(game.camera_name == mode)
		rig.zoom = 0
		rig.update(game, 1)
		assert(is_equal_approx(rig.zoom, 0.75))
		var wide: float = game.view.fov
		rig.zoom = 2
		rig.update(game, 1)
		assert(is_equal_approx(rig.zoom, 1.3) and game.view.fov < wide)
		rig.zoom = 1
		rig.update(game, 1)
		assert(game.view.is_position_in_frustum(player.position))
		assert(game.view.is_position_in_frustum(game.ball.position))
		assert(game.view.is_position_in_frustum(game.cursor.position))
		assert(game.controlled == initial)
		await capture("camera_" + mode.to_lower())
		# Long diagonal passes and near touchline combinations at maximum zoom.
		var start: Vector3 = player.position
		var kickoff: Vector3 = game.ball.position
		rig.zoom = 1.3
		for p in [Vector3(-52, 0, 33), Vector3(52, 0, -33), Vector3(-52, 0, 0)]:
			player.position = p
			for b in [-p, p + Vector3(-1, 0, 0), p + Vector3(0, 0, -18)]:
				game.ball.position = b
				rig.update(game, 1)
				assert(game.view.is_position_in_frustum(player.position), mode)
				assert(game.view.is_position_in_frustum(game.cursor.position), mode)
				if mode not in ["Chase", "Pro"]:
					assert(game.view.is_position_in_frustum(game.ball.position), mode)
		rig.zoom = 1
		player.position = start
		game.ball.position = kickoff
		rig.update(game, 1)
		rig.cycle(game)
	assert(game.camera_name == "Broadcast")
	# Drive the real articulated model past buffer capacity at 60Hz.
	for tick in range(1, 421):
		player.position.x = tick * 0.05
		player.animate(3, 1.0 / 60, false)
		player.fist = tick/500.
		player.pointing = 1.-player.fist
		player.roll[0] = tick/600.
		player.face.set_blend_shape_value(3,tick/700.)
		player.eye_target = Vector2(tick/1000.,0.)
		player.follow()
		game.ball.position.x = player.position.x + 1
		if tick == 300:
			game.players[18].visible = false
		rig.update(game, 1.0 / 60)
	assert(rig._frames.size() == rig.WINDOW)
	var camera: Transform3D = game.view.transform
	var pose: Transform3D = player.thighs[1].transform
	var ball: Transform3D = game.ball.transform
	var live: Transform3D = player.transform
	var minute: float = game.minute
	var live_motion := PackedVector4Array()
	player.record_detail(live_motion)
	var breath: float = player.breath_clock
	assert(rig.start_replay(game))
	assert(not rig.start_replay(game))
	assert(game.camera_name == "Replay" and not game.cursor.visible)
	assert(is_equal_approx(player.position.x, 3.0))
	assert(game.players[18].visible and not pose.is_equal_approx(player.thighs[1].transform))
	rig.replay_speed = 0.5
	assert(skinned(player))
	assert(rig.playback(game, 1.0 / 30))
	assert(is_equal_approx(player.position.x, 3.05) and skinned(player))
	assert(is_equal_approx(player.fist,61./500.) and is_equal_approx(player.pointing,1.-61./500.))
	assert(is_equal_approx(player.roll[0],61./600.))
	assert(is_equal_approx(player.face.get_blend_shape_value(3),61./700.))
	assert(is_equal_approx(player.eye_target.x,.061) and player.cloth_phase<breath)
	assert(player.breath_clock==breath)
	for i in 3:
		await capture("camera_replay_" + str(i))
		var before: Transform3D = game.view.transform
		rig.cycle(game)
		assert(not game.view.transform.is_equal_approx(before))
		assert(game.view.is_position_in_frustum(game.ball.position))
	assert(not rig.playback(game, 12))
	assert(is_equal_approx(rig.progress(), 1.0))
	assert(live.is_equal_approx(player.transform))
	rig.stop_replay(game)
	assert(rig.start_replay(game))
	rig.playback(game, 0.5)
	rig.stop_replay(game)
	assert(game.camera_name == "Broadcast" and game.cursor.visible)
	assert(camera.is_equal_approx(game.view.transform))
	assert(pose.is_equal_approx(player.thighs[1].transform) and skinned(player))
	assert(ball.is_equal_approx(game.ball.transform))
	assert(live.is_equal_approx(player.transform))
	assert(not game.players[18].visible)
	assert(game.minute == minute and game.controlled == initial)
	var restored := PackedVector4Array()
	player.record_detail(restored)
	assert(restored==live_motion and player.breath_clock==breath)
	# Replacing the character rebuilds all of its pivots and flushes stale frames.
	player.setup(0, 10)
	assert(not rig.start_replay(game))
	rig.update(game, 1.0 / 30)
	assert(rig._frames.size() == 1)
	game.free()
	print("Six cameras, zoom limits, replay wrap, interpolation, visibility and state restoration passed")
	quit()
