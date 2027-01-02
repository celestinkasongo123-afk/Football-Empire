extends SceneTree
# The team of the week from the marks of every match, and the battle for the place.
const Career = preload("res://career/career.gd")
const Eleven = preload("res://career/eleven.gd")
const Place = preload("res://career/place.gd")
const Awards = preload("res://career/awards.gd")
const U = preload("res://career/universe.gd")
func _initialize(): call_deferred("run")

func begin(position := "ST", rating := 80, team := 6):
	var c = Career.new()
	c.use_new_slot("player")
	c.begin("player",U.ids.find("en.1"),team,false)
	c.set_origin(2,"Right","England",position,23,rating)
	c.squad()[9].name = "Marlon Reed"
	c.trust = 75
	return c

func row(id: int, place: String, score: float) -> Dictionary: return {"id":id,"name":"P%d"%id,"club":"X","position":place,"rating":score,"goals":0,"assists":0,"clean":false,"score":score}

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	_pick()
	_round()
	_count()
	_start()
	_marks()
	_deeds()
	await _pages(a)
	print("Eleven: the best of each position, real marks, counts and runs, milestones, rivals, marks that move the bar, deeds, both ends, selection and the pages passed")
	quit()

func _pick():
	var rows := []
	var n := 20
	for place in ["GK","RB","CB","LB","CM","DM","AM","RW","ST","LW"]: for k in 4:
		n += 1
		rows.append(row(n,place,6.0+k*.5))
	var team: Array = Eleven.pick(rows)
	assert(team.size()==11 and team.filter(func(r): return r.position=="CB").size()==2)
	for r in team: assert(r.rating >= (7.0 if r.position=="CB" else 7.5),str(r))
	var ids := team.map(func(r): return r.id)
	for id in ids: assert(ids.count(id)==1)

func _round():
	# Everybody in it has played in this round, for a club of the league.
	var c = begin()
	for n in 3: c.simulate()
	var week: Dictionary = c.legacy.eleven
	assert(week.week==3 and week.season==1 and week.rows.size()==11 and c.weekly.is_empty())
	for r in week.rows: assert(r.club in c.CLUBS and r.rating >= 6.0)
	assert(week.rows.any(func(r): return r.id==week.best))
	assert(week.rows.all(func(r): return r.score <= week.rows[week.rows.find_custom(func(x): return x.id==week.best)].score))
	# It is the same after saving.
	c._save()
	var again = Career.new()
	again.slot = c.slot
	assert(again.resume("player") and again.legacy.eleven==week)
	# A manager has one as well, and no letters about it.
	var m = Career.new()
	m.use_new_slot("manager")
	m.begin("manager",U.ids.find("en.1"),6,false)
	m.simulate()
	assert(m.legacy.eleven.rows.size()==11 and not m.squad()[9].has("elevens"))

func _count():
	var c = begin()
	c.simulate()
	c.squad()[9].erase("elevens")
	var base := []
	for i in 11: for k in 3: base.append(row(100+i*10+k,["GK","RB","CB","LB","CM","DM","AM","RW","ST","LW","CB"][i],6.5+k*.2))
	for n in 3:
		c.weekly = base.duplicate(true)+[row(10,"ST",9.0)]
		Eleven.close(c)
	var e: Dictionary = Eleven.book(c)
	assert(e.all==3 and e.now==3 and e.run==3 and e.long==3 and e.best[0]==9.0)
	assert(c.legacy.eleven.best==10)
	assert(preload("res://career/milestones.gd").now(c,"eleven")==3 and preload("res://career/milestones.gd").reached(c,"eleven")==2)
	assert(c.squad()[9].mail.any(func(m): return m.link=="Eleven"))
	# Not played: the run goes on. Played and not in it: the run is over.
	c.weekly = base.duplicate(true)
	Eleven.close(c)
	assert(Eleven.book(c).run==3 and not c.legacy.eleven.has("own"))
	c.weekly = base.duplicate(true)+[row(10,"ST",6.1)]
	Eleven.close(c)
	assert(Eleven.book(c).run==0 and Eleven.book(c).all==3 and c.legacy.eleven.ahead.position=="ST" and c.legacy.eleven.ahead.score > 6.1)
	c.season += 1
	assert(Eleven.book(c).now==0 and Eleven.book(c).all==3)

func rival_of(c, gap := -3) -> Dictionary:
	# Somebody on the bench for the same position, a little weaker.
	for i in range(11,18): if c.squad()[i].position!="GK":
		var p: Dictionary = c.squad()[i]
		p.position = c.squad()[9].position
		p.rating = roundi(c.skill)+gap
		return p
	return {}

func _start():
	var c = begin()
	for i in range(11,18): c.squad()[i].rating = 50
	for i in range(11,18): c.squad()[i].potential = 55
	c.week = 5
	Place.dawn(c)
	assert(Place.now(c).is_empty() and Place.pull(c)==0.0)	# nobody is good enough
	var p := rival_of(c)
	c.week = 2
	Place.dawn(c)
	assert(Place.now(c).is_empty())
	c.week = 5
	Place.dawn(c)
	assert(Place.now(c).id==p.id and Place.rival(c)==p and absf(Place.now(c).bar) < 40)
	assert(c.squad()[9].mail.any(func(m): return m.link=="Place"))
	# A young one with a future does not have to be as good.
	var y = begin()
	for i in range(11,18): y.squad()[i].rating = 50
	for i in range(11,18): y.squad()[i].potential = 55
	var kid := rival_of(y,-13)
	y.week = 5
	kid.age = 27
	kid.potential = 90
	Place.dawn(y)
	assert(Place.now(y).is_empty())
	kid.age = 18
	Place.dawn(y)
	assert(Place.now(y).id==kid.id)
	# If one of the two leaves, it is over.
	y.squad()[9].place.id = 987654
	Place.dawn(y)
	assert(Place.now(y).is_empty())

func _marks():
	var c = begin()
	var p := rival_of(c)
	c.week = 5
	Place.dawn(c)
	var bar: float = Place.now(c).bar
	c.weekly = []
	Place.after(c,90,8.6)
	assert(Place.now(c).bar > bar and Place.now(c).log.size()==1 and Place.now(c).log[0].mine==8.6 and not Place.now(c).log[0].they)
	bar = Place.now(c).bar
	c.weekly = [row(p.id,p.position,8.0)]
	Place.after(c,90,5.5)
	assert(Place.now(c).bar < bar-15 and Place.now(c).log[0].they)
	# It weighs in the selection, a little.
	c.squad()[9].place.bar = 100.0
	var up: float = c.match_plan().score
	c.squad()[9].place.bar = -100.0
	var down: float = c.match_plan().score
	assert(is_equal_approx(up-down,6.0),"%.2f"%(up-down))
	# Both ends.
	c.Skills.of(c)
	var free: int = c.squad()[9].xp.free
	var trust: int = c.trust
	c.squad()[9].place.bar = 95.0
	c.weekly = []
	Place.after(c,90,9.5)
	assert(Place.now(c).is_empty() and c.squad()[9].xp.free==free+2 and c.trust==mini(100,trust+8) and Place.pull(c)==2.0 and c.squad()[9].places_won==1)
	Place.dawn(c)
	assert(Place.now(c).is_empty())	# peace for a while
	c.squad()[9].place_rest = 0
	c.squad()[9].place_tried.ids = []
	c.week = 20
	Place.dawn(c)
	trust = c.trust
	c.squad()[9].place.bar = -96.0
	c.weekly = [row(p.id,p.position,9.0)]
	Place.after(c,90,4.5)
	assert(Place.now(c).is_empty() and c.trust==trust-8)

func _deeds():
	var c = begin()
	rival_of(c)
	c.week = 5
	Place.dawn(c)
	c.fitness = 90
	var bar: float = Place.now(c).bar
	assert(Place.ready(c) and not Place.act(c,"claim") and Place.act(c,"extra"))
	assert(is_equal_approx(Place.now(c).bar,bar+9.0) and c.fitness==83 and not Place.ready(c) and not Place.act(c,"help"))
	# Asking for the place needs better marks.
	c.week = 6
	Place.now(c).log.push_front({"week":5,"mine":8.0,"theirs":6.0,"played":true,"they":false})
	bar = Place.now(c).bar
	assert(Place.act(c,"claim") and Place.now(c).bar > bar)
	c.week = 7
	Place.now(c).log = [{"week":6,"mine":5.0,"theirs":7.0,"played":true,"they":false}]
	bar = Place.now(c).bar
	var trust: int = c.trust
	assert(Place.act(c,"claim") and Place.now(c).bar < bar and c.trust==trust-4)
	# Three helping hands make a friend.
	for n in 3:
		c.week = 8+n
		assert(Place.act(c,"help"))
	assert(Place.now(c).is_empty())

func _pages(a):
	a.career = begin()
	var c = a.career
	a.eleven_ui.open(a)
	assert(a.first!=null)
	a.place_ui.open(a)
	assert(a.first!=null)
	for n in 2: c.simulate()
	a.eleven_ui.open(a)
	await process_frame
	a.hub("Results")
	assert(a.canvas.get_children().any(func(b): return b is Button and "title" in b and b.title=="TOP ELEVEN"))
	rival_of(c)
	c.week = 5
	c.squad()[9].erase("place")
	c.squad()[9].place_rest = 0
	c.squad()[9].erase("place_tried")
	Place.dawn(c)
	assert(not Place.now(c).is_empty())
	a.place_ui.open(a)
	await process_frame
	a.first.pressed.emit()
	assert(not Place.ready(c) and a.first!=null)
	a.talks_ui.open(a)
	assert(a.canvas.get_children().any(func(b): return b is Button and b.text=="Your place"))
	a.story_ui.open(a,"Milestones")
	a.career = Career.new()
	a.career.use_new_slot("manager")
	a.career.begin("manager",U.ids.find("en.1"),6,false)
	a.career.simulate()
	a.eleven_ui.open(a)
	await process_frame
	a.hub("Results")
