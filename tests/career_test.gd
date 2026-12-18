extends SceneTree

const Career = preload("res://career/career.gd")

func _init():
	quit(1)
	# Protect real careers. Run with XDG_DATA_HOME pointing at an empty temp directory.
	assert(not FileAccess.file_exists("user://player.career"))
	assert(not FileAccess.file_exists("user://manager.career"))
	var c := Career.new()
	c.begin("player")
	c.train()
	var rating := c.skill
	c.train()
	assert(c.skill == rating and rating > 67)
	c.set_tactic(1)
	c.advance(2, 0, 1, 1)
	assert(not c.save_error and not c.trained and c.table[0].pts == 3)
	var d := Career.new()
	assert(d.resume("player"))
	assert(d.tactic == 1 and d.goals == 1 and d.assists == 1)
	d.simulate()
	c.simulate()
	assert(c.results == d.results)
	for i in 20:
		c.simulate()
	assert(c.season == 2 and c.week == 1 and c.archive.size() == 132)
	assert(c.records.size() == 1 and c.squad()[9].age == 19)
	var games := {}
	for game in c.archive:
		var pair := Vector2i(game[2],game[3])
		assert(not games.has(pair))
		games[pair] = true
	c.begin("manager")
	c.simulate()
	assert(c.week == 2 and c.goals == 0)
	assert(c.resume("player") and c.season == 2)
	assert(c.resume("manager") and c.week == 2)
	_test_progression(c)
	_test_migration(c)
	print("Career tests passed")
	quit(0)

func _test_progression(c) -> void:
	c.begin("player")
	assert("0 / 10" in c.objective_text())
	c.customize("  Alex Rivera ", 3, 2, 1, 1)
	assert(c.resume("player"))
	var p = c.squad()[9]
	assert(p.created and p.name == "Alex Rivera" and p.skin == 3 and p.hair == 2 and p.boots == 1 and p.style == 1)
	for i in 9:
		c.advance(1, 0, 1, 0)
	assert(not c.target_met and c.progress() == 9)
	var before: float = c.skill
	c.advance(1, 0, 1, 0)
	assert(c.skill > before + 1.0 and c.target_met and c.targets_met == 1)
	assert(c.resume("player") and c.target_met and c.targets_met == 1)
	before = c.skill
	c.advance(0, 0, 0, 0)
	assert(c.skill < before + 0.1)
	for i in 11:
		c.advance(2, 0, 1, 1)
	assert(c.resume("player"))
	assert(c.season == 2 and c.titles == 1 and c.targets_met == 1)
	assert(c.season_goals == 0 and c.season_assists == 0 and not c.target_met)
	assert(c.season_log[0].goals == 21 and c.season_log[0].assists == 11)
	assert(c.season_log[0].winner == c.club and c.season_log[0].target_met)
	assert(c.squad()[9].name == "Alex Rivera" and c.objective() == 12)
	c.begin("manager")
	assert(c.objective() == 28 and not c.target_met)
	for i in 9:
		c.advance(1, 0, 1, 0)
	assert(c.progress() == 27 and not c.target_met)
	c.advance(0, 0, 0, 0)
	assert(c.resume("manager") and c.target_met and c.progress() == 28)
	assert(c.goals == 0 and c.season_goals == 0)

func _test_migration(c) -> void:
	c.begin("player")
	c.advance(3, 0, 1, 2)
	var path := "user://player.career"
	var file := FileAccess.open(path, FileAccess.READ)
	var data: Dictionary = file.get_var()
	file.close()
	data.version = 1
	for field in ["season_goals","season_assists","targets_met","target_met","titles","season_log"]:
		data.erase(field)
	for field in Career.DEFAULT_PROFILE:
		data.rosters[0][9].erase(field)
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_var(data)
	file.close()
	assert(c.resume("player") and c.progress() == 3 and c.squad()[9].style == 0)
	data.rosters[1] = []
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_var(data)
	file.close()
	assert(not c.resume("player"))
	assert(c.week == 2 and c.progress() == 3)
