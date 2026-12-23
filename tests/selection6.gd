extends SceneTree

const Career = preload("res://career/career.gd")
const Selection = preload("res://career/selection.gd")
const Match = preload("res://game/match.gd")

func _initialize():
	call_deferred("run")

func run():
	quit(1)
	assert(not FileAccess.file_exists("user://player.career"))
	var c := Career.new()
	c.begin("player")
	assert(Selection.plan(c).role == "Starter")
	c.trust = 30
	var decision := Selection.plan(c)
	assert(decision.role == "Substitute" and decision.minutes == 0)
	var replacement: int = c.squad()[decision.reserve].id
	c.simulate()
	assert(not c.legacy.current.has(10) and c.legacy.current[replacement].minutes == 90)
	assert(c.goals == 0 and c.assists == 0 and c.form == 6.5)
	c.fitness = 45
	assert(Selection.plan(c).role == "Omitted")
	c.simulate()
	assert(not c.legacy.lifetime.has(10))
	c.begin("player")
	c.set_origin(0,"Right","Brazil")
	assert(Selection.plan(c).status == "Academy")
	c.simulate()
	assert(not c.legacy.lifetime.has(10))
	c.begin("player")
	c.squad()[9].suspension = 1
	assert(Selection.plan(c).role == "Omitted")
	c.simulate()
	assert(c.squad()[9].get("suspension",0) == 0 and not c.legacy.lifetime.has(10))
	c.begin("player")
	c.squad()[14].rating = 90
	decision = Selection.plan(c)
	assert(decision.role == "Substitute" and decision.minutes > 0)
	assert(c.manual_save() and c.load_manual())
	assert(Selection.plan(c) == decision)
	c.advance(3,1,1,1)
	var ledger: Dictionary = c.legacy.lifetime
	assert(ledger[10].goals == 1 and ledger[10].assists == 1)
	assert(ledger[10].minutes == decision.minutes)
	assert(ledger[c.squad()[14].id].minutes == 90 - decision.minutes)
	c.begin("player")
	c.fitness = 75
	c.trust = 95
	assert(Selection.plan(c).minutes == 60)
	c.simulate()
	assert(c.legacy.lifetime[10].minutes == 60)
	c.begin("player")
	c.trust = 38
	decision = Selection.plan(c)
	var game := Match.new()
	game.configure("player",c.skill,c.tactic)
	game.lineup = c.match_squads().duplicate(true)
	root.add_child(game)
	Selection.enter(c,game,decision)
	assert(game.minute == 90 - decision.minutes and game.second_half)
	assert(game.stats[9].goals == 0 and game.stats[9].assists == 0)
	assert(game.incidents.back().kind == "substitution")
	var goals := [game.stats[9].replaced.goals,0]
	for i in 22:
		goals[i/11] += game.stats[i].goals
	assert(goals == [game.home,game.away])
	game.stats[9].goals += 1
	c.advance(game.home+1,game.away,1,0,game.stats)
	assert(c.legacy.current[10].goals == 1 and c.legacy.current[10].minutes == decision.minutes)
	assert(c.legacy.current[c.squad()[decision.reserve].id].minutes == game.minute)
	var counted := 0
	var minutes := 0
	for row in c.legacy.current.values():
		if row.club == c.club:
			counted += row.goals
			minutes += row.minutes
	assert(counted == game.home + 1 and minutes == 11*90)
	assert(c.resume("player") and c.legacy.lifetime[10].apps == 1)
	game.free()
	print("Selection, omission, shared minutes, live entry, save and resume passed")
	quit(0)
