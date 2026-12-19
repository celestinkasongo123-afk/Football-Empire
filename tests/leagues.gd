extends SceneTree

const Career = preload("res://career/career.gd")
const Storage = preload("res://career/storage.gd")

func _init():
	quit(1)
	assert(not FileAccess.file_exists("user://player.career"))
	assert(not FileAccess.file_exists("user://manager.career"))
	var c := Career.new()
	assert(Career.LEAGUES.size() == 3 and Career.DIVISIONS.size() == 3)
	var names := {}
	for league in Career.DIVISIONS.size():
		assert(Career.DIVISIONS[league].size() == 12)
		for team in 12:
			c.begin("manager", league, team)
			assert(not names.has(c.club))
			names[c.club] = true
			assert(c.skill == c._strength(team))
			assert(c.table[team].name == Career.DIVISIONS[league][team])
			assert(c.resume("manager") and c.league_id == league and c.club_id == team)
			c.begin("player", league, team)
			assert(c.resume("player") and c.club_id == team and c.squad()[9].id == 10)
			assert(team in c.fixtures()[0] and c.opponent() != c.club)
		assert(c.accept_offer(0))
		for week in Career.ROUNDS:
			c.simulate()
		var saved := Career.new()
		assert(saved.resume("player") and saved.league_id == league)
		assert(saved.season == 2 and saved.season_log[0].winner in saved.CLUBS)
		assert(saved.squad()[9].id == 10 and saved.club == c.club)
	c.begin("manager")
	var path := "user://manager.career"
	var data := Storage.read(path)
	data.erase("league_id")
	assert(Storage.write(path, data, false))
	assert(c.resume("manager") and c.league_id == 0 and c.club == "Northport FC")
	for invalid in [-1, 1, 3, "0"]:
		data.league_id = invalid
		assert(Storage.write(path, data, false))
		assert(not c.resume("manager") and c.league_id == 0)
	print("League tests passed")
	quit(0)
