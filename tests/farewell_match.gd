extends "res://tests/farewell.gd"
# The page of the farewell, the match with its board after 85 minutes, the result, and every scene from start to end.

func run():
	preload("res://game/controls.gd").install()
	await _match()
	await _scenes()
	await _hands()
	print("Farewell match: page, all opponents, no cards, board after 85 minutes, result, newspaper, thank-you page and all scenes passed")
	quit()

func _buttons(a) -> Array:
	return a.canvas.find_children("*","BaseButton",true,false).filter(func(b): return not b.is_queued_for_deletion() and b.is_visible_in_tree() and not b.disabled)

func _press(a, words: String) -> void:
	var list = _buttons(a).filter(func(b): return b.text.begins_with(words))
	assert(list.size(),words)
	list[0].pressed.emit()

func _match():
	var a = load("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	var c = ended(9)
	a.career = c
	c.legacy.gala_seen = "%d %s"%[c.season,c.Prizes.tonight(c)]
	a.hub()
	assert(a.page=="testimonial" and a.first.text=="To the match")
	for name in ["Against","Where","The shirt","The money goes to"]:
		var at = _buttons(a).filter(func(b): return b.text==name)[0]
		at.pressed.emit()
		_buttons(a).filter(func(b): return b.text==name)[0].nudge.call(-1)
	for i in _buttons(a).filter(func(b): return b.has_meta("guest")).size(): _buttons(a).filter(func(b): return b.has_meta("guest"))[i].pressed.emit()
	assert(Farewell.plan(c)["away"].size()==Farewell.people(c).size() and a.page=="testimonial")
	var kinds = Farewell.opponents(c).size()
	for k in kinds:
		Farewell.plan(c).against = k
		Farewell.plan(c).ground = k%Farewell.grounds(c).size()
		Farewell.plan(c).shirt = k%2
		a.farewell_ui.plan(a)
		_press(a,"To the match")
		var g = a.game
		g.set_physics_process(false)
		assert(a.page=="preview" and g.friendly and g.lineup.size()==22 and a.rival==Farewell.opponents(c)[k].name and not g.knockout)
		assert(a.Kits.distance(g.kits[0].shirt,g.kits[1].shirt)>.4)
		if k<kinds-1:
			a.cup_fixture = {}
			a.game.queue_free()
			a.game = null
	var g = a.game
	a.hud()
	var week = [c.season,c.week,c.table.map(func(r): return r.played)]
	for i in 30:
		g._physics_process(1.0/60)
		a._process(1.0/60)
	assert(a.page=="match")
	# Nobody is sent off today.
	g.possession = 9
	for i in 6: g.award_foul(13)
	assert(g.stats[13].yellows==0 and g.stats[13].reds==0)
	g.sets.clear()
	g.delay = 0
	g.home = 4
	g.away = 4
	g.stats[9].goals = 2
	g.goals = 2
	g.minute = 84.9
	a._process(1.0/60)
	assert(a.page=="match")
	g.minute = 85.1
	g.give(9,Vector3.ZERO)
	a._process(1.0/60)
	assert(a.page=="result" and g.over and Farewell.done(c).score==[4,4] and Farewell.done(c).goals==2 and Farewell.done(c).crowd>1000)
	assert([c.season,c.week,c.table.map(func(r): return r.played)]==week,"The season is not touched")
	_press(a,"Continue")
	if a.page=="paper": a.paper.finish(a)
	assert(a.page=="farewell" and a.game==null)
	assert(_buttons(a).any(func(b): return b.text=="A comeback"))
	a.queue_free()
	await process_frame

## The same evening for somebody who stood in goal.
func _hands():
	var a = load("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	var c = Career.new()
	c.use_new_slot("player")
	c.begin("player",U.ids.find("en.1"),6,false)
	c.set_origin(2,"Right","England","GK",34,84)
	Story.of(c)
	c.Legacy.ready(c).launch = 99
	finish_career(c)
	past(c,9)
	a.career = c
	var said := {}
	for n in 40:
		c.squad()[9].name = "Kit %d"%n
		for line in Farewell.speech(c,["fans","mates"][n%2],0): said[line] = true
	assert(said.keys().any(func(l): return "stand still" in l or "held one" in l) and not said.keys().any(func(l): return "when I scored" in l or "Nobody scores" in l or "{" in l),str(said.keys()))
	a.start_game("player",true,Farewell.fixture(c))
	var g = a.game
	g.set_physics_process(false)
	assert(g.STAR==0 and g.lineup[0].id==10 and g.lineup[0].position=="GK" and g.lineup[11].position=="GK" and g.lineup[9].position!="GK")
	a.hud()
	for i in 30:
		g._physics_process(1.0/60)
		a._process(1.0/60)
	assert(a.page=="match" and g.camera_name=="Keeper" and g.controlled==0)
	g.sets.clear()
	g.delay = 0
	g.stats[0].saves = 5
	g.minute = 85.1
	g.give(9,Vector3.ZERO)
	a._process(1.0/60)
	assert(a.page=="result" and Farewell.done(c).crowd>1000)
	a.queue_free()
	await process_frame

func _scenes():
	var a = load("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	var c = ended(9)
	a.career = c
	a.start_game("player",true,Farewell.fixture(c))
	var g = a.game
	var u = a.farewell_ui
	var ended = [0]
	var done = func(): ended[0] += 1
	for scene in u.SCENES:
		u.play(a,scene,done)
		assert(a.page=="goodbye" and u.list.size()==u.SCENES[scene].size())
		var t = 0.0
		var shots = {}
		while u.scene!="" and t<150:
			shots[u.list[u.shot][0]] = true
			a._process(1.0/20)
			t += 1.0/20
			if u.asking!="": _press(a,{"thanks":"My family","last":"See you"}[u.asking])
			for i in 22: assert(g.players[i].position.is_finite() and g.players[i].position.y>=-.2 and g.players[i].position.y<5)
			assert(g.view.position.is_finite())
		assert(u.scene=="" and shots.size()==u.list.size(),"%s %s"%[scene,shots.keys()])
		for i in 22: assert(is_zero_approx(g.players[i].position.y) and g.players[i].aloft==0 and g.players[i].basis.y.is_equal_approx(Vector3.UP))
	assert(ended[0]==3 and u.said=="family")
	# One button at a time, and all at once.
	u.play(a,"goodbye",done)
	var accept = InputEventAction.new()
	accept.action = "ui_accept"
	accept.pressed = true
	for i in 3:
		for k in 8: a._process(.05)
		a._input(accept)
	assert(u.list[u.shot][0]=="speech" and u.asking=="thanks")
	_press(a,"The supporters")
	for i in 4:
		a._process(.4)
		a._input(accept)
	assert(u.asking=="last")
	_press(a,"About")
	assert(u.lines[-1].contains(str(Farewell.number(c))))
	var cancel = InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	a._input(cancel)
	assert(ended[0]==4 and u.scene=="")
	a.queue_free()
	await process_frame
