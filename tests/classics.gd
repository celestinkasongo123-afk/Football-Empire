extends SceneTree
# Great Matches: the facts are complete, every goal can be reached and missed, a match begins
# as it stood, and what was reached is kept. Also matches of one's own making.
const R := preload("res://career/classics.gd")
const C := preload("res://career/contest.gd")
var a

func _initialize(): run.call_deferred()

func run():
	facts()
	goals()
	a = load("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	await album()
	own()
	print("Great matches: %d games from both sides, goals, starts in the middle and the album passed"%R.all().size())
	quit()

func facts():
	assert(R.all().size() >= 50)
	for m in R.all():
		assert(m.group in R.GROUPS and m.text.size() == 2 and m.date.length() == 10,m.key)
		assert(m.minute >= 0 and m.minute < 120)
		var before: Array = m.get("before",[])
		for k in 2:
			assert(before.filter(func(g): return int(g[1]) == k).size() == m.score[k],m.key)
			var men := R.side(m,k)
			assert(men.size() == 11 and men[0].position == "GK")
			var numbers := {}
			for p in men:
				numbers[p.shirt] = 1
				assert(p.name != "" and p.rating >= 60 and p.rating <= 99 and p.has("pace") and p.nation != "","%s %s"%[m.key,p.name])
			assert(numbers.size() == 11,m.key)
			assert(m.teams[k].star_at > 0 and m.teams[k].star_at not in R.gone(m,k),m.key)
			assert(R.gone(m,k).size() <= 2 and 0 not in R.gone(m,k))
			assert(m.goals[k].size() == 3)
			for goal in m.goals[k]: assert(R.words(goal,"X") != goal[0],"%s"%[goal])
			# What one side needs must not be over at the start.
			var x := {"log":[],"score":m.score if k == 0 else [m.score[1],m.score[0]],"minute":m.minute,"over":false,"won":false,"pens":false,"star":"","assists":0,"dribbles":0}
			for goal in m.goals[k]: assert(R.state(goal,x) == 0,"%s %s"%[m.key,goal])
			var badge := R.badge(m,k)
			assert(badge.get("id",0) >= 0 and (badge.has("id") or badge.has("nation") or badge.has("text")))
		var kits := R.kits(m,0)
		assert(preload("res://game/kits.gd").distance(kits[0].shirt,kits[1].shirt) > .3,m.key)
		assert(R.pace(m) >= 2.0 and R.pace(m) <= 16.0)

func goals():
	var x := {"log":[],"score":[0,1],"minute":60.0,"over":false,"won":false,"pens":false,"star":"Anna","assists":0,"dribbles":3}
	var put := func(minute: float, side: int, i: int, who: String, kind := "", from := 10.0) -> void:
		x.score[side] += 1
		x.minute = minute
		x.log.append({"minute":minute,"side":side,"i":i,"name":who,"kind":kind,"from":from,"score":x.score.duplicate()})
	assert(R.state(["level",65],x) == 0 and R.state(["dribbles",4],x) == 0)
	put.call(64.0,0,8,"Anna","header")
	assert(R.state(["level",65],x) == 1 and R.state(["level",63],x) == -1 and R.state(["header"],x) == 1 and R.state(["star",1],x) == 1 and R.state(["star",2],x) == 0)
	assert(R.state(["early",70],x) == 0 and R.state(["back"],x) == 0 and R.state(["long",20],x) == 0)
	put.call(69.0,0,3,"Ben","",24.0)
	assert(R.state(["early",70],x) == 1 and R.state(["back"],x) == 1 and R.state(["long",20],x) == 1 and R.state(["score",2],x) == 1 and R.state(["clean"],x) == 0)
	put.call(80.0,1,8,"Cem")
	assert(R.state(["clean"],x) == -1)
	x.over = true
	assert(R.state(["win"],x) == -1 and R.state(["draw"],x) == 1 and R.state(["margin",1],x) == -1 and R.state(["margin",0],x) == 1 and R.state(["margin",-1],x) == 1)
	x.won = true
	x.pens = true
	assert(R.state(["win"],x) == 1 and R.state(["nopens"],x) == -1)
	assert(R.stars([["win"],["star",1],["clean"]],x) == 2 and R.stars([["margin",1],["star",1],["header"]],x) == 0)

func finish(home: int, away: int) -> void:
	a.game.home = home
	a.game.away = away
	a.game.finished.emit(home,away,0,0)

func album():
	var U = a.classics_ui
	for group in R.GROUPS: U.open(a,group)
	assert(a.page == "classics" and R.total() == 0)
	# Extra time, a player short, the second leg and a first minute.
	for part in [["seville82",99,1,false],["cameroon90",62,0,true],["anfield19",46,0,false],["france98",0,0,false],["dortmund06",105,2,false]]:
		var m := R.find(part[0])
		for side in 2:
			U.which = side
			U.lone = side == 1
			U.start(a,m.key)
			var g = a.game
			assert(a.page == "preview" and is_equal_approx(g.minute,part[1]) and g.extra_period == part[2],m.key)
			assert(g.second_half == (part[1] >= 45) and [g.home,g.away] == (m.score if side == 0 else [m.score[1],m.score[0]]))
			assert(g.mode == ("player" if U.lone else "quick"))
			if U.lone: assert(g.lineup[9].name == m.teams[side].star and g.lineup[9].position == preload("res://career/career.gd").ROLES[m.teams[side].star_at])
			for k in 2: assert(range(11).filter(func(i): return g.stats[k*11+i].reds > 0).size() == R.gone(m,side if k == 0 else 1-side).size())
			if part[3]: assert(range(22).any(func(i): return not g.players[i].visible))
			if m.has("carry"): assert(g.carry == (m.carry if side == 0 else [m.carry[1],m.carry[0]]))
			a.hud()
			assert(a.objectives != null)
			for t in 30: g._physics_process(1.0/60)
			assert(g.minute > part[1] or g.delay > 0 or part[1] == 0)
			assert(a.matchday.scorers(a,0).size() <= m.get("before",[]).size())
			a.pause()
			a.leave()
			assert(a.page == "classics")
			await process_frame
	# Istanbul: three goals by hand, penalties, and the stars are kept.
	U.which = 0
	U.lone = false
	U.start(a,"istanbul05")
	a.hud()
	a.game.set_physics_process(false)
	var star: int = range(11).filter(func(i): return a.game.lineup[i].name == "Steven Gerrard")[0]
	for k in 3:
		a.game.minute = 60+k*4
		a.game.home += 1
		a.game.record_event("goal",star)
		a.game.moment.emit("goal",star)
	a.game.minute = 120.0
	a.game.finished.emit(3,3,0,0)
	assert(a.page == "shootout" and a.shootout != null)
	a.shootout.scores = [3,2]
	a.game.finished.emit(3,3,0,0)
	assert(a.page == "result" and a.cup_fixture.stars == 3 and a.cup_fixture.title == "HISTORY CHANGED")
	assert(a.matchday.scorers(a,1).size() == 2,"Maldini and Crespo are still there")
	a.depart()
	assert(R.got("istanbul05",0) == 3 and R.got("istanbul05",1) == 0 and R.total() == 3 and R.seen("istanbul05"))
	# A worse try later does not take anything away. A lost one gives nothing.
	U.start(a,"istanbul05")
	a.hud()
	finish(1,3)
	a.depart()
	assert(R.got("istanbul05",0) == 3)
	R.book = {}
	assert(R.total() == 3,"read from the file")
	assert(R.rank(0) == "Ball boy" and R.rank(312) != R.rank(100) and R.next_rank(3) == 12)
	U.lineups(a,"rotterdam00")
	U.back(a)
	U.back(a)
	U.back(a)
	assert(a.page == "title")

func own():
	var U = a.classics_ui
	U.own(a)
	U.spec = {"a":"n:Brazil","b":"it.juventus-fc","minute":75,"score":[1,2],"men":[10,9],"goal":3,"length":1,"et":false}
	U.own(a)
	U.play_own(a)
	var g = a.game
	assert(g.minute == 75.0 and [g.home,g.away] == [1,2] and not g.knockout)
	assert(range(11).filter(func(i): return g.stats[i].reds).size() == 1 and range(11,22).filter(func(i): return g.stats[i].reds).size() == 2)
	a.hud()
	finish(1,2)
	assert(a.cup_fixture.stars == 0)
	a.depart()
	assert(a.page == "classics" and R.own().size() == 1 and R.own()[0].b == "it.juventus-fc")
	U.spec.minute = 90
	U.play_own(a)
	assert(a.game.extra_period == 1)
	a.leave()
	assert(R.own().size() == 2)
