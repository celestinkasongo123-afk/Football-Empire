extends SceneTree
# Every match and event of a week: youth and senior internationals, youth cups, cup nights, several in one week, playing them from the page, results, the weeks ahead, managers.
const Career = preload("res://career/career.gd")
const Agenda = preload("res://career/agenda.gd")
const Week = preload("res://career/week.gd")
const Youth = preload("res://career/youth.gd")
const Tour = preload("res://career/tournaments.gd")
const Cups = preload("res://career/cups.gd")
const Academy = preload("res://career/academy.gd")
const Nations = preload("res://career/nations.gd")
var seen := {}

func _initialize(): call_deferred("run")

func begin(stage: int, nation: String, age: int, rating: int, league: String, club := 3):
	var c = Career.new()
	c.use_new_slot("player")
	c.begin("player",c.Universe.ids.find(league),club,false)
	c.set_origin(stage,"Right",nation,"AM",age,rating)
	c.trust = 80
	c.Legacy.ready(c)
	return c

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	_spread()
	_season(begin(0,"England",16,68,"en.1"),24)
	_season(begin(2,"Brazil",17,76,"pt.1"),20)
	_season(begin(2,"England",25,87,"en.1",0),20)
	for id in ["U18 friendly","club","young","nation","friendly","several"]: assert(seen.has(id),"Never seen: "+id)
	_boss()
	await _pages()
	print("Agenda: every match of three careers on a day of its own, camps, events, weeks ahead, manager, pages, playing two matches of a week passed")
	quit()

func _spread():
	for length in range(3,8):
		for count in 5:
			var days: Array = Agenda.spread(length,count)
			assert(days.size()==count)
			for i in count:
				assert(days[i]>=1 and days[i]<length)
				if i and count<length: assert(days[i]<days[i-1],str([length,days]))

## Nothing that can be played is missing, in any week.
func _season(c, weeks: int):
	for i in weeks:
		var due := []
		if not Cups.youth_call(c).is_empty(): due.append("U18 friendly")
		for f in Youth.due(c): due.append(f.young)
		if not Academy.active(c): for f in Tour.due(c): due.append(f.tour)
		var list: Array = Agenda.matches(c)
		assert(list.size()==due.size(),str([c.week,due,list.map(func(m): return m.id)]))
		for id in due: assert(list.any(func(m): return m.id==id and not m.done and not m.fixture.is_empty()),id)
		if due.size()>1: seen.several = true
		for m in list:
			seen[m.id] = true
			seen[m.kind] = true
			assert(Week.club(c,m.before)[0] in Week.GAMES and m.before not in Week.slots(c) and Agenda.day_of(c,m.fixture)==m.before)
			if m.kind in ["nation","friendly"] and m.before<Week.length(c)-1 and Agenda.on(c,m.before+1).is_empty() and not c.squad()[9].has("hurt"):
				assert(Week.club(c,m.before+1)[0]=="camp" and Week.why(c,m.before+1,"coach") in ["With the national team","Later"])
		if list.size(): assert(Agenda.next(c)==list[0] and Week.cup_night(c).before==list[0].before)
		# The match at the end belongs to the team the player is in.
		var end: Dictionary = Agenda.last(c)
		assert(end.kind==("academy" if Academy.active(c) else "league") and end.other!="")
		if Academy.active(c) and not Academy.fixture(c).is_empty(): assert(end.other==Academy.fixture(c).opponent)
		# What was announced for a week takes place in it.
		var said: Array = Agenda.round_of(c,c.week+1) if c.week<c.rounds() else []
		var season: int = c.season
		for e in Agenda.events(c):
			assert(e.title!="" and "%" not in e.title+e.text and "<" not in e.title+e.text and e.before>=0 and e.before<Week.length(c),str(e))
			if Academy.active(c): assert(e.go not in ["contract","life","manager","agent","transfers"],e.title)
		var before: int = Agenda.played(c).size()
		c.simulate()
		assert(Agenda.played(c).size()>=before+int(c.season==season) or c.season!=season)
		if c.season==season:
			for g in said: if g.sure and g.name!="League" and g.name!="Academy League" and g.name!="Academy Cup" and g.icon!="globe":
				assert(Agenda.matches(c).any(func(m): return m.name==g.name) or Agenda.without(c).any(func(m): return m.name==g.name) or Academy.active(c),g.name)
			var games: Array = Agenda.played(c)
			for k in range(1,games.size()): assert(games[k].week<=games[k-1].week)

func _boss():
	var c = Career.new()
	c.use_new_slot("manager")
	c.begin("manager",c.Universe.ids.find("en.1"),0,false)
	c.Legacy.ready(c)
	var nights := 0
	for i in 16:
		var due: Array = Tour.due(c)
		assert(Agenda.matches(c).size()==due.size() and Agenda.last(c).kind=="league")
		nights += due.size()
		for e in Agenda.events(c): assert(e.title!="" and e.go not in ["story","training","country"],e.title)
		c.simulate()
	assert(nights>=1)

func buttons(a) -> Array: return a.canvas.find_children("*","BaseButton",true,false).filter(func(b): return not b.is_queued_for_deletion() and not b.disabled)

func _pages():
	var a = load("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	var c = begin(0,"England",16,68,"en.1")
	c.Legacy.ready(c).launch = 99
	a.career = c
	for i in 36:
		if Agenda.matches(c).size()>=2: break
		c.simulate()
	Academy.record(c).shown = c.season	# the offer of the first team has been seen
	var list: Array = Agenda.matches(c)
	assert(list.size()>=2)
	var days: Array = list.map(func(m): return m.before)
	a.week_ui.open(a)
	await process_frame
	assert(buttons(a).filter(func(b): return b.has_meta("match")).size()==list.size()+1,"A button for every match")
	# Every line of the agenda can be pressed.
	for i in 14:
		a.agenda_ui.open(a,"week")
		var rows: Array = a.agenda_ui.lines(c)
		assert(rows.filter(func(r): return r.has("match")).size()==list.size()+1)
		if i>=rows.size(): break
		if rows[i].has("match") or rows[i].go in ["trial","gala"]: continue
		a.agenda_ui.go(a,rows[i])
		assert(a.game==null)
	for turn in 3:
		a.agenda_ui.open(a,"hub",0,turn*5)
		await process_frame
	a.agenda_ui.back(a)
	assert(a.page=="hub")
	# The first match from its card.
	a.week_ui.open(a)
	await process_frame
	var first: Dictionary = list[0]
	buttons(a).filter(func(b): return b.has_meta("match") and b.get_meta("match")==first.before)[0].pressed.emit()
	assert(a.game!=null and a.rival.begins_with(first.other) or a.cup_fixture.opponent==first.other,a.rival)
	a.game.home = 2
	a.game.away = 1
	a.game.stats[9].goals = 1
	a.game.over = true
	a.game.finished.emit(2,1,1,0)
	a.leave()
	await process_frame
	assert(a.page=="week","Back to the week, not "+a.page)
	var now: Array = Agenda.matches(c)
	assert(now.size()==list.size() and now.map(func(m): return m.before)==days,"The days stay as they were")
	assert(now[0].done and now[0].score==[2,1] and not now[1].done and Agenda.next(c).id==list[1].id)
	assert(Week.ahead(c).all(func(b): return b<first.before),str(Week.ahead(c)))
	a.week_ui.open(a)
	await process_frame
	assert(buttons(a).filter(func(b): return b.has_meta("match")).size()==list.size())
	# The league match waits for the others: its card opens the next one.
	a.agenda_ui.final(a)
	assert(a.game!=null and a.cup_fixture.get("opponent","")==list[1].other)
	a.game.finished.emit(0,0,0,0)
	if a.page=="kick": a.shootout.scores = [4,3]
	a.leave()
	a.hub("Results")
	await process_frame
	a.club_ui.calendar(a)
	a.academy_ui.calendar(a)
	a.queue_free()
	await process_frame
