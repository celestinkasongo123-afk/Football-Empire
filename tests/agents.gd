extends SceneTree
const Free=preload("res://career/free_agents.gd")
func _initialize(): call_deferred("run")
func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a=preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c=a.career
	c.begin("manager",12,0)
	a.club_ui.agents(a)
	var p=Free.pool(c)[0].player
	var old=c.squad()[11]
	var cash=c.budgets[0]
	assert(c.resume("manager") and Free.pool(c).size()==7)
	a.club_ui.track_agent(a,p.id,0,0)
	assert(c.resume("manager") and Free.browse(c,1).size()==1)
	assert(Free.browse(c,1)[0].player.id==p.id)
	for row in Free.browse(c,2):
		var slot=Free.opening(c,0,row)
		assert(slot>=0 and row.player.rating>c.squad()[slot].rating)
	for row in Free.browse(c,3): assert(row.player.age<23)
	var path=OS.get_environment("FE_CAPTURE")
	if path!="":
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(path+"/agents.png")==OK)
	a.club_ui.sign_free(a,p.id)
	assert(c.resume("manager") and c.squad()[11].id==p.id and c.budgets[0]==cash-Free.cost(p))
	assert(Free.browse(c,1).is_empty())
	assert(Free.pool(c).back().player.id==old.id)
	assert(not Free.recruit_free(c,0,p.id))
	c.simulate()
	assert(c.resume("manager") and c.transfers.size()>1)
	var ids={}
	for squad in c.rosters:
		for person in squad: ids[person.id]=true
	for entry in Free.pool(c):
		assert(not ids.has(entry.player.id))
		ids[entry.player.id]=true
	assert(ids.size()==18*c.rosters.size()+7)
	for n in 2: c.simulate()
	assert(not Free.recruit_free(c,0,Free.pool(c)[0].player.id))
	print("Free transfer, release, AI signing, identity, finances and window checks passed")
	quit()
