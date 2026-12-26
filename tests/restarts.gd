extends SceneTree
# The referee and the assistants, cards, the advantage rule, walking off, and restarts
# where nobody freezes or jumps to another place.
const DT := 1.0/60
const RED := 9
const BLUE := 20
var g

func _initialize(): run.call_deferred()

func fresh():
	if g: g.free()
	g = preload("res://game/match.gd").new()
	g.configure("quick",75,0)
	root.add_child(g)
	g.set_physics_process(false)
	g.open_play()
	g.delay = 0
	g.controlled = 3
	for i in 22: if i%11: g.players[i].position = Vector3(-30+i%11*3,0,24 if i < 11 else -24)

func play(ticks: int, until := Callable()) -> bool:
	for t in ticks:
		g._physics_process(DT)
		if until.is_valid() and until.call(): return true
	return false

func press(key: String):
	Input.action_press(key)
	await physics_frame
	play(1)
	Input.action_release(key)
	await physics_frame

# Nobody covers more ground in one step than legs allow. Only a set piece near a goal cuts to
# a camera of its own, with everybody in place.
func smooth(ticks: int, until: Callable) -> bool:
	var before := []
	for i in 22: before.append(g.spot(i))
	for t in ticks:
		var set_piece: String = g.sets.kind
		g._physics_process(DT)
		var cut: bool = g.sets.kind != "" or set_piece != ""
		for i in 22:
			assert(cut or g.spot(i).distance_to(before[i]) < .75,"Player %d jumped %.2f m, %s"%[i,g.spot(i).distance_to(before[i]),g.breaks.kind])
			before[i] = g.spot(i)
		if until.call(): return true
	return false

func run():
	preload("res://game/controls.gd").install()
	people()
	corner()
	throw_in()
	goal_kick()
	offside()
	await cards()
	walking_off()
	advantage()
	replays()
	drill()
	print("Referee, assistants, cards, advantage, sent off on foot, throw-ins, goal kicks and offside passed")
	quit()

func people():
	fresh()
	var o = g.officials
	assert(o.people.size() == 3 and o.people[0].visible)
	var shirt: Color = o.people[0].strip.shirt
	for kit in g.kits: assert(not shirt.is_equal_approx(kit.get("shirt",Color("1751ff"))))
	# Both assistants stay outside the line, level with the last defender but one.
	g.give(RED,Vector3(5,0,0))
	play(500)
	assert(absf(o.people[1].position.z+35.15) < .01 and absf(o.people[2].position.z-35.15) < .01)
	var close := 99.0
	for n in 30:
		play(10)
		close = minf(close,o.people[1].position.distance_to(o.people[2].position))
	assert(close > 60)
	assert(o.people[1].position.x > -.6 and o.people[2].position.x < .6,"One half each")
	# The referee keeps up and out of the way of the ball.
	for x in [30.0,-30.0]:
		fresh()
		o = g.officials
		g.give(RED,Vector3(x,0,-6))
		for t in 420:
			g.ball.position = Vector3(x,.11,-6)
			o.tick(DT)
		var gap: float = o.people[0].position.distance_to(Vector3(x,0,-6))
		assert(gap > 4.5 and gap < 17,"%.1f m from the ball"%gap)
	# They are no part of the teams.
	assert(g.players.size() == 22 and not o.people[0] in g.players)

func corner():
	fresh()
	g.players[RED].position = Vector3(44,0,20)
	g.give(BLUE,Vector3(-30,0,0))
	play(200)
	g.restart_ball("Corner",0,Vector3(51,0,33),RED)
	assert(g.sets.kind == "corner")
	play(12)
	assert(g.officials.people[0].position.x > 34 and g.officials.people[1].position.x > 44,"There when the picture is")

func throw_in():
	fresh()
	g.players[RED].position = Vector3(6,0,29)
	g.players[BLUE].position = Vector3(3,0,20)
	g.give(RED,Vector3(6,0,29.5))
	g.release(RED,Vector3(2,1.5,13))
	assert(play(60,func(): return g.breaks.waiting()) and g.breaks.kind == "Throw in" and g.breaks.team == 1)
	assert(g.ball.position.z > 34 and g.possession < 0)
	assert(not g.officials.signs[2].is_empty(),"The flag of the near side goes up")
	assert(smooth(300,func(): return not g.breaks.waiting()))
	assert(g.throw_in and g.possession == g.last_touch and g.possession/11 == 1 and absf(g.spot(g.possession).z) > 33.4,"%s %d %s"%[g.throw_in,g.possession,g.spot(g.possession)])
	var by: int = g.possession
	assert(play(200,func(): return not g.throw_in),"And it is thrown")
	play(30)
	assert(not g.breaks.waiting() and g.last_touch != by or g.message != "Throw in" or g.possession >= 0 or absf(g.ball.position.z) < 34)

func goal_kick():
	fresh()
	g.players[RED].position = Vector3(44,0,12)
	g.give(RED,Vector3(44.5,0,12))
	g.release(RED,Vector3(14,2,0))
	assert(play(90,func(): return g.breaks.waiting()) and g.breaks.kind == "Goal kick" and g.breaks.taker == 11)
	assert(smooth(300,func(): return not g.breaks.waiting()))
	assert(g.possession == 11)

func offside():
	fresh()
	g.players[8].position = Vector3(10,0,2)
	g.players[RED].position = Vector3(42,0,0)
	g.give(8,Vector3(10,0,2))
	g.exempt = false
	g.pass_to(8,RED,false)
	assert(g.flagged.has(RED))
	g.players[RED].position = Vector3(24,0,2)
	assert(play(200,func(): return g.breaks.waiting()) and g.breaks.kind == "Offside")
	assert(g.officials.signs[1].kind == "offside" or g.officials.signs[2].kind == "offside")
	var where: Vector3 = g.breaks.at
	assert(smooth(400,func(): return not g.breaks.waiting()))
	assert(g.possession/11 == 1 and g.spot(g.possession).distance_to(where) < 1.5)
	for i in range(1,11): assert(g.spot(i).distance_to(where) > 4.0,"They keep away")

func cards():
	fresh()
	g.players[BLUE].position = Vector3(-6,0,0)
	g.players[RED].position = Vector3(-7,0,0)
	g.stats[RED].fouls = 4
	g.controlled = RED
	g.give(BLUE,Vector3(-6,0,0))
	g.foul(RED)
	assert(g.tackles.stopped() and g.officials.showing() and g.officials.show.colours == ["yellow"])
	assert(play(400,func(): return g.officials.show.get("step",-1) == 0))
	assert(g.officials.cards.yellow.visible and not g.officials.cards.red.visible and not g.officials.view.is_empty())
	assert(g.officials.people[0].position.distance_to(g.spot(RED)) < 3.5)
	assert(play(600,func(): return not g.tackles.stopped()))
	assert(not g.officials.cards.yellow.visible and g.officials.view.is_empty() and g.stats[RED].yellows == 1)
	assert(play(400,func(): return not g.breaks.waiting()) and g.possession/11 == 1)
	# A button skips it.
	fresh()
	g.stats[RED].fouls = 4
	g.players[RED].position = Vector3(-7,0,0)
	g.players[BLUE].position = Vector3(-6,0,0)
	g.give(BLUE,Vector3(-6,0,0))
	g.foul(RED)
	play(60)
	await press("pass_ball")
	play(1)
	assert(not g.officials.showing() and not g.tackles.stopped())
	# Without a referee nothing waits for one.
	fresh()
	g.officials.seen(false)
	g.officials.caution(RED,["yellow"])
	assert(not g.officials.showing())

func walking_off():
	fresh()
	g.stats[RED].yellows = 1
	g.stats[RED].fouls = 4
	g.controlled = 5
	g.players[RED].position = Vector3(-7,0,-20)
	g.players[BLUE].position = Vector3(-6,0,-20)
	g.give(BLUE,Vector3(-6,0,-20))
	g.foul(RED)
	assert(g.officials.show.colours == ["yellow","red"] and g.stats[RED].reds == 1)
	play(700,func(): return not g.tackles.stopped())
	assert(g.officials.walkers.has(RED) and g.players[RED].visible)
	assert(smooth(1500,func(): return not g.players[RED].visible),"Out through the tunnel")
	assert(g.spot(RED).z < -34 and g.officials.walkers.is_empty())

func advantage():
	var given := 0
	var back := 0
	for n in 30:
		fresh()
		g.players[8].position = Vector3(12,0,3)
		g.players[RED].position = Vector3(8,0,0)
		g.players[BLUE].position = Vector3(7,0,0)
		for i in range(12,20): g.players[i].position = Vector3(-20-i,0,-10)
		g.give(RED,Vector3(8.4,0,0))
		g.velocity[RED] = Vector3(4,0,0)
		g.flair.seed = n
		g.foul(BLUE)
		assert(g.stats[BLUE].fouls == 1)
		if g.tackles.pending.is_empty(): continue
		given += 1
		assert(not g.tackles.stopped() and g.message == "Advantage" and g.officials.signs[0].kind == "playon")
		if n%2:
			# It comes to nothing: the free kick after all, where it was.
			play(10)
			g.players[14].position = g.ground()
			g.give(14,g.ground())
			play(1)
			assert(g.tackles.stopped() and g.tackles.scene.at.distance_to(Vector3(8,0,0)) < 1.0)
			assert(g.stats[BLUE].fouls == 1,"Counted once")
			back += 1
		else:
			play(60)
			assert(not g.tackles.stopped())
	assert(given > 15 and back > 5,"%d of 30"%given)
	# The card comes when the ball is dead.
	fresh()
	g.breaks.late.append([BLUE,["yellow"],"Yellow card"])
	g.breaks.begin("Throw in",0,Vector3(0,0,33))
	assert(g.officials.showing() and g.officials.show.who == BLUE and g.breaks.late.is_empty())
	assert(play(1200,func(): return not g.breaks.waiting()))

func replays():
	fresh()
	g.give(RED,Vector3(0,0,0))
	for t in 90:
		g._physics_process(DT)
	assert(g.officials.people[0].visible)
	g.rig.start_replay(g)
	var at: Vector3 = g.officials.people[0].position
	for t in 20: g.rig.playback(g,DT)
	g.rig.stop_replay(g)
	assert(g.officials.people[0].position.distance_to(at) < 12 and g.officials.people[0].visible)

func drill():
	var d = load("res://game/crossing_drill.gd").new()
	root.add_child(d)
	d.set_physics_process(false)
	assert(not d.officials.on() and not d.breaks.on)
	d.free()
