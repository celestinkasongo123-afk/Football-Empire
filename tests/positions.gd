extends SceneTree
# More than one position: what everybody knows, learning, the coach, the own wish, offers, the country, the academy, a new main position, saves, the page, a match with a change of places and shadow play.
const Career = preload("res://career/career.gd")
const Roles = preload("res://career/roles.gd")
const Week = preload("res://career/week.gd")
const U = preload("res://career/universe.gd")
const DT = 1/60.0

func _initialize(): call_deferred("run")

func begin(position := "AM", age := 24, rating := 79, stage := 2, foot := "Right"):
	var c = Career.new()
	c.use_new_slot("player")
	c.begin("player",U.ids.find("en.1"),9,false)
	c.set_origin(stage,foot,"England",position,age,rating)
	c.trust = 60
	return c

func run():
	_knowing()
	_learning()
	_coach()
	_season()
	_change()
	_outside()
	await _page()
	await _match()
	print("Positions: ratings in every position, neighbours, real second positions, learning by training, sessions, drills and matches, the coach, wishes, cover for a missing man, offers, national team, academy, change of the main position, saves, page, change of places in a match, map and shadow play passed")
	quit()

func _knowing():
	for role in Roles.LIST:
		var c = begin(role)
		var p = c.squad()[9]
		assert(Roles.know(p,role) == 100 and Roles.rating(p,role) == p.rating and Roles.list(p) == [role])
		assert(absf(Roles.WEIGHTS[role].reduce(func(a,b): return a+b,0.0)-1.0) < .001,role)
		for other in Roles.LIST:
			if other == role: continue
			var much = Roles.know(p,other)
			assert(much >= Roles.STRANGE and much < Roles.USEFUL,"Nobody can do two jobs without learning")
			assert(Roles.rating(p,other) < p.rating and Roles.rating(p,other) >= p.rating-45,"%s as %s: %d"%[role,other,Roles.rating(p,other)])
		assert(Roles.learning(c) == "" and Roles.today(c) == role)
	var striker = begin("ST").squad()[9]
	var back = begin("CB").squad()[9]
	assert(Roles.rating(striker,"LW") > Roles.rating(striker,"CB")+8 and Roles.rating(back,"DM") > Roles.rating(back,"ST")+8)
	# The outside foot.
	assert(Roles.know(begin("RW",24,79,2,"Left").squad()[9],"LW") > Roles.know(begin("RW").squad()[9],"LW"))
	# Real players bring what they are known for, everybody else nothing.
	var c = begin()
	var real = 0
	for team in c.rosters:
		for p in team:
			for role in Roles.others(p):
				real += 1
				assert(role in Roles.LIST and role != p.position and p.has("uid"))
			if Roles.others(p).size(): assert(Roles.know(p,Roles.others(p)[0]) >= Roles.HOME)
	assert(real > 100,str(real))
	assert(Roles.others(c.squad()[9]).is_empty())
	# A goalkeeper has nothing to do with it.
	var g = begin("GK")
	assert(not Roles.active(g) and Roles.today(g) == "GK" and Roles.know(g.squad()[9],"ST") == 0)
	Roles.learn(g,"ST")
	assert(not g.squad()[9].has("learning") and Week.why(g,3,"role") != "")

func _learning():
	var c = begin()
	var p = c.squad()[9]
	assert(Week.why(c,3,"role") != "" and Week.title(c,"role") == "New position")
	Roles.learn(c,"AM")
	assert(Roles.learning(c) == "","The own position needs no learning")
	Roles.learn(c,"RW")
	assert(Roles.learning(c) == "RW" and Week.why(c,3,"role") == "" and Week.title(c,"role") == "New position: RW")
	var start = Roles.know(p,"RW")
	Roles.round_over(c)
	assert(Roles.know(p,"RW") > start and Roles.know(p,"RW") < start+1)
	# A planned afternoon, played or not.
	Week.set_act(c,3,"role",false)
	Week.set_act(c,1,"rest",false)
	for b in Week.ahead(c):
		if b == 3: break
		Week.live(c,b)
	var plan = Week.sessions(c).filter(func(s): return s.act == "role")
	assert(plan.size() == 1 and plan[0].kind in c.Week._drills().LIST,str(plan))
	var before = Roles.know(p,"RW")
	assert(Week.note(c,3,"afternoon",plan[0].kind,999.0).medal == 3)
	var day = Week.live(c,3)
	assert(day.act == "role" and day.up.begins_with("RW") and Roles.know(p,"RW") > before+Roles.QUIET and day.by.fitness < 0)
	# Better medals bring more.
	var last = 0.0
	for medal in 4:
		var d = begin()
		Roles.learn(d,"RW")
		var more = Roles.session(d,medal)
		assert(more > last)
		last = more
	# Training alone stops at some point, matches do not.
	for i in 200: Roles.session(c,3)
	assert(is_equal_approx(Roles.know(p,"RW"),Roles.TOP) and Week.why(c,3,"role") == "Only matches help now")
	for i in 40: Roles.played(c,{"minutes":90,"places":{"RW":90.0},"rating":7.4,"goals":1,"assists":0})
	assert(Roles.know(p,"RW") == 100 and Roles.learning(c) == "","Nothing is left to learn")
	var row = Roles.places(p,"RW")
	assert(row.apps == 40 and row.goals == 40 and absf(row.sum/row.apps-7.4) < .01)
	assert(c.Inbox.rows(c).filter(func(m): return m.link == "Position").size() == 3 and p.journal.any(func(j): return "First match as a right winger" in j))
	assert(c.legacy.news.any(func(n): return n.get("kind","") == "new_position"))
	for item in c.legacy.news: if item.get("kind","") == "new_position": assert(not preload("res://career/newsroom.gd").article(c,item).values().any(func(v): return v is String and "{" in v or v is Array and v.any(func(w): return w is String and "{" in w)))
	# Half a match in each place teaches half of it.
	var a = begin()
	var b = begin()
	Roles.played(a,{"minutes":90,"places":{"RW":90.0},"rating":7.0})
	Roles.played(b,{"minutes":90,"places":{"RW":45.0,"AM":45.0},"rating":7.0})
	assert(is_equal_approx(snappedf(Roles.know(a.squad()[9],"RW")-Roles.base(a.squad()[9],"RW"),.1),snappedf((Roles.know(b.squad()[9],"RW")-Roles.base(b.squad()[9],"RW"))*2,.1)))
	# Hurt or without a club nobody trains with the team.
	a.squad()[9].learning = "RW"
	a.squad()[9].hurt = {"name":"Knee knock","left":2,"total":2}
	before = Roles.know(a.squad()[9],"RW")
	Roles.round_over(a)
	assert(Roles.know(a.squad()[9],"RW") == before)

func _coach():
	var c = begin("AM",24,79)
	var p = c.squad()[9]
	assert(c.match_plan().position == "AM" and c.match_plan().role == "Starter")
	assert(Roles.refusal(c,"CB") != "" and Roles.ask(c,"CB") != "" and Roles.wish(c) == "")
	# Asking for another place.
	p.roles = {"RW":80.0}
	for i in [6]: c.squad()[i].rating = 70
	assert(Roles.ask(c,"RW") == "" and c.match_plan().position == "RW" and c.match_plan().role == "Starter",str(c.match_plan()))
	var eleven = Roles.eleven(c)
	assert(eleven[9].id == 10 and eleven[9].position == "RW" and p.position == "AM","The squad keeps the main position")
	assert(eleven.map(func(q): return q.id).size() == 11)
	var ids = {}
	for q in eleven: ids[q.id] = true
	assert(ids.size() == 11)
	# Somebody much better there: the coach needs the player elsewhere.
	c.squad()[6].rating = 94
	assert(c.match_plan().position == "AM" and "RW" in c.match_plan().reason,str(c.match_plan()))
	Roles.ask(c,"")
	assert(c.match_plan().position == "AM" and not p.has("wish"))
	# A starter is missing: whoever knows the job helps out, unless he or she wants to stay.
	c.squad()[6].rating = 78
	for i in range(11,18): if c.squad()[i].position != "GK": c.squad()[i].rating = 60
	assert(c.match_plan().position == "AM")
	c.squad()[6].hurt = {"name":"Hamstring tear","left":4,"total":4}
	assert(c.match_plan().position == "RW" and "missing" in c.match_plan().reason,str(c.match_plan()))
	eleven = Roles.eleven(c)
	assert(eleven[9].position == "RW" and not eleven.any(func(q): return c.Medical.out(q)) and eleven[6].id != c.squad()[6].id)
	Roles.ask(c,"AM")
	assert(c.match_plan().position == "AM")
	Roles.ask(c,"")
	c.squad()[6].erase("hurt")
	# Both centre-backs: the fit one stays, whoever is out makes room.
	p.roles = {"CB":95.0}
	p.defending = 88
	c.squad()[3].hurt = {"name":"Knee knock","left":2,"total":2}
	assert(Roles.home(c,"CB") == 3)
	Roles.ask(c,"CB")
	assert(c.match_plan().position == "CB",str(c.match_plan()))
	eleven = Roles.eleven(c)
	assert(eleven[3].id == c.squad()[4].id and not c.Medical.out(eleven[4]))
	c.squad()[3].erase("hurt")
	Roles.ask(c,"")
	# No way into the eleven in one place, but in the other.
	p.roles = {"RW":100.0}
	p.pace = 95
	for i in range(11,18): if c.squad()[i].position in ["AM","CM"]: c.squad()[i].rating = 92
	c.squad()[6].rating = 62
	assert(c.match_plan().position == "RW" and c.match_plan().role == "Starter",str(c.match_plan()))
	# Omitted stays omitted.
	c.trust = 20
	assert(c.match_plan().role == "Omitted" and c.match_plan().position == "AM")
	# Managers have none of this.
	var m = Career.new()
	m.begin("manager",U.ids.find("en.1"),9,false)
	assert(m.match_plan().role == "Starter" and not Roles.active(m) and m.match_squads().size() == 22)

func _season():
	var c = begin("AM",20,76)
	Roles.learn(c,"ST")
	var p = c.squad()[9]
	p.roles.ST = 55.0
	p.finishing = 86
	assert(Roles.ask(c,"ST") == "")
	c.squad()[8].rating = 60
	var t = Time.get_ticks_msec()
	while c.season == 1: c.simulate()
	print("  a season with a second position in %d ms: %d %%, %s"%[Time.get_ticks_msec()-t,Roles.know(p,"ST"),p.places])
	assert(Roles.know(p,"ST") > 75 and Roles.places(p,"ST").get("apps",0) >= 10)
	c._save()
	assert(c.resume("player") and not is_same(c.squad()[9],p) and Roles.know(c.squad()[9],"ST") == Roles.know(p,"ST") and c.squad()[9].places == p.places and Roles.wish(c) == "ST")
	# Nobody who does not care about it is moved, and nothing is written.
	var e = begin("ST",24,78)
	for i in 12: e.simulate()
	assert(not e.squad()[9].has("roles") and not e.squad()[9].has("wish") and e.squad()[9].places.keys() == ["ST"])
	assert(e.Inbox.rows(e).filter(func(m): return "role idea" in m.id).size() == 1)

func _change():
	var c = begin("AM",24,79)
	var p = c.squad()[9]
	var goal = c.objective()
	assert(not Roles.adopt(c,"ST") and Roles.why_not(c,"ST") != "")
	p.roles = {"CB":96.0}
	var after = Roles.after_change(p,"CB")
	var hope = p.potential
	print("  ",p.rating," to ",after," potential ",hope)
	assert(Roles.adopt(c,"CB") and p.position == "CB" and p.rating == after and roundi(c.skill) == after and Roles.know(p,"AM") == 100 and Roles.know(p,"CB") == 100)
	assert(p.potential >= p.rating and p.potential <= maxi(hope,p.rating) and Roles.list(p) == ["CB","AM"])
	assert(c.objective() == goal,"The target of a season stays")
	assert(not Roles.adopt(c,"AM") and Roles.why_not(c,"AM") == "Once a season")
	assert(c.match_plan().role in ["Starter","Substitute"] and c.legacy.news.any(func(n): return n.get("kind","") == "position_change"))
	# And back a year later without a gift.
	p.moved_role = 0
	assert(Roles.adopt(c,"AM") and absi(p.rating-79) <= 1)
	for i in 3: c.simulate()

func _outside():
	# A club that looks for the other job.
	var c = begin("AM",24,79)
	var p = c.squad()[9]
	p.roles = {"RB":95.0}
	p.defending = 88
	p.pace = 90
	for team in c.rosters.size():
		if team == c.club_id: continue
		c.rosters[team][9].rating = 90
		c.rosters[team][1].rating = 60
	c.week = 12
	c.signed = false
	c.Market.recruit(c)
	assert(c.offers.size() and c.offers.all(func(o): return o.get("role","") == "RB"),str(c.offers))
	assert(c.accept_offer(0) and Roles.wish(c) == "RB" and c.match_plan().position == "RB" and p.position == "AM")
	# The country can use both.
	var n = begin("AM",25,84)
	var q = n.squad()[9]
	assert(n.Nations.standing(n).position == "AM" if "Nations" in n else true)
	var Nations = preload("res://career/nations.gd")
	q.roles = {"RB":100.0}
	q.defending = 99
	q.pace = 99
	var at = Nations.standing(n)
	assert(at.position in ["AM","RB"] and at.rank <= Nations._place(n,"AM").rank)
	# In the academy the coaches listen earlier.
	var y = begin("CM",16,60,0)
	assert(preload("res://career/academy.gd").active(y))
	assert(Roles.refusal(y,"AM") == "" and Roles.refusal(y,"LB") != "" and Roles.ask(y,"AM") == "" and Roles.today(y) == "AM")
	var side = preload("res://career/academy.gd").side(y,y.club_id)
	assert(side[9].position == "AM" and y.squad()[9].position == "CM")
	var now = Roles.know(y.squad()[9],"AM")
	for i in 4: y.simulate()
	assert(Roles.know(y.squad()[9],"AM") > now and Roles.places(y.squad()[9],"AM").get("apps",0) > 0)

func _buttons(a) -> Array: return a.canvas.find_children("*","BaseButton",true,false).filter(func(b): return not b.is_queued_for_deletion())

func _page():
	var a = load("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	a.career = begin()
	var c = a.career
	for page in ["hub","pathway","week","drills","squad","development"]:
		match page:
			"hub": a.hub()
			"pathway": a.club_ui.pathway(a,5)
			"week": a.week_ui.open(a)
			"drills": a.drills_ui.open(a,"career")
			"squad": a.hub("Squad")
			"development": a.club_ui.development(a)
		await process_frame
	a.club_ui.pathway(a,5)
	var ui = a.positions_ui
	assert(ui.nodes.size() == 9 and a.first.has_focus() and ui.shown == "AM")
	# Everything can be reached with the arrows.
	var seen = {}
	var open = [a.first]
	while open.size():
		var b = open.pop_back()
		if seen.has(b): continue
		seen[b] = true
		for side in 4:
			var path = b.get_focus_neighbor(side)
			if not path.is_empty(): open.append(b.get_node(path))
	for b in ui.nodes.values()+ui.actions: assert(seen.has(b),b.text)
	ui.nodes.RW.grab_focus()
	assert(ui.shown == "RW" and ui._action(c,c.squad()[9],0)[2])
	ui.actions[0].pressed.emit()
	assert(Roles.learning(c) == "RW" and ui.actions[0].has_focus() and ui._action(c,c.squad()[9],0)[0] == "STOP LEARNING")
	ui.actions[1].pressed.emit()
	assert(c.squad()[9].position == "AM","Not yet")
	c.squad()[9].roles.RW = 97.0
	a.club_ui.pathway(a,5)
	ui.actions[1].pressed.emit()
	await process_frame
	assert(a.first.text == "Stay AM" and c.squad()[9].position == "AM")
	_buttons(a).filter(func(b): return b.text == "Change")[0].pressed.emit()
	assert(c.squad()[9].position == "RW" and a.page == "club" and ui.shown == "RW")
	# The wish.
	c.squad()[9].roles.ST = 80.0
	a.club_ui.pathway(a,5)
	var wish = _buttons(a).filter(func(b): return b.text == "Match day")[0]
	wish.nudge.call(1)
	assert(Roles.wish(c) == "RW")
	wish = _buttons(a).filter(func(b): return b.text == "Match day")[0]
	wish.nudge.call(1)
	assert(Roles.wish(c) in ["ST","AM"])
	# The letter opens the page.
	a.club_ui.open_mail(a,{"link":"Position","id":"x","title":"","read":false})
	assert(ui.nodes.size() == 9 and a.page == "club")
	# Goalkeepers do not see the tab.
	a.career = begin("GK")
	a.club_ui.pathway(a,5)
	await process_frame
	assert(a.tabs.size() == 5)
	a.queue_free()
	await process_frame

func _match():
	var a = load("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	a.career = begin()
	var c = a.career
	var p = c.squad()[9]
	c.squad()[6].rating = 60
	Roles.learn(c,"RW")
	p.roles.RW = 60.0
	Roles.ask(c,"RW")
	a.start_game("player")
	var g = a.game
	g.set_physics_process(false)
	assert(g.lineup[9].id == 10 and g.lineup[9].position == "RW" and g.role_slot == 10 and g.places.role == "RW" and p.position == "AM")
	var slots = {}
	for i in 11: slots[g.slot_for(i)] = true
	assert(slots.size() == 11,"Everybody has a place")
	a.hud()
	g.open_play()
	for t in 200: g._physics_process(DT)
	assert(g.places.guide() or g.possession == 9 or g.sets.kind != "")
	assert(g.places.spot().is_finite())
	# To the middle and back. The others make room, and it takes a few minutes until the next time.
	var pass_ = g.attributes[9].passing
	g.minute = 30
	a.pause()
	var item = _buttons(a).filter(func(b): return b.text.begins_with("Position"))
	assert(item.size() == 1 and "RW" in item[0].text)
	item[0].pressed.emit()
	assert(g.places.role == "AM" and g.role_slot == 6 and g.attributes[9].passing > pass_ and a.page == "pause")
	slots = {}
	for i in 11: slots[g.slot_for(i)] = true
	assert(slots.size() == 11)
	_buttons(a).filter(func(b): return b.text.begins_with("Position"))[0].pressed.emit()
	assert(g.places.role == "AM","Not twice in a minute")
	a.hud()
	g.minute = 90
	var book = g.places.book()
	assert(absf(book.RW-30) < 1.5 and absf(book.AM-60) < 1.5,str(book))
	g.performance(9)
	assert(g.stats[9].places == book)
	var much = Roles.know(p,"RW")
	c.advance(1,0,1,0,g.stats)
	assert(Roles.know(p,"RW") > much+.5 and Roles.places(p,"AM").apps == 1,"Most of the match was in the middle")
	a.queue_free()
	await process_frame
	# Shadow play: the place is the one of the match, the ring comes late, and ten scenes are the end.
	var d = preload("res://game/drills/shape.gd").new()
	d.role = "LB"
	d.configure("player",74,0)
	d.lineup = preload("res://career/drills.gd").people(c.squad(),d.crew)
	root.add_child(d)
	d.set_physics_process(false)
	d.flair.seed = 4
	var done = []
	d.session_complete.connect(func(first,_s): done.append(first))
	d.open_play()
	var t = 0.0
	var lit = 0
	while done.is_empty() and t < 100:
		if d.phase == "live":
			assert(d.lit == (d.age > d.time*d.HELP) and d.possession < 0)
			lit += int(d.lit)
			# Straight to the place.
			d.players[9].position = d.players[9].position.move_toward(d._place(9),7.0*DT)
		d._physics_process(DT)
		t += DT
	assert(d.role_slot == 1 and done.size() == 1 and d.tries.size() == 10 and lit > 0 and d.exact >= 7 and d.alone >= 4 and d.mark >= 68,str([d.mark,d.exact,d.alone]))
	assert(d.facts[2][1] == "Left Back")
	d.free()
