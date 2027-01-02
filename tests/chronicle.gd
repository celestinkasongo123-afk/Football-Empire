extends SceneTree
# The book of the season: every match once, the verdict, the summer plans, seasons nobody looked
# at, the academy, old careers, and the pages.
const Career = preload("res://career/career.gd")
const Book = preload("res://career/chronicle.gd")
const Academy = preload("res://career/academy.gd")
const Agenda = preload("res://career/agenda.gd")
const U = preload("res://career/universe.gd")
func _initialize(): call_deferred("run")

func begin(position := "ST", rating := 82, age := 23):
	var c = Career.new()
	c.use_new_slot("player")
	c.begin("player",U.ids.find("en.1"),6,false)
	c.set_origin(2,"Right","England",position,age,rating)
	c.squad()[9].name = "Marlon Reed"
	c.trust = 80
	return c

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	_verdict()
	_season()
	_academy()
	await _pages(a)
	print("Chronicle: one line for a match, verdicts, a whole season, summer plans, unread seasons, academy, saving and the pages passed")
	quit()

func _verdict():
	var c = begin()
	var good := {"apps":36,"goals":26,"assists":9,"saves":0,"clean":0,"average":7.6}
	var poor := {"apps":30,"goals":2,"assists":1,"saves":0,"clean":0,"average":6.1}
	assert(Book.grade(Book.points(c,good,2))[1] in ["A","A+"] and Book.grade(Book.points(c,poor,0))[1] in ["D","E"])
	assert(Book.points(c,good,1) > Book.points(c,good,0))
	# What a striker is asked for is not asked of somebody at the back.
	var back = begin("CB")
	var quiet := {"apps":36,"goals":2,"assists":2,"saves":0,"clean":0,"average":7.1}
	assert(Book.points(back,quiet,0) > Book.points(c,quiet,0)+2.0)
	# An ordinary season is a B or a C for everybody, in goal as well.
	var goal = begin("GK")
	var usual := [[goal,{"apps":38,"goals":0,"assists":1,"saves":105,"clean":9,"average":6.5}],[c,{"apps":38,"goals":24,"assists":14,"saves":0,"clean":0,"average":7.4}],[back,{"apps":38,"goals":4,"assists":8,"saves":0,"clean":0,"average":7.3}]]
	for u in usual: assert(Book.grade(Book.points(u[0],u[1],0))[1] in ["B","C"])
	# The best match is the one with the highest mark.
	var s: Dictionary = Book.sum_of([{"goals":0,"assists":0,"saves":0,"gf":1,"ga":0,"rating":6.8},{"goals":2,"assists":1,"saves":0,"gf":3,"ga":1,"rating":8.9}])
	assert(s.best==1 and s.goals==2 and s.clean==1 and s.wins==2 and is_equal_approx(s.average,7.85))

func _season():
	var c = begin()
	assert(Book.of(c).rows.is_empty() and not Book.due(c))
	var guard := 0
	while c.season == 1 and guard < 60:
		guard += 1
		c.simulate()
	assert(Book.due(c))
	var b: Dictionary = Book.of(c)
	var r: Dictionary = b.review
	assert(r.season==1 and r.club==c.club and r.apps > 20 and r.line.size()==r.apps and b.season==2)
	# The league matches in the book make the goals of the league season.
	var league: Array = r.line.filter(func(l): return l.kind=="league")
	assert(league.reduce(func(n,l): return n+l.goals,0)==c.season_log[-1].goals and league.size() <= c.rounds())
	assert(league.reduce(func(n,l): return n+l.assists,0)==c.season_log[-1].assists)
	assert(r.grade != "" and r.points >= 0)
	# Saved and opened again it is the same.
	c._save()
	var again = Career.new()
	again.slot = c.slot
	assert(again.resume("player"))
	assert(Book.due(again) and Book.of(again).review.apps==r.apps and Book.of(again).review.grade==r.grade)
	# Work on yourself.
	c.Skills.of(c)
	var p: Dictionary = c.squad()[9]
	var free: int = p.xp.free
	var two: Array = Book.weakest(c)
	var old: Array = two.map(func(k): return int(p[k]))
	var deserved := int(r.points)
	Book.finish(c,"nonsense")
	assert(Book.due(c))
	Book.finish(c,"work")
	assert(not Book.due(c) and p.xp.free==free+deserved and c.fitness <= 86)
	for i in 2: assert(int(p[two[i]]) >= old[i])
	assert(int(p[two[0]])==old[0]+2 or old[0]+2 > int(p.potential)+4)
	assert(Book.before(c).plan=="work" and not Book.before(c).has("line") and Book.before(c).top.rating >= Book.before(c).average)
	Book.finish(c,"work")
	assert(p.xp.free==free+deserved)	# only once
	# The next season that nobody looks at goes into the book by itself.
	for season in [2,3]:
		guard = 0
		while c.season == season and guard < 60:
			guard += 1
			c.simulate()
	assert(Book.due(c) and Book.of(c).past.size()==2 and Book.before(c).season==2 and Book.before(c).plan=="" and Book.of(c).review.season==3)
	c.form = 6.0
	c.fitness = 70
	Book.finish(c,"rest")
	assert(c.form >= 7.2 and c.fitness==100)
	# Being seen.
	Book.close(c,4)
	var money: int = c.earnings
	var fans: float = c.Life.of(c).fans
	Book.finish(c,"people")
	assert(c.earnings==money+c.wage*2 and c.Life.of(c).fans >= fans)
	# Too few matches for a verdict.
	assert(Book.before(c).grade=="" and Book.before(c).points==0)

func _academy():
	var c = begin("CM",58,16)
	c.squad()[9].stage = 0
	assert(Academy.active(c))
	for n in 6: c.simulate()
	var fit: int = Academy.record(c).history.filter(func(h): return h.season==c.season and h.fit).size()
	var b: Dictionary = Book.of(c)
	assert(b.rows.filter(func(l): return l.kind=="youth").size() >= fit and b.rows.all(func(l): return l.kind!="league"))

func _pages(a):
	a.career = begin("LW")
	var c = a.career
	a.season_ui.open(a)
	assert(a.page=="season" and a.first!=null)
	for n in 8: c.simulate()
	a.hub("Results")
	var found := false
	for node in a.find_children("*","",true,false): if "title" in node and str(node.title)=="YOUR SEASON": found = true
	assert(found)
	a.season_ui.open(a)
	await process_frame
	a.season_ui.back(a)
	assert(a.page=="tables")
	# At the end it comes by itself and wants an answer.
	while c.season == 1: c.simulate()
	OS.set_environment("FE_BOOK","1")
	# An award night of the same week comes first, the review right after it.
	var before := []
	for n in 4:
		a.hub()
		before.append(a.page)
		if a.page=="season": break
	assert(a.page=="season" and before.slice(0,-1).all(func(x): return x in ["gala","cinema"]),str(before))
	# Back puts it off. It stays open in the results.
	a.season_ui.back(a)
	assert(a.page!="season" and Book.due(c))
	a.hub()
	assert(a.page!="season")
	a.season_ui.open(a)
	a.first.pressed.emit()
	assert(not Book.due(c) and a.page!="season")
	OS.unset_environment("FE_BOOK")
	a.season_ui.open(a)
	a.season_ui.every(a)
	await process_frame
	assert(a.page=="season")
