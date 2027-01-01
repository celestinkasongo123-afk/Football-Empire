extends SceneTree
# How competitions present a match: an emblem and a scoreboard for each, no two leagues alike,
# every build inside the picture, facts between the attacks, goals, second legs, added time,
# national cups, and shots on target that never outnumber the shots.
const L = preload("res://ui/league_style.gd")
const Emblem = preload("res://ui/emblem.gd")
const Scorebug = preload("res://ui/scorebug.gd")
const Style = preload("res://ui/style.gd")
var a
func _initialize(): call_deferred("run")

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	_looks()
	_shapes()
	a = load("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	await _boards()
	await _facts()
	await _cup()
	_counting()
	a.queue_free()
	await process_frame
	await process_frame
	print("Broadcast: emblems, a scoreboard for every league, shapes, edges of the picture, facts, goals, national cup and shots on target passed")
	quit()

func _looks():
	var boards := {}
	var signs := {}
	for key in L.PALETTES:
		var look: Dictionary = L.palette(key,key,L.PALETTES[key])
		assert(L.SHOWS.has(key) and look.build in L.BUILDS and look.version in [0,1] and look.form in range(6) and look.cheer in range(4),key)
		var board := [look.build,look.version]
		assert(not boards.has(board),"%s looks like %s"%[key,boards.get(board)])
		boards[board] = key
		assert(Emblem.MARKS.has(key) and not signs.has(Emblem.MARKS[key]),key)
		signs[Emblem.MARKS[key]] = key
		for id in look.facts: assert(id in ["goal","sky"] or Scorebug.FACTS.has(id),id)
	assert(boards.size() == 24)
	# Tournaments have one as well, also those that are not in the list.
	for key in L.CUPS:
		var look: Dictionary = L.tournament(key)
		assert(look.build in L.BUILDS and Emblem.of(key).size() >= 2)
	assert(Emblem.of("World Cup qualifying, Europe") == ["disc","globe","ROAD"] and Emblem.of("U18 World Cup")[2] == "U18")
	assert(L.show("Something new") == L.show("Something new"))

func _shapes():
	var area := Rect2(10,20,300,60)
	for form in 6:
		Style.form = form
		var points: PackedVector2Array = Style.formed(area,60*Style.SLANT)
		assert(points.size() >= 4)
		for p in points: assert(area.grow(.01).has_point(p))
		assert(Geometry2D.triangulate_polygon(points).size() > 0)
		# Small ones too, wherever they stand: the bar next to a heading, a chip, a pip.
		for wide: float in [7,9,13,14,40]:
			for tall: float in [6,12,20,28,40,60,62,90]:
				for at: Vector2 in [Vector2(0,6),Vector2(30,34),Vector2(94.5,122.3),Vector2(1130,214)]:
					var bar := Rect2(at,Vector2(wide+tall*Style.SLANT,tall))
					assert(Geometry2D.triangulate_polygon(Style.formed(bar,tall*Style.SLANT)).size() > 0,"%d %s"%[form,bar])
	Style.form = Style.LEAN

func _boards():
	var U = a.career.Universe
	for key in L.PALETTES:
		var d: int = U.ids.find(key)
		a.selection.sides = [U.offsets[d],U.offsets[d]+1]
		a.start_game("quick")
		a.hud()
		var g = a.game
		g.set_physics_process(false)
		assert(a.brand.key == key and is_instance_valid(a.board) and Style.form == a.brand.form)
		a.board.queue_redraw()
		await process_frame
		for s in 2:
			var area: Rect2 = a.board.who[s]
			assert(area.size.x > 60 and Rect2(0,0,1920,180).encloses(area),"%s %s"%[key,area])
		assert(not a.board.who[0].intersects(a.board.who[1]),key)
		assert(a.board.corner.x+178 <= 1920 and a.board.corner.y >= 0 and a.board.strip.end.y < (182 if a.board.middle else 212),key)
		# The plate for added time stands beside it, not on it.
		assert(a.added.corner == a.board.corner and a.added.high == a.board.high)
		for s in 2: assert(not Rect2(a.board.corner,Vector2(178,a.board.high)).intersects(a.board.who[s]),key)
		a.leave()

func _facts():
	var U = a.career.Universe
	a.selection.sides = [U.keys.find("de.borussia-dortmund"),U.keys.find("de.fc-bayern-munchen")]
	a.start_game("quick")
	a.hud()
	var g = a.game
	g.set_physics_process(false)
	assert("BUNDESLIGA" in a.board.label or a.board.label != "")
	assert(a.board._fact(0)[0] == "EXPECTED GOALS" and a.board._fact(1)[0] == "TACKLES")
	g.stats[9].goals += 1
	g.stats[9].shots += 1
	g.shots[0] += 1
	g.record_event("goal",9)
	assert(a.board._fact(2)[0] == "LAST GOAL")
	a.brand.facts = ["sky"]
	assert("°" in a.board._fact(0)[1])
	# A goal is celebrated on the side that scored it, once.
	a.board.tell("10:00",0,1,"")
	assert(a.board.side == 1 and a.board.joy > 3)
	a.board.joy = 0.0
	a.board.tell("10:01",0,1,"")
	assert(a.board.joy == 0.0)
	# After a replay it goes on where it was.
	g.minute = 20.0
	a.board.age = 50.0
	a.board._process(.1)
	a.hud()
	assert(a.board.age > 49)
	a.leave()
	await process_frame

func _cup():
	# The cup of a country has a sign and a board of its own.
	var c = a.career
	c.use_new_slot("player")
	c.begin("player",c.Universe.ids.find("en.1"),3)
	c.set_origin(2,"Right","England","ST",24,82)
	c.trust = 95
	var league: Dictionary = L.palette("en.1","",L.PALETTES["en.1"])
	a.start_game("quick")
	a.cup_fixture = {"key":c.competition_key,"stage":"Round of 16","leg":0}
	var look: Dictionary = L.resolve(a)
	assert(look.mark == ["shield","cup"] and look.key == "en.1" and [look.build,look.version] != [league.build,league.version])
	a.cup_fixture = {}
	a.leave()
	await process_frame

func _counting():
	var g = preload("res://game/match.gd").new()
	g.configure("ai",74,0)
	root.add_child(g)
	g.set_physics_process(false)
	# Two saves from one shot are one on target.
	g.give(9,Vector3(30,0,0))
	g.count_shot(9,20.0,.1,"standard")
	g.on_target(9)
	g.on_target(9)
	assert(g.stats[9].shots == 1 and g.stats[9].on_target == 1)
	# A team mate touches it on the way: the shot stays with whoever took it.
	g.count_shot(9,20.0,.1,"standard")
	g.on_target(8)
	assert(g.stats[8].on_target == 0 and g.stats[9].on_target == 2)
	# The same with a pass: it arrives for whoever played it, not for whoever it brushed.
	for brushed in [-1,7]:
		for i in 11: g.stats[i].completed = 0
		g.players[5].position = Vector3(-10,0,0)
		g.players[8].position = Vector3(2,0,0)
		g.give(5,Vector3(-9.6,0,0))
		g.pass_to(5,8,false)
		if brushed >= 0: g.last_touch = brushed
		g.give(8,Vector3(2.3,0,0))
		assert(g.stats[5].completed == 1 and g.stats[7].completed == 0 and g.sender == -1,str(brushed))
	g.free()
