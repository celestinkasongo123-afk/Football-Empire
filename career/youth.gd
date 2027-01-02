extends RefCounted
## Youth football around the academy league: club competitions from the national
## youth cup to the UEFA Youth League, an Under-21 league for those between the
## academy and the first team, and the tournaments of the U18, U21 and U23
## national teams. Everything is kept in `legacy.youth` by season, in the shape
## that career/tournaments.gd uses, so the same pages can show it.
##
## Besides those fields a competition knows its `age` limit, whether nations or
## clubs play in it, `pre` qualifying matchdays, the number of days in all, the
## `weeks` of its steps and the country it is played in.

const Tour = preload("res://career/tournaments.gd")
const Marks = preload("res://career/marks.gd")
const KNOCK := {2:"Final",4:"Semi-finals",8:"Quarter-finals",16:"Round of 16",32:"Round of 32"}

# ---- who plays for what ----

const REGIONS := {
	"Europe":["England","France","Germany","Italy","Portugal","Spain","Netherlands","Belgium","Sweden","Austria","Turkey","Poland","Switzerland","Norway","Ukraine","Ireland","Czech Republic","Scotland","Denmark","Croatia","Greece","Hungary",
		"Serbia","Wales","Romania","Slovenia","Slovakia","Northern Ireland","Bosnia and Herzegovina","Albania","Finland","Iceland","Georgia","Kosovo","Israel","Montenegro","Bulgaria","North Macedonia","Cyprus","Luxembourg","Armenia","Estonia","Latvia","Lithuania","Belarus","Azerbaijan","Malta","Russia"],
	"Africa":["DR Congo","Nigeria","Morocco","Senegal","Ghana","Egypt","Algeria","Cameroon","Côte d'Ivoire","Mali","Tunisia","South Africa","Burkina Faso","Guinea","Cape Verde","Angola","Gabon","Togo","Benin","Congo","Zambia","Zimbabwe","Mozambique",
		"Kenya","Libya","Mauritania","Comoros","Guinea-Bissau","Gambia","Sierra Leone","Uganda"],
	"South America":["Brazil","Argentina","Colombia","Uruguay","Peru","Chile","Ecuador","Paraguay","Venezuela","Bolivia"],
	"Asia":["Japan","South Korea","Australia","Iran","Qatar","Saudi Arabia","Iraq","Uzbekistan","Jordan","Syria","Indonesia","China","United Arab Emirates","Oman","Bahrain","Thailand","Vietnam","India","Kuwait"],
	"North America":["USA","Canada","Mexico","Jamaica","Panama","Costa Rica","Honduras","Guatemala","Haiti","Curaçao","Suriname","Dominican Republic","El Salvador","Trinidad and Tobago"],
	"Oceania":["New Zealand"]
}
# Championship of a continent: name, places that are safe, nations that play for
# the rest, number of groups.
const CONTINENTS := {"Europe":["European Championship",0,32,4],"South America":["Copa América",10,0,2],"Africa":["Africa Cup of Nations",8,16,4],"North America":["Gold Cup",10,4,4],"Asia":["Asian Cup",13,6,4]}
# Places at a World Cup and at the Olympic tournament.
const WORLD := {"Europe":11,"Africa":6,"South America":5,"Asia":5,"North America":4,"Oceania":1}
const OLYMPIC := {"Europe":4,"Africa":3,"South America":2,"Asia":3,"North America":2,"Oceania":1}
const AUTUMN := [.16,.22,.25,.28,.33,.37,.41,.45]
const SPRING := [.50,.58,.61,.64,.70,.74,.78,.82]
const SUMMER := [.85,.88,.91,.93,.95,.97,1.0]
const FRIENDLY := [3,9,15]	# weeks of the U18 friendlies in cups.gd
## Every competition that can exist, with its age limit. The first group is for clubs.
const CLUBS := {"UEFA Youth League":19,"U20 Copa Libertadores":20,"CAF Youth Champions League":19,"AFC Youth Champions League":19,"Youth Intercontinental Cup":20,"Youth Cup":18,"Riviera Youth Cup":19,"Under-21 League":21}
const NATIONS := {"U18 World Cup":18,"U21 World Cup":21,"U18 European Championship":18,"U21 European Championship":21,"U18 Copa América":18,"U21 Copa América":21,"U18 Africa Cup of Nations":18,"U21 Africa Cup of Nations":21,
	"U18 Gold Cup":18,"U21 Gold Cup":21,"U18 Asian Cup":18,"U21 Asian Cup":21,"Olympic Football Tournament":23,"Toulon Tournament":21,"U21 Finalissima":21}
# Where the hosts play.
const ARENAS := {"France":"Stade de France","England":"Wembley Stadium","Germany":"Olympiastadion Berlin","Spain":"Estadio de La Cartuja","Italy":"Stadio Olimpico","Brazil":"Maracanã","Mexico":"Estadio Azteca","USA":"MetLife Stadium","Japan":"Japan National Stadium","Portugal":"Estádio Nacional","Netherlands":"Johan Cruijff ArenA",
	"Belgium":"King Baudouin Stadium","Scotland":"Hampden Park","Wales":"Cardiff City Stadium","Poland":"Stadion Narodowy","Turkey":"Atatürk Olympic Stadium","Argentina":"Estadio Monumental","Egypt":"Cairo International Stadium","South Africa":"FNB Stadium","Australia":"Stadium Australia","Qatar":"Lusail Stadium",
	"South Korea":"Seoul World Cup Stadium","Canada":"BMO Field","Austria":"Ernst-Happel-Stadion","Croatia":"Stadion Maksimir","Colombia":"El Campín","Uruguay":"Estadio Centenario","Chile":"Estadio Nacional","Senegal":"Diamniadio Olympic Stadium","Côte d'Ivoire":"Alassane Ouattara Stadium","Nigeria":"Moshood Abiola Stadium",
	"Ghana":"Accra Sports Stadium","DR Congo":"Stade des Martyrs","Cameroon":"Olembé Stadium","Iran":"Azadi Stadium","Uzbekistan":"Bunyodkor Stadium","Ireland":"Aviva Stadium","Switzerland":"Stade de Suisse","Greece":"Olympic Stadium Athens"}
const PLANS := {}	# pages of the senior cups ask for it, youth football has no such list
const YOUTH_CUPS := {"en":"FA Youth Cup","es":"Copa del Rey Juvenil","de":"DFB Youth Cup","it":"Coppa Italia Primavera","fr":"Coupe Gambardella","nl":"KNVB Youth Cup","br":"Copa do Brasil Sub-20","sco":"Scottish Youth Cup"}
const TWINS := {"Champions League":"UEFA Youth League","Copa Libertadores":"U20 Copa Libertadores","CAF Champions League":"CAF Youth Champions League","AFC Champions League":"AFC Youth Champions League"}

static func edition(c, season := -1) -> Dictionary: return c.legacy.get("youth",{}).get(c.season if season < 0 else season,{})
## A competition by name, of youth teams or of senior national teams.
static func find(c, key: String, season := -1) -> Dictionary:
	var now := edition(c,season)
	return now[key] if now.has(key) else _nations().edition(c,season).get(key,{})

static func title(key: String) -> String: return key
static func region(nation: String) -> String:
	for name in REGIONS: if nation in REGIONS[name]: return name
	return ""

static func own(c) -> String: return Tour.own(c)
## The name the career has in a competition: its club or the nation of the player.
static func mine(c, t: Dictionary) -> String:
	if t.is_empty(): return ""
	if not t.nations: return Tour.own(c)
	return c.squad()[9].nation if c.mode == "player" else ""

static func club(c, key: String) -> String: return Tour.club(c,key)
static func team(c, t: Dictionary, key: String) -> String: return club(c,key) if senior(t) else "%s U%d"%[club(c,key),t.age]
## Competitions of career/nations.gd use the same engine. Their rules are asked there.
static func senior(t: Dictionary) -> bool: return t.get("senior",false)
static func _nations(): return preload("res://career/nations.gd")
static func season_of(c, t: Dictionary) -> int: return t.get("season",c.season)

# ---- calendar ----

static func weeks(_c, t: Dictionary) -> Array: return t.weeks
static func steps(t: Dictionary) -> int: return t.span+t.format.size()

## [matchday or -1, round, leg] of a step.
static func locate(t: Dictionary, step: int) -> Array:
	return [step,-1,0] if step < t.span else [-1,step-t.span if step-t.span < t.format.size() else -1,0]

static func stage(t: Dictionary, step: int) -> String:
	var at := locate(t,step)
	if at[0] >= 0: return "Qualifying play-off" if at[0] < t.pre else ("Matchday %d" if t.groups.is_empty() and t.pre == 0 else "Group match %d")%(at[0]-t.pre+1) if not t.get("friendly",false) else "Friendly"
	return {"Quarter-finals":"Quarter-final","Semi-finals":"Semi-final"}.get(t.format[at[1]][0],t.format[at[1]][0])

static func _knockout(field: int) -> Array:
	var out := []
	while field > 1:
		out.append([KNOCK[field],1])
		field /= 2
	return out

static func _blank(key: String, name: String, clubs: Array, age: int, nations: bool) -> Dictionary:
	return {"key":key,"name":name,"clubs":clubs,"days":[],"groups":[],"format":[],"rounds":[],"done":0,"winner":"","scorers":{},"lines":[],
		"age":age,"nations":nations,"pre":0,"span":0,"weeks":[],"host":"","shuffle":false,"season":1,"length":99}

static func _plan(c, t: Dictionary, shares: Array) -> void:
	t.weeks = Tour._spread(shares.slice(0,steps(t)) if shares.size() >= steps(t) else shares,c.rounds(),FRIENDLY if t.nations and c.rounds() > 20 else [])

# ---- squads ----

static var memo := {"stamp":[]}

static func _fresh(c) -> void:
	var stamp := [c.get_instance_id(),c.legacy.get("salt",0),c.season,c.week,c.club_id]
	if memo.stamp != stamp: memo = {"stamp":stamp,"pool":{},"side":{}}

## Everybody under 24 in the leagues of the game, by country.
static func _pool(c) -> Dictionary:
	_fresh(c)
	if memo.pool.is_empty():
		for state in [c]+c.world.values():
			for squad in state.rosters:
				for p in squad: if p.age <= 23 and p.id != 10: memo.pool.get_or_add(p.nation,[]).append(p)
		memo.pool["?"] = []
	return memo.pool

const NAMES := {"India":[["Arjun","Rohan","Vikram","Sahil","Anirudh","Kiran","Manish","Nikhil","Rahul","Aditya"],["Nair","Singh","Das","Chhetri","Fernandes","Thapa","Rao","Gurung","Menon","Sarkar"]],
	"Thailand":[["Anan","Chai","Kittipong","Narong","Somchai","Thanawat","Wichai","Prasert","Supachai","Ekanit"],["Srisai","Boonmee","Chaiyasit","Phanthong","Saetang","Wongsa","Rattana","Kaewkla","Suksan","Thongdee"]],
	"Vietnam":[["Anh","Duc","Hoang","Hung","Long","Minh","Nam","Quang","Tuan","Viet"],["Nguyen","Tran","Le","Pham","Hoang","Phan","Vu","Dang","Bui","Do"]],
	"New Zealand":[["Liam","Jack","Noah","Finn","Mason","Tane","Oliver","Caleb","Luca","Ari"],["Walker","Bell","Tamihana","Clarke","Parata","Reid","Ngata","Moore","Kerr","Hughes"]]}

## A name that sounds like the country, mixed from the names of its players.
static func name_of(_c, nation: String, rng: RandomNumberGenerator) -> String:
	var Names = preload("res://career/names.gd")
	var from := nation
	for i in 3:
		if NAMES.has(from): return NAMES[from][0][rng.randi()%10]+" "+NAMES[from][1][rng.randi()%10]
		var name: String = Names.of(from,rng)
		if name != "": return name
		from = Names.NEAR.get(from,"?")
	var Career = preload("res://career/career.gd")
	return Career.FIRST[rng.randi()%Career.FIRST.size()]+" "+Career.LAST[rng.randi()%Career.LAST.size()]

const COUNTRY := {"en":"England","es":"Spain","de":"Germany","it":"Italy","fr":"France","nl":"Netherlands","pt":"Portugal","br":"Brazil","be":"Belgium","sco":"Scotland","at":"Austria","gr":"Greece","tr":"Turkey","ar":"Argentina","jp":"Japan","co":"Colombia","cn":"China","mx":"Mexico","ma":"Morocco","dz":"Algeria","eg":"Egypt"}

static func _made(c, key: String, nation: String, age: int, i: int, level: float) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([c.legacy.get("salt",0),key,c.season,age,i])
	return {"id":60000000+posmod(hash([key,c.season,age,i]),30000000),"name":name_of(c,nation,rng),"position":c.ROLES[i%20],"nation":nation,"age":age-rng.randi_range(0,mini(2,age-16)),
		"rating":clampi(roundi(level+rng.randf_range(-3.5,3.5)),44,82),"made":true}

## How good the youth team of a club is, from the strength of its first team.
static func academy_level(c, key: String, age: int) -> float:
	var seat: Array = Tour.places(c).get(key,[])
	var senior: float = Tour.power(c,seat) if not seat.is_empty() else 66.0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([key,c.season,"academy"])
	return 58.0+(age-18)*1.7+(senior-68.0)*.42+rng.randf_range(-2.0,2.0)

## The eleven of a team without the career's own player, as light entries. They
## are only turned into complete players when they run out.
static func eleven(c, t: Dictionary, key: String) -> Array:
	if senior(t): return _nations().eleven(c,key)
	_fresh(c)
	var id := "%s|%d|%s"%[key,t.age,t.nations]
	if memo.side.has(id): return memo.side[id]
	var out := []
	if t.nations:
		var pool: Array = _pool(c).get(key,[]).filter(func(p): return p.age <= t.age and p.get("caps",0) < 5 and p.fitness >= 55 and not c.Medical.injured(p))
		pool.sort_custom(func(a,b): return a.rating > b.rating if a.rating != b.rating else a.id < b.id)
		var level := nation_level(c,key,t.age)
		for i in 11:
			var role: String = c.ROLES[i]
			var at := pool.find_custom(func(p): return p.position == role)
			if at < 0:
				for other in preload("res://career/registrations.gd").COVER.get(role,[]):
					at = pool.find_custom(func(p): return p.position == other)
					if at >= 0: break
			var made := _made(c,key,key,t.age,i,level)
			if at >= 0 and pool[at].rating >= made.rating-5: out.append(pool.pop_at(at))
			else: out.append(made)
	else:
		var home: String = COUNTRY.get(Tour.country(key),"England")
		var level := academy_level(c,key,t.age)
		var spare := []
		if t.age == 21:
			# Young men of the first squad who do not start play here.
			var seat: Array = Tour.places(c).get(key,[])
			if not seat.is_empty(): spare = seat[0].rosters[seat[1]].slice(11).filter(func(p): return p.age <= 21 and p.id != 10)
		for i in 11:
			var at := spare.find_custom(func(p): return p.position == c.ROLES[i])
			out.append(spare.pop_at(at) if at >= 0 else _made(c,key,home if (hash([key,i])%10) < 7 else "Nigeria" if hash([key,i])%10 == 8 else home,t.age,i,level))
	memo.side[id] = out
	return out

## Level of invented players for a country, from how good its real players are.
static func nation_level(c, nation: String, age: int) -> float:
	var senior := []
	for p in _pool(c).get(nation,[]): senior.append(p.rating)
	senior.sort()
	senior.reverse()
	var top := 0.0
	for i in 6: top += float(senior[i]) if i < senior.size() else 58.0
	return 47.0+(age-18)*2.0+(top/6.0-55.0)*.42+(3.0 if region(nation) in ["Europe","South America"] else 0.0)

static func strength(c, t: Dictionary, key: String, with_player := false) -> float:
	var side := eleven(c,t,key)
	var sum := 0.0
	for i in 11: sum += c.skill if with_player and i == 9 else float(side[i].rating)
	return sum/11.0

## Complete players for a match, with the career's own player among them.
static func side(c, t: Dictionary, key: String, with_player: bool) -> Array:
	var Academy = preload("res://career/academy.gd")
	var local: int = c.registrations.find(key)
	if not t.nations and t.age <= 20 and local >= 0 and Academy.active(c): return Academy.side(c,local) if with_player or local != c.club_id else Academy.side(c,local)
	var out := []
	var list := eleven(c,t,key)
	for i in 11:
		if i == 9 and with_player:
			var me: Dictionary = c.squad()[9].duplicate(true)
			me.erase("academy")
			var spot: String = _nations().standing(c).position if t.nations and t.get("senior",false) and region(me.nation) != "" else me.position
			if spot != me.position: me.merge(c.Roles.on_pitch(me,spot),true)
			out.append(me)
		else:
			var p: Dictionary = list[9 if i == 0 and with_player and c.Keeper.mine(c) else i].duplicate(true)
			if p.has("made"):
				var nation: String = p.nation
				c.Development.initialize(p,p.id,false)
				p.nation = nation
				if p.has("card"): _nations().complete(p)
			out.append(p)
		out[i].number = i+1
		out[i].erase("shirt")
	return out

## The young players of a club or country by its name, for pictures.
static func crew(c, name: String, age: int) -> Array:
	var nation := region(name) != ""
	var at := -1 if nation else preload("res://career/newsroom.gd").locate(c,name)
	if not nation and at < 0: return []
	return side(c,{"nations":nation,"age":age},name if nation else c.Universe.keys[at],false)

# ---- the career's own player ----

## Whether the player takes part, and if not, why.
static func role(c, t: Dictionary) -> Dictionary:
	var no := func(why: String) -> Dictionary: return {"in":false,"why":why}
	if c.mode != "player" or c.background: return no.call("")
	var p: Dictionary = c.squad()[9]
	var me := mine(c,t)
	if me == "" or me not in t.clubs: return no.call("Not in the competition")
	if senior(t): return _nations().role(c,t)
	if p.age > t.age: return no.call("Too old for the U%d"%t.age)
	if c.Medical.injured(p): return no.call("Injured")
	if t.nations:
		if p.get("caps",0) >= 5: return no.call("Now with the senior national team")
		if c.fitness < 60: return no.call("Not fit enough")
		if _nations().away(c,t): return no.call("With the senior national team")
		var form: float = c.skill+2.0*(c.form-6.5)
		var need := standard(c,t)
		if form < need: return no.call("On the list. The coach wants %d overall in good form"%ceili(need))
		return {"in":true,"why":"In the squad"}
	var young: bool = preload("res://career/academy.gd").active(c)
	if t.key == "Under-21 League" and young: return no.call("From 18")
	if not young and c.match_plan().minutes > 0: return no.call("With the first team")
	if c.fitness < 55: return no.call("Not fit enough")
	return {"in":true,"why":"In the squad"}

## What it takes to be called up.
static func standard(c, t: Dictionary) -> float:
	var rival: float = eleven(c,t,c.squad()[9].nation)[9].rating
	return clampf(rival-4.0,56.0,59.0) if t.age <= 18 else clampf(rival-4.0,62.0,75.0)

# ---- draws ----

static func advance(c) -> void:
	if c.background: return
	if edition(c).is_empty():
		_nations().finish(c)	# a summer that nobody waited for
		draw(c)
	# Careers that have drawn the old tournaments of this season finish them first.
	if _nations().edition(c).is_empty() and not c.cups.has(c.season): _nations().draw(c)
	for t in edition(c).values()+_nations().edition(c).values():
		while t.winner == "" and t.done < t.weeks.size() and t.weeks[t.done] <= c.week: _step(c,t,t.weeks[t.done] == c.week)
	if c.week == c.rounds(): _nations().finals(c)

static func draw(c) -> void:
	var store: Dictionary = c.Legacy.ready(c)
	if not store.has("salt"): store.salt = hash([c.club,c.season,c.week,c.rng.state])
	var all: Dictionary = store.get_or_add("youth",{})
	for year in all: for t in all[year].values():
		_file(t)
		if year < c.season-3: Tour.shrink(t)
	var now := {}
	_draw_clubs(c,now,all.get(c.season-1,{}))
	_draw_nations(c,now,all.get(c.season-1,{}),all.get(c.season-2,{}))
	for t in now.values(): t.season = c.season
	all[c.season] = now
	_announce(c,now)

static func _best(c, clubs: Array, age: int) -> Array:
	var level := {}
	for key in clubs: level[key] = academy_level(c,key,age)
	var out := clubs.duplicate()
	out.sort_custom(func(a,b): return level[a] > level[b] if level[a] != level[b] else a < b)
	return out

static func _draw_clubs(c, now: Dictionary, last: Dictionary) -> void:
	var map := Tour.places(c)
	var me := Tour.own(c)
	var senior := Tour.edition(c)
	for big in TWINS:
		if not senior.has(big): continue
		var key: String = TWINS[big]
		var rng := Tour._dice(c,[key,c.season,"draw"])
		var t := _blank(key,key,senior[big].clubs.duplicate(),CLUBS[key],false)
		if big == "Champions League":
			# The same 36 clubs as their first teams, and later ten youth champions.
			t.days = Tour._league_phase(t.clubs,6,rng)
			t.span = 6
			t.path = _champions(c,t.clubs,map,rng)
			t.format = _knockout(32)
			_plan(c,t,[.08,.13,.18,.24,.30,.36,.55,.64,.74,.91,.95])
		else:
			var groups: int = t.clubs.size()/4
			_seat(c,t,_best(c,t.clubs,t.age),groups,rng)
			t.format = _knockout(groups*2)
			_plan(c,t,[.12,.22,.32,.62,.74,.95] if groups == 4 else [.12,.22,.32,.70,.95])
		now[key] = t
	# The youth cup of the country, a new draw for every round.
	var code: String = Tour.country(c.competition_key)
	if me != "":
		var field := []
		var leagues := []
		for state in [c]+c.world.values(): if Tour.country(state.competition_key) == code: leagues.append(state)
		leagues.sort_custom(func(a,b): return a.competition_key < b.competition_key)
		for state in leagues: field.append_array(Tour.order(c,state))
		var made: Dictionary = Tour._cup(c,code,field.slice(0,64))
		var t := _blank("Youth Cup",YOUTH_CUPS.get(code,"National Youth Cup"),made.clubs,CLUBS["Youth Cup"],false)
		t.format = made.format.map(func(form): return [form[0],1])
		t.rounds = made.rounds
		t.shuffle = true
		_plan(c,t,[.05,.14,.27,.40,.52,.66,.80,.97].slice(-t.format.size()))
		now["Youth Cup"] = t
		# Eight academies from different countries, by the sea in winter.
		var abroad: Array = _best(c,map.keys().filter(func(key): return Tour.country(key) != code),19).slice(0,60)
		var rng := Tour._dice(c,["riviera",c.season])
		Tour._shuffle(abroad,rng)
		var guests := [me]
		var lands := [code]
		for key in abroad:
			if guests.size() == 8: break
			if Tour.country(key) in lands: continue
			guests.append(key)
			lands.append(Tour.country(key))
		for key in abroad: if guests.size() < 8 and key not in guests: guests.append(key)
		if guests.size() == 8:
			var cup := _blank("Riviera Youth Cup","Riviera Youth Cup",guests,CLUBS["Riviera Youth Cup"],false)
			cup.format = _knockout(8)
			Tour._shuffle(guests,rng)
			_next(c,cup,guests)
			_plan(c,cup,[.46,.48,.50])
			now[cup.key] = cup
	# Youth champions of the continents.
	var winners := []
	for key in ["UEFA Youth League","U20 Copa Libertadores","CAF Youth Champions League","AFC Youth Champions League"]:
		var name: String = last.get(key,{}).get("winner","")
		if name != "" and map.has(name): winners.append(name)
	if winners.size() == 4:
		var t := _blank("Youth Intercontinental Cup","Youth Intercontinental Cup",winners,CLUBS["Youth Intercontinental Cup"],false)
		t.format = _knockout(4)
		_next(c,t,[winners[0],winners[2],winners[1],winners[3]])
		_plan(c,t,[.06,.10])
		now[t.key] = t
	if me != "":
		# Everybody once, every second round.
		var t := _blank("Under-21 League","Under-21 League",c.registrations.duplicate(),21,false)
		var rng := Tour._dice(c,["u21",c.season])
		var order: Array = t.clubs.duplicate()
		Tour._shuffle(order,rng)
		t.days = circle(order)
		t.span = t.days.size()
		for i in t.span: t.weeks.append(mini(c.rounds(),(i+1)*2))
		now[t.key] = t

## Rounds in which everybody meets once. With an odd number somebody rests.
static func circle(list: Array) -> Array:
	var wheel := list.duplicate()
	if wheel.size()%2: wheel.append("")
	var out := []
	for day in wheel.size()-1:
		var games := []
		for i in wheel.size()/2:
			var pair := [wheel[i],wheel[-1-i]]
			if (day+i)%2: pair.reverse()
			if "" not in pair: games.append(pair)
		out.append(games)
		wheel.insert(1,wheel.pop_back())
	return out

## Ten youth champions of European countries that are not among the 36. The club
## of the career belongs to them after winning the academy league.
static func _champions(c, busy: Array, map: Dictionary, rng: RandomNumberGenerator) -> Array:
	var out := []
	var me := Tour.own(c)
	if c.mode == "player" and me != "" and me not in busy:
		var past: Dictionary = c.squad()[9].get("academy",{})
		if (c.season-1) in past.get("titles",[]): out.append(me)
	var lands := []
	for key in _best(c,map.keys().filter(func(k): return k not in busy and Tour.country(k)+".1" in Tour.PLANS["Champions League"].access),19):
		if out.size() == 10: break
		if Tour.country(key) in lands and lands.size() < 9 or key in out or rng.randf() < .25: continue
		lands.append(Tour.country(key))
		out.append(key)
	return out

## Groups by pots, everybody once against everybody.
static func _seat(c, t: Dictionary, field: Array, count: int, rng: RandomNumberGenerator) -> void:
	t.groups = _pots(t,field,count,rng)
	_fixtures(t)

## Shares a field out over groups, strong and weak ones evenly.
static func _pots(t: Dictionary, field: Array, count: int, rng: RandomNumberGenerator) -> Array:
	var groups := []
	for g in count: groups.append([])
	for pot in ceili(float(field.size())/count):
		var row := field.slice(pot*count,(pot+1)*count)
		var best := []
		var least := 99
		for attempt in 24:
			Tour._shuffle(row,rng)
			var clash := 0
			for g in row.size():
				for other in groups[g]: clash += int((region(other) == region(row[g]) and t.key.contains("World")) if t.nations else Tour.country(other) == Tour.country(row[g]))
			if clash < least:
				least = clash
				best = row.duplicate()
		for g in best.size(): groups[g].append(best[g])
	return groups

## Matchdays of all groups. `double` adds the return matches.
static func _fixtures(t: Dictionary) -> void:
	var rounds: Array = t.groups.map(func(group): return circle(group))
	var days: int = rounds.map(func(r): return r.size()).max()
	for d in days:
		var games := []
		for r in rounds: if d < r.size(): games.append_array(r[d])
		t.days.append(games)
	if t.get("double",false):
		for d in days: t.days.append(t.days[t.days.size()-days].map(func(g): return [g[1],g[0]]))
		days *= 2
	t.span = t.pre+days

static func _draw_nations(c, now: Dictionary, last: Dictionary, before: Dictionary) -> void:
	var odd: bool = c.season%2 == 1
	# One age group plays for the continent, the other for the world.
	for name in CONTINENTS: _continent(c,now,name,18 if odd else 21,AUTUMN if odd else SPRING)
	_world(c,now,21 if odd else 18,SPRING if odd else AUTUMN,last)
	if c.season%4 == 2: _olympics(c,now,last)
	else: _toulon(c,now)
	if odd and c.season > 1:
		var pair := [last.get("U21 European Championship",{}).get("winner",""),last.get("U21 Copa América",{}).get("winner","")]
		if "" not in pair:
			var t := _blank("U21 Finalissima","U21 Finalissima",pair,21,true)
			t.format = _knockout(2)
			t.host = pair[(c.season/2)%2]
			_next(c,t,pair.duplicate())
			_plan(c,t,[.10])
			now[t.key] = t

## Nations of a list from strong to weak, with a little luck.
static func _ranked(c, list: Array, age: int, rng: RandomNumberGenerator, luck := 2.5) -> Array:
	var level := {}
	var probe := {"nations":true,"age":age}
	for nation in list: level[nation] = strength(c,probe,nation)+rng.randf_range(-luck,luck)
	var out := list.duplicate()
	out.sort_custom(func(a,b): return level[a] > level[b])
	return out

## The country of the player gets at least the chance to qualify.
static func _spare(c, list: Array, cut: int) -> Array:
	var own_land: String = c.squad()[9].nation if c.mode == "player" else ""
	var at := list.find(own_land)
	if at >= cut:
		list.remove_at(at)
		list.insert(cut-1,own_land)
	return list.slice(0,cut)

static func _continent(c, now: Dictionary, name: String, age: int, shares: Array) -> void:
	var plan: Array = CONTINENTS[name]
	var key := "U%d %s"%[age,plan[0]]
	var rng := Tour._dice(c,[key,c.season,"draw"])
	var field := _spare(c,_ranked(c,REGIONS[name],age,rng),plan[1]+plan[2])
	var t := _blank(key,key,field,age,true)
	t.host = field[rng.randi()%mini(8,field.size())]
	_enter(c,t,field,plan[1],plan[2],plan[3],rng)
	t.format = _knockout(plan[3]*2)
	_plan(c,t,shares)
	now[key] = t

## The first `safe` are in. The others meet once for the remaining places.
static func _enter(c, t: Dictionary, field: Array, safe: int, fight: int, groups: int, rng: RandomNumberGenerator) -> void:
	if t.host in field.slice(safe) and safe > 0:
		field.erase(t.host)
		field.insert(0,t.host)
	t.count = groups
	t.safe = field.slice(0,safe)
	if fight == 0:
		_seat(c,t,t.safe,groups,rng)
		return
	var rest := field.slice(safe,safe+fight)
	var games := []
	var weak := rest.slice(fight/2)
	Tour._shuffle(weak,rng)
	for i in fight/2: games.append([rest[i],weak[i]])
	t.days = [games]
	t.pre = 1
	t.span = 1+(3 if field.size()-fight/2 >= groups*3 else 2)

static func _world(c, now: Dictionary, age: int, shares: Array, last: Dictionary) -> void:
	var key := "U%d World Cup"%age
	var rng := Tour._dice(c,[key,c.season,"draw"])
	var direct := []
	var rest := []
	for name in WORLD:
		var t: Dictionary = last.get("U%d %s"%[age,CONTINENTS[name][0]],{}) if CONTINENTS.has(name) else {}
		# The latest championship of the continent decides, or else strength.
		var order: Array = t.get("order",[]).duplicate() if t.has("order") else []
		for nation in _ranked(c,REGIONS[name],age,rng): if nation not in order: order.append(nation)
		var count: int = WORLD[name]-int(name in ["Europe","Africa","Asia","North America"])
		direct.append_array(order.slice(0,count))
		rest.append_array(order.slice(count,count+(3 if name == "Europe" else 2 if name in ["Africa","Asia"] else 1)))
	var own_land: String = c.squad()[9].nation if c.mode == "player" else ""
	if own_land != "" and region(own_land) != "" and own_land not in direct and own_land not in rest: rest.push_front(own_land)
	rest = rest.slice(0,8)
	rest = _ranked(c,rest,age,rng,1.0)
	var field := direct.slice(0,28)+rest
	var t := _blank(key,key,field,age,true)
	t.host = direct[rng.randi()%direct.size()]
	_enter(c,t,field,field.size()-8,8,8,rng)
	t.format = _knockout(16)
	_plan(c,t,shares)
	now[key] = t

static func _olympics(c, now: Dictionary, last: Dictionary) -> void:
	var key := "Olympic Football Tournament"
	var rng := Tour._dice(c,[key,c.season,"draw"])
	var field := []
	var rest := []
	for name in OLYMPIC:
		var order := _ranked(c,REGIONS[name],23,rng)
		field.append_array(order.slice(0,OLYMPIC[name]-int(name == "Europe")))
		rest.append_array(order.slice(OLYMPIC[name]-int(name == "Europe"),OLYMPIC[name]+1))
	var host: String = ["USA","Australia","Japan","France","Brazil"][(c.season/4)%5]
	if host not in field:
		rest.erase(host)
		field.push_front(host)
	field = field.slice(0,14)
	var own_land: String = c.squad()[9].nation if c.mode == "player" else ""
	rest = _ranked(c,rest.filter(func(n): return n not in field),23,rng,1.0)
	if own_land != "" and region(own_land) != "" and own_land not in field:
		rest.erase(own_land)
		rest.push_front(own_land)
	var all := field+rest.slice(0,4)
	var t := _blank(key,key,all,23,true)
	t.host = host
	_enter(c,t,all,14,4,4,rng)
	t.format = _knockout(8)
	_plan(c,t,SUMMER)
	now[key] = t

static func _toulon(c, now: Dictionary) -> void:
	var key := "Toulon Tournament"
	var rng := Tour._dice(c,[key,c.season,"draw"])
	var field := ["France"]
	var own_land: String = c.squad()[9].nation if c.mode == "player" else ""
	if region(own_land) != "" and own_land != "France": field.append(own_land)
	for name in ["South America","Africa","Asia","North America","Europe","South America","Africa","Europe"]:
		if field.size() == 8: break
		var list: Array = _ranked(c,REGIONS[name],21,rng,6.0).filter(func(n): return n not in field)
		field.append(list[rng.randi()%4])
	var t := _blank(key,key,field,21,true)
	t.host = "France"
	_seat(c,t,_ranked(c,field,21,rng),2,rng)
	t.format = _knockout(4)
	_plan(c,t,[.86,.89,.92,.96,.99])
	now[key] = t

# ---- tables ----

static func table(t: Dictionary, group := -1) -> Array:
	if t.has("standing"): return t.standing[maxi(0,group)]
	return Tour.table({"clubs":t.clubs,"groups":t.groups,"days":t.days.slice(t.pre)},group)

static func scorers(t: Dictionary, count := 10) -> Array: return Tour.scorers(t,count)

# ---- fixtures ----

static func _game(t: Dictionary, me: String):
	var at := locate(t,t.done)
	if at[0] >= 0 and at[0] < t.days.size():
		for g in t.days[at[0]]: if me in [g[0],g[1]]: return g
	elif at[1] >= 0 and at[1] < t.rounds.size():
		for tie in t.rounds[at[1]].ties: if me in [tie.a,tie.b]: return tie
	return null

## The match the player can play this week in a competition, or {}.
static func fixture(c, key: String, season := -1) -> Dictionary:
	var t := find(c,key,season)
	if t.is_empty() or t.winner != "" or t.done >= t.weeks.size() or not is_due(c,t) or c.mode != "player": return {}
	var me := mine(c,t)
	if me not in t.clubs or not role(c,t)["in"]: return {}
	var game = _game(t,me)
	if game == null or game is Array and game.size() > 2 or game is Dictionary and not game.legs.is_empty(): return {}
	var at := locate(t,t.done)
	var home: String = game[0] if game is Array else game.a
	var away: String = game[1] if game is Array else game.b
	var other := away if home == me else home
	var last: bool = at[1] >= 0 and t.format[at[1]][0] == "Final"
	var out := {"young":key,"key":t.name,"away":home != me,"opponent":club(c,other),"stage":stage(t,t.done),"leg":0,"carry":[0,0],"age":t.age,
		"decider":at[1] >= 0 or at[0] < t.pre,"final":last,"ground":"","id":c.Universe.keys.find(other),"season":season_of(c,t),"senior":senior(t),"summer":t.weeks[t.done] > t.get("length",99),"minutes":role(c,t).get("minutes",90)}
	if t.nations:
		out.country = me
		out.id = posmod(hash(other),36)
		out.home_id = posmod(hash(me),36)
		out.arena = "Stade Mayol, Toulon" if key == "Toulon Tournament" else ARENAS.get(t.host,"%s National Stadium"%t.host) if t.host != "" else ""
	elif last and key == "UEFA Youth League": out.arena = "Colovray, Nyon"
	return out

## Whether the next step of a competition takes place now: in this round, or on
## this day of the summer.
static func is_due(c, t: Dictionary) -> bool:
	var week: int = t.weeks[t.done]
	if week <= t.get("length",99): return season_of(c,t) == c.season and week == c.week
	var now: Dictionary = _nations().summer(c)
	return not now.is_empty() and now.season == t.season and week-t.length == now.day

## Line-ups for a fixture, only made when the match begins.
static func sides(c, f: Dictionary) -> Array:
	var t := find(c,f.young,f.get("season",-1))
	var me := mine(c,t)
	var game = _game(t,me)
	if game == null: return []
	var home: String = game[0] if game is Array else game.a
	var other: String = (game[1] if game is Array else game.b) if home == me else home
	return side(c,t,me,true)+side(c,t,other,false)

static func due(c) -> Array:
	var out := []
	for key in _nations().edition(c).keys()+edition(c).keys():
		var f := fixture(c,key)
		if not f.is_empty(): out.append(f)
	# The country first, the Under-21 league last.
	out.sort_custom(func(a,b): return rank_of(a) < rank_of(b))
	return out

static func rank_of(f: Dictionary) -> int: return -1 if f.get("senior",false) else 0 if f.has("country") else 9 if f.young == "Under-21 League" else 1

## A youth international this week, played or not.
static func busy(c) -> bool:
	for t in edition(c).values(): if t.nations and mine(c,t) in t.clubs and t.done < t.weeks.size() and t.weeks[t.done] == c.week and alive(t,mine(c,t)): return true
	return false

static func upcoming(c, t: Dictionary) -> Dictionary:
	var me := mine(c,t)
	if me == "" or t.winner != "" or not alive(t,me): return {}
	for step in range(t.done,t.weeks.size()):
		var at := locate(t,step)
		if at[0] >= 0:
			if at[0] >= t.days.size(): return {"week":t.weeks[step],"stage":stage(t,step),"other":"","home":true}
			for g in t.days[at[0]]:
				if me in [g[0],g[1]] and g.size() == 2: return {"week":t.weeks[step],"stage":stage(t,step),"other":g[1] if g[0] == me else g[0],"home":g[0] == me}
		elif at[1] < t.rounds.size():
			for tie in t.rounds[at[1]].ties:
				if me in [tie.a,tie.b] and tie.legs.is_empty(): return {"week":t.weeks[step],"stage":stage(t,step),"other":tie.b if tie.a == me else tie.a,"home":tie.a == me}
		else: return {"week":t.weeks[step],"stage":stage(t,step),"other":"","home":true}
	return {}

static func alive(t: Dictionary, key: String) -> bool:
	if key not in t.clubs and key not in t.get("path",[]): return false
	if t.winner != "": return t.winner == key
	if not t.rounds.is_empty():
		var last: Dictionary = t.rounds.back()
		if key in last.rest: return true
		for tie in last.ties: if key in [tie.a,tie.b]: return tie.win in ["",key]
		return false
	if t.pre > 0 and t.done >= t.pre and not t.groups.is_empty(): return t.groups.any(func(g): return key in g)
	return true

# ---- results ----

## One matchday or round. `live` is false when the career came too late for it.
static func _step(c, t: Dictionary, live: bool) -> void:
	var at := locate(t,t.done)
	var me := mine(c,t)
	if at[0] >= 0:
		for i in t.days[at[0]].size():
			var g: Array = t.days[at[0]][i]
			if g.size() > 2: continue
			var tie := _play(c,t,g[0],g[1],i,at[0] < t.pre,me,live)
			g.append_array(tie.legs[0])
			if at[0] < t.pre: g.append(tie.win)
		t.done += 1
		if at[0] < t.pre: _qualified(c,t)
		if t.done == t.span: _phase_over(c,t)
		return
	for i in t.rounds[at[1]].ties.size():
		var tie: Dictionary = t.rounds[at[1]].ties[i]
		if not tie.legs.is_empty(): continue
		tie.merge(_play(c,t,tie.a,tie.b,i,true,me,live),true)
	t.done += 1
	_close(c,t)

## One simulated match. A decider goes on until somebody has won.
static func _play(c, t: Dictionary, a: String, b: String, i: int, decider: bool, me: String, live: bool) -> Dictionary:
	var rng := Tour._dice(c,["youth",t.key,season_of(c,t),t.done,i])
	var state := role(c,t) if me in [a,b] and live else {"in":false}
	var part: bool = state["in"]
	# Members of a senior squad who do not start come on late, or not at all.
	var minutes: int = state.get("minutes",90)
	var late := part and minutes < 90
	var bench := late and Tour._dice(c,["bench",t.key,season_of(c,t),t.done]).randf() < .35
	if bench: part = false
	var x := strength(c,t,a,part and not late and a == me)
	var y := strength(c,t,b,part and not late and b == me)
	var home: bool = not (t.done == steps(t)-1) if not t.nations else t.get("double",false) and t.done < t.span
	var tie := {"a":a,"b":b,"legs":[[Tour._goals(rng,x,y,home),Tour._goals(rng,y,x,false)]],"win":""}
	var leg: Array = tie.legs[0]
	if decider:
		if leg[0] == leg[1]:
			tie.aet = true
			leg[0] += Tour._goals(rng,x,y,false,.33)
			leg[1] += Tour._goals(rng,y,x,false,.33)
			if leg[0] == leg[1]:
				var kicks := [rng.randi_range(3,5),rng.randi_range(2,4)]
				if kicks[0] == kicks[1]: kicks[1] -= 1
				if rng.randf() < .5-(x-y)*.008: kicks.reverse()
				tie.pens = kicks
		_decide(tie)
	for s in 2:
		var name: String = [a,b][s]
		var goals: int = leg[s]
		var mine_goals := 0
		if name == me and part:
			var share: float = 1.35*c.Development.goal_share(c.squad()[9].position)*(.4 if late else 1.0)
			var line := {"played":false,"appeared":true,"goals":0,"assists":0,"minutes":minutes}
			for n in goals:
				var roll := rng.randf()
				if roll < .21*share: line.goals += 1
				elif roll > (.92 if late else .80): line.assists += 1
			# The other ten are as good as a youth team is, about like the player.
			var row := Marks.simulated(hash([c.season,c.week,t.key,t.done]),c.squad()[9].position,c.squad()[9].rating,c.squad()[9].rating,minutes,line.goals,line.assists,leg[s],leg[1-s])
			line.rating = maxf(4.5,row.rating)
			if not c.Keeper.mine(c):
				line.craft = Marks.craft(row,c.squad()[9].position)
				Marks.book(c,row)
			if c.Keeper.mine(c):
				var hands: Dictionary = c.Keeper.guess(hash([c.season,c.week,t.key,t.done]),leg[s],leg[1-s],c.skill,minutes)
				line.merge(c.Keeper.words(hands))
				line.rating = hands.rating
			mine_goals = line.goals
			Tour._count(t,c.squad()[9].id,c.squad()[9].name,me,mine_goals)
			_result(c,t,me,[b,a][s],leg[s],leg[1-s],tie,line)
		elif name == me and c.mode == "player" and live: _result(c,t,me,[b,a][s],leg[s],leg[1-s],tie,{"played":false,"appeared":false,"bench":bench,"goals":0,"assists":0,"rating":0.0})
		_credit(c,t,name,goals-mine_goals,rng,name == me and part and not late)
	if senior(t): _nations().rate(c,t,a,b,leg,tie)
	return tie

static func _decide(tie: Dictionary) -> void:
	var leg: Array = tie.legs[0]
	var gap: int = leg[0]-leg[1]
	if gap == 0: gap = tie.pens[0]-tie.pens[1]
	tie.win = tie.a if gap > 0 else tie.b

static func _credit(c, t: Dictionary, key: String, goals: int, rng: RandomNumberGenerator, without: bool) -> void:
	if goals <= 0: return
	var Academy = preload("res://career/academy.gd")
	const SHARE := {"GK":0.0,"CB":.35,"LB":.4,"RB":.4,"DM":.5,"CM":1.0,"AM":1.9,"LW":2.3,"RW":2.3,"ST":3.6}
	var local: int = c.registrations.find(key)
	var squad: Array = eleven(c,t,key)
	if not t.nations and t.age <= 20 and local >= 0 and Academy.active(c): squad = Academy.Prospects.cohort(c,Academy.record(c))[local]
	var sum := 0.0
	for i in 11: if not (without and i == 9): sum += SHARE.get(squad[i].position,1.0)
	for g in goals:
		var roll := rng.randf()*sum
		for i in 11:
			if without and i == 9: continue
			roll -= SHARE.get(squad[i].position,1.0)
			if roll < 0:
				Tour._count(t,squad[i].id,squad[i].name,key,1)
				break

## Books a match that was played.
static func book(c, f: Dictionary, score: Array, pens: Array, game = null) -> void:
	if f.get("summer",false): _nations().clock = _nations().summer(c).get("day",0)
	var t := find(c,f.young,f.get("season",-1))
	var me := mine(c,t)
	var g = _game(t,me)
	var first: bool = (g[0] if g is Array else g.a) == me
	var other: String = (g[1] if first else g[0]) if g is Array else (g.b if first else g.a)
	var leg := [score[0],score[1]] if first else [score[1],score[0]]
	var tie := {"a":me if first else other,"b":other if first else me,"legs":[leg],"win":""}
	if game and game.extra_period: tie.aet = true
	if f.decider:
		if not pens.is_empty(): tie.pens = pens.duplicate() if first else [pens[1],pens[0]]
		_decide(tie)
	if game and game.lineup.size() == 22:
		for i in 22:
			var who: Dictionary = game.lineup[i]
			Tour._count(t,who.id,who.name,me if i < 11 else other,game.stats[i].goals)
			# The one who made way for a substitute keeps the own goals.
			if game.stats[i].has("replaced") and game.stats[i].replaced.has("profile"): Tour._count(t,game.stats[i].replaced.profile.id,game.stats[i].replaced.profile.name,me if i < 11 else other,game.stats[i].replaced.goals)
	var line := {"played":true,"appeared":true,"goals":score[2],"assists":score[3],"rating":6.5}
	if game:
		var row: Dictionary = game.stats[game.STAR]
		if c.Keeper.mine(c): line.merge(c.Keeper.words(row))
		line.merge({"rating":float(row.rating),"red":row.reds > 0,"yellow":int(row.yellows),"best":row.get("motm",false),"minutes":int(row.get("minutes",90))},true)
		if not c.Keeper.mine(c):
			line.craft = Marks.craft(row,c.Roles.today(c))
			Marks.book(c,row)
	_result(c,t,me,other,score[0],score[1],tie,line)
	if senior(t): _nations().rate(c,t,tie.a,tie.b,leg,tie)
	if g is Array:
		g.append_array(leg)
		if f.decider: g.append(tie.win)
	else: g.merge(tie,true)
	_nations().clock = 0

## What a youth match means for the career.
static func _result(c, t: Dictionary, me: String, other: String, scored: int, conceded: int, tie: Dictionary, line: Dictionary) -> void:
	var Academy = preload("res://career/academy.gd")
	var p: Dictionary = c.squad()[9]
	var at := locate(t,t.done)
	var over: bool = tie.win != ""
	var gap := signi(scored-conceded)
	var won: bool = tie.win == me if over else gap > 0
	var last: bool = at[1] >= 0 and t.format[at[1]][0] == "Final"
	line.merge({"player_id":p.id,"club":club(c,me),"opponent":club(c,other),"competition":t.name,"season":season_of(c,t),"week":t.weeks[t.done],"stage":stage(t,t.done),"gf":scored,"ga":conceded,"won":won,"draw":gap == 0 and not over,"over":over,"title":false,"age":t.age,"nations":t.nations})
	if senior(t): line.merge({"senior":true,"summer":t.weeks[t.done] > t.length})
	if tie.has("pens"): line.kicks = tie.pens.duplicate() if tie.a == me else [tie.pens[1],tie.pens[0]]
	t.lines.append(line)
	if last and won: line.title = line.appeared or t.lines.filter(func(l): return l.appeared).size() >= 3
	if line.appeared:
		var lesson: float = c.Keeper.lesson(line) if line.has("keeper") else c.Development.lesson(clampi(line.get("minutes",90),1,90),line.goals,line.assists,line.rating,line.get("craft",0.0))
		if line.has("keeper") and senior(t): c.Keeper.enter(c,line)
		# Many small lessons. Together they are worth about a third of a season.
		c._improve(lesson*(.45 if line.played else .16))
		c.Chronicle.note(c,"nation" if t.nations else "youth",line)
		if senior(t): _nations().capped(c,t,line)
		elif t.nations:
			var caps: Dictionary = p.get_or_add("youth_caps",{})
			var row: Array = caps.get_or_add(t.age,[0,0,0])
			row[0] += 1
			row[1] += line.goals
			row[2] += line.assists
			if row[0] == 1: c.Pathway.milestone(c,"%s U%d   •   First cap"%[me,t.age])
			elif row[0] in [10,25,50]: c.Pathway.milestone(c,"%s U%d   •   %d caps"%[me,t.age,row[0]])
			if Academy.active(c): line.trust = Academy.impress(c,line.rating,line.goals,won,.4)
			else:
				c.trust = mini(100,c.trust+int(line.goals > 0 or row[0] == 1))
				c.form = lerpf(c.form,line.rating,.12)
		elif Academy.active(c):
			var r = Academy.record(c)
			r.merit += int(won)
			r.cup_apps = int(r.get("cup_apps",0))+1
			line.trust = Academy.impress(c,line.rating,line.goals,won,.5)
		else:
			# Somebody from the first team always watches the Under-21s.
			c.trust = clampi(c.trust+(3 if line.rating >= 8.0 else 2 if line.rating >= 7.2 else 1 if line.rating >= 6.6 else 0 if line.rating >= 5.8 else -1),0,100)
			c.form = lerpf(c.form,line.rating,.18)
	_tell(c,t,me,other,scored,conceded,line,over,won,last,tie)

## Whether a youth competition is still the player's business. Who has grown out
## of it or plays for the first team finds it on the youth pages only.
static func concerns(c, t: Dictionary) -> bool:
	if senior(t): return true
	if c.squad()[9].age > t.age: return false
	return t.nations or preload("res://career/academy.gd").active(c) or role(c,t)["in"]

static func _tell(c, t: Dictionary, me: String, other: String, scored: int, conceded: int, line: Dictionary, over: bool, won: bool, last: bool, tie: Dictionary) -> void:
	var News = preload("res://career/newsroom.gd")
	var here := club(c,me)
	var there := club(c,other)
	var us := team(c,t,me)
	var link := "Nations" if senior(t) else "Youth"
	var tale := "nation" if senior(t) else "youth"
	if t.get("friendly",false) and not (line.appeared and line.goals > 0): return
	var mine_too: bool = concerns(c,t) or line.appeared
	if not mine_too and not (last and won): return
	# At senior level only those who belong to the squad get mail. The rest reads the news.
	var member: bool = not senior(t) and mine_too or line.appeared or line.title or line.get("bench",false)
	var p: Dictionary = c.squad()[9]
	var x := {"c":here,"o":there,"t":t.name,"gf":scored,"ga":conceded,"s":"%d–%d"%[scored,conceded],"n":t.age,"u":us,"p":p.name,"who":p.id,"young":not senior(t)}
	if senior(t):
		x.erase("young")
		x.n = p.get("caps",0)
	if not mine_too: for field in ["p","who"]: x.erase(field)
	var how := " on penalties" if tie.has("pens") else " after extra time" if tie.get("aet",false) else ""
	var next := ""
	if over and won and not last:
		var at := locate(t,t.done)
		next = "the group stage" if at[0] >= 0 else "the finals" if at[1]+1 >= t.format.size() else {"Final":"the final"}.get(t.format[at[1]+1][0],"the "+t.format[at[1]+1][0].to_lower())
	if last:
		if won:
			News.file(c,tale+"_title","%s win the %s."%[us,t.name],x)
			if line.title: c.Pathway.milestone(c,t.name+" winner")
			if member: c.Inbox.send(c,"young won "+t.key,"Champions!","You have won the %s with %s, %d–%d against %s%s. Enjoy it."%[t.name,us,scored,conceded,there,how],link)
		else:
			News.file(c,tale+"_out","%s lose the final of the %s to %s."%[us,t.name,there],x)
			if member: c.Inbox.send(c,"young lost "+t.key,"Silver in the "+t.name,"The final against %s ended %d–%d%s. It hurts now. It will help you later."%[there,scored,conceded,how],link)
	elif over:
		x.d = "%s are through to %s."%[us,next] if won else "%s go through%s."%[there,how]
		News.file(c,tale+("_next" if won else "_out"),"%s %s in the %s."%[us,"beat %s and reach %s"%[there,next] if won else "are out against "+there,t.name],x)
		# The way there is in the news. Mail comes for the last four and for the end.
		if member and (not won or next in ["the semi-finals","the final"]): c.Inbox.send(c,"young %s %d"%[t.key,t.done],"Through to %s"%next if won else "Out of the "+t.name,"%s %d–%d %s%s. %s"%[us,scored,conceded,there,how,"The next match is on its way." if won else "Heads up. There is always another tournament."],link)
	elif line.appeared and (line.goals > 0 or line.played):
		x.d = "%s of %s, rated %.1f."%["%d goal%s"%[line.goals,"" if line.goals == 1 else "s"] if line.goals else "A match without a goal",p.name,line.rating]
		News.file(c,tale+"_match","%s %d–%d %s in the %s."%[us,scored,conceded,there,t.name],x)

# ---- from one phase to the next ----

static func _qualified(c, t: Dictionary) -> void:
	var field: Array = t.safe.duplicate()
	for g in t.days[0]: field.append(g[4])
	var rng := Tour._dice(c,[t.key,season_of(c,t),"groups"])
	t.finalists = field.duplicate()
	_seat(c,t,_nations().by_rank(c,field) if senior(t) else _ranked(c,field,t.age,rng,.5) if t.nations else field,t.count,rng)
	var me := mine(c,t)
	if c.mode == "player" and me in field:
		var rivals: Array = t.groups.filter(func(g): return me in g)[0].filter(func(n): return n != me)
		if role(c,t)["in"]: c.Inbox.send(c,"young group "+t.key,"Your group at the "+t.name,"You will meet %s.%s"%[_list(rivals.map(func(n): return club(c,n)))," The first match is in round %d."%t.weeks[t.done] if t.weeks[t.done] <= t.get("length",99) else ""],"Nations" if senior(t) else "Youth")

static func _list(names: Array) -> String:
	return "".join(names) if names.size() < 2 else ", ".join(names.slice(0,-1))+" and "+str(names.back())

static func _phase_over(c, t: Dictionary) -> void:
	var me := mine(c,t)
	if senior(t):
		_nations().phase_over(c,t)
		return
	if t.format.is_empty():
		var rows := table(t)
		t.winner = rows[0].club
		_finish(c,t)
		return
	var field := []
	if t.groups.is_empty():
		# First against the tenth youth champion, second against the ninth, and so on.
		var rows := table(t).map(func(r): return r.club)
		var rng := Tour._dice(c,[t.key,season_of(c,t),"knockout"])
		var weak: Array = rows.slice(16,22)+t.path
		t.clubs = t.clubs+t.path
		Tour._shuffle(weak,rng)
		var strong := rows.slice(0,16)
		Tour._shuffle(strong,rng)
		for i in 16: field.append_array([strong[i],weak[i]])
	else:
		var firsts := []
		var seconds := []
		for g in t.groups.size():
			var rows := table(t,g)
			firsts.append(rows[0].club)
			seconds.append(rows[1].club)
		for half in 2:
			for g in range(half,t.groups.size(),2): field.append_array([firsts[g],seconds[g^1]])
	_next(c,t,field)
	if c.mode == "player" and me in t.clubs and me != "":
		var on := me in field
		var us := team(c,t,me)
		if me in t.get("path",[]) or role(c,t).why == "Not in the competition" or not concerns(c,t): return
		preload("res://career/newsroom.gd").file(c,"youth_next" if on else "youth_out","%s %s"%[us,"reach the knockout rounds of the %s."%t.name if on else "are out of the %s after the first phase."%t.name],
			{"c":club(c,me),"t":t.name,"u":us,"n":t.age,"d":"The knockout rounds begin in round %d."%t.weeks[t.done] if on else "The points were not enough.","young":true})
		c.Inbox.send(c,"young phase "+t.key,"Through to the knockout rounds" if on else "Out after the first phase","%s: %s"%[t.name,"your next opponent is %s in round %d."%[upcoming_name(c,t),t.weeks[t.done]] if on else "%s did not get far enough this time."%us],"Youth")

static func upcoming_name(c, t: Dictionary) -> String:
	var next := upcoming(c,t)
	return club(c,next.other) if next.get("other","") != "" else "still open"

static func _next(c, t: Dictionary, clubs: Array) -> void:
	var number: int = t.rounds.size()
	var ties := []
	var field := clubs.duplicate()
	if t.shuffle: Tour._shuffle(field,Tour._dice(c,[t.key,season_of(c,t),"round",number]))
	for i in field.size()/2: ties.append({"a":field[i*2],"b":field[i*2+1],"legs":[],"win":""})
	t.rounds.append({"name":t.format[number][0],"legs":1,"rest":[],"ties":ties})

static func _close(c, t: Dictionary) -> void:
	var now: Dictionary = t.rounds.back()
	var through: Array = now.rest+now.ties.map(func(tie): return tie.win)
	if through.size() > 1 and t.rounds.size() < t.format.size():
		_next(c,t,through)
		return
	if senior(t):
		_nations().closed(c,t,through)
		return
	t.winner = through[0]
	_finish(c,t)

## The last whistle: places for the next World Cup, the best scorer, the news.
static func _finish(c, t: Dictionary) -> void:
	var News = preload("res://career/newsroom.gd")
	var me := mine(c,t)
	if t.nations:
		var order := [t.winner]
		for r in range(t.rounds.size()-1,-1,-1):
			for tie in t.rounds[r].ties: for name in [tie.a,tie.b]: if name not in order: order.append(name)
		var rest := []
		for g in t.groups.size(): for row in table(t,g): if row.club not in order: rest.append(row)
		rest.sort_custom(func(a,b): return a.pts > b.pts if a.pts != b.pts else a.gd > b.gd)
		t.order = order+rest.map(func(row): return row.club)
	var p: Dictionary = c.squad()[9]
	if senior(t): _nations().prizes(c,t)
	var top := scorers(t,1)
	if not top.is_empty() and c.mode == "player" and top[0][0] == p.id and top[0][3] > 1:
		t.boot = true
		c.Pathway.milestone(c,"Top scorer   •   "+t.name)
		c.Inbox.send(c,"young boot "+t.key,"Top scorer of the "+t.name,"%d goals. Nobody scored more."%top[0][3],"Nations" if senior(t) else "Youth")
	if t.key == "Under-21 League":
		if t.winner == me and me != "": News.file(c,"youth_title","%s U21 win the Under-21 League."%club(c,me),{"c":club(c,me),"t":t.name,"u":team(c,t,me),"n":21,"young":true})
		return
	if t.winner == me: return
	var final: Dictionary = t.rounds.back().ties[0]
	var beaten: String = final.b if final.a == t.winner else final.a
	if t.key in ["Youth Cup","Riviera Youth Cup"] and me not in t.clubs: return
	var x := {"c":club(c,t.winner),"o":club(c,beaten),"t":t.name,"u":team(c,t,t.winner),"n":t.age,"young":true}
	if senior(t):
		x.erase("young")
		x.erase("n")
	if not top.is_empty():
		x.p = top[0][1]
		x.who = top[0][0]
		x.d = "%s was the best scorer with %d goals."%[top[0][1],top[0][3]]
	News.file(c,"nation_world" if senior(t) else "youth_world","%s win the %s."%[x.u,t.name],x)

static func _announce(c, now: Dictionary) -> void:
	if c.mode != "player": return
	for t in now.values():
		var me := mine(c,t)
		if me == "" or me not in t.clubs or t.key == "Under-21 League": continue
		var state := role(c,t)
		# Only those who may take part hear about it. The rest finds it on the youth page.
		if c.squad()[9].age > t.age or not state["in"] and not t.nations and not preload("res://career/academy.gd").active(c): continue
		var next := upcoming(c,t)
		if next.is_empty(): continue
		var rivals := []
		for d in range(t.pre,t.days.size()): for g in t.days[d]: if me in [g[0],g[1]]: rivals.append(club(c,g[1] if g[0] == me else g[0]))
		var against := "First you play %s in a qualifying play-off in round %d."%[club(c,next.other),next.week] if t.pre > 0 and next.other != "" else "You are already at the finals. The groups are drawn after the play-offs." if t.pre > 0 else "You will meet %s. It starts in round %d."%[_list(rivals),next.week] if rivals.size() else "It starts against %s in round %d."%[club(c,next.other),next.week] if next.other != "" else "It starts in round %d."%next.week
		if t.nations:
			if state["in"]:
				c.Inbox.send(c,"young "+t.key,"Called up by %s U%d"%[me,t.age],"%s. %s"%[t.name,against],"Youth")
				preload("res://career/newsroom.gd").file(c,"youth_call","%s is in the squad of %s U%d."%[c.squad()[9].name,me,t.age],{"p":c.squad()[9].name,"who":c.squad()[9].id,"c":me,"t":t.name,"n":t.age,"u":"%s U%d"%[me,t.age],"d":against,"young":true})
			elif t.age <= 18 or t.age == 21 and c.squad()[9].age > 18: c.Inbox.send(c,"young "+t.key,"%s U%d: you are on the list"%[me,t.age],"%s. %s."%[t.name,state.why],"Youth")
		else: c.Inbox.send(c,"young "+t.key,t.name+": the draw",against,"Youth")

## Past seasons keep the winner, the last rounds, the best scorers and the
## player's own matches.
static func _file(t: Dictionary) -> void:
	if t.has("top"): return
	t.top = scorers(t,5)
	t.scorers = {}
	if not t.lines.is_empty() and (not t.groups.is_empty() or t.key == "Under-21 League"): t.standing = [table(t)] if t.groups.is_empty() else range(t.groups.size()).map(func(g): return table(t,g))
	t.days = []
	t.rounds = t.rounds.slice(maxi(0,t.rounds.size()-3))
	for field in ["path","safe","finalists"]: t.erase(field)

# ---- records ----

## The player's youth matches, newest first.
static func record(c, adults := false) -> Array:
	var out := []
	var all: Dictionary = c.legacy.get("nations" if adults else "youth",{})
	for season in all:
		for t in all[season].values(): out.append_array(t.lines.filter(func(l): return l.appeared or l.nations))
	out.sort_custom(func(a,b): return a.season > b.season if a.season != b.season else a.week > b.week)
	return out

## Youth trophies for the cabinet, in the shape of Tour.honours.
static func p_id(c) -> int: return c.squad()[9].id

## With `adults` true or false only those of senior or of youth teams.
static func honours(c, adults = null) -> Array:
	if adults == null: return honours(c,true)+honours(c,false)
	var out := []
	var all: Dictionary = c.legacy.get("nations" if adults else "youth",{})
	for season in all:
		for t in all[season].values():
			if c.mode == "player":
				var goals: int = t.lines.reduce(func(sum,l): return sum+l.goals,0)
				for line in t.lines:
					if line.title: out.append({"name":t.name,"kind":"World Cup" if t.key.contains("World Cup") else "nations" if t.nations else "youth","season":season,"club":line.club,"note":"%d–%d against %s%s"%[line.gf,line.ga,line.opponent," on penalties" if line.has("kicks") else ""],"goals":goals})
				if t.key == "Under-21 League" and t.winner == mine(c,t) and t.lines.filter(func(l): return l.appeared).size() >= 5: out.append({"name":t.name,"kind":"youth","season":season,"club":club(c,t.winner),"note":"%d matches"%t.lines.filter(func(l): return l.appeared).size(),"goals":goals})
				if t.get("ball",{}).get("id",0) == p_id(c): out.append({"name":"Best player, "+t.name,"kind":"award","season":season,"club":t.ball.club,"note":"%d goals"%goals,"goals":goals})
				if t.get("boot",false): out.append({"name":"Top scorer, "+t.name,"kind":"boot","season":season,"club":t.lines[-1].club if t.lines.size() else "","note":"%d goals"%goals,"goals":goals})
			elif not t.nations and t.winner != "" and t.winner == Tour.own(c): out.append({"name":t.name,"kind":"youth","season":season,"club":club(c,t.winner),"note":"U%d"%t.age})
	for year in c.legacy.get("talents",{}) if not adults else {}:
		var rows: Array = c.legacy.talents[year]
		if c.mode == "player" and not rows.is_empty() and rows[0].id == c.squad()[9].id: out.append({"name":"World Talent of the Year","kind":"award","season":year,"club":rows[0].club,"note":"Best player under 22","goals":0})
	return out

# ---- talents ----

## The best players under 22 in the world, by what they can do now, what they may
## become and what they have done this season.
static func talents(c, count := 20) -> Array:
	var out := []
	for state in [c]+c.world.values():
		var now: Dictionary = state.legacy.get("current",{})
		var names: Array = c.Universe.groups[state.league_id]
		for n in state.rosters.size():
			for p in state.rosters[n]:
				if p.age > 21: continue
				var mine_here: bool = state is Object and n == c.club_id and p.number == 10 and c.mode == "player" and p.id == c.squad()[9].id
				var level: float = c.skill if mine_here else float(p.rating)
				if level < 62 and not mine_here: continue
				var row: Dictionary = now.get(p.id,{})
				var hope: float = clampf(p.potential-level,0,18 if p.has("uid") or mine_here else 9)
				var worth: float = level+hope*.32+(21-p.age)*.55+minf(12,row.get("goals",0)+row.get("assists",0)*.7)*.28
				if mine_here:
					for t in edition(c).values(): for l in t.lines: worth += (l.goals*.10+l.assists*.06)*float(l.appeared)
				out.append({"id":p.id,"name":p.name,"club":names[n],"nation":p.nation,"age":p.age,"position":p.position,"rating":roundi(level),"potential":roundi(level+hope),"goals":row.get("goals",0),"assists":row.get("assists",0),"worth":worth})
	out.sort_custom(func(a,b): return a.worth > b.worth if a.worth != b.worth else a.id < b.id)
	for i in out.size(): out[i].place = i+1
	var top := out.slice(0,count)
	var own_row := out.filter(func(r): return c.mode == "player" and r.id == c.squad()[9].id)
	if own_row.size() and own_row[0].place > count: top.append(own_row[0])
	return top

## The prize at the end of a season, before everybody gets a year older.
static func season_over(c) -> void:
	if c.background or c.legacy.is_empty(): return
	var rows := talents(c,10).slice(0,10)
	if rows.is_empty(): return
	var store: Dictionary = c.legacy.get_or_add("talents",{})
	store[c.season] = rows.slice(0,3)
	var top: Dictionary = rows[0]
	preload("res://career/newsroom.gd").file(c,"talent","%s of %s is the World Talent of the Year."%[top.name,top.club],{"p":top.name,"who":top.id,"c":top.club,"n":top.age,"d":"Behind come %s and %s."%[rows[1].name,rows[2].name] if rows.size() > 2 else ""})
	if c.mode != "player": return
	var spot := rows.find_custom(func(r): return r.id == c.squad()[9].id)+1
	if spot == 1:
		c.Pathway.milestone(c,"World Talent of the Year")
		c.Inbox.send(c,"talent","World Talent of the Year","Nobody under 22 is better than you. The prize will stand in your cabinet.","Youth")
	elif spot > 1: c.Inbox.send(c,"talent","Talent ranking: %s in the world"%Tour._nth(spot),"%s of %s wins the prize this season. You are close."%[top.name,top.club],"Youth")

# ---- the academy writes ----

## Mail of the academy coach while the player is in the academy.
static func letters(c) -> void:
	var Academy = preload("res://career/academy.gd")
	if c.background or not Academy.active(c): return
	var r = Academy.record(c)
	var p: Dictionary = c.squad()[9]
	var told: Dictionary = r.get_or_add("letters",{})
	var once := func(key: String, head: String, body: String) -> void:
		if told.has(key): return
		told[key] = c.week
		c.Inbox.send(c,"academy "+key,head,body,"Youth")
	once.call("welcome","Welcome to the academy","Six matches, 12 merit and 45 trust open the door to the first team. So does a goal in your trial.")
	if Academy.trial_available(c): once.call("trial%d"%c.season,"A trial with the first team","You have earned it. Score or set up a goal against the first team and they will offer you a contract.")
	if Academy.ready(c): once.call("ready%d"%c.season,"There is a contract on my desk","The club offers you a first team contract. You find it on the academy page. Take your time.")
	if c.week%6 == 0:
		var rows: Array = r.history.filter(func(g): return g.season == c.season and g.fit)
		var goals: int = rows.reduce(func(sum,g): return sum+g.goals,0)
		var made: int = rows.reduce(func(sum,g): return sum+g.assists,0)
		var spot: int = Academy.standings(c,c.season).find_custom(func(row): return row.name == c.club)+1
		var word := "Keep going like this." if goals+made >= rows.size()*.5 else "Be braver in front of goal." if p.position in ["ST","LW","RW","AM"] else "Solid. Ask for the ball more often."
		c.Inbox.send(c,"report","Academy report, round %d"%c.week,"%d matches, %d goals, %d assists. The U18s are %s in the league. %s"%[rows.size(),goals,made,Tour._nth(spot),word],"Youth")
