extends RefCounted

# Each club has a cohort of its own. The controlled player replaces the
# number ten in the selected XI only, so a transfer leaves no stale copies.
const TRACKS = [
	["Finisher","Score twice in three appearances","finishing",2],
	["Creator","Provide two assists in three appearances","passing",2],
	["Anchor","Concede at most one goal twice in three games","defending",2]
]

# The same three programmes for a goalkeeper, with the number one of the club.
const TRACKS_HANDS = [
	["Shot stopper","Make nine saves in three appearances","defending",9],
	["Safe hands","Keep a clean sheet in three appearances","control",1],
	["Commander","Concede at most one goal twice in three games","stamina",2]
]
static func tracks(c) -> Array: return TRACKS_HANDS if c.Keeper.mine(c) else TRACKS

static func cohort(c,r):
	r.origin = c.competition_key
	if r.get("intake",0)==c.season: return r.teams
	var old = r.get("teams",[])
	var teams = []
	for club in c.CLUBS.size():
		var rng = RandomNumberGenerator.new()
		rng.seed = hash([c.competition_key,club,c.season,"academy"])
		var players = []
		var quality = clampi(roundi((c._strength(club)-65)/3.0),-3,5)
		for i in 11:
			var p = {"name":c.FIRST[rng.randi()%c.FIRST.size()]+" "+c.LAST[rng.randi()%c.LAST.size()],
				"position":c.ROLES[i],"number":i+1,"rating":rng.randi_range(52,65)+quality,
				"age":rng.randi_range(16,17) if old.is_empty() else 16}
			c.Development.initialize(p,50000000+c.season*20000+c.kit_id(club)*20+i,false)
			preload("res://career/names.gd").settle(p,c.competition_key)
			if not old.is_empty() and old[club][i].age==16:
				p = old[club][i]
				p.age = 17
			p.merge({"apps":0,"goals":0,"assists":0,"xp":0,"base":p.rating},true)
			players.append(p)
		teams.append(players)
	r.teams = teams
	r.intake = c.season
	r.base = c.squad()[9].rating
	return teams

static func strength(c,r,team,include_user=true):
	var total = 0
	for i in 11:
		total+=c.skill if include_user and team==c.club_id and i==9 else r.teams[team][i].rating
	return total/11.0

static func score(rng,edge):
	var goals = 0
	for i in 6:
		if rng.randf()<clampf(.26+edge*.009,.12,.41): goals+=1
	return goals

static func credit(c,r,team,gf,ga,rng,stats,offset,personal=0,created=0,fit=true):
	var xi = r.teams[team]
	var choices = []
	var own = team==c.club_id and fit
	var live = stats.size()==22
	for i in 11:
		if own and i==9: continue
		var p = xi[9 if own and i==0 and c.Keeper.mine(c) else i]	# see keeper.gd
		p.apps+=1
		p.xp+=2+int(gf>ga)+int(i<6 and ga==0)
		if live:
			var line = stats[offset+i]
			p.goals+=line.goals
			p.assists+=line.assists
			p.xp+=line.goals+line.assists
		elif i>0:
			for n in maxi(1,roundi(c.Development.goal_share(p.position)*p.rating/12.0)): choices.append(i)
	if not live:
		for n in maxi(0,gf-personal):
			var scorer = choices[rng.randi()%choices.size()]
			xi[scorer].goals+=1
			xi[scorer].xp+=1
			if n<created or rng.randf()>.65: continue
			var helper = choices[rng.randi()%choices.size()]
			if helper!=scorer:
				xi[helper].assists+=1
				xi[helper].xp+=1
	for p in xi:
		if p.xp>=21 and p.rating<p.potential:
			p.xp-=21
			c.Development.adjust_rating(p,p.rating+1)

static func record_game(c,r,left,right,gf,ga,scoreline,goals,assists,fit,cup):
	var rng = RandomNumberGenerator.new()
	rng.seed = hash([c.season,c.week,left,right,cup])
	var stats = scoreline[4] if scoreline.size()>4 else []
	credit(c,r,left,gf,ga,rng,stats,0,goals,assists,fit)
	credit(c,r,right,ga,gf,rng,stats,11)
	if left!=c.club_id or not fit: return
	var session = r.get("session",{})
	if session.is_empty(): return
	session.games+=1
	var hands = r.get("last_hands",{}) if c.Keeper.mine(c) else {}
	session.progress+=[goals,assists,int(ga<=1)][session.track] if hands.is_empty() else [hands.saves,hands.clean,int(ga<=1)][session.track]
	var track = tracks(c)[session.track]
	var passed = session.progress>=track[3]
	if passed or session.games==3:
		session.passed = passed
		r.last_session = session
		r.erase("session")
		if passed:
			var p = c.squad()[9]
			p[track[2]] = mini(99,p[track[2]]+2)
			c.trust = mini(100,c.trust+4)
			r.completed = r.get("completed",0)+1
			if not c.legacy.is_empty(): c.Legacy._story(c,"%s completed the %s programme with %s."%[p.name,track[0],session.mentor])

static func mentor(c,index):
	if c.Keeper.mine(c): return c.squad()[11]
	var best = c.squad()[1]
	for p in c.squad():
		if p.id==10 or p.position=="GK": continue
		if p[TRACKS[index][2]]>best[TRACKS[index][2]]: best = p
	return best

static func start(c,r,index):
	if index not in range(3) or r.has("session") or c.squad()[9].age>=18 or c.squad()[9].stage!=0: return
	r.session = {"mentor":mentor(c,index).name,"track":index,"games":0,"progress":0}
	c._save()

# Combined U18 league and cup totals. Tie-breaks favour assists and then
# fewer appearances. Copy only the stat line so old winners cannot change.
static func rankings(c,r):
	cohort(c,r)
	var lines = []
	for club in r.teams.size():
		for p in r.teams[club]:
			if p.apps>0:
				lines.append({"id":p.id,"name":p.name,"club":club,"apps":p.apps,"goals":p.goals,"assists":p.assists})
	var star = {"id":10,"name":c.squad()[9].name,"club":c.club_id,"apps":0,"goals":0,"assists":0}
	for match_row in r.history:
		if match_row.season!=c.season or not match_row.fit: continue
		star.apps+=1
		star.goals+=match_row.goals
		star.assists+=match_row.assists
	if star.apps>0: lines.append(star)
	lines.sort_custom(func(a,b):
		if a.goals!=b.goals: return a.goals>b.goals
		if a.assists!=b.assists: return a.assists>b.assists
		if a.apps!=b.apps: return a.apps<b.apps
		return a.id<b.id)
	return lines
