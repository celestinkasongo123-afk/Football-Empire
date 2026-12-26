extends SceneTree
# The story of a player: abilities on the pitch, people, moments, ambitions, worth, hall of fame, farewell and routine.
const Career = preload("res://career/career.gd")
const Story = preload("res://career/story.gd")
const Skills = preload("res://career/skills.gd")
const Hall = preload("res://career/hall.gd")
const Match = preload("res://game/match.gd")
const U = preload("res://career/universe.gd")

func _initialize():
	call_deferred("run")

func begin(stage := 2, league := "en.1", team := 6, age := 22, rating := 84, position := "ST"):
	var c = Career.new()
	c.use_new_slot("player")
	c.begin("player",U.ids.find(league),team,false)
	c.set_origin(stage,"Right","England",position,age,rating)
	c.squad()[9].name = "Marlon Reed"
	return c

func run():
	await _pages()	# also sets up the keys
	_abilities()
	_pitch()
	_people()
	_moments()
	_ambitions()
	_worth()
	_hall()
	_farewell()
	_routine()
	print("Story: abilities, their effect on the pitch, people, 66 moments, ambitions, dream club, worth, hall of fame, farewell, routine and all pages passed")
	quit()

func _abilities():
	var c = begin()
	assert(Skills.points(c)==7 and Skills.total(c)==0 and Skills.suited(c.squad()[9])[0]=="finisher")
	assert(Skills.buy(c,"finisher") and Skills.points(c)==6 and Skills.buy(c,"finisher") and Skills.points(c)==4)
	assert(Skills.buy(c,"finisher") and Skills.level(c,"finisher")==3 and Skills.points(c)==1 and not Skills.buy(c,"finisher") and Skills.why(c,"finisher")=="Complete")
	assert(Skills.buy(c,"rocket") and not Skills.buy(c,"glue"),"No points left")
	# Gold waits for ability.
	var d = begin(1,"en.1",6,18,66)
	d.squad()[9].xp = {"have":0.0,"earned":0,"free":20} if d.squad()[9].has("xp") else {}
	Skills.of(d)
	d.squad()[9].xp.free = 20
	assert(Skills.buy(d,"vision") and not Skills.buy(d,"vision") and "overall" in Skills.why(d,"vision"))
	# Matches bring points, good ones more, and none come from the bench.
	Skills.learn(c,{"minutes":0,"goals":2,"assists":0,"rating":8.0})
	assert(c.squad()[9].xp.have==0.0)
	Skills.learn(c,{"minutes":90,"goals":0,"assists":0,"rating":6.5})
	var plain = c.squad()[9].xp.have
	Skills.learn(c,{"minutes":90,"goals":2,"assists":1,"rating":8.5})
	assert(c.squad()[9].xp.have+c.squad()[9].xp.earned*Skills.need(0)>plain*6)
	for i in 6: Skills.learn(c,{"minutes":90,"goals":2,"assists":1,"rating":8.5})
	assert(c.squad()[9].xp.earned>=2 and c.Inbox.rows(c).any(func(m): return m.link=="Story"))
	var kept = c.squad()[9].skills.duplicate()
	c._save()
	assert(c.resume("player") and c.squad()[9].skills==kept)
	# Real players know something already.
	var real = Career.new()
	real.begin("player",U.ids.find("en.1"),0,false)
	real.squad()[9].uid = "tm-1"
	real.skill = 88.0
	assert(Skills.total(real)>=5 and Skills.points(real)==0)
	var boss = Career.new()
	boss.begin("manager",3,1,false)
	assert(Skills.perks(boss).is_empty() and Skills.total(boss)==0)

func _pitch():
	var g = Match.new()
	g.duration_seconds = 99999.0
	g.configure("player",80,0)
	root.add_child(g)
	g.set_physics_process(false)
	var star = 9
	g.players[star].position = Vector3(30,0,0)
	g.give(star,Vector3(30,0,0))
	g.facing[star] = Vector3.RIGHT
	var way = Vector3.RIGHT
	var pass_ = g.dispersion(star,way,"passing")
	var shot = g.dispersion(star,way,"finishing")
	var run = g.running_speed(star,true,false)
	var walk = g.running_speed(star,false,false)
	var other = g.dispersion(5,way,"passing")
	g.perks = {"vision":1.0,"rocket":1.0,"clutch":1.0,"glue":1.0}
	assert(is_equal_approx(g.dispersion(star,way,"passing"),pass_*.75) and is_equal_approx(g.dispersion(star,way,"finishing"),shot))
	assert(g.running_speed(star,true,false)>run+.4 and g.running_speed(star,false,false)>walk and g.running_speed(star,true,false)<run*1.12)
	assert(is_equal_approx(g.dispersion(5,way,"passing"),other) and g.perk(5,"vision")==0.0)
	# The late hero only when it is late and the team is not ahead.
	g.minute = 80
	assert(is_equal_approx(g.dispersion(star,way,"finishing"),shot*.8))
	g.home = 1
	assert(is_equal_approx(g.dispersion(star,way,"finishing"),shot))
	g.home = 0
	g.minute = 10
	# The ball is harder to win.
	var lost = [0,0]
	for k in 2:
		g.perks = {} if k==0 else {"glue":1.0}
		seed(5)
		for i in 3000: lost[k] += int(g.wins_ball(14,false,false,false))
	assert(lost[1]<lost[0]*.9 and lost[1]>lost[0]*.4)
	# Shots from the box: closer to where they are aimed.
	var wide = [0.0,0.0]
	for k in 2:
		g.perks = {} if k==0 else {"finisher":1.0}
		seed(9)
		for i in 400:
			g.players[star].position = Vector3(40,0,2)
			g.give(star,Vector3(40,0,2))
			g.controlled = star
			g.aim = Vector3.ZERO
			g.shoot(star)
			var z = g.ground().z+g.flight.z*(52.5-g.ground().x)/maxf(1,g.flight.x)
			wide[k] += absf(absf(z)-2.1)
	assert(wide[1]<wide[0]*.9)
	g.friend = 7
	g.free()

func _people():
	var c = begin()
	for i in 3: c.simulate()
	var s = Story.of(c)
	assert(s.has("friend") and s.has("mentor") and not s.has("kid") and s.has("rival") and s.friend!=s.mentor)
	assert(Story.name_of(c,"family").ends_with(" Reed"),"Family shares the name")
	assert(Story.name_of(c,"friend")!="" and s.family!="" and s.agent!="")
	assert(Story._by_id(c,s.mentor).age>=28 and not c.squad().any(func(p): return p.id==s.rival.id))
	# A friend who leaves is missed, and somebody else sits down.
	var slot = c.squad().find_custom(func(p): return p.id==s.friend)
	var old = s.friend
	var there = c.rosters[(c.club_id+1)%20]
	var gone = c.squad()[slot]
	c.squad()[slot] = there[slot]
	there[slot] = gone
	s.bonds.friend = 80.0
	Story.gather(c)
	assert(s.friend!=old and s.bonds.friend==40.0)
	s.bonds.mentor = 75.0
	assert(Story.close(c,"mentor") and not Story.close(c,"friend"))
	# Older players look after somebody.
	var o = begin(2,"en.1",3,31,84)
	o.squad()[13].age = 19
	o.simulate()
	assert(Story.of(o).has("kid") and not Story.of(o).has("mentor") and Story._by_id(o,Story.of(o).kid).age<=26)
	# The duel is counted at the end of the season.
	c = begin(2,U.ids[0],3,22,76)
	while c.season==1: c.simulate()
	assert(Story.of(c).duels.size()==1 and Story.of(c).duels[0].own>0 and c.Inbox.rows(c).any(func(m): return " against "+Story.of(c).duels[0].name in m.title))

func _moments():
	Story._load()
	assert(Story.book.size()>=60)
	var words = Story.signs(begin()).keys()
	var c = begin()
	for i in 3: c.simulate()
	c.squad()[9].potential = 90
	var known = Story.signs(c)
	var ids = {}
	Story.of(c).kid = c.squad()[14].id
	Story.of(c).bonds.kid = 50.0
	for m in Story.book:
		assert(not ids.has(m.id),m.id)
		ids[m.id] = true
		for word in m["when"].split(" ",false): assert(known.has(word.trim_prefix("!")) or word.begins_with("close_"),"%s: %s"%[m.id,word])
		assert(m.options.size() in [2,3] and m.title.length()<34,m.id)
		for i in m.options.size():
			Story.of(c).moment = {"id":m.id,"left":3}
			var w = Story.waiting(c)
			assert(not (w.title+w.text+str(w.options)).contains("{"),m.id)
			c.earnings = 900000
			var r = Story.decide(c,i)
			assert(r.words!="" and not r.words.contains("{") and Story.waiting(c).is_empty() and c.earnings>=0 and c.fitness in range(45,101) and c.form<=10.0,m.id)
			for v in Story.of(c).bonds.values(): assert(v>=0 and v<=100)
		# Real people do not speak in quotation marks.
		for line in [m.text]+m.options.map(func(o): return o.out): if "“" in line: assert(not ["{friend}","{mentor}","{kid}","{rival}","{reserve}"].any(func(n): return n in line),m.id)
	# Scenes do not come back quickly, and one that nobody answers goes away.
	var d = begin(2,U.ids[0],3,22,76)
	var seen = []
	for i in 34:
		d.simulate()
		var s = Story.of(d)
		if s.has("moment") and s.moment.left==3: seen.append(s.moment.id)
	assert(seen.size()>=5 and seen.size()<=16)
	for id in seen: assert(seen.count(id)==1)
	# The academy has scenes of its own.
	var a = begin(0,"en.1",6,16,60)
	assert(Story.signs(a).academy and not Story.signs(a).senior)
	for i in 12: a.simulate()
	assert(not Story.of(a).has("friend") and not Story.of(a).has("mentor") and not Story.of(a).has("rival"),"Nobody from the first team")
	assert(Story.of(a).used.size()>=1 and Story.of(a).used.all(func(id): return "senior" not in Story.scene(id)["when"]))

func _ambitions():
	var c = begin()
	c.simulate()
	for id in Story.AMBITIONS: assert(Story.progress(c,id).size()==2 and Story.progress(c,id)[1]>=1,id)
	assert(Story.aim(c,"goals50") and Story.aim(c,"cap") and Story.aim(c,"title") and not Story.aim(c,"caps50"))
	assert(Story.aim(c,"title") and Story.of(c).goals.size()==2)
	var points = Skills.points(c)
	c.legacy.lifetime[10].goals = 60
	Story._reached(c,Story.of(c))
	assert("goals50" in Story.of(c).done and Skills.points(c)==points+2 and not Story.aim(c,"goals50"))
	# A dream club listens more easily.
	c.week = 12
	c.skill = 70.0
	c.squad()[9].rating = 70
	c.squad()[9].potential = 71
	var at = (c.club_id+4)%20
	c.rosters[at][9].rating = 80
	c.rosters[at][9].age = 22
	for n in 20: if n!=at: c.rosters[n][9].rating = 95
	c.budgets[at] = 30000000
	c.Market.recruit(c)
	assert(c.offers.is_empty())
	Story.set_dream(c,c.registrations[at])
	c.Market.recruit(c)
	assert(c.offers.size()==1 and c.offers[0].club==at)

func _worth():
	var c = begin()
	c.simulate()
	var base = Story.value(c)
	assert(base>4000000 and base<30000000)
	c.years = 1
	assert(Story.value(c)<base)
	c.years = 2
	c.squad()[9].age = 33
	assert(Story.value(c)<base*.7)
	c.squad()[9].age = 22
	c.form = 9.0
	assert(Story.value(c)>base)
	for i in 12: c.simulate()
	assert(Story.of(c).worth.size()>=3 and Story.of(c).peak>=Story.of(c).worth[0][2])
	assert(Story.title(c) in Story.FAME)

func _hall():
	var c = begin()
	c.simulate()
	var rows = Hall.ranking(c)
	assert(rows.size()>500 and rows[0].name=="Lionel Messi" and rows[1].name=="Cristiano Ronaldo" and Hall.place(c)==0)
	assert("Ballon d'Or" in Hall.words(rows[0]))
	c.legacy.won = [{"id":"ballon","season":1,"club":c.club,"note":""},{"id":"en_boot","season":1,"club":c.club,"note":""}]
	var at = Hall.place(c)
	assert(at>0 and at<80 and Hall.ranking(c)[at-1].name=="Marlon Reed" and Hall.ranking(c)[at-1].points==111.0)
	# The real list is never changed by a career.
	assert(not Hall.history().has("you"))

func _farewell():
	var young = begin()
	young.simulate()
	assert(not Story.announce(young))
	var c = begin(2,U.ids[0],3,33,76)
	c.years = 3
	c.simulate()
	assert(Story.announce(c) and Story.leaving(c) and not Story.announce(c) and c.legacy.news.any(func(n): return n.get("kind","")=="farewell"))
	assert(Story.signs(c).goodbye)
	while c.season==1: c.simulate()
	assert(Story.of(c).has("goodbye"))
	var sum = Story.summary(c)
	assert(sum.clubs.size()==1 and sum.apps>10 and sum.goals==c.goals and sum.worth>0)
	c._save()
	assert(c.resume("player") and Story.of(c).has("goodbye"))
	Story.play_on(c)
	assert(not Story.of(c).has("goodbye") and not Story.leaving(c))

func _routine():
	var c = begin()
	c.squad()[9].routine = 1
	var before = c.squad()[9].finishing
	c.simulate()
	assert(c.trained and c.squad()[9].finishing>=before)
	c.fitness = 50
	c.simulate()
	assert(c.trained and c.fitness>=75,"Tired players rest")
	c.squad()[9].routine = -1
	c.simulate()
	assert(not c.trained)

func _buttons(a) -> Array:
	return a.canvas.find_children("*","BaseButton",true,false).filter(func(b): return not b.is_queued_for_deletion() and b.is_visible_in_tree() and not b.disabled)

func _pages():
	var a = load("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	var c = begin(2,"en.1",6,29,84)
	a.career = c
	for i in 8: c.simulate()
	for tab in a.story_ui.TABS:
		a.story_ui.open(a,tab)
		assert(a.page=="story" and a.first.has_focus())
		await process_frame
		for i in _buttons(a).size():
			var list = _buttons(a)
			if i>=list.size() or list[i].text=="Career hub": continue
			if list[i].get("nudge") is Callable and list[i].nudge.is_valid(): list[i].nudge.call(-1)
			list = _buttons(a)
			if i<list.size(): list[i].pressed.emit()
			if a.page!="story": a.story_ui.open(a,tab)
		await process_frame
	Story.play_on(c)
	# A moment opens by itself once, can wait, and is decided.
	OS.set_environment("FE_MOMENTS","1")
	Story.of(c).moment = {"id":"cards","left":3}
	a.hub()
	assert(a.page=="moment")
	a.story_ui.later(a)
	assert(a.page=="hub" and _buttons(a).any(func(b): return b.accessibility_name=="Your story"))
	_buttons(a).filter(func(b): return b.accessibility_name=="Your story")[0].pressed.emit()
	assert(a.page=="moment" and _buttons(a).size()==3)
	_buttons(a)[0].pressed.emit()
	assert(a.page=="moment" and Story.waiting(c).is_empty())
	_buttons(a)[0].pressed.emit()
	assert(a.page=="hub")
	# A match knows the abilities and the banner of the last season.
	Skills.of(c).finisher = 3
	Story.of(c).last = c.season
	a.start_game("player",true)
	assert(is_equal_approx(a.game.perks.finisher,1.0))
	a.game.queue_free()
	a.game = null
	Story.of(c).goodbye = c.season
	a.hub()
	assert(a.page=="testimonial")
	_buttons(a).filter(func(b): return b.text.begins_with("No match"))[0].pressed.emit()
	assert(a.page=="farewell")
	_buttons(a).filter(func(b): return b.text=="One more year")[0].pressed.emit()
	assert(a.page=="hub")
	Story.of(c).goodbye = c.season
	c.Farewell.quiet(c)
	a.hub()
	_buttons(a).filter(func(b): return b.text=="Become a manager")[0].pressed.emit()
	assert(a.career.mode=="manager" and a.career.Office.of(a.career).rep>20)
	for m in c.Inbox.rows(c).slice(0,4): pass
