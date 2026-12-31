extends SceneTree
# The clock: what costs time and what does not, short boards for matches that are decided and
# long ones for tight matches, no whistle in the middle of an attack, what ends it, the last
# corner, extra time, the final moments, and what is on the screen.
const DT := 1.0/60
const Whistle := preload("res://game/whistle.gd")
var g
var heard := []

func _initialize(): run.call_deferred()

func fresh(second := true, knockout := false):
	if g: g.free()
	heard = []
	g = preload("res://game/match.gd").new()
	g.configure("quick",75,0)
	root.add_child(g)
	g.set_physics_process(false)
	g.moment.connect(func(kind,_i): heard.append(kind))
	g.open_play()
	g.knockout = knockout
	g.second_half = second
	g.minute = g.whistle.limit()-10
	g.whistle.fresh()
	g.whistle.rng.seed = 5
	seed(5)
	for i in 22:
		g.players[i].position = Vector3(-45+i%11*2,0,30 if i < 11 else -30)
		g.velocity[i] = Vector3.ZERO
	g.players[11].position = Vector3(51,0,0)
	g.players[0].position = Vector3(-51,0,0)
	g.controlled = 4
	g.delay = 0

func play(ticks: int, until := func(): return false):
	for t in ticks:
		g._physics_process(DT)
		if until.call(): return t
	return ticks

func done() -> bool: return g.over or "half" in heard or "extra" in heard

## The time is up now, with somebody on the ball somewhere.
func up(who: int, at: Vector3, speed := Vector3.ZERO):
	g.whistle.agree(3)
	g.minute = g.whistle.due()+.001
	g.players[who].position = at
	g.facing[who] = g.forward(who)
	g.players[who].basis = Basis.looking_at(g.forward(who))
	g.velocity[who] = speed
	g.controlled = who if who < 11 else 4
	g.give(who,at+g.forward(who)*.5)
	g.delay = 0
	g.hold = .4

func run():
	preload("res://game/controls.gd").install()
	notebook()
	boards()
	labels()
	attacks()
	pieces()
	goals()
	extra()
	ending()
	whole()
	await screen()
	print("Clock: costs, boards by score, no whistle in an attack, last corner, goals, extra time, the end and the screen passed")
	quit()

func notebook():
	fresh()
	var w = g.whistle
	# Throw-ins, corners, goal kicks and ordinary fouls are part of the game.
	for kind in ["corner","foul","offside","freekick","shot","save","tackle","miss","post"]: w.note(kind,9)
	for what in ["Throw in","Corner","Goal kick"]: w.restart(0)
	assert(w.lost.is_empty())
	# A goal costs what goes beyond half a minute.
	g.home = 1
	w.note("goal",9)
	assert(w.lost.goals >= 18 and w.lost.goals <= 58)
	# Whoever is still behind fetches the ball.
	fresh()
	g.home = 1
	g.away = 3
	g.whistle.note("goal",9)
	assert(g.whistle.lost.goals < 9)
	# Three at once are one stop.
	fresh()
	for i in [3,4,5]: g.whistle.note("sub",i)
	assert(g.whistle.lost.changes < 60)
	g.minute += 5
	g.whistle.note("sub",6)
	assert(g.whistle.lost.changes > 44)
	# At a kick-off they cost nothing.
	fresh()
	g.whistle.quiet = true
	g.whistle.note("sub",3)
	assert(g.whistle.lost.is_empty())
	g.whistle.quiet = false
	# One goal ahead near the end somebody takes their time, and only they do.
	g.home = 1
	g.minute = 82
	g.whistle.restart(1)
	assert(g.whistle.lost.is_empty() and g.whistle.wastes(0) and not g.whistle.wastes(1))
	g.whistle.restart(0)
	assert(g.whistle.lost.has("time wasting"))
	# What happens after the board comes on top of it, unless it is decided.
	fresh()
	g.whistle.agree(3)
	g.whistle.note("injury",9)
	assert(g.whistle.more > 45)
	fresh()
	g.home = 5
	g.whistle.agree(1)
	g.whistle.note("injury",9)
	assert(g.whistle.more == 0)

func boards():
	# The same afternoon with another score.
	var mean := {}
	for lead in 7:
		var sum := 0
		for n in 80:
			fresh() if n == 0 else g.whistle.fresh()
			g.home = lead
			g.whistle.lost = {"changes":g.whistle.rng.randf_range(60,190),"goals":g.whistle.rng.randf_range(0,60)+lead*8.0,"cards":g.whistle.rng.randf_range(0,60)}
			var many: int = g.whistle.minutes()
			assert(many <= 2 if lead >= 3 else many >= 2 and many <= 5 if lead == 2 else many >= 3 and many <= 9,"%d minutes at %d"%[many,lead])
			sum += many
		mean[lead] = sum/80.0
	assert(mean[0] > 4 and mean[1] > 4 and mean[2] < mean[1] and mean[3] < mean[2] and mean[6] < 1.5,"%s"%mean)
	# A quiet first half gets one or two, a rough one more.
	fresh(false)
	g.minute = 40
	assert(g.whistle.minutes() in [1,2])
	g.whistle.lost = {"injuries":200.0}
	assert(g.whistle.minutes() in [4,5,6])
	# A short match and a long one get the same board for the same events.
	for length in [180.0,720.0]:
		fresh()
		g.duration_seconds = length
		g.whistle.base = 100.0
		g.whistle.lost = {"changes":120.0}
		assert(g.whistle.minutes() == 4)
	# It is shown just before the time.
	fresh()
	g.minute = 89.3
	play(4)
	assert(not g.whistle.up and "added" not in heard)
	g.minute = 89.62
	play(2)
	assert(g.whistle.up and g.added_time >= 3 and heard.count("added") == 1 and g.whistle.board > 0)

func labels():
	fresh(false)
	g.minute = 30.2
	assert(g.whistle.label() == "31")
	g.minute = 46.4
	assert(g.whistle.label() == "45+2")
	fresh()
	g.minute = 93.1
	g.record_event("goal",9)
	assert(g.incidents.back().label == "90+4" and g.incidents.back().minute == 94)
	g.extra_period = 1
	g.minute = 105.5
	assert(g.whistle.label() == "105+1")

func attacks():
	for second in [false,true]:
		# The ball in midfield: that is it.
		fresh(second)
		up(6,Vector3(-5,0,3))
		play(3)
		assert(done() and g.whistle.why == "neutral" and "last" not in heard,g.whistle.why)
		# In the last third they may finish it.
		fresh(second)
		up(9,Vector3(30,0,4),Vector3(3,0,0))
		Input.action_press("right")
		play(30)
		Input.action_release("right")
		assert(not done() and "last" in heard and g.whistle.last.team == 0)
		# The clock goes on in real seconds meanwhile.
		assert(g.whistle.overtime() < 3.2)
		# Somebody of the other side wins it.
		g.players[14].position = g.spot(9)+Vector3(2,0,0)
		g.give(14,g.spot(14))
		play(40,done)
		assert(done() and g.whistle.why == "cleared" and g.whistle.late,g.whistle.why)
	# It also works the other way round.
	fresh()
	up(20,Vector3(-32,0,0),Vector3(-3,0,0))
	g.whistle.blows(DT)
	assert(g.whistle.last.team == 1)
	# Hit away far and high.
	fresh()
	up(9,Vector3(40,0,0))
	g.whistle.blows(DT)
	g.possession = -1
	g.last_touch = 15
	g.lofted = true
	g.rolling_pass = false
	g.ball.position = Vector3(36,2,0)
	g.flight = Vector3(-24,8,3)
	assert(play(90,done) < 80 and g.whistle.why == "cleared",g.whistle.why)
	# The goalkeeper has it.
	fresh()
	up(9,Vector3(40,0,0))
	g.whistle.blows(DT)
	g.give(11,Vector3(50.5,0,0))
	play(60,done)
	assert(done() and g.whistle.why == "saved",g.whistle.why)
	# On the way with nobody but two in front, still in the own half. With six in front not.
	for many in [2,6]:
		fresh()
		for k in many: g.players[12+k].position = Vector3(25,0,-12+k*4)
		for k in range(12+many,22): g.players[k].position = Vector3(-30,0,-30+k)
		up(9,Vector3(-6,0,0),Vector3(6,0,0))
		g.whistle.blows(DT)
		assert(g.whistle.last.is_empty() == (many == 6),"%d in front"%many)
	# A shot in the air is waited for.
	fresh()
	up(9,Vector3(10,0,0))
	g.possession = -1
	g.last_shot = 9
	g.shot_age = .2
	g.last_touch = 9
	assert(not g.whistle.blows(DT))
	# Nobody plays round the box for ever.
	fresh()
	up(9,Vector3(24,0,20))
	var t := 0.0
	while not done() and t < 40:
		g.players[9].position = Vector3(24,0,20)
		if g.possession != 9: g.give(9,Vector3(24.5,0,20))
		g.whistle.blows(DT)
		if g.whistle.why == "long": break
		t += DT
	assert(t > 9 and t < 14,"%.1f seconds"%t)

func pieces():
	# One last corner, no second one.
	fresh()
	up(9,Vector3(40,0,10))
	g.whistle.blows(DT)
	g.breaks.begin("Corner",0,Vector3(51,0,33))
	g.breaks.age = 1.0
	assert(not g.whistle.stops_here())
	assert(g.whistle.grants("corner",0,Vector3(51,0,33)) and not g.whistle.grants("corner",0,Vector3(51,0,-33)))
	# Throw-ins and goal kicks are not waited for.
	for what in [["Goal kick",1],["Throw in",0],["Corner",1]]:
		fresh()
		up(9,Vector3(40,0,10))
		g.whistle.blows(DT)
		g.breaks.begin(what[0],what[1],Vector3(47,0,30))
		play(60,done)
		assert(done() and g.whistle.why == "out","%s"%[what])
	# A penalty always. A free kick only from where it is dangerous.
	fresh()
	up(9,Vector3(40,0,0))
	assert(g.whistle.grants("penalty",0,Vector3(41,0,0)) and g.whistle.grants("penalty",1,Vector3(-41,0,0)))
	g.breaks.begin("Free kick",0,Vector3(-10,0,0),6)
	play(60,done)
	assert(done())
	fresh()
	up(9,Vector3(30,0,0))
	g.whistle.blows(DT)
	g.breaks.begin("Free kick",0,Vector3(30,0,0),9)
	g.breaks.age = 1.0
	assert(not g.whistle.stops_here())

func goals():
	# In the last attack there is no kick-off any more.
	fresh()
	up(9,Vector3(46,0,0))
	g.whistle.blows(DT)
	g.possession = -1
	g.last_touch = 9
	g.ball.position = Vector3(52.8,.5,0)
	g.boundary()
	assert(g.home == 1 and g.message == "GOAL!")
	heard = []
	play(400,done)
	assert(g.over and g.whistle.why == "goal" and "kickoff" not in heard)
	# With time left there is one, and a little more is added.
	fresh()
	g.whistle.agree(4)
	g.minute = 91
	g.last_touch = 9
	g.ball.position = Vector3(52.8,.5,0)
	g.boundary()
	assert(g.whistle.more > 10)
	heard = []
	play(400,func(): return "kickoff" in heard)
	assert(not g.over and "kickoff" in heard)

func extra():
	fresh(true,true)
	up(6,Vector3(-5,0,3))
	play(3)
	assert(g.extra_period == 1 and not g.over and g.minute == 90 and not g.whistle.up and g.whistle.limit() == 105)
	# Both legs count for the board.
	g.carry = [3,0]
	assert(g.whistle.lead() == 3)

func ending():
	fresh()
	g.whistle.linger = 2.0
	g.home = 2
	var ends := []
	g.finished.connect(func(h,a,_g,_a): ends.append([h,a]))
	up(6,Vector3(-5,0,3))
	play(3)
	assert("full" in heard and ends.is_empty() and g.whistle.closing > 0)
	var at: float = g.minute
	play(60)
	assert(ends.is_empty() and g.minute == at)
	play(80)
	assert(ends == [[2,0]] and g.over)

## Matches to the end by themselves, with boards that fit the score.
func whole():
	for n in 2:
		fresh(false)
		g.configure("ai",74,0)
		g.minute = 40
		g.duration_seconds = 60
		seed(n+2)
		var boards_ := []
		var t := 0
		while not g.over and t < 9000:
			g.controlled = -1
			g._physics_process(DT)
			if "added" in heard:
				heard.erase("added")
				boards_.append([g.added_time,g.whistle.lead()])
			t += 1
		assert(g.over and boards_.size() == 2 and boards_[0][0] in range(1,7),"%s after %d"%[boards_,t])
		assert(g.whistle.overtime() < g.added_time+g.whistle.more/60.0+1.5)

func screen():
	g.free()
	g = null
	var a = load("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	a.start_game("quick")
	a.game.set_physics_process(false)
	a.hud()
	var it = a.game
	it.second_half = true
	it.minute = 92.5
	it.whistle.agree(4)
	a.matchday.tick(a,.1)
	assert(a.clock_label.text == "90:00")
	a.added._process(.5)
	assert(a.added.visible and a.added.plate > 0 and a.added.sign_ == 0)
	it.whistle._let_go_on(0)
	a.added._process(.5)
	assert(a.added.sign_ > 0)
	it.minute = 67.5
	a.matchday.tick(a,.1)
	assert(a.clock_label.text == "67:30")
	it.record_event("goal",9)
	it.minute = 91.2
	it.record_event("goal",9)
	assert(a.matchday.scorers(a,0)[0][1] == "68′, 90+2′")
	# Every sentence that is asked for has been recorded.
	var lines: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/voice.json")).lines
	for key in ["added.1","added.2","added.3","added.4","added.5","added.6","added.7","added.8","added.none","last","last.co","end.cleared","end.saved","end.goal"]: assert(lines.has(key) and lines[key].size(),key)
