extends SceneTree
# What the computer does with the ball: give and go, tricks, cutbacks, switches. Passes with
# power, keepers off their line and the player the switch button picks.
const DT := 1.0/60
const RED := 9
const BLUE := 15
var g

func _initialize(): run.call_deferred()

func fresh(mode := "quick"):
	if g: g.free()
	g = preload("res://game/match.gd").new()
	g.configure(mode,75,0)
	root.add_child(g)
	g.set_physics_process(false)
	g.open_play()
	g.delay = 0
	g.controlled = 1
	g.sets.clear()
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

func run():
	preload("res://game/controls.gd").install()
	one_two()
	craft()
	await power()
	keepers()
	switching()
	print("Give and go, tricks, cutbacks, switches of play, pass power, keepers off the line and switching passed")
	quit()

func one_two():
	var ran := 0
	var back := 0
	for n in 60:
		fresh("ai")
		g.controlled = -1
		g.players[18].position = Vector3(4,0,0)
		g.players[20].position = Vector3(-4,0,5)
		g.players[13].position = Vector3(20,0,0)
		for i in range(1,11): g.players[i].position = Vector3(-46,0,-20+i*4)
		g.players[5].position = Vector3(1.5,0,0)
		g.attributes[20].passing = 95.0
		g.attributes[20].control = 95.0
		g.give(18,Vector3(4,0,0))
		g.flair.seed = n
		if n > 40: g.craft.goes(18)
		g.pass_to(18,20,false)
		if not g.craft.dashes(18): continue
		ran += 1
		assert(g.craft.dash(18).x < 4,"On towards the goal")
		play(200,func(): return g.possession == 18 or g.target == 18)
		if g.possession == 18 or g.target == 18: back += 1
	assert(ran > 18 and back > 3,"%d ran on, %d got it back"%[ran,back])

func craft():
	# Good feet try something, clumsy ones do not.
	var tried := [0,0]
	for good in 2:
		for n in 20:
			fresh("ai")
			g.controlled = -1
			g.players[8].position = Vector3(10,0,8)
			g.players[8].rotation.y = -PI/2
			g.facing[8] = Vector3.RIGHT
			g.velocity[8] = Vector3(4,0,0)
			g.players[15].position = Vector3(12.6,0,8)
			g.attributes[8].control = 96.0 if good else 60.0
			g.tricks.stars[8] = 5 if good else 1
			g.give(8,Vector3(10.4,0,8))
			g.hold = .3
			var rest := false
			for t in 40:
				g.craft._take_on(8)
				rest = rest or g.skill_rest > 0
			if rest: tried[good] += 1
	assert(tried[1] > 8 and tried[0] == 0,"%s"%[tried])
	# Pulled back from the goal line.
	fresh("ai")
	g.controlled = -1
	g.players[8].position = Vector3(48,0,12)
	g.players[9].position = Vector3(41,0,2)
	g.give(8,Vector3(48,0,12))
	g.hold = .4
	assert(g.craft._cut_back(8))
	play(20,func(): return g.possession < 0)
	assert(g.target == 9)
	# All of them here, one alone over there.
	var over := false
	# About one try in 120 does it, so 400 tries failed by chance in 3 of 100 runs.
	for n in 3000:
		if n%100 == 0:
			fresh("ai")
			g.controlled = -1
			g.players[6].position = Vector3(0,0,20)
			g.players[4].position = Vector3(4,0,-22)
			for i in range(12,22): g.players[i].position = Vector3(8+i%3,0,8+i%7*2)
			g.attributes[6].passing = 92.0
			g.give(6,Vector3(0,0,20))
			g.hold = .8
		if g.craft._switch(6):
			over = true
			break
	assert(over)
	play(20,func(): return g.possession < 0)
	assert(g.lofted and g.target == 4)

func power():
	# A tap finds the one near, a long press the one further away.
	var found := []
	for ticks in [3,34]:
		fresh()
		g.players[RED].position = Vector3(0,0,0)
		g.players[8].position = Vector3(11,0,1)
		g.players[10].position = Vector3(33,0,-3)
		g.give(RED,Vector3(.4,0,0))
		g.controlled = RED
		g.exempt = true
		Input.action_press("right")
		await tap("pass_ball",ticks)
		play(20,func(): return g.possession < 0)
		found.append(g.target)
		Input.action_release("right")
		await physics_frame
	assert(found == [8,10],str(found))
	# Lost it meanwhile: the button is forgotten.
	fresh()
	g.players[RED].position = Vector3.ZERO
	g.give(RED,Vector3(.4,0,0))
	g.controlled = RED
	Input.action_press("pass_ball")
	await physics_frame
	play(5)
	assert(g.footwork.reach() == 0 and not g.footwork.weighing.is_empty())
	g.give(BLUE,Vector3(3,0,0))
	g.controlled = 5
	play(2)
	assert(g.footwork.weighing.is_empty())
	Input.action_release("pass_ball")
	await physics_frame

func keepers():
	# Alone in front of the keeper: out they come. With a defender there they stay.
	var places := []
	for helped in [false,true]:
		fresh()
		g.players[RED].position = Vector3(34,0,0)
		g.velocity[RED] = Vector3(5,0,0)
		g.give(RED,Vector3(34.5,0,0))
		if helped: g.players[13].position = Vector3(42,0,0)
		assert(g.craft.alone(RED) == not helped)
		places.append(52.5-g.keeper_position(11).x)
	assert(places[0] > places[1]+3.0,"%s"%[places])
	# A ball through that nobody reaches.
	fresh()
	g.players[RED].position = Vector3(14,0,4)
	g.players[11].position = Vector3(50.3,0,0)
	g.possession = -1
	g.last_touch = 8
	g.rolling_pass = true
	g.lofted = false
	g.ball.position = Vector3(24,.11,2)
	g.flight = Vector3(16,0,-.5)
	assert(g.craft.sweep(11) != Vector3.INF)
	assert(play(200,func(): return g.possession >= 0) and g.possession == 11)
	# An attacker who is closer: the keeper stays at home.
	g.possession = -1
	g.players[RED].position = Vector3(34,0,2)
	g.last_touch = 8
	g.rolling_pass = true
	g.ball.position = Vector3(24,.11,2)
	g.flight = Vector3(16,0,-.5)
	assert(g.craft.sweep(11) == Vector3.INF)

func switching():
	fresh()
	g.players[BLUE].position = Vector3(6,0,0)
	g.velocity[BLUE] = Vector3(-5,0,0)
	g.give(BLUE,Vector3(5.6,0,0))
	g.controlled = 2
	g.players[8].position = Vector3(9.5,0,0)	# nearer, but already behind the ball
	g.players[6].position = Vector3(-1,0,1)
	assert(g.craft.next_man() == 6)
	g._show_next()
	assert(g.next_mark.visible and g.next_mark.global_position.distance_to(g.spot(6)) < 2.6)
	# The stick picks another one.
	g.players[2].position = Vector3(-1,0,9)
	g.players[4].position = Vector3(-2,0,16)
	g.aim = Vector3(0,0,1)
	assert(g.craft.next_man() == 4)
	g.give(6,g.spot(6))
	g._show_next()
	assert(not g.next_mark.visible,"Only while the others have it")
