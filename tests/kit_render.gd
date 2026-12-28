extends SceneTree
## Run with a real Compatibility display. The dummy renderer cannot test
## whether transparent parts of a badge atlas overwrite the shirt.
func _initialize():
	call_deferred("run")

func run():
	if DisplayServer.get_name() == "headless":
		printerr("kit_render requires a display")
		quit(1)
		return
	var portraits := preload("res://ui/faces.gd").new()
	root.add_child(portraits)
	portraits.stage.size = Vector2i(400,400)
	var player := {"uid":"tm-955357","position":"ST","number":22}
	var kit := {"shirt":Color("af1022"),"trim":Color("13121b"),
		"shorts":Color("141722"),"pattern":"rails"}
	for pose in [0.,.35]:
		portraits._pose(player,kit)
		portraits.model.rotation.y = pose
		var camera := portraits.camera
		camera.position = Vector3(.15,1.1,-3.3)
		camera.look_at(Vector3(0,.905,0))
		camera.fov = 20
		await RenderingServer.frame_post_draw
		var frame := portraits.stage.get_texture().get_image()
		var red := 0
		var ink := 0
		# Both windows lie inside the shirt. Require stripes around
		# the print, and a white number in the centre.
		for y in range(30,180):
			for x in range(152,248):
				var c := frame.get_pixel(x,y)
				if c.r > .32 and c.r > 2.*c.g and c.r > 1.6*c.b: red += 1
				if minf(c.r,minf(c.g,c.b)) > .55: ink += 1
		print("Torso pixels at ",pose," radians: red ",red,", ink ",ink)
		if red < 2500 or ink < 65:
			printerr("Missing kit pattern or chest number")
			quit(1)
			return
	# The folded cuff used to sample the baked fabric at an invalid UV
	# and show black flecks. Aim at the shin so the test follows the pose.
	portraits._pose({"id":11,"position":"ST","look":5,"skin":1,"shade":4,"shot":"head"},
		{"shirt":Color("af1022"),"trim":Color.WHITE,"shorts":Color("141722"),"pattern":"rails"})
	var model = portraits.model
	model.rotation.y = 0.
	model.follow()
	var shin: Transform3D = model.body.global_transform*model.body.get_bone_global_pose(24)
	var aim := shin*Vector3(0,-.135,0)
	portraits.camera.position = aim+Vector3(0,.04,-1.)
	portraits.camera.look_at(aim)
	portraits.camera.fov = 18.
	await RenderingServer.frame_post_draw
	var close := portraits.stage.get_texture().get_image()
	var bright := 0
	var black := 0
	for y in range(154,176):
		for x in range(155,232):
			var value := close.get_pixel(x,y).get_luminance()
			if value>.55: bright += 1
			if value<.20: black += 1
	print("White cuff pixels ",bright," dark pixels ",black)
	if bright<1200 or black>10:
		printerr("Missing or speckled sock cuff")
		quit(1)
		return
	quit()
