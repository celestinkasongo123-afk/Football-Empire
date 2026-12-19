extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c = a.career
	var u = c.Universe
	assert(u.keys.size()==284)
	a.selection.sides=[u.keys.find("de.borussia-dortmund"),u.keys.find("de.fc-bayern-munchen")]
	a.selection.choose(a,"quick")
	await capture("badges")
	c.begin("manager",12,u.lists[12].find("be.rsc-anderlecht"))
	for i in 20:
		c.simulate()
		if i in [5,11,19]:
			assert(c.resume("manager") and c.cups[1].size()==17)
			for cup in c.cups[1].values():
				assert(cup.games.size()==(4 if i==5 else 6 if i==11 else 7))
				assert(cup.teams.size()+cup.games.size()==8)
	for i in 4:
		a.global_ui.cups(a,"be.1",1,i)
		await capture(["belgium","europe","afcon","worldcup"][i])
	print("Anderlecht, 17 brackets, all knockout rounds and reloads passed")
	quit()
func capture(title):
	var path = OS.get_environment("FE_CAPTURE")
	if path=="": return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path+"/"+title+".png")
