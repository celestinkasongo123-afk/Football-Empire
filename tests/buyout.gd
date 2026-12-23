extends SceneTree
func _initialize(): call_deferred("run")

func capture(title):
	var path=OS.get_environment("FE_CAPTURE")
	if path=="" : return
	for frame in 3: await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(path+"/"+title+".png")==OK)

const B=preload("res://career/buyout.gd")
func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a=preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c=a.career
	for outcome in ["accept","decline","expire","poor","unfunded"]:
		c.begin("player",12 if outcome=="accept" else 0,0)
		c.set_origin(2,"Right","DR Congo","ST")
		var host=c.Pathway.hosts(c)[0]
		var other=c.rosters[host][9].id
		c.Pathway.loan(c,host,true)
		c.trust=90
		if outcome=="unfunded": c.budgets[host]=0
		for i in 3:
			assert(not c.squad()[9].loan.has("bid"))
			if outcome=="poor": c.advance(0,1,0,0)
			else: c.advance(2,0,1,1)
		assert(c.resume("player"))
		var loan=c.squad()[9].loan
		if outcome in ["poor","unfunded"]:
			assert(not loan.has("bid") and not B.decide(c,true))
			continue
		assert(loan.has("bid") and loan.minutes==270)
		var d=loan.bid
		var cash=c.budgets.duplicate()
		if outcome=="accept":
			var message=c.Inbox.rows(c).filter(func(m):return m.link=="Loan report")[0]
			a.club_ui.open_mail(a,message)
			assert(message.read)
			await capture("offer")
			c.budgets[host]=d.fee+d.bonus-1
			assert(not B.decide(c,true) and c.club_id==host and loan.has("bid"))
			c.budgets[host]=cash[host]
			var earnings=c.earnings
			a.club_ui.resolve_bid(a,true)
			assert(c.resume("player") and not B.decide(c,true))
			assert(c.earnings==earnings+d.bonus and c.wage==d.wage and c.years==d.years)
			assert(c.budgets[0]==cash[0]+d.fee and c.budgets[host]==cash[host]-d.fee-d.bonus)
			assert(c.deals.back().buyout and c.deals.back().outgoing==other)
		elif outcome=="decline":
			assert(B.decide(c,false) and c.resume("player") and not B.decide(c,true))
		for i in 3: c.advance(2,0,1,1)
		assert(c.resume("player") and not c.squad()[9].has("loan"))
		assert(c.squad()[9].id==10 and c.club_id==(host if outcome=="accept" else 0))
		assert(c.rosters[0 if outcome=="accept" else host][9].id==other)
		if outcome!="accept": assert(c.budgets==cash)
		if outcome=="expire": assert(c.Inbox.rows(c).any(func(m):return m.title=="Loan offer expired"))
	print("Loan purchase, rejection, expiry, rating, affordability, reload and both identities passed")
	quit()
