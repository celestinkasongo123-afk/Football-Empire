extends RefCounted
const Registry = preload("res://career/registrations.gd")
const Tournaments = preload("res://career/tournaments.gd")

const AFRICA = ["DR Congo","Nigeria","Morocco","Senegal","Ghana","Egypt","Algeria","Cameroon"]
const WORLD = ["Brazil","Argentina","France","England","Germany","Spain","Japan","Belgium"]

const NATIONAL = {
	"Africa Cup of Nations":AFRICA,
	"World Cup":WORLD,
	"European Championship":["England","France","Germany","Italy","Portugal","Spain","Netherlands","Belgium"],
	"Copa América":["Brazil","Argentina","Colombia","Uruguay","Peru","Chile","Ecuador","Paraguay"],
	"Asian Cup":["Japan","South Korea","Australia","Iran","Qatar","Saudi Arabia","Iraq","Uzbekistan"],
	"Gold Cup":["USA","Canada","Mexico","Jamaica","Panama","Costa Rica","Honduras","Guatemala"]
}

# National teams only. Club competitions are in tournaments.gd since 0.20.0. Seasons
# that were drawn before that still have club cups here and finish them.
static func draw(c):
	var entries = {}
	for title in NATIONAL:
		var nations = NATIONAL[title].duplicate()
		if title=="World Cup" and c.cups.has(c.season-1):
			var qualified = []
			for region in NATIONAL:
				if region=="World Cup": continue
				var last = c.cups[c.season-1].get(region,{}).get("teams",[])
				if last.size()==1: qualified.append(last[0][0])
			for country in nations:
				if country not in qualified: qualified.append(country)
			nations = qualified.slice(0,8)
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
	Tournaments.advance(c)
	if c.mode=="player" and c.week in [3,9,15]: youth_fixture(c)
	preload("res://career/youth.gd").advance(c)
	# Tournaments of national teams are in nations.gd since 0.24.0. Seasons that had
	# drawn them before finish the old ones.
	if not c.cups.has(c.season): return
	if c.cups[c.season].is_empty():
		if c.week<5: return
		c.cups[c.season] = draw(c)
	for key in c.cups[c.season]:
		var cup = c.cups[c.season][key]
		var offset = 2 if key=="World Cup" else 0
		while cup.teams.size()>1 and c.week>=offset+(6 if cup.teams.size()==8 else 12 if cup.teams.size()==4 else 20):
			resolve(c,key,cup)

static func fixture(c,key):
	if key in NATIONAL: return national_fixture(c,key)
	if key not in [c.competition_key,"Champions League"]: return {}
	var cup = c.cups.get(c.season,{}).get(key,{})
	if cup.is_empty() or cup.teams.size()<2: return {}
	var due = {8:6,4:12,2:20}[cup.teams.size()]
	if c.week!=due or not c.match_plan().minutes: return {}
	for i in cup.teams.size():
		if cup.teams[i][0]!=c.club: continue
		var opponent = cup.teams[-1-i][0]
		for league in [c]+c.world.values():
			var n = c.Universe.groups[league.league_id].find(opponent)
			if n>=0:
				return {"key":key,"away":i>=cup.teams.size()/2,"opponent":opponent,
					"id":c.Universe.offsets[league.league_id]+n,"roster":league.rosters[n]}
	return {}

static func resolve(c,key,cup,score=[],pens=[]):
	var participant = c.squad()[9].nation if key in NATIONAL else c.club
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
		if not score.is_empty() and participant in [a[0],b[0]]:
			home = score[0 if a[0]==participant else 1]
			away = score[1 if a[0]==participant else 0]
		var winner = a if home>away or (home==away and rng.randf()<0.5) else b
		var row = [a[0],b[0],home,away,winner[0]]
		if not pens.is_empty() and participant in [a[0],b[0]]:
			var kicks = pens.duplicate()
			if b[0]==participant: kicks.reverse()
			winner = a if kicks[0]>kicks[1] else b
			row[4] = winner[0]
			row.append(kicks)
		winners.append(winner)
		international(c,key,cup,a,b,home,away,winner[0],score)
		if c.mode=="player" and key not in NATIONAL and c.club in [a[0],b[0]] and not c.Contract.unattached(c):
			club_result(c,key,cup,row,score)
		cup.games.append(row)
	cup.teams = winners

static func international(c,key,cup,a,b,home,away,winner,score):
	if c.mode!="player" or key not in NATIONAL: return
	var p = c.squad()[9]
	if p.nation not in [a[0],b[0]]: return
	var opponent = b if p.nation==a[0] else a
	var team = a if p.nation==a[0] else b
	var goals = home if team==a else away
	var status = "Selected" if score.size()==4 else selection_status(c,team)
	var line = {"nation":p.nation,"opponent":opponent[0],"week":c.week,"status":status,
		"goals":0,"assists":0,"title":false,"season":c.season,"competition":key}
	if not cup.has("internationals"): cup.internationals = []
	cup.internationals.append(line)
	if status!="Selected": return
	var rng = RandomNumberGenerator.new()
	rng.seed = hash([key,p.nation,c.season,opponent[0]])
	for i in goals:
		var roll = rng.randf()
		var scoring = 0.33 if p.position=="ST" else 0.18 if p.position in ["LW","RW","AM"] else 0.07
		if roll<scoring: line.goals+=1
		elif roll<scoring+0.16: line.assists+=1
	if score.size()==4:
		line.goals = score[2]
		line.assists = score[3]
		line.played = true
	line.title = cup.teams.size()==2 and winner==p.nation
	p.caps=p.get("caps",0)+1
	p.international_goals=p.get("international_goals",0)+line.goals
	if p.caps in [1,10,25,50,100]: c.Pathway.milestone(c,p.nation+"   •   Senior debut" if p.caps==1 else "%s   •   %d senior caps"%[p.nation,p.caps])
	if line.title: c.Pathway.milestone(c,key+" winner")
	var headline = "%s called up for %s against %s in the %s."%[p.name,p.nation,opponent[0],key]
	if line.title: headline = "%s wins the %s with %s!"%[p.name,key,p.nation]
	c.Legacy._story(c,headline)

static func record(c):
	var rows = []
	for year in c.cups:
		for key in NATIONAL:
			rows.append_array(c.cups[year].get(key,{}).get("internationals",[]))
	rows.append_array(preload("res://career/nations.gd").rows(c))
	rows.sort_custom(func(a,b):return a.season>b.season if a.season!=b.season else a.week>b.week)
	return rows

static func youth_call(c):
	if c.mode!="player" or c.week not in [3,9,15]: return {}
	var p = c.squad()[9]
	if not preload("res://game/kits.gd").NATIONAL.has(p.nation): return {}
	if not youth_available(c) or not youth_selected(c): return {}
	var rival = youth_rival(c)
	return {"key":"U18 friendly","country":p.nation,"opponent":rival,"youth":true,
		"home_id":posmod(hash(p.nation),36),"id":posmod(hash(rival),36),"away":false}

static func youth_selected(c):
	return c.fitness>=60 and c.skill+2*(c.form-6.5)>=59 and not c.Medical.injured(c.squad()[9])

static func youth_available(c):
	var p = c.squad()[9]
	if p.age>=18: return false
	for row in c.youth:
		if row.season==c.season and row.week==c.week: return false
	return true

static func youth_rival(c, week := -1):
	var p = c.squad()[9]
	var rivals = WORLD.duplicate()
	for title in NATIONAL:
		if title!="World Cup" and p.nation in NATIONAL[title]: rivals = NATIONAL[title].duplicate()
	rivals.erase(p.nation)
	return rivals[(c.season*3+[3,9,15].find(c.week if week < 0 else week))%rivals.size()]

static func youth_fixture(c,score=[]):
	if not youth_available(c): return
	var p = c.squad()[9]
	var rival = youth_rival(c)
	var rng = RandomNumberGenerator.new()
	rng.seed = hash([p.nation,rival,c.season,c.week])
	var selected = not score.is_empty() or youth_selected(c)
	var home = 0
	var away = 0
	var goals = 0
	var assists = 0
	for i in (6 if score.is_empty() else 0):
		if rng.randf()<0.22: away+=1
		if rng.randf()<0.22+((c.skill-60)/400 if selected else 0.0):
			home+=1
			if selected:
				var roll = rng.randf()
				if roll<(0.30 if p.position in ["ST","LW","RW"] else 0.10): goals+=1
				elif roll>0.82: assists+=1
	if not score.is_empty():
		home = score[0]
		away = score[1]
		goals = score[2]
		assists = score[3]
	var result = "U18 friendly    %d – %d"%[home,away]
	c.youth.push_front({"played":not score.is_empty(),"nation":p.nation,"opponent":rival,"week":c.week,"status":"Selected" if selected else "Outside squad",
		"goals":goals,"assists":assists,"title":false,"season":c.season,"competition":result})
	if selected:
		c.Legacy._story(c,"%s represents %s U18 against %s. Final score %d–%d."%[p.name,p.nation,rival,home,away])
		c.trust = mini(100,c.trust+1+goals+assists)
		c.form = lerpf(c.form,preload("res://career/academy.gd").estimate(goals,assists,home-away),.15)

static func experience(c):
	return minf(2,c.squad()[9].get("caps",0)*0.2)+minf(1,c.youth.filter(func(r):return r.status=="Selected").size()*0.25)

static func selection_status(c,team):
	if c.squad()[9].age<18: return "Youth prospect"
	if c.fitness<60: return "Fitness"
	if c.Medical.injured(c.squad()[9]): return "Injured"
	if c.skill+2*(c.form-6.5)+experience(c)<maxf(69,team[1]-5): return "Outside squad"
	return "Selected"

static func national_fixture(c,key):
	if c.mode!="player": return {}
	var cup = c.cups.get(c.season,{}).get(key,{})
	if cup.is_empty() or cup.teams.size()<2: return {}
	var due = {8:6,4:12,2:20}[cup.teams.size()]+(2 if key=="World Cup" else 0)
	if c.week!=due: return {}
	for i in cup.teams.size():
		var team = cup.teams[i]
		if team[0]!=c.squad()[9].nation or selection_status(c,team)!="Selected": continue
		var rival = cup.teams[-1-i]
		return {"key":key,"country":team[0],"opponent":rival[0],"away":i>=cup.teams.size()/2,
			"id":posmod(hash(rival[0]),36),"home_id":posmod(hash(team[0]),36)}
	return {}

# A country with a published squad picks from it. Invented players only break in
# as seasons pass, and squad members whose club is not in the game join too.
static func _real_pool(c,pool,known):
	var gap = maxi(0,9-3*(c.season-1))
	var out = []
	for p in pool:
		if p.has("uid"): out.append(p)
		elif gap<9:
			p = p.duplicate(true)
			p.rating -= gap
			out.append(p)
	var here = {}
	for league in [c]+c.world.values():
		for squad in league.rosters:
			for p in squad:
				if p.has("uid"): here[p.uid] = true
	for card in known:
		var age = Registry.age_of(card.dob)+c.season-1
		if here.has(card.uid) or (c.season>1 and age>36): continue
		var p = {"position":Registry.COVER[card.role][0],"rating":Registry.estimate(card),"age":age,"name":card.name}
		c.Development.initialize(p,30000000+posmod(hash(card.uid),9000000),false)
		p.uid = card.uid
		Registry.grade(p,card)
		p.nation = card.nation
		if card.height>150: p.height_cm = card.height
		if card.foot!="": p.foot = card.foot
		out.append(p)
	return out

static func national_side(c,nation,own,youth=false):
	var pool = []
	for league in [c]+c.world.values():
		for squad in league.rosters:
			for p in squad:
				if p.id!=10 and p.nation==nation and (p.age<18 if youth else p.age>=18) and p.fitness>=60 and not c.Medical.injured(p):
					pool.append(p)
	var known = [] if youth or not Registry.modern(c) else Registry.nation(nation)
	if not known.is_empty(): pool = _real_pool(c,pool,known)
	pool.sort_custom(func(a,b):return a.rating>b.rating if a.rating!=b.rating else a.id<b.id)
	var side = []
	var seed_id = posmod(hash(nation),100000)
	for i in 11:
		if i==9 and own:
			side.append(c.squad()[9].duplicate(true))
			continue
		var role = c.Keeper.role(c,i) if own else c.ROLES[i]
		var index = pool.find_custom(func(p):return p.position==role)
		if index<0 and not known.is_empty():
			for other in Registry.COVER[role]:
				index = pool.find_custom(func(p):return p.position==other)
				if index>=0: break
		if index>=0:
			side.append(pool.pop_at(index).duplicate(true))
		else:
			var p = {"position":role,"nation":nation,"rating":(55 if youth else 69)+(seed_id+i)%7,"age":16+i%2 if youth else 24,
				"name":c.FIRST[(seed_id+i)%c.FIRST.size()]+" "+c.LAST[(seed_id+7*i)%c.LAST.size()]}
			c.Development.initialize(p,20000000+seed_id*11+i,false)
			p.nation = nation
			side.append(p)
		side[i].number = i+1
		side[i].erase("shirt")
	return side

static func club_result(c,key,cup,row,score):
	var player = c.squad()[9]
	var side = 0 if row[0]==c.club else 1
	var played = score.size()==4
	var minutes = c.match_plan().minutes
	var won = row[4]==c.club
	var line = {"player_id":player.id,"club":c.club,"opponent":row[1-side],
		"competition":key,"season":c.season,"week":c.week,"stage":cup.teams.size(),
		"gf":row[2+side],"ga":row[3-side],"won":won,"played":played,
		"appeared":played or minutes>0,"goals":0,"assists":0,
		"title":won and cup.teams.size()==2 and (played or minutes>0)}
	if row.size()>5: line.kicks = [row[5][side],row[5][1-side]]
	if played:
		line.goals = score[2]
		line.assists = score[3]
	elif minutes>0:
		var rng = RandomNumberGenerator.new()
		rng.seed = hash([key,c.season,c.week,player.id,line.opponent])
		var role = c.Roles.today(c)
		var share = 0.33 if role=="ST" else 0.18 if role in ["LW","RW","AM"] else 0.07
		for i in line.gf:
			var roll = rng.randf()*90.0/minutes
			if roll<share: line.goals+=1
			elif roll<share+0.16: line.assists+=1
	if not cup.has("club_results"): cup.club_results = []
	cup.club_results.append(line)
	if line.title:
		var name = "Champions League" if key=="Champions League" else "domestic cup"
		c.Legacy._story(c,"%s lifts the %s with %s!"%[player.name,name,c.club])

static func club_record(c):
	var rows = []
	var id = c.squad()[9].id
	for edition in c.cups.values():
		for cup in edition.values():
			for line in cup.get("club_results",[]):
				if line.player_id==id: rows.append(line)
	rows.append_array(Tournaments.record(c).filter(func(line): return line.player_id==id))
	rows.sort_custom(func(a,b):
		if a.season!=b.season: return a.season>b.season
		if a.week!=b.week: return a.week>b.week
		return a.competition<b.competition)
	return rows
