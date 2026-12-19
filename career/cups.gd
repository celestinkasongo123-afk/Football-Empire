extends RefCounted

const AFRICA = ["DR Congo","Nigeria","Morocco","Senegal","Ghana","Egypt","Algeria","Cameroon"]
const WORLD = ["Brazil","Argentina","France","England","Germany","Spain","Japan","Belgium"]

static func club_entry(c,key,rank):
	var league = c if key==c.competition_key else c.world[key]
	var table = league.table.duplicate()
	table.sort_custom(c.Universe.higher)
	var name = table[rank].name
	var team = league.rosters[c.Universe.groups[league.league_id].find(name)]
	var power = 0.0
	for p in team.slice(0,11): power+=p.rating
	return [name,power/11]

static func draw(c):
	var entries = {}
	for key in [c.competition_key]+c.world.keys():
		var teams = []
		for rank in 8: teams.append(club_entry(c,key,rank))
		entries[key] = teams
	if c.league_id>=3:
		var europe = []
		for key in ["en.1","es.1","de.1","it.1","fr.1","nl.1","pt.1","be.1"]:
			europe.append(entries[key][0])
		entries["Champions League"] = europe
	for title in ["Africa Cup of Nations","World Cup"]:
		var nations = AFRICA.duplicate() if title=="Africa Cup of Nations" else WORLD.duplicate()
		if title=="World Cup" and c.cups.has(c.season-1):
			var last = c.cups[c.season-1]["Africa Cup of Nations"].teams
			if last.size()==1: nations[7] = last[0][0]
		entries[title] = []
		for nation in nations:
			var ratings = []
			for league in [c]+c.world.values():
				for squad in league.rosters:
					for player in squad:
						if player.nation==nation: ratings.append(player.rating)
			ratings.sort()
			var total = 0
			for i in 11: total+=ratings[-1-i] if i<ratings.size() else 72
			entries[title].append([nation,total/11.0])
	var edition = {}
	for key in entries: edition[key] = {"teams":entries[key],"games":[]}
	return edition

static func advance(c):
	if c.week<6: return
	if not c.cups.has(c.season): c.cups[c.season] = draw(c)
	for key in c.cups[c.season]:
		var cup = c.cups[c.season][key]
		while cup.teams.size()>1 and c.week>= (6 if cup.teams.size()==8 else 12 if cup.teams.size()==4 else 20):
			var winners = []
			var rng = RandomNumberGenerator.new()
			rng.seed = hash([key,c.season,cup.teams.size()])
			for i in cup.teams.size()/2:
				var a = cup.teams[i]
				var b = cup.teams[-1-i]
				var home = 0
				var away = 0
				for shot in 6:
					if rng.randf()<clampf(0.23+(a[1]-b[1])*0.009,0.08,0.6): home+=1
					if rng.randf()<clampf(0.23+(b[1]-a[1])*0.009,0.08,0.6): away+=1
				var winner = a if home>away or (home==away and rng.randf()<0.5) else b
				winners.append(winner)
				cup.games.append([a[0],b[0],home,away,winner[0]])
			cup.teams = winners
