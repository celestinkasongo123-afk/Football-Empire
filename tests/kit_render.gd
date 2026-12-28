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
	quit()
