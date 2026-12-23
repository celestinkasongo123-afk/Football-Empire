extends SceneTree
const P=preload("res://career/pathway.gd")
func _initialize(): call_deferred("run")
func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a=preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c=a.career
	c.Medical.level=0.0 # Injuries have their own suite. This one needs the call-up.
	c.begin("player",12,0)
	c.set_origin(2,"Right","DR Congo","ST")
	var path=OS.get_environment("FE_CAPTURE")
	var old=c.squad()[9].control
	c.train(5)
	assert(c.squad()[9].control==old+1)
	P.talk(c,true)
	var trust=c.trust
	P.talk(c,false)
	assert(c.trust==trust)
	P.request(c)
	assert(c.resume("player") and c.squad()[9].listed and c.offers.size()>0)
	var base=c.offers[0].wage
	P.negotiate(c,0)
	assert(c.offers[0].wage>base)
	var wage=c.offers[0].wage
	P.negotiate(c,0)
	assert(c.offers[0].wage==wage)
	var host=P.hosts(c)[0]
	var other=c.rosters[host][9].id
	P.loan(c,host)
	assert(c.resume("player") and c.club_id==host and c.squad()[9].id==10)
	c.advance(3,0,2,1)
	for i in 11: c.simulate()
	assert(c.signed and c.offers.is_empty() and c.squad()[9].caps>0)
	assert(P.reputation(c)>0)
	for i in 5:
		a.club_ui.pathway(a,i)
		assert(root.gui_get_focus_owner().text.contains(["Training","Manager","Agent","Country","Milestones"][i]))
		if path!="":
			for frame in 3: await process_frame
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(path+"/career%d.png"%i)==OK)
	for i in c.rounds()-12: c.simulate()
	assert(c.resume("player") and c.season==2 and c.club_id==0 and c.squad()[9].id==10)
	assert(not c.squad()[9].has("loan") and c.rosters[host][9].id==other)
	print("Training, conversation, listing, wage counter, caps, reputation and full loan return passed")
	quit()
