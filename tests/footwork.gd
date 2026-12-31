extends SceneTree
# Momentum, the swing before a kick, power, first-time passes, tricks, shoulders, and
# legs that follow real movement with feet that stay where they stand.
const DT := 1.0/60
const Pace := preload("res://game/pace.gd")
const Stride := preload("res://world/stride.gd")
const Look := preload("res://world/athlete_look.gd")
var g

func _initialize(): run.call_deferred()

func fresh(mode := "quick"):
	if g: g.free()
	g = preload("res://game/match.gd").new()
	g.configure(mode,75,0)
	root.add_child(g)
	g.set_physics_process(false)
	g.open_play()
	for i in 22: if i != 9: g.players[i].position = Vector3(-50+i%11*2,0,30 if i < 11 else -30)
	g.players[9].position = Vector3(10,0,0)
	g.facing[9] = Vector3.RIGHT
	g.players[9].basis = Basis.looking_at(Vector3.RIGHT)
	g.controlled = 9
	g.give(9,Vector3(10.5,0,0))
	g.delay = 0

func play(ticks: int): for t in ticks: g._physics_process(DT)

func tap(key: String, ticks := 4):
	Input.action_press(key)
	await physics_frame
	play(1)
	await physics_frame
	play(ticks-1)
	Input.action_release(key)
	await physics_frame

func run():
	preload("res://game/controls.gd").install()
	momentum()
	library()
	steps()
	await kicks()
	await tricks()
	contact()
	strands()
	print("Momentum, swings, power, first-time play, tricks, contact and planted feet passed")
	quit()

func momentum():
	# From standing: quick at first, a good second to a sprint.
	var v := Vector3.ZERO
	var marks := {}
	for t in 120:
		v = Pace.step(v,Vector3(0,0,-8.4),DT)
		for speed in [3.0,6.0,8.3]: if v.length() >= speed and not marks.has(speed): marks[speed] = t*DT
	assert(marks[3.0] < .30 and marks[6.0] > .45 and marks[6.0] < .85 and marks[8.3] > 1.0 and marks[8.3] < 1.7,str(marks))
	# Back again: brake first. The way there is as long as Pace.distance() says.
	var way := 0.0
	var least := 9.0
	var start := v
	for t in 60:
		var next := Pace.step(v,Vector3(0,0,8.4),DT)
		way += (v.z+next.z)*.5*DT
		least = minf(least,next.length())
		v = next
	assert(least < .7 and v.z > 2.5,"Nobody turns round at full speed")
	assert(absf(Pace.distance(start,Vector3(0,0,8.4),1.0).z-way) < .12)
	# A cut to the side keeps some of the speed, and a fast run bends more than a slow one.
	v = Vector3(0,0,-6)
	least = 9.0
	for t in 60:
		v = Pace.step(v,Vector3(6,0,0),DT)
		least = minf(least,v.length())
	assert(least > 3.0 and least < 5.0 and v.x > 5.5)
	assert(Pace.step(Vector3(0,0,-8),Vector3(8,0,0),DT).x < Pace.step(Vector3(0,0,-3),Vector3(8,0,0),DT).x)
	assert(Pace.step(Vector3.ZERO,Vector3.ZERO,DT) == Vector3.ZERO)

func library():
	Stride.load_library()
	assert(Stride.rows > 20000 and Stride.full.size() == Stride.rows*3 and Stride.pose.size() == Stride.rows*3)
	assert(Stride.turns.size() == Stride.stands.size()*13 and Stride.hips.size() == Stride.stands.size())
	for i in range(0,Stride.turns.size(),997): assert(absf(Stride.turns[i].length()-1) < .02)
	for i in range(0,Stride.rows,313):
		var next: int = Stride.follow[i]
		assert(next == -1 or next < Stride.rows and Stride.flags[next] == Stride.flags[i])
		if next >= 0: assert(Stride.frames[next] == Stride.frames[i]+1 or Stride.wraps[Stride.frames[i]] == Stride.frames[next])
	# Looking for a straight run finds one, looking for a turn to the left finds that.
	assert(Stride.hips[Stride.frames[Stride.standing]].w < .6)
	for speed in [1.5,3.0,5.0,7.0,8.4]:
		var path := PackedVector4Array()
		for k in 3: path.append(Vector4(0,-speed*.2*(k+1),0,-1))
		var row: int = Stride.standing
		var sum := 0.0
		for look in 24:
			row = Stride.find(path,row,Vector4.ZERO,.62)
			# Four pictures later somebody looks again.
			for k in 4: if Stride.follow[row] >= 0: row = Stride.follow[row]
			if look >= 12: sum += Stride.hips[Stride.frames[row]].w*(Stride.flags[row] >> 3)*.2/12.0
		assert(sum > speed*.68 and sum < speed*1.25,"%.1f m/s looks like %.1f"%[speed,sum])

func steps():
	# Somebody runs all over the place. The foot that stands does not slide, no joint jumps.
	var p = preload("res://world/athlete.gd").new()
	root.add_child(p)
	p.setup(0,7,1,0,0,{},false)
	seed(5)
	var v := Vector3.ZERO
	var goal := Vector3.ZERO
	var slides := []
	var last := []
	var old: Array[Quaternion] = []
	var worst := 0.0
	for t in 60*14:
		if t%75 == 0: goal = Vector3.FORWARD.rotated(Vector3.UP,randf_range(-PI,PI))*[0.0,3.0,5.5,8.0].pick_random()
		v = Pace.step(v,goal,DT)
		p.position += v*DT
		var look: Vector3 = v if v.length() > .5 else -p.basis.z
		p.rotation.y += clampf(angle_difference(p.rotation.y,atan2(-look.x,-look.z))*.2,-.17,.17)
		p.wish = goal
		p.wish_yaw = atan2(-look.x,-look.z)
		p.animate(v.length(),DT,false)
		var feet := []
		for k in 2: feet.append(p.feet[k].global_transform*Vector3(0,-.052,-.128))
		if last.size():
			for k in 2: if p.pinned[k] and feet[k].y < .06: slides.append(Vector2(feet[k].x-last[k].x,feet[k].z-last[k].z).length()/DT)
			for k in 3: worst = maxf(worst,rad_to_deg(old[k].angle_to(p.pivots[k].quaternion)))
		last = feet
		old.clear()
		for joint in p.pivots:
			assert(joint.quaternion.is_normalized() and joint.transform.is_finite())
			old.append(joint.quaternion)
	slides.sort()
	assert(slides.size() > 300 and slides[slides.size()/2] < .12,"Standing feet slide at %.2f m/s"%slides[slides.size()/2])
	assert(worst < 16,"Hips, chest or head jump by %.1f degrees"%worst)
	# Put somewhere else, the feet come along.
	p.position += Vector3(20,0,0)
	p.animate(0.0,DT,false)
	assert(absf(p.feet[0].global_position.x-p.position.x) < .8)
	print("Standing feet move %.3f m/s in the middle, largest step of the body %.1f degrees"%[slides[slides.size()/2],worst])
	p.free()

func kicks():
	# The ball leaves when the leg has come through, not when the button is pressed.
	fresh()
	play(20)
	g.players[8].position = Vector3(16,0,-6)
	await tap("pass_ball",3)
	play(1)	# a pass starts when the button is let go
	assert(g.passes[0] == 0 and g.footwork.busy(9) and g.players[9].event in ["inside","outside"])
	var since := 0
	while g.passes[0] == 0 and since < 30:
		play(1)
		since += 1
	assert(since > 3 and since < 14 and g.target >= 0)
	assert(g.players[9].elapsed < g.players[9].HITS.inside+.08 and g.players[9].elapsed > g.players[9].HITS.inside-.05,"The foot meets the ball")
	# Somebody who loses the ball in the middle of the swing does not kick any more.
	fresh()
	play(10)
	g.footwork.pass_on(9,8,false)
	assert(g.footwork.busy(9))
	g.give(15,g.spot(15))
	play(20)
	assert(g.passes[0] == 0 and g.footwork.swing.is_empty())
	# A short pass to somebody behind goes with the heel.
	fresh()
	play(5)
	g.players[7].position = Vector3(2,0,0)
	g.footwork.pass_on(9,7,false)
	assert(g.footwork.swing.motion == "heel")
	play(16)
	assert(g.passes[0] == 1 and g.flight.x < -4)
	# Holding the button makes a harder shot. A tap is over quickly.
	var speeds := []
	for held in [4,30,60]:
		fresh()
		seed(9)
		g.players[9].position = Vector3(30,0,0)
		g.give(9,Vector3(30.5,0,0))
		play(6)
		Input.action_press("shoot")
		await physics_frame
		play(1)
		await physics_frame
		play(held-1)
		if held < 50: assert(g.shots[0] == 0 and g.footwork.charging > 0)
		Input.action_release("shoot")
		await physics_frame
		var wait := 0
		while g.shots[0] == 0 and wait < 40:
			play(1)
			wait += 1
		assert(g.shots[0] == 1 and wait < 22)
		speeds.append(g.flight.slide(Vector3.UP).length())
	assert(speeds[1] > speeds[0]+1.0 and speeds[2] > speeds[1]+1.0 and speeds[2] < 40,str(speeds))
	# Pressed while the pass is still rolling, it is played first time.
	fresh()
	g.players[9].position = Vector3(20,0,0)
	g.players[8].position = Vector3(6,0,2)
	g.players[10].position = Vector3(26,0,10)
	for k in [12,13]: g.players[k].position = Vector3(46,0,-28 if k == 12 else 28)	# nobody is offside
	g.give(8,Vector3(6,0,2))
	g.pass_to(8,9,false)
	assert(g.target == 9)
	play(25)
	await tap("pass_ball",3)
	assert(g.footwork.first_time("pass_ball") and g.possession == -1)
	var got := -1
	var gone := -1
	for t in 120:
		play(1)
		if got < 0 and g.possession == 9: got = t
		if got >= 0 and g.possession != 9:
			gone = t
			break
	assert(got >= 0 and gone > got and gone-got < 14 and g.passes[0] == 2 and g.footwork.eager.is_empty(),"got %d, gone %d, %s passes, %s"%[got,gone,g.passes,g.footwork.eager])

func tricks():
	for scene in [[["roll","croqueta","cruyff"],"down"],[["drag","cruyff"],"left"],[["stepover","double","feint","roulette","stopgo","nutmeg"],"right"]]:
		fresh()
		g.tricks.stars[9] = 3
		seed(2)
		Input.action_press("right")
		play(25)
		g.players[14].position = g.spot(9)+Vector3(3.2 if scene[1] == "right" else 30.0,0,.2)
		Input.action_release("right")
		Input.action_press(scene[1])
		await physics_frame
		Input.action_press("skill")
		await physics_frame
		play(1)
		Input.action_release("skill")
		assert(g.players[9].event == "trick" and g.tricks.act.id in scene[0],"%s, not %s"%[g.tricks.act,scene[0]])
		assert(g.skill_time > 0 and g.skill_by == 9)
		g.tricks.act.fails = false
		# In a frame of its own the button counts once and does not start a second move.
		await physics_frame
		play(46)
		assert(g.possession == 9 or scene[1] == "right")
		if scene[1] == "down": assert(g.velocity[9].z > 2)
		if scene[1] == "left": assert(g.velocity[9].x < -1)
		Input.action_release(scene[1])
		await physics_frame

func contact():
	fresh()
	# Shoulder to shoulder both lean in, each to their own side.
	g.velocity[9] = Vector3(5,0,0)
	g.velocity[15] = Vector3(5,0,0)
	g.players[15].position = g.spot(9)+Vector3(0,0,.95)
	g.players[15].basis = Basis.looking_at(Vector3.RIGHT)
	g.footwork.duels(DT)
	assert(g.players[9].duel > .5 and g.players[15].duel < -.5)
	# A collision is felt, and it fades.
	g.velocity[15] = Vector3(-5,0,0)
	g.footwork.bump(9,15,DT)
	assert(g.players[9].knock_speed.length() > .5 and g.players[15].knock_speed.length() > .5)
	for t in 90: g.players[9].animate(5.0,DT,false)
	assert(g.players[9].knock.length() < .02)
	g.footwork.bump(9,8,DT)
	assert(g.players[8].knock_speed == Vector2.ZERO,"Team mates do not push")
	# Every movement ends by itself, and the figure stands afterwards.
	var p = g.players[9]
	for kind in p.DURATIONS:
		p.action(kind)
		for t in ceili(p.length(kind)*60)+2: p.animate(0.0,DT,false)
		assert(p.event == "" and p.pelvis.position.y > .8,kind)

func strands():
	# Hair and beards are strands. Styles without hair have none.
	for n in Look.STYLES.size():
		var p = preload("res://world/athlete.gd").new()
		p.cinematic = n%2 == 0
		root.add_child(p)
		p.setup(0,7,1,n,0,{"cut":n,"beard":n%Look.WHISKERS.size(),"name":"P"},false)
		var style: Dictionary = Look.STYLES[n]
		assert(p.strands.size() > 0 == style.has("groom"),style.name)
		if style.has("groom"): assert(preload("res://world/groom.gd").has(style.groom))
		assert((p.beard != null) == Look.WHISKERS[n%Look.WHISKERS.size()].has("length"))
		if p.beard: assert(p.beard.material_override.get_shader_parameter("roots") != null)
		if style.get("loose",0.0) > 0:
			for t in 12:
				p.position += Vector3(0,0,-.12)
				p.animate(7.0,DT,false)
			assert(p.trail.length() > .002,"Loose hair swings")
		p.free()
