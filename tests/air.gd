extends SceneTree
# High balls in open play: who goes, who wins it, and what happens with the header.
const DT := 1.0/60
const RED := 9
const BLUE := 15
var g

func _initialize(): run.call_deferred()

# One match for all of it, put back to the start each time.
func fresh():
	if g == null:
		g = preload("res://game/match.gd").new()
		g.configure("quick",75,0)
		root.add_child(g)
		g.set_physics_process(false)
		g.open_play()
		g.set_meta("attributes",g.attributes.duplicate(true))
	g.attributes.assign(g.get_meta("attributes").duplicate(true))
	for row in g.stats: for key in row: if key != "rating" and key != "minutes": row[key] = 0
	g.shots = [0,0]
	g.minute = 5.0
	g.energy.fill(1.0)
	g.restart = -1
	g.message = ""
	g.kickoff(0)
	g.delay = 0
	g.controlled = 1
	g.sets.clear()
	g.air.rest = 0.0
	for p in g.players: p.event = ""
	for i in 22: if i%11: g.players[i].position = Vector3(-48+i%11*2,0,30 if i < 11 else -30)

func play(ticks: int, until := Callable()) -> bool:
	for t in ticks:
		g._physics_process(DT)
		if until.is_valid() and until.call(): return true
	return false

func tap(key: String, ticks := 4):
	Input.action_press(key)
	await physics_frame
	play(1)
	await physics_frame
	play(ticks-1)
	Input.action_release(key)
	await physics_frame
	play(1)

# A long ball from the back with one of each side under it.
func high(to: Vector3, from := Vector3(-28,0,2)):
	fresh()
	g.players[3].position = from
	g.give(3,from)
	g.controlled = 1
	g.players[RED].position = to+Vector3(-1.8,0,.5)
	g.players[BLUE].position = to+Vector3(1.8,0,-.5)
	g.target = RED
	g.loft(3,to-from,false)
	g.target = RED
	# On a flat path the ball is at head height a few metres before it lands.
	g.air.look(DT)
	g.players[RED].position = g.air.at+Vector3(-1.8,0,.5)
	g.players[BLUE].position = g.air.at+Vector3(1.8,0,-.5)

func run():
	preload("res://game/controls.gd").install()
	duels()
	in_the_box()
	diving()
	await yours()
	poses()
	print("Headed duels, clearances, flicks, knock-downs, headers on goal and the jump itself passed")
	quit()

func duels():
	var won := [0,0]
	var after := {}
	for n in 24:
		high(Vector3(-2,0,2))
		g.air.rng.seed = n
		assert(play(20,func(): return g.air.contested))
		assert(g.air.who == [RED,BLUE] and g.air.fights(RED) and g.air.at.distance_to(Vector3(-2,0,2)) < 5.5,str(g.air.at))
		var before: Array = [g.stats[RED].aerials,g.stats[BLUE].aerials]
		var up := {}
		var done := play(150,func():
			for i in [RED,BLUE]: if g.players[i].event in ["header","jump"]: up[i] = true
			return g.stats[RED].aerials+g.stats[BLUE].aerials > 0)
		if not done: continue
		assert(up.has(RED) and up.has(BLUE),"Both jump %d %s"%[n,up])
		var team := 0 if g.stats[RED].aerials > before[0] else 1
		won[team] += 1
		if g.tackles.stopped(): continue
		assert(g.possession < 0 and g.ball.position.y > 1.2 and g.last_touch in [RED,BLUE],"Headed on, not caught")
		after[g.players[g.last_touch].event] = true
		play(120)
	assert(won[0] > 4 and won[1] > 4,"Either can win it: %s"%[won])
	assert(after.has("header"))
	# The better and taller one wins more often.
	won = [0,0]
	for n in 20:
		high(Vector3(-2,0,2))
		g.attributes[BLUE].defending = 94.0
		g.attributes[RED].defending = 45.0
		g.attributes[RED].finishing = 45.0
		play(150,func(): return g.stats[RED].aerials+g.stats[BLUE].aerials > 0)
		won[1] += g.stats[BLUE].aerials
		won[0] += g.stats[RED].aerials
	assert(won[1] > won[0]*2,"%s"%[won])
	# Nobody near: taken down with the chest or the foot.
	var calm := 0
	for n in 8:
		high(Vector3(-2,0,2))
		g.players[BLUE].position = Vector3(40,0,-25)
		if play(200,func(): return g.possession == RED): calm += 1
		assert(g.stats[RED].aerials == 0)
	assert(calm > 4,"%d of 8"%calm)

func in_the_box():
	var shots := 0
	var cleared := 0
	# About one in five goes on goal, so it takes some to say anything.
	for n in 60:
		high(Vector3(43,0,2),Vector3(36,0,28))
		var kept: int = g.shots[0]
		play(170,func(): return g.stats[RED].aerials+g.stats[BLUE].aerials > 0 or g.shots[0] > kept)
		if g.shots[0] > kept:
			shots += 1
			assert(g.shot_kind == "header" and g.last_shot == RED)
		elif g.stats[BLUE].aerials: cleared += 1
	assert(shots > 4 and cleared > 12,"%d headers on goal, %d cleared"%[shots,cleared])

func diving():
	# Just out of reach of a runner in front of goal. Your own needs the button.
	var dived := 0
	var headed := 0
	for n in 30:
		fresh()
		g.players[RED].position = Vector3(42,0,0)
		g.players[8].position = Vector3(40,0,20)
		g.velocity[RED] = Vector3(6,0,1.0)
		g.players[RED].rotation.y = -PI/2
		g.possession = -1
		g.last_touch = 8
		g.lofted = true
		g.target = RED
		g.landing = Vector3(45,0,-2)
		g.ball.position = Vector3(44.3,1.45,3.2)
		g.flight = Vector3(.5,-.3,-9)
		g.air.rng.seed = n*911
		g.air.tried = -1
		if n >= 20: g.controlled = RED
		if not play(20,func(): return g.players[RED].event == "plunge"): continue
		dived += 1
		assert(n < 20 and g.tackles.down(RED) and g.shots[0] == 0,"The ball is still on its way")
		play(26)
		if g.shots[0] == 1 and g.shot_kind == "header" and g.last_shot == RED: headed += 1
		play(150)
		assert(not g.tackles.down(RED) and g.players[RED].event != "plunge")
	assert(dived > 3 and dived < 17 and headed > dived/2,"%d of 20, %d headed"%[dived,headed])

func yours():
	# Your button decides what your header does.
	var seen := {}
	for key in ["shoot","pass_ball","lob",""]:
		for n in 8:
			high(Vector3(34,0,2),Vector3(18,0,26))
			g.controlled = RED
			g.attributes[RED].finishing = 99.0
			g.attributes[BLUE].defending = 30.0
			g.exempt = true
			assert(play(200,func(): return g.air.eta > 0 and g.air.eta < .30 or g.possession >= 0))
			# Where they are when the ball comes down.
			g.players[8].position = g.spot(RED)+Vector3(-3,0,-6)
			g.players[10].position = g.spot(RED)+Vector3(-2,0,9)
			if key != "":
				Input.action_press(key)
				await physics_frame
			var shot: int = g.shots[0]
			play(40,func(): return g.stats[RED].aerials > 0)
			if key != "":
				Input.action_release(key)
				await physics_frame
			if g.stats[RED].aerials == 0: continue
			if g.shots[0] > shot: seen[key] = "goal"
			elif g.target >= 0: seen[key] = "mate"
	assert(seen.get("shoot","") == "goal" and seen.get("pass_ball","") == "mate" and seen.get("lob","") == "mate" and seen.get("","") == "mate",str(seen))

func poses():
	# Off the ground at the ball, back on it at the end, nobody sinks in.
	var p = g.players[RED]
	for kind in ["header","flickon","jump","nod"]:
		p.action(kind)
		p.elapsed = 0.0
		var top := -INF
		var low := INF
		for t in 62:
			p.animate(0,DT,false)
			for f in 2:
				var y: float = p.feet[f].global_position.y
				low = minf(low,y)
				if p.event == kind and absf(p.elapsed-.40) < .03: top = maxf(top,y)
		assert(low > .02 and p.event == "",kind+" "+str(low))
		if kind != "nod": assert(top > .30,"%s only gets %.2f up"%[kind,top])
