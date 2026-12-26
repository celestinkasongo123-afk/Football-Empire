extends SceneTree

const DT := 1.0/60

func _initialize():
	call_deferred("run")

func run():
	preload("res://game/controls.gd").install()
	var g = preload("res://game/match.gd").new()
	g.configure("player",70,0)
	root.add_child(g)
	g.set_physics_process(false)
	seed(148)
	for side in [-1,1]:
		for distance in [18,42]:
			# Call for a pass while accelerating across the path of the ball.
			g.kickoff(0)
			# Nobody stands in the lane, so only the distance decides the height.
			for k in range(11,22): g.players[k].position = Vector3(46,0,-30+k%11*6)
			g.players[8].position = Vector3(0,0,-distance*side*0.5)
			g.players[9].position = Vector3(0,0,distance*side*0.5)
			g.give(8,g.spot(8))
			g.aim = Vector3.RIGHT
			Input.action_press("sprint")
			Input.action_press("pass_ball")
			await physics_frame
			g.listen(DT)
			g.decide()
			g.footwork.swung(1.0)
			Input.action_release("pass_ball")
			assert(g.target == 9 and g.lofted == (distance > 24))
			# Somebody who starts from standing gets this far while the ball travels.
			assert(g.lead_target.x > (9.5 if g.lofted else 4.0) and g.lead_target.x < 20)
			g.cooldown.fill(10.0)
			g.cooldown[9] = 0.0
			for tick in 220:
				g.move_player(9,DT)
				g.move_ball(DT)
				if g.possession >= 0:
					break
			Input.action_release("sprint")
			assert(g.possession == 9 and g.previous == 8)
		for lob in [false,true]:
			# A missed switch should lose pace and settle before the far touchline.
			g.kickoff(0)
			g.aim = Vector3.ZERO
			g.players[8].position = Vector3(0,0,-30*side)
			g.players[9].position = Vector3(0,0,16*side)
			g.give(8,g.spot(8))
			g.pass_to(8,9,lob)
			g.cooldown.fill(10.0)
			var speed: float = g.flight.slide(Vector3.UP).length()
			assert(speed < 26)
			for tick in 420:
				g.move_ball(DT)
				var next: float = g.flight.slide(Vector3.UP).length()
				assert(next <= speed+0.0001 and g.possession == -1)
				speed = next
			assert(speed < 0.01 and g.ground().z*side > 16 and g.ground().z*side < 31)
	print("Four moving receptions and four uncollected switches passed")
	quit()
