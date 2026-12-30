extends SceneTree
# What a match rating is made of, for every position, played and simulated; the season target; the pages that show it.
const Marks = preload("res://career/marks.gd")
const Dev = preload("res://career/development.gd")
const Jobs = preload("res://career/challenge.gd")
const FIELD := ["ST","LW","RW","AM","CM","DM","LB","RB","CB"]
func _initialize(): call_deferred("run")

func row(more := {}) -> Dictionary:
	var r := {"goals":0,"assists":0,"shots":0,"on_target":0,"xg":0.0,"xa":0.0,"chances":0,"passes":0,"completed":0,"dribbles":0,"tackles":0,"interceptions":0,"aerials":0,"losses":0,"own_goals":0,"fouls":0,"yellows":0,"reds":0}
	r.merge(Marks.FRESH)
	r.merge(more,true)
	return r

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	_rules()
	_passes()
	_simulated()
	await _match()
	print("Marks: positions, passes that count, simulated matches, season targets, growth, live rating and report passed")
	quit()

func _rules():
	var maker := row({"passes":22,"completed":18,"progress":7,"box":4,"longs":3,"longs_ok":2,"throughs":3,"throughs_ok":2,"chances":4,"xa":.7})
	# A playmaker without a goal or an assist has had a very good match, and more than a striker who did the same.
	var value := Marks.rating(maker,"AM",1)
	assert(value >= 7.2 and value <= 8.2,str(value))
	assert(value > Marks.rating(maker,"ST",1)+.15)
	assert(Marks.rating(maker,"AM",1) > Marks.rating(row({"goals":1,"shots":1,"on_target":1,"xg":.3}),"AM",1))
	# A centre-back lives from duels and a clean sheet, and pays for goals against.
	var wall := row({"tackles":4,"interceptions":4,"blocks":1,"aerials":3,"passes":16,"completed":15})
	assert(Marks.rating(wall,"CB",0) > 7.6 and Marks.rating(wall,"CB",0) > Marks.rating(wall,"CB",3)+.8 and Marks.rating(wall,"CB",0) > Marks.rating(wall,"ST",0)+.7)
	for position in FIELD:
		var quiet := Marks.rating(row({"passes":10,"completed":9}),position,1)
		assert(quiet > 5.7 and quiet < 6.6,position+str(quiet))
		assert(Marks.rating(row({"goals":3,"shots":4,"on_target":4,"xg":1.2}),position,1) > 8.9,position)
		assert(Marks.rating(row({"assists":1,"chances":1,"xa":.3}),position,1) > quiet+.6,position)
		for key in ["crosses_ok","longs_ok","throughs_ok","box","progress","openers","chances","tackles","interceptions","dribbles"]:
			assert(Marks.rating(row({key:2}),position,1) > Marks.rating(row(),position,1),position+" "+key)
		assert(Marks.rating(row({"reds":1,"fouls":1}),position,1) < 5.4 and Marks.rating(row({"losses":5,"passes":12,"completed":5}),position,1) < 5.7)
	# The parts add up to the rating. Difficult passes that fail cost less than easy ones.
	var sum: float = Marks.ROLES.AM[6]+Marks.parts(maker,"AM",1).reduce(func(z,p): return z+p[2],0.0)
	assert(absf(sum-value) < .001)
	assert(Marks.rating(row({"passes":8,"completed":4,"crosses":4}),"RW",1) > Marks.rating(row({"passes":8,"completed":4}),"RW",1))
	# Growth: half a goal at most, nothing for nothing.
	assert(Marks.craft(row(),"AM") == 0.0 and Marks.craft(maker,"AM") > .04 and Marks.craft(maker,"AM") < .15 and Marks.craft(wall,"CB") > .05)
	assert(Dev.lesson(90,0,0,value,Marks.craft(maker,"AM")) > Dev.lesson(90,0,0,6.5)*1.8)
	# Match goals of all kinds can be counted.
	for position in Jobs.JOBS:
		for turn in 4:
			var r := row({"minutes":90,"saves":0}); Jobs.start(r,position,turn)
			assert(Jobs.count(r) == 0 and preload("res://ui/challenge.gd").TITLES.has(r.challenge.key),r.challenge.key)
			for key in ["crosses_ok","longs_ok","throughs_ok","progress","box","chances","tackles","dribbles","on_target"]: r[key] = 5
			assert(Jobs.count(r) >= r.challenge.target)

func _passes():
	var ahead := Vector3.RIGHT
	var ball := func(at: Vector3, far: float, more := {}) -> Dictionary: return {"by":9,"at":at,"far":far,"cross":false,"through":false,"thrown":false}.merged(more,true)
	var r := row()
	Marks.delivered(r,ball.call(Vector3(0,0,0),12.0),Vector3(12,0,3),ahead); assert(r.progress == 1 and r.longs_ok == 0 and r.box == 0)
	Marks.delivered(r,ball.call(Vector3(12,0,0),12.0),Vector3(4,0,3),ahead); assert(r.progress == 1)
	Marks.delivered(r,ball.call(Vector3(-20,0,0),34.0),Vector3(12,0,20),ahead); assert(r.longs_ok == 1 and r.progress == 2)
	Marks.delivered(r,ball.call(Vector3(28,0,0),13.0,{"through":true}),Vector3(41,0,5),ahead); assert(r.throughs_ok == 1 and r.box == 1)
	Marks.delivered(r,ball.call(Vector3(40,0,28),28.0,{"cross":true}),Vector3(43,0,2),ahead); assert(r.crosses_ok == 1 and r.longs_ok == 1 and r.box == 1)
	var before := r.duplicate()
	Marks.delivered(r,ball.call(Vector3(0,0,33),14.0,{"thrown":true}),Vector3(14,0,20),ahead); assert(r == before)
	# To the left it is the same.
	Marks.delivered(r,ball.call(Vector3(-28,0,0),13.0),Vector3(-41,0,0),-ahead); assert(r.box == 2)

func _simulated():
	for position in FIELD:
		var all := []
		for i in 400: all.append(Marks.simulated(i,position,72,72.0,90,0,0,[1,2,0][i%3],[1,0,2][i%3]).rating)
		var mean: float = all.reduce(func(z,v): return z+v,0.0)/400
		assert(mean > 6.1 and mean < 7.1,position+" %.2f"%mean)
		assert(all.max() > 6.9 and all.min() > 4.5,position+str(all.max()))
	assert(Marks.simulated(5,"AM",72,72.0,90,0,0,1,1) == Marks.simulated(5,"AM",72,72.0,90,0,0,1,1))
	var good := 0.0; var poor := 0.0
	for i in 300:
		good += Marks.simulated(i,"CM",84,72.0,90,0,0,1,1).rating; poor += Marks.simulated(i,"CM",60,72.0,90,0,0,1,1).rating
	assert(good > poor+60)

func _match():
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	var c = a.career
	c.use_new_slot("player")
	c.begin("player",a.selection.U.ids.find("en.1"),9)
	c.set_origin(2,"Right","England","AM",24,80)
	c.trust = 90
	# Simulated rounds: the same rating in the table of the season and for the player, and the work is counted.
	for i in 6: c.simulate()
	var w: Dictionary = Marks.work(c)
	assert(w.apps >= 5 and w.completed > 30 and w.progress > 3,str(w))
	var line = c.legacy.current[c.squad()[9].id]
	assert(line.apps >= 5 and line.total_rating/line.apps > 5.5)
	# Another way to the season target.
	var aims: Array = c.aims()
	assert(aims.size() == 2 and aims[1][0] == "chances created" and aims[1][1] == w.chances,str(aims))
	assert(not c.target_met)
	c.squad()[9].work.chances = aims[1][2]
	var skill: float = c.skill
	c._check_objective()
	assert(c.target_met and c.skill > skill)
	c._save(); c.resume("player")
	assert(Marks.work(c).chances == aims[1][2])
	# In a match: the rating stands on the name plate and says why it moves.
	a.start_game("player",false)
	if a.page != "match": a.hud()
	var g = a.game
	for i in 12: await physics_frame
	var live = a.canvas.get_children().filter(func(n): return n.get_script() == preload("res://ui/live_mark.gd"))
	assert(live.size() == 1)
	live[0].look(g)
	var r: Dictionary = g.stats[9]
	r.chances += 1; r.xa += .2
	g.performance(9)
	live[0].look(g)
	assert(live[0].note == "CHANCE CREATED" and live[0].gain > .15,live[0].note)
	r.losses += 2; g.performance(9); live[0].look(g)
	assert(live[0].note == "BALL LOST" and live[0].gain < 0)
	# A real pass on the pitch is counted.
	var from: int = r.progress
	g.kickoff(0); g.open_play()
	for i in 22: g.players[i].position = Vector3(-40+i,0,30)
	g.players[9].position = Vector3(5,0,0); g.players[8].position = Vector3(20,0,0); g.give(9,Vector3(5.4,0,0))
	g.pass_to(9,8,false)
	assert(g.shipped.by == 9 and g.shipped.far > 10)
	g.give(8,Vector3(20,0,0))
	assert(r.progress == from+1 and g.previous == 9)
	g.pass_to(8,10,false); g.players[10].position = Vector3(40,0,0); g.give(10,Vector3(40,0,0))
	assert(g.builder == 9)
	var openers: int = r.openers
	g.count_shot(10,12.0,.2,"standard")
	assert(r.openers == openers+1 and g.stats[8].chances == 1)
	# The report opens with the own match, and every tab works.
	g.over = true
	a.result(1,0,0,0)
	a.show_stats()
	assert(a.page == "report" and a.first.accessibility_name.to_upper().contains("MY MATCH"),a.first.accessibility_name)
	a.reports.panel(a,1)
	a.reports.timeline(a)
	a.queue_free()
	await process_frame
