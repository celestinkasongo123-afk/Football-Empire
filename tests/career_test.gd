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
	print("Career tests passed")
	quit(0)
