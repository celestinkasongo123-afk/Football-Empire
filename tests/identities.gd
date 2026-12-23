extends SceneTree
const Career = preload("res://career/career.gd")
const R = preload("res://career/registrations.gd")
func _initialize():
	assert(OS.get_environment("FE_TEST")=="1")
	var c = Career.new()
	var count = 0
	for key in c.Universe.keys:
		for row in R.rows(key):
			var card = R.card(row.uid)
			# The newer squad list decides the club once a player has moved.
			var home = card.get("club",key)
			if home=="": continue
			var found = R.plan(home,true).values().filter(func(p): return p.uid==row.uid)
			if found.is_empty(): continue
			var slot = R.plan(home,true).find_key(found[0])
			if slot in [0,11]: continue
			var league = c.Universe.locate(c.Universe.keys.find(home))
			c.begin("player",league,c.Universe.lists[league].find(home),false)
			assert(R.take_over(c,slot))
			var d = Career.new()
			assert(d.resume("player") and d.squad()[9].uid==row.uid)
			var lineup = d.match_squads().duplicate(true)
			R.shirts(lineup,true)
			var shirts = []
			for p in lineup.slice(0,11):
				assert(p.shirt not in shirts)
				shirts.append(p.shirt)
			assert(lineup[9].name==found[0].name and lineup[9].id==10)
			count+=1
	assert(count>=20)
	print(count," Wikidata outfield starts, fresh loads, lineups and unique starter shirts passed")
	quit()
