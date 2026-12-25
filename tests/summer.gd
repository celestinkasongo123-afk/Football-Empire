extends SceneTree
# The summer with national teams: the page, own matches from the start and from
# the bench, penalties, a final with its trophy, and the way into the new season.
const Nations = preload("res://career/nations.gd")
const Youth = preload("res://career/youth.gd")

func _initialize():
	call_deferred("run")

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	var c = a.career
	var league = c.Universe.ids.find("en.1")
	c.begin("player",league,c.Universe.lists[league].find("en.arsenal-fc"),false)
	c.set_origin(2,"Right","Japan","ST",22,86)
	c.simulate()
	for page in a.nations_ui.TABS:
		a.nations_ui.show(a,page)
		assert(a.page=="nations" and a.canvas.get_viewport().gui_get_focus_owner()!=null)
	for key in Nations.edition(c): for view in ["Table","Matches","Knockout","Scorers"]: a.nations_ui.open(a,"",0,key,view)
	a.nations_ui.show(a,"Country",0,"Malta")
	a.nations_ui.back(a)
	assert(a.page=="nations")
	a.nations_ui.show(a)
	a.nations_ui.back(a)
	assert(a.page=="hub")
	_away(a,c)
	# To the end of the season without the league: only its last round is played.
	for t in Nations.edition(c).values():
		while t.winner=="" and t.done<t.weeks.size() and t.weeks[t.done]<c.rounds(): Youth._step(c,t,false)
	for t in Youth.edition(c).values():
		while t.winner=="" and t.done<t.weeks.size() and t.weeks[t.done]<c.rounds(): Youth._step(c,t,false)
	c.week = c.rounds()
	c.fitness = 100
	c.simulate()
	assert(c.season==2 and not Nations.summer(c).is_empty())
	var p = c.squad()[9]
	p.erase("unsigned")
	c.fitness = 100
	c.skill = 95.0
	c.form = 8.0
	a.hub()
	assert(a.page=="summer","The summer comes first")
	assert(a.first!=null and "Play" in a.first.text)
	a.hub()
	assert(a.page=="launch","Then the new kits")
	a.launch.done()
	assert(a.page=="hub")
	var f = a.home.next_match(a,c)
	assert(f.summer and f.country=="Japan" and f.minutes==90 and f.young=="Asian Cup")
	# The league waits.
	a.simulate()
	assert(a.page=="summer" and c.season==2 and c.week==1)
	var cup = Nations.edition(c,1)["Asian Cup"]
	var caps = int(p.get("caps",0))
	a.first.pressed.emit()
	assert(a.game!=null and a.game.lineup.size()==22 and a.game.lineup[9].id==10 and a.home_name=="Japan")
	assert(a.brand.key=="Asian Cup")
	a.game.set_physics_process(false)
	a.game.home = 2
	a.game.stats[9].goals = 2
	a.game.finished.emit(2,0,2,0)
	assert(a.page=="result" and p.caps==caps+1 and cup.lines[-1].goals==2 and cup.lines[-1].summer and cup.done==0)
	a.result(2,0,2,0)
	assert(p.caps==caps+1,"Booked once")
	a.leave()
	assert(a.page=="summer" and cup.done==1 and Nations.summer(c).day==2,"The others have played as well")
	assert(Nations.edition(c,1)["Asian Cup"].days[0].all(func(g): return g.size()==4))
	# From the bench.
	var strong = Nations.eleven(c,"Japan")
	for q in strong: if Nations.KIND.get(q.position,"")=="FWD": q.rating = 99
	c.skill = 90.0
	c.form = 6.5
	Youth.memo.stamp = []
	f = Nations.today(c)
	if not f.is_empty() and f.minutes==30:
		a.start_game("player",false,f)
		a.game.set_physics_process(false)
		assert(a.game.minute==60 and a.game.stats[9].minutes==30 and a.game.stats[9].has("replaced"))
		var home = a.game.home
		a.game.finished.emit(home,a.game.away,0,0)
		assert(cup.lines[-1].minutes==30)
		a.show_stats()
		a.leave()
	else: assert(false,"A strong attack leaves the player on the bench: "+str(f))
	# Into the knockout rounds and the final, which goes to penalties.
	c.skill = 95.0
	c.form = 8.0
	Youth.memo.stamp = []
	while cup.done<5:
		var tie = null if cup.rounds.is_empty() else Youth._game(cup,"Japan")
		if tie==null and not cup.rounds.is_empty() and cup.rounds[-1].ties[0].legs.is_empty(): cup.rounds[-1].ties[0].a = "Japan"
		if not cup.rounds.is_empty():
			# Japan win every tie.
			for row in cup.rounds[-1].ties:
				if "Japan" in [row.a,row.b] and row.legs.is_empty():
					row.legs = [[3,0] if row.a=="Japan" else [0,3]]
					row.win = "Japan"
		Nations.next_day(c)
	f = Nations.today(c)
	assert(f.final and f.decider and f.arena!="")
	a.start_game("player",false,f)
	a.game.set_physics_process(false)
	a.game.home = 1
	a.game.away = 1
	a.game.stats[9].goals = 1
	a.game.finished.emit(1,1,1,0)
	assert(a.shootout!=null)
	a.shootout.scores = [5,4]
	a.result(1,1,1,0)
	assert(a.ceremony.earned(a,c.season).name=="Asian Cup 2027" and a.cup_fixture.winner=="Japan")
	assert(cup.lines[-1].title and cup.lines[-1].kicks==[5,4])
	assert(preload("res://career/newsroom.gd").big(c,2,1).kind=="nation_title")
	a.leave()
	assert(cup.winner=="Japan" and a.page=="summer" and Nations.summer(c).is_empty())
	assert(preload("res://ui/cabinet.gd").collection(c).any(func(item): return item.name=="Asian Cup 2027"))
	assert(Nations.edition(c,1).values().all(func(t): return t.winner!=""))
	assert(c.legacy.news.any(func(item): return item.get("day",0)>0 and item.get("kind","")=="nation_title"))
	a.nations_ui.show(a,"Record")
	# Competitions of a season that is over have no fixtures any more, friendlies included.
	for part in [[a.nations_ui,Nations],[a.youth_ui,preload("res://career/youth.gd")]]:
		for year in range(1,c.season+1): for key in part[1].edition(c,year):
			part[0].open(a,"",year,key)
			for view in ["Table","Matches","Knockout","Scorers"]: part[0].open(a,"",year,key,view)
			assert(part[0].key==key and part[0].year==year)
	a.news_ui.open(a,"Country")
	assert(a.news_ui.stories(a,"Country").size()>=3)
	a.hub()
	assert(a.page=="hub")
	a.simulate()
	assert(c.week==2 and Nations.edition(c,2).has("European Championship qualifying"),"The new season has begun")
	# Nobody has to wait: the round simply finishes an open summer.
	print("Summer page, own matches, bench, penalties, final, trophy and the new season passed")
	quit()

func _away(a,c):
	var guard = 0
	while Nations.edition(c)["AFC Nations League"].weeks[Nations.edition(c)["AFC Nations League"].done]!=c.week and guard<8:
		c.simulate()
		guard += 1
	c.fitness = 100
	c.skill = 95.0
	c.squad()[9].erase("hurt")
	var f = a.home.next_match(a,c)
	assert(f.senior and f.country=="Japan" and not f.summer and f.arena=="")
	a.hub()
	a.start_game("player",false,f)
	a.game.set_physics_process(false)
	assert(a.matchday.round_label(a,"player").begins_with("GROUP MATCH"))
	a.game.finished.emit(0,0,0,0)
	assert(Nations.edition(c)["AFC Nations League"].lines[-1].played)
	a.leave()
	if a.page=="paper": a.paper.finish(a)
	assert(a.page=="hub" and a.home.next_match(a,c).get("country","")!="Japan")
