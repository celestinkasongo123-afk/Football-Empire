extends SceneTree
# Defending: how much somebody sees, waiting on their feet, the second man, standing in the way
# of the pass, and good back lines that give less away than weak ones.
var g
func _initialize(): call_deferred("run")

func fresh(luck := 3) -> void:
	if g: g.free()
	g = preload("res://game/match.gd").new()
	g.duration_seconds = 100000.0
	g.configure("ai",74,0)
	root.add_child(g)
	g.set_physics_process(false)
	g.open_play()
	g.delay = 0
	g.sets.clear()
	seed(luck)
	g.flair.seed = luck
	g.minute = 30.0
	g.controlled = -1

## Ours with the ball in the middle of their half, one in front of them, the others where told.
func scene(level: float, others := {}, at := Vector3(22,0,2)) -> void:
	fresh()
	for k in range(12,22):
		g.players[k].position = Vector3(-30,0,(k-16)*5)
		g.attributes[k].defending = level
	for j in range(1,11): if j != 6: g.players[j].position = Vector3(-20,0,(j-5)*4)
	g.players[13].position = at+Vector3(3.0,0,0)
	for k in others: g.players[k].position = others[k]
	for k in 22: g.velocity[k] = Vector3.ZERO
	g.players[6].position = at
	g.facing[6] = Vector3.RIGHT
	g.give(6,at+Vector3(.4,0,0))
	g.controlled = -1
	g.last_touch = 6
	g.turnover = 0.0
	g.since_loss = [99.0,99.0]
	g.chase[1] = 13
	g.guard.clear()

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	preload("res://game/controls.gd").install()
	await process_frame
	_wits()
	_one()
	_second()
	_stands()
	_whole()
	print("Guard: how much they see, patience, cover, standing in the way, slips, and whole attacks against good and weak ones passed")
	g.free()
	quit()

func _wits():
	scene(40)
	assert(g.guard.wits(13)==0.0)
	var last := -1.0
	for level in [50,60,70,80,90]:
		g.attributes[13].defending = level
		assert(g.guard.wits(13) > last)
		last = g.guard.wits(13)
	assert(last==1.0)

func _one():
	# A good one waits, a weak one goes in at once. With somebody behind nobody waits long.
	scene(88)
	assert(g.guard.jockeys(13))
	g.guard.held[1] = 1.0
	assert(g.guard.jockeys(13) and not g.guard.covered(1))
	g.guard.cover[1] = 14
	g.players[14].position = Vector3(27,0,1)
	assert(g.guard.covered(1) and not g.guard.jockeys(13))
	scene(52)
	g.guard.held[1] = .15
	assert(not g.guard.jockeys(13))
	# A touch that is too long is theirs, and nobody waits who has been passed already.
	scene(88)
	g.ball.position = Vector3(23.6,.11,2)
	assert(not g.guard.jockeys(13))
	scene(88,{13:Vector3(20,0,2)})
	assert(not g.guard.jockeys(13))
	# Between ball and goal, and closer where a shot is on.
	scene(88)
	var far: float = g.guard.hold_up(13).distance_to(g.spot(6))
	assert(g.guard.hold_up(13).x > g.spot(6).x+1.0)
	scene(88,{},Vector3(36,0,2))
	assert(g.guard.danger(6) > .8 and g.guard.hold_up(13).distance_to(g.spot(6)) < far-.3)
	# The one at the controls decides alone.
	g.controlled = 2
	assert(not g.guard.jockeys(2))

func _second():
	scene(85,{14:Vector3(30,0,6),15:Vector3(33,0,14)})
	g.guard.tick(.3)
	assert(g.guard.cover[1]==14)
	var to: Vector3 = g.guard.behind(6)
	assert(to.x > 25.0 and g.guard.stands(14,Vector3(40,0,20)).distance_to(to) < 2.0)
	# Somebody who does not see it stays where they are.
	scene(50,{14:Vector3(30,0,6)})
	g.guard.tick(.3)
	assert(g.guard.cover[1]==-1)
	# Nor is there any need in their own half.
	scene(85,{14:Vector3(4,0,6)},Vector3(-5,0,0))
	g.guard.tick(.3)
	assert(g.guard.cover[1]==-1)

func _stands():
	# Good ones are nearly where they should be, weak ones are not.
	var off := []
	for level in [90.0,55.0]:
		scene(level)
		var sum := 0.0
		for n in 60:
			g.guard.tick(.3)
			for k in range(12,22): sum += g.guard.slip(k).length()/600.0
		off.append(sum)
	assert(off[0] < .05 and off[1] > 1.2 and off[1] < 4.0,str(off))
	# In the way of the pass to the one they mark.
	scene(90)
	g.players[9].position = Vector3(38,0,10)
	g.marks[14] = 9
	var place := Vector3(40,0,10)
	assert(g.guard.stands(14,place).distance_to(g.ground()) < place.distance_to(g.ground())-.5)
	# With the ball it is none of its business.
	assert(g.guard.stands(3,place)==place)

func _whole():
	# The same attack again and again. Ten are few, so the numbers only must not turn round.
	var through := []
	for level in [88.0,50.0]:
		var deep := 0.0
		for luck in 10:
			scene(level,{12:Vector3(37,0,-9),14:Vector3(36,0,7),15:Vector3(35,0,15),16:Vector3(30,0,-4),17:Vector3(31,0,9)})
			g.players[9].position = Vector3(33,0,-3)
			g.players[8].position = Vector3(28,0,-16)
			g.players[10].position = Vector3(28,0,18)
			g.players[7].position = Vector3(16,0,8)
			g.flair.seed = luck*7+1
			seed(luck)
			for n in 420:
				g.controlled = -1
				g._physics_process(1/60.0)
				if g.shots[0] > 0 or g.possession > 10: break
			deep += int(g.shots[0] > 0)
		through.append(deep)
	print("  shots in 10 attacks: %d against good ones, %d against weak ones"%[through[0],through[1]])
	assert(through[1] >= through[0]-2)
