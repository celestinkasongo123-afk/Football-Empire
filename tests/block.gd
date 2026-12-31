extends SceneTree
# How a side stands without the ball, runs into the gaps, balls behind the defence, offside,
# and who goes into the box.
const DT := 1.0/60
var g

func _initialize(): run.call_deferred()

func fresh(plan := "balanced", luck := 4):
	if g: g.free()
	g = preload("res://game/match.gd").new()
	g.configure("ai",75,0)
	root.add_child(g)
	g.set_physics_process(false)
	g.open_play()
	g.delay = 0
	g.sets.clear()
	g.controlled = -1
	seed(luck)
	g.flair.seed = luck
	for t in 2: g.set_style(t,plan)

func depth(i: int) -> float: return g.spot(i).dot(g.forward(i))

## Team 0 has the ball at a place for some seconds, and nobody may take it away.
func hold(at: Vector3, seconds: float, who := 7):
	g.players[who].position = at
	for t in roundi(seconds*60):
		g.controlled = -1
		if g.possession != who: g.give(who,g.spot(who)+Vector3(.4,0,0))
		g.hold = .1
		g.players[who].position = at
		g.velocity[who] = Vector3.ZERO
		for k in range(11,22): g.cooldown[k] = 1.0
		g._physics_process(DT)

func run():
	preload("res://game/controls.gd").install()
	line()
	block()
	box()
	gaps()
	offside()
	print("Back line, block, marking, runs into the box and behind the defence, offside passed")
	quit()

func line():
	# Four in one line, higher when the ball is far away, never on the goal line.
	var heights := []
	for x in [-20.0,5.0,34.0]:
		fresh()
		hold(Vector3(x,0,4),5.0)
		var back := []
		for i in range(12,22): if g.slot_for(i) <= 4: back.append(depth(i))
		# In front of the goal somebody steps out to the ball.
		assert(back.size() == 4 and (x > 30 or back.max()-back.min() < 5.5),"Ragged at %d: %s"%[x,back])
		heights.append((back[0]+back[1]+back[2]+back[3])/4.0)
	assert(heights[0] > heights[1]+6 and heights[1] > heights[2]+4 and heights[2] > -46,str(heights))
	# Teams that park the bus stand deeper, those who like a high line higher.
	var deep := []
	for plan in ["bus","balanced","total"]:
		fresh(plan)
		hold(Vector3(0,0,4),5.0)
		deep.append(g.block.lines[1])
	assert(deep[0] < deep[1]-3 and deep[1] < deep[2]-2,str(deep))

func block():
	# In front of the own goal most of them are between the ball and the goal.
	fresh()
	hold(Vector3(26,0,-6),6.0)
	var behind := range(12,22).filter(func(i): return g.spot(i).x > 26.0-1.0).size()
	assert(behind >= 6,"%d goal side"%behind)
	# One stays up for the counter-attack.
	assert(range(12,22).any(func(i): return depth(i) > -20.0))
	# A man in the box has somebody close. Somebody may just be on the way to him, so several
	# attacks are looked at and the middle one counts.
	var gaps := {9:[],10:[]}
	for luck in 5:
		if luck:
			fresh("balanced",4+luck)
			hold(Vector3(26,0,-6),3.0)
		for t in 100:
			g.players[9].position = Vector3(43,0,2)
			g.players[10].position = Vector3(42,0,-9)
			for i in [9,10]: g.velocity[i] = Vector3.ZERO
			hold(Vector3(26,0,-6),DT)
		for i in [9,10]: gaps[i].append(g.spot(g.nearest(1,g.spot(i))).distance_to(g.spot(i)))
	for i in [9,10]:
		gaps[i].sort()
		assert(gaps[i][2] < 5.0,"%d is free: %s"%[i,gaps[i]])
	assert(gaps[9][4] < 2.5,str(gaps[9]))
	# Whoever is far away runs, whoever is nearly there does not.
	fresh()
	hold(Vector3(26,0,0),.1)
	g.players[17].position = Vector3(-10,0,5)
	g.bound_at.fill(-1)
	assert(g.block.hurries(17))
	g.players[17].position = g.heading_for(17,true)
	g.bound_at.fill(-1)
	assert(not g.block.hurries(17))

func box():
	fresh()
	var winger: int = g.at_slot(0,8)
	var striker: int = g.at_slot(0,9)
	var other: int = g.at_slot(0,10)
	g.players[winger].position = Vector3(36,0,-24)
	for k in range(12,22): g.players[k].position = Vector3(44,0,-18+(k-12)*4)
	g.give(winger,Vector3(36.4,0,-24))
	g.assault.look()
	var near: Vector3 = g.assault.place(striker)
	var far: Vector3 = g.assault.place(other)
	assert(near != Vector3.INF and far != Vector3.INF and near.z < 0 and far.z > 3 and near.x > 38 and far.x > 38,"%s %s"%[near,far])
	assert(g.assault.place(g.at_slot(0,2)) == Vector3.INF)
	# In midfield nobody runs into the box.
	g.players[winger].position = Vector3(-5,0,-24)
	g.give(winger,Vector3(-4.6,0,-24))
	g.assault.look()
	assert(g.assault.place(striker) == Vector3.INF)

func gaps():
	# With time on the ball somebody goes between two defenders, and gets it.
	var went := 0
	var through := 0
	for n in 12:
		fresh()
		g.flair.seed = n*31
		seed(n)
		for i in range(12,22): g.players[i].position = Vector3([24.0,24.0,24.0,24.0,14,12,12,2,0,2][i-12],0,[-20.0,-6.0,6.0,20.0,0,-10,10,-20,0,20][i-12])
		g.players[g.at_slot(0,8)].position = Vector3(18,0,-16)
		g.players[g.at_slot(0,9)].position = Vector3(22,0,1)
		g.players[g.at_slot(0,10)].position = Vector3(18,0,16)
		var six: int = g.at_slot(0,6)
		g.players[six].position = Vector3(2,0,0)
		g.give(six,Vector3(2.4,0,0))
		if g.craft._channel(six):
			went += 1
			var run: Dictionary = g.craft.runs[0]
			assert(run.has("z") and g.slot_for(run.by) >= 6)
			var asked := [false]
			g.moment.connect(func(kind,_i): if kind == "through": asked[0] = true)
			for t in 170:
				g.controlled = -1
				for k in range(16,22): g.players[k].position.x = minf(g.players[k].position.x,-5.0)	# nobody presses
				g._physics_process(DT)
				if asked[0] or g.possession != six and g.possession >= 0: break
			through += int(asked[0])
	assert(went >= 10 and through >= 4,"%d runs, %d played"%[went,through])
	# Not with an opponent on their feet.
	fresh()
	g.players[6].position = Vector3(2,0,0)
	g.players[17].position = Vector3(3.2,0,0)
	g.give(6,Vector3(2.4,0,0))
	assert(not g.craft._channel(6))
	print("%d runs of 12, %d balls behind the defence"%[went,through])

func offside():
	# The computer does not see half a step. For you only those are found who are onside.
	fresh()
	for i in range(12,22): g.players[i].position = Vector3(24,0,-18+(i-12)*4)
	g.players[6].position = Vector3(5,0,0)
	g.players[9].position = Vector3(24.5,0,0)
	g.give(6,Vector3(5.4,0,0))
	g.craft.runs[0] = {"by":9,"left":2.0,"off":true,"z":0.0}
	g.controlled = -1
	assert(not g.ahead_of_line(6,9),"%s line %f, %s"%[g.spot(9),g.offside_line(6),g.craft.runs[0]])
	g.controlled = 6
	assert(g.ahead_of_line(6,9))
	g.controlled = -1
	g.players[9].position.x = 25.5
	assert(g.ahead_of_line(6,9))
	# And the flag goes up for it.
	g.players[9].position.x = 24.5
	g.exempt = false
	g.pass_to(6,9,false,true)
	assert(9 in g.flagged)
	# Nobody goes too early while you have the ball.
	g.controlled = 6
	g.give(6,Vector3(5.4,0,0))
	g.craft.runs[0] = {"by":9,"left":2.0,"off":true,"z":0.0,"eager":.9}
	assert(g.craft.dash(9).x < g.offside_line(6))
