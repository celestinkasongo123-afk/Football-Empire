extends SceneTree
const Cup = preload("res://career/cups.gd")
const Tour = preload("res://career/tournaments.gd")

func _initialize():
	call_deferred("run")

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c = a.career
	c.begin("player",12,c.Universe.lists[12].find("be.rsc-anderlecht"))
	c.set_origin(2,"Right","DR Congo","ST")
	c.advance(5,0,2,1)
	assert(Cup.club_record(c).is_empty())
	# Play every cup match and win it. The national final goes to penalties.
	var nights = 0
	while c.season==1 and c.week<c.rounds():
		for f in Tour.due(c):
			var before = c.season_goals
			nights += 1
			if f.tour=="be" and f.final:
				Tour.book(c,f,[1,1,0,1],[5,4])
				assert(Tour.fixture(c,f.tour).is_empty())
				continue
			if nights<=3:
				a.start_game("player",false,f)
				a.game.set_physics_process(false)
				a.game.finished.emit(3,1,1,1)
				a.leave()
			else: Tour.book(c,f,[3,1,1,1],[])
			assert(c.resume("player") if nights<=3 else true)
			assert(c.season_goals==before and Tour.fixture(c,f.tour).is_empty())
		c.trust = 90
		c.fitness = 95
		c.form = 8.0
		c.squad()[9].erase("hurt")
		c.squad()[9].erase("suspension")
		c.simulate()
	assert(nights>=10,"%d cup nights"%nights)
	c._save()
	assert(c.resume("player"))
	var rows = Cup.club_record(c)
	assert(rows.size()>=nights)
	var titles = 0
	for r in rows:
		assert(r.goals+r.assists<=r.gf)
		if r.title and r.competition=="Belgian Cup":
			assert(r.kicks==[5,4] and r.gf==1 and r.goals==0 and r.assists==1)
			titles+=1
	assert(titles==1,"The national cup is won once")
	assert(Tour.honours(c).any(func(h): return h.name=="Belgian Cup" and h.season==1 and "penalties" in h.note))
	assert(c.squad()[9].journal.any(func(line): return "Belgian Cup winner" in line))
	a.global_ui.club_record(a,"be.1")
	await capture("cuprecord")
	a.global_ui.cups(a,"be.1",1)
	await capture("clubbracket")
	# A cup of an older save still ends the way it began.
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
	rows = Cup.club_record(c)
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
