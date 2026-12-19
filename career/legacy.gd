extends RefCounted

# Simulated and played league matches use the same season and lifetime ledger.
const PRIZES = ["Player of the Season", "Rising Star", "Top Scorer", "Playmaker", "Golden Glove"]
const MILESTONES = [10, 25, 50, 100, 150, 200, 250, 300, 400, 500]

static func role(position: String) -> String:
	if position == "GK":
		return "GK"
	if position in ["RB","LB","CB","LWB","RWB"]:
		return "DEF"
	if position in ["RW","LW","ST","CF"]:
		return "FWD"
	return "MID"

static func _choose(roster: Array, rng: RandomNumberGenerator, assist: bool, exclude: int, locked: bool) -> int:
	var weights = PackedFloat32Array()
	for i in 11:
		var p = roster[i]
		var weight: float = {"GK":0.0, "DEF":0.45, "MID":2.0, "FWD":4.0}[role(p.position)]
		if assist:
			weight = {"GK":0.1, "DEF":1.0, "MID":3.0, "FWD":2.0}[role(p.position)]
		if i == exclude or (locked and i == 9):
			weight = 0
		weights.append(weight * pow(p.rating / 70.0, 2))
	return rng.rand_weighted(weights)

# Separate RNG avoids changing the league sequence when tuning the scoring model.
static func _simulate(roster: Array, scored: int, conceded: int, personal: int, created: int, seed_value: int) -> Array:
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_value
	var lines = []
	for i in 11:
		lines.append({"goals":0, "assists":0})
	for n in scored:
		var striker = 9 if n < personal else _choose(roster,rng,false,-1,personal >= 0)
		lines[striker].goals += 1
		if n >= personal and n < personal+created:
			lines[9].assists += 1
		elif rng.randf() < 0.72:
			lines[_choose(roster,rng,true,striker,personal >= 0)].assists += 1
	for i in 11:
		var line = lines[i]
		var defense = role(roster[i].position) in ["GK","DEF"]
		var bonus = 0.6 if defense and conceded == 0 else -0.15*conceded if defense else 0.0
		line.rating = clampf(6.25 + rng.randf_range(-0.6,0.6) + signi(scored-conceded)*0.38 +
			bonus + line.goals*0.8 + line.assists*0.55 + (roster[i].rating-70)*0.015, 3, 10)
	return lines

static func _update(rows: Dictionary, player: Dictionary, club: String, line: Dictionary, conceded: int) -> Dictionary:
	if not rows.has(player.id):
		rows[player.id] = {
			"id":player.id,"apps":0,"goals":0,"assists":0,"clean":0,"titles":0,"awards":0,
			"minutes":0,"total_rating":0.0,"peak":0,"streak":0,"longest":0,"seasons":0,
			"peak_form":0.0
		}
	var row = rows[player.id]
	row.name = player.name
	row.position = player.position
	row.age = player.age
	row.club = club
	row.apps += 1
	row.minutes += line.get("minutes",90)
	row.goals += line.goals
	row.assists += line.assists
	row.clean += int(conceded == 0 and line.get("minutes",90)>=60)
	row.total_rating += float(line.rating)
	row.peak = maxi(row.peak,player.rating)
	row.streak = row.streak + 1 if line.goals else 0
	row.longest = maxi(row.longest,row.streak)
	return row

static func _story(c, text: String):
	var news = c.legacy.news
	news.push_front({"season":c.season,"week":mini(c.week,c.ROUNDS),"text":text})
	if news.size()>48:
		news.pop_back()

static func record(c, team: int, rival: int, scored: int, conceded: int, stats: Array, personal: int, created: int):
	if c.legacy.is_empty():
		c.legacy = {"lifetime":{}, "current":{}, "honours":[], "news":[], "records":{}, "start":c.season, "round":c.week}
	var store = c.legacy
	var roster = c.rosters[team]
	var club = c.CLUBS[team]
	var opponent = c.CLUBS[rival]
	var lines = stats
	if lines.is_empty():
		lines = _simulate(roster,scored,conceded,personal,created,c.season*100000+c.week*100+team)
	var best = 0
	var participants = roster.slice(0,11)
	lines = lines.duplicate()
	for i in 11:
		if lines[i].has("replaced"):
			participants.append(roster[lines[i].reserve])
			lines.append(lines[i])
			lines[i] = lines[i].replaced
	for i in lines.size():
		var p = participants[i]
		var line = lines[i]
		var total = _update(store.lifetime,p,club,line,conceded)
		var season = _update(store.current,p,club,line,conceded)
		if line.rating > lines[best].rating:
			best = i
		if line.goals >= 3:
			_story(c,"%s scores %d against %s for %s." % [p.name,line.goals,opponent,club])
		elif total.apps==1 and line.goals and store.start==1 and store.round==1:
			# The opening fixtures are not necessarily a player's professional debut.
			if c.mode=="player" and p.id==10:
				_story(c,"%s scores on the opening day for %s against %s." % [p.name,club,opponent])
		elif total.streak in [4,6,8,10]:
			_story(c,"%s has scored in %d straight matches for %s." % [p.name,total.streak,club])
		if line.goals:
			for mark in MILESTONES:
				if total.goals >= mark and total.goals-line.goals < mark:
					_story(c,"%s reaches %d league goals against %s." % [p.name,mark,opponent])
		if total.apps in [50,100,200,300,400] and c.mode=="player" and p.id==10:
			_story(c,"%s makes league appearance number %d for %s." % [p.name,total.apps,club])
		for field in ["goals","assists","clean"]:
			var old = store.records.get(field,{}).get("value",0)
			if season[field] > old:
				store.records[field] = {"value":season[field],"name":p.name,"id":p.id,"season":c.season}
	if team == c.club_id:
		_story(c,"%s  %d–%d  %s     •     %s leads %s with a %.1f rating." % [club,scored,conceded,opponent,participants[best].name,club,lines[best].rating])

# Per-appearance production plus availability and title credit. Career rankings
# accumulate season impact, the best annual peak and individual honours.
static func merit(row: Dictionary) -> float:
	var impact: float
	match role(row.position):
		"GK": impact = 3.8*row.clean
		"DEF": impact = 2.9*row.clean + 1.2*(row.goals+row.assists)
		"MID": impact = 1.8*row.goals + 2.4*row.assists + 0.7*row.clean
		_: impact = 2.0*row.goals + 1.6*row.assists
	return row.total_rating - 5.0*row.apps + impact + row.minutes/180.0 + row.titles*5

static func points(row: Dictionary) -> float:
	return merit(row) + row.peak_form*0.4 + row.awards*6

static func ranked(store: Dictionary, current: bool=false, group: String="All", order: String="points") -> Array:
	var rows = []
	for row in store.get("current" if current else "lifetime",{}).values():
		if group=="All" or role(row.position)==group:
			rows.append(row)
	rows.sort_custom(func(a,b):
		var av = points(a) if order=="points" else a[order]
		var bv = points(b) if order=="points" else b[order]
		if av==bv:
			return a.id < b.id
		return av>bv)
	return rows

static func finish(c):
	if c.legacy.is_empty():
		return
	var store = c.legacy
	var champion = c.standings()[0].name
	var year = {"season":c.season,"champion":champion,"awards":[]}
	for row in store.current.values():
		var total = store.lifetime[row.id]
		if row.club==champion:
			row.titles += 1
			total.titles += 1
		total.peak_form = maxf(total.peak_form,merit(row))
		total.seasons += 1
	for category in PRIZES.size():
		var list = []
		for row in store.current.values():
			if category==1 and row.age > 21: continue
			if category==4 and row.position!="GK": continue
			if category==2 and row.goals==0: continue
			if category==3 and row.assists==0: continue
			var value = [merit(row),merit(row),row.goals,row.assists,row.clean][category]
			list.append({"id":row.id,"name":row.name,"club":row.club,"position":row.position,
				"value":value,"rating":row.total_rating/row.apps,"minutes":row.minutes})
		list.sort_custom(func(a,b):
			if a.value != b.value: return a.value > b.value
			if a.rating != b.rating: return a.rating > b.rating
			return a.id < b.id)
		year.awards.append(list.slice(0,3))
		if not list.is_empty():
			store.lifetime[list[0].id].awards += 1
	store.honours.append(year)
	var winner = year.awards[0][0]
	_story(c,"%s win the league. %s takes Player of the Season for %s." % [champion,winner.name,winner.club])
	store.current = {}

static func valid(store: Dictionary) -> bool:
	if store.is_empty():
		return true
	if not store.get("start") is int or not store.get("round") is int:
		return false
	for key in ["lifetime","current","records"]:
		if not store.get(key) is Dictionary:
			return false
	for key in ["lifetime","current"]:
		for id in store[key]:
			var row = store[key][id]
			if not id is int or not row is Dictionary or row.get("id") != id:
				return false
			for metric in ["goals","assists","clean","minutes","peak","apps","age","seasons","titles","awards","streak","longest"]:
				if not row.get(metric) is int or row[metric] < 0: return false
			if row.apps == 0 or not row.get("total_rating") is float or not row.get("peak_form") is float: return false
			for field in ["name","club","position"]:
				if not row.get(field) is String: return false
	for rec in store.records.values():
		if not rec is Dictionary or not rec.get("name") is String or not rec.get("value") is int or not rec.get("season") is int:
			return false
	if not store.get("news") is Array or not store.get("honours") is Array: return false
	for entry in store.news:
		if not entry is Dictionary or not entry.get("season") is int or not entry.get("week") is int or not entry.get("text") is String: return false
	for year in store.honours:
		if not year is Dictionary or not year.get("season") is int or not year.get("champion") is String: return false
		if not year.get("awards") is Array or year.awards.size() != PRIZES.size(): return false
		for list in year.awards:
			if not list is Array: return false
			for nominee in list:
				if not nominee is Dictionary: return false
				for key in ["name","club","position"]:
					if not nominee.get(key) is String: return false
				if not nominee.get("minutes") is int or not nominee.get("rating") is float: return false
				if typeof(nominee.get("value")) not in [TYPE_INT,TYPE_FLOAT]: return false
	return true
