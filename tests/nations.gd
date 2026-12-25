extends SceneTree
# Senior national teams: nine years of the calendar, squads of every country, the
# world ranking, call-ups, caps, the armband, records and careers from before.
const Nations = preload("res://career/nations.gd")
const Youth = preload("res://career/youth.gd")
const Inbox = preload("res://career/inbox.gd")

func _initialize():
	call_deferred("run")

func begin(nation="England",rating=84,age=23,mode="player"):
	var c = preload("res://career/career.gd").new()
	var league = c.Universe.ids.find("en.1")
	c.begin(mode,league,c.Universe.lists[league].find("en.arsenal-fc"),false)
	if mode=="player":
		c.set_origin(2,"Right",nation,"ST",age,rating)
		c.squad()[9].name = "Kit Marlow"
	return c

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	_calendar()
	_squads()
	_player()
	_record()
	_older()
	print("Nine years of national teams, 123 squads, ranking, call-ups, records and older careers passed")
	quit()

## One season of national teams without the league around it.
func season(c):
	Nations.draw(c)
	for week in range(1,c.rounds()+1):
		c.week = week
		for t in Nations.edition(c).values():
			while t.winner=="" and t.done<t.weeks.size() and t.weeks[t.done]<=week: Youth._step(c,t,t.weeks[t.done]==week)
	for t in Nations.edition(c).values(): assert(t.winner!="" or t.weeks[t.done]>t.length,t.key)
	Nations.finals(c)
	c.season += 1
	c.week = 1

func summer(c) -> Array:
	var seen = []
	var day = 0
	while not Nations.summer(c).is_empty():
		var now = Nations.summer(c)
		assert(now.day>day and now.today.size()>0,"Days go on")
		day = now.day
		for t in now.open: if t.name not in seen: seen.append(t.name)
		var games = Nations.day_of(c,now.season,now.day)
		assert(games.size()==now.today.size() and games.all(func(row): return row[2].all(func(g): return g[2].is_empty())))
		Nations.next_day(c)
		for row in Nations.day_of(c,now.season,now.day): for g in row[2]: assert(g[2].size()==2)
	assert(Nations.clock==0)
	return seen

func _calendar():
	var c = begin("Iceland",60)
	var total = Nations.points(c).values().reduce(func(sum,p): return sum+p,0.0)
	assert(Nations.points(c).size()==123 and Nations.ORDER.size()==123)
	for region in Youth.REGIONS: for nation in Youth.REGIONS[region]: assert(nation in Nations.ORDER,nation)
	var champions = {}
	for s in range(1,10):
		season(c)
		var now = Nations.edition(c,s)
		for t in now.values():
			_sound(t)
			if t.get("double",false) and not t.groups.is_empty():
				# Everybody meets everybody at home and away.
				for g in t.groups:
					for a in g: for b in g: if a!=b: assert(t.days.any(func(day): return day.any(func(game): return game[0]==a and game[1]==b)),t.key)
			if t.has("direct") and not t.get("first",false):
				assert(t.qualified.size()==t.direct+t.ties,t.key)
				var once = {}
				for n in t.qualified: once[n] = true
				assert(once.size()==t.qualified.size())
		var names = summer(c)
		match s%4:
			0:
				assert("World Cup %d"%(2026+s) in names)
				var cup = now["World Cup"]
				assert(cup.groups.size()==12 and cup.groups.all(func(g): return g.size()==4) and cup.rounds.map(func(r): return r.ties.size())==[16,8,4,2,1])
				var south = now["World Cup qualifying, South America"]
				assert(south.done==18 and Youth.table(south).all(func(row): return row.played==18),"Two seasons, one table")
				for host in Nations.hosts(c,"World Cup",s): assert(cup.groups.any(func(g): return host in g),"Hosts are there: "+host)
				for region in Nations.SLOTS: assert(cup.clubs.filter(func(n): return n in Youth.REGIONS[region]).size()>=Nations.SLOTS[region],region)
			2:
				for name in ["European Championship","Copa América","Africa Cup of Nations"]: assert("%s %d"%[name,2026+s] in names,name)
				assert(now["European Championship"].groups.size()==6 and now["European Championship"].rounds[0].ties.size()==8)
			1: assert("Asian Cup %d"%(2026+s) in names and "Gold Cup %d"%(2026+s) in names and now["UEFA Nations League"].rounds.size()==3)
			3: assert("Gold Cup %d"%(2026+s) in names and now["World Cup qualifying, South America"].winner=="–")
		for t in now.values():
			if not t.get("summer",false): continue
			assert(t.winner in t.clubs and t.ball.name!="" and t.young.age<=25 and t.order[0]==t.winner)
			champions[t.name] = t.winner
			# Nobody meets a team of the own group in the first knockout round.
			for tie in t.rounds[0].ties: assert(not t.groups.any(func(g): return tie.a in g and tie.b in g),t.name)
		assert(c.season==s+1 and c.week==1)
	assert(champions.size()>=15 and champions.values().reduce(func(out,n): return out if n in out else out+[n],[]).size()>=5)
	assert(absf(Nations.points(c).values().reduce(func(sum,p): return sum+p,0.0)-total)<60.0,"Points change hands, they are not made")
	assert(Nations.place(c,"Spain")<=20 and Nations.place(c,"Malta")>=80)
	# Past seasons are kept small.
	assert(Nations.edition(c,3).values().all(func(t): return t.days.is_empty() and t.has("top")))
	assert(var_to_bytes(c.legacy.nations).size()<900000)

func _sound(t: Dictionary):
	var once = {}
	for g in t.groups: for n in g:
		assert(not once.has(n),"%s twice in %s"%[n,t.key])
		once[n] = true
	for day in t.days:
		var busy = {}
		for g in day:
			for i in 2:
				assert(not busy.has(g[i]),"%s plays twice on a day of %s"%[g[i],t.key])
				busy[g[i]] = true
	assert(t.weeks.size()>=Youth.steps(t))
	for i in range(1,t.weeks.size()): assert(t.weeks[i]>t.weeks[i-1] or t.weeks[i]==0,t.key)

func _squads():
	var c = begin()
	# Invented players have a passport and a name that go with their league.
	var land = {}
	for squad in c.world["eg.1"].rosters: for p in squad: if not p.has("uid"): land[p.nation] = int(land.get(p.nation,0))+1
	assert(land.Egypt>150 and land.Egypt<land.values().reduce(func(sum,n): return sum+n,0) and not land.has("England"))
	var Names = preload("res://career/names.gd")
	var dice = RandomNumberGenerator.new()
	for nation in ["Japan","Brazil","Norway","Egypt"]:
		for i in 40: assert(not Names.real.has(Names.of(nation,dice)))
	for nation in Nations.ORDER:
		var list = Nations.squad(c,nation)
		assert(list.size()==23,nation)
		for kind in Nations.PLACES: assert(list.filter(func(p): return Nations.KIND.get(p.position,"MID")==kind).size()==Nations.PLACES[kind],nation+kind)
		var ids = {}
		for p in list: ids[p.id] = true
		assert(ids.size()==23,nation)
		var team = Youth.side(c,{"nations":true,"age":99,"senior":true},nation,false)
		assert(team.size()==11 and team[0].position=="GK" and team.all(func(p): return p.nation==nation and p.has("finishing") and p.name!="" and not p.has("card")),nation)
		assert(Nations.code(nation).length()==3)
	assert(Nations.quality(c,"Spain")>Nations.quality(c,"Norway") and Nations.quality(c,"Norway")>Nations.quality(c,"Malta")+8)
	var codes = Nations.ORDER.map(func(n): return Nations.code(n))
	for code in codes: assert(codes.count(code)==1,code)

func _player():
	var c = begin("England",91,24)
	var p = c.squad()[9]
	c.form = 7.0
	c.fitness = 100
	assert(Nations.role(c)["in"] and Nations.role(c).minutes==90)
	c.skill = 82.0
	c.form = 6.5
	var bench = Nations.role(c)
	assert(bench["in"]==(Nations.standing(c).rank<=5) and (not bench["in"] or bench.minutes==30))
	c.skill = 70.0
	assert(not Nations.role(c)["in"] and Nations.role(c).why.begins_with("Not in the 23"))
	c.skill = 91.0
	c.fitness = 50
	assert(not Nations.role(c)["in"])
	c.fitness = 100
	# The first call, the first cap and the first goal.
	for i in 6: 
		c.fitness = 100
		c.skill = maxf(c.skill,91.0)
		p.erase("hurt")
		c.simulate()
	assert(p.caps>=1 and p.journal.any(func(row): return "Senior debut" in str(row)))
	assert(Inbox.rows(c).any(func(m): return "For the first time" in m.title) and Inbox.rows(c).any(func(m): return m.title=="Your first cap"))
	assert(c.legacy.news.any(func(item): return item.get("kind","")=="nation_debut"))
	assert(Youth.record(c,true).size()>=1 and Youth.record(c).all(func(l): return not l.get("senior",false)))
	assert(preload("res://career/cups.gd").record(c).size()>=p.caps,"The old record page knows the new matches")
	# Captain after many caps.
	p.caps = 44
	var t = Nations.edition(c).values().filter(func(x): return "England" in x.clubs)[0]
	var line = {"goals":1,"assists":0,"rating":7.5,"gf":2,"ga":0,"opponent":"Wales","stage":"Group match 1","week":7,"won":true}
	Nations.capped(c,t,line)
	assert(p.caps==45 and Nations.captain(c))
	# The end by the player's own wish.
	Nations.retire(c)
	assert(not Nations.role(c)["in"] and not Nations.captain(c) and p.intl_retired==1)
	# In the academy the country has youth teams.
	var young = begin("England",70,16)
	assert(not Nations.role(young)["in"])
	for i in 5: young.simulate()
	assert(not Inbox.rows(young).any(func(m): return m.link=="Nations"))
	# Managers follow, they do not play.
	var boss = begin("",0,0,"manager")
	for i in 10: boss.simulate()
	assert(boss.squad()[9].get("mail",[]).is_empty() and Nations.edition(boss).size()>=4 and Nations.today(boss).is_empty())

func _record():
	var c = begin("England",91,24)
	c.simulate()
	var p = c.squad()[9]
	var mark = Nations.record_of("England")
	assert(mark[1] is int and mark[1]>=78 and Nations.ORDER.filter(func(n): return Nations.record_of(n).is_empty()).size()<=1)
	var t = Nations.edition(c)["UEFA Nations League"]
	var line = {"goals":1,"assists":0,"rating":7.5,"gf":1,"ga":0,"opponent":"Wales","stage":"Group match 1","week":7,"won":true}
	p.caps = 90
	p.international_goals = mark[1]-6
	Nations.capped(c,t,line)
	assert(c.legacy.news.any(func(item): return item.get("kind","")=="nation_chase"))
	p.international_goals = mark[1]
	Nations.capped(c,t,line)
	assert(c.legacy.news.any(func(item): return item.kind=="nation_record" if item.has("kind") else false))
	var before = c.legacy.news.filter(func(item): return item.get("kind","")=="nation_record").size()
	Nations.capped(c,t,line)
	assert(c.legacy.news.filter(func(item): return item.get("kind","")=="nation_record").size()==before,"A record falls once")
	assert(c.Life.of(c).posts.any(func(post): return post.get("kind","")=="press.nat.record"))
	assert(c.Life.of(c).posts.all(func(post): return "{" not in post.text))
	var News = preload("res://career/newsroom.gd")
	for item in c.legacy.news: 
		var page = News.article(c,item)
		assert(page.title!="" and "{" not in page.title+page.lead+"".join(page.body),str(item))

func _older():
	# A season that had drawn the old tournaments goes on without the new ones.
	var c = begin("England",88)
	for i in 6: c.simulate()
	c.legacy.erase("nations")
	c.legacy.erase("ranking")
	c.cups[c.season] = {"World Cup":{"teams":[],"games":[],"winner":"Brazil"}}
	c.simulate()
	assert(Nations.edition(c).is_empty())
	# Before the old draw the new calendar begins at once, and makes nothing up.
	var d = begin("England",88)
	for i in 5: d.simulate()
	d.legacy.erase("nations")
	d.legacy.erase("ranking")
	var caps = d.squad()[9].get("caps",0)
	d.simulate()
	assert(Nations.edition(d).size()>=4 and d.squad()[9].caps<=caps+1)
	# Fictional leagues have the same nations.
	var e = preload("res://career/career.gd").new()
	e.begin("player",0,2,false)
	e.set_origin(3,"Right","Brazil","AM",22,90)
	for i in 9: e.simulate()
	assert(Nations.edition(e).size()>=4 and e.squad()[9].get("caps",0)>=1)
