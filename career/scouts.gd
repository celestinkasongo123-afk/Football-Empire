extends RefCounted
## Scouting, bids and the academy of a manager. Reports name real players of the
## leagues of this career. A squad always has 18 places, so somebody goes the other way.

const Tour = preload("res://career/tournaments.gd")
const LINES := ["Any position","Goalkeeper","Defender","Midfielder","Forward"]
const AGES := ["Any age","Up to 21","22 to 28"]
const GROUPS := {"GK":1,"DEF":2,"MID":3,"FWD":4}

static func areas(c) -> Array: return ["Own league","Abroad"] if c.league_id < 3 else ["Own league","Europe","South America","Rest of the world"]

static func _in_area(c, key: String, area: int) -> bool:
	if area == 0: return key == c.competition_key
	if key == c.competition_key: return false
	if c.league_id < 3: return true
	var home: String = c.Prizes.area(key)
	return home == "Europe" if area == 1 else home == "South America" if area == 2 else home not in ["Europe","South America"]

static func rounds_for(c) -> int: return maxi(1,4-c.Office.stars(c,"scout")/2-(1 if c.Office.of(c).background == 2 else 0))
static func places(c) -> int: return 3 if c.Office.stars(c,"scout") >= 4 else 2

static func send(c, area: int, line: int, age: int) -> bool:
	var o: Dictionary = c.Office.of(c)
	if c.Office.idle(c) or o.tasks.size() >= places(c): return false
	if o.tasks.any(func(t): return t.area == area and t.line == line and t.age == age): return false
	o.tasks.append({"area":area,"line":line,"age":age,"left":rounds_for(c)})
	c._save()
	return true

## Where a player is now: [state, team, slot], or nothing.
static func find(c, id: int) -> Array:
	for state in [c]+c.world.values():
		for n in state.rosters.size(): for i in state.rosters[n].size(): if state.rosters[n][i].id == id: return [state,n,i]
	return []

static func _ours(c, at: Array) -> bool: return at[0] is Object and at[1] == c.club_id

static func value(p: Dictionary) -> int:
	# Every point costs more than the one before: about 1m at 70, 5m at 80, 27m at 90.
	var price := 100000.0*exp((p.rating-55)*.16)
	price *= 1.0+maxi(0,p.potential-p.rating)*.04*(1.0 if p.age <= 24 else .3)
	if p.age >= 31: price *= .6
	return 10000*roundi(price/10000.0)

## What the club would sell for. It stays the same for a whole window.
static func price(c, at: Array) -> int:
	var p: Dictionary = at[0].rosters[at[1]][at[2]]
	var rng := Tour._dice(c,["price",p.id,c.season,int(c.week > 8)])
	return 10000*roundi(value(p)*(1.15 if at[2] < 11 else .9)*rng.randf_range(.85,1.3)/10000.0)

static func dawn(c, o: Dictionary) -> void:
	for t in o.tasks.duplicate():
		t.left -= 1
		if t.left <= 0:
			o.tasks.erase(t)
			_report(c,o,t)
	o.bids = o.bids.filter(func(b): return c.Market.open(c) and c.squad().any(func(p): return p.id == b.id) and find(c,b.back).size() > 0)
	if c.Market.open(c): _call(c,o)
	if c.week == maxi(4,c.rounds()/5): _class(c,o)
	for p in o.youth: if c.week%6 == 0 and p.rating < p.potential: c.Development.adjust_rating(p,p.rating+1)

static func _report(c, o: Dictionary, t: Dictionary) -> void:
	var skill: int = c.Office.stars(c,"scout")
	var rng := Tour._dice(c,["report",c.season,c.week,t.area,t.line,t.age])
	var own := {}	# the weakest first choice of every position
	for p in c.squad().slice(0,11): own[p.position] = mini(own.get(p.position,99),p.rating)
	var pool := []
	for state in [c]+c.world.values():
		if not _in_area(c,state.competition_key,t.area): continue
		for n in state.rosters.size():
			if state.competition_key == c.competition_key and n == c.club_id: continue
			for i in state.rosters[n].size():
				var p: Dictionary = state.rosters[n][i]
				if t.line > 0 and GROUPS[c.Legacy.role(p.position)] != t.line: continue
				if t.age == 1 and p.age > 21 or t.age == 2 and (p.age < 22 or p.age > 28): continue
				if value(p) > c.budgets[c.club_id]*1.1 or not own.has(p.position) or p.get("moved",0) == c.season: continue
				var gain: float = p.rating-own[p.position]
				var worth: float = gain+(maxf(0,p.potential-p.rating)*.55 if p.age <= 23 else 0.0)-3.0*value(p)/maxf(1000000.0,c.budgets[c.club_id])+rng.randf_range(-1,1)*(7-skill)
				if wish(c,state,n,p) != "": worth -= 6
				pool.append([worth,p,state.competition_key,n])
	pool.sort_custom(func(a,b): return a[0] > b[0])
	var blur := 6-skill
	var rows := []
	for item in pool.slice(0,5):
		var p: Dictionary = item[1]
		var off := rng.randi_range(-blur,blur)/2
		rows.append({"id":p.id,"key":item[2],"n":item[3],"low":clampi(p.potential+off-blur,p.rating,99),"high":clampi(p.potential+off+blur,p.rating,99)})
	o.reports.push_front({"season":c.season,"week":c.week,"area":t.area,"line":t.line,"age":t.age,"rows":rows})
	if o.reports.size() > 6: o.reports.pop_back()
	c.Inbox.send(c,"report%d%d%d"%[t.area,t.line,t.age],"Your scouts are back","%s, %s, %s: %d name%s."%[areas(c)[mini(t.area,areas(c).size()-1)],LINES[t.line].to_lower(),AGES[t.age].to_lower(),rows.size(),"" if rows.size() == 1 else "s"],"Scouting")

## Why a player would not come, or nothing.
static func wish(c, state, n: int, p: Dictionary) -> String:
	var theirs := 0.0
	for i in 11: theirs += state.rosters[n][i].rating/11.0
	if theirs-c._strength(c.club_id) > 5.0 and p.age < 32 and c.Office.of(c).rep < 85: return "wants to stay at a bigger club"
	if p.rating > c._strength(c.club_id)+7: return "wants to play for titles"
	return ""

## The player of the squad who would leave: same position, the weakest.
static func partners(c, position: String) -> Array:
	var out := range(c.squad().size()).filter(func(i): return c.squad()[i].position == position and c.squad()[i].get("moved",0) != c.season)
	out.sort_custom(func(a,b): return c.squad()[a].rating < c.squad()[b].rating)
	return out

## Half of what the player who leaves is worth comes off the price.
static func net(c, fee: int, slot: int) -> int: return maxi(0,fee-value(c.squad()[slot])/2)

## Offers a share of what the player is worth. Returns {ok, words}.
static func bid(c, id: int, share: float, slot: int) -> Dictionary:
	var o: Dictionary = c.Office.of(c)
	if c.Office.idle(c) or not c.Market.open(c): return {"ok":false,"words":"The window is closed."}
	var at := find(c,id)
	if at.is_empty() or _ours(c,at): return {"ok":false,"words":"This player is no longer there."}
	var p: Dictionary = at[0].rosters[at[1]][at[2]]
	if slot not in partners(c,p.position): return {"ok":false,"words":"Nobody can make room for this position."}
	var round := str([c.season,c.week])
	if o.get("tried",{}).get(id,"") == round: return {"ok":false,"words":"They want to sleep on it. Ask again next round."}
	var why := wish(c,at[0],at[1],p)
	if why != "": return {"ok":false,"words":"%s %s."%[p.name,why]}
	var offer := 10000*roundi(value(p)*share/10000.0)
	if net(c,offer,slot) > c.budgets[c.club_id]: return {"ok":false,"words":"The budget is too small."}
	var ask := price(c,at)
	if offer < ask:
		if not o.has("tried"): o.tried = {}
		o.tried[id] = round
		c._save()
		return {"ok":false,"words":"They say no. £%s would change their mind."%c.Office.money(ask)}
	_trade(c,at,slot,net(c,offer,slot))
	c._save()
	return {"ok":true,"words":"%s signs."%p.name}

static func _trade(c, at: Array, slot: int, cash: int) -> void:
	var state = at[0]
	var theirs: Array = state.rosters[at[1]]
	var ours: Array = c.squad()
	var come: Dictionary = theirs[at[2]]
	var go: Dictionary = ours[slot]
	for p in [come,go]:
		p.erase("cover_slot")
		p.erase("listed")
		p.moved = c.season
	if not state is Object: c.Medical.discharge([[go]])
	theirs[at[2]] = go
	ours[slot] = come
	go.number = at[2]+1
	come.number = slot+1
	c.budgets[c.club_id] = mini(30000000,c.budgets[c.club_id]-cash)
	state.budgets[at[1]] = maxi(0,state.budgets[at[1]]+cash)
	var there: String = c.Universe.groups[state.league_id][at[1]]
	c.transfers.append("S%d R%d   %s from %s   /   %s goes the other way%s"%[c.season,c.week,come.name,there,go.name,"   /   £%s"%c.Office.money(absi(cash)) if cash != 0 else ""])
	c.Legacy.ready(c)
	c.Legacy._story(c,"%s joins %s from %s. %s leaves."%[come.name,c.club,there,go.name])
	var o: Dictionary = c.Office.of(c)
	o.listed.erase(go.id)
	o.solo.erase(go.id)
	o.bids = o.bids.filter(func(b): return b.id != go.id and b.back != come.id)

# ---- other clubs call ----

static func _call(c, o: Dictionary) -> void:
	var rng := Tour._dice(c,["call",c.season,c.week])
	if o.bids.size() >= 3 or rng.randf() > (.85 if o.listed.size() else .45): return
	var ours: Array = c.squad().filter(func(p): return p.get("moved",0) != c.season and not o.bids.any(func(b): return b.id == p.id))
	var listed := ours.filter(func(p): return p.id in o.listed)
	if listed.size(): ours = listed
	if ours.is_empty(): return
	ours.sort_custom(func(a,b): return a.rating > b.rating)
	var p: Dictionary = ours[rng.randi()%mini(6,ours.size())]
	var pool := []
	for state in [c]+c.world.values():
		for n in state.rosters.size():
			if state.competition_key == c.competition_key and n == c.club_id or state.budgets[n] < value(p)*1.1: continue
			for q in state.rosters[n]:
				if q.position == p.position and q.rating < p.rating and q.rating >= p.rating-9 and q.get("moved",0) != c.season: pool.append([state.competition_key,n,q])
	if pool.is_empty(): return
	var pick: Array = pool[rng.randi()%pool.size()]
	var fee: int = 10000*roundi((value(p)-value(pick[2])*.5)*rng.randf_range(.8 if p.id in o.listed else .95,1.35)/10000.0)
	fee = maxi(50000,fee)
	o.bids.append({"id":p.id,"key":pick[0],"n":pick[1],"back":pick[2].id,"fee":fee})
	var where: String = c.Universe.groups[c.Universe.ids.find(pick[0])][pick[1]]
	c.Inbox.send(c,"bid%d"%p.id,"%s want %s"%[where,p.name],"£%s and %s, overall %d, in return."%[c.Office.money(fee),pick[2].name,pick[2].rating],"Market")

static func sell(c, index: int, yes: bool) -> bool:
	var o: Dictionary = c.Office.of(c)
	if index not in range(o.bids.size()): return false
	var b: Dictionary = o.bids[index]
	o.bids.remove_at(index)
	var slot: int = c.squad().find_custom(func(p): return p.id == b.id)
	var at := find(c,b.back)
	if yes and slot >= 0 and at.size() and c.Market.open(c) and not (_ours(c,at)): _trade(c,at,slot,-b.fee)
	else: yes = false
	c._save()
	return yes

static func list(c, id: int) -> void:
	var o: Dictionary = c.Office.of(c)
	if id in o.listed: o.listed.erase(id)
	else: o.listed.append(id)
	c._save()

# ---- the academy ----

## Once a season three young players finish school.
static func _class(c, o: Dictionary) -> void:
	var skill: int = c.Office.stars(c,"youth")
	var level: float = c._strength(c.club_id)
	var rng := Tour._dice(c,["class",c.season,c.club])
	o.youth = o.youth.filter(func(p): return p.age < 19)
	for p in o.youth: p.age += 1
	for i in 3:
		var place := 11+(rng.randi()%7 if i > 0 else 1+rng.randi()%6)
		var p := {"name":"?","position":c.squad()[place].position,"number":place+1,"age":rng.randi_range(16,18),"rating":clampi(roundi(level-rng.randf_range(12,20)+skill*.8),44,72)}
		c.Development.initialize(p,c.next_id,false)
		c.next_id += 1
		p.potential = clampi(roundi(level+rng.randf_range(-8,4)+skill*1.5+(8 if rng.randf() < .05*skill else 0)),p.rating+4,94)
		preload("res://career/names.gd").settle(p,c.competition_key)
		if p.name == "?": p.name = c.FIRST[rng.randi()%c.FIRST.size()]+" "+c.LAST[rng.randi()%c.LAST.size()]
		p.graduate = c.season
		o.youth.push_front(p)
	o.youth = o.youth.slice(0,6)
	c.Inbox.send(c,"class","Three new faces from the academy","The head of youth would like you to have a look.","Academy")

## A reserve of the same position who makes room, or -1.
static func seat(c, p: Dictionary) -> int:
	var pick := -1
	for i in range(11,18):
		var old: Dictionary = c.squad()[i]
		if old.position == p.position and (pick < 0 or old.rating < c.squad()[pick].rating): pick = i
	return pick

static func promote(c, index: int) -> bool:
	var o: Dictionary = c.Office.of(c)
	if index not in range(o.youth.size()): return false
	var p: Dictionary = o.youth[index]
	var slot := seat(c,p)
	if slot < 0: return false
	var old: Dictionary = c.squad()[slot]
	o.youth.remove_at(index)
	preload("res://career/free_agents.gd").release(c,old,c.club_id)
	o.solo.erase(old.id)
	o.listed.erase(old.id)
	p.number = slot+1
	c.squad()[slot] = p
	c.Office.shift(o,{"fans":1.5,"board":.8},"%s moves up from the academy"%p.name,c)
	c.Legacy._story(c,"%s sign academy graduate %s. %s leaves the squad."%[c.club,p.name,old.name])
	c._save()
	return true
