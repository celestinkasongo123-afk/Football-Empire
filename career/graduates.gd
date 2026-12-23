extends RefCounted
const Registry = preload("res://career/registrations.gd")
const Pool = preload("res://career/prospects.gd")

# Continue the home division's youth development after the user's promotion.
# These fixtures no longer change the user's frozen U18 results or awards.
static func background_round(c,r,fixtures):
	Pool.cohort(c,r)
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(["intake",c.competition_key,c.season,c.week])
	for game in fixtures:
		var x = game[0]
		var y = game[1]
		var edge = Pool.strength(c,r,x,false)-Pool.strength(c,r,y,false)
		var gf = Pool.score(rng,edge)
		var ga = Pool.score(rng,-edge)
		Pool.credit(c,r,x,gf,ga,rng,[],0,0,0,false)
		Pool.credit(c,r,y,ga,gf,rng,[],11,0,0,false)

static func finish(c):
	if c.mode!="player": return
	var r = c.squad()[9].get("academy",{})
	if r.get("intake",0)!=c.season or r.get("origin",c.competition_key)!=c.competition_key: return
	if not r.has("graduates"): r.graduates = []
	for club in c.rosters.size():
		var squad = c.rosters[club]
		var best = {}
		var slot = -1
		var value = -INF
		for p in r.teams[club]:
			if p.age!=17 or p.apps<5: continue
			for i in range(11,squad.size()):
				var old = squad[i]
				if Registry.settled(old) or (old.has("graduate") and old.age<=23) or old.id==10: continue
				if c.Legacy.role(p.position)!=c.Legacy.role(old.position): continue
				var score = p.rating+.4*p.potential+.2*(p.goals+p.assists)-.25*old.rating+.1*old.age
				if score>value:
					value = score
					slot = i
					best = p
		if slot<0: continue
		var newcomer = best.duplicate()
		newcomer.age = 18
		newcomer.number = slot+1
		newcomer.graduate = c.season
		var released = squad[slot]
		preload("res://career/free_agents.gd").release(c,released,club)
		squad[slot] = newcomer
		r.graduates.push_front({"id":best.id,"name":best.name,"position":best.position,"club":c.CLUBS[club],
			"year":c.season,"rating":best.rating,"apps":best.apps,"goals":best.goals,"assists":best.assists})
		if club==c.club_id:
			c.Legacy._story(c,"%s sign academy graduate %s. %s leaves the squad."%[c.club,best.name,released.name])

static func swap_slots(squad,a,b):
	var p = squad[a]
	squad[a] = squad[b]
	squad[b] = p
	squad[a].number = a+1
	squad[b].number = b+1

static func rotate(c):
	for club in c.rosters.size():
		if club==c.club_id and c.mode=="manager" and not c.background: continue
		var squad = c.rosters[club]
		for i in 11:
			var starter = squad[i]
			if not starter.has("cover_slot"): continue
			var bench = starter.cover_slot
			starter.erase("cover_slot")
			if starter.rating<squad[bench].rating: swap_slots(squad,i,bench)
		if (c.week-1+club)%5!=0: continue
		for bench in range(11,18):
			var p = squad[bench]
			if not p.has("graduate") or p.age>21: continue
			var pick = -1
			for i in 11:
				if i==9 or squad[i].has("cover_slot"): continue
				if squad[i].position!=p.position and not (p.position=="AM" and squad[i].position=="CM"): continue
				if pick<0 or squad[i].rating<squad[pick].rating: pick=i
			if pick<0: continue
			p.cover_slot = bench
			swap_slots(squad,pick,bench)

static func report(c,r):
	var origin = r.get("origin",c.competition_key)
	var league = c.world.get(origin,{})
	var players = {}
	var clubs = c.Universe.groups[c.Universe.ids.find(origin)]
	var rosters = league.get("rosters",c.rosters)
	for i in rosters.size():
		for p in rosters[i]:
			if p.has("graduate"): players[p.id]={"rating":p.rating,"club":clubs[i]}
	var totals = league.get("legacy",c.legacy).get("lifetime",{})
	var rows = []
	for grad in r.get("graduates",[]):
		var p = players.get(grad.id,{})
		var stats = totals.get(grad.id,{})
		rows.append(grad.merged({"overall":p.get("rating",0),"current":p.get("club",stats.get("club",grad.club)),
			"senior":stats.get("apps",0),"scored":stats.get("goals",0),"created":stats.get("assists",0),
			"debut":stats.get("debut","Awaiting debut")}))
	return rows
