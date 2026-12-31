extends SceneTree
# Playable drills: rules and medals, every drill from start to end, the squad table, sessions of a week and the pages.
const Career = preload("res://career/career.gd")
const Drills = preload("res://career/drills.gd")
const Week = preload("res://career/week.gd")
const Story = preload("res://career/story.gd")
const U = preload("res://career/universe.gd")
const DT = 1.0/60

func _initialize():
	call_deferred("run")

func begin(league := "en.1", age := 22, rating := 80, stage := 2, position := "ST"):
	var c = Career.new()
	c.use_new_slot("player")
	c.begin("player",U.ids.find(league),6,false)
	c.set_origin(stage,"Right","England",position,age,rating)
	Story.of(c)
	c.Legacy.ready(c).launch = 99
	return c

func run():
	preload("res://game/controls.gd").install()
	_rules()
	_people()
	for kind in Drills.GAMES: if kind not in Drills.HANDS: _whole(kind)	# keeper_drills.gd has the others
	_events()
	_week()
	await _pages()
	print("Drills: medals, squad table, bibs, nine drills played to the end, sessions of a week with three tries, results and pages passed")
	quit()

func _rules():
	assert(Drills.ORDER.size()+Drills.HANDS.size()==Drills.LIST.size() and Drills.GAMES.keys().all(func(k): return (k in Drills.ORDER)!=(k in Drills.HANDS)))
	assert(Drills.ORDER_HANDS.all(func(k): return k in Drills.HANDS or k in ["pace","stamina"]))
	for kind in Drills.ORDER+Drills.HANDS:
		var need = Drills.LIST[kind][4]
		for i in 3: assert(Drills.medal(kind,need[i])==i+1)
		assert(Drills.medal(kind,999.0 if Drills.quick(kind) else 0.0)==0 and Drills.next(kind,need[2])=="" and need[0]!=need[2])
	assert(Drills.better("control",18,20) and Drills.better("pace",18,17) and Drills.words("control",18.44)=="18.4 s" and Drills.words("pace",12)=="12 lights")
	var c = begin()
	c.Skills.of(c)
	c.squad()[9].xp.have = 0.0
	assert(Drills.best(c,"pace").is_empty() and Drills.place(c,"pace")==0 and not c.squad()[9].has("marks"),"Looking changes nothing")
	var a = Drills.record(c,"pace",13)
	assert(a.best and a.medal==2 and a.xp==12 and c.squad()[9].xp.have>0)
	var b = Drills.record(c,"pace",12)
	assert(not b.best and b.xp==0 and Drills.best(c,"pace").best==13 and Drills.best(c,"pace").visits==2 and Drills.best(c,"pace").medal==2)
	assert(Drills.record(c,"control",19.0).medal==3 and not Drills.record(c,"control",25.0).best and Drills.best(c,"control").best==19.0)
	for kind in Drills.ORDER:
		var rows = Drills.table(c,kind)
		assert(rows.size()>10 and rows.filter(func(r): return r.has("you")).size()==int(kind in ["pace","control"]) and str(rows.map(func(r): return r.mark))==str(Drills.table(c,kind).map(func(r): return r.mark)))
		for i in range(1,rows.size()): assert(not Drills.better(kind,rows[i].mark,rows[i-1].mark))
		assert(rows.all(func(r): return r.mark>=0 and (kind not in ["free","penalty","corner","crossing"] or r.mark<=8)))
	assert(Drills.place(c,"control")>=1)
	# Everything survives saving, and the list starts again with a new season.
	c._save()
	assert(c.resume("player") and Drills.best(c,"control").best==19.0)
	c.season += 1
	assert(Drills.place(c,"control")==0 and Drills.record(c,"control",24.0).best==false and Drills.place(c,"control")>0)
	c.season -= 1
	var full = {}
	for kind in Drills.ORDER: full = Drills.record(c,kind,15.0 if Drills.quick(kind) else 200.0)
	assert(Drills.golds(c)==Drills.ORDER.size() and c.squad()[9].marks.has("full") and c.Inbox.rows(c).any(func(m): return m.title=="Gold in every drill"))
	assert(not Drills.record(c,"pace",30).has("full"))

func _people():
	for league in ["en.1","tr.1","en.4"]:
		var c = begin(league)
		for kind in Drills.GAMES:
			var g = Drills.GAMES[kind].new()
			var list = Drills.people(c.squad(),g.crew)
			assert(list.size()==22 and list[9].id==c.squad()[9].id)
			var ids = g.crew.map(func(i): return list[i].id)
			for id in ids: assert(ids.count(id)==1,"%s twice"%kind)
			if 11 in g.crew: assert(list[11].position=="GK" and list[11].id!=list[0].id)
			# The roster probe never enters the tree, so commentary has no children yet.
			for part in [g.view,g.cursor,g.spot_ring,g.audio,g.box.voice,g.box.spare,g.box.aside,g.box]: part.free()
			g.free()
	for hex in ["ff7a1f","ffffff","101010","1751ff","d8f02a","de1032"]:
		var kit = {"shirt":Color(hex),"trim":Color.WHITE,"shorts":Color.WHITE,"socks":Color.WHITE,"pattern":"clean","club":40}
		assert(preload("res://game/kits.gd").distance(kit.shirt,Drills.bib(kit).shirt)>.6)

func _game(kind: String):
	var g = Drills.GAMES[kind].new()
	g.configure("player",78,0)
	for i in 22: g.lineup.append({"id":i,"name":"Player %d"%i,"position":"GK" if i%11==0 else "CM","rating":76,"pace":76,"passing":78,"finishing":78,"defending":76,"control":78,"stamina":78,"fitness":100,"number":i%11+1,"skin":0,"hair":0,"boots":0})
	root.add_child(g)
	g.set_physics_process(false)
	seed(12)
	g.flair.seed = 8
	return g

func _steer(v: Vector3, sprint := false):
	for id in ["left","right","up","down","sprint"]: Input.action_release(id)
	if sprint: Input.action_press("sprint")
	if v.length()<.05: return
	v = v.normalized()
	Input.action_press("right" if v.x>0 else "left",absf(v.x))
	Input.action_press("down" if v.z>0 else "up",absf(v.z))

## Somebody who has understood the drill and is not in a hurry.
func _play(g):
	var mine: bool = g.possession==9
	match g.kind:
		"finishing":
			_steer(Vector3(.2,0,signf(g.lit[1])) if mine else Vector3.ZERO)
			if mine and g.hold>.3: g.shoot(9)
		"passing":
			_steer(g.spot(g.lit)-g.spot(9) if mine else Vector3.ZERO)
			if mine and g.hold>.4 and (g.lane_open(9,g.spot(g.lit)) or g.hold>1.5): g.pass_to(9,g.lit,false)
		"heading":
			_steer(Vector3(.2,0,signf(g.lit[1])) if mine or g.target==9 and g.ball.position.distance_to(g.spot(9))<4 else Vector3.ZERO)
			if g.target==9: Input.action_press("shoot")
			else: Input.action_release("shoot")
			if mine and g.hold>.2: g.shoot(9)
		"control":
			var to: Vector3 = (g._at(g.gate) if g.gate<g.GATES.size() else Vector3(51,0,0))-g.ground()
			if g.gate<g.GATES.size() and to.x>.1 and absf(to.z)>1: to.x = maxf(.1,to.x-1.2)
			elif g.gate<g.GATES.size() and to.x<=.1: to.x -= 3
			_steer(to if mine else g.ground()-g.spot(9))
			if g.gate>=g.GATES.size() and mine and g.spot(9).x>40: g.shoot(9)
		"pace": _steer(g.gear.lamps[g.lit].at-g.spot(9),true)
		"defending": _steer(g.ground()+(g.velocity[g.possession]*.2 if g.possession>=0 else Vector3.ZERO)-g.spot(9),g.ground().distance_to(g.spot(9))>4)
		"stamina":
			var way: float = g.line-g.spot(9).x
			_steer(Vector3.ZERO if g.there else Vector3(way,0,0),(absf(way)-.4)/maxf(.05,g.left)>5.4)
		"shape":
			var to_place: Vector3 = g._place(9)-g.spot(9)
			_steer(to_place if to_place.length()>1.0 else Vector3.ZERO,to_place.length()>5)
		"flair":
			# At him, the move from the right distance, and past him on the side that is free.
			var man: Vector3 = g.spot(14)-g.spot(9)
			_steer((Vector3(1,0,0) if man.x<0 or g.played and absf(man.z)>.8 else Vector3(1,0,-.9*signf(man.z+.01)) if g.played else Vector3(1,0,man.z*.2)) if mine else g.ground()-g.spot(9),g.played and man.x<1)
			if mine and not g.played and g.timing()==1.0 and g.skill_rest<=0: g.tricks.favourite(9,0)
		"attack":
			_steer(Vector3(52,0,0)-g.spot(9) if mine else Vector3.ZERO)
			if mine and g.spot(9).distance_to(Vector3(52.5,0,0))<16: g.shoot(9)

func _whole(kind: String):
	var g = _game(kind)
	var done = []
	g.session_complete.connect(func(first,_scored): done.append(first))
	assert(g.players.filter(func(p): return p.visible).size() in range(1,g.crew.size()+1))
	for i in 30: g._physics_process(DT)
	assert(g.phase=="ready" and g.clock==0,"Nothing happens before the start")
	g.open_play()
	var t = 0.0
	var most = 0.0
	while done.is_empty() and t<150:
		if g.phase=="live": _play(g)
		else: _steer(Vector3.ZERO)
		g._physics_process(DT)
		t += DT
		most = maxf(most,g.mark)
		if int(t*60)%30==0:
			for i in g.crew:
				var at = g.spot(i)
				assert(is_finite(at.x) and absf(at.x)<=60 and absf(at.z)<=40)
			assert(is_finite(g.ball.position.x) and g.minute<=11)
	_steer(Vector3.ZERO)
	Input.action_release("shoot")
	assert(done.size()==1 and g.over,kind+" does not end")
	assert(g.facts.size()==3 and g.mark>0,kind)
	if g.attempts: assert(g.tries.size()==g.attempts)
	if g.limit: assert(is_equal_approx(g.clock,g.limit))
	if kind=="control": assert(g.gate==g.GATES.size() and g.mark<40)
	if kind=="passing": assert(g.found>=1)
	if kind=="flair": assert(g.perfect>=5 and g.right>=6,"%s"%[g.facts])
	if kind=="pace": assert(g.mark>=11)
	if kind=="stamina": assert(g.mark>=11 and g.late==2 or g.runs==g.MOST)
	print("  ",kind,"  ",Drills.words(kind,g.mark),"  ",Drills.MEDALS[Drills.medal(kind,g.mark)],"  ",g.facts)
	g.free()

## What single things are worth.
func _events():
	var g = _game("finishing")
	g.phase = "live"
	g.last_touch = 9
	g.quick = true
	g.ball.position = Vector3(52.8,.5,g.lit[1]*.8)
	g.boundary()
	assert(g.mark==20 and g.home==1 and g.phase=="after" and g.tries==[2] and g.netted)
	g._next()
	assert(g.phase=="live" and g.attempt==2 and not g.netted)
	g.ball.position = Vector3(52.8,.5,8)
	g.boundary()
	assert(g.mark==20 and g.tries==[2,0])
	g.free()
	g = _game("control")
	g.phase = "live"
	var c = g.gear.cones[0]
	g.players[9].position = c.at+Vector3(.1,0,0)
	g._step(DT)
	assert(g.fallen==1 and g.gear.cones[0].down>0)
	g._step(DT)
	assert(g.fallen==1,"A cone falls once")
	g.ball.position = Vector3(52.8,.4,0)
	g.boundary()
	assert(g.fallen==3 and not g.over,"The goal counts after the last gate only")
	g.gate = g.GATES.size()
	g.ball.position = Vector3(52.8,.4,0)
	g.boundary()
	assert(g.over and g.mark>=3)
	g.free()
	g = _game("defending")
	g.phase = "live"
	g.award(20,"")
	g.award_foul(9)
	assert(g.mark==15 and g.phase=="after")
	g.free()
	g = _game("stamina")
	g.phase = "live"
	g.players[9].position.x = 17
	for i in 2:
		g.left = 0.0
		g._step(DT)
	assert(g.over and g.mark==0 and g.late==2)
	g.free()
	g = _game("passing")
	g.phase = "live"
	g.chain = 4
	g.fast = false
	g.last_touch = 9
	g._taken(g.lit,9,true)
	assert(g.mark==10 and g.chain==5)
	g._taken(13,9,true)
	assert(g.mark==7 and g.chain==0 and g.lost==1 and g.again>0)
	g.free()

func _train(c) -> Array:
	# On to a day with a session in the morning and work in the afternoon.
	for r in 6:
		Week.preset(c,2)
		for b in Week.slots(c): if b>1 and Week.club(c,b)[0]=="train": Week.set_act(c,b,"passing")
		while Week.ahead(c).size():
			if Week.sessions(c).size()==2: return Week.sessions(c)
			Week.live(c,Week.ahead(c)[0])
		c.simulate()
	return []

func _week():
	var c = begin()
	c.squad()[9].potential = 95
	for i in 3: c.simulate()
	var plans = _train(c)
	assert(plans.size()==2 and plans[0].when=="morning" and plans[1].kind=="passing" and plans[0].goes==0)
	var before: int = plans[0].before
	var low = Drills.LIST[plans[0].kind][4]
	var top: float = low[2]
	var a = Week.note(c,before,"morning",plans[0].kind,999.0 if Drills.quick(plans[0].kind) else 0.0)
	assert(a.goes==1 and a.medal==0)
	a = Week.note(c,before,"morning",plans[0].kind,top)
	assert(a.goes==2 and a.medal==3)
	a = Week.note(c,before,"morning",plans[0].kind,low[0])
	assert(a.goes==3 and a.medal==3 and "enough" in a.left,"The best try counts")
	Week.note(c,before,"afternoon","passing",Drills.LIST.passing[4][1])
	c._save()
	assert(c.resume("player") and Week.played(c,before,"morning").medal==3)
	c.trust = 50
	c.squad()[9].drill = {}
	var day = Week.live(c,before)
	assert(day.mark=="good" and day.by.trust>=2 and day.morning[1]==3 and day.afternoon[1]==2 and is_equal_approx(c.squad()[9].drill.passing,Week.EARNED[2]))
	assert(Week.sessions(c).all(func(p): return p.before<before))
	# A weak session costs trust, and more than a point stays.
	plans = _train(c)
	c.squad()[9].drill.passing = .8
	var was: int = c.squad()[9].passing
	Week.note(c,plans[0].before,"morning",plans[0].kind,999.0 if Drills.quick(plans[0].kind) else 0.0)
	Week.note(c,plans[0].before,"afternoon","passing",500)
	day = Week.live(c,plans[0].before)
	assert(day.mark=="bad" and day.by.trust<0 and c.squad()[9].passing>=was+1 and is_equal_approx(c.squad()[9].drill.passing,.3))
	# Dead balls, injuries, managers, free agents.
	for b in Week.slots(c): Week.set_act(c,b,"free")
	c.simulate()
	c.squad()[9].erase("hurt")
	var first: int = Week.ahead(c)[0]
	Week.set_act(c,first,"setpieces")
	var dead = Week.sessions(c).filter(func(p): return p.when=="afternoon")
	assert(dead.size()==1 and dead[0].kind in ["free","penalty","corner"])
	Week.note(c,first,"afternoon",dead[0].kind,8)
	Week.live(c,first)
	assert(is_equal_approx(Week.boost(c).dead,Week.DEAD[3]))
	c.Medical._hurt(c,c.squad()[9],RandomNumberGenerator.new(),c.club_id)
	assert(Week.sessions(c).is_empty())
	var boss = Career.new()
	boss.begin("manager",3,1,false)
	assert(Week.sessions(boss).is_empty())
	var seen = {}
	for spot in ["ST","CB"]:
		var d = begin("en.1",22,78,2,spot)
		for w in range(1,20):
			d.week = w
			seen[Drills.coach(d,5)] = true
			assert(Drills.coach(d,5)==Drills.coach(d,5) and Drills.LIST.has(Drills.coach(d,5)))
	assert(seen.size()>=5)

func _buttons(a) -> Array:
	return a.canvas.find_children("*","BaseButton",true,false).filter(func(b): return not b.is_queued_for_deletion() and b.is_visible_in_tree() and not b.disabled)

func _press(a, words: String) -> void:
	var list = _buttons(a).filter(func(b): return b.text.begins_with(words))
	assert(list.size(),words)
	list[0].pressed.emit()

func _pages():
	var a = load("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	# Without a career, every drill opens, shows its introduction and can be left.
	a.home.training(a)
	assert(a.page=="training" and _buttons(a).size()==Drills.ORDER.size()+2 and a.first.has_focus())
	_press(a,"Goalkeepers")
	assert(a.page=="training" and _buttons(a).size()==Drills.ORDER_HANDS.size()+2)
	for kind in Drills.ORDER+Drills.HANDS:
		if a.drills_ui.gloves!=(kind in Drills.HANDS): _press(a,"Goalkeepers" if kind in Drills.HANDS else "Outfield")
		a.drills_ui.start(a,kind)
		assert(a.page=="drill" and a.drill and a.game.lineup.size()==22 and a.drill_kind==kind)
		a.hud()
		for i in 3: a._process(DT)
		await process_frame
		a.pause()
		assert(_buttons(a).any(func(b): return b.text=="Leave training"))
		a.hud()
		a.leave()
		assert(a.page=="training" and a.game==null and not a.drill)
	_press(a,"Outfield")
	a.drills_ui.start(a,"pace")
	a.hud()
	a.game.mark = 17
	a.game._end()
	assert(a.page=="practice_results" and a.options.marks.pace.best==17 and a.options.marks.pace.medal==3)
	_press(a,"Try again")
	assert(a.page=="match" and a.game.mark==0,"Straight to the countdown")
	a.leave()
	var again = preload("res://ui/settings.gd").new()
	var config = ConfigFile.new()
	assert(config.load(again.PATH)==OK and config.get_value("training","marks").pace.best==17)
	a.drills_ui.back(a)
	assert(a.page=="title")
	# In a career: free practice, then both sessions of a day.
	var c = begin()
	a.career = c
	for i in 3: c.simulate()
	a.club_ui.development(a)
	_press(a,"Training ground")
	assert(a.page=="drills" and a.drills_ui.from=="career")
	a.drills_ui.start(a,"attack")
	assert(a.game.lineup[9].name==c.squad()[9].name)
	a.hud()
	a.game.mark = 55
	a.game._end()
	assert(Drills.best(c,"attack").medal==2 and not a.drills_ui.last.has("session"))
	a.leave()
	a.drills_ui.back(a)
	assert(a.page=="club")
	var plans = _train(c)
	a.week_ui.open(a)
	var trust: int = c.trust
	_press(a,"Play ")
	assert(a.page=="drill" and a.drill_kind==plans[0].kind)
	a.leave()
	assert(a.page=="week" and Week.played(c,plans[0].before,"morning").is_empty(),"Leaving counts for nothing")
	a.drills_ui.play(a,plans[0])
	a.hud()
	if "mark" in a.game: a.game.mark = Drills.LIST[plans[0].kind][4][2]
	a.game._end()
	assert(a.drills_ui.last.session.goes==1 and c.trust==trust)
	_press(a,"Next: ")
	assert(a.drill_kind=="passing" and a.drills_ui.session.when=="afternoon")
	for k in 3:
		a.hud()
		a.game.mark = 20*k
		a.game._end()
		if k<2: a.retry_drill()
	assert(not _buttons(a).any(func(b): return b.text in ["Try again"] or b.text.begins_with("Next")))
	_press(a,"Done")
	assert(a.page=="week" and Week.lived(c,plans[0].before) and c.trust>=mini(100,trust+1) and a.week_ui.told==plans[0].before)
	# Everything that can be pressed on the page of the squad.
	a.drills_ui.open(a,"week")
	for b in _buttons(a): b.grab_focus()
	await process_frame
	a.drills_ui.back(a)
	assert(a.page=="week")
	var event = InputEventAction.new()
	event.action = "ui_cancel"
	event.pressed = true
	a.drills_ui.open(a,"week")
	a._input(event)
	assert(a.page=="week")
	# A match afterwards is a match again.
	while not c.Prizes.Tour.due(c).is_empty(): c.simulate()
	a.start_game("player",false)
	assert(not a.drill and (a.game==null or not "phase" in a.game))
	a.queue_free()
	await process_frame
