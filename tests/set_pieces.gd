extends SceneTree
const DT := 1.0/60
var g

func _initialize():
	run.call_deferred()

func fresh(kind := "quick"):
	if g: g.queue_free()
	g = preload("res://game/match.gd").new()
	g.configure(kind,78,0)
	root.add_child(g)
	g.set_physics_process(false)
	g.box.set_process(false)
	g.delay = 0
	g.restart = -1
	return g.sets

func steps(seconds: float, until := Callable()) -> float:
	var t := 0.0
	while t < seconds:
		g._physics_process(DT)
		t += DT
		if until.is_valid() and until.call(): break
	return t

func press(action: String, seconds: float):
	Input.action_press(action)
	await physics_frame
	steps(seconds)
	Input.action_release(action)
	await physics_frame
	steps(DT)

func run():
	preload("res://game/controls.gd").install()
	seed(12)
	_choice()
	await _free_kick()
	_ballistics()
	await _corner()
	await _penalty()
	await _simple()
	_restarts()
	await _career()
	await _drill()
	print("Set pieces: wall, aim, bend, run-up, block, corners, penalties, takers, drill passed")
	quit()

# Which fouls lead to what.
func _choice():
	var s = fresh()
	assert(s.fits(0,Vector3(29,0,5)) == "free" and s.fits(1,Vector3(-29,0,5)) == "free")
	assert(s.fits(0,Vector3(-29,0,5)) == "" and s.fits(0,Vector3(5,0,0)) == "")
	assert(s.fits(0,Vector3(30,0,27)) == "wide" and s.fits(0,Vector3(40,0,0),false,true) == "penalty")
	assert(s.fits(0,Vector3(51,0,33),true) == "corner")
	# The specialists take them.
	g.attributes[6].finishing = 97.0
	g.attributes[6].control = 97.0
	g.attributes[7].passing = 98.0
	assert(s.choose_taker(0,"penalty") == 6 and s.choose_taker(0,"corner") == 7)
	g.stats[6].reds = 1
	assert(s.choose_taker(0,"penalty") != 6)

func _free_kick():
	var s = fresh()
	s.begin("free",0,Vector3(29,0,5))
	steps(1.2)
	assert(s.human() and g.controlled == s.taker and g.possession == s.taker)
	assert(s.wall.size() in [3,4,5])
	# The wall stands the right distance away, on the line to the near post.
	for i in s.wall:
		assert(absf(g.spot(i).distance_to(s.at)-s.DISTANCE) < .9)
	for i in range(11,22): assert(g.spot(i).distance_to(s.at) > 8.6)
	assert(signf(g.spot(11).z) == -1.0,"The goalkeeper covers the far side")
	assert(g.minute < .2,"The clock rests while it is prepared")
	assert(not s.view.is_empty() and g.view.position.x < s.at.x)
	# The stick moves the aim and the bend keys bend it.
	var before: Vector3 = s.reticle
	await press("right",.4)
	assert(s.reticle.z > before.z+.5)
	await press("up",.3)
	assert(s.reticle.y > before.y+.3)
	await press("skill",.4)
	assert(s.bend > .3)
	assert(s.preview().size() > 20)
	s.reticle = Vector3(52.5,2.0,-2.4)
	s.bend = .5
	await press("shoot",.45)
	assert(s.run >= 0 and s.power > .3 and s.power < .6)
	# The taker runs up and the foot arrives at the ball.
	var shots: int = g.shots[0]
	steps(2.5,func(): return s.kind == "")
	assert(g.shots[0] == shots+1 and g.shot_kind == "free kick" and g.last_shot == s.taker)
	var gap: float = g.spot(s.taker).distance_to(s.at)
	assert(gap > .2 and gap < .75,"Foot meets the ball, %.2f m away"%gap)
	assert(absf(g.spin) > .05)
	steps(6)
	assert(s.live <= 0 and s.wall.is_empty())
	for p in g.players: assert(is_zero_approx(p.position.y) or p.position.y < .01)
	# Straight at the wall it is stopped.
	var stopped := 0
	for n in 12:
		s = fresh()
		var hit := [false]
		g.moment.connect(func(kind,_i): if kind == "wall": hit[0] = true)
		s.begin("free",0,Vector3(29,0,5))
		steps(1.0)
		s.reticle = s.places[s.wall[1]]+(s.places[s.wall[1]]-s.at)*1.5
		s.reticle = Vector3(52.5,.5,s.at.z+(s.places[s.wall[1]].z-s.at.z)*(52.5-s.at.x)/(s.places[s.wall[1]].x-s.at.x))
		s.power = .6
		s._go({"what":"shot"})
		steps(3.0,func(): return hit[0])
		stopped += int(hit[0])
	assert(stopped >= 7,"%d of 12 low shots hit the wall"%stopped)
	# The computer takes its own.
	s = fresh()
	s.begin("free",1,Vector3(-28,0,-6))
	var before_shots: int = g.shots[1]
	steps(8,func(): return s.kind == "")
	assert(s.kind == "" and (g.shots[1] == before_shots+1 or g.passes[1] >= 1))

# The line on the screen is the way the ball goes.
func _ballistics():
	var s = fresh()
	for n in 30:
		var from := Vector3(randf_range(22,34),.11,randf_range(-12,12))
		var target := Vector3(52.5,randf_range(.4,2.3),randf_range(-3.3,3.3))
		var curl := randf_range(-.3,.3)
		var dip := 4.6 if n%3 == 0 else 0.0
		var v: Vector3 = s.solve(from,target,randf_range(25 if dip > 0 else 20,31),curl,dip)
		var path: PackedVector3Array = s.trace(from,v,curl,dip,2.5)
		var near := INF
		for p in path: near = minf(near,p.distance_to(target))
		assert(near < .5,"Aimed within %.2f m"%near)
	# The real ball follows it.
	g.controlled = -1
	for i in 22: g.players[i].position = Vector3(-40,0,i*2-20)
	var from := Vector3(28,.11,0)
	var v: Vector3 = s.solve(from,Vector3(52.5,1.6,2.5),25,.25,0.0)
	var path: PackedVector3Array = s.trace(from,v,.25,0.0,1.0)
	g.ball.position = from
	g.possession = 5
	g.release(5,v)
	g.spin = .25
	g.shot_age = 0
	for n in 40: g.move_ball(DT)
	assert(g.ball.position.distance_to(path[40]) < .25,"Ball %s, line %s"%[g.ball.position,path[40]])

func _corner():
	var s = fresh()
	s.begin("corner",0,Vector3(52.1,0,33.6))
	steps(1.6)
	assert(s.human() and s.zones.size() == 5 and s.marks.size() >= 4)
	var box := 0
	for i in range(1,11): if g.spot(i).x > 36 and absf(g.spot(i).z) < 20: box += 1
	assert(box >= 5)
	assert(g.spot(11).x > 50)
	var spot: Vector3 = s.reticle
	await press("up",.4)
	assert(s.reticle.distance_to(spot) > 1.5)
	await press("lob",.1)
	var passes: int = g.passes[0]
	steps(2.5,func(): return s.kind == "")
	assert(g.passes[0] == passes+1 and g.lofted and s.live > 0)
	assert(g.flagged.is_empty(),"No offside from a corner")
	# The runners attack the ball.
	steps(1.0)
	var closest := INF
	for i in s.zones: closest = minf(closest,g.spot(i).distance_to(g.landing))
	assert(closest < 4.5)
	steps(6)
	assert(s.live <= 0)
	# Many corners: some are headed at goal, few go in, and everybody has a part.
	var seen := {}
	for n in 30:
		# The same dice every time: goalkeepers get to about one corner in ten.
		seed(1000+n)
		s = fresh()
		g.flair.seed = 1000+n
		# Dead ball decisions and aerial contests have their own generators.
		s.rng.seed = 1000+n
		g.air.rng.seed = 1000+n
		g.moment.connect(func(kind,_i): seen[kind] = seen.get(kind,0)+1)
		s.begin("corner",n%2,Vector3(52.1 if n%2 == 0 else -52.1,0,33.6))
		steps(1.0)
		if n%2 == 0: s._decide()
		steps(9,func(): return s.kind == "" and s.live <= 0)
	assert(seen.get("clear",0) >= 5 and seen.get("shot",0) >= 3 and seen.get("claim",0)+seen.get("punch",0) >= 1,str(seen))
	assert(seen.get("goal",0) <= 8,str(seen))

func _penalty():
	var goals := 0
	for n in 20:
		var s = fresh()
		s.begin("penalty",0,Vector3(41.5,0,0))
		steps(.8)
		assert(s.human() and s.wall.is_empty())
		for i in 22: if i != s.taker and i != 11 and i != 0: assert(g.spot(i).x < 36.5,"Everyone else waits outside")
		s.reticle = Vector3(52.5,.8,2.5*(1 if n%2 else -1))
		s.power = .6
		s._go({"what":"shot"})
		steps(2.0,func(): return s.kind == "")
		assert(g.shot_kind == "penalty" and g.stats[s.taker].pens == 1)
		var who: int = s.taker
		steps(1.6,func(): return g.home > 0)
		goals += g.home
		assert(g.stats[who].pen_goals == g.home)
	assert(goals in range(10,20),"%d of 20 penalties"%goals)
	await process_frame

# A foul in range starts one, and the player who was brought down need not take it.
func _simple():
	# Earlier key presses must not count as new ones.
	await process_frame
	await physics_frame
	var s = fresh()
	g.players[8].position = Vector3(30,0,3)
	g.give(8,g.spot(8))
	g.award_foul(15)
	assert(s.kind == "free" and g.delay > 0)
	steps(2.0,func(): return g.possession == s.taker and g.delay <= 0)
	assert(s.taker != 8 or s.choose_taker(0,"free") == 8)
	s = fresh()
	g.players[9].position = Vector3(44,0,3)
	g.give(9,g.spot(9))
	g.award_foul(13)
	assert(s.kind == "penalty")
	# The last man goes off, a challenge with cover behind it is only a foul.
	for cover in [true,false]:
		s = fresh()
		for i in range(12,22): g.players[i].position = Vector3(-10,0,i*2-34)
		g.players[13].position = Vector3(27,0,1)
		if cover: g.players[14].position = Vector3(40,0,3)
		g.players[9].position = Vector3(28,0,0)
		g.give(9,g.spot(9))
		g.velocity[9] = Vector3(6,0,0)
		g.award_foul(13)
		assert(g.stats[13].reds == int(not cover) and s.kind == "free")
	# With the time up a free kick in front of the goal may still be taken, but no second one.
	s = fresh()
	s.begin("free",0,Vector3(29,0,5))
	steps(1.0)
	g.whistle.at_once()
	g.minute = 45
	steps(.5)
	assert(not g.second_half and s.kind == "free")
	assert(not g.whistle.grants("corner",1,Vector3(-52,0,30)))
	# When the last attack belonged to the others, half-time comes and forgets it.
	s = fresh()
	s.begin("free",0,Vector3(29,0,5))
	steps(1.0)
	g.whistle.at_once()
	g.whistle.last = {"team":1,"age":0.0,"calm":0.0,"chances":0,"near":false}
	g.minute = 45
	steps(3.0)
	assert(g.second_half and s.kind == "" and s.view.is_empty())
	# Short: somebody gets it to feet.
	s = fresh()
	s.begin("corner",0,Vector3(52.1,0,-33.6))
	steps(1.0)
	await press("pass_ball",.05)
	steps(1.0,func(): return s.kind == "")
	assert(s.kind == "" and g.passes[0] == 1 and not g.lofted,"kind %s passes %d lofted %s run %.2f"%[s.kind,g.passes[0],g.lofted,s.run])

# Nothing is left over when a half ends or a goal is scored in the middle of one.
func _restarts():
	var s = fresh()
	s.begin("free",0,Vector3(29,0,5))
	steps(1.0)
	s.reticle = Vector3(52.5,2.3,-2.5)
	s.power = .5
	s._go({"what":"shot"})
	steps(1.6)
	g.stop_play("GOAL!",1)
	steps(1.2)
	for i in s.wall: assert(g.players[i].position.y < .01,"The wall lands again")
	steps(3)
	assert(s.kind == "" and s.live <= 0)

func _career():
	var c = preload("res://career/career.gd").new()
	c.background = true
	c.begin("player",0,3,false)
	var Duties = preload("res://career/duties.gd")
	var p = c.squad()[9]
	c.trust = 80
	for key in ["finishing","passing","control"]: p[key] = 40
	assert(not Duties.mine(c,"penalty"))
	assert(not Duties.ask(c,"penalty") and Duties.spoken(c))
	for key in ["finishing","passing","control"]: p[key] = 99
	assert(Duties.mine(c,"free"),"The best foot gets it without asking")
	var rival = Duties.best(c.Medical.arranged(c,c.club_id).slice(1,11),"free",p.id)
	for key in ["finishing","passing","control"]: p[key] = int(Duties.skill(rival,"free"))-6
	assert(not Duties.mine(c,"free"))
	p.erase("talk_round")
	c.trust = 100
	assert(Duties.ask(c,"free") and Duties.mine(c,"free"))
	assert(Duties.order(c).free == p.id and Duties.order(c).penalty != p.id)
	# In the match the ids become players, and the created one waits otherwise.
	var s = fresh("player")
	g.lineup = c.match_squads().duplicate(true)
	s.assign(Duties.order(c),p.id)
	assert(g.lineup[s.choose_taker(0,"free")].id == p.id)
	assert(g.lineup[s.choose_taker(0,"penalty")].id != p.id)
	# While somebody else takes it, the player of a career finds space and calls.
	g.mode = "player"
	g.controlled = 9
	s.begin("corner",0,Vector3(52.1,0,33.6))
	steps(.6)
	if s.taker != 9:
		assert(s._free_star() == 9 and s.watching and not s.view.is_empty())
		g.players[9].position = Vector3(38,0,0)
		await press("right",.5)
		assert(g.spot(9).x > 39.5,"%s"%g.spot(9))
		await press("pass_ball",.05)
		steps(6,func(): return s.kind == "")
		assert(s.kind == "")
	# Two misses in a row cost the penalties, goals from free kicks are counted.
	p.duties = {"penalty":{"club":c.kit_id(c.club_id),"on":true}}
	var rows := []
	for i in 22: rows.append({"pens":0,"pen_goals":0,"free_goals":0})
	rows[9].pens = 1
	Duties.settle(c,rows)
	assert(Duties.mine(c,"penalty"))
	Duties.settle(c,rows)
	assert(not Duties.mine(c,"penalty") and p.pens == 2)
	rows[9] = {"pens":0,"pen_goals":0,"free_goals":1}
	Duties.settle(c,rows)
	assert(p.free_goals == 1 and "free kick" in p.journal[0])
	# Rows of older versions have none of the new numbers.
	Duties.settle(c,range(22).map(func(_i): return {"goals":1}))
	# A manager chooses.
	var m = preload("res://career/career.gd").new()
	m.background = true
	m.begin("manager",0,3,false)
	var choice: int = m.Medical.arranged(m,m.club_id)[4].id
	m.Legacy.ready(m)["takers"] = {"corner":choice}
	assert(Duties.order(m).corner == choice and m.Legacy.valid(m.legacy))

func _drill():
	g.queue_free()
	g = null
	var app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.home.training(app)
	assert(app.page == "training")
	for kind in ["penalty","free","corner"]:
		app.start_game("practice "+kind)
		g = app.game
		g.set_physics_process(false)
		assert(app.drill and g.job == kind and g.lineup.size() == 22)
		var t := 0.0
		while not g.over and t < 160:
			if g.sets.kind != "" and g.sets.age > .8 and g.sets.run < 0:
				g.sets.power = .55
				g.sets._go({"what":"cross" if kind == "corner" else "shot"})
			g._physics_process(DT)
			t += DT
		assert(g.over and g.attempt == 8,"%s %d after %.0f s"%[kind,g.attempt,t])
		await process_frame
		assert(app.page == "practice_results")
	app.leave()
	app.queue_free()
	g = null
	await process_frame
