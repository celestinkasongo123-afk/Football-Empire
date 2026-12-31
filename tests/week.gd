extends SceneTree
# The week between matches: calendar, plan, every activity, fitness, lessons, academy, injuries, automation and the page.
const Career = preload("res://career/career.gd")
const Week = preload("res://career/week.gd")
const Story = preload("res://career/story.gd")
const U = preload("res://career/universe.gd")

func _initialize():
	call_deferred("run")

func begin(league := "es.1", age := 22, rating := 80, stage := 2, position := "ST", nation := "England"):
	var c = Career.new()
	c.use_new_slot("player")
	c.begin("player",U.ids.find(league) if league!="" else 0,6,false)
	c.set_origin(stage,"Right",nation,position,age,rating)
	Story.of(c)
	return c

func run():
	_calendar()
	_quiet()
	_plan()
	_acts()
	_lessons()
	_others()
	await _page()
	print("Week: calendar with cup nights, no change without a plan, presets, 24 activities, fatigue, language and licence, academy, injuries, free agents and the page passed")
	quit()

func _calendar():
	var c = begin()
	assert(Week.length(c)==7 and Week.club(c,0)[0]=="match" and Week.club(c,1)[0]=="final" and Week.slots(c).size()>=5)
	var nights = 0
	for i in 34:
		var n = Week.length(c)
		assert(n>=3 and n<=7 and Week.ahead(c).size()==n-1)
		for b in n:
			assert(Week.club(c,b).size()==2 and Week.weekday(c,b)!="" and Week.label(c,b)!="")
			if b>0: assert(Week.date(c,b)!=Week.date(c,b-1))
		if c.week>1: assert(Week.club(c,n-1)[0] in ["recovery","cup","rehab","nation","camp"])
		if not Week.cup_night(c).is_empty():
			nights += 1
			assert(Week.cup_night(c).before not in Week.slots(c) and Week.club(c,Week.cup_night(c).before)[0] in Week.GAMES)
		c.simulate()
	assert(nights>=3)

func _quiet():
	# Whoever never plans has the career of before.
	var a = begin()
	var b = begin()
	b.squad()[9].plan = null
	for i in 6:
		a.simulate()
		b.simulate()
	assert(a.fitness==100 and a.trust==b.trust and a.goals==b.goals and is_equal_approx(a.skill,b.skill) and not a.squad()[9].has("week"))

func _plan():
	var c = begin()
	for k in Week.PRESETS.size():
		Week.preset(c,k)
		assert(Week.which(c)==k and Week.planned(c),Week.PRESETS[k][0])
		for b in Week.slots(c): assert(Week.why(c,b,Week.act(c,b)) in ["","full"])
	assert(Week.act(c,6)=="rest" or Week.ACTS.has(Week.act(c,6)))
	Week.preset(c,2)
	c.fitness = 90
	var then = Week.forecast(c)
	var trust = c.trust
	Week.finish(c)
	assert(absi(c.fitness-then)<=2 and Week.ahead(c).is_empty() and absi(c.trust-trust)<=4)
	# Living a day twice changes nothing.
	var f = c.fitness
	Week.live(c,3)
	assert(c.fitness==f)
	# The plan stays for the next week, and matches cost strength.
	c.simulate()
	assert(c.fitness<f and Week.planned(c) and Week.ahead(c).size()==Week.length(c)-1)
	for i in 5: c.simulate()
	assert(c.fitness<85,"Hard work every week is too much")
	Week.preset(c,0)
	for i in 5: c.simulate()
	assert(c.fitness>=84,"Rest brings it back")
	c._save()
	assert(c.resume("player") and Week.which(c)==0)
	Week.forget(c)
	assert(not Week.planned(c) and Week.which(c)==Week.PRESETS.size())

func _one(c, id: String) -> Dictionary:
	c.squad()[9].erase("week")
	c.squad()[9].plan = range(7).map(func(_i): return "free")
	c.squad()[9].plan[4] = id
	return Week.live(c,4)

func _acts():
	var c = begin()
	for i in 3: c.simulate()
	Story.of(c).kid = c.squad()[14].id
	Story.of(c).bonds.kid = 40.0
	c.Life.of(c).deals = [{"kind":"Boots"}]
	c.squad()[9].potential = 95
	c.Roles.learn(c,"LW")
	for id in Week.ACTS:
		if id=="course" or id=="language" and not Week.foreign(c): continue
		assert(Week.why(c,4,id)=="",id)
		c.fitness = 80
		var before = {"earnings":c.earnings,"trust":c.trust,"form":c.form}
		var day = _one(c,id)
		assert(day.act==id and (day.own!="" or id=="free") and not day.own.contains("{") and day.club!="",id)
		assert(c.fitness==clampi(80+Week.CLUB[day.kind]+Week.OWN.get(id,0)+(-1 if day.get("mark","")=="bad" else 0),45,100),id)
		if id=="sponsor": assert(c.earnings>before.earnings)
		if id=="coach": assert(day.by.trust>=1)
	c.Life.of(c).deals = []
	assert(Week.why(c,4,"sponsor")=="No sponsor")
	# Four sessions are one point.
	var now = c.squad()[9].defending
	c.squad()[9].drill = {}
	for i in 4:
		c.fitness = 90
		_one(c,"defending")
	assert(c.squad()[9].defending==now+1)
	# What is prepared helps in the next match only.
	_one(c,"video")
	assert(c.Skills.perks(c).reader>.25 and c.Skills.perks(c).vision>.15)
	c.simulate()
	assert(c.Skills.perks(c).get("reader",0.0)==0.0)
	# Limits of a week and of the last day.
	Week.set_act(c,5,"physio")
	assert(Week.why(c,3,"physio")=="full" and Week.why(c,1,"pace")=="Day before" and Week.why(c,1,"night")=="Day before")
	# Tired legs break sometimes, fresh ones do not.
	var broken = [0,0]
	for k in 2:
		for i in 60:
			c.legacy.salt = i
			c.squad()[9].erase("hurt")
			c.fitness = 50 if k==0 else 95
			_one(c,"pace")
			broken[k] += int(c.squad()[9].has("hurt"))
	assert(broken[0]>0 and broken[0]<14 and broken[1]==0)
	assert(Week.why(c,4,"rest")=="")

func _lessons():
	var c = begin()
	assert(Week.tongue(c)=="Spanish" and Week.foreign(c))
	for i in Week.LESSONS:
		assert(Week.why(c,4,"language")=="")
		_one(c,"language")
	assert(not Week.foreign(c) and "Spanish" in Story.of(c).fluent and Week.why(c,4,"language")=="Not needed" and c.Inbox.rows(c).any(func(m): return "speak Spanish" in m.title))
	assert(not Week.foreign(begin("es.1",22,80,2,"ST","Argentina")) and not Week.foreign(begin("en.1",22,80,2,"ST","Nigeria")))
	assert(Week.why(c,4,"course")=="From 27")
	var o = begin("es.1",30,80)
	for i in Week.EVENINGS: _one(o,"course")
	assert(Week.why(o,4,"course")=="Done")
	o._save()
	var boss = o.retire_to_management()
	assert(boss!=null and boss.Office.of(boss).licence)

func _others():
	var a = begin("en.1",16,60,0)
	for i in 3: a.simulate()
	assert(range(1,7).any(func(b): return Week.club(a,b)[0]=="school") and Week.why(a,4,"night")=="Later" and Week.why(a,4,"friend")=="Nobody there")
	Week.preset(a,2)
	Week.finish(a)
	a.simulate()
	assert(Week.planned(a))
	var h = begin()
	h.simulate()
	h.Medical._hurt(h,h.squad()[9],RandomNumberGenerator.new(),h.club_id)
	assert(Week.club(h,3)[0]=="rehab" and Week.why(h,4,"pace")=="Injured" and Week.why(h,4,"physio")=="")
	var f = begin("",24,74)
	f.squad()[9].unsigned = {"season":1,"week":1,"seen":true}
	assert(Week.club(f,3)[0]=="alone" and Week.why(f,4,"coach")=="No coach" and Week.why(f,4,"pace")=="")
	Week.preset(f,1)
	Week.finish(f)
	var boss = Career.new()
	boss.begin("manager",3,1,false)
	Week.finish(boss)
	assert(not boss.squad()[9].has("week"))

func _buttons(a) -> Array:
	return a.canvas.find_children("*","BaseButton",true,false).filter(func(b): return not b.is_queued_for_deletion() and b.is_visible_in_tree() and not b.disabled)

func _press(a, words: String) -> void:
	_buttons(a).filter(func(b): return b.text.begins_with(words))[0].pressed.emit()

func _page():
	var a = load("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	var c = begin()
	a.career = c
	for i in 4: c.simulate()
	c.Legacy.ready(c).launch = 99
	a.hub()
	assert(_buttons(a).any(func(b): return b.accessibility_name.begins_with("THIS WEEK") or b.get("title")=="THIS WEEK"))
	a.week_ui.open(a)
	assert(a.page=="week" and a.first.has_focus())
	await process_frame
	assert(not Week.planned(c),"Looking changes nothing")
	# Choose something for the first afternoon, the cursor goes on to the next.
	var day = a.week_ui.day
	_buttons(a).filter(func(b): return b.has_meta("act") and b.get_meta("act")=="hobby")[0].pressed.emit()
	assert(Week.act(c,day)=="hobby" and a.week_ui.day<day)
	# Every button.
	for i in _buttons(a).size():
		var list = _buttons(a)
		if i>=list.size() or list[i].text in ["Career hub","Agenda"] or list[i].has_meta("match") or list[i].text.begins_with("Play ") or list[i].text.begins_with("On to") or list[i].text.begins_with("Live"): continue
		if list[i].get("nudge") is Callable and list[i].nudge.is_valid(): list[i].nudge.call(-1)
		list = _buttons(a)
		if i<list.size(): list[i].pressed.emit()
		if a.page!="week": a.week_ui.open(a)
	Week.preset(c,1)
	a.week_ui.open(a)
	var left = Week.ahead(c).size()
	_press(a,"Live ")
	assert(Week.ahead(c).size()==left-1 and a.week_ui.told>=0)
	await process_frame
	_press(a,"On to match day")
	assert(Week.ahead(c).is_empty() and a.page=="week")
	await process_frame
	_press(a,"Match day")
	assert(a.page=="hub")
	# A match begins when the week is over.
	c.simulate()
	assert(not Week.ahead(c).is_empty())
	c.fitness = 60
	Week.preset(c,2)
	while not c.Prizes.Tour.due(c).is_empty(): c.simulate()
	a.start_game("player",true)
	assert(Week.ahead(c).is_empty() and a.game!=null and a.game.fresh<1.0 and is_equal_approx(a.game.energy[9],a.game.fresh))
