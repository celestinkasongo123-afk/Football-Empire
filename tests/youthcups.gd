extends SceneTree
const Youth = preload("res://career/youth.gd")
const Academy = preload("res://career/academy.gd")
const Inbox = preload("res://career/inbox.gd")
const Kits = preload("res://game/kits.gd")
const Flag = preload("res://ui/flag.gd")

func _initialize():
	run.call_deferred()

func begin(age := 16, club := "en.arsenal-fc", nation := "England", mode := "player", rating := 62):
	var c = preload("res://career/career.gd").new()
	var at = c.Universe.ids.find(club.get_slice(".",0)+".1")
	c.begin(mode,at,c.Universe.lists[at].find(club),false)
	if mode=="player": c.set_origin(0 if age<18 else 1,"Right",nation,"ST",age,rating)
	return c

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	_countries()
	_mail()
	_reserves()
	_manager()
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	await _pages(a)
	await _matches(a)
	a.queue_free()
	await process_frame
	print("Youth: 123 countries, academy mail, Under-21 league, talents, managers, pages, group match, shoot-out, trophy and old careers passed")
	quit()

func _countries():
	var all = []
	for region in Youth.REGIONS: all.append_array(Youth.REGIONS[region])
	assert(all.size()>=120)
	for nation in all:
		assert(all.count(nation)==1 and Kits.NATIONAL.has(nation) and Flag.FLAGS.has(nation),nation)
		assert(Kits.national(nation).shirt is Color and Kits.flag(nation)!=null)
	var codes = Kits.NATIONAL.values().map(func(v): return v.get_slice(" ",0))
	for code in codes: assert(code.length()==3 and codes.count(code)==1,code)
	for key in Youth.CLUBS.keys()+Youth.NATIONS.keys(): assert(preload("res://ui/league_style.gd").CUPS.has(key),key)

# In the academy nobody writes about the first team.
func _mail():
	var c = begin()
	c.squad()[9].mail = [{"id":"x","date":"S01  R01","title":"Champions League draw","body":"You will meet others.","link":"Cups","read":false}]
	assert(Inbox.rows(c).is_empty() and Inbox.unread(c)==0,"Old letters of the first team are left out")
	for i in 30:
		c.simulate()
		for m in c.squad()[9].mail: assert(m.link in ["Youth","Medical","Offers","Cups","Story","Position","Skills","Milestones"] and (m.link!="Cups" or m.id=="x"),m.title)
	var titles = Inbox.rows(c).map(func(m): return m.title)
	for word in ["Welcome to the academy","Academy report","Riviera Youth Cup"]: assert(titles.any(func(t): return word in t),word)
	assert(not titles.any(func(t): return "Selection" in t or "Champions League" in t))
	# The front page belongs to the academy as well.
	var top = preload("res://ui/news.gd").new().stories({"career":c},"Top stories")
	assert(top.size()>5)
	for item in top:
		var facts = preload("res://career/newsroom.gd").read(c,item)
		assert(not facts.kind.begins_with("report") and facts.kind not in ["preview","cupnext","cupout","derby_win"] and "{" not in preload("res://career/newsroom.gd").article(c,item).title,facts.kind)
	# After graduation the manager writes again.
	Inbox.send(c,"test","Selection","x","Manager")
	assert(not titles.has("Selection"))
	c.squad()[9].stage = 1
	Inbox.send(c,"test","Selection","x","Manager")
	assert(Inbox.rows(c)[0].title=="Selection")

# Between the academy and the first team there is the Under-21 league.
func _reserves():
	var c = begin(19,"en.arsenal-fc","England","player",64)
	c.trust = 5
	c.simulate()
	c.trust = 5
	c.fitness = 100
	assert(c.week==2 and c.match_plan().minutes==0)
	var f = Youth.fixture(c,"Under-21 League")
	assert(f.stage=="Matchday 1" and not f.decider and not f.has("country"))
	var line = Youth.sides(c,f)
	assert(line.size()==22 and line[9].id==10 and line.all(func(p): return p.age<=21))
	c.trust = 5
	Youth.book(c,f,[3,1,2,0],[])
	assert(c.trust>=5 and Youth.fixture(c,"Under-21 League").is_empty())
	var t = Youth.edition(c)["Under-21 League"]
	c.simulate()
	assert(t.done==1 and t.lines.size()==1 and t.lines[0].goals==2)
	assert(Youth.table(t).size()==c.CLUBS.size())
	# With the first team there is no time for it.
	c.trust = 100
	c.skill = 95
	c.squad()[9].rating = 95
	assert(c.match_plan().minutes>0 and not Youth.role(c,t)["in"])
	# And at 22 it is over.
	c.trust = 5
	c.skill = 60
	c.squad()[9].age = 22
	assert(not Youth.role(c,t)["in"])

func _manager():
	var c = begin(0,"es.fc-barcelona","","manager")
	for i in 38: c.simulate()
	assert(c.squad()[9].get("mail",[]).is_empty() and Youth.due(c).is_empty())
	for t in Youth.edition(c,1).values(): assert(t.winner!="",t.key)
	# Fictional leagues have their own small world, and an old career starts at once.
	var d = preload("res://career/career.gd").new()
	d.begin("player",0,2,false)
	d.set_origin(0,"Right","Brazil","AM")
	for i in 9: d.simulate()
	d.legacy.erase("youth")
	d.simulate()
	assert(Youth.edition(d).has("Youth Cup") and Youth.edition(d).has("U18 Copa América"))
	for t in Youth.edition(d).values():
		if t.key!="Youth Cup": for line in t.lines: assert(line.week==10,"Nothing is made up for weeks that have passed")

func _pages(a):
	var c = begin()
	a.career = c
	for i in 14: c.simulate()
	for page in a.youth_ui.PAGES:
		a.youth_ui.show(a,page)
		assert(a.page=="youth" and a.canvas.get_viewport().gui_get_focus_owner()!=null)
	for key in Youth.edition(c):
		for view in ["Table","Matches","Knockout","Scorers"]:
			a.youth_ui.open(a,"",0,key,view)
			assert(a.page=="youth" and a.youth_ui.key==key)
	a.youth_ui.back(a)
	assert(a.page=="hub")
	a.club_ui.inbox(a)
	a.club_ui.open_mail(a,Inbox.rows(c)[0])
	a.hub()
	while c.season==1: c.simulate()
	c.simulate()
	for key in Youth.edition(c,1): a.youth_ui.open(a,"",1,key)
	await process_frame

func _matches(a):
	var c = begin(17,"en.arsenal-fc","England","player",66)
	a.career = c
	var guard = 0
	while Youth.due(c).filter(func(f): return f.has("country")).is_empty() and guard<20:
		c.simulate()
		c.fitness = 100
		c.squad()[9].erase("hurt")
		guard += 1
	var f = a.home.next_match(a,c)
	assert(f.has("country") and f.has("young"),"The country comes first")
	var t = Youth.edition(c)[f.young]
	a.hub()
	a.start_game("player",false,f)
	var g = a.game
	g.set_physics_process(false)
	assert(g.lineup.size()==22 and g.lineup[9].id==10 and a.home_name=="England" and a.rival==f.opponent)
	assert(g.knockout==f.decider)
	g.stats[9].goals = 1
	if f.decider:
		# A draw goes to penalties.
		g.home = 1
		g.away = 1
		g.finished.emit(1,1,1,0)
		assert(a.shootout!=null and not t.lines.any(func(l): return l.week==c.week))
		a.shootout.scores = [4,2]
		a.result(1,1,1,0)
	else:
		g.home = 2
		g.finished.emit(2,0,1,0)
	assert(a.page=="result" and t.lines.size()>=1 and t.lines[-1].played and t.lines[-1].goals==1 and t.lines[-1].won)
	assert(c.squad()[9].youth_caps[18][0]>=1)
	var lines = t.lines.size()
	a.result(2,0,1,0)
	assert(t.lines.size()==lines,"Booked once")
	a.leave()
	assert(a.page in ["hub","paper","academy_sub"])
	# A final of the academy ends with a trophy.
	var cup = Youth.edition(c)["Riviera Youth Cup"]
	var me = Youth.mine(c,cup)
	var other = cup.clubs.filter(func(k): return k!=me)[0]
	cup.rounds = [{"name":"Quarter-finals","legs":1,"rest":[],"ties":[]},{"name":"Semi-finals","legs":1,"rest":[],"ties":[]},{"name":"Final","legs":1,"rest":[],"ties":[{"a":me,"b":other,"legs":[],"win":""}]}]
	cup.done = 2
	cup.weeks[2] = c.week
	c.fitness = 100
	f = Youth.fixture(c,"Riviera Youth Cup")
	assert(f.final and f.decider)
	a.start_game("player",false,f)
	a.game.set_physics_process(false)
	a.game.home = 1
	a.game.stats[9].goals = 1
	a.game.finished.emit(1,0,1,0)
	assert(a.ceremony.earned(a,c.season).name=="Riviera Youth Cup")
	assert(cup.lines[-1].title and Youth.honours(c).any(func(h): return h.name=="Riviera Youth Cup"))
	a.leave()
	if a.page=="paper": a.paper.finish(a)
	c.simulate()
	assert(cup.winner==me)
	assert(preload("res://ui/cabinet.gd").collection(c).any(func(item): return item.name=="Riviera Youth Cup"))
	await process_frame
