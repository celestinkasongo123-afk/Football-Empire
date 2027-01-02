extends RefCounted

# The first three indexes preserve v3 fictional saves. Imported clubs use
# source identifiers on disk. Numeric offsets are for runtime graphics only.
const EXTRA = ["at.2","en.4","ar.1","jp.1","co.1","cn.1","mx.1","ma.1","dz.1","eg.1"]
static var db := {}
static var groups := []
static var ids := []
static var titles := []
static var offsets := []
static var keys := []
static var lists := []
static var schedule := []

static func load_data(names,clubs):
	if not groups.is_empty(): return
	db = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	for i in names.size():
		var local := []
		for n in clubs[i].size(): local.append("fiction.%d.%d"%[i,n])
		register("fiction.%d"%i,names[i],clubs[i],local,[])
	for item in db.competitions:
		var teams = item.clubs.map(func(k):return db.clubs[k].name)
		var matches := []
		var count = teams.size()/2
		for fixture in db.fixtures[item.id]:
			var a = item.clubs.find(fixture[1])
			var b = item.clubs.find(fixture[2])
			if matches.is_empty() or matches.back().size()==count: matches.append([])
			matches.back().append([a,b,fixture[0]])
		register(item.id,item.name,teams,item.clubs,matches)

	# Fixed 2025/26 membership, synthetic double round robin.
	for key in ["be.1","sco.1","at.1","gr.1","tr.1"]+EXTRA:
		var members = []
		for row in db.history[key]:
			if key in EXTRA.slice(2):
				if not row[0].begins_with("2025-"): continue
			elif row[0]<"2025-07" or row[0]>="2026-07": continue
			for k in [row[1],row[2]]:
				if k not in members: members.append(k)
		members.sort()
		var info = db.archive[key]
		register(key,info.country+" • "+info.name,members.map(func(k):return db.clubs[k].name),members,[])

static func register(key,title,teams,local,matches):
	offsets.append(keys.size())
	keys.append_array(local)
	ids.append(key)
	titles.append(title)
	groups.append(teams)
	lists.append(local)
	schedule.append(matches)

static func locate(n):
	return offsets.bsearch(n,false)-1

static func fixtures(index,week):
	if not schedule[index].is_empty(): return schedule[index][week-1]
	var wheel = range(groups[index].size())
	var count = wheel.size()
	for i in (week-1)%(count-1): wheel.insert(1,wheel.pop_back())
	var games := []
	for i in count/2:
		var pair = [wheel[i],wheel[-i-1]]
		if (((week-1)%(count-1)+i)%2==1)!=(week>=count): pair.reverse()
		games.append(pair)
	return games

static func spacing(index):
	if index<3: return 14
	return mini(9, int(330.0/(2*groups[index].size()-3)))

static func day(index,week,team=-1):
	if schedule[index].is_empty():
		return 219+spacing(index)*(week-1)
	var dates = []
	for matchday in schedule[index][week-1]:
		var d = Time.get_unix_time_from_datetime_string(matchday[2]+"T00:00:00")/86400-20454
		if team in [matchday[0],matchday[1]]: return d
		dates.append(d)
	dates.sort()
	return dates[dates.size()/2]

# Each competition stores the same league state. The user's identity,
# contract and save slot remain on the career when changing competitions.
const STATE = ["league_id","competition_key","registrations","season","week",
	"rosters","table","legacy","archive","budgets","next_id","results","records","seed_state"]

static func snapshot(c):
	var state = {}
	c.seed_state = c.rng.state
	for field in STATE: state[field] = c.get(field)
	state.round = c.week-1
	return state

static func install(c,state):
	for field in STATE: c.set(field,state[field])
	c.rng.seed = 481516+c.league_id
	c.rng.state = state.seed_state

static func create(c):
	var result = {}
	for i in groups.size():
		if (c.league_id<3)!=(i<3) or c.league_id==i: continue
		var other = c.get_script().new()
		other.background = true
		other.begin("manager",i,0,false)
		result[ids[i]] = snapshot(other)
	return result

static func valid(world,active,seen={}):
	if world.size()!=(2 if active<3 else groups.size()-4): return false
	for key in world:
		var i = ids.find(key)
		if i<0 or i==active or (i<3)!=(active<3) or not world[key] is Dictionary: return false
		var w = world[key]
		for field in STATE:
			if not w.has(field): return false
		if w.league_id!=i or w.competition_key!=key or w.registrations!=lists[i]: return false
		for field in ["table","archive","rosters","budgets","results","records"]:
			if not w[field] is Array: return false
		if w.table.size()!=groups[i].size() or w.rosters.size()!=w.table.size() or w.budgets.size()!=w.table.size(): return false
		if not w.week is int or w.week not in range(1,2*groups[i].size()-1): return false
		if not w.season is int or w.season<1 or not w.seed_state is int or not w.next_id is int: return false
		if not w.legacy is Dictionary or not preload("res://career/legacy.gd").valid(w.legacy): return false
		if not whole(w.archive,w.season,w.week,2*(groups[i].size()-1),groups[i].size()/2): return false
		for n in w.table.size():
			var row = w.table[n]
			if not row is Dictionary or row.get("name")!=groups[i][n]: return false
			for field in ["pts","gd","gf","ga","wins","losses","draws","played"]:
				if not row.get(field) is int: return false
			if not w.rosters[n] is Array or w.rosters[n].size()<18: return false
			for p in w.rosters[n]:
				if not p is Dictionary or not p.get("name") is String: return false
				for field in ["id","age","rating","potential","fitness","number"]:
					if not p.get(field) is int: return false
				if seen.has(p.id): return false
				seen[p.id] = true
	return true

static func higher(a,b):
	if a.pts!=b.pts: return a.pts>b.pts
	if a.gd!=b.gd: return a.gd>b.gd
	return a.gf>b.gf

static func preseason(c):
	if c.background or c.season<=1 or c.week!=1: return
	# Stop before opening day so same-day fixtures remain playable.
	_advance_until(c,365*(c.season-1)+day(c.league_id,1,c.club_id)-1)

static func advance(c):
	_advance_until(c,365*(c.season-1)+day(c.league_id,c.week,c.club_id))

static func _advance_until(c,now):
	for key in c.world:
		var w = c.world[key]
		var i = w.league_id
		if 365*(w.season-1)+day(i,w.week)>now: continue
		var other = c.get_script().new()
		other.background = true
		other.mode = "manager"
		other.skill = 70
		install(other,w)
		while 365*(other.season-1)+day(i,other.week)<=now:
			other.simulate()
		_trim(other)
		c.world[key] = snapshot(other)
		c.transfers.append_array(other.transfers)

## Leagues abroad keep the scores of this and the last two seasons. Everything
## would make a career slower and its save bigger every year.
static func _trim(state):
	if state.archive.is_empty() or state.archive[0][0]>=state.season-2: return
	state.archive = state.archive.filter(func(g): return g[0]>=state.season-2)

## Whether a list of scores is complete from its first season on.
static func whole(archive,season,week,length,games) -> bool:
	var first = archive[0][0] if archive.size() and archive[0] is Array and archive[0].size()==6 and archive[0][0] is int else season
	if first<1 or first>season or first>1 and first>maxi(1,season-2): return false
	return archive.size()==((season-first)*length+week-1)*games

static func fee(p):
	return preload("res://career/scouts.gd").value(p)

static func sign_player(c,key,n):
	if c.mode!="manager" or not c.Market.open(c) or not c.world.has(key): return false
	var w = c.world[key]
	if n not in range(w.rosters.size()): return false
	var p = w.rosters[n][8]
	var price = fee(p)
	if c.budgets[c.club_id]<price or p.get("moved",0)==c.season: return false
	var old = c.squad()[16]
	p.erase("cover_slot")
	p.number = old.number
	old.number = 9
	old.moved = c.season
	w.rosters[n][8] = old
	c.squad()[16] = p
	c.budgets[c.club_id]-=price
	w.budgets[n]+=price
	c.transfers.append("S%d   %s from %s   /   %s + £%d"%[c.season,p.name,groups[w.league_id][n],old.name,price])
	c._save()
	return true

static func terms(c,key,n):
	return assessment(c,key,n).get("deal",{})

static func assessment(c,key,n):
	if c.mode!="player" or not c.world.has(key): return {"reason":"Unavailable"}
	if c.signed: return {"reason":"Already signed"}
	var free: bool = c.Contract.unattached(c)
	if not c.Market.open(c) and not free: return {"reason":"Window closed"}
	if not c.Contract.agreed(c).is_empty(): return {"reason":"Pre-contract signed"}
	var w = c.world[key]
	var p = c.squad()[9]
	if n not in range(w.rosters.size()): return {"reason":"Unavailable"}
	if p.age<18: return {"reason":"Eligible at 18"}
	var rival = c.Keeper.incumbent(c,w.rosters[n])
	if c.skill+0.25*(p.potential-c.skill)+2*(c.form-6.5)<rival.rating-(7 if c.Story.dream(c)==lists[w.league_id][n] else 4)-(4 if float(c.Interest.of(c).clubs.get(lists[w.league_id][n],{}).get("heat",0.0))>=c.Interest.READY else 0): return {"reason":"Rating / form"}
	var base = maxi(1000,roundi(c.skill*c.skill*(1+c.form/10)))
	# The selling club values the remaining contract independently of the buyer.
	var price = 0 if free else base*100*c.years
	var resources = clampf(w.budgets[n]/10000000.0,0.4,2.0)
	var need = clampf((c.skill-rival.rating)/20.0,-0.5,1.0)
	var wage = maxi(1000,50*roundi(base*(0.6+0.4*resources+0.25*need)/50.0))
	if price+wage*4>w.budgets[n]: return {"reason":"Club budget"}
	if (w.season-1)*365+day(w.league_id,w.week,n)<(c.season-1)*365+day(c.league_id,c.week,c.club_id)-10: return {"reason":"Calendar gap"}
	return {"deal":{"wage":wage,"fee":price,"bonus":wage*(6 if free else 4)}}

# What belongs to the career and not to the league it is in.
const CARRIED = ["cups","salt","album","album_n","youth","talents","nations","ranking","ranking_from","gala","months","strike","tally","nights","crowns","won","told","office","house"]

static func _carry(c,old):
	for field in CARRIED:
		if old.legacy.has(field):
			c.Legacy.ready(c)[field] = old.legacy[field]
			old.legacy.erase(field)

## A manager goes to a club in another league.
static func exchange(c,key,n):
	var w = c.world[key]
	var old = snapshot(c)
	c.world.erase(key)
	c.world[c.competition_key] = old
	install(c,w)
	c.club_id = n
	_carry(c,old)

static func move(c,key,n):
	var deal = terms(c,key,n)
	if deal.is_empty(): return false
	var w = c.world[key]
	var pro = c.squad()[9]
	var previous = c.club
	c.Terms.release(c)
	# The matches of this season stay behind in the other league, see tally.gd.
	var apart: Dictionary = pro.get("elsewhere",{})
	pro.elsewhere = {"season":c.season,"apps":int(c.legacy.get("current",{}).get(pro.id,{}).get("apps",0))+(int(apart.apps) if apart.get("season",0) == c.season else 0)}
	c.Medical.discharge(c.rosters)
	var old = snapshot(c)
	c.Keeper.arrive(pro,w.rosters[n])
	var replacement = w.rosters[n][9]
	c.squad()[9] = replacement
	w.rosters[n][9] = pro
	c.Keeper.depart(pro,c.squad())
	c.budgets[c.club_id]+=deal.fee
	w.budgets[n]-=deal.fee+deal.bonus
	c.world.erase(key)
	c.world[c.competition_key] = old
	install(c,w)
	c.club_id = n
	pro.erase("coach_review")
	pro.erase("promise")
	pro.erase("listed")
	c.Contract.settled(c)
	if old.legacy.get("lifetime",{}).has(pro.id):
		if c.legacy.is_empty():
			c.legacy = {"lifetime":{}, "current":{}, "honours":[], "news":[], "records":{}, "start":c.season, "round":c.week}
		c.legacy.lifetime[pro.id] = old.legacy.lifetime[pro.id].duplicate(true)
	# Cups belong to the career, not to the league that was left.
	_carry(c,old)
	c.signed = true
	c.wage = deal.wage
	c.earnings+=deal.bonus
	c.years = 3
	c.trust = 50
	c.offers.clear()
	c.Arrival.begin(c,previous,int(deal.fee))
	c.transfers.append("S%d    %s    %s → %s    £%d"%[c.season,pro.name,previous,c.club,deal.fee])
	c._save()
	return true
