extends SceneTree
# The user's goalkeeper on the pitch: dives, reflexes, high balls, duels, passes, penalties,
# fast forward and the camera.
const DT := 1.0/60
const Match = preload("res://game/match.gd")
const Gloves = preload("res://game/gloves.gd")
var g

func _initialize(): go.call_deferred()

func go():
	preload("res://game/controls.gd").install()
	Gloves.help = 1
	await saves_()
	await reach()
	await crosses()
	await feet()
	await hands_off()
	await quiet()
	await spot()
	Gloves.help = 1
	print("Goalkeeper: saves, reach, crosses, feet, passes, quiet minutes and penalties")
	quit()

func fresh(skill := 78.0):
	if g: g.free()
	g = Match.new()
	g.configure("player",75,0)
	for i in 22:
		var p := {"name":"P%d"%i,"position":"GK" if i%11 == 0 else "CM","rating":75,"id":i+1,"height_cm":186,"foot":"Right"}
		preload("res://career/development.gd").attributes(p)
		g.lineup.append(p)
	var me: Dictionary = g.lineup[0]
	me.id = 10
	g.lineup[9].id = 1
	for key in ["pace","finishing","passing","control","defending","stamina"]: me[key] = skill
	# As a career hands it over: the created player in place nine.
	g.lineup[0] = g.lineup[9]
	g.lineup[9] = me
	preload("res://career/keeper.gd").board(g)
	root.add_child(g)
	g.set_physics_process(false)
	g.open_play()
	g.sets.clear()
	for i in 22: if i%11: g.players[i].position = Vector3(5+i,0,30 if i < 11 else -30)
	g.gloves.rng.seed = 5
	g.flair.seed = 5
	seed(5)

## A shot from `from` that crosses the goal line at `to` after so many seconds.
func strike(from: Vector3, to: Vector3, seconds: float):
	g.sets.clear()
	g.gloves.clear()
	g.players[20].position = from+Vector3(.4,0,0)
	g.facing[20] = Vector3.LEFT
	g.give(20,from)
	g.count_shot(20,from.distance_to(Vector3(-52.5,0,0)),.2,"standard")
	var v := (to-from)/seconds
	v.y = (to.y-.11)/seconds+4.9*seconds
	g.release(20,v)

func stand(z := 0.0, x := -51.0):
	g.players[0].position = Vector3(x,0,z)
	g.velocity[0] = Vector3.ZERO
	g.cooldown[0] = 0.0
	g.gloves.rest = -1.0

func press(key: String):
	Input.action_press(key)
	await physics_frame

func let(keys: Array): for key in keys: Input.action_release(key)

func run(steps: int, until := Callable()) -> int:
	for t in steps:
		g._physics_process(DT)
		if until.is_valid() and until.call(): return t
		await physics_frame
	return -1

func saves_():
	fresh()
	assert(g.STAR == 0 and g.controlled == 0 and g.gloves.active() and g.upfield() and g.role_slot == 0)
	assert(g.attributes[0].has("diving") and g.attributes[0].finishing < 61)
	for i in range(1,11): assert(g.slot_for(i) != 0)
	# Straight at the body: held without a button.
	stand()
	strike(Vector3(-34,.11,0),Vector3(-52.5,1.0,.1),.8)
	await run(120,func(): return g.possession == 0)
	assert(g.possession == 0 and g.stats[0].saves == 1 and g.cradled == 0 and g.away == 0)
	# Time slows down while it comes, and the ring shows where to.
	stand()
	strike(Vector3(-34,.11,0),Vector3(-52.5,1.2,2.3),.8)
	await run(10)
	assert(g.gloves.pace < .95 and g.gloves.shot.goal and absf(g.gloves.shot.end.z-2.3) < .5,str(g.gloves.shot))
	# A dive to the right side stops it, one to the wrong side does not.
	await press("right")
	await press("shoot")
	await run(130,func(): return g.stats[0].saves > 1 or g.away > 0)
	let(["right","shoot"])
	assert(g.stats[0].saves == 2 and g.away == 0,"%d %d"%[g.stats[0].saves,g.away])
	fresh()
	stand()
	strike(Vector3(-34,.11,0),Vector3(-52.5,1.2,2.6),.8)
	await run(10)
	await press("left")
	await press("shoot")
	await run(130,func(): return g.stats[0].saves > 0 or g.away > 0)
	let(["left","shoot"])
	assert(g.away == 1 and g.stats[0].conceded <= 1)

func reach():
	# Better hands reach further, and nobody flies past a ball that is near.
	var far := []
	for skill in [55.0,75.0,95.0]:
		var most := 0.0
		for n in range(14,36,2):
			fresh(skill)
			stand()
			strike(Vector3(-35,.11,0),Vector3(-52.5,.9,n*.1),.55)
			await run(3)
			g.gloves._throw(Vector3(0,0,1))
			for t in 90:
				g._physics_process(DT)
				if g.stats[0].saves > 0 or g.away > 0: break
			if g.stats[0].saves > 0: most = n*.1
			if n < 21: assert(g.stats[0].saves == 1,"%d misses %.1f m"%[skill,n*.1])
		far.append(most)
	assert(far[0]+.5 < far[1] and far[1]+.4 < far[2],str(far))
	print("Reach at 55, 75 and 95: ",far)

func crosses():
	var won := [0,0]
	for n in 8:
		for punch in 2:
			fresh()
			stand(0,-48.5)
			g.gloves.rng.seed = n*7+punch
			g.players[19].position = Vector3(-44,0,-24)
			g.players[20].position = Vector3(-46.5,0,1.2)
			g.give(19,Vector3(-44,0,-23.6))
			g.target = 20
			g.loft(19,Vector3(-47.2,0,.2)-g.ground(),true)
			# Hold the button to come out, let go, and press at the right moment.
			var key := "lob" if punch else "tackle"
			var tapped := 0
			await press("tackle")
			for t in 200:
				var near: float = g.spot(0).distance_to(g.ground()+g.flight.slide(Vector3.UP)*.2)
				if tapped == 0 and near < 1.7 and g.ball.position.y < 3.4:
					let(["tackle"])
					tapped = 1
				elif tapped == 1 and near < 1.4:
					tapped = 2
					Input.action_press(key)
				await physics_frame
				g._physics_process(DT)
				if g.stats[0].claims+g.stats[0].punches+g.stats[0].fumbles > 0 or g.away > 0: break
			let([key,"tackle"])
			won[punch] += int(g.stats[0].punches > 0 if punch else g.stats[0].claims > 0)
	assert(won[0] >= 4 and won[1] >= 4,str(won))
	# A ball that has dropped under the hands does not go through the legs.
	fresh()
	stand(0,-48)
	g.gloves.jump = {"age":.3,"punch":false}
	assert(g.gloves.gap(Vector3(-47.6,.2,-.1),Vector3(-47.9,.2,0)) < 0)

func feet():
	var got := [0,0]
	for n in 24:
		for go_down in 2:
			fresh()
			stand(0,-46)
			g.gloves.rng.seed = n*13+1
			# Going past, not into the arms.
			g.players[20].position = Vector3(-43.6,0,1.3)
			g.facing[20] = Vector3.LEFT
			g.velocity[20] = Vector3(-4,0,0)
			g.give(20,Vector3(-44.3,0,1.35))
			g.hold = .4
			await physics_frame	# the button of the last try is over
			if go_down: await press("shoot")
			for t in 40:
				g._physics_process(DT)
				if t == 2: let(["shoot"])
				if g.possession == 0: break
			let(["shoot"])
			got[go_down] += int(g.possession == 0)
	assert(got[1] > got[0]*1.4 and got[1] >= 9,str(got))
	print("At the feet: %d of 24, without going down %d"%[got[1],got[0]])

func hands_off():
	# What has been thrown is gone.
	for key in ["pass_ball","lob"]:
		fresh()
		stand(0,-46)
		g.players[3].position = Vector3(-30,0,6)
		g.players[7].position = Vector3(-14,0,-4)
		g.give(0,Vector3(-45.7,0,0))
		g.cradled = 0
		g.hold = 1.0
		await press(key)
		g._physics_process(DT)
		let([key])
		await run(160,func(): return g.possession > 0)
		assert(g.possession in [3,7] and g.stats[0].completed == 1,"%s: %d has it, %d completed"%[key,g.possession,g.stats[0].completed])
	# The button that caught a cross does not throw the ball away at once.
	fresh()
	stand(0,-46)
	g.give(0,Vector3(-45.7,0,0))
	g.cradled = 0
	await press("tackle")
	g._physics_process(DT)
	assert(g.possession == 0)
	let(["tackle"])

func quiet():
	fresh()
	stand()
	for i in range(1,11): g.players[i].position = g.SHAPE[g.slot_for(i)]+Vector3(14,0,0)
	for i in range(12,22): g.players[i].position = -g.SHAPE[g.slot_for(i)]+Vector3(6,0,0)
	g.give(9,Vector3(12,0,0))
	await run(40)
	assert(g.gloves.calm() and g.gloves.steps() == 1)
	var before: float = g.minute
	await run(30)
	var slow: float = g.minute-before
	await press("tackle")
	g._physics_process(DT)
	let(["tackle"])
	assert(g.gloves.skipping and g.gloves.steps() == 3 and g.gloves.picture(Gloves.VIEW) == "Broadcast")
	await physics_frame
	before = g.minute
	var frames := 0
	for t in 30:
		g._physics_process(DT)
		frames += 1
		await physics_frame
		if not g.gloves.skipping: break
	assert(frames > 5 and (g.minute-before)/frames > slow/30*2.5,"%f in %d, %f"%[g.minute-before,frames,slow])
	# The button that ends it does not start it again.
	if g.gloves.skipping:
		await press("tackle")
		g._physics_process(DT)
		let(["tackle"])
		assert(not g.gloves.skipping)
		await physics_frame
	# It ends by itself when they come.
	g.sets.clear()
	g.breaks.clear()
	g.players[20].position = Vector3(-20,0,0)
	g.give(20,Vector3(-20.5,0,0))
	g._physics_process(DT)
	assert(not g.gloves.skipping)
	# The defence listens.
	var deep: float = g.destination(2).x
	g.gloves.back_line = 1
	assert(g.destination(2).x > deep+2)
	g.gloves.back_line = 0
	# The camera behind the goal, only for them, and the net does not hide anything.
	g.rig.update(g,1.0)
	g.rig.update(g,DT)
	assert(g.view.position.x < g.spot(0).x and g.view.global_basis.z.x < -.5)
	assert(g.get_child(0).nets[-1].get_shader_parameter("fade") < .5 and g.get_child(0).bars[-1].albedo_color.a < .5)
	# After half-time it is the other goal of the ground that is in the way.
	g.turn_ends(true)
	g.rig.update(g,DT)
	assert(g.get_child(0).nets[1].get_shader_parameter("fade") < .5 and g.get_child(0).nets[-1].get_shader_parameter("fade") == 1.0 and g.get_child(0).bars[1].albedo_color.a < .5)
	assert(g.view.position.x < g.spot(0).x)
	g.turn_ends(false)
	g.rig.update(g,DT)
	assert(g.get_child(0).nets[-1].get_shader_parameter("fade") < .5 and g.get_child(0).nets[1].get_shader_parameter("fade") == 1.0)
	var seen := []
	for n in 7:
		seen.append(g.camera_name)
		g.rig.cycle(g)
	assert(Gloves.VIEW in seen and g.camera_name == seen[0])

func spot():
	# One dive with the ball, to the side it goes to.
	var kept := 0
	var wrong := 0
	for n in 10:
		for side in [1,-1]:
			fresh(85)
			g.sets.rng.seed = n*3+1
			g.gloves.rng.seed = n
			g.last_touch = -1
			g.sets.begin("penalty",1,Vector3(-41.5,0,0))
			var dived := false
			for t in 60*12:
				g._physics_process(DT)
				if not dived and g.shot_age >= 0 and g.shot_kind == "penalty":
					dived = true
					assert(g.gamble == 0 and absf(g.spot(0).x+52.2) < .7,str(g.spot(0)))
					g.gloves._throw(Vector3(0,0,signf(g.flight.z)*side))
				if g.stats[0].saves > 0 or g.away > 0 or dived and g.shot_age < 0: break
			assert(dived)
			if side == 1: kept += g.stats[0].saves
			else: wrong += g.stats[0].saves
	assert(kept >= 2 and kept <= 9 and wrong <= 1,"%d %d"%[kept,wrong])
	assert(g.stats[0].pen_saves == g.stats[0].saves)
	print("Penalties: %d of 10 on the right side, %d on the wrong one"%[kept,wrong])
