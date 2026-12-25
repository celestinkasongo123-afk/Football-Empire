extends RefCounted
const Registry = preload("res://career/registrations.gd")

static func pool(c):
	return c.legacy.get("unsigned",[])

static func release(c,p,club):
	if not c.legacy.has("unsigned"): c.legacy.unsigned=[]
	p.erase("cover_slot")
	c.legacy.unsigned.append({"player":p,"from":club,"year":c.season})

static func intake(c):
	if c.legacy.is_empty():
		c.legacy={"lifetime":{},"current":{},"honours":[],"news":[],"records":{},"start":c.season,"round":c.week}
	if c.legacy.get("agent_year",0)==c.season: return
	c.legacy.agent_year=c.season
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(["agents",c.league_id,c.season])
	for i in range(11,18):
		var p={"name":c.FIRST[rng.randi()%c.FIRST.size()]+" "+c.LAST[rng.randi()%c.LAST.size()],
			"position":c.ROLES[i],"number":i+1,"age":rng.randi_range(20,31),"rating":rng.randi_range(65,78)}
		c.Development.initialize(p,c.next_id,false)
		preload("res://career/names.gd").settle(p,c.competition_key)
		c.next_id+=1
		release(c,p,-1)

static func cost(p):
	return maxi(1,p.rating-50)*8000

static func opening(c,team,entry):
	if team==entry.from or c.budgets[team]<cost(entry.player): return -1
	var pick=-1
	var squad=c.rosters[team]
	for slot in range(11,18):
		var old=squad[slot]
		if Registry.settled(old) or old.has("graduate") or old.get("signed_year",0)==c.season: continue
		if old.position!=entry.player.position: continue
		if pick<0 or old.rating<squad[pick].rating: pick=slot
	return pick

static func recruit_free(c,team,id):
	if not c.Market.open(c): return false
	for entry in pool(c):
		var p=entry.player
		if p.id!=id: continue
		var slot=opening(c,team,entry)
		if slot<0: return false
		var old=c.rosters[team][slot]
		pool(c).erase(entry)
		release(c,old,team)
		p.number=slot+1
		p.signed_year=c.season
		c.rosters[team][slot]=p
		c.budgets[team]-=cost(p)
		c.transfers.append("S%d R%d   %s joins %s on a free. %s released."%[c.season,c.week,p.name,c.CLUBS[team],old.name])
		return true
	return false

static func advance(c):
	if c.week==1:
		if c.mode=="manager" and not c.background and c.legacy.has("agent_year"): intake(c)
	if c.week not in [2,13] or pool(c).is_empty(): return
	var candidates=pool(c).duplicate()
	candidates.sort_custom(func(a,b):return a.player.rating>b.player.rating)
	var used={}
	for entry in candidates:
		var best=-1
		var gain=0
		for team in c.rosters.size():
			if used.has(team) or (team==c.club_id and c.mode=="manager" and not c.background): continue
			var slot=opening(c,team,entry)
			if slot<0: continue
			var delta=entry.player.rating-c.rosters[team][slot].rating
			if delta>gain:
				best=team
				gain=delta
		if best>=0 and recruit_free(c,best,entry.player.id): used[best]=true

const VIEWS = ["All players", "Shortlist", "Upgrades", "Under 23"]

static func browse(c,view):
	var rows=[]
	for entry in pool(c):
		var p=entry.player
		if view==1 and not entry.get("tracked",false): continue
		if view==2:
			var slot=opening(c,c.club_id,entry)
			if slot<0 or p.rating<=c.squad()[slot].rating: continue
		if view==3 and p.age>=23: continue
		rows.append(entry)
	if view==2: rows.sort_custom(func(a,b): return a.player.rating>b.player.rating)
	if view==3: rows.sort_custom(func(a,b): return a.player.potential>b.player.potential)
	return rows
