extends SceneTree

const Legacy = preload("res://career/legacy.gd")

func _init():
	quit(1)
	assert(not FileAccess.file_exists("user://player.career"))
	var c = preload("res://career/career.gd").new()
	c.begin("player")
	# Known match lines should flow through unchanged.
	var stats = []
	for i in 22:
		stats.append({"goals":0,"assists":0,"rating":6.0,"minutes":90})
	stats[9].goals = 1
	stats[9].rating = 8.2
	stats[6].assists = 1
	stats[12].minutes = 35
	var rival_id = c.rosters[c.opponent_id()][1].id
	c.advance(1,0,1,0,stats)
	assert(Legacy.valid(c.legacy))
	assert(c.legacy.current[10].goals==1 and c.legacy.current[10].total_rating==8.2)
	assert(c.legacy.current[7].assists==1 and c.legacy.current[rival_id].minutes==35)
	assert(c.legacy.lifetime.size()==132)
	assert(Legacy.ranked(c.legacy,true,"GK").size()==12)
	assert(Legacy.ranked(c.legacy,false,"DEF").size()==48)
	for i in 21:
		c.advance(3,0,2,1)
	var year = c.legacy.honours[0]
	assert(year.champion==c.club and year.awards.size()==5)
	assert(c.legacy.current.is_empty())
	assert(year.awards[2][0].id==10 and year.awards[2][0].value==43)
	assert(year.awards[4][0].position=="GK")
	assert(c.legacy.lifetime[10].awards >= 1 and c.legacy.lifetime[10].titles==1)
	assert(c.legacy.lifetime[10].longest==22)
	assert(c.legacy.lifetime[10].assists==21)
	assert(Legacy.valid(c.legacy))
	var results_total = 0
	for match_result in c.archive:
		results_total += match_result[4]+match_result[5]
	var all_goals = 0
	var all_assists = 0
	for row in c.legacy.lifetime.values():
		all_goals += row.goals
		all_assists += row.assists
	assert(all_goals==results_total and all_goals>=all_assists)
	assert(c.legacy.news.size()>0 and c.legacy.records.goals.value==43)
	var old = c.legacy.duplicate(true)
	assert(c.resume("player") and old==c.legacy)
	c.simulate()
	assert(c.legacy.current[10].apps==1 and c.legacy.lifetime[10].apps==23)
	assert(c.legacy.honours[0]==year)
	print("Legacy checks passed with ",all_goals," league goals and ",all_assists," assists")
	quit(0)
