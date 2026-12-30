extends SceneTree
# When the computer shoots, passes across, carries on or keeps the ball in front of the goal.
var g
func _initialize(): call_deferred("run")

## The ball at the feet of `i`, everybody else far away.
func place(i: int, at: Vector3, others := {}) -> void:
	g.kickoff(0)
	g.open_play()
	for k in 22:
		if k%11 == 0: g.players[k].position = Vector3(-50.5 if k == 0 else 50.5,0,0)
		else: g.players[k].position = Vector3(-30-(k%11),0,-28+(k%11)*2+(1 if k > 10 else 0))
		g.velocity[k] = Vector3.ZERO
		g.energy[k] = .9
		g.attributes[k].finishing = 74.0
	for k in others: g.players[k].position = others[k]
	g.players[i].position = at
	g.facing[i] = Vector3.RIGHT
	g.previous = -1
	g.give(i,at+Vector3(.4,0,0))
	g.minute = 30.0
	g.hold = .4
	g.instinct.clear()

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	seed(5)
	preload("res://game/controls.gd").install()
	g = preload("res://game/match.gd").new()
	g.configure("player",74,0)
	root.add_child(g)
	g.set_physics_process(false)
	await process_frame
	var n = g.instinct
	var mate := 8
	# Closer, more central and with a free way it is worth more.
	place(mate,Vector3(38,0,2))
	var free: float = n.worth(mate,Vector3(38,0,2))
	assert(free > n.worth(mate,Vector3(30,0,2)) and free > n.worth(mate,Vector3(38,0,18)))
	g.players[13].position = Vector3(41,0,1.6)
	assert(n.worth(mate,Vector3(38,0,2)) < free*.75)
	# A good chance under pressure is taken.
	place(mate,Vector3(39,0,2),{13:Vector3(39.5,0,3.3)})
	assert(n.takes(mate) and g.footwork.swing.get("shot",false),"no shot")
	# From midfield nobody shoots.
	place(mate,Vector3(10,0,2),{13:Vector3(12,0,3)})
	assert(not n.takes(mate) and g.footwork.swing.is_empty())
	# Grass ahead: carry it on instead of shooting from far, and instead of passing.
	place(mate,Vector3(29,0,3))
	assert(n.clear_run(mate) and n.takes(mate) and g.footwork.swing.is_empty() and g.possession == mate)
	# Somebody stands free in front of the goal: across it goes, once.
	place(mate,Vector3(41,0,11),{13:Vector3(40.5,0,9.6),10:Vector3(43,0,0.5),14:Vector3(47,0,-14)})
	assert(n.better(mate,n.worth(mate,Vector3(41,0,11))) == 10)
	assert(n.takes(mate) and not g.footwork.swing.get("shot",false) and not g.footwork.swing.is_empty())
	assert(n.better(mate,.01) == -1)
	# After your pass they shoot sooner, aim better, and the goalkeeper has had less time.
	place(mate,Vector3(33,0,4),{13:Vector3(34.4,0,6.4)})
	var alone: float = n._need(mate)
	assert(n.placed(mate) < .2 and n.surprise(mate) == 0.0)
	g.controlled = g.STAR
	g.previous = g.STAR
	assert(n.served(mate) and n._need(mate) < alone*.7 and n.placed(mate) > .55 and n.surprise(mate) > .3)
	g.hold = 3.0
	assert(n.surprise(mate) == 0.0)
	assert(n.surprise(g.STAR) == 0.0)
	# The goalkeeper reaches less far while they are not set.
	g.unset = 0.0
	var reach: float = g.save_reach(11,.5)
	g.unset = .3
	assert(g.save_reach(11,.5) < reach*.75)
	g.unset = 0.0
	# No pass into a covered lane near the goal: a free man, a shot or patience.
	place(mate,Vector3(24,0,0),{10:Vector3(38,0,0),13:Vector3(31,0,0),14:Vector3(26,0,2.4)})
	g.hold = .5
	assert(n.careful(mate,10))
	g.footwork.clear()
	place(mate,Vector3(24,0,0),{10:Vector3(30,0,12)})
	assert(not n.careful(mate,10))
	# Nothing of it applies to the player and to goalkeepers.
	place(0,Vector3(40,0,0))
	assert(not n.takes(0) and not n.careful(0,8))
	# Whole attacks: after a pass in front of the box the ball goes at the goal most of the time.
	var shots := 0
	for turn in 14:
		place(mate,Vector3(35,0,-6+turn),{13:Vector3(39,0,-7+turn),14:Vector3(33,0,-3+turn)})
		g.controlled = g.STAR
		g.previous = g.STAR
		g.players[g.STAR].position = Vector3(24,0,0)
		var before: int = g.shots[0]
		for i in 200:
			g._physics_process(1/60.0)
			if g.shots[0] > before: break
			if g.possession == g.STAR or g.possession >= 11: break
		shots += int(g.shots[0] > before)
	assert(shots >= 8,str(shots))
	print("Instinct: chances, shots, carrying on, square passes, your passes, goalkeepers not set, covered lanes passed (%d of 14)"%shots)
	quit()
