extends RefCounted
## Real players. data/registrations.json holds 37 Wikidata players with their
## team histories. data/squads.json holds squad lists from open tables. Both are
## placed when a career starts. data/ratings.json holds their ratings, see
## tools/import_ratings.py for where they come from.
const Development = preload("res://career/development.gd")
const Look = preload("res://world/athlete_look.gd")
const ROLES = ["GK","RB","LB","CB","CB","DM","RW","CM","ST","AM","LW","GK","CB","RB","CM","DM","ST","LW"]
# Where a player can line up, best first. The last three are for broad source groups.
const COVER = {"GK":["GK"],"RB":["RB","LB","CB"],"LB":["LB","RB","CB"],"CB":["CB","RB","LB"],"DM":["DM","CM","AM"],"CM":["CM","DM","AM"],
	"AM":["AM","CM","RW","LW"],"RW":["RW","LW","AM","ST"],"LW":["LW","RW","AM","ST"],"ST":["ST","LW","RW","AM"],
	"DEF":["CB","RB","LB"],"MID":["CM","DM","AM"],"FWD":["ST","RW","LW","AM"]}
static var database = {}
static var squads = {}
static var ratings = {}	# uid to overall, potential, six attributes if known, origin
static var cards = {}	# uid to source facts, for every known player
static var countries = {}	# nation to its real players, best first
static var plans = {}
static var histories = {}

static func _load():
	if not database.is_empty(): return
	var others = {}
	database = JSON.parse_string(FileAccess.get_file_as_string("res://data/registrations.json"))
	squads = JSON.parse_string(FileAccess.get_file_as_string("res://data/squads.json"))
	ratings = JSON.parse_string(FileAccess.get_file_as_string("res://data/ratings.json")).players
	for key in squads.clubs.keys()+[""]:
		for row in squads.clubs[key] if key!="" else squads.free:
			var card = {"club":key}
			for i in squads.fields.size(): card[squads.fields[i]] = row[i]
			for field in ["height","caps","worth","squad","shirt"]: card[field] = int(card[field])
			cards[card.uid] = card
			var pool = countries if card.squad else others
			if not pool.has(card.nation): pool[card.nation] = []
			pool[card.nation].append(card)
	# Countries without a published squad call up their best club players.
	for name in others:
		if not countries.has(name) and others[name].size()>=16 and others[name].any(func(card): return card.role=="GK"): countries[name] = others[name]
	for list in countries.values(): list.sort_custom(func(a,b): return a.worth>b.worth if a.worth!=b.worth else a.uid<b.uid)
	for name in countries: countries[name] = countries[name].slice(0,45)
	for club in database.clubs.values():
		for row in club: histories[row.uid] = row

static func rows(key):
	_load()
	return database.clubs.get(key,[])

## Wikidata record of a player, with the team history, or an empty dictionary.
static func record(uid):
	_load()
	return histories.get(uid,{})

static func card(uid):
	_load()
	return cards.get(uid,{})

## The published national squad, best first.
static func nation(name) -> Array:
	_load()
	return countries.get({"Congo DR":"DR Congo","United States":"USA"}.get(name,name),[])

static func age_of(dob) -> int:
	return 2026-int(dob.left(4))-int(dob.substr(5)>"08-01")

## Real players of a club by squad slot. With `keep_ten` slot nine stays free
## for the created player.
static func plan(key,keep_ten=false) -> Dictionary:
	_load()
	var name = "%s|%s"%[key,keep_ten]
	if plans.has(name): return plans[name]
	var out = {}
	if keep_ten: out[9] = null
	var waiting = []
	for row in squads.clubs.get(key,[]): waiting.append(cards[row[0]])
	waiting.sort_custom(func(a,b): return estimate(a)>estimate(b) if estimate(a)!=estimate(b) else a.worth>b.worth if a.worth!=b.worth else a.uid<b.uid)
	# First every line-up place goes to the best player who really plays there.
	for card in waiting.duplicate():
		for slot in 11:
			if ROLES[slot]==card.role and not out.has(slot):
				out[slot] = card
				waiting.erase(card)
				break
	# Then the rest cover a nearby place or take the bench.
	for card in waiting:
		var places = []
		for role in COVER[card.role]:
			for slot in 11: if ROLES[slot]==role: places.append(slot)
		var bench = []
		for role in COVER[card.role]:
			for slot in range(11,18): if ROLES[slot]==role: bench.append(slot)
		# A specialist waits behind a stronger one before moving across the pitch.
		var order = places+bench if card.role.length()==3 or bench.is_empty() else [places[0]]+bench.slice(0,1)+places+bench
		for slot in order:
			if not out.has(slot):
				out[slot] = card
				break
	# Older Wikidata names stay where no newer list knows better.
	for row in rows(key):
		if cards.has(row.uid) or out.has(int(row.slot)): continue
		out[int(row.slot)] = {"uid":row.uid,"name":row.name,"dob":row.dob,"nation":row.nation,"role":ROLES[int(row.slot)],"foot":"","height":0,"caps":0,"worth":0,"squad":0,"shirt":0,"club":key}
	if keep_ten: out.erase(9)
	plans[name] = out
	return out

## Established real players are not pushed out by free agents or graduates.
## Fringe players can be released like anyone else.
static func settled(p) -> bool:
	return p.has("uid") and (p.rating>=70 or str(p.uid).left(1)=="Q")

## Where a rating comes from: 0 FC 27, 1 FC 26 moved on by a year, 2 an estimate,
## 3 eFootball on the same scale, -1 unknown.
static func origin(uid) -> int:
	_load()
	return int(ratings[uid].back()) if ratings.has(uid) else -1

## Rating, potential and attributes of a real player.
static func grade(p,card):
	var age = age_of(card.dob)
	var known = ratings.get(card.uid,[])
	p.rating = estimate(card)
	p.potential = int(known[1]) if known.size() else maxi(p.rating,mini(95,p.rating+roundi(maxi(0,27-age)*.9)))
	Development.attributes(p)
	if known.size()<9: return
	for i in 6: p[Development.TRAITS[i]] = int(known[i+2])
	if p.position=="GK": return
	# The match needs some defending from strikers and some finishing from
	# defenders, so nobody falls far below his level.
	p.defending = maxi(p.defending,p.rating-34)
	p.finishing = maxi(p.finishing,p.rating-32)

static func estimate(card) -> int:
	if ratings.has(card.uid): return int(ratings[card.uid][0])
	if card.worth>0: return clampi(roundi(50+card.worth*.42),50,92)
	var age = age_of(card.dob)
	return clampi(74-maxi(0,21-age)-maxi(0,age-31),60,80)

static func _become(p,card):
	var age = age_of(card.dob)
	p.name = card.name
	p.uid = card.uid
	p.dob = card.dob
	p.age = age
	p.nation = card.nation
	if card.height>150: p.height_cm = card.height
	if card.foot!="": p.foot = card.foot
	var row = record(card.uid)
	if not row.is_empty():
		if row.foot_ids.has("Q2183543"): p.foot = "Left"
		if row.number>0: p.shirt = int(row.number)
	if card.shirt>0: p.shirt = card.shirt
	grade(p,card)

static func apply(c):
	# Everybody else gets a passport and a name that go with the league.
	for n in c.rosters.size():
		for p in c.rosters[n]: if c.mode!="player" or p.id!=10: preload("res://career/names.gd").settle(p,c.competition_key)
	for n in c.rosters.size():
		var own = c.mode=="player" and n==c.club_id
		var real = plan(c.registrations[n],own)
		var total = 0
		for slot in real:
			_become(c.rosters[n][slot],real[slot])
			total += c.rosters[n][slot].rating
		# Invented team-mates of a well-known squad play at a similar level.
		if real.size()<5: continue
		for slot in 18:
			var p = c.rosters[n][slot]
			if p.has("uid") or (own and slot==9): continue
			p.rating = clampi(roundi(float(total)/real.size())-5+int(p.id)%5-(2 if slot>10 else 0),55,84)
			p.potential = maxi(p.potential,p.rating)
			Development.attributes(p)

	_level(c)

# Average eleven of a division in which hardly any club has a real squad.
const DIVISION := {"at.2":59.0,"ma.1":65.0,"dz.1":63.0,"eg.1":66.0}

## Invented squads play at the level of their division, so that a cup between
## divisions has the right favourites. Their own differences are kept in part.
static func _level(c):
	var known = []
	var invented = {}
	for n in c.rosters.size():
		var team = c.rosters[n].slice(0,11)
		var mean = team.reduce(func(sum,p): return sum+p.rating,0)/11.0
		if team.filter(func(p): return p.has("uid")).size()>=5: known.append(mean)
		else: invented[n] = mean
	if invented.is_empty() or known.size()<5 and not DIVISION.has(c.competition_key): return
	known.sort()
	var level = DIVISION.get(c.competition_key,known[known.size()/2] if not known.is_empty() else 0.0)
	var middle = invented.values().reduce(func(sum,v): return sum+v,0.0)/invented.size()
	for n in invented:
		var shift = roundi(level+(invented[n]-middle)*.4-invented[n])
		for slot in c.rosters[n].size():
			var p = c.rosters[n][slot]
			if p.has("uid") or (c.mode=="player" and n==c.club_id and slot==9): continue
			p.rating = clampi(p.rating+shift,48,84)
			p.potential = maxi(p.rating,p.potential+shift)
			Development.attributes(p)

## Whether this career was started with the full squad lists.
static func modern(c) -> bool:
	for league in [c]+c.world.values():
		for team in league.rosters:
			for p in team:
				if str(p.get("uid","Q")).left(1)!="Q": return true
	return false

static func take_over(c,slot):
	var team = c.squad()
	var pro = team[slot]
	if not pro.has("uid"): return false
	if pro.position=="GK": return _between_the_posts(c,slot)
	var spare = team[9]
	team[slot] = spare
	team[9] = pro
	spare.id = pro.id
	spare.number = slot+1
	spare.position = ROLES[slot]
	spare.rating = 68
	spare.potential = 78
	spare.erase("shirt")
	Development.attributes(spare)
	return _own(c,pro,slot)

# A goalkeeper: whoever was free for the created player goes to midfield.
static func _between_the_posts(c,slot):
	var team = c.squad()
	var pro = team[slot]
	var spare = team[9]
	if slot!=0: team[slot] = team[0]
	team[slot].number = slot+1
	team[0] = spare
	team[9] = pro
	spare.id = pro.id
	spare.number = 1
	spare.position = "AM"
	spare.rating = 68
	spare.potential = 78
	spare.erase("shirt")
	Development.attributes(spare)
	return _own(c,pro,slot)

static func _own(c,pro,slot):
	pro.id = 10
	pro.number = 10
	if pro.position=="GK": Development.attributes(pro)
	# The look becomes the player's own, so the creator can change it.
	var seen = Look.likeness(pro)
	var tone = Look.tone_for(seen,Look.identity(pro,70))
	var known = seen.has("cut")
	for key in seen: pro[key] = seen[key]
	var spot = card(pro.uid).get("role","")
	if spot in Development.POSITIONS: pro.position = spot
	var height = pro.get("height_cm",178)
	var number = pro.get("shirt",slot+1)
	pro.merge({"stage":2 if pro.age>=23 else 1,"height_cm":height,"weight_kg":clampi(roundi(height*.95-96),60,95),"birthplace":"","shirt":number})
	pro.merge(c.DEFAULT_PROFILE.merged({"skin":tone},true))
	if not known:
		# Keep the look the player had in the squad list.
		var who = Look.identity(pro,70)
		var made = Look.resolve(who,tone,-1,{"nation":pro.nation})
		pro.merge({"look":made.face,"cut":made.hair,"hair_colour":made.colour_id,"shade":made.shade,"eyes":made.eyes,"beard":Look.whiskers_for(who,pro.age)},true)
	if pro.has("cut"):
		pro.hair = [0,1,2,3,1,1,1,2,1,3,0,2,0,0,2,2,1,1,3,3,1,1,0,0,2,2,1,1,1,1,2][pro.cut]
		pro.face = 0 if pro.beard==0 else 3
	c.skill = float(pro.rating)
	c.trust = 65 if slot<11 else 46
	c.wage = c.Market.salary(c,c.club_id)
	c._reset_objective()
	c.Market.recruit(c)
	c._save()
	return not c.save_error

# The lineup is a per-match copy. Prefer the chosen pro, then source numbers.
## `resting` has numbers for each side that nobody wears any more.
static func shirts(lineup,player_mode,resting=[[],[]]):
	if lineup.size()!=22: return
	for first in [0,11]:
		var used = {}
		for n in resting[first/11]: used[n] = true
		for priority in 3:
			for i in range(first,first+11):
				var p = lineup[i]
				if priority!=(0 if player_mode and i==9 else 1 if p.has("shirt") else 2): continue
				var n = p.get("shirt",p.get("number",i-first+1))
				if used.has(n) and not (player_mode and i==9):
					n = 12
					while used.has(n): n+=1
				p.shirt = n
				used[n] = true
