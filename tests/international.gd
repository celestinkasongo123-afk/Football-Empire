extends SceneTree
const Cup = preload("res://career/cups.gd")
func _initialize():
	call_deferred("run")
func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c = a.career
	c.Medical.level = 0.0 # Injuries have their own suite. This one needs him fit in round 6.
	c.begin("player",12,c.Universe.lists[12].find("be.rsc-anderlecht"))
	c.set_origin(2,"Right","DR Congo","ST")
	c.cups[c.season] = {}	# a season with the tournaments of versions before 0.24.0
	for i in 20: c.simulate()
	assert(c.resume("player"))
	var rows = Cup.record(c)
	assert(rows.size()>=1 and rows[-1].status=="Selected")
	assert(rows[-1].nation=="DR Congo" and rows[-1].week==6)
	var games = c.cups[1]["Africa Cup of Nations"].games
	for row in rows:
		assert(row.competition=="Africa Cup of Nations")
		var found = false
		for g in games:
			if row.nation in g.slice(0,2) and row.opponent in g.slice(0,2):
				found = true
				assert(row.goals+row.assists<=g[2 if g[0]==row.nation else 3])
		assert(found)
	a.global_ui.international(a,"be.1")
	var path = OS.get_environment("FE_CAPTURE")
	if path!="":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(path+"/international.png")
	c.begin("player",0,0,false)
	c.set_origin(0,"Right","DR Congo")
	c.cups[c.season] = {}
	for i in 6: c.simulate()
	assert(Cup.record(c)[0].status=="Youth prospect")
	for i in 9: c.simulate()
	assert(c.resume("player") and c.youth.size()==3 and c.youth[0].status=="Selected")
	assert(c.goals==0 and c.assists==0)
	a.global_ui.international(a,"fiction.0",0,true)
	if path!="":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(path+"/youth.png")
	print("Anderlecht and DR Congo call-up, goal bounds, reload and youth exclusion passed")
	quit()
