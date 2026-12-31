extends SceneTree
# Challenges on two legs and along the grass, the ones who jump, stumble or fall, and the
# moment after a foul.
const DT := 1.0/60
const Tackles := preload("res://game/tackles.gd")
const RED := 9	# in red, played by the user
const BLUE := 20	# has the ball
var g

func _initialize(): run.call_deferred()

func fresh(good := true):
	if g: g.free()
	g = preload("res://game/match.gd").new()
	g.configure("quick",75,0)
	root.add_child(g)
	g.set_physics_process(false)
	g.open_play()
	for i in 22:
		g.players[i].position = Vector3(-50+i%11*2,0,30 if i < 11 else -30)
		g.velocity[i] = Vector3.ZERO
	put(BLUE,Vector3(0,0,0),Vector3.LEFT,5.0)
	put(RED,Vector3(-3,0,0),Vector3.RIGHT,3.0)
	g.controlled = RED
	g.give(BLUE,Vector3(-.6,0,0))
	g.delay = 0
	g.hold = .5
	g.attributes[RED].defending = 99.0 if good else 10.0
	g.attributes[BLUE].control = 45.0

func put(i: int, at: Vector3, way: Vector3, pace := 0.0):
	g.players[i].position = at
	g.facing[i] = way
	g.players[i].basis = Basis.looking_at(way)
	g.velocity[i] = way*pace
	if "last_position" in g.players[i]: g.players[i].last_position = at

# The one on the ball only runs on.
func play(ticks: int, until := Callable()):
	for t in ticks:
		if g.possession == BLUE: g.hold = .27
		g._physics_process(DT)
		if until.is_valid() and until.call(): return true
	return false

func press(key: String):
	Input.action_press(key)
	await physics_frame
	play(1)
	Input.action_release(key)
	await physics_frame

func run():
	preload("res://game/controls.gd").install()
	await standing()
	await sliding()
	reactions()
	await fouls()
	hands()
	pitch()
	Input.action_release("tackle")
	Input.action_release("lob")
	print("Standing tackles, slides, hurdles, falls, fouls with their aftermath, keepers at the feet and the marks in the grass passed")
	quit()

func standing():
	# The foot has to arrive first. Every way of going in can win the ball.
	var kinds := {}
	var won := 0
	for n in 24:
		fresh()
		if n%4 == 1: put(RED,Vector3(-2.0,0,.1),Vector3.RIGHT,.2)
		elif n%4 == 2: put(RED,Vector3(.35,0,1.1),Vector3.LEFT,5.4)
		elif n%4 == 3: put(RED,Vector3(-2.45,0,.2),Vector3.RIGHT,1.0)
		else: put(RED,Vector3(-2.2,0,0),Vector3.RIGHT,3.4)
		await press("tackle")
		assert(g.tackles.going.has(RED),"case %d"%(n%4))
		var kind: String = g.tackles.going[RED].kind
		kinds[kind] = true
		assert(g.possession == BLUE and g.players[RED].event == kind and g.players[RED].elapsed < g.players[RED].HITS[kind],"Nobody wins it before the foot is there")
		play(roundi(Tackles.LEAD[kind]*60)+2)
		assert(not g.tackles.going.has(RED))
		if g.possession != BLUE and not g.tackles.stopped():
			won += 1
			assert(g.stats[RED].tackles == 1 and g.last_touch == RED)
	assert(kinds.size() >= 3 and won >= 12,"%s %d"%[kinds.keys(),won])
	# Too far away: the foot meets nothing, and it takes a moment to try again.
	fresh()
	put(RED,Vector3(-6,0,3),Vector3.RIGHT,0)
	await press("tackle")
	play(16)
	assert(g.possession == BLUE and g.cooldown[RED] > 0 and g.stats[RED].tackles == 0)
	# The computer waits for its moment and goes in by itself.
	# In 96 of 100 cases that is within a second.
	var goes := false
	for n in 3:
		if goes: break
		fresh()
		g.controlled = 5
		put(RED,Vector3(-1.9,0,0),Vector3.RIGHT,2.0)
		goes = play(60,func(): return g.tackles.going.has(RED))
	assert(goes,"Defenders of the computer tackle too")

func sliding():
	var ends := {}
	var jumped := 0
	for n in 40:
		fresh(n%2 == 0)
		put(RED,Vector3(-3.6,0,.5) if n%4 < 2 else Vector3(-2.6,0,3.4),Vector3.RIGHT if n%4 < 2 else Vector3.FORWARD,6.0)
		g.stats[RED].yellows = 0
		await press("lob")
		assert(g.slide_player == RED and g.tackles.down(RED) and g.players[RED].event == "slide")
		assert(g.velocity[RED].length() > 6.0 and g.tackles.floored[RED] > 1.0)
		var from: Vector3 = g.spot(RED)
		var tracks: int = g.grass.track
		while g.tackles.down(RED) and not g.tackles.stopped():
			play(1)
			assert(g.possession != RED,"Nobody plays on lying down")
			if g.players[BLUE].event == "hurdle": jumped += 1
			if g.tackles.slide.get("fate","") != "": ends[g.tackles.slide.fate] = true
		if g.tackles.stopped(): continue
		assert(g.spot(RED).distance_to(from) > 1.2 and g.spot(RED).distance_to(from) < 6.0)
		assert(g.grass.track != tracks and g.grass.tracks[g.grass.track].visible,"A slide leaves its mark")
		play(20)
		assert(not g.tackles.down(RED) and g.players[RED].event == "")
	assert(ends.has("won") and ends.has("over") and jumped > 0,str(ends))
	# A loose ball of the others can be cut out as well, and the ball is not held.
	fresh()
	g.possession = -1
	g.target = 18
	g.last_touch = BLUE
	g.rolling_pass = true
	g.ball.position = Vector3(1,.11,3)
	g.flight = Vector3(0,0,-9)
	put(RED,Vector3(-2.2,0,0),Vector3.RIGHT,6.0)
	put(BLUE,Vector3(9,0,9),Vector3.RIGHT)
	await press("lob")
	play(30)
	assert(g.last_touch == RED and g.stats[RED].interceptions >= 1 and g.possession != RED)
	# Nobody slides twice at once, and goalkeepers do not slide.
	fresh()
	g.tackles.start_slide(4,false)
	g.tackles.start_slide(5,false)
	g.tackles.start_slide(11,false)
	assert(g.slide_player == 4 and not g.tackles.down(5) and not g.tackles.down(11))

func reactions():
	# Down without a foul: a second on the grass, no passes to them, and up again.
	fresh()
	g.tackles.drop(BLUE,true)
	assert(g.tackles.down(BLUE) and g.players[BLUE].event == "tumble")
	g.possession = -1
	g.ball.position = Vector3(30,.11,20)
	g.flight = Vector3.ZERO
	assert(g.nearest(1,g.spot(BLUE)) != BLUE)
	play(36)
	assert(g.velocity[BLUE].length() < .2)
	play(75)
	assert(not g.tackles.down(BLUE) and g.players[BLUE].event == "","Up again after a good second")
	# Whoever comes running jumps over somebody on the ground.
	fresh()
	g.tackles.drop(5,false)
	put(5,Vector3(20,0,10),Vector3.LEFT)
	put(6,Vector3(16,0,10),Vector3.RIGHT,7.0)
	g.velocity[6] = Vector3(7,0,0)
	for t in 30:
		put(6,g.spot(6)+Vector3(7*DT,0,0),Vector3.RIGHT,7.0)
		g.tackles._mind_the_legs()
	assert(g.players[6].event == "hurdle")
	# Every reaction ends by itself, on two feet.
	var p = g.players[7]
	for kind in ["lunge","reach","poke","hook","hurdle","hop","stumble","stumble2","fall","tumble","hurt","slide","innocent","sorry"]:
		for side in [-1.0,1.0]:
			p.action(kind,side)
			p.elapsed = 0.0
			var lowest := INF
			for t in 190:
				p.animate(0.0,DT,false)
				if p.event == "": break
				if kind not in p.LYING: lowest = minf(lowest,p.pelvis.position.y)
			assert(p.event == "" and (kind in p.LYING or lowest > .42),"%s %.2f"%[kind,lowest])
			for t in 40: p.animate(0.0,DT,false)
			assert(p.pelvis.position.y > .8,kind)
	# Feet do not stay apart when somebody stops.
	p.calm = "idle"
	for t in 60: p.animate(0.0,DT,false)
	p.pins[0] = p.position+p.basis*Vector3(-.10,0,-.42)
	p.pinned[0] = true
	for t in 60: p.animate(0.0,DT,false)
	var gap: Vector3 = p.basis.inverse()*(p.feet[0].global_position-p.feet[1].global_position)
	assert(absf(gap.z) < .25,"A small step puts it right: %s"%gap)

func fouls():
	# From behind, late and through the man.
	fresh()
	put(RED,Vector3(1.1,0,0),Vector3.LEFT,7.5)
	var heard := []
	g.moment.connect(func(kind,_who): heard.append(kind))
	var minute: float = g.minute
	await press("tackle")
	play(20,func(): return g.tackles.stopped())
	assert(g.tackles.stopped() and g.stats[RED].fouls == 1 and g.players[BLUE].event in ["tumble","fall"])
	assert(heard.is_empty() and g.sets.kind == "","The whistle comes a moment later")
	play(16)
	assert("foul" in heard or "yellow" in heard)
	play(40)
	assert(g.tackles.stopped() and g.players[RED].event in ["innocent","sorry"],g.players[RED].event)
	assert(is_equal_approx(g.minute,minute) or g.minute-minute < .3)
	var at: Vector3 = g.tackles.scene.at
	play(700,func(): return not g.tackles.stopped() and not g.breaks.waiting())
	assert(not g.tackles.stopped() and g.possession/11 == 1 and g.ground().distance_to(at) < 1.5,"Then the free kick is set up")
	assert(g.tackles.floored.is_empty() and g.tackles.going.is_empty())
	# A button cuts it short.
	fresh()
	g.foul(RED)
	play(20)
	await press("pass_ball")
	play(1)
	assert(g.tackles.stopped(),"Not at once")
	play(30)
	await press("pass_ball")
	play(1)
	assert(not g.tackles.stopped())
	# The red card is shown while they are still there. Then they are gone.
	fresh()
	g.stats[RED].yellows = 1
	g.stats[RED].fouls = 4
	g.controlled = 5
	g.foul(RED)
	play(30)
	assert(g.stats[RED].reds == 1 and g.players[RED].visible and g.tackles.scene.angry.size() <= 2)
	assert(g.officials.showing() and g.officials.show.colours == ["yellow","red"])
	play(700,func(): return not g.tackles.stopped())
	assert(g.officials.walkers.has(RED) and not g.officials.showing(),"Off they go, on foot")
	play(2400,func(): return not g.players[RED].visible)
	assert(not g.players[RED].visible and g.officials.walkers.is_empty())
	# A friendly shows no cards, and a drill places the ball at once.
	fresh()
	g.award_foul(RED)
	assert(not g.tackles.stopped() and g.fouls[0] == 1)

func hands():
	# A goalkeeper throws themselves on the ball at somebody's feet, to the side where it is.
	for side in [-1.0,1.0]:
		fresh()
		g.controlled = 5
		put(RED,Vector3(20,0,20),Vector3.LEFT)
		put(BLUE,Vector3(-40,0,.8*side),Vector3.LEFT,4.0)
		put(0,Vector3(-41.7,0,0),Vector3.RIGHT)
		g.give(BLUE,Vector3(-40.6,0,.8*side))
		g.hold = .5
		assert(play(20,func(): return g.possession == 0))
		assert(g.cradled == 0 and g.players[0].event == "smother" and signf(g.players[0].lateral) == side)
		play(6)
		var before: float = g.held
		assert(before > .2 and before < 1.0,"The ball goes into the hands, it does not jump there")
		play(30)
		var lean: Vector3 = g.players[0].basis.inverse()*(g.players[0].head.global_position-g.players[0].pelvis.global_position)
		assert(signf(lean.x) == side and absf(lean.x) > .2,"The body falls to the side of the ball: %s"%lean)

func pitch():
	# Eight tracks at most, and they fade.
	var turf = g.grass
	for n in 11:
		for k in 12: turf.skid(Vector3(n*3,0,k*.15),Vector3.BACK,7.0)
		turf.ages[turf.track] = 1.0
	assert(turf.tracks.size() == 8 and turf.tracks.all(func(m): return m.visible))
	turf._process(turf.LASTS)
	assert(turf.tracks.all(func(m): return not m.visible))
	# Vibration can be switched off.
	var settings = preload("res://ui/settings.gd").new()
	assert(settings.rumble and "rumble" in settings.KEYS and settings.values().rumble == "On")
