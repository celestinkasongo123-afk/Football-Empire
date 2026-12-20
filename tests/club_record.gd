extends SceneTree
const Cup = preload("res://career/cups.gd")

func _initialize():
	call_deferred("run")

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c = a.career
	c.begin("player",12,c.Universe.lists[12].find("be.rsc-anderlecht"))
	c.set_origin(2,"Right","DR Congo","ST")
	for i in 5: c.advance(5,0,2,1)
	assert(Cup.club_record(c).is_empty())
	var before = c.season_goals
	for key in ["be.1","Champions League"]:
		var f = Cup.fixture(c,key)
		assert(not f.is_empty())
		a.start_game("player",false,f)
		a.game.set_physics_process(false)
		a.game.finished.emit(3,1,1,1)
		a.leave()
		assert(c.resume("player") and c.season_goals==before)
		assert(Cup.fixture(c,key).is_empty())
	assert(Cup.club_record(c).size()==2)
	for row in Cup.club_record(c):
		assert(row.won and row.played and row.goals==1 and row.assists==1 and row.gf==3)
	for i in 6: c.simulate()
	Cup.resolve(c,"be.1",c.cups[1]["be.1"],[2,0,2,0])
	c.simulate()
	assert(Cup.club_record(c).size()==4)
	for i in 7: c.simulate()
	Cup.resolve(c,"be.1",c.cups[1]["be.1"],[1,1,0,1],[5,4])
	c.simulate()
	assert(c.resume("player"))
	var rows = Cup.club_record(c)
	assert(rows.size()>=5)
	var titles = 0
	for r in rows:
		assert(r.goals+r.assists<=r.gf)
		if r.title and r.competition=="be.1":
			assert(r.kicks==[5,4] and r.gf==1 and r.goals==0 and r.assists==1)
			titles+=1
	assert(titles==1)
	a.global_ui.club_record(a,"be.1")
	await capture("cuprecord")
	a.global_ui.cups(a,"be.1",1)
	await capture("clubbracket")
	var old = {"teams":[[c.club,70],["Visitors",75]],"games":[]}
	c.trust=0
	Cup.resolve(c,"be.1",old)
	assert(not old.club_results[0].appeared and not old.club_results[0].title)
	while c.week<c.rounds(): c.simulate()
	var previous = c.world["de.1"].duplicate(true)
	c.simulate()
	assert(c.week==1 and c.world["de.1"].season==2)
	var calendar = c.world["de.1"].archive.duplicate(true)
	# Reproduce an older opening-round save with Germany still in season one.
	c.world["de.1"] = previous
	c._save()
	assert(c.resume("player") and c.world["de.1"].archive==calendar)
	c._save()
	assert(c.resume("player") and c.world["de.1"].archive==calendar)
	c.skill=90
	var moved = false
	var index = c.world.keys().find("de.1")+1
	var U = c.Universe
	c.signed = true
	assert(U.assessment(c,"de.1",0).reason=="Already signed")
	c.signed = false
	var budget = c.world["de.1"].budgets[0]
	c.world["de.1"].budgets[0]=0
	assert(U.assessment(c,"de.1",0).reason=="Club budget")
	c.world["de.1"].budgets[0]=budget
	var offers = {}
	for team in c.world["de.1"].rosters.size():
		var quote = U.terms(c,"de.1",team)
		if not quote.is_empty(): offers[quote.wage] = true
	assert(offers.size()>1)
	print("Distinct wage offers ",offers.size())
	a.global_ui.show_panel(a,index,3)
	await capture("window")
	var cash = c.earnings
	for n in c.world["de.1"].rosters.size():
		var deal = U.terms(c,"de.1",n)
		if deal.is_empty(): continue
		a.global_ui.offer(a,index,n,3)
		await capture("contract")

		if c.Universe.move(c,"de.1",n):
			assert(c.earnings==cash+deal.bonus and c.wage==deal.wage)
			moved = true
			break
	print("Transfer to ",c.club," with ",rows.size()," cup records")
	assert(moved)
	assert(c.resume("player"))
	assert(Cup.club_record(c)==rows)
	print("Club cup history, league separation, simulated ties, omission, penalties and reload passed")
	quit()
func capture(title):
	var path = OS.get_environment("FE_CAPTURE")
	if path=="": return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path+"/"+title+".png")
