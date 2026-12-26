extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	preload("res://game/controls.gd").install()
	var g = preload("res://game/match.gd").new()
	root.add_child(g)
	seed(41)
	var max_error := 0.0
	var max_speed := 0.0
	var receipts := 0
	var dt := 1.0/60
	for flank in [-1,1]:
		for width in [17,23,29,33]:
			for live in [false,true]:
				g.kickoff(0)
				g.players[8].position = Vector3(31,0,width*flank)
				g.players[9].position = Vector3(39,0,0)
				g.players[13].position = Vector3(46,0,10)
				g.give(8,g.spot(8))
				assert(g.try_cross(8))
				assert(g.target == 9 and g.lofted and absf(g.spin)>0)
				var attempts = g.passes[0]
				g.pass_to(8,9,true)
				assert(g.passes[0] == attempts)
				if live:
					# Nobody there to contest it, that is tested in air.gd.
					for k in range(12,22): g.players[k].position = Vector3(-30,0,k)
					var completed = g.stats[8].completed
					for tick in 160:
						g._physics_process(dt)
						if not g.lofted:
							break
					assert(g.stats[8].completed == completed+1 and g.previous==8)
					receipts += 1
				else:
					g.cooldown.fill(10.0)
					var bounced := false
					for tick in 260:
						var speed = g.flight.slide(Vector3.UP).length()
						max_speed = maxf(max_speed,speed)
						g.move_ball(dt)
						assert(g.flight.slide(Vector3.UP).length()<=speed+0.0001)
						if not bounced and g.flight.y>=0 and g.ball.position.y<=g.RADIUS+0.001:
							max_error = maxf(max_error,g.landing.distance_to(g.ground()))
							bounced = true
					assert(bounced and g.flight.length()<0.1)
	# The other team should recognise the same opportunity in the opposite direction.
	for flank in [-1,1]:
		g.kickoff(1)
		g.players[19].position = Vector3(-36,0,27*flank)
		g.players[20].position = Vector3(-40,0,1)
		g.players[2].position = Vector3(-45,0,12)
		g.give(19,g.spot(19))
		g.hold = 0.7
		g.decide()
		# The leg swings first, the ball leaves a moment later.
		assert(g.possession == 19 and g.footwork.busy(19) and g.footwork.swing.motion == "cross")
		assert(not g.footwork.swing.is_empty() and g.footwork.swung(0.05) and g.possession == 19)
		g.footwork.swung(1.0)
		assert(g.target == 20 and g.lofted and g.flight.z*flank<0)
	# A long switch must not bypass the speed bound, even with maximum lead.
	g.kickoff(0)
	g.players[8].position = Vector3(-41,0,30)
	g.players[10].position = Vector3(40,0,-30)
	g.give(8,g.spot(8))
	g.pass_to(8,10,true,true)
	assert(g.flight.length()<34 and g.ground().distance_to(g.landing)<64.1)
	assert(max_error < 0.45 and max_speed<24)
	print("Crosses: ",receipts," live completions, max landing deviation ",max_error," m, peak horizontal ",max_speed," m/s")
	quit()
