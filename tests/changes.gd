extends SceneTree
# Changing ends, and players who come on and go off: who, when, the scene, both sets of
# figures, and what a career makes of them.
const DT := 1.0/60
var a
var g

func _initialize(): run.call_deferred()

func start(mode := "quick"):
	a.start_game(mode)
	g = a.game
	g.set_physics_process(false)
	a.hud()
	g.open_play()
	g.sets.clear()
	g.delay = 0

func step(n := 1): for t in n: g._physics_process(DT)

func press(key: String, frames := 1):
	Input.action_press(key)
	for t in frames:
		await physics_frame
		step()
	Input.action_release(key)

func run():
	assert(OS.get_environment("FE_TEST") == "1")
	a = load("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	a.set_process(false)
	await ends()
	choice()
	await scene()
	career()
	legs()
	print("Ends, choices, the scene at the line, figures of both players, career and heavy legs passed")
	quit()

func ends():
	start()
	var ground = g.get_child(0)
	assert(not g.turned and ground.rotation.y == 0)
	g.camera_name = "Broadcast"
	g.minute = 44.999
	g.whistle.at_once()
	for t in 400:
		step()
		if g.second_half and g.delay <= 0: break
	assert(g.second_half and g.turned and is_equal_approx(ground.rotation.y,PI))
	# The stick means what is seen. The world has turned.
	assert(g.from_stick(Vector2(1,0)).x < -.9 and g.from_stick(Vector2(0,1)).z < -.9)
	step(30)
	var here: Vector3 = g.view.global_basis.x
	assert(here.dot(Vector3.LEFT) > .9,"The picture is on its side of the pitch: %s"%here)
	assert(g.view.global_position.z < -8)
	g.camera_name = "Chase"
	assert(g.from_stick(Vector2(0,-1)).x > .9)
	g.camera_name = "Broadcast"
	# The map turns with it.
	assert(a.radar.point(g.players[0]).x > 126)
	# A scene from before the break is shown the way it was, and then all is as it is.
	g.turn_ends(false)
	for t in 40: step()
	var clip: Dictionary = g.rig.clip(1.0)
	assert(clip.turned == false)
	g.turn_ends(true)
	assert(g.rig.start_replay(g,clip) and not g.turned and ground.rotation.y == 0)
	g.rig.stop_replay(g)
	assert(g.turned and is_equal_approx(ground.rotation.y,PI))
	for t in 4: step()
	assert(g.rig._turned)
	# Nobody has to like it.
	g.changes_ends = false
	g.turn_ends(true)
	assert(not g.turned and ground.rotation.y == 0)
	g.changes_ends = true
	# A corner that is only watched is seen from the same stand as the rest of the match.
	g.turn_ends(true)
	g.controlled = 3
	g.sets.begin("corner",1,Vector3(-51,0,33))
	step(4)
	if not g.sets.view.is_empty() and g.sets.watching: assert(g.sets.view.at.z < -20,str(g.sets.view))
	g.sets.clear()
	# A goal of the second half is a goal for the right side.
	g.turn_ends(true)
	var goals: int = g.home
	g.sets.clear()
	g.breaks.clear()
	g.give(9,Vector3(50,0,1))
	g.players[9].position = Vector3(49.6,0,1)
	g.players[11].position = Vector3(40,0,20)
	g.release(9,Vector3(18,1,0))
	step(30)
	assert(g.home == goals+1)

func choice():
	start()
	var c = g.changes
	assert(c.benches[0].size() >= 5 and c.benches[1].size() >= 5 and c.auto == [true,true] and c.next[0] > 50)
	g.minute = 40
	c.tick()
	assert(c.queue.is_empty(),"Not in the first half")
	for n in 12:
		c.queue = []
		c.used = [0,0]
		c.stops = [0,0]
		c._think(n%2)
		assert(c.queue.size() in [1,2])
		for q in c.queue:
			assert(q.slot/11 == n%2 and q.slot%11 != 0)
			var out: String = g.lineup[q.slot].position
			var on: String = q.row.p.position
			assert(on != "GK" and (c._group(out) == c._group(on) or "AM" in [out,on]),"%s for %s"%[on,out])
		assert(c.queue.size() < 2 or c.queue[0].row != c.queue[1].row)
	# Somebody who limps comes off first.
	c.queue = []
	g.limping[15] = true
	c._think(1)
	assert(c.queue[0].slot == 15)
	c.queue = []
	g.limping.clear()
	# Never the player of a career.
	g.mode = "player"
	for n in 30:
		c.queue = []
		c._think(0)
		assert(c.queue.all(func(q): return q.slot != g.STAR))
	g.mode = "quick"
	c.queue = []

func scene():
	start()
	var c = g.changes
	g.minute = 70
	g.second_half = true
	g.turn_ends(true)
	g.stats[14].tackles = 3
	c._think(1)
	c.queue = [{"slot":14,"row":c.benches[1][0]}]
	var old: Dictionary = g.lineup[14]
	var comes: Dictionary = c.queue[0].row.p
	var body = g.players[14]
	var many: int = c.benches[1].size()
	g.possession = -1
	g.last_touch = 5
	g.ball.position = Vector3(10,.11,34.4)
	g.breaks.begin("Throw in",1,Vector3(10,0,33))
	step(30)
	assert(c.showing() and c.takes(14) and not c.takes(15))
	step(20)
	assert(c.scene.cut and not g.officials.view.is_empty() and is_instance_valid(c.scene.board) and g.officials.lent > 0)
	assert(g.view.global_position.z > 20,"On the side of the dugouts, wherever that is now")
	for t in 400:
		step()
		if not c.showing(): break
	assert(not c.showing() and g.officials.view.is_empty() and g.officials.lent == -1)
	assert(g.lineup[14].name == comes.name and g.players[14] != body and c.used == [0,1] and c.benches[1].size() == many-1)
	assert(g.stats[14].tackles == 0 and g.stats[14].replaced.tackles == 3 and g.stats[14].replaced.profile.name == old.name)
	assert(g.stats[14].minutes+g.stats[14].replaced.minutes == 90 and g.stats[14].on in [70,71,72])
	assert(g.incidents.back().kind == "substitution" and old.name in g.incidents.back().name)
	for i in 22: assert(is_instance_valid(g.players[i]) and g.players[i].visible and g.players[i].position.length() < 65)
	for t in 400:
		step()
		if not g.breaks.waiting(): break
	assert(not g.breaks.waiting(),"Play goes on")
	step(60)
	# Both are in the report.
	a.show_stats()
	a.reports.panel(a,1)
	await process_frame
	# Any button ends it at once.
	a.hud()
	c.queue = [{"slot":17,"row":c.benches[1][0]}]
	g.sets.clear()
	g.possession = -1
	g.last_touch = 5
	g.ball.position = Vector3(10,.11,34.4)
	g.breaks.begin("Throw in",1,Vector3(10,0,33))
	step(75)
	assert(c.showing())
	await press("pass_ball",2)
	step(18)	# the wipe covers the cut
	assert(not c.showing() and c.used == [0,2])
	# At a kick-off without a scene.
	var name: String = c.benches[0][1].p.name
	c.queue = [{"slot":6,"row":c.benches[0][1]}]
	g.kickoff(0)
	assert(g.lineup[6].name == name and c.queue.is_empty())

func career():
	for mode in ["player","manager"]:
		var c = load("res://career/career.gd").new()
		c.use_new_slot(mode)
		c.begin(mode,c.Universe.ids.find("en.1"),4,false)
		if mode == "player": c.set_origin(2,"Right","England","ST",24,84)
		a.career = c
		start(mode)
		assert(g.changes.auto == [mode == "player",true])
		var team: int = c.club_id
		var bench: Array = c.Medical.arranged(c,c.opponent_id())
		assert(g.changes.benches[1].all(func(row): return bench[row.at].id == row.p.id))
		g.minute = 63
		var row: Dictionary = g.changes.benches[1][0]
		var off: Dictionary = g.lineup[16]
		g.changes.queue = [{"slot":16,"row":row}]
		if mode == "player":
			var mine: Dictionary = g.changes.benches[0][0]
			g.changes.queue.append({"slot":3,"row":mine})
		g.stats[16].goals = 1
		g.kickoff(0)
		g.stats[16].goals = 2
		g.stats[16].yellows = 1
		g.home = 0
		g.away = 3
		var rival: int = c.opponent_id()
		c.advance(0,3,0,0,g.stats)
		var life: Dictionary = c.legacy.lifetime
		assert(life[off.id].goals == 1 and life[off.id].apps == 1 and life[off.id].minutes == 63,str(life[off.id]))
		assert(life[row.p.id].goals == 2 and life[row.p.id].minutes == 27,str(life[row.p.id]))
		if mode == "player": assert(life[c.rosters[team][3].id].minutes == 63)
		assert(c.rosters[rival].filter(func(p): return p.id == row.p.id)[0].get("bookings",0) == 1,"The card belongs to the one who came on")

func legs():
	start()
	g.attributes[5].stamina = 60
	g.attributes[6].stamina = 90
	g.minute = 30
	assert(g.changes.legs(5) == 1.0)
	g.minute = 88
	var tired: float = g.changes.legs(5)
	assert(tired < g.changes.legs(6) and tired > .78 and g.changes.legs(6) < 1.0)
	g.stats[5].on = 70
	assert(g.changes.legs(5) == 1.0,"Fresh legs")
