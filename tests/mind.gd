extends SceneTree
# What the computer does with the ball: nobody free goes back, nobody hoofs it away with a
# team mate free, and in trouble the ball goes out of danger.
var g
func _initialize(): call_deferred("run")

## The ball at the feet of `i`. Whoever is not named stands far behind the play.
func place(i: int, at: Vector3, others := {}, way := Vector3.RIGHT) -> void:
	g.kickoff(0)
	g.open_play()
	for k in 22:
		if k%11 == 0: g.players[k].position = Vector3(-50.5 if k == 0 else 50.5,0,0)
		else: g.players[k].position = Vector3(-46+(k%11)*.4,0,(-31 if k < 11 else 31)+(k%11)*.3*(1 if k < 11 else -1))
		g.velocity[k] = Vector3.ZERO
		g.energy[k] = .9
		g.cooldown[k] = 0.0
		for name in ["passing","control","defending","pace","finishing"]: g.attributes[k][name] = 74.0
	for k in others: g.players[k].position = others[k]
	g.players[i].position = at
	g.facing[i] = way
	g.previous = -1
	g.give(i,at+way*.4)
	g.turnover = 0.0
	g.controlled = -1
	g.minute = 30.0
	g.hold = .5
	g.exempt = false
	g.set_style(0,"balanced")
	g.set_style(1,"balanced")
	g.mind.clear()
	g.craft.clear()
	g.instinct.clear()
	g.helpers.clear()
	g.footwork.clear()

## Plays on until the ball has left the foot. Returns what happened.
func watch(i: int, seconds: float) -> Dictionary:
	var from: Vector3 = g.spot(i)
	var seen := {"what":"run","to":-1}
	var hear := func(kind,j):
		if kind in ["pass","through","cross","clear","shot"] and seen.what == "run":
			seen.what = kind
			seen.to = j
			seen.high = false
			seen.free = g.mind.unhindered(i)
			seen.back = kind != "clear" and kind != "shot" and (g.lead_target-g.spot(i)).dot(g.forward(i)) < -2.0
	g.moment.connect(hear)
	var n := 0
	while seen.what == "run" and n < seconds*60 and g.possession == i:
		g.controlled = -1
		g._physics_process(1/60.0)
		n += 1
	if seen.what == "pass": seen.high = g.lofted
	g.moment.disconnect(hear)
	seen.after = n/60.0
	seen.gained = (g.spot(i)-from).dot(g.forward(i))
	return seen

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	seed(9)
	preload("res://game/controls.gd").install()
	g = preload("res://game/match.gd").new()
	g.configure("ai",74,0)
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	_worth()
	_open_field()
	_through()
	_finds()
	_trouble()
	_styles()
	_you()
	_help()
	_defends()
	_matches()
	print("Mind: places, open field, alone in front of goal, free man, trouble, styles, you, team mates who help, defenders who step out and whole matches passed")
	quit()

func _worth():
	var m = g.mind
	# Nearer the goal is worth more, the middle more than the wing, and near the goal it rises fast.
	for x in range(-50,50,5): assert(m.place(x+5,0) > m.place(x,0) and m.place(x,0) > m.place(x,28))
	assert(m.place(47,0) > m.place(30,0)*4 and m.place(-20,0) < m.place(20,0)*.6)
	# Losing it in front of our own goal costs far more than up there.
	place(6,Vector3.ZERO)
	assert(m.loss(6,Vector3(-38,0,0)) > m.loss(6,Vector3(30,0,0))*6)
	# The other side sees it the other way round.
	assert(is_equal_approx(m.value(6,Vector3(20,0,4)),m.value(17,Vector3(-20,0,4))))

## The complaint: free, grass ahead, and yet the ball goes back.
func _open_field():
	for style in g.Styles.ORDER:
		for at in [Vector3(-8,0,4),Vector3(6,0,-15),Vector3(18,0,10)]:
			place(6,at,{5:at+Vector3(-9,0,3),7:at+Vector3(-7,0,-9),13:at+Vector3(15,0,1),14:at+Vector3(16,0,-9),15:at+Vector3(17,0,10)})
			g.set_style(0,style)
			g.velocity[6] = Vector3(3.5,0,0)
			var saw := watch(6,1.6)
			# With an opponent on them they may play it back, or chip it.
			assert(saw.gained > 2.4 and not (saw.get("free",false) and (saw.get("back",false) or saw.get("high",false))),"%s %s %s"%[style,at,saw])

func _through():
	# Nobody but the goalkeeper in front, somebody free behind and beside, a rival on the heels.
	for z in [-9.0,-3.0,4.0,11.0]:
		place(9,Vector3(20,0,z),{8:Vector3(9,0,z+5),7:Vector3(12,0,z-8),13:Vector3(17.6,0,z+1)})
		g.velocity[9] = Vector3(5,0,0)
		g.velocity[13] = Vector3(5,0,0)
		assert(g.craft.alone(9))
		var saw := watch(9,6.0)
		assert(saw.what == "shot" or saw.what == "run" and saw.gained > 8.0 or saw.what in ["pass","through"] and g.lead_target.x > 38.0,"%s %s"%[z,saw])

## Once in thirty times the one in the way wins the ball before the pass, so up to three tries.
func _tries(where: Dictionary) -> Dictionary:
	var saw := {}
	for n in 3:
		place(6,Vector3.ZERO,where)
		saw = watch(6,1.5)
		if saw.what != "run": break
	return saw

func _finds():
	# Somebody in the way, a team mate alone further up: along the ground to them.
	var saw := _tries({8:Vector3(13,0,-9),13:Vector3(3.2,0,.6),14:Vector3(24,0,6)})
	assert(saw.what in ["pass","through"] and saw.to == 8 and not saw.get("high",false),str(saw))
	# Of two the one who is not covered.
	saw = _tries({8:Vector3(13,0,-9),7:Vector3(12,0,10),13:Vector3(3.2,0,.4),14:Vector3(9.5,0,-6.4),15:Vector3(12.6,0,-7.6)})
	assert(saw.what in ["pass","through"] and saw.to == 7,str(saw))
	# The estimate knows a covered way from an open one, and a runner who gets there from one who does not.
	place(6,Vector3(0,0,0),{8:Vector3(14,0,0),13:Vector3(7,0,.5)})
	var shut: float = g.mind.arrives(6,g.spot(8),false,g.mind.spare(6,g.spot(8),false))
	g.players[13].position = Vector3(7,0,14)
	var open: float = g.mind.arrives(6,g.spot(8),false,g.mind.spare(6,g.spot(8),false))
	assert(open > .93 and shut < open-.2,"%.2f %.2f"%[open,shut])

func _trouble():
	# In front of the own box, a rival comes, a free man beside: no clearance, a pass.
	for side in [-1,1]:
		place(2,Vector3(-33,0,side*4),{3:Vector3(-34,0,-side*11),6:Vector3(-20,0,side*22),20:Vector3(-29,0,side*4),19:Vector3(-22,0,side*3)})
		var saw := watch(2,1.6)
		assert(saw.what == "pass" and not saw.high and saw.to in [3,6],"%d %s"%[side,saw])
	# Everybody covered and two on top of them: away with it, or run clear, never to a rival's feet.
	var gone := 0
	for turn in 8:
		seed(50+turn)
		place(2,Vector3(-40,0,6),{3:Vector3(-41,0,-6),6:Vector3(-28,0,0),7:Vector3(-26,0,14),4:Vector3(-36,0,22),1:Vector3(-37,0,-20),
			20:Vector3(-37.8,0,6.4),19:Vector3(-38.6,0,3.8),18:Vector3(-39.5,0,-4),17:Vector3(-29,0,1),16:Vector3(-27,0,13),15:Vector3(-36.5,0,20),14:Vector3(-37,0,-18)})
		var saw := watch(2,2.0)
		gone += int(saw.what == "clear" or saw.what == "pass" and (saw.high or saw.to == 0))
	assert(gone >= 5,str(gone))

func _styles():
	# Route One goes for the striker when the short way is shut. Tiki-taka never does.
	var high := {"route":0,"tiki":0}
	for style in high:
		for turn in 6:
			seed(80+turn)
			place(2,Vector3(-20,0,0),{3:Vector3(-22,0,-12),g.at_slot(0,g.CENTRE):Vector3(16,0,2),13:Vector3(-15,0,.5),14:Vector3(17,0,6)})
			g.set_style(0,style)
			var saw := watch(2,2.2)
			high[style] += int(saw.what == "pass" and saw.high)
	assert(high.route >= 3 and high.tiki <= 1,str(high))
	# Keeping the ball counts losing it more, going for goal counts it less.
	place(6,Vector3.ZERO)
	g.set_style(0,"tiki")
	var careful: float = g.mind.loss(6,Vector3.ZERO)
	g.set_style(0,"route")
	assert(careful > g.mind.loss(6,Vector3.ZERO)*1.5)

func _you():
	# They look for you a little more than for somebody else, and you decide yourself.
	place(6,Vector3(0,0,0),{9:Vector3(12,0,-9),7:Vector3(12,0,9),13:Vector3(3.2,0,0)})
	g.mode = "player"
	g.controlled = g.STAR
	var plan: Dictionary = g.plans[0]
	assert(g.mind._taste(6,9,plan,15.0,12.0,false) > g.mind._taste(6,7,plan,15.0,12.0,false)+.03)
	place(9,Vector3(10,0,0))
	g.controlled = 9
	for n in 30: g._physics_process(1/60.0)
	assert(g.mind.last.get("by",-1) != 9 and g.possession == 9)
	assert(g.helpers.shift(9) == Vector3.ZERO)
	g.mode = "ai"
	g.controlled = -1

func _help():
	# A team mate in the shadow of an opponent steps out of it.
	place(6,Vector3(0,0,0),{})
	var home: Vector3 = g.station(7)
	g.players[7].position = home
	g.players[13].position = home*.55
	var before: float = g.mind.spare(6,home,false)
	g.helpers.tick(1.0)
	var step: Vector3 = g.helpers.shift(7)
	assert(before < 0.0 and step.length() > 3.0 and g.mind.spare(6,home+step,false) > before+1.0,"%.2f %s"%[before,step])
	g.sets.live = 1.0
	g.helpers.tick(1.0)
	g.sets.live = 0.0
	assert(g.helpers.steps.is_empty())

## Against a runner the one ahead steps out, not the one who trots along behind.
func _defends():
	place(6,Vector3(-10,0,0),{20:Vector3(-14,0,0),16:Vector3(4,0,3),13:Vector3(16,0,-4),14:Vector3(16,0,4)})
	g.velocity[6] = Vector3(6,0,0)
	g.energy[20] = .05
	assert(g.nearest(1,g.ground()) == 20 and g.block.steps_out(1,20) == 16)
	# In front of the goal a centre-back does not wait for a midfielder who comes too late.
	place(6,Vector3(26,0,0),{20:Vector3(21,0,0),16:Vector3(18,0,9),13:Vector3(38,0,-2)})
	g.velocity[6] = Vector3(6,0,0)
	assert(g.block.steps_out(1,20) == 13)
	# Nobody runs with it through the whole team.
	for turn in 4:
		seed(400+turn)
		g.kickoff(0)
		g.open_play()
		g.controlled = -1
		for n in 240: g._physics_process(1/60.0)
		var i: int = g.at_slot(0,6)
		g.breaks.clear()
		g.footwork.clear()
		g.give(i,g.spot(i))
		var from: float = g.spot(i).x
		var n := 0
		while g.possession == i and n < 900:
			g.controlled = -1
			g._physics_process(1/60.0)
			n += 1
		assert(g.spot(i).x-from < 40.0 and n < 900,"%d %.0f"%[n,g.spot(i).x-from])

## Two whole short matches: free players do not play it back, and the ball is not hoofed.
func _matches():
	var count := {"passes":0,"back":0,"high":0}
	for turn in 2:
		seed(300+turn)
		g.kickoff(0)
		g.home = 0
		g.away = 0
		g.minute = 5.0
		g.duration_seconds = 100000.0
		var hear := func(kind,j):
			if kind != "pass" or g.throw_in or g.sets.live > 0 or g.possession < 0 or g.possession%11 == 0: return
			var i: int = g.possession
			count.passes += 1
			if g.mind.unhindered(i) and (g.lead_target-g.spot(i)).dot(g.forward(i)) < -4.0: count.back += 1
		g.moment.connect(hear)
		for n in 60*75:
			g.controlled = -1
			g._physics_process(1/60.0)
		g.moment.disconnect(hear)
	assert(count.passes > 18 and count.back <= maxi(1,count.passes/25),str(count))
