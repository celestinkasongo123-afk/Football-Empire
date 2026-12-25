extends SceneTree
# Awards: months, the race, the great night with its stage and speech, prizes in
# the cabinet, the goal of the year and the real marks of the leagues.
const Awards = preload("res://career/awards.gd")
const Career = preload("res://career/career.gd")
const Cabinet = preload("res://ui/cabinet.gd")

func _initialize():
	call_deferred("run")

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	_worth()
	_marks()
	_strikes()
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	await _season(a)
	_managers()
	print("Months, race, nominations, gala, speech, cabinet, goal of the year and records passed")
	quit()

func line(position="ST",goals=20,assists=5,clean=10,rating=7.2,level=88,title=false):
	return {"id":77,"name":"A B","club":"X","position":position,"goals":goals,"assists":assists,"clean":clean,"apps":34,"rating":rating,"level":level,"title":title}

func _worth():
	assert(Awards.worth(line("ST",25),80.0)>Awards.worth(line("ST",15),80.0))
	assert(Awards.worth(line("ST",25),80.0)>Awards.worth(line("ST",25),67.0)+8,"A strong league counts more")
	assert(Awards.worth(line("CB",5),80.0)>Awards.worth(line("ST",5),80.0),"Goals of defenders are worth more")
	assert(Awards.worth(line("ST",20,5,10,7.2,88,true),80.0)>Awards.worth(line(),80.0)+6)

func _marks():
	var c = Career.new()
	c.begin("player",c.Universe.ids.find("es.1"),0,false)
	c.set_origin(2,"Right","Spain","ST",24,90)
	c.Legacy.ready(c)
	var rows = Awards.chase(c)
	assert(rows.size()>=5 and rows.any(func(r): return r.holder=="Lionel Messi" and r.mark==474) and rows.all(func(r): return r.mark is int and r.own==0))
	c.legacy.tally = {"es.1":{"goals":473,"assists":0,"apps":400}}
	c.season_goals = 20
	c.season_goals += 1
	Awards.count(c,1,0,90)
	assert(not c.legacy.news.any(func(n): return n.get("kind","")=="mark_broken"),"Level is not broken")
	c.season_goals += 1
	Awards.count(c,1,0,90)
	assert(c.legacy.news.any(func(n): return n.get("kind","")=="mark_broken" and n.x.o=="Lionel Messi"))
	var before = c.legacy.news.size()
	c.season_goals += 1
	Awards.count(c,1,0,90)
	assert(c.legacy.news.size()==before,"A mark falls once")
	c.season_goals = 47
	Awards.count(c,1,0,90)
	assert(c.legacy.news[0].kind=="mark_close" and c.legacy.news[0].x.n==50)
	# Every league with marks exists.
	for key in Awards.marks.leagues: assert(key in c.Universe.ids,key)

func _strikes():
	var c = Career.new()
	c.begin("player",0,0,false)
	Awards.goal(c,[{"range":11.0,"kind":"penalty","solo":0.0,"minute":3},{"range":9.0,"kind":"standard","solo":2.0,"minute":30}],"X",1)
	var plain = c.legacy.strike.beauty
	Awards.goal(c,[{"range":27.0,"kind":"volley","solo":1.0,"minute":80}],"Y",1)
	assert(c.legacy.strike.beauty>plain and c.legacy.strike.against=="Y" and c.legacy.strike.what=="a volley from 27 metres")
	Awards.goal(c,[{"range":8.0,"kind":"standard","solo":0.0,"minute":9}],"Z",1)
	assert(c.legacy.strike.against=="Y")
	Awards.photograph(c,[{"kind":"joy","who":10,"file":"a"},{"kind":"strike","who":10,"file":"b"},{"kind":"strike","who":3,"file":"c"}],1)
	assert(c.legacy.strike.photo=="b" and not c.legacy.strike.has("new"))

func _season(a):
	var c = a.career
	var league = c.Universe.ids.find("en.1")
	c.begin("player",league,c.Universe.lists[league].find("en.arsenal-fc"),false)
	c.set_origin(2,"Right","England","ST",24,96)
	c.squad()[9].name = "Kit Marlow"
	for i in 12: c.simulate()
	var months = c.legacy.months
	assert(months.size()>=2 and months.all(func(m): return m.apps>=2 and m.next.size()==3 and m.month in Awards.MONTHS))
	var race = Awards.race(c,30)
	assert(race.size()==30 and range(29).all(func(i): return race[i].score>=race[i+1].score))
	assert(race.map(func(r): return r.club).reduce(func(out,n): return out if n in out else out+[n],[]).size()>8,"The whole world takes part")
	Awards.goal(c,[{"range":31.0,"kind":"volley","solo":0.0,"minute":80}],"Chelsea FC",1)
	while c.season==1: c.simulate()
	assert(c.legacy.best.season==1 and c.legacy.best.rows.any(func(r): return r.id==10))
	for key in c.world: assert(c.world[key].legacy.has("best") or c.world[key].season==1,key)
	c.squad()[9].erase("unsigned")
	c.legacy.summer_seen = 99
	c.legacy.launch = 99
	assert(Awards.edition(c,1).is_empty())
	while c.week<Awards.gala_week(c): c.simulate()
	var night = Awards.edition(c,1)
	assert(night.open and Awards.tonight(c) and night.ball.size()==30 and night.keeper.all(func(r): return r.position=="GK") and night.team.size()==11 and night.goal.size()==3)
	var ids = {}
	for r in night.ball: ids[r.id] = true
	assert(ids.size()==30 and range(29).all(func(i): return night.ball[i].votes>=night.ball[i+1].votes))
	ids = {}
	for r in night.team: ids[r.id] = true
	assert(ids.size()==11)
	assert(night.shoe[0].points>=night.shoe[4].points)
	assert(Awards.invited(c) and Awards.honours(c).filter(func(h): return h.name!="Player of the Month").is_empty(),"Nobody knows before the envelope is open")
	assert(c.Inbox.rows(c).any(func(m): return m.link=="Awards"))
	assert(c.resume("player") and Awards.tonight(c))
	c.legacy.summer_seen = 99
	c.legacy.launch = 99
	# The player shall win, whatever the season was like.
	night = Awards.edition(c,1)
	var at = night.ball.find_custom(func(r): return r.id==10)
	if at<0: night.ball[0] = night.ball[0].merged({"id":10,"name":"Kit Marlow","club":c.club},true)
	elif at>0:
		var mine = night.ball.pop_at(at)
		mine.votes = night.ball[0].votes+10
		night.ball.push_front(mine)
	a.hub()
	assert(a.page=="gala","The evening opens by itself")
	var g = a.gala_ui
	a.set_process(false)
	var seen = []
	var guard = 0
	while a.page=="gala" and guard<4000:
		guard += 1
		if g.STEPS[g.step][0] not in seen: seen.append(g.STEPS[g.step][0])
		if g.STEPS[g.step][0]=="speech" and g.clock>.3:
			assert(a.canvas.get_children().filter(func(n): return n.has_meta("speech") and not n.is_queued_for_deletion()).size()==3)
			var fans = c.Life.of(c).fans
			g._say(0)
			assert(c.Life.of(c).fans>=fans)
			continue
		g.tick(a,.1)
		if guard%40==0: await process_frame
	assert(seen==["open","keeper","shoe","goal","team","list","three","envelope","winner","speech","close"],str(seen))
	assert(a.page=="awards" and not night.open)
	assert(Awards.honours(c).any(func(h): return h.name=="Ballon d'Or" and h.season==1))
	assert(Cabinet.collection(c)[0].kind=="ball","The ball stands in front")
	assert(c.legacy.news.any(func(n): return n.get("kind","")=="gala_ball"))
	assert(c.squad()[9].journal.any(func(row): return "Ballon d'Or 2027" in str(row)))
	a.set_process(true)
	for tab in a.awards_ui.TABS:
		a.awards_ui.show(a,tab)
		assert(a.page=="awards")
		await process_frame
	a.legacy_ui.show_panel(a,"World")
	assert(a.page=="awards")
	a.hub()
	assert(a.page=="hub")
	var News = preload("res://career/newsroom.gd")
	for item in c.legacy.news.filter(func(n): return str(n.get("kind","")).begins_with("gala") or n.get("kind","") in ["month","mark_close","mark_broken"]):
		var page = News.article(c,item)
		assert(page.title!="" and "{" not in page.title+page.lead+"".join(page.body),str(item))
	# The next night, skipped: the envelopes open without anybody watching.
	while c.season==2: c.simulate()
	while c.week<=Awards.gala_week(c): c.simulate()
	assert(not Awards.edition(c,2).is_empty() and not Awards.edition(c,2).open and Awards.edition(c,1).ball.size()==10)
	assert(var_to_bytes(c.legacy.gala).size()<60000)
	c.season_log[-1].goals = 12
	assert(Awards.total(c,"en.1","apps")>20 and c.resume("player") and Awards.edition(c,1).ball[0].id==10)

func _managers():
	var c = Career.new()
	c.begin("manager",c.Universe.ids.find("de.1"),2,false)
	while c.season==1: c.simulate()
	while c.week<=Awards.gala_week(c): c.simulate()
	assert(not Awards.edition(c,1).open and not Awards.invited(c) and Awards.honours(c).is_empty())
	assert(c.squad()[9].get("mail",[]).is_empty())
