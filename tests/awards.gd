extends SceneTree
# What a season is worth, months, the race for the great prize, the most beautiful goal
# and the real marks of the leagues. The awards themselves are in prizes.gd.
const Awards = preload("res://career/awards.gd")
const Career = preload("res://career/career.gd")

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
	print("Months, race, goal of the season and real records passed")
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
	assert(Awards.boots(c).size()==5)
	for tab in ["Race","Months","Records"]:
		a.awards_ui.show(a,tab)
		assert(a.page=="awards")
		await process_frame
	a.hub()
	var News = preload("res://career/newsroom.gd")
	for item in c.legacy.news.filter(func(n): return n.get("kind","") in ["month","mark_close","mark_broken"]):
		var page = News.article(c,item)
		assert(page.title!="" and "{" not in page.title+page.lead+"".join(page.body),str(item))
	assert(c.resume("player") and c.legacy.months.size()==months.size())
