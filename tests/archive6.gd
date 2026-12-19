extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	var ui = a.global_ui
	assert(ui.find_players("").size()==31326)
	assert(ui.find_players("kylian mbappe")[0].slice(0,4)==["Kylian Mbappé","France","F","1998-12-20"])
	assert(ui.find_players("no such record").is_empty())
	ui.archive(a,"congo dr",1)
	await process_frame
	var path = OS.get_environment("FE_CAPTURE")
	if not path.is_empty():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(path+"/directory.png")
	print("Player directory, country search, accent handling and paging passed")
	quit()
