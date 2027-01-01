extends SceneTree
# What players do while the ball is dead, and that they stop when it is not.
var g

func _initialize(): call_deferred("run")

func fresh(luck: int) -> void:
	if g: g.free()
	seed(luck)
	g = preload("res://game/match.gd").new()
	g.duration_seconds = 100000.0
	g.configure("ai",74,0)
	root.add_child(g)
	g.set_physics_process(false)
	g.flair.seed = luck
	g.manners.rng.seed = luck
	g.open_play()
	g.delay = 0

func play(ticks: int) -> void:
	for n in ticks:
		g.controlled = -1
		g._physics_process(1/60.0)

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	preload("res://game/controls.gd").install()
	await process_frame
	_gestures()
	_choice()
	_match()
	print("Manners: seven gestures, a soft way out, who does what, and only while the ball is dead passed")
	quit()

func _gestures():
	fresh(4)
	var p = g.players[6]
	var M = g.manners
	for kind in M.KINDS:
		assert(p.DURATIONS.has(kind))
		p.event = ""
		p.action(kind,1.0)
		var hands := []
		for n in 40: p.animate(0.0,1/60.0,false)
		assert(p.event == kind,kind)
		for i in 2: hands.append(p.elbows[i].global_position.y)
		# The way out goes on from where the arms are.
		var before: Quaternion = p.shoulders[1].quaternion
		p.let_go()
		p.animate(0.0,1/60.0,false)
		assert(before.angle_to(p.shoulders[1].quaternion) < .30,"%s jumps by %.2f"%[kind,before.angle_to(p.shoulders[1].quaternion)])
		var left := 0
		while p.event != "" and left < 200:
			p.animate(0.0,1/60.0,false)
			left += 1
		assert(left < 45,"%s goes on for %d"%[kind,left])
	# Broken off right at the start it does not jump up first.
	p.action("rest")
	for n in 6: p.animate(0.0,1/60.0,false)
	var arm: Quaternion = p.shoulders[0].quaternion
	p.let_go()
	p.animate(0.0,1/60.0,false)
	assert(arm.angle_to(p.shoulders[0].quaternion) < .20)

func _choice():
	fresh(5)
	var M = g.manners
	var count := func(i: int) -> Dictionary:
		var seen := {}
		for n in 900:
			var kind: String = M.choose(i)
			seen[kind] = seen.get(kind,0)+1
		return seen
	g.energy[4] = 1.0
	var fresh_legs: Dictionary = count.call(4)
	assert(not fresh_legs.has("bent") and fresh_legs.size() >= 6)
	g.energy[4] = .25
	var tired: Dictionary = count.call(4)
	assert(tired.bent > 150 and tired.wipe > fresh_legs.wipe)
	# The goalkeeper and the best of a side point and clap more than others.
	g.energy[0] = .4
	var keeper: Dictionary = count.call(0)
	assert(not keeper.has("bent") and keeper.point > fresh_legs.point*2)
	var head: int = M.leader(0)
	g.energy[head] = 1.0
	if head != 4:
		var first: Dictionary = count.call(head)
		assert(first.clap+first.point > (fresh_legs.clap+fresh_legs.point)*1.5)

func _match():
	fresh(6)
	var M = g.manners
	var late := 0
	var running := 0
	var seen := 0
	var calm := 0
	for n in 60*150:
		play(1)
		calm = calm+1 if M.quiet() else 0
		for i in 22:
			if not g.players[i].event in M.KINDS: continue
			seen += 1
			# Lowering the arms in the first strides is fine.
			if g.velocity[i].length() > 2.5 and g.players[i].elapsed < g.players[i].DURATIONS[g.players[i].event]*.84: running += 1
			# Half a second into the play nobody is at it any more, apart from lowering the arms.
			if calm == 0 and g.manners.dead == 0.0 and g.players[i].elapsed < g.players[i].DURATIONS[g.players[i].event]*.60: late += 1
	print("  seen in 150 seconds: ",M.shown," running ",running," of ",seen)
	assert(M.shown.size() >= 4 and seen > 200)
	assert(late == 0,"%d"%late)
	assert(running < seen*.07)
