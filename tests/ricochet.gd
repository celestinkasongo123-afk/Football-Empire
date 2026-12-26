extends SceneTree
# Shots that hit somebody, crosses that are charged down, balls over the touchline, and the
# rhythm of a team that builds up.
const DT := 1.0/60
const ME := 9
const HIM := 14
var g
var heard := []

func _initialize(): run.call_deferred()

func fresh(mode := "ai"):
	if g == null:
		g = preload("res://game/match.gd").new()
		g.configure(mode,75,0)
		root.add_child(g)
		g.set_physics_process(false)
		g.open_play()
		g.moment.connect(func(kind,i): heard.append([kind,i]))
	g.minute = 5.0
	g.restart = -1
	g.message = ""
	g.home = 0
	g.away = 0
	g.kickoff(0)
	g.delay = 0
	g.sets.clear()
	g.controlled = -1
	heard.clear()
	for p in g.players: p.event = ""
	for i in 22: if i%11: g.players[i].position = Vector3(-48+i%11*2,0,30 if i < 11 else -30)

func play(ticks: int, until := Callable()) -> bool:
	for t in ticks:
		g._physics_process(DT)
		if until.is_valid() and until.call(): return true
	return false

func said(kind: String) -> bool: return heard.any(func(h): return h[0] == kind)

func run():
	preload("res://game/controls.gd").install()
	shots()
	crosses()
	by_the_line()
	toes()
	rhythm()
	daring()
	support()
	patience()
	print("Blocked and deflected shots, charged down crosses, throw-ins from tackles, loose balls, a calm build-up and dribblers who dare passed")
	quit()

func shots():
	var blocked := 0
	var bent := 0
	var own := 0
	for n in 60:
		fresh()
		g.flair.seed = n*131
		g.players[ME].position = Vector3(32,0,0)
		g.players[HIM].position = Vector3(35.5,0,randf_range(-.25,.25))
		g.give(ME,Vector3(32.4,0,0))
		g.velocity[ME] = Vector3(3,0,0)
		g.shoot(ME)
		assert(g.players[HIM].event in ["reach","lunge"],"A leg goes out")
		var shot: Vector3 = g.flight
		play(12)
		if g.ricochet.struck.has(HIM):
			if said("block"):
				blocked += 1
				assert(g.last_touch == HIM and g.shot_age < 0 and g.flight.length() < 12)
			elif said("deflect"):
				bent += 1
				assert(g.flight.length() > 8 and g.flight.angle_to(shot) > .03)
		play(90,func(): return g.message == "GOAL!" or g.breaks.waiting())
		for i in range(11,22): own += g.stats[i].own_goals
	assert(blocked > 12 and bent > 5,"%d blocked, %d bent"%[blocked,bent])
	assert(own <= 1,"A shot on target stays the striker's goal: %d"%own)
	# Nobody in the way: nothing happens to it.
	fresh()
	g.players[ME].position = Vector3(32,0,0)
	g.give(ME,Vector3(32.4,0,0))
	g.shoot(ME)
	play(10)
	assert(g.ricochet.struck.is_empty() and not said("block"))

func crosses():
	var down := 0
	var out := 0
	for n in 40:
		fresh()
		g.flair.seed = n*77
		g.players[8].position = Vector3(40,0,26)
		g.players[ME].position = Vector3(42,0,0)
		g.players[HIM].position = Vector3(40.3,0,24.3)
		g.give(8,Vector3(40,0,25.7))
		g.exempt = true
		assert(g.try_cross(8))
		if said("block"):
			down += 1
			assert(g.last_touch == HIM and g.target < 0)
			if play(150,func(): return g.breaks.waiting() or g.possession >= 0) and g.breaks.waiting():
				out += 1
				assert(g.breaks.team == 0,"Theirs last")
	assert(down > 8 and down < 34 and out > 2,"%d charged down, %d of them out"%[down,out])

func by_the_line():
	var out := 0
	for n in 200:
		fresh() if n%50 == 0 else null
		g.ball.position = Vector3(5,.11,31)
		var way: Vector3 = g.ricochet.by_the_line(Vector3(-4,0,0))
		if way.z > 2: out += 1
		g.ball.position = Vector3(5,.11,3)
		assert(g.ricochet.by_the_line(Vector3(-4,0,0)) == Vector3(-4,0,0))
	assert(out > 70 and out < 170,str(out))
	# Out of the own corner and into the stands.
	var gone := 0
	for n in 30:
		fresh()
		g.flair.seed = n*53
		g.players[HIM].position = Vector3(44,0,27)
		g.give(HIM,Vector3(44,0,27))
		if g.ricochet.to_touch(HIM):
			if play(200,func(): return g.breaks.waiting()) and g.breaks.kind == "Throw in" and g.breaks.team == 0: gone += 1
	assert(gone > 6,str(gone))

func toes():
	var kept := [0,0]
	for good in 2:
		for n in 60:
			fresh()
			g.flair.seed = n*19
			g.attributes[HIM].defending = 92.0 if good else 45.0
			g.players[HIM].position = Vector3(10,0,.8)
			g.ball.position = Vector3(10,.11,0)
			g.possession = -1
			g.last_touch = 8
			g.target = ME
			g.rolling_pass = true
			g.flight = Vector3(12,0,0)
			if not g.ricochet.toe(HIM): kept[good] += 1
			else: assert(g.last_touch == HIM and g.possession < 0 and g.target < 0)
	assert(kept[1] > kept[0]+8,"Good defenders keep it: %s"%[kept])

func rhythm():
	# Nothing pressing in the own half: a jog. Won it a moment ago: they go.
	var pace := []
	for quick in [false,true]:
		fresh()
		for i in range(1,11): g.players[i].position = g.SHAPE[g.slot_for(i)]+Vector3(-14,0,0)
		for i in range(12,22): g.players[i].position = Vector3(20,0,-20+(i-12)*4)
		g.give(2,g.spot(2))
		var sum := 0.0
		for t in 50:
			g.turnover = 3.0 if quick else 0.0
			g.hold = .3
			g._physics_process(DT)
		for i in range(5,11): sum += g.velocity[i].length()/6.0
		pace.append(sum)
		assert(g.craft.calm(0) == not quick)
	assert(pace[1] > pace[0]*1.25,"%s"%[pace])

func daring():
	var dared := [0,0]
	for good in 2:
		for n in 80:
			fresh() if n == 0 else null
			g.craft.brave = {}
			g.flair.seed = n*7
			g.players[8].position = Vector3(26,0,-20)
			g.attributes[8].control = 92.0 if good else 60.0
			g.attributes[8].pace = 90.0 if good else 60.0
			g.hold = .4
			if g.craft.dares(8): dared[good] += 1
	assert(dared[1] > 45 and dared[0] < 20,"%s"%[dared])
	g.players[8].position = Vector3(-40,0,0)
	g.craft.brave = {}
	assert(not g.craft.dares(8),"Not in front of the own goal")

func support():
	# The one on the ball waits: somebody comes short, somebody runs behind them.
	var came := 0
	var ran := 0
	for n in 8:
		fresh()
		g.flair.seed = n*41
		for i in range(1,11): g.players[i].position = g.SHAPE[g.slot_for(i)]+Vector3(24,0,0)
		for i in range(12,22): g.players[i].position = Vector3(36,0,-24+(i-12)*5)
		g.give(5,Vector3(2,0,0))
		g.players[5].position = Vector3(1.6,0,0)
		g.controlled = 5
		var near := 0.0
		for t in 200:
			g.controlled = 5
			g._physics_process(DT)
			if g.possession != 5: break
			if not g.craft.offers[0].is_empty():
				var j: int = g.craft.offers[0].by
				assert(j != 5 and j%11 != 0)
				if g.spot(j).distance_to(g.spot(5)) < 14: near = 1.0
			if not g.craft.runs[0].is_empty(): ran += 1
		came += int(near)
	assert(came > 4 and ran > 60,"%d came, %d steps of a run"%[came,ran])

func patience():
	# A team that sits off waits for a while, and then comes for the ball.
	# How long differs a lot, so there are six of them, always the same.
	var waited := 0.0
	var long := 0
	for n in 6:
		fresh()
		seed(n*17+1)
		g.flair.seed = n
		g.plans[1] = g.Styles.ALL.counter
		g.players[2].position = Vector3(-40,0,-20)
		g.give(2,Vector3(-39.6,0,-20))
		waited = 0.0
		for t in 60*26:
			g.controlled = 2
			if g.possession == 2: g.hold = 1.0
			g._physics_process(DT)
			if g.possession != 2: break
			waited += DT
		assert(waited < 25.0,"Nobody came in %.1f s"%waited)
		long += int(waited > 4.0)
	assert(long >= 3,"%d of 6 waited"%long)
	g.plans[1] = g.Styles.ALL.balanced
	# Your own goalkeeper has eight seconds.
	fresh()
	g.players[0].position = Vector3(-47,0,0)
	g.players[1].position = Vector3(-34,0,-20)
	g.players[4].position = Vector3(-34,0,20)
	g.give(0,Vector3(-46.7,0,0))
	g.cradled = 0
	waited = 0.0
	for t in 60*20:
		if g.possession != 0: break
		g.controlled = 0
		g._physics_process(DT)
		waited += DT
	assert(waited > 7.5 and waited < 14.0,"%.1f"%waited)
	# Standing still is no way to keep it, and rarely a foul.
	var lost := 0
	var fouled := 0
	for n in 40:
		fresh()
		g.flair.seed = n*17
		seed(n*31)
		g.players[ME].position = Vector3(5,0,0)
		g.give(ME,Vector3(5.4,0,0))
		g.players[HIM].position = Vector3(8,0,0)
		for t in 300:
			g.controlled = ME
			g._physics_process(DT)
			if g.tackles.stopped() or not g.tackles.pending.is_empty():
				fouled += 1
				break
			if g.possession != ME:
				lost += 1
				break
	print("Standing still: lost %d, fouled %d of 40"%[lost,fouled])
	assert(lost > 24 and fouled < 12)
