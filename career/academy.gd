extends RefCounted

static func active(c):
	return c.mode=="player" and c.squad()[9].age<18 and c.squad()[9].get("stage",1)==0

static func record(c):
	var p = c.squad()[9]
	if not p.has("academy"):
		p.academy = {"apps":0,"goals":0,"assists":0,"merit":0,"history":[],"titles":[],"tables":{}}
	return p.academy

static func ready(c):
	if not active(c): return false
	var r = record(c)
	return r.apps>=6 and r.merit>=12 and c.trust>=45

static func promote(c):
	if not ready(c): return
	var p = c.squad()[9]
	p.stage = 1
	p.academy.debut_offer = "S%d   R%d"%[c.season,c.week]
	c.trust = maxi(55,c.trust)
	c.Legacy._story(c,"%s joins the first team at %s aged %d."%[p.name,c.club,p.age])
	c._save()

static func available(c):
	return active(c) and c.fitness>=55 and c.squad()[9].get("injury",0)<=0

static func fixture(c):
	if not available(c): return {}
	return {"academy":true,"key":"Academy League","away":c.fixtures()[0][0]!=c.club_id,
		"id":c.kit_id(c.opponent_id()),"opponent":c.opponent()}

static func side(c,club):
	var players = []
	var rng = RandomNumberGenerator.new()
	rng.seed = hash([c.competition_key,club,c.season,"academy"])
	for i in 11:
		if club==c.club_id and i==9:
			players.append(c.squad()[9].duplicate(true))
			continue
		var p = {"name":c.FIRST[rng.randi()%c.FIRST.size()]+" "+c.LAST[rng.randi()%c.LAST.size()],
			"position":c.ROLES[i],"number":i+1,"rating":rng.randi_range(52,65),"age":rng.randi_range(16,17)}
		c.Development.initialize(p,50000000+c.kit_id(club)*20+i,false)
		players.append(p)
	return players

static func standings(c,season):
	var r = record(c)
	if not r.tables.has(season):
		r.tables[season] = []
		for name in c.CLUBS:
			r.tables[season].append({"name":name,"pts":0,"played":0,"gf":0,"gd":0})
	var sorted = r.tables[season].duplicate()
	sorted.sort_custom(c.Universe.higher)
	return sorted

static func update(row,gf,ga):
	row.played+=1
	row.gf+=gf
	row.gd+=gf-ga
	row.pts+=3 if gf>ga else 1 if gf==ga else 0

static func advance(c,score):
	if not active(c): return
	var r = record(c)
	standings(c,c.season)
	var table = r.tables[c.season]
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(["academy",c.competition_key,c.season,c.week])
	var fit = available(c)
	for game in c.fixtures():
		var own = c.club_id in game
		var left = c.club_id if own else game[0]
		var right = c.opponent_id() if own else game[1]
		var gf = 0
		var ga = 0
		for i in 6:
			if rng.randf()<.26: gf+=1
			if rng.randf()<.26: ga+=1
		if own and not score.is_empty():
			gf = score[0]
			ga = score[1]
		update(table[left],gf,ga)
		update(table[right],ga,gf)
		if not own: continue
		var goals = 0
		var assists = 0
		if not score.is_empty():
			goals = score[2]
			assists = score[3]
		elif fit:
			for i in gf:
				var roll = rng.randf()
				if roll<.22*c.Development.goal_share(c.squad()[9].position): goals+=1
				elif roll>.78: assists+=1
		var points = 0
		if fit:
			points = 1+int(c.trained)+int(gf>ga)+mini(2,goals+assists)
			r.apps+=1
			r.goals+=goals
			r.assists+=assists
			r.merit+=points
			c.trust = mini(100,c.trust+mini(2,points-1))
			c._improve(.12*points)
		r.history.push_front({"season":c.season,"week":c.week,"rival":c.opponent(),"gf":gf,"ga":ga,
			"goals":goals,"assists":assists,"points":points,"fit":fit,"played":not score.is_empty()})
	if c.week==c.rounds() and standings(c,c.season)[0].name==c.club and table[c.club_id].played==c.rounds():
		r.titles.append(c.season)
		c.Legacy._story(c,c.club+" win the Academy League!")
