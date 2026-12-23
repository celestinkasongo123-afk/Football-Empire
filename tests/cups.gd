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
	for i in 22:
		c.simulate()
		if i in [7,13,21]:
			assert(c.resume("manager") and c.cups[1].size()==31)
			for cup in c.cups[1].values():
				assert(cup.games.size()==(4 if i==7 else 6 if i==13 else 7))
				assert(cup.teams.size()+cup.games.size()==8)
	for i in 8:
		a.global_ui.cups(a,"be.1",1,i)
		await capture(["belgium","europe","afcon","worldcup","euro","copa","asia","gold"][i])
	for i in 14: c.simulate()
	assert(c.season==2 and c.resume("manager"))
	var qualifiers = c.cups[2]["World Cup"].teams.map(func(t): return t[0])
	for region in preload("res://career/cups.gd").NATIONAL:
		if region!="World Cup": assert(c.cups[1][region].teams[0][0] in qualifiers)
	print("Anderlecht, 31 brackets, all knockout rounds and reloads passed")
	quit()
func capture(title):
	var path = OS.get_environment("FE_CAPTURE")
	if path=="": return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path+"/"+title+".png")
