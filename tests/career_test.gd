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
	_test_transfers(c)
	_test_history(c)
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
	# Without a goal there is still something to learn from the other work, but much less.
	assert(c.skill < before + 0.3)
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
	var data := Career.Storage.read(path)
	data.version = 2
	for key in ["club_id", "offers", "legacy", "trust", "transfers", "next_id"]:
		data.erase(key)
	for roster in data.rosters:
		for p in roster:
			for key in ["id", "potential", "fitness", "foot", "nation"] + Career.Development.TRAITS:
				p.erase(key)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_var(data)
	file.close()
	assert(c.resume("player") and c.progress() == 3 and c.squad()[9].id == 10)
	assert(c.legacy.is_empty() and c.squad()[9].potential >= 67)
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

func _test_transfers(c) -> void:
	c.begin("player")
	c.set_origin(0, "Left", "Ireland")
	var p = c.squad()[9]
	assert(p.age == 16 and p.rating == 60 and p.foot == "Left" and p.nation == "Ireland")
	c.set_origin(2, "Right", "Ghana")
	assert(p.age == 25 and p.rating == 78 and p.nation == "Ghana")
	c.customize("Test Forward", 2, 1, 2, 1)
	assert(c.match_date() == "08 Aug 2026" and c.match_date(22).ends_with("2027"))
	var finish: int = p.finishing
	c.train(1)
	assert(p.finishing > finish and c.fitness < 100)
	assert(c.manual_save())
	assert(not c.offers.is_empty())
	var offer: Dictionary = c.offers[0]
	var returning_id: int = c.rosters[offer.club][9].id
	var before: Array = c.budgets.duplicate()
	assert(c.accept_offer(0) and c.club_id == offer.club)
	assert(c.budgets[0] == before[0] + offer.fee)
	assert(c.budgets[offer.club] == before[offer.club] - offer.fee - offer.bonus)
	assert(not c.accept_offer(0) and not c.renew())
	assert(c.squad()[9].name == "Test Forward" and c.squad()[9].id == 10)
	assert(c.rosters[0][9].id == returning_id and c.wage == offer.wage)
	assert(c.resume("player") and c.earnings == offer.bonus and c.club_id == offer.club)
	assert(c.opponent_id() != c.club_id and c.fixtures()[0].has(c.club_id))
	var rival: int = c.opponent_id()
	var stats := []
	for i in 22:
		stats.append({"goals":int(i == 9),"assists":int(i == 8),"rating":8.0 if i == 9 else 6.0})
	c.advance(1, 0, 1, 0, stats)
	assert(c.table[c.club_id].pts == 3 and c.table[rival].pts == 0)
	assert(c.legacy.lifetime[10].goals == 1 and c.legacy.lifetime[10].club == c.club)
	assert(c.legacy.lifetime[10].total_rating == 8.0)
	assert(c.earnings > offer.bonus and c.form > 6.5)
	c.train(4)
	assert(c.fitness == 100)
	assert(c.load_manual() and c.week == 1 and c.club_id == 0)
	assert(c.renew() and c.years == 3 and c.offers.is_empty())
	var file := FileAccess.open("user://player.career", FileAccess.READ_WRITE)
	file.seek(50)
	var prior := file.get_8()
	file.seek(50)
	file.store_8(prior ^ 1)
	file.close()
	assert(not c.resume("player"))
	assert(c.restore_backup("player") and c.years == 2 and c.club_id == 0)
	assert(c.resume("player") and not c.signed)

func _test_history(c) -> void:
	var start := Time.get_ticks_msec()
	c.begin("player")
	var played := 0
	for year in 10:
		if not c.offers.is_empty():
			assert(c.accept_offer(0))
		var calendar := {}
		for round_no in Career.ROUNDS:
			for pair in c.fixtures():
				var key := Vector2i(pair[0], pair[1])
				assert(not calendar.has(key))
				calendar[key] = true
			# Injuries and bans cost him matches.
			played += int(c.match_plan().minutes > 0)
			c.simulate()
			assert(not c.save_error)
		assert(calendar.size() == 132 and c.resume("player"))
		assert(c.season == year + 2 and c.squad()[9].id == 10)
		assert(c.legacy.lifetime[10].apps == played and played > (year + 1) * Career.ROUNDS * 0.7)
		assert(c.legacy.lifetime[10].goals == c.goals)
		assert(c.legacy.lifetime[10].assists == c.assists)
		for roster in c.rosters:
			assert(roster.size() == 18)
			for p in roster:
				assert(p.rating <= p.potential and p.rating <= 99 and p.age <= 41)
	assert(c.next_id > 217 and c.deals.size() > 10 and c.legacy.honours.size() == 10)
	print("Ten seasons, 1320 matches in %d ms incl. autosaves. Transfers: %d. New players: %d." %
		[Time.get_ticks_msec() - start, c.deals.size(), c.next_id - 217])
