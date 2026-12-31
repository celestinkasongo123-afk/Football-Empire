extends SceneTree
const Tour = preload("res://career/tournaments.gd")
const Cups = preload("res://career/cups.gd")

func _initialize():
	run.call_deferred()

func begin(league: String, club: String, mode := "manager"):
	var c = preload("res://career/career.gd").new()
	c.background = false
	var at = c.Universe.ids.find(league)
	c.begin(mode,at,c.Universe.lists[at].find(club),false)
	return c

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	_access()
	_calendar()
	_legs()
	_season()
	_old_saves()
	await _match()
	print("Tournaments: access, league phase, groups, brackets, two legs, qualification, old saves, played ties passed")
	quit()

# Who plays where, and against whom.
func _access():
	var c = begin("en.1","en.arsenal-fc")
	# The real table of 2025-26 decides the first season.
	var table = Tour.order(c,c)
	var last = {}
	for g in c.Universe.db.history["en.1"]:
		if g[0]<"2025-07": continue
		last[g[1]] = last.get(g[1],0)+(3 if g[3]>g[4] else 1 if g[3]==g[4] else 0)
		last[g[2]] = last.get(g[2],0)+(3 if g[4]>g[3] else 1 if g[3]==g[4] else 0)
	assert(last[table[0]]==last.values().max())
	for i in 16: assert(last[table[i]]>=last[table[i+1]],"%s before %s"%[table[i],table[i+1]])
	Tour.draw(c)
	var now = Tour.edition(c)
	assert(now.size()==5+21,"%d competitions"%now.size())
	var seen = {}
	for key in Tour.PLANS:
		var plan = Tour.PLANS[key]
		var t = now[key]
		assert(t.clubs.size()=={"Europe":36,"South America":16,"Africa":16,"Asia":8}[plan.region])
		for club in t.clubs:
			assert(not seen.has(club),club+" plays in two competitions")
			seen[club] = true
		assert(t.days.size()==plan.days)
		var homes = {}
		var met = {}
		for day in t.days:
			var there = {}
			for g in day:
				homes[g[0]] = homes.get(g[0],0)+1
				for side in 2:
					assert(not there.has(g[side]))
					there[g[side]] = true
				if plan.groups==0:
					assert(Tour.country(g[0])!=Tour.country(g[1]),"%s against %s"%g)
					var pair = [g[0],g[1]]
					pair.sort()
					assert(not met.has(pair))
					met[pair] = true
			assert(there.size()==t.clubs.size())
		for club in t.clubs: assert(homes[club]==plan.days/2)
	for i in 5: assert(table[i] in now["Champions League"].clubs)
	for i in 3: assert(table[5+i] in now["Europa League"].clubs or table[5+i] in now["Champions League"].clubs)
	assert(now.en.clubs.size()==64 and now.en.format[0][0]=="Round of 64" and now.en.format.size()==6)
	assert(now.es.format[-2][1]==2 and now.de.format[-2][1]==1)
	assert(c.Legacy.valid(c.legacy))

# Every step finds a week in long and in short leagues.
func _calendar():
	for league in ["en.1","de.1","at.1","br.1"]:
		var c = begin(league,preload("res://career/career.gd").new().Universe.lists[preload("res://career/career.gd").new().Universe.ids.find(league)][0])
		Tour.draw(c)
		for t in Tour.edition(c).values():
			var weeks = Tour.weeks(c,t)
			assert(weeks.size()==Tour.steps(t))
			for i in weeks.size(): assert(weeks[i]>=1 and weeks[i]<=c.rounds() and (i==0 or weeks[i]>weeks[i-1]),"%s %s"%[t.name,weeks])

func _legs():
	var tie = {"a":"x","b":"y","legs":[[2,0],[1,3]],"win":"","pens":[4,5]}
	assert(Tour._level(tie))
	Tour._decide(tie)
	assert(tie.win=="y")
	tie.legs[1] = [1,2]
	Tour._decide(tie)
	assert(tie.win=="x")

# Two whole seasons: everything ends, and the results decide the next one.
func _season():
	var c = begin("en.1","en.arsenal-fc")
	while c.season==1: c.simulate()
	var first = Tour.edition(c,1)
	for t in first.values():
		assert(t.winner!="" and t.done==Tour.steps(t),"%s stops at step %d"%[t.name,t.done])
		for r in t.rounds:
			for tie in r.ties:
				assert(tie.legs.size()==r.legs and tie.win in [tie.a,tie.b])
				if tie.has("pens"): assert(Tour._level(tie) and tie.pens[0]!=tie.pens[1])
				elif Tour._level(tie): assert(false,"A level tie without a winner")
	var cl = first["Champions League"]
	var rows = Tour.table(cl)
	assert(rows.size()==36)
	for r in rows: assert(r.played==8 and r.pts==3*r.wins+r.draws)
	# The first eight skip the play-offs, the last twelve are out.
	var out = cl.rounds[0].ties.map(func(t): return [t.a,t.b])
	for i in 36:
		var there = out.any(func(pair): return rows[i].club in pair)
		assert(there==(i>=8 and i<24))
	assert(cl.rounds[1].ties.any(func(t): return rows[0].club in [t.a,t.b]))
	var goals = Tour.scorers(cl,3)
	assert(goals[0][3]>=5 and goals[0][3]<25)
	var cup = first.en.winner
	c.simulate()
	c.simulate()
	var second = Tour.edition(c,2)
	assert(cup in second["Europa League"].clubs or cup in second["Champions League"].clubs,"The cup winners play in Europe")
	var standing = Tour.order(c,c)
	for i in 5: assert(standing[i] in second["Champions League"].clubs)
	# Past seasons are packed: table, last rounds and scorers stay.
	assert(first["Champions League"].days.is_empty() and Tour.table(first["Champions League"])==rows and Tour.scorers(first["Champions League"],3)==goals)
	assert(first.jp.rounds.size()<=3)
	c._save()
	assert(not c.save_error and c.resume("manager") and Tour.edition(c,1)["Champions League"].winner==cl.winner)
	print("  Season 1: %s, %s, %s"%[Tour.club(c,cl.winner),Tour.club(c,first["Europa League"].winner),Tour.club(c,cup)])

# A season whose cups were drawn by an older version is finished the old way.
func _old_saves():
	var c = begin("be.1","be.rsc-anderlecht")
	for i in 5: c.simulate()
	c.legacy.erase("cups")
	c.legacy.erase("nations")
	c.cups[1] = {}
	c.cups[1]["be.1"] = {"teams":[[c.club,75.0],["B",70.0],["C",70.0],["D",70.0],["E",70.0],["F",70.0],["G",70.0],["H",70.0]],"games":[]}
	assert(Tour.waiting(c))
	while c.season==1: c.simulate()
	assert(Tour.edition(c,1).is_empty() and c.cups[1]["be.1"].teams.size()==1)
	c.simulate()
	assert(not Tour.edition(c,2).is_empty() and not Tour.waiting(c))

# A tie over two legs on the pitch.
func _match():
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c = a.career
	var U = c.Universe
	c.begin("manager",U.ids.find("es.1"),U.lists[U.ids.find("es.1")].find("es.real-madrid-cf"),false)
	c.simulate()
	var t = Tour.edition(c)["Champions League"]
	assert("es.real-madrid-cf" in t.clubs)
	# Straight to a semi-final against Bayern, first leg away.
	t.days.clear()
	t.standing = [t.clubs.map(func(k): return {"club":k,"pts":0,"gd":0,"gf":0,"wins":0,"seed":0,"played":8,"draws":0,"losses":0,"ga":0})]
	for r in 3: t.rounds.append({"name":t.format[r][0],"legs":2,"rest":[],"ties":[]})
	t.rounds.append({"name":"Semi-finals","legs":2,"rest":[],"ties":[{"a":"de.fc-bayern-munchen","b":"es.real-madrid-cf","legs":[],"win":""},{"a":"en.arsenal-fc","b":"it.ac-milan","legs":[],"win":""}]})
	t.done = 14
	var weeks = Tour.weeks(c,t)
	c.week = weeks[14]
	var f = Tour.fixture(c,"Champions League")
	assert(f.leg==1 and f.away and not f.decider and f.stage=="Semi-final")
	var night = await _play(a,f,1,2)
	assert(not night.knockout and a.page=="result" and not a.cup_fixture.has("winner"))
	a.leave()
	assert(t.rounds[3].ties[0].legs==[[2,1]] and Tour.fixture(c,"Champions League").is_empty())
	Tour.advance(c)
	assert(t.done==15 and t.rounds[3].ties[1].legs.size()==1)
	c.week = weeks[15]
	f = Tour.fixture(c,"Champions League")
	assert(f.leg==2 and not f.away and f.decider and f.carry==[1,2])
	# Level over both legs: extra time follows, and penalties if nothing changes.
	a.start_game(c.mode,false,f)
	a.game.set_physics_process(false)
	assert(a.game.knockout and a.game.carry==[1,2] and not a.game.level())
	a.hud()
	a._process(.02)
	assert("AGG" in a.tally.text)
	a.game.home = 1
	a.game.away = 0
	a.game.second_half = true
	a.game.tackles.clear()
	a.game.minute = 90
	a.game.delay = 0
	a.game.whistle.at_once()
	a.game._physics_process(1.0/60)
	assert(a.game.extra_period==1,"One goal levels the tie")
	a.game.finished.emit(1,0,0,0)
	assert(a.shootout!=null and a.page!="result")
	for i in 30:
		if a.shootout.complete: break
		a.shootout.record(i%2==0)
	a.result(1,0,0,0)
	assert(a.cup_fixture.winner==c.club)
	a.leave()
	Tour.advance(c)
	assert(t.rounds[4].name=="Final" and "es.real-madrid-cf" in [t.rounds[4].ties[0].a,t.rounds[4].ties[0].b])
	c.week = weeks[16]
	f = Tour.fixture(c,"Champions League")
	assert(f.final and f.decider and f.ground=="es.club-atletico-de-madrid")
	OS.set_environment("FE_CEREMONY","1")
	night = await _play(a,f,2,0)
	# The trophy goes up before the result is shown.
	assert(a.page=="ceremony" and a.ceremony.prize.kind=="Champions League" and a.ceremony.crew.size()==10)
	for i in 262: a.ceremony.tick(a,1/30.0)
	var man = night.players[a.ceremony.hero]
	assert(a.ceremony.lifted and man.hoist>.95 and a.ceremony.cup.position.y>1.7,"Held at %.2f"%a.ceremony.cup.position.y)
	assert(night.players[a.ceremony.crew[3][0]].joy>.5 and not night.players[14].visible)
	for i in 400: if a.page=="ceremony": a.ceremony.tick(a,1/30.0)
	assert(a.page=="result" and man.hoist<0 and night.players[14].visible)
	OS.unset_environment("FE_CEREMONY")
	assert(night.get_child(0).venue_name=="Metropolitano","%s"%night.get_child(0).venue_name)
	assert(a.cup_fixture.winner==c.club and t.winner=="" and Tour.fixture(c,"Champions League").is_empty())
	a.leave()
	Tour.advance(c)
	assert(t.winner=="es.real-madrid-cf")
	assert(Tour.honours(c)[0].name=="Champions League")
	var shelf = preload("res://ui/cabinet.gd").collection(c)
	assert(shelf.size()==1 and shelf[0].kind=="Champions League")
	a.legacy_ui.show_panel(a,"Trophies")
	await process_frame
	assert(a.page=="legacy")
	a.queue_free()

func _play(a,f,home,away):
	a.start_game(a.career.mode,false,f)
	var g = a.game
	g.set_physics_process(false)
	a.hud()
	g.home = home
	g.away = away
	g.finished.emit(home,away,0,0)
	await process_frame
	return g
