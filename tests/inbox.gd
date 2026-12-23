extends SceneTree
func _initialize(): call_deferred("run")
func capture(file):
	var path=OS.get_environment("FE_CAPTURE")
	if path=="": return
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(path+"/"+file+".png")==OK)

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a=preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c=a.career
	c.begin("player",12,0)
	c.set_origin(2,"Right","DR Congo","ST")
	c.simulate()
	c.simulate()
	assert(c.Inbox.rows(c).any(func(m):return m.link=="Offers"))
	var count=c.Inbox.unread(c)
	c.Inbox.update(c)
	assert(c.Inbox.unread(c)==count)
	var wage=c.offers[0].wage
	a.club_ui.set_minutes(a,0,c.offers[0].years,false,360)
	await capture("contract")
	assert(c.accept_offer(0) and c.wage==roundi(wage*0.95))
	c.trust=30
	for i in 6: c.simulate()
	assert(c.resume("player"))
	var p=c.squad()[9]
	assert(p.promise.status=="Shortfall" and p.promise.played==0)
	a.club_ui.inbox(a)
	await capture("inbox")
	a.club_ui.open_mail(a,c.Inbox.rows(c)[0])
	await capture("manager")
	var old=c.trust
	c.Inbox.review(c)
	c.Inbox.review(c)
	assert(c.trust==old+5)
	a.club_ui.read_all(a,0)
	assert(c.resume("player") and c.Inbox.unread(c)==0)
	c.begin("player",0,0)
	c.set_origin(2,"Right","DR Congo","ST")
	c.Pathway.loan(c,c.Pathway.hosts(c)[0],true)
	c.trust=90
	for i in 3: c.advance(2,0,1,1)
	assert(c.Inbox.rows(c).filter(func(m):return m.link=="Agent").size()==1)
	c.Pathway.recall(c)
	c.Inbox.install(c,{"minutes":180})
	for i in 6: c.Inbox.advance(c,30)
	assert(c.squad()[9].promise.status=="Met")
	print("Inbox, deadlines, deduplication, loan alert, minutes met and shortfall review passed")
	quit()
