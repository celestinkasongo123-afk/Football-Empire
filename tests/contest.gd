extends SceneTree
# Tournament Mode: every real format and every size of one's own, both legs, files, a match
# played on the pitch from the first page to the cup, and the way back from each page.
const C := preload("res://career/contest.gd")
var a

func _initialize(): run.call_deferred()

func run():
	formats()
	own()
	legs()
	a = load("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	pages()
	await pitch()
	files()
	print("Tournaments: formats, draws, legs, ladder, files, pages and a cup won on the pitch passed")
	quit()

func formats():
	for kind in C.FORMATS:
		var plan: Dictionary = C.FORMATS[kind]
		var pool := C.choices(kind)
		# The weakest who could take part brings everybody else with them.
		for me in [pool[0],pool[-1]]:
			var field := C.field(kind,me)
			assert(field.size() == plan.teams and me in field,kind)
			var seen := {}
			for key in field: seen[key] = 1
			assert(seen.size() == plan.teams)
		var t := C.create(kind,kind,plan.brand,C.field(kind,pool[2]),plan,[pool[2]],91)
		if t.groups.size():
			assert(t.groups.all(func(g): return g.size() == plan.teams/plan.groups))
			# Everybody meets everybody in the group, once or twice.
			var met := {}
			for day in t.days: for g in day: met["%s|%s"%[mini(t.clubs.find(g[0]),t.clubs.find(g[1])),maxi(t.clubs.find(g[0]),t.clubs.find(g[1]))]] = met.get("%s|%s"%[mini(t.clubs.find(g[0]),t.clubs.find(g[1])),maxi(t.clubs.find(g[0]),t.clubs.find(g[1]))],0)+1
			assert(met.size() == plan.groups*6 and met.values().all(func(n): return n == (2 if plan.get("twice",false) else 1)),kind)
		var guard := 0
		while t.winner == "" and guard < 40:
			assert(C.stage(t) != "Finished")
			C.simulate_step(t)
			guard += 1
			if t.rounds.size() == 1 and t.rounds[0].ties[0].legs.is_empty() and t.groups.size():
				# Nobody meets a team of their own group straight away.
				for tie in t.rounds[0].ties: assert(not t.groups.any(func(g): return tie.a in g and tie.b in g),kind)
				var through := {}
				for tie in t.rounds[0].ties: through.merge({tie.a:1,tie.b:1})
				for g in t.groups.size(): for i in 2: assert(through.has(C.table(t,g)[i].club))
		assert(t.winner != "" and t.done == C.steps(t) and t.rounds.back().ties.size() == 1)
		var goals: int = t.scorers.values().reduce(func(sum,r): return sum+r[2],0)
		var counted := 0
		for day in t.days: for g in day: counted += g[2]+g[3]
		for r in t.rounds: for tie in r.ties: for leg in tie.legs: counted += leg[0]+leg[1]
		assert(goals == counted,"%s: %d scorers for %d goals"%[kind,goals,counted])
		var games: int = t.days.reduce(func(sum,d): return sum+d.size(),0)+t.rounds.reduce(func(sum,r): return sum+r.ties.size()*r.legs,0)
		assert(float(counted)/games > 1.9 and float(counted)/games < 4.2,"%s %.2f"%[kind,float(counted)/games])
		assert(C.alive(t,t.winner) and not C.alive(t,t.runner) and t.boot[2] >= 2)

func own():
	for form in C.FORMS: for n in C.SIZES[form]: for what in C.POOLS:
		var plan := {"teams":n,"legs":1+n/4%2}
		if form == "League": plan.merge({"league":true,"twice":plan.legs == 2})
		elif form == "Groups": plan.merge({"groups":n/4,"through":2,"thirds":{12:2,24:4}.get(n,0),"twice":plan.legs == 2})
		var me: String = C.pool("nations")[3] if what != "Clubs" else C.pool("clubs")[9]
		var clubs := C.gather(what,n,n%3,me,n)
		assert(clubs.size() == n and me in clubs)
		if what == "Clubs": assert(not clubs.any(C.country))
		if what == "Nations": assert(clubs.all(C.country))
		var t := C.create("Cup","Your own","",clubs,plan,[me],n)
		var guard := 0
		while t.winner == "" and guard < 60:
			C.simulate_step(t)
			guard += 1
		assert(t.winner in clubs and t.done == C.steps(t),"%s %d"%[form,n])
		if form == "League": assert(t.winner == C.table(t)[0].club and C.table(t).all(func(r): return r.played == (n-1)*plan.legs))

## Two legs are added up, whoever is at home, and the score is kept from both sides.
func legs():
	var clubs := C.pool("clubs").slice(0,4)
	var t := C.create("Cup","Your own","",clubs,{"teams":4,"legs":2},[clubs[0]],5)
	assert(C.steps(t) == 3 and C.stage(t) == "Semi-finals, first leg")
	var n: int = C.waiting(t)[0]
	var g: Dictionary = C.games(t)[n]
	var side := 0 if g.home == clubs[0] else 1
	var f := C.fixture(t,n,side)
	assert(not f.decider and f.carry == [0,0] and f.mine == clubs[0])
	# Lost the first one 1–3.
	C.book(t,n,[1,3] if side == 0 else [3,1],[],[["Somebody",clubs[0],1]])
	C.simulate_step(t)
	assert(C.stage(t) == "Semi-finals, second leg")
	n = C.waiting(t)[0]
	g = C.games(t)[n]
	assert((0 if g.home == clubs[0] else 1) == 1-side)
	f = C.fixture(t,n,1-side)
	assert(f.decider and f.carry == [1,3])
	# Won the second 2–0: level, and penalties decide.
	C.book(t,n,[2,0] if 1-side == 0 else [0,2],[5,4] if 1-side == 0 else [4,5],[],true)
	C.simulate_step(t)
	assert(C.alive(t,clubs[0]) and C.stage(t) == "Final")
	var tie: Dictionary = t.rounds[0].ties.filter(func(x): return clubs[0] in [x.a,x.b])[0]
	assert(tie.winner == clubs[0] and tie.has("pens") and tie.extra and t.scorers[1][2] == 1)
	assert(C.fixture(t,0,0).final and C.fixture(t,0,0).neutral)

func pages():
	var U = a.contest_ui
	a.title()
	U.open(a)
	assert(a.page == "contest")
	for kind in C.FORMATS.keys()+["Your own"]:
		U.prepare(a,kind)
		assert(U.plan.clubs.size() >= 4 and U.plan.own in U.plan.clubs)
	U.plan.what = "Both"
	for form in C.FORMS:
		U.plan.form = form
		U.plan.size = 8
		U._gather()
		U.setup(a)
	U.back(a)
	assert(a.page == "contest" and U.up == a.title)
	U.back(a)
	assert(a.page == "title")

func pitch():
	var U = a.contest_ui
	var me: String = C.pool("clubs")[4]
	U.prepare(a,"Your own")
	U.plan.merge({"form":"Knockout","size":4,"what":"Clubs","fill":0,"own":me,"name":"Test Cup"},true)
	U._gather()
	U._create(a,[])
	assert(U.t.slot == 1 and C.saves() == [1])
	U.main(a,"Today")
	U.main(a,"Ladder")
	U.main(a,"Scorers")
	for step in 2:
		U.main(a,"Today")
		var n: int = C.waiting(U.t)[0]
		U.look(a,n)
		U.back(a)
		var f := C.fixture(U.t,n,0 if C.games(U.t)[n].home == me else 1)
		U.play_game(a,n,f.side)
		assert(a.page == "preview" and a.game.lineup.size() == 22 and a.home_name == C.title(me) and a.game.knockout and a.game.mode == "quick")
		assert(a.matchday.competition(a) == "TEST CUP" and a.game.changes.benches[1].size() >= 5)
		a.hud()
		assert(a.page == "match")
		a.game.set_physics_process(false)
		var i: int = a.game.at_slot(0,a.game.CENTRE)
		for k in 2:
			a.game.home += 1
			a.game.shot_kind = "header"
			a.game.record_event("goal",i)
			a.game.moment.emit("goal",i)
		if step == 0: a.pause()
		if step == 0: a.hud()
		a.game.finished.emit(2,0,0,0)
		assert(a.page == "result" and a.cup_fixture.won)
		assert(U.t.scorers.values().any(func(r): return r[0] == a.game.lineup[i].name and r[2] >= 2))
		if step == 1: assert(a.cup_fixture.prize.name == "Test Cup" and a.cup_fixture.title == "WINNERS")
		else: assert(a.cup_fixture.title == "THROUGH" and a.cup_fixture.get("prize",{}).is_empty())
		a.depart()
		assert(a.page == "contest" and a.game == null and a.cup_fixture.is_empty())
		await process_frame
	assert(U.t.winner == me and C.honours().size() == 1 and C.honours()[0].own)
	U.honours(a)
	U.main(a,"Ladder")
	# Somebody from a career plays alone for the team, in the place where they belong.
	U.prepare(a,"World Cup")
	var pro: Dictionary = C.squad({},me)[8].duplicate(true)
	pro.merge({"name":"Alex Guest","position":"ST","rating":88},true)
	U.plan.control = "star"
	U.plan.guest = 0
	U._create(a,[pro])
	assert(U.t.guest.team == U.plan.own and U.t.slot == 2)
	var n: int = C.waiting(U.t)[0]
	U.play_game(a,n,0 if C.games(U.t)[n].home == U.plan.own else 1)
	assert(a.game.mode == "player" and a.game.lineup[9].name == "Alex Guest" and a.game.slot_for(9) == a.game.CENTRE)
	a.hud()
	a.game.finished.emit(1,1,0,0)
	assert(a.page == "result")
	a.depart()
	# The other matches of the day are over too.
	assert(U.t.done == 1 and C.games(U.t,0).all(func(g): return g.score.size() == 2))
	U._simulate(a,"end")
	assert(U.t.winner != "" and C.honours().size() == 2)
	# Leaving in the middle books nothing.
	U.prepare(a,"Copa América")
	U._create(a,[])
	n = C.waiting(U.t)[0]
	U.play_game(a,n,0)
	a.hud()
	a.leave()
	assert(a.page == "contest" and U.t.done == 0 and C.games(U.t)[n].score.is_empty())

func files():
	var U = a.contest_ui
	var t := C.open(3)
	assert(t.name == "Copa América" and t.mine == U.t.mine and t.days == U.t.days)
	C.simulate_step(t)
	C.keep(t)
	# A damaged file is caught by the copy of the state before.
	var file := FileAccess.open(C.path(3),FileAccess.READ_WRITE)
	file.seek(60)
	file.store_32(12345)
	file.close()
	assert(C.open(3).done == 0)
	for n in range(4,C.SLOTS+1):
		t.slot = n
		C.keep(t)
	assert(C.slot() == 0)
	U.prepare(a,"Gold Cup")
	U._create(a,[])
	assert(U.t.slot == 0)
	U.open(a)
	C.remove(5)
	assert(C.slot() == 5 and C.saves().size() == 7)
