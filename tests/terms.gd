extends SceneTree
func _initialize(): call_deferred("run")

func capture(title):
	var path=OS.get_environment("FE_CAPTURE")
	if path=="" : return
	for frame in 3: await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(path+"/"+title+".png")==OK)

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a=preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c=a.career
	c.begin("player",12,0)
	c.set_origin(2,"Right","DR Congo","ST")
	a.club_ui.review(a,0,2,true)
	await capture("contract")
	var o=c.offers[0]
	var q=c.Terms.quote(o,2,true)
	var cash=c.budgets[o.club]
	assert(not c.accept_offer(0,4,true))
	assert(c.accept_offer(0,2,true) and c.years==2 and c.wage==q.wage)
	assert(c.earnings==q.bonus and c.budgets[o.club]==cash-q.fee-q.bonus-q.reward)
	c.trust=90
	for i in 2: c.advance(1,0,1,0)
	assert(c.resume("player") and c.squad()[9].incentive.hits==2)
	var before=c.earnings
	c.advance(1,0,1,0)
	assert(c.earnings==before+c.wage*2+c.wage/4+c.wage/10+q.reward)
	assert(c.squad()[9].incentive.status=="Paid")
	c.Terms.advance(c,90,9)
	assert(c.squad()[9].incentive.rounds==3)
	for extend in [false,true]:
		c.begin("player",0,0)
		c.set_origin(2,"Right","DR Congo","ST")
		var host=c.Pathway.hosts(c)[0]
		c.Pathway.loan(c,host,true)
		assert(not c.Terms.extend(c))
		c.trust=90
		for i in 3: c.advance(1,0,1,0)
		assert(c.resume("player") and c.squad()[9].loan.minutes>=180)
		if extend:
			a.club_ui.pathway(a,2)
			await capture("loan")
			assert(c.Terms.extend(c))
		for i in 3: c.advance(1,0,1,0)
		assert(c.resume("player") and c.week==7)
		assert(c.club_id==(host if extend else 0))
		assert(c.squad()[9].has("loan")==extend)
	c.begin("player",0,0)
	c.set_origin(2,"Right","DR Congo","ST")
	assert(c.accept_offer(0,1,true))
	var b=c.squad()[9].incentive
	var budget=c.budgets[c.club_id]
	for i in 6: c.Terms.advance(c,0,10)
	assert(b.status=="Missed" and c.budgets[c.club_id]==budget+b.reward)
	print("Contract duration, bonus settlement, reload, short loans and extension passed")
	quit()
