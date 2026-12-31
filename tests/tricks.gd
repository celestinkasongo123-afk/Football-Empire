extends SceneTree
# Skill moves: every one of them in a match, both ways, with the ball at the feet, on the
# grass and away from it. Who is fooled, nutmegs, the four favourites, buttons in the middle
# of a move, stars of real and other players, and how the created player earns them.
const DT := 1.0/60
const Moves := preload("res://world/moves.gd")
const Flair := preload("res://career/flair.gd")
const Controls := preload("res://game/controls.gd")
var g

func _initialize(): run.call_deferred()

func fresh(speed := 3.4, level := 5):
	if not g:
		g = preload("res://game/match.gd").new()
		g.configure("quick",75,0)
		root.add_child(g)
		g.set_physics_process(false)
	g.kickoff(0)
	g.open_play()
	g.shot_age = -1.0
	g.message = ""
	g.restart = -1
	g.passes = [0,0]
	g.tricks.worn = {}
	for i in 22:
		for key in ["moves","fooled","floored","megs"]: g.stats[i][key] = 0
		g.energy[i] = 1.0
		g.cooldown[i] = 0.0
		if "event" in g.players[i]: g.players[i].event = ""
		if i != 9: g.players[i].position = Vector3(-50+i%11*2,0,30 if i < 11 else -30)
		g.velocity[i] = Vector3.ZERO
	g.attributes[9].control = 80.0
	g.attributes[14].defending = 74.0
	g.players[9].position = Vector3(5,0,0)
	g.players[9].basis = Basis.looking_at(Vector3.RIGHT)
	g.facing[9] = Vector3.RIGHT
	g.controlled = 9
	g.give(9,Vector3(5.5,0,0))
	g.delay = 0
	g.velocity[9] = Vector3(speed,0,0)
	g.tricks.stars[9] = level
	g.skill_rest = 0.0
	g.hold = .5

func play(ticks: int): for t in ticks: g._physics_process(DT)

func run():
	Controls.install()
	tables()
	moves()
	fooled()
	legs()
	await buttons()
	stars()
	career()
	await pages()
	print("Skill moves: 17 moves both ways, contact, defenders, nutmegs, favourites, buttons, stars, learning and the page passed")
	quit()

func tables():
	assert(Moves.ORDER.size() == Moves.LIST.size() and Moves.PLAN.size() == Moves.LIST.size() and Moves.LIST.size() == 17)
	for id in Moves.ORDER:
		assert(Moves.about(id,"stars") in [1,2,3,4,5] and Moves.about(id,"kind") in ["side","front","turn","over","through"])
		assert(Moves.turning_point(id) < Moves.span(id) and Moves.rolls(id) >= Moves.span(id)-.001)
		for which in 2:
			var at := -1.0
			for station in Moves.foot(id,1,which):
				assert(station.at > at and station.until >= station.at,"%s foot %d at %.2f"%[id,which,station.at])
				at = station.until
				# Within reach of a leg.
				assert(Vector2(station.place.x,station.place.z).length() < .78,"%s foot %d too far at %.2f"%[id,which,station.at])
		# The other way round it is the same in the mirror.
		for t in [.1,.3,.5]:
			var a := Moves.ball(id,1,t)
			var b := Moves.ball(id,-1,t)
			assert(is_equal_approx(a.x,-b.x) and is_equal_approx(a.z,b.z) and is_equal_approx(a.y,b.y))
	for level in 5: assert(Flair.known(level+1).size() == [2,5,9,12,17][level])

func moves():
	for id in Moves.ORDER:
		for side in [1.0,-1.0]:
			fresh(clampf(4.0,Moves.about(id,"speed")[0],Moves.about(id,"speed")[1]))
			g.velocity[9] = Vector3(clampf(4.0,Moves.about(id,"speed")[0],Moves.about(id,"speed")[1]),0,0)
			g.skill_rest = 0.0
			assert(g.tricks.start(9,id,g.players[9].basis.x*side+g.facing[9]*.8),id)
			assert(g.tricks.act.id == id and g.tricks.act.side == side and g.stats[9].moves == 1)
			g.tricks.act.fails = false
			var worst := 0.0
			var fastest := 0.0
			var old: Vector3 = g.ball.position
			var high := 0.0
			var t := 0.0
			while g.tricks.on(9):
				var move: float = g.tricks.act.t
				play(1)
				t += DT
				assert(g.possession == 9,"%s: the ball is gone after %.2f"%[id,t])
				high = maxf(high,g.ball.position.y)
				fastest = maxf(fastest,g.ball.position.distance_to(old)/DT)
				old = g.ball.position
				if not g.tricks.on(9): break
				for which in 2:
					for station in Moves.foot(id,side,which):
						if not station.plays or station.at < .11 or move >= station.at or g.tricks.act.t < station.at: continue
						var foot: Node3D = g.players[9].feet[which]
						var near := 9.0
						for k in 9: near = minf(near,(foot.global_position-foot.global_basis.z.normalized()*.1*(k*.22-.35)-Vector3(0,.04,0)).distance_to(g.ball.position))
						if near-.11 > .09: print("%s side %d, foot %d at %.2f: %.2f away, ball %s foot %s"%[id,side,which,station.at,near-.11,g.players[9].to_local(g.ball.position),g.players[9].to_local(foot.global_position)])
						worst = maxf(worst,near-.11)
				assert(g.ball.position.y >= .1099 and g.players[9].position.is_finite())
			if worst >= .09: print("BAD ",id)
			assert(fastest < 14,"%s: %.1f metres per second"%[id,fastest])
			assert(absf(t-Moves.rolls(id)) < .05)
			assert((high > 1.75) == (Moves.about(id,"kind") == "over"),"%s: %.2f high"%[id,high])
			# Afterwards the player goes on running with it, to the side it was meant for.
			var way: Vector3 = g.velocity[9]
			if Moves.about(id,"kind") == "side": assert(way.z*side > .5,"%s %s"%[id,way])
			if id == "drag": assert(way.x < -2)
			if id == "chop": assert(way.z*side > 3)
			play(30)
			assert(g.possession == 9 and g.ground().distance_to(g.spot(9)) < 1.6,"%s: %.2f"%[id,g.ground().distance_to(g.spot(9))])
			assert(g.players[9].event != "trick")
	# Not without the ball, not without the stars, not with tired feet straight away again.
	fresh(3.4,2)
	assert(not g.tricks.start(9,"elastico",Vector3.ZERO) and g.tricks.start(9,"stepover",Vector3.ZERO) and not g.tricks.start(9,"roll",Vector3.ZERO))
	# The other team may take it while it is on the grass, not out of the air.
	fresh()
	g.tricks.start(9,"rainbow",Vector3.ZERO)
	g.tricks.act.fails = false
	play(45)
	assert(g.tricks.aloft(),"%s ball %s possession %d delay %.2f"%[g.tricks.act,g.ball.position,g.possession,g.delay])
	# And play that stops ends it.
	g.stop_play("Test",0)
	play(1)
	assert(g.tricks.act.is_empty())

func _try(id: String, control: float, level: int, defending: float, times: int, far := 2.3) -> Array:
	var out := [0,0,0]
	for n in times:
		fresh(3.4,level)
		g.attributes[9].control = control
		g.attributes[14].defending = defending
		g.players[14].position = Vector3(5+far,0,0)
		g.players[14].basis = Basis.looking_at(Vector3.LEFT)
		g.facing[14] = Vector3.LEFT
		g.cooldown[14] = 0.0
		seed(n)
		g.flair.seed = n*7+1
		g.tricks.start(9,id,Vector3.RIGHT)
		g.tricks.act.t = Moves.turning_point(id)
		g.tricks._sell(9)
		out[0] += int(g.stats[9].fooled > 0)
		out[1] += int(g.stats[9].floored > 0)
		out[2] += int(g.stats[9].megs > 0)
	return out

func fooled():
	var good := _try("stepover",90,5,70,70)
	var poor := _try("stepover",62,2,84,70)
	assert(good[0] > 34 and good[0] < 66 and poor[0] < good[0]*.55,"%s %s"%[good,poor])
	# Too far away nobody falls for it.
	assert(_try("stepover",90,5,70,20,6.4)[0] == 0)
	# Five stars leave more of them on the wrong foot.
	assert(_try("elastico",90,5,70,70)[1] > good[1])
	# The same thing again and again works less.
	fresh()
	g.players[14].position = Vector3(7.4,0,0)
	var often := []
	for round in 2:
		var hits := 0
		for n in 60:
			g.tricks.worn = {} if round == 0 else {"0stepover":3.0}
			g.cooldown[14] = 0.0
			g.tricks.act = {"by":9,"id":"stepover","side":1.0,"t":.3,"yaw":-PI/2,"fails":false,"beat":0,"rival":14}
			g.tricks._sell(9)
			hits += g.tricks.act.beat
		often.append(hits)
	assert(often[1] < often[0]*.7,"%s"%[often])
	g.tricks.act = {}

func legs():
	var good := _try("nutmeg",90,5,70,60,1.8)
	var poor := _try("nutmeg",64,2,86,60,1.8)
	assert(good[2] > 28 and good[2] < 58 and poor[2] < good[2]*.6,"%s %s"%[good,poor])
	# Played to the end: past him with the ball, or the ball is gone.
	var past := 0
	var lost := 0
	for n in 16:
		fresh(3.4,5)
		g.players[14].position = Vector3(7.0,0,0)
		g.players[14].basis = Basis.looking_at(Vector3.LEFT)
		g.facing[14] = Vector3.LEFT
		g.flair.seed = n
		seed(n)
		g.tricks.start(9,"nutmeg",Vector3.RIGHT)
		Input.action_press("right")
		play(75)
		Input.action_release("right")
		if g.stats[9].megs and g.possession == 9 and g.spot(9).x > g.spot(14).x: past += 1
		if not g.stats[9].megs and g.possession != 9: lost += 1
	assert(past >= 5 and lost >= 1,"%d past, %d lost"%[past,lost])

func tap(key: String):
	Input.action_press(key)
	await physics_frame
	play(1)
	Input.action_release(key)
	await physics_frame

func buttons():
	for k in 4:
		fresh()
		g.tricks.liked[9] = ["elastico","roulette","drag","rainbow"]
		await tap("move%d"%(k+1))
		assert(g.tricks.on(9) and g.tricks.act.id == ["elastico","roulette","drag","rainbow"][k],"%s"%[g.tricks.act])
	# A pass in the middle of it waits until the ball is free, and no longer.
	fresh()
	g.players[8].position = Vector3(17,0,3)
	g.tricks.start(9,"stepover",Vector3.RIGHT)
	g.tricks.act.fails = false
	play(6)
	await tap("pass_ball")
	assert(g.tricks.on(9))
	var t := 0
	while g.possession == 9 and t < 60:
		play(1)
		t += 1
	assert(t < 34 and g.passes[0] == 1,"%d ticks, %d passes"%[t,g.passes[0]])
	# One after the other.
	fresh()
	g.tricks.liked[9] = ["stepover","roulette","drag","rainbow"]
	g.tricks.start(9,"stepover",Vector3.RIGHT)
	g.tricks.act.fails = false
	play(22)
	await tap("move2")
	play(18)
	assert(g.tricks.on(9) and g.tricks.act.id == "roulette","%s"%[g.tricks.act])
	# The number keys can be given away like all others.
	Controls.assign("move1",KEY_Z,false)
	assert(Controls.key_name("move1") == "Z" and InputMap.has_action("move1"))
	Controls.standard()
	assert(Controls.key_name("move1") == "1" and Controls.LIST.all(func(r): return InputMap.has_action(r[0])))

func stars():
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/flair.json")).players
	var count := 0
	for code in data:
		assert(code[0] in "12345" and code[1] in "12345")
		count += data[code].split(" ").size()
	assert(count > 6500)
	# A few that everybody can check.
	var seen := {}
	for key in JSON.parse_string(FileAccess.get_file_as_string("res://data/squads.json")).clubs.values():
		for row in key: if row[1] in ["Kylian Mbappé","Ousmane Dembélé","Lamine Yamal"]: seen[row[1]] = {"uid":row[0],"name":row[1],"position":row[4],"rating":90}
	for name in seen: assert(Flair.stars(seen[name]) == 5 and Flair.sourced(seen[name]) and Flair.loadout(seen[name]).size() == 4,name)
	assert(seen.size() == 3 and Flair.weak(seen["Ousmane Dembélé"]) == 5)
	# Everybody else is estimated: always the same for one person, more for better ones.
	var sum := {}
	for overall in [55,85]:
		for role in ["CB","LW"]:
			var total := 0
			for n in 200:
				var p := {"id":n,"name":"Player %d"%n,"position":role,"rating":overall}
				assert(Flair.stars(p) == Flair.stars(p.duplicate()) and Flair.weak(p) in [1,2,3,4,5])
				total += Flair.stars(p)
				var four: Array = Flair.loadout(p)
				assert(four.size() == 4 and four.all(func(id): return four.count(id) == 1 and Moves.about(id,"stars") <= Flair.stars(p)),str(four))
			sum["%s%d"%[role,overall]] = total/200.0
	assert(sum.LW85 > 3.6 and sum.LW85 > sum.LW55+1 and sum.CB85 < 2.6,"%s"%sum)
	assert(Flair.stars({"position":"GK","rating":90}) == 1)

func career():
	var c = preload("res://career/career.gd").new()
	c.use_new_slot("player")
	c.begin("player",c.Universe.ids.find("en.1"),4,false)
	c.set_origin(2,"Right","England","LW",20,66)
	assert(Flair.active(c))
	var f: Dictionary = Flair.mine(c)
	assert(f.stars in [2,3] and f.weak in [1,2,3,4,5] and f.slots.size() == 4)
	f.stars = 2
	f.xp = 0.0
	var games := 0
	while f.stars < 3 and games < 30:
		Flair.after(c,{"moves":7,"fooled":3,"floored":0,"megs":0,"weaker":4})
		games += 1
	assert(games > 2 and games < 9 and f.book.moves == games*7,"%d games"%games)
	assert(not Flair.assign(c,0,"rainbow") and Flair.assign(c,0,"roulette") and f.slots[0] == "roulette")
	Flair.assign(c,1,"roulette")
	assert(f.slots[1] == "roulette" and f.slots.count("roulette") == 1)
	c._save()
	var again = preload("res://career/career.gd").new()
	assert(again._load_slot("player","") and again.squad()[9].flair.slots[1] == "roulette" and int(again.squad()[9].flair.stars) == 3)

func pages():
	g.queue_free()
	var a = load("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	var c = preload("res://career/career.gd").new()
	c.use_new_slot("player")
	c.begin("player",c.Universe.ids.find("en.1"),4,false)
	c.set_origin(2,"Right","England","LW",20,70)
	a.career = c
	var f: Dictionary = Flair.mine(c)
	f.stars = 3
	f.slots = ["stepover","roulette","drag","nutmeg"]
	a.hub()
	var way: Array = a.canvas.get_children().filter(func(b): return b is Button and b.accessibility_name.begins_with("Skill moves"))
	assert(way.size() == 1)
	way[0].pressed.emit()
	assert(a.page == "story" and a.moves_ui.rows.size() == 17 and a.moves_ui.slots.size() == 4)
	# The preview plays every move without losing the ball or the ground.
	var stage = a.moves_ui.stage
	for id in Moves.ORDER:
		a.moves_ui.rows[id].grab_focus()
		assert(a.moves_ui.shown == id and stage.id == id)
		for t in 40:
			stage._process(.05)
			assert(stage.ball.position.y >= .1 and stage.ball.position.distance_to(stage.model.position) < 3.2,"%s %s"%[id,stage.ball.position-stage.model.position])
	# A known move goes on a button, one that was there already changes places.
	a.moves_ui.rows.cruyff.pressed.emit()
	assert(a.moves_ui.placing == "cruyff")
	a.moves_ui.slots[0].pressed.emit()
	assert(f.slots == ["cruyff","roulette","drag","nutmeg"] and a.moves_ui.placing == "")
	a.moves_ui.rows.nutmeg.pressed.emit()
	a.moves_ui.slots[0].pressed.emit()
	assert(f.slots == ["nutmeg","roulette","drag","cruyff"])
	# Back lets go of the move first, then leaves the page.
	a.moves_ui.rows.drag.pressed.emit()
	a.story_ui.back(a)
	assert(a.page == "story" and a.moves_ui.placing == "")
	a.story_ui.back(a)
	assert(a.page == "hub")
	# Leaving by another tab with a move in the hand forgets it.
	a.story_ui.open(a,"Skill moves")
	a.moves_ui.rows.drag.pressed.emit()
	a.story_ui._tab(a,"People")
	await process_frame
	assert(a.moves_ui.placing == "")
	a.story_ui.back(a)
	assert(a.page == "hub")
	a.story_ui.open(a,"Skill moves")
	a.moves_ui.rows.drag.pressed.emit()
	a.hub()
	await process_frame
	a.story_ui.open(a,"Abilities")
	await process_frame
	a.story_ui.back(a)
	assert(a.page == "hub")
	# Two stars more are out of reach, one more leads to the school.
	a.story_ui.open(a,"Skill moves")
	a.moves_ui.rows.rainbow.pressed.emit()
	assert(a.page == "story" and a.game == null)
	a.moves_ui.rows.croqueta.pressed.emit()
	assert(a.game != null and a.drill_kind == "flair" and a.game.tricks.stars[9] == 4 and a.game.calls.size() == 8)
	a.game.mark = 90
	a.drills_ui.finish(a)
	assert(a.page == "practice_results" and a.drills_ui.last.flair == 20.0 and a.drills_ui.last.medal == 3)
	assert([Flair.practise(c,3),Flair.practise(c,3),Flair.practise(c,3)] == [4.0,4.0,0.0],"The first visit of a round counts most")
	a.leave()
	assert(a.page == "story")
	# The match has the stars and the buttons of the career.
	c.trust = 90
	a.start_game("player",true)
	assert(a.game.tricks.stars[9] == f.stars and a.game.tricks.liked[9] == f.slots)
	# What is done on the pitch reaches the career, once.
	var row: Dictionary = a.game.stats[9]
	row.moves = 6
	row.fooled = 3
	row.megs = 1
	f.xp = 0.0
	a.game.home = 1
	a.game.over = true
	a.game.finished.emit(1,0,0,0)
	assert(f.book.moves == 6 and f.book.megs == 1 and f.xp > 15 and f.xp < 25,"%s %.1f"%[f.book,f.xp])
	a.leave()
	assert(f.book.moves == 6)
	if a.game != null: a.game.queue_free()
	a.game = null
	# Somebody tells about it once.
	for i in 3: c.simulate()
	assert(c.Inbox.rows(c).filter(func(m): return m.title == "Four skill moves of your own").size() <= 1 and f.told)
	# Goalkeepers have no such page.
	var k = preload("res://career/career.gd").new()
	k.use_new_slot("player")
	k.begin("player",k.Universe.ids.find("en.1"),5,false)
	k.set_origin(2,"Right","England","GK",20,70)
	a.career = k
	assert(not Flair.active(k))
	a.story_ui.open(a,"Skill moves")
	assert(not a.canvas.get_children().any(func(b): return b is Button and b.text == "Skill moves"))
