extends SceneTree
# Only the key moments of a match: it runs on by itself and stops when the created player is needed.
const DT := 1.0/60.0
var a
func _initialize(): call_deferred("run")

func begin(position: String) -> void:
	var c = a.career
	c.use_new_slot("player")
	c.begin("player",a.selection.U.ids.find("en.1"),1)
	c.set_origin(2,"Right","England",position,23,84)
	c.Legacy.ready(c).launch = 99
	c.trust = 95
	c.fitness = 100

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	seed(6)
	_set_piece()
	for position in ["ST","GK","CB"]: await _whole(position)
	print("Moments: what calls for a striker, a defender and a goalkeeper, set pieces in hand, when it is over, all or nothing from the menus, and whole matches passed")
	a.free()
	quit()

func _set_piece():
	begin("ST")
	a.start_game("player")
	assert(a.canvas.get_children().any(func(b): return b is Button and b.text=="Key moments only") or a.page=="match")
	a.hud()
	var g = a.game
	g.set_physics_process(false)
	for n in 60: g._physics_process(DT)
	a.ahead_ui.highlights(a)
	assert(a.page=="ahead" and g.ahead.moments and g.ahead.calls()=="")
	# A free kick of their own is aimed by hand.
	g.delay = 0.0
	g.breaks.clear()
	g.sets.begin("free",0,Vector3(30,0,3)) if g.sets.has_method("begin") else null
	if g.sets.kind=="free":
		g.sets.taker = g.STAR
		g.give(g.STAR,g.sets.at)
		assert(g.ahead.calls()=="The ball is yours")
		a.ahead_ui._hand_over(a,"The ball is yours")
		assert(a.page=="match" and g.sets.human() and not g.sets.view.is_empty() and not g.ahead.past(5.0))
	g.sets.clear()
	# Lost for a second, and it runs on. At their feet it never does.
	g.ahead.start()
	g.ahead.end()
	g.give(g.STAR,Vector3(25,0,0))
	for n in 100: assert(not g.ahead.past(.3))
	g.give(15,Vector3(25,0,0))
	assert(not g.ahead.past(.5) and g.ahead.past(.7))
	# The pause menu leads in and out.
	g.ahead.moments = true
	a.pause()
	var words: Array = a.canvas.get_children().filter(func(b): return b is Button).map(func(b): return b.text)
	assert("Play everything myself" in words and "Simulate the rest" in words,str(words))
	a.ahead_ui.open(a,true)
	assert(not g.ahead.moments)
	a.ahead_ui.leave(a)
	a.leave()

func _whole(position: String):
	begin(position)
	var week: int = a.career.week
	a.start_game("player")
	a.hud()
	var g = a.game
	g.set_physics_process(false)
	g.duration_seconds = 360.0
	if position!="ST":
		g.second_half = true
		g.minute = 46.0
	a.ahead_ui.highlights(a)
	var on := 0.0
	var whys := {}
	var n := 0
	while not g.over and n < 60000:
		n += 1
		if a.page=="ahead":
			a.ahead_ui.rest = 0.0
			a.ahead_ui.tick(a,.03)
			if a.page=="match":
				whys[g.message] = whys.get(g.message,0)+1
				assert(g.mode=="player" and g.controlled==g.STAR and a.breather>0 and g.process_mode==Node.PROCESS_MODE_DISABLED)
				a.breather = 0.0
				g.process_mode = Node.PROCESS_MODE_INHERIT
		elif a.page=="match":
			g._physics_process(DT)
			on += DT
			a.reel = {}
			if not g.over: a.ahead_ui.watch(a,DT)
		else: assert(false,a.page)
		if n%400==0: await process_frame
	assert(g.over and g.minute>=90 and a.career.week==week+1 and a.page not in ["ahead","match"],a.page)
	print("  %s: %d moments %s, %.0f s on the pitch, %d-%d, rating %.1f"%[position,g.ahead.count,whys,on,g.home,g.away,g.stats[g.STAR].rating])
	# A quiet half in which hardly anybody shoots can pass without a moment at the back.
	assert((g.ahead.count>=1 or position!="ST" and g.shots[1]<=2) and g.ahead.count<=30 and on/maxi(1,g.ahead.count)<32.0,"%d moments, %d shots"%[g.ahead.count,g.shots[1]])
	a.leave()
	for k in 3: await process_frame
