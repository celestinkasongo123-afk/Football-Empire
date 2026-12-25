extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c = a.career
	var u = c.Universe
	assert(u.keys.size()==478)
	a.selection.sides=[u.keys.find("de.borussia-dortmund"),u.keys.find("de.fc-bayern-munchen")]
	a.selection.choose(a,"quick")
	await capture("badges")
	c.begin("manager",12,u.lists[12].find("be.rsc-anderlecht"))
	c.cups[c.season] = {}	# a season with the tournaments of versions before 0.24.0
	for i in 22:
		c.simulate()
		if i in [7,13,21]:
			assert(c.resume("manager") and c.cups[1].size()==6)
			for cup in c.cups[1].values():
				assert(cup.games.size()==(4 if i==7 else 6 if i==13 else 7))
				assert(cup.teams.size()+cup.games.size()==8)
	for key in ["be.1","Champions League"]+c.cups[1].keys():
		a.global_ui.cups(a,"be.1",1,key)
		await capture(key.to_snake_case())
	while c.season==1: c.simulate()
	c.cups[c.season] = {}	# a season with the tournaments of versions before 0.24.0
	for i in 6: c.simulate()
	assert(c.season==2 and c.resume("manager"))
	var qualifiers = c.cups[2]["World Cup"].teams.map(func(t): return t[0])
	for region in preload("res://career/cups.gd").NATIONAL:
		if region!="World Cup": assert(c.cups[1][region].teams[0][0] in qualifiers)
	print("Anderlecht, six tournaments of national teams, all knockout rounds and reloads passed")
	quit()
func capture(title):
	var path = OS.get_environment("FE_CAPTURE")
	if path=="": return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path+"/"+title+".png")
