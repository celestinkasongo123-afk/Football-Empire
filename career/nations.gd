extends RefCounted
## Senior national teams: Nations Leagues, qualifying and friendlies during the
## season, the great tournaments in the summer after it, the squad of the
## player's country and a world ranking. The matches run on career/youth.gd,
## which asks here for everything that is different among adults.
##
## A season s ends in the summer of 2026+s. World Cups are held after seasons 4,
## 8, 12 (2030, 2034, 2038), European Championships two years before each.

const Youth = preload("res://career/youth.gd")
const Tour = preload("res://career/tournaments.gd")
const BREAKS := [.08,.11,.19,.22,.30,.33]	# September, October and November
const MARCH := .75
const LONG := [.08,.11,.19,.22,.30,.33,.72,.75,.97]	# nine matchdays of South America
## Places at a World Cup of 48. One more is played for between the continents.
const SLOTS := {"Europe":16,"Africa":10,"Asia":8,"South America":6,"North America":6,"Oceania":1}
const LEAGUES := {"Europe":"UEFA Nations League","Africa":"African Nations League","Asia":"AFC Nations League","North America":"CONCACAF Nations League"}
## A squad of 23, and how many of each kind start.
const PLACES := {"GK":3,"DEF":8,"MID":7,"FWD":5}
const START := {"GK":1,"DEF":4,"MID":3,"FWD":3}
const KIND := {"GK":"GK","CB":"DEF","LB":"DEF","RB":"DEF","DM":"MID","CM":"MID","AM":"MID","LW":"FWD","RW":"FWD","ST":"FWD"}
## Hosts that are known. Those of later years are chosen by the career.
const HOSTS := {"World Cup":{4:["Spain","Portugal","Morocco"],8:["Saudi Arabia"]},"European Championship":{2:["England","Scotland","Wales","Ireland"],6:["Italy","Turkey"]},"Africa Cup of Nations":{1:["Kenya","Uganda"]},"Asian Cup":{1:["Saudi Arabia"]},"Gold Cup":{1:["USA"]}}
## A hundred years of the World Cup: these three open the one of 2030 at home.
const CENTENARY := ["Uruguay","Argentina","Paraguay"]
const FROM := {"World Cup":"","European Championship":"Europe","Africa Cup of Nations":"Africa","Asian Cup":"Asia","Copa América":"South America"}
## Letters on the scoreboard where they are not the first three of the name.
const CODES := {"Spain":"ESP","Netherlands":"NED","Germany":"GER","Croatia":"CRO","Switzerland":"SUI","Japan":"JPN","Iran":"IRN","Denmark":"DEN","South Korea":"KOR","Austria":"AUT","Australia":"AUS","Paraguay":"PAR","Côte d'Ivoire":"CIV","Czech Republic":"CZE","Slovakia":"SVK","Slovenia":"SVN","Romania":"ROU","Costa Rica":"CRC","Chile":"CHI","China":"CHN","DR Congo":"COD","Cameroon":"CMR","Mali":"MLI","Iraq":"IRQ","Ireland":"IRL","South Africa":"RSA","Saudi Arabia":"KSA","Burkina Faso":"BFA","Bosnia and Herzegovina":"BIH","North Macedonia":"MKD","United Arab Emirates":"UAE","Cape Verde":"CPV","Northern Ireland":"NIR","Iceland":"ISL","Kosovo":"KOS","Oman":"OMA","Guinea":"GUI","Montenegro":"MNE","Curaçao":"CUW","Haiti":"HAI","New Zealand":"NZL","Bulgaria":"BUL","Bahrain":"BHR","El Salvador":"SLV","Mozambique":"MOZ","Trinidad and Tobago":"TRI","Libya":"LBY","Mauritania":"MTN","Sierra Leone":"SLE","Togo":"TOG","Zimbabwe":"ZIM","Indonesia":"IDN","Guinea-Bissau":"GNB","Kuwait":"KUW","Latvia":"LVA","Lithuania":"LTU","Dominican Republic":"DOM","Congo":"CGO","Malta":"MLT","Zambia":"ZAM","Vietnam":"VIE","Algeria":"ALG","Nigeria":"NGA","Uruguay":"URU","Georgia":"GEO","Portugal":"POR","Honduras":"HON","Angola":"ANG","Belarus":"BLR","Montserrat":"MSR","Equatorial Guinea":"EQG"}
static var clock := 0	# day of the summer while its matches are booked
static var marks := {}	# data/national_records.json

static func code(nation: String) -> String: return CODES.get(nation,nation.left(3).to_upper())

static func hosts(c, key: String, season: int) -> Array:
	if HOSTS.get(key,{}).has(season): return HOSTS[key][season]
	if key == "Gold Cup": return ["USA"]
	var list: Array = ORDER.slice(0,30) if key == "World Cup" else ORDER.filter(func(n): return n in Youth.REGIONS.get(FROM.get(key,""),[]) or key == "Copa América" and n in ["USA","Mexico","Canada"]).slice(0,12)
	return [list[Tour._dice(c,["host",key,season]).randi()%list.size()]]

## Name, goals and caps of the record scorer of a country, or [].
static func record_of(nation: String) -> Array:
	if marks.is_empty(): marks = JSON.parse_string(FileAccess.get_file_as_string("res://data/national_records.json")).records
	var row: Array = marks.get(nation,[])
	return [row[0],int(row[1]),int(row[2])] if row.size() else []
## The countries of the game from strong to weak, roughly as the world ranking had
## them at the end of 2025. Written from general knowledge, only a starting point.
const ORDER := ["Spain","Argentina","France","England","Brazil","Portugal","Netherlands","Belgium","Germany","Croatia","Morocco","Italy","Colombia","USA","Mexico","Uruguay","Switzerland","Japan","Senegal","Iran","Denmark","South Korea","Ecuador","Austria","Turkey","Australia","Canada","Ukraine","Norway","Panama",
	"Poland","Wales","Russia","Egypt","Algeria","Scotland","Serbia","Nigeria","Paraguay","Tunisia","Hungary","Côte d'Ivoire","Sweden","Czech Republic","Slovakia","Greece","Romania","Venezuela","Costa Rica","Uzbekistan","Peru","Chile","Qatar","DR Congo","Cameroon","Mali","Slovenia","Iraq","Ireland","South Africa",
	"Saudi Arabia","Burkina Faso","Jordan","Albania","Bosnia and Herzegovina","Honduras","North Macedonia","United Arab Emirates","Cape Verde","Northern Ireland","Jamaica","Georgia","Finland","Ghana","Iceland","Israel","Bolivia","Kosovo","Oman","Guinea","Montenegro","Curaçao","Haiti","Syria","New Zealand","Bulgaria",
	"Gabon","Angola","Uganda","Bahrain","Benin","Zambia","China","Thailand","Guatemala","Belarus","Luxembourg","Vietnam","El Salvador","Mozambique","Trinidad and Tobago","Comoros","Kenya","Libya","Armenia","Mauritania","Azerbaijan","Gambia","Sierra Leone","Togo","Cyprus","Estonia","Zimbabwe","Indonesia",
	"Guinea-Bissau","Suriname","Kuwait","India","Latvia","Lithuania","Dominican Republic","Congo","Malta"]

static func year(season: int) -> int: return 2026+season
static func edition(c, season := -1) -> Dictionary: return c.legacy.get("nations",{}).get(c.season if season < 0 else season,{})

# ---- the world ranking ----

## Points by country. They move with every senior international.
static func points(c) -> Dictionary:
	var store: Dictionary = c.Legacy.ready(c)
	if not store.has("ranking"):
		store.ranking = {}
		for i in ORDER.size(): store.ranking[ORDER[i]] = snappedf(1880.0-62.0*pow(i,.55),.1)
		store.ranking_from = store.ranking.duplicate()
	return store.ranking

static func by_rank(c, list: Array) -> Array:
	var now := points(c)
	var out := list.duplicate()
	out.sort_custom(func(a,b): return now.get(a,900.0) > now.get(b,900.0) if now.get(a,900.0) != now.get(b,900.0) else a < b)
	return out

static func place(c, nation: String) -> int: return by_rank(c,points(c).keys()).find(nation)+1

## Points change hands after a match, more in a World Cup than in a friendly.
static func rate(c, t: Dictionary, a: String, b: String, leg: Array, tie: Dictionary) -> void:
	var now := points(c)
	var x: float = now.get(a,1000.0)
	var y: float = now.get(b,1000.0)
	var weight: float = 8.0 if t.get("friendly",false) else 50.0 if t.key == "World Cup" else 38.0 if t.get("summer",false) else 24.0 if "qualifying" in t.key else 16.0
	var got := 1.0 if leg[0] > leg[1] else 0.0 if leg[0] < leg[1] else .5
	if tie.has("pens"): got = .75 if tie.pens[0] > tie.pens[1] else .25
	var change := weight*(got-1.0/(pow(10.0,(y-x)/600.0)+1.0))
	now[a] = snappedf(x+change,.1)
	now[b] = snappedf(y-change,.1)

# ---- squads ----

## Level of players the game does not know, from the place in the ranking.
static func level(nation: String) -> float:
	var at := ORDER.find(nation)
	return 82.0-1.75*pow(at if at >= 0 else 122,.56)

## All grown-up players by country, with those whose club is not in the game.
static func _pool(c) -> Dictionary:
	Youth._fresh(c)
	if Youth.memo.has("adults"): return Youth.memo.adults
	var out := {}
	var here := {}
	var homes := {}	# club of every player
	var known := false
	for state in [c]+c.world.values():
		var names: Array = c.Universe.groups[state.league_id]
		for n in state.rosters.size():
			for p in state.rosters[n]:
				homes[p.id] = names[n]
				if p.has("uid"):
					here[p.uid] = true
					if str(p.uid).left(1) != "Q": known = true
				if p.id != 10 and p.rating >= 60: out.get_or_add(p.nation,[]).append(p)
	if known:
		var Registry = preload("res://career/registrations.gd")
		for nation in ORDER:
			for card in Registry.nation(nation):
				if here.has(card.uid): continue
				var age: int = Registry.age_of(card.dob)+c.season-1
				if age > 35 or c.season > 1 and age > 33: continue
				out.get_or_add(nation,[]).append({"id":30000000+posmod(hash(card.uid),9000000),"name":card.name,"position":Registry.COVER[card.role][0],"rating":int(Registry.estimate(card)),"age":age,"nation":nation,"fitness":100,"made":true,"card":card})
	Youth.memo.adults = out
	Youth.memo.homes = homes
	return out

static func club_of(c, p: Dictionary) -> String:
	_pool(c)
	return Youth.memo.homes.get(p.id,"")

## Turns a light entry of _pool into the real player.
static func complete(p: Dictionary) -> void:
	var Registry = preload("res://career/registrations.gd")
	var card: Dictionary = p.card
	p.erase("card")
	p.uid = card.uid
	Registry.grade(p,card)
	if card.height > 150: p.height_cm = card.height
	if card.foot != "": p.foot = card.foot

## The 23 a coach would call up without the career's own player, best first
## within goalkeepers, defenders, midfielders and forwards.
static func squad(c, nation: String) -> Array:
	Youth._fresh(c)
	var memo: Dictionary = Youth.memo.get_or_add("squads",{})
	if memo.has(nation): return memo[nation]
	var pool: Array = _pool(c).get(nation,[]).filter(func(p): return p.get("fitness",100) >= 55 and not c.Medical.injured(p) and p.age <= 38)
	pool.sort_custom(func(a,b): return a.rating > b.rating if a.rating != b.rating else a.id < b.id)
	var out := []
	var base := level(nation)
	for kind in PLACES:
		var list := pool.filter(func(p): return KIND.get(p.position,"MID") == kind)
		for i in PLACES[kind]:
			var slot: int = {"GK":[0],"DEF":[3,1,2,4],"MID":[7,5,9],"FWD":[8,6,10]}[kind][i%{"GK":1,"DEF":4,"MID":3,"FWD":3}[kind]]
			var made := Youth._made(c,nation+" senior",nation,27,slot+i*20,base-1.0-i*.5)
			made.age = 22+posmod(hash([nation,kind,i,c.season]),11)
			made.position = c.ROLES[slot]
			if kind == "MID" and slot == 9: made.position = "AM"
			if i < list.size() and list[i].rating >= made.rating-6:
				out.append(list[i])
				continue
			var again := RandomNumberGenerator.new()
			again.seed = made.id
			while out.any(func(p): return p.name == made.name): made.name = Youth.name_of(c,nation,again)
			out.append(made)
	memo[nation] = out
	return out

static func eleven(c, nation: String) -> Array:
	Youth._fresh(c)
	var memo: Dictionary = Youth.memo.get_or_add("elevens",{})
	if memo.has(nation): return memo[nation]
	var left := squad(c,nation).duplicate()
	left.sort_custom(func(a,b): return a.rating > b.rating if a.rating != b.rating else a.id < b.id)
	var out := []
	for i in 11:
		var role: String = c.ROLES[i]
		var at := -1
		for other in preload("res://career/registrations.gd").COVER.get(role,[role]):
			at = left.find_custom(func(p): return p.position == other)
			if at >= 0: break
		out.append(left.pop_at(maxi(0,at)))
	memo[nation] = out
	return out

# ---- the career's own player ----

## What the coach of the country sees: ability, form and a little experience.
static func worth(c) -> float:
	var p: Dictionary = c.squad()[9]
	return c.skill+2.0*(c.form-6.5)+minf(2.0,p.get("caps",0)*.05)

## Where the player stands among those of the same kind: rank, places, need.
## Somebody who is at home in a second position can be picked for that one as well.
static func standing(c) -> Dictionary:
	var p: Dictionary = c.squad()[9]
	var first := _place(c,p.position)
	if first.starts or not c.Roles.active(c): return first
	for role in c.Roles.list(p,c.Roles.HOME).slice(1):
		if KIND[role] == first.kind: continue
		var other := _place(c,role)
		if other.starts and first.rank > START[first.kind] or other.rank <= other.places and first.rank > first.places:
			if other.rank < first.rank or first.rank > first.places: first = other
	return first

static func _place(c, position: String) -> Dictionary:
	var p: Dictionary = c.squad()[9]
	var kind: String = KIND.get(position,"MID")
	var rivals := squad(c,p.nation).filter(func(q): return KIND.get(q.position,"MID") == kind)
	rivals.sort_custom(func(a,b): return a.rating > b.rating)
	var mine: float = worth(c)-(p.rating-c.Roles.rating(p,position))
	var rank := 1
	for q in rivals: if q.rating > mine: rank += 1
	return {"position":position,"kind":kind,"rank":rank,"places":PLACES[kind],"need":int(rivals[-1].rating),"starts":rank <= START[kind],"ahead":rivals[clampi(rank-2,0,rivals.size()-1)].name if rank > 1 else ""}

static func role(c, t := {}) -> Dictionary:
	var no := func(why: String) -> Dictionary: return {"in":false,"why":why}
	var p: Dictionary = c.squad()[9]
	if c.mode != "player" or Youth.region(p.nation) == "": return no.call("")
	if preload("res://career/academy.gd").active(c): return no.call("With the youth teams")
	if p.get("intl_retired",0) > 0: return no.call("Retired from the national team")
	if c.Medical.injured(p): return no.call("Injured")
	if t.get("ban",-1) >= 0 and t.ban == t.done: return no.call("Suspended for this match")
	if c.fitness < 60: return no.call("Not fit enough")
	var at := standing(c)
	if at.rank > at.places: return no.call("Not in the 23. The coach wants %d overall in good form"%at.need)
	if c.Keeper.mine(c) and not at.starts: return no.call("In the 23, but %s is in goal"%at.ahead)
	return {"in":true,"why":"In the starting eleven" if at.starts else "On the bench, for the last half an hour","minutes":90 if at.starts else 30}

## A senior match of the own country in this round that the player is called up for.
static func away(c, young: Dictionary) -> bool:
	for t in edition(c).values():
		if t.winner == "" and t.done < t.weeks.size() and t.weeks[t.done] == young.weeks[mini(young.done,young.weeks.size()-1)] and Youth.alive(t,c.squad()[9].nation): return role(c,t)["in"]
	return false

static func quality(c, nation: String) -> float: return eleven(c,nation).reduce(func(sum,p): return sum+p.rating,0.0)/11.0

static func captain(c) -> bool: return c.mode == "player" and c.squad()[9].get("nation_captain",false)

## A cap for the player, with everything that comes with it.
static func capped(c, t: Dictionary, line: Dictionary) -> void:
	var p: Dictionary = c.squad()[9]
	p.caps = int(p.get("caps",0))+1
	p.international_goals = int(p.get("international_goals",0))+line.goals
	p.international_assists = int(p.get("international_assists",0))+line.assists
	c.form = lerpf(c.form,line.rating,.12)
	if t.get("summer",false):
		# Four days are not enough to recover completely.
		c.fitness = maxi(45,c.fitness-roundi(9.0*clampf(line.get("minutes",90)/90.0,0,1.34)))
		p.fitness = c.fitness
	_cards(c,t,line)
	var x := {"p":p.name,"who":p.id,"c":p.nation,"o":line.opponent,"t":t.name,"u":p.nation,"s":"%d–%d"%[line.gf,line.ga],"n":p.caps}
	if p.caps == 1:
		c.Pathway.milestone(c,p.nation+"   •   Senior debut")
		x.d = "%s, %s. The first of many, everybody hopes."%[t.name,line.stage.to_lower()]
		preload("res://career/newsroom.gd").file(c,"nation_debut","%s plays for %s for the first time."%[p.name,p.nation],x)
		c.Inbox.send(c,"cap 1","Your first cap","You have played for %s. The shirt from today is yours. Hang it where you can see it."%p.nation,"Nations")
	elif p.caps in [10,25,50,75,100,125,150]:
		c.Pathway.milestone(c,"%s   •   %d senior caps"%[p.nation,p.caps])
		x.d = "%d goals in %d matches for %s."%[p.international_goals,p.caps,p.nation]
		if line.has("keeper"): x.d = "%d matches in goal for %s."%[p.caps,p.nation]
		preload("res://career/newsroom.gd").file(c,"nation_caps","%s wins cap number %d for %s."%[p.name,p.caps,p.nation],x)
	var before: int = p.international_goals-line.goals
	_chase(c,p,line.goals,x)
	if line.goals > 0 and before == 0: c.Pathway.milestone(c,"%s   •   First senior goal"%p.nation)
	if not captain(c) and p.caps >= 25 and p.age >= 23 and standing(c).rank == 1 and (p.caps >= 45 or c.Life.captain(c)):
		p.nation_captain = true
		c.Pathway.milestone(c,"Captain of "+p.nation)
		x.d = "%d caps, and now the armband."%p.caps
		preload("res://career/newsroom.gd").file(c,"nation_captain","%s is the new captain of %s."%[p.name,p.nation],x)
		c.Inbox.send(c,"nation captain","You lead %s out"%p.nation,"The armband of your country is yours. Few have worn it.","Nations")
	if c.Life.active(c):
		var stage: float = 1.6 if t.get("summer",false) else 1.0
		c.Life.shift(c,{"fans":(.6+line.goals*1.2+(1.0 if line.get("clean",false) else 0.0)+line.get("pen_saves",0)*1.5)*stage*(.6 if t.get("friendly",false) else 1.0),"press":(.8+line.goals*1.4)*stage},"%s %d–%d %s"%[p.nation,line.gf,line.ga,line.opponent])
		var record := record_of(p.nation)
		if not t.get("friendly",false) or line.goals > 0 or p.caps == 1: preload("res://career/feed.gd").nation(c,c.Life.of(c),line,t.name,record.size() > 0 and before <= record[1] and p.international_goals > record[1])

## A red card or the second yellow of a competition costs the next match.
static func _cards(c, t: Dictionary, line: Dictionary) -> void:
	if t.get("friendly",false) or not line.get("played",false): return
	var red: bool = line.get("red",false)
	t.booked = 0 if red else int(t.get("booked",0))+int(line.get("yellow",0))
	if not red and t.booked < 2: return
	t.booked = 0
	t.ban = t.done+1
	if t.ban < Youth.steps(t): c.Inbox.send(c,"nation ban "+t.key,"Suspended","%s. You miss the next match in the %s."%["The red card" if red else "Two yellow cards",t.name],"Nations")

## What reporters need to know after a match for the country.
static func facts(c, f: Dictionary) -> Dictionary:
	var t := Youth.find(c,f.young,f.season)
	if t.is_empty() or t.lines.is_empty(): return {}
	var l: Dictionary = t.lines[-1]
	return {"nation":true,"cup":true,"opponent":l.opponent,"gf":l.gf,"ga":l.ga,"goals":l.goals,"assists":l.assists,"minutes":l.get("minutes",90),"rating":l.rating,"red":l.get("red",false),"best":l.get("best",false),"keeper":l.has("keeper"),"clean":l.get("clean",false),"saves":l.get("saves",0),"pen_saves":l.get("pen_saves",0),"conceded":l.ga,"played":true,
		"over":l.over,"won":l.won,"final":f.final,"won_cup":l.title,"pens":l.has("kicks"),"cup_name":t.name}

## The record of the country: first in sight, then level, then broken.
static func _chase(c, p: Dictionary, goals: int, x: Dictionary) -> void:
	var record := record_of(p.nation)
	if goals < 1 or record.is_empty(): return
	var now: int = p.international_goals
	var before := now-goals
	var News = preload("res://career/newsroom.gd")
	x = x.merged({"o":record[0],"n":record[1],"k":now},true)
	if before <= record[1] and now > record[1]:
		c.Pathway.milestone(c,"Record scorer of %s   •   %d goals"%[p.nation,now])
		x.d = "%s held it with %d goals. Now the number is %d, and it may grow."%[record[0],record[1],now]
		News.file(c,"nation_record","%s is the record scorer of %s."%[p.name,p.nation],x)
		c.Inbox.send(c,"nation record","Nobody has scored more for "+p.nation,"%d goals. The record of %s stood at %d."%[now,record[0],record[1]],"Nations")
	elif record[1] >= 10 and before < record[1]-5 and now >= record[1]-5:
		x.d = "%s stands at %d goals, %s at %d."%[p.name,now,record[0],record[1]]
		News.file(c,"nation_chase","%s closes in on the record of %s."%[p.name,record[0]],x)

## Mail before a break: in, in for the first time, or out.
static func letters(c) -> void:
	if c.background or c.mode != "player" or preload("res://career/academy.gd").active(c): return
	var p: Dictionary = c.squad()[9]
	if Youth.region(p.nation) == "" or p.get("intl_retired",0) > 0: return
	for t in edition(c).values():
		if t.winner != "" or t.done >= t.weeks.size() or t.weeks[t.done] != c.week or not Youth.alive(t,p.nation): continue
		if t.done > 0 and t.weeks[t.done-1] == c.week-1 and p.get("nation_status","") != "": return	# the second match of the same break
		var state := role(c,t)
		var next := Youth.upcoming(c,t)
		if next.is_empty() or next.week != c.week: continue
		var before: String = p.get("nation_status","")
		p.nation_status = "in" if state["in"] else "out"
		var x := {"p":p.name,"who":p.id,"c":p.nation,"u":p.nation,"t":t.name,"o":next.other,"d":"%s: %s against %s."%[t.name,next.stage,next.other]}
		if state["in"] and p.get("caps",0) == 0 and not p.has("first_call"):
			p.first_call = c.season
			preload("res://career/newsroom.gd").file(c,"nation_call","%s is called up by %s for the first time."%[p.name,p.nation],x)
			c.Inbox.send(c,"nation first","%s calls. For the first time"%p.nation,"You are one of 23 for the match against %s. Tell your family before they hear it on the radio."%next.other,"Nations")
		elif state["in"]: c.Inbox.send(c,"nation call","Called up by "+p.nation,"%s: %s against %s in this round."%[t.name,next.stage,next.other],"Nations")
		elif before == "in": c.Inbox.send(c,"nation out","Left out by "+p.nation,"%s."%state.why,"Nations")
		return

static func retire(c) -> void:
	var p: Dictionary = c.squad()[9]
	if p.get("caps",0) < 1 or p.get("intl_retired",0) > 0: return
	p.intl_retired = c.season
	p.erase("nation_captain")
	c.Pathway.milestone(c,"Retired from %s after %d caps"%[p.nation,p.caps])
	preload("res://career/newsroom.gd").file(c,"nation_farewell","%s ends the international career after %d matches."%[p.name,p.caps],{"p":p.name,"who":p.id,"c":p.nation,"u":p.nation,"n":p.caps,"d":"%d matches and %d goals for %s."%[p.caps,p.get("international_goals",0),p.nation]})
	c._save()

# ---- the season ----

static func _new(c, key: String, name: String, field: Array) -> Dictionary:
	var t := Youth._blank(key,name,field,99,true)
	t.senior = true
	t.season = c.season
	t.length = c.rounds()
	return t

## Weeks from shares of the season, then days of the summer.
static func _when(c, shares: Array, days := []) -> Array:
	return Tour._spread(shares,c.rounds(),[])+days.map(func(d): return c.rounds()+d)

static func draw(c) -> void:
	points(c)
	var all: Dictionary = c.legacy.get_or_add("nations",{})
	var now := {}
	var half: Dictionary = all.get(c.season-1,{}).get("World Cup qualifying, South America",{}).duplicate(true)
	for old in all: for t in all[old].values():
		Youth._file(t)
		if old < c.season-3: Tour.shrink(t)
	all[c.season] = now
	c.legacy.ranking_from = c.legacy.ranking.duplicate()
	var s: int = c.season
	var free := []	# nations without a competition play friendlies
	for region in Youth.REGIONS:
		var field := by_rank(c,Youth.REGIONS[region])
		if s%4 == 0 and region != "Oceania":
			match region:
				"Europe": _qualifying(c,now,"World Cup qualifying, Europe",field,12,12,4)
				"Africa": _qualifying(c,now,"World Cup qualifying, Africa",field,8,8,2)
				"Asia": _qualifying(c,now,"World Cup qualifying, Asia",field,5,6,2)
				"North America": _qualifying(c,now,"World Cup qualifying, North America",field,4,4,2)
				"South America": _table(c,now,field,half)
		elif s%4 == 3 and region == "South America": _table(c,now,field,{})
		elif s%4 == 2 and region == "Europe": _qualifying(c,now,"European Championship qualifying",field,12,20,4)
		elif region == "Africa" and (s == 1 or s%4 == 2): _qualifying(c,now,"Africa Cup of Nations qualifying",field,8,14,2)
		elif s%2 == 1 and LEAGUES.has(region): _league(c,now,LEAGUES[region],field,16 if region in ["Europe","Africa"] else 8)
		else: free.append_array(field)
	if free.size() > 1: _friendlies(c,now,by_rank(c,free))

static func _league(c, now: Dictionary, key: String, field: Array, tier: int) -> void:
	var t := _new(c,key,key,field)
	var rng := Tour._dice(c,[key,c.season,"draw"])
	t.double = true
	for at in range(0,field.size(),tier):
		var part := field.slice(at,at+tier)
		t.groups.append_array(Youth._pots(t,part,maxi(1,roundi(part.size()/4.0+.2)),rng))
	Youth._fixtures(t)
	t.tier = tier/4
	t.format = Youth._knockout(t.tier*2)
	# Europe ends in June. Elsewhere the summer belongs to the continental cups.
	t.weeks = _when(c,BREAKS+[MARCH],[1,2]) if t.tier == 4 else _when(c,BREAKS+[MARCH-.03,MARCH])
	now[key] = t

static func _qualifying(c, now: Dictionary, key: String, field: Array, groups: int, direct: int, ties: int) -> void:
	var t := _new(c,key,key,field)
	t.double = true
	t.direct = direct
	t.ties = ties
	Youth._seat(c,t,field,groups,Tour._dice(c,[key,c.season,"draw"]))
	t.format = [["Play-offs",1]]
	t.weeks = _when(c,BREAKS+[MARCH])
	now[key] = t

## South America plays one table home and away over two seasons.
static func _table(c, now: Dictionary, field: Array, half: Dictionary) -> void:
	var key := "World Cup qualifying, South America"
	var t := _new(c,key,key,field)
	var again: bool = not half.is_empty() and half.get("days",[]).size() == 9
	if again:
		t.clubs = half.clubs
		t.days = half.days+half.days.map(func(day): return day.map(func(g): return [g[1],g[0]]))
		t.done = 9
		t.scorers = half.get("scorers",{}).duplicate(true)
	else:
		var order := field.duplicate()
		Tour._shuffle(order,Tour._dice(c,[key,c.season,"draw"]))
		t.days = Youth.circle(order)
	t.span = t.days.size()
	t.double = true
	t.direct = 6
	t.ties = 0
	t.first = not again and c.season%4 == 3
	t.weeks = (range(9).map(func(_i): return 0) if again else [])+_when(c,LONG)
	now[key] = t

static func _friendlies(c, now: Dictionary, field: Array) -> void:
	var t := _new(c,"International friendlies","International friendlies",field)
	var rng := Tour._dice(c,["friendlies",c.season])
	for d in BREAKS.size():
		# Neighbours in the ranking, never the same pair twice in a row.
		var list := field.duplicate()
		var games := []
		while list.size() > 1:
			var a: String = list.pop_front()
			var b: String = list.pop_at(mini(list.size()-1,(d+rng.randi()%3)%6))
			games.append([a,b] if rng.randf() < .5 else [b,a])
		t.days.append(games)
	t.span = t.days.size()
	t.friendly = true
	t.weeks = _when(c,BREAKS)
	now[t.key] = t

# ---- from one phase to the next ----

## Rows of all groups in the order that counts across groups: places first.
static func _across(t: Dictionary, spot: int) -> Array:
	var out := []
	for g in t.groups.size():
		var rows := Youth.table(t,g)
		if spot < rows.size(): out.append(rows[spot].merged({"group":g}))
	out.sort_custom(func(a,b):
		# Smaller groups play fewer matches, so points count per match.
		var x: float = float(a.pts)/maxf(1,a.played)
		var y: float = float(b.pts)/maxf(1,b.played)
		if not is_equal_approx(x,y): return x > y
		if a.gd != b.gd: return a.gd > b.gd
		return a.gf > b.gf if a.gf != b.gf else a.club < b.club)
	return out

static func phase_over(c, t: Dictionary) -> void:
	if t.get("friendly",false):
		t.winner = "–"
		return
	if t.has("direct"):
		var order := []
		if t.groups.is_empty(): order = Youth.table(t).map(func(r): return r.club)
		else: for spot in 5: order.append_array(_across(t,spot).map(func(r): return r.club))
		t.order = order
		if t.get("first",false):
			t.winner = "–"	# the return matches follow next season
			return
		t.qualified = order.slice(0,t.direct)
		# Hosts are always there. In Europe two places are kept for them.
		var goal: String = _goal(t).left(-5)
		var kept := 0
		var home: Array = hosts(c,goal,t.season)+(CENTENARY if goal == "World Cup" and t.season == 4 else [])
		for nation in order:
			if nation not in home or nation in t.qualified or goal == "European Championship" and kept >= 2: continue
			for i in range(t.qualified.size()-1,-1,-1): if t.qualified[i] not in home:
				t.qualified[i] = nation
				kept += 1
				break
		if t.ties == 0:
			_through(c,t)
			return
		var rest: Array = order.filter(func(n): return n not in t.qualified).slice(0,t.ties*2)
		var field := []
		for i in t.ties: field.append_array([rest[i],rest[-1-i]])
		Youth._next(c,t,field)
		_word(c,t,t.qualified,rest)
		return
	var field := []
	if t.has("tier"):
		# Only the best tier goes on.
		for half in 2:
			for g in range(half,t.tier,2): field.append_array([Youth.table(t,g)[0].club,Youth.table(t,g^1)[1].club])
	else: field = _bracket(c,t)
	Youth._next(c,t,field)
	_word(c,t,field,[])

## Winners, runners-up and the best third places in one bracket. Nobody meets a
## team of the own group at once, and the best winners are kept apart.
static func _bracket(c, t: Dictionary) -> Array:
	var firsts := _across(t,0)
	var seconds := _across(t,1)
	var thirds := _across(t,2).slice(0,t.get("thirds",0))
	var rng := Tour._dice(c,[t.key,t.season,"bracket"])
	var best := []
	var least := 99
	for attempt in 80:
		Tour._shuffle(thirds,rng)
		Tour._shuffle(seconds,rng)
		var pairs := []
		for i in thirds.size(): pairs.append([firsts[i],thirds[i]])
		for i in range(thirds.size(),firsts.size()): pairs.append([firsts[i],seconds[i-thirds.size()]])
		var left := seconds.slice(firsts.size()-thirds.size())
		for i in left.size()/2: pairs.append([left[i*2],left[i*2+1]])
		var clash := 0
		for pair in pairs: clash += int(pair[0].group == pair[1].group)
		if clash < least:
			least = clash
			best = pairs
		if clash == 0: break
	# Seeds 1 and 2 can only meet in the final.
	var seats := [0]
	while seats.size() < best.size():
		var double := []
		for n in seats: double.append_array([n,seats.size()*2-1-n])
		seats = double
	var out := []
	for n in seats: out.append_array([best[n][0].club,best[n][1].club])
	return out

## A knockout round without another one behind it: play-offs or a final.
static func closed(c, t: Dictionary, through: Array) -> void:
	if t.has("direct"):
		t.qualified = t.qualified+through
		_through(c,t)
		return
	t.winner = through[0]
	Youth._finish(c,t)

static func _through(c, t: Dictionary) -> void:
	t.winner = "–"
	var me: String = c.squad()[9].nation if c.mode == "player" else ""
	if me not in t.clubs: return
	var on: bool = me in t.qualified
	var goal := _goal(t)
	var x := {"c":me,"u":me,"t":goal,"d":"The place at the finals is safe." if on else "The summer will be a quiet one."}
	preload("res://career/newsroom.gd").file(c,"nation_next" if on else "nation_out","%s %s"%[me,"have qualified for the %s."%goal if on else "miss the %s."%goal],x)
	if role(c,t)["in"] or c.squad()[9].get("caps",0) > 0: c.Inbox.send(c,"nation way "+t.key,"%s are going to the %s"%[me,goal] if on else "No %s for %s"%[goal,me],"The finals are in the summer. Stay fit and in form." if on else "It was close, and it was not enough.","Nations")

static func _goal(t: Dictionary) -> String: return t.key.get_slice(" qualifying",0)+" %d"%year(t.season)

static func _word(c, t: Dictionary, on: Array, maybe: Array) -> void:
	var me: String = c.squad()[9].nation if c.mode == "player" else ""
	if me == "" or me not in t.clubs or t.has("tier") and not t.groups.slice(0,t.tier).any(func(g): return me in g): return
	var News = preload("res://career/newsroom.gd")
	if t.has("direct"):
		if me in on: News.file(c,"nation_next","%s win their place at the %s."%[me,_goal(t)],{"c":me,"u":me,"t":_goal(t),"d":"%s have qualified for the %s."%[me,_goal(t)]})
		elif me in maybe: News.file(c,"nation_next","%s go into the play-offs for the %s."%[me,_goal(t)],{"c":me,"u":me,"t":_goal(t),"d":"%s have to take the long way, one match in March for everything."%me})
		return
	News.file(c,"nation_next" if me in on else "nation_out","%s %s."%[me,"reach the knockout rounds of the "+t.name if me in on else "are out of the %s after the group stage"%t.name],{"c":me,"u":me,"t":t.name,"d":"The group stage is over, now every match can be the last." if me in on else "Three matches, and the dream is over."})

# ---- the summer ----

## Draws the tournaments of the coming summer once the season is played.
static func finals(c) -> void:
	var now := edition(c)
	if c.cups.has(c.season) or now.is_empty(): return
	var s: int = c.season
	var been := func(key: String) -> Array: return now.get(key,{}).get("qualified",[])
	if s%4 == 0:
		var field := ["New Zealand"]
		var maybe := []
		for region in ["Europe","Africa","Asia","South America","North America"]:
			var q: Dictionary = now.get("World Cup qualifying, "+region,{})
			var list: Array = q.get("qualified",by_rank(c,Youth.REGIONS[region]).slice(0,SLOTS[region]))
			field.append_array(list)
			for nation in q.get("order",[]): if nation not in list:
				maybe.append(nation)
				break
		maybe = by_rank(c,maybe).slice(0,2)
		_tournament(c,now,"World Cup",field,12,8,maybe)
	elif s%4 == 2:
		_tournament(c,now,"European Championship",been.call("European Championship qualifying"),6,4)
		_tournament(c,now,"Africa Cup of Nations",been.call("Africa Cup of Nations qualifying"),4,0)
		_tournament(c,now,"Copa América",Youth.REGIONS["South America"]+by_rank(c,Youth.REGIONS["North America"]).slice(0,6),4,0)
	else:
		_tournament(c,now,"Gold Cup",by_rank(c,Youth.REGIONS["North America"]).slice(0,12),4,0)
		if s%4 == 1: _tournament(c,now,"Asian Cup",by_rank(c,Youth.REGIONS["Asia"]).slice(0,16),4,0)
		if s == 1: _tournament(c,now,"Africa Cup of Nations",been.call("Africa Cup of Nations qualifying"),4,0)

static func _tournament(c, now: Dictionary, key: String, field: Array, groups: int, thirds: int, maybe := []) -> void:
	if now.has(key) or field.size() < groups*3: return
	var name := "%s %d"%[key,year(c.season)]
	var t := _new(c,key,name,by_rank(c,field)+maybe)
	var rng := Tour._dice(c,[key,c.season,"draw"])
	t.summer = true
	t.thirds = thirds
	var home := hosts(c,key,c.season)
	t.place = Youth._list(home)
	t.host = home[rng.randi()%home.size()]
	if maybe.size() == 2:
		t.safe = field
		t.count = groups
		t.days = [[maybe]]
		t.pre = 1
		t.span = 4
	else: Youth._seat(c,t,by_rank(c,field),groups,rng)
	t.format = Youth._knockout(groups*2+thirds)
	t.weeks = _when(c,[],range(1,Youth.steps(t)+1))
	now[key] = t
	if c.mode != "player": return
	var me: String = c.squad()[9].nation
	if me not in t.clubs: return
	var state := role(c,t)
	var rivals: Array = [] if t.groups.is_empty() else t.groups.filter(func(g): return me in g)[0].filter(func(n): return n != me)
	var x := {"p":c.squad()[9].name,"who":c.squad()[9].id,"c":me,"u":me,"t":name,"d":"The group: %s."%Youth._list(rivals) if rivals.size() else "The groups are drawn after the last play-off."}
	if state["in"]:
		preload("res://career/newsroom.gd").file(c,"nation_call","%s is in the squad of %s for the %s."%[x.p,me,name],x)
		c.Inbox.send(c,"nation summer "+key,"You are going to the "+name,"One of 23 for %s. %s It begins when the season is over."%[me,x.d],"Nations")
	elif c.squad()[9].get("caps",0) > 0: c.Inbox.send(c,"nation summer "+key,"The %s without you"%name,state.why+".","Nations")

## The summer that is going on: the season it belongs to, the day, all open
## competitions and those with matches today. Empty when there is none.
static func summer(c) -> Dictionary:
	if c.background or c.week != 1 or c.season < 2 or not edition(c).is_empty(): return {}
	var open := []
	var day := 99
	for t in edition(c,c.season-1).values():
		if t.winner != "" or t.done >= t.weeks.size() or t.weeks[t.done] <= t.length: continue
		open.append(t)
		day = mini(day,t.weeks[t.done]-t.length)
	if open.is_empty(): return {}
	return {"season":c.season-1,"day":day,"open":open,"today":open.filter(func(t): return t.weeks[t.done]-t.length == day)}

## The match of the player today, or {}.
static func today(c) -> Dictionary:
	var now := summer(c)
	if now.is_empty(): return {}
	for t in now.today:
		var f := Youth.fixture(c,t.key,now.season)
		if not f.is_empty(): return f
	return {}

## Plays the rest of the day.
static func next_day(c) -> void:
	var now := summer(c)
	if now.is_empty(): return
	clock = now.day
	for t in now.today: Youth._step(c,t,true)
	clock = 0
	if c.mode != "player": return
	# Rest until the next match day, and some holidays before the new season.
	c.fitness = mini(100,c.fitness+5)
	if summer(c).is_empty(): c.fitness = maxi(92,c.fitness)
	c.squad()[9].fitness = c.fitness

static func finish(c) -> void:
	var guard := 0
	while not summer(c).is_empty() and guard < 20:
		next_day(c)
		guard += 1

## Player and young player of a great tournament. Goals and the way of the team
## count, and of course how good somebody is.
static func prizes(c, t: Dictionary) -> void:
	if not t.get("summer",false) and not t.has("tier"): return
	var last: Dictionary = t.rounds.back().ties[0]
	var far := {t.winner:7.0,(last.b if last.a == t.winner else last.a):4.5}
	if t.rounds.size() > 1: for tie in t.rounds[-2].ties: for name in [tie.a,tie.b]: if not far.has(name): far[name] = 2.0
	var me: Dictionary = c.squad()[9]
	var goals := {}
	for id in t.scorers: goals[id] = t.scorers[id]
	var list := []
	for nation in far: for p in eleven(c,nation):
		var row = goals.get(p.id,0)
		var n: int = row[-1] if row is Array else int(row)
		list.append({"id":p.id,"name":p.name,"club":nation,"age":p.age,"goals":n,"worth":p.rating+n*1.7+far[nation]})
	var lines: Array = t.lines.filter(func(l): return l.appeared) if c.mode == "player" else []
	if lines.size() >= 2:
		var sum := [0,0,0.0]
		for l in lines:
			sum[0] += l.goals
			sum[1] += l.assists
			sum[2] += l.rating
			sum[1] += 2*int(l.get("clean",false))	# goalkeepers win tournaments, too
		list.append({"id":me.id,"name":me.name,"club":me.nation,"age":me.age,"goals":sum[0],"worth":c.skill+sum[0]*1.7+sum[1]*.9+far.get(me.nation,-8.0)+(sum[2]/lines.size()-7.0)*4.0-(0.0 if lines.size() >= 4 or t.has("tier") else 4.0)})
	list.sort_custom(func(a,b): return a.worth > b.worth if a.worth != b.worth else a.id < b.id)
	t.ball = list[0]
	# The best of those up to 21, or of the youngest who came.
	var limit := 21
	while not list.any(func(p): return p.age <= limit): limit += 1
	t.young = list.filter(func(p): return p.age <= limit)[0]
	if t.ball.id == me.id and lines.size():
		c.Pathway.milestone(c,"Player of the tournament   •   "+t.name)
		c.Inbox.send(c,"nation ball "+t.key,"Player of the "+t.name,"Out of everybody who came, they chose you.","Nations")
		preload("res://career/newsroom.gd").file(c,"nation_ball","%s is the player of the %s."%[me.name,t.name],{"p":me.name,"who":me.id,"c":me.nation,"u":me.nation,"t":t.name,"d":"%s in %d matches for %s."%[c.Keeper.line(me,c.Keeper.sum(me,lines)," and ") if c.Keeper.mine(c) else "%d goals"%t.ball.goals,lines.size(),me.nation]})

## Matches of one day of the summer that belongs to a season, by competition:
## [competition, stage, [[home, away, score or [], note], ...]].
static func day_of(c, season: int, day: int) -> Array:
	var out := []
	for t in edition(c,season).values():
		var step: int = t.weeks.find(t.length+day)
		if step < 0 or t.winner != "" and step >= t.done: continue
		var at := Youth.locate(t,step)
		var games := []
		if at[0] >= 0 and at[0] < t.days.size(): for g in t.days[at[0]]: games.append([g[0],g[1],g.slice(2,4),""])
		elif at[1] >= 0 and at[1] < t.rounds.size():
			for tie in t.rounds[at[1]].ties: games.append([tie.a,tie.b,tie.legs[0] if tie.legs.size() else [],"%d–%d pens"%tie.pens if tie.has("pens") else "a.e.t." if tie.get("aet",false) else ""])
		out.append([t,Youth.stage(t,step),games])
	return out

## All matches of a country in a season in order, played or fixed. Before the new
## draw those of the season that has just ended.
static func matches(c, nation: String) -> Array:
	var out := []
	var season: int = c.season if not edition(c).is_empty() else c.season-1
	for t in edition(c,season).values():
		if nation not in t.clubs: continue
		for step in t.weeks.size():
			var at := Youth.locate(t,step)
			var g := []
			if at[0] >= 0 and at[0] < t.days.size():
				for pair in t.days[at[0]]: if nation in [pair[0],pair[1]]: g = [pair[0],pair[1],pair.slice(2,4)]
			elif at[1] >= 0 and at[1] < t.rounds.size():
				for tie in t.rounds[at[1]].ties: if nation in [tie.a,tie.b]: g = [tie.a,tie.b,tie.legs[0] if tie.legs.size() else []]
			if g.is_empty(): continue
			var home: bool = g[0] == nation
			var day: int = t.weeks[step]-t.length
			var score: Array = g[2] if home or g[2].is_empty() else [g[2][1],g[2][0]]
			out.append({"name":t.name,"stage":Youth.stage(t,step),"week":t.weeks[step],"when":"Last season" if t.weeks[step] == 0 else "Round %d"%t.weeks[step] if day <= 0 else date(season,day).left(-5),"other":g[1] if home else g[0],"home":home,"score":score})
	out.sort_custom(func(a,b): return a.week < b.week)
	return out

## Four days lie between two match days, and the first is in the middle of June.
static func date(season: int, day: int) -> String:
	var n := 12+(day-1)*4
	return "%d June %d"%[n,2026+season] if n <= 30 else "%d July %d"%[n-30,2026+season]

## Rows for the record page of older versions, newest first.
static func rows(c) -> Array:
	return Youth.record(c,true).filter(func(l): return l.appeared).map(func(l): return {"nation":l.club,"opponent":l.opponent,"week":l.week,"status":"Selected","goals":l.goals,"assists":l.assists,"title":l.title,"season":l.season,"competition":l.competition,"played":l.played})
