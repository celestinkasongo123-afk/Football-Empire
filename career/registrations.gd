extends RefCounted
## Real players. data/registrations.json holds 37 Wikidata players with their
## team histories. data/squads.json holds squad lists from open tables. Both are
## placed when a career starts. Ratings are always estimates.
const Development = preload("res://career/development.gd")
const Look = preload("res://world/athlete_look.gd")
const ROLES = ["GK","RB","LB","CB","CB","DM","RW","CM","ST","AM","LW","GK","CB","RB","CM","DM","ST","LW"]
# Where a player can line up, best first. The last three are for broad source groups.
const COVER = {"GK":["GK"],"RB":["RB","LB","CB"],"LB":["LB","RB","CB"],"CB":["CB","RB","LB"],"DM":["DM","CM","AM"],"CM":["CM","DM","AM"],
	"AM":["AM","CM","RW","LW"],"RW":["RW","LW","AM","ST"],"LW":["LW","RW","AM","ST"],"ST":["ST","LW","RW","AM"],
	"DEF":["CB","RB","LB"],"MID":["CM","DM","AM"],"FWD":["ST","RW","LW","AM"]}
static var database = {}
static var squads = {}
static var cards = {}	# uid to source facts, for every known player
static var countries = {}	# nation to its real players, best first
static var plans = {}

static func _load():
	if not database.is_empty(): return
	database = JSON.parse_string(FileAccess.get_file_as_string("res://data/registrations.json"))
	squads = JSON.parse_string(FileAccess.get_file_as_string("res://data/squads.json"))
	for key in squads.clubs.keys()+[""]:
		for row in squads.clubs[key] if key!="" else squads.free:
			var card = {"club":key}
			for i in squads.fields.size(): card[squads.fields[i]] = row[i]
			for field in ["height","caps","worth","squad"]: card[field] = int(card[field])
			cards[card.uid] = card
			if card.squad:
				if not countries.has(card.nation): countries[card.nation] = []
				countries[card.nation].append(card)
	for list in countries.values(): list.sort_custom(func(a,b): return a.worth>b.worth if a.worth!=b.worth else a.uid<b.uid)

static func rows(key):
	_load()
	return database.clubs.get(key,[])

## Wikidata record of a player, with the team history, or an empty dictionary.
static func record(uid):
	_load()
	for club in database.clubs.values():
		for row in club:
			if row.uid==uid: return row
	return {}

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
		out[int(row.slot)] = {"uid":row.uid,"name":row.name,"dob":row.dob,"nation":row.nation,"role":ROLES[int(row.slot)],"foot":"","height":0,"caps":0,"worth":0,"squad":0,"club":key}
	if keep_ten: out.erase(9)
	plans[name] = out
	return out

static func estimate(card) -> int:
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
	p.rating = estimate(card)
	p.potential = maxi(p.rating,mini(95,p.rating+roundi(maxi(0,27-age)*.9)))
	Development.attributes(p)

static func apply(c):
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
	if not pro.has("uid") or pro.position=="GK": return false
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
	pro.id = 10
	pro.number = 10
	# The look becomes the player's own, so the creator can change it.
	var seen = Look.likeness(pro)
	var tone = Look.tone_for(seen,Look.identity(pro,70))
	var known = seen.has("cut")
	for key in seen: pro[key] = seen[key]
	var spot = card(pro.uid).get("role","")
	if spot in Development.POSITIONS: pro.position = spot
	var height = pro.get("height_cm",178)
	pro.merge({"stage":2 if pro.age>=23 else 1,"height_cm":height,"weight_kg":clampi(roundi(height*.95-96),60,95),"birthplace":"","shirt":slot+1})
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
static func shirts(lineup,player_mode):
	if lineup.size()!=22: return
	for first in [0,11]:
		var used = {}
		for priority in 3:
			for i in range(first,first+11):
				var p = lineup[i]
				if priority!=(0 if player_mode and i==9 else 1 if p.has("shirt") else 2): continue
				var n = p.get("shirt",p.get("number",i-first+1))
				if used.has(n):
					n = 12
					while used.has(n): n+=1
				p.shirt = n
				used[n] = true
