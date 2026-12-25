extends SceneTree
const Academy = preload("res://career/academy.gd")
const Pathway = preload("res://career/pathway.gd")
const Youth = preload("res://career/youth.gd")

func _initialize():
	run.call_deferred()

func begin(a):
	var c = a.career
	var at = c.Universe.ids.find("en.1")
	c.begin("player",at,c.Universe.lists[at].find("en.arsenal-fc"),false)
	c.set_origin(0,"Right","England","ST",16,60)
	return c

## Plays a match of the academy with the given goals and leaves the result.
func play(a, fixture: Dictionary, goals: int, home: int, away: int):
	a.start_game("player",false,fixture)
	var g = a.game
	g.set_physics_process(false)
	g.stats[9].goals = goals
	g.stats[9].shots = goals+1
	g.stats[9].on_target = goals
	g.stats[9].passes = 14
	g.stats[9].completed = 11
	g.home = home
	g.away = away
	g.goals = goals
	g.performance(9)	# the match does this at the final whistle
	g.finished.emit(home,away,goals,0)
	assert(a.page=="result")
	a.leave()

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c = begin(a)
	assert(c.trust==35 and c.form==6.5 and Academy.missing(c)=="6 more matches, 12 more merit and 10 more trust")
	# Three goals are worth more than one, and one more than none.
	assert(Academy.credit(9.6,3,true)==6 and Academy.credit(7.6,1,true)==3 and Academy.credit(6.5,0,true)==2 and Academy.credit(6.0,0,false)==0 and Academy.credit(5.0,0,false)==-1)
	play(a,Academy.fixture(c),3,3,1)
	var row = Academy.record(c).history[0]
	assert(c.trust==41 and c.form>7.3 and row.trust==6 and row.rating>9.0,"A hat-trick moves trust and form")
	assert(c.resume("player") and c.trust==41 and c.form>7.3)
	# The talk about more minutes now depends on real form.
	Pathway.talk(c,true)
	assert(c.trust==44)
	# A poor match costs something, but not much.
	c.fitness = 100
	var trust = c.trust
	var form = c.form
	a.start_game("player",false,Academy.fixture(c))
	a.game.set_physics_process(false)
	a.game.stats[9].passes = 20
	a.game.stats[9].completed = 6
	a.game.stats[9].losses = 9
	a.game.away = 3
	a.game.performance(9)
	a.game.finished.emit(0,3,0,0)
	a.leave()
	assert(c.form<form and c.trust in [trust-1,trust])
	# Youth cups count as matches on the way.
	var before = Academy.apps(Academy.record(c))
	for i in 4:
		c.fitness = 100
		c.squad()[9].erase("hurt")
		if Youth.due(c).any(func(f): return not f.has("country")):
			play(a,Youth.due(c).filter(func(f): return not f.has("country"))[0],1,2,1)
			break
		play(a,Academy.fixture(c),1,2,1)
	assert(Academy.record(c).get("cup_apps",0)>=1 and Academy.apps(Academy.record(c))>before)
	# Only matches, merit and trust are missing at first. Then the offer lies on the table once.
	var guard = 0
	while not Academy.ready(c) and guard<8:
		c.fitness = 100
		c.squad()[9].erase("hurt")
		play(a,Academy.fixture(c),1,2,0)
		guard += 1
	assert(Academy.ready(c) and a.page=="academy_sub" and Academy.missing(c)=="")
	a.hub()
	play(a,Academy.fixture(c),0,1,0)
	assert(a.page=="hub","The contract is shown once, later it waits in the menu")
	# A goal against the first team is enough, whatever the numbers say.
	c = begin(a)
	for i in 3: c.simulate([2,0,1,0])
	c.trust = 20
	assert(Academy.trial_available(c) and not Academy.ready(c))
	play(a,Academy.trial_fixture(c),1,1,1)
	assert(Academy.stood_out(c) and Academy.ready(c) and a.page=="academy_sub")
	a.academy_ui.accept(a,1)
	assert(not Academy.active(c) and c.trust>=55 and c.years==1)
	# A good trial without a goal helps, but does not open the door alone.
	c = begin(a)
	for i in 3: c.simulate([2,0,1,0])
	c.trust = 20
	a.start_game("player",false,Academy.trial_fixture(c))
	a.game.set_physics_process(false)
	a.game.stats[9].completed = 8
	a.game.stats[9].passes = 9
	a.game.performance(9)
	a.game.finished.emit(0,1,0,0)
	assert(c.trust==27 and not Academy.ready(c))
	a.leave()
	# A career from before gets what its matches were worth, once.
	c = begin(a)
	for i in 4: c.simulate([3,1,3,0])
	var r = Academy.record(c)
	c.trust = 43
	c.form = 6.5
	r.erase("fair")
	for g in r.history:
		g.erase("trust")
		g.erase("rating")
	c._save()
	assert(c.resume("player") and c.trust==59 and c.form>8.3,"trust %d form %.2f"%[c.trust,c.form])
	c._save()
	assert(c.resume("player") and c.trust==59)
	r = Academy.record(c)
	r.trials = {c.season:{"passed":true,"trust":7,"passes":6,"stops":0,"goals":1,"assists":0,"week":4,"club":c.club}}
	assert(Academy.ready(c),"A goal in an earlier trial of the season counts as well")
	a.academy_ui.show(a)
	a.academy_ui.trial(a)
	a.queue_free()
	await process_frame
	print("Promotion: trust and form follow the rating, talks, youth cups, the offer on the table, a goal in the trial and older careers passed")
	quit()
