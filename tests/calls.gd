extends SceneTree
# What you can ask for: high balls by length, near and far post, low crosses, one-twos,
# sending somebody, a second man on the ball, and the ring that shows who will get it.
const DT := 1.0/60
const ME := 9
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
	g.sets.clear()
	for i in 22: if i%11: g.players[i].position = Vector3(-48+i%11*2,0,30 if i < 11 else -30)

func mine(at: Vector3):
	g.players[ME].position = at
	g.facing[ME] = Vector3.RIGHT
	g.velocity[ME] = Vector3.ZERO
	g.give(ME,at+Vector3(.4,0,0))
	g.controlled = ME
	g.exempt = true
	g.hold = .5

func play(ticks: int, until := Callable()) -> bool:
	for t in ticks:
		g._physics_process(DT)
		if until.is_valid() and until.call(): return true
	return false

func down(key: String):
	Input.action_press(key)
	await physics_frame

func up(key: String):
	Input.action_release(key)
	await physics_frame

func run():
	preload("res://game/controls.gd").install()
	await high_balls()
	await crosses()
	await one_two()
	await sending()
	await pressing()
	print("High balls by length, crosses to both posts and along the ground, one-twos, runs on request, a second presser and the ring passed")
	quit()

func high_balls():
	var found := []
	for ticks in [3,30]:
		fresh()
		mine(Vector3(-20,0,0))
		g.players[8].position = Vector3(0,0,2)
		g.players[10].position = Vector3(30,0,-2)
		await down("right")
		await down("lob")
		play(1)
		await physics_frame
		assert(g.passes[0] == 0)
		play(2)
		assert(g.spot_ring.visible and g.spot_ring.position.distance_to(g.spot(8)) < 1.5,"The ring is under the one who would get it")
		if ticks > 10:
			play(22)
			assert(g.spot_ring.position.distance_to(g.spot(10)) < 2.5,"And moves on while the button is held")
		await up("lob")
		play(1)
		await physics_frame
		play(20,func(): return g.possession < 0)
		assert(g.lofted)
		found.append(g.target)
		await up("right")
	assert(found == [8,10],str(found))

func crosses():
	# Tap: near post. Held: far post. With sprint: along the ground.
	var found := []
	for way in ["near","far","low"]:
		fresh()
		mine(Vector3(40,0,25))
		g.players[8].position = Vector3(43,0,4)
		g.players[10].position = Vector3(43,0,-7)
		if way == "low": await down("sprint")
		await down("lob")
		play(1)
		await physics_frame
		play(28 if way == "far" else 3)
		if way != "far": assert(g.passes[0] == 0)
		await up("lob")
		play(1)
		await physics_frame
		play(20,func(): return g.possession < 0)
		found.append([g.target,g.lofted])
		if way == "low": await up("sprint")
	assert(found == [[8,true],[10,true],[8,false]],str(found))

func one_two():
	# Pass and go, and it comes back.
	var back := 0
	for n in 10:
		fresh("player")
		mine(Vector3(5,0,0))
		g.players[8].position = Vector3(12,0,6)
		for i in range(12,22): g.players[i].position = Vector3(38,0,-30+(i-12)*6.5)	# nobody is offside
		g.flair.seed = n
		await down("right")
		await down("switch")
		await down("pass_ball")
		play(1)
		await physics_frame
		play(2)
		await up("pass_ball")
		play(1)
		await up("switch")
		play(20,func(): return g.possession < 0)
		assert(g.target == 8 and g.craft.dashes(ME) and g.craft.runs[0].has("sure"),"%d"%g.target)
		await down("sprint")
		if play(150,func(): return g.target == ME): back += 1
		await up("sprint")
		await up("right")
	assert(back > 5,"%d of 10 came back"%back)

func sending():
	fresh()
	mine(Vector3(0,0,0))
	g.players[8].position = Vector3(6,0,-12)
	g.players[10].position = Vector3(6,0,14)
	for i in range(12,22): g.players[i].position = Vector3(30,0,-20+(i-12)*4)
	# A tap with the stick to one side.
	await down("down")
	await down("switch")
	play(1)
	await physics_frame
	play(4)
	await up("switch")
	play(1)
	await up("down")
	assert(g.craft.runs[0].get("by",-1) == 10 and g.possession == ME,str(g.craft.runs))
	var from: float = g.spot(10).x
	play(60)
	assert(g.spot(10).x > from+3.5 and g.velocity[10].x > 4,"Off they go")
	# With a kick it is no request.
	fresh()
	mine(Vector3(0,0,0))
	g.players[8].position = Vector3(8,0,-4)
	await down("switch")
	play(1)
	await down("shoot")
	play(2)
	await up("shoot")
	await up("switch")
	play(1)
	assert(g.craft.runs[0].is_empty())

func pressing():
	# Two go for the ball while the button is held.
	for held in [false,true]:
		fresh()
		g.players[20].position = Vector3(-10,0,0)
		g.give(20,Vector3(-10.4,0,0))
		g.controlled = 7
		g.players[7].position = Vector3(-14,0,1)
		g.players[6].position = Vector3(-20,0,-6)
		g.plans[0] = g.Styles.ALL.balanced
		if held: await down("skill")
		play(3)
		assert((g.pressure[0] == 6) == held,"%s %d"%[held,g.pressure[0]])
		if held: await up("skill")
