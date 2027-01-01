extends SceneTree
const Cup = preload("res://career/cups.gd")
func _initialize(): call_deferred("run")
func capture(name):
	var path = OS.get_environment("FE_CAPTURE")
	if path=="": return
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(path+"/"+name+".png")==OK)

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c = a.career
	c.begin("player",12,c.Universe.lists[12].find("be.rsc-anderlecht"))
	c.set_origin(0,"Right","DR Congo","ST")
	c.customize("Junior",1,1,1,1)
	assert(Cup.youth_call(c).is_empty())
	for i in 2: c.simulate()
	var trust = c.trust
	c.fitness=45
	assert(Cup.youth_call(c).is_empty())
	c.fitness=100
	var f = Cup.youth_call(c)
	assert(f.country=="DR Congo")
	a.hub()
	await capture("academy")
	a.first.pressed.emit()
	assert(a.page=="preview" and not a.game.knockout)
	await capture("friendly")
	a.wardrobe.open(a)
	a.wardrobe.apply(a)
	a.hud()
	var g = a.game
	g.set_physics_process(false)
	assert(g.lineup.size()==22 and g.lineup[9].id==10)
	for p in g.lineup: assert(p.age<18)
	for i in 200: g._physics_process(1.0/60)
	await capture("game")
	g.home=2
	g.away=2
	g.goals=1
	g.assists=1
	g.second_half=true
	g.delay=0
	g.tackles.clear()
	g.minute=90
	# A stoppage in the first minutes brings added time.
	for i in 2400:
		if a.page=="result": break
		g.home=2
		g.away=2
		g.goals=1
		g.assists=1
		g._physics_process(1.0/60)
	assert(a.page=="result" and a.shootout==null,a.page)
	await capture("result")
	a.result(2,2,1,1)
	a.leave()
	assert(c.resume("player") and c.week==3 and c.trust==trust+3)
	assert(c.youth.size()==1 and c.youth[0].played and c.youth[0].goals==1 and c.youth[0].assists==1)
	assert(c.goals==0 and c.assists==0 and Cup.record(c).is_empty() and Cup.youth_call(c).is_empty())
	c.simulate()
	assert(c.youth.size()==1)
	while c.week<=9: c.simulate()
	assert(c.youth.size()==2 and not c.youth[0].played)
	a.global_ui.international(a,c.competition_key,0,true)
	await capture("u18")
	print("U18 call, fitness, 22 youth players, draw, trust, reload, duplicate protection and skipped friendly passed")
	quit()
