extends RefCounted
## The last match. After the last season a club gives its player a farewell: old
## clubs, a team of the world or the own country come, guests join in, and after
## 85 minutes the board goes up. The match counts for nothing but itself.
##
## In the story of the player: `testimonial` is the plan, `farewell` what came of it.
## In the legacy: `house` holds shirt numbers and stands that a club has given away.

const Story = preload("res://career/story.gd")
const Newsroom = preload("res://career/newsroom.gd")
const Tour = preload("res://career/tournaments.gd")
const Grounds = preload("res://world/grounds.gd")
const LEAVE := 85	# minute in which the board goes up
const CAUSES := {"hospital":["A children's hospital","heart"],"academy":["The academy of the club","cap"],"streets":["Pitches where there are none","ball"],"family":["Your own pocket","star"]}
const GIFTS := [["A framed shirt","The shirt of the last match, framed, with a name on brass."],["Your number","Nobody at the club will wear the number again."],["A stand with your name","The number is yours for good, and a stand carries your name."]]
const STEPS := [70.0,130.0]	# merit for the number and for the stand
static var words := {}

static func _load() -> void:
	if words.is_empty(): words = JSON.parse_string(FileAccess.get_file_as_string("res://data/farewell.json"))

## The last season is over and the farewell is still to come.
static func due(c) -> bool:
	return Story.active(c) and Story.of(c).has("goodbye") and not Story.of(c).has("farewell") and not Story.of(c).get("no_match",false)

static func done(c) -> Dictionary: return Story.of(c).get("farewell",{}) if Story.active(c) else {}

# ---- clubs and squads ----

## A club by its place among all clubs of the game, with its squad.
static func side(c, id: int) -> Array:
	var league: int = c.Universe.locate(id)
	for state in [c]+c.world.values():
		if state.league_id == league: return state.rosters[id-c.Universe.offsets[league]]
	return []

static func called(c, id: int) -> String:
	var league: int = c.Universe.locate(id)
	return c.Universe.groups[league][id-c.Universe.offsets[league]]

## The club of the last season gives the farewell, wherever the contract has gone since.
static func host(c) -> int:
	var name: String = Story.of(c).get("goodbye_club",c.season_log.back().club if c.season_log.size() else c.club)
	var id: int = Newsroom.locate(c,name)
	return id if id >= 0 and side(c,id).size() > 10 else c.kit_id(c.club_id)

## Clubs of the career in order, without the host.
static func former(c) -> Array:
	var out := []
	for row in Story.summary(c).clubs:
		var id: int = Newsroom.locate(c,row.club)
		if id >= 0 and id != host(c) and id not in out and side(c,id).size() > 10: out.append(id)
	return out

## Who can be on the other side: kind, name and note.
static func opponents(c) -> Array:
	var out := [{"kind":"world","name":"World XI","note":"The best of today, from everywhere"}]
	for id in former(c).slice(-3): out.append({"kind":"club","id":id,"name":called(c,id),"note":"You have worn this shirt"})
	var p: Dictionary = c.squad()[9]
	if p.get("caps",0) > 0 and preload("res://career/youth.gd").region(p.nation) != "": out.append({"kind":"nation","name":p.nation,"note":"%d caps with them"%p.caps})
	var dream: int = c.Universe.keys.find(Story.dream(c))
	if dream >= 0 and dream != host(c) and dream not in former(c) and side(c,dream).size() > 10: out.append({"kind":"club","id":dream,"name":called(c,dream),"note":"The club you always dreamed of"})
	if out.size() < 3:
		# The strongest other club of the league is always happy to come.
		var best := -1
		var league: int = c.Universe.locate(host(c))
		for n in c.Universe.groups[league].size():
			var id: int = c.Universe.offsets[league]+n
			if id != host(c) and side(c,id).size() > 10 and out.all(func(o): return o.get("id",-1) != id) and (best < 0 or _level(side(c,id)) > _level(side(c,best))): best = id
		if best >= 0: out.append({"kind":"club","id":best,"name":called(c,best),"note":"The strongest neighbours in the league"})
	return out

static func _level(list: Array) -> float: return list.slice(0,11).reduce(func(sum,p): return sum+p.rating,0.0)

static func grounds(c) -> Array:
	var out := []
	for id in [host(c)]+former(c):
		out.append({"key":c.Universe.keys[id],"id":id,"name":Grounds.profile(c.Universe.keys[id],called(c,id)).name,"note":"Home of "+called(c,id)})
	return out

## The best for every place, from all clubs that are not on the pitch already.
static func world(c, without: Array) -> Array:
	var best := []
	for i in 11: best.append({})
	var cover: Dictionary = preload("res://career/registrations.gd").COVER
	var pool := []
	for state in [c]+c.world.values():
		for squad in state.rosters: for p in squad: if p.rating >= 78 and p.id != 10 and p.id not in without and not p.has("hurt"): pool.append(p)
	if pool.size() < 40:
		pool.clear()
		for state in [c]+c.world.values():
			for squad in state.rosters: for p in squad.slice(0,11): if p.id != 10 and p.id not in without: pool.append(p)
	pool.sort_custom(func(a,b): return a.rating > b.rating if a.rating != b.rating else a.id < b.id)
	var taken := {}
	for wide in 2:
		for p in pool:
			if taken.has(p.id): continue
			for i in 11:
				if best[i].is_empty() and (p.position == c.ROLES[i] or wide and p.position in cover.get(c.ROLES[i],[]) and (p.position == "GK") == (i == 0)):
					best[i] = p
					taken[p.id] = true
					break
	return best

# ---- guests ----

## People who would come: friend, teacher and student play with you, the rival against
## you, and somebody from every old club.
static func people(c) -> Array:
	var s := Story.of(c)
	var out := []
	var own := []
	for who in ["friend","mentor","kid","rival"]:
		var id: int = s.rival.id if who == "rival" and s.has("rival") else s.get(who,-1) if who != "rival" else -1
		var p: Dictionary = Newsroom.person(c,id) if id >= 0 else {}
		if p.is_empty() or p.id in own or p.id == 10: continue
		own.append(p.id)
		out.append({"id":p.id,"name":p.name,"player":p,"who":{"friend":"Your friend","mentor":"Your mentor","kid":"Your student","rival":"Your great rival"}[who],"with":who != "rival"})
	for club in former(c).slice(-3):
		var list := side(c,club).filter(func(q): return q.id not in own and q.id != 10 and q.position != "GK")
		if list.is_empty(): continue
		list.sort_custom(func(a,b): return a.age*2+a.rating > b.age*2+b.rating)
		own.append(list[0].id)
		out.append({"id":list[0].id,"name":list[0].name,"player":list[0],"who":"From "+called(c,club),"with":true})
	return out.slice(0,6)

# ---- the plan ----

static func plan(c) -> Dictionary:
	var s := Story.of(c)
	if not s.get("testimonial") is Dictionary or s.testimonial.get("season",0) != s.get("goodbye",0):
		s.testimonial = {"season":s.get("goodbye",0),"against":0,"ground":0,"shirt":0,"cause":"hospital","away":[]}
	var t: Dictionary = s.testimonial
	t.against = posmod(t.against,opponents(c).size())
	t.ground = posmod(t.ground,grounds(c).size())
	return t

## Season in which the player first wore the shirt of the host.
static func first_year(c) -> int:
	for row in Story.summary(c).clubs: if Newsroom.locate(c,row.club) == host(c): return maxi(1,row["from"])
	return c.season

static func fixture(c) -> Dictionary:
	var t := plan(c)
	var other: Dictionary = opponents(c)[t.against]
	var ground: Dictionary = grounds(c)[t.ground]
	return {"farewell":true,"key":"Farewell match","home_id":host(c),"home":called(c,host(c)),"opponent":other.name,"kind":other.kind,"id":other.get("id",host(c)),
		"away":false,"decider":false,"cup":false,"ground":ground.key if ground.id != host(c) else "","shirt":first_year(c) if t.shirt == 1 else c.season}

static func _replace(list: Array, guest: Dictionary, held: Array) -> void:
	if list.any(func(p): return p.id == guest.id):
		held.append(guest.id)
		return
	var pick := -1
	for round in 2:
		for i in range(1,11):
			if i == 9 and held.has(10) or list[i].id in held: continue
			if round == 0 and list[i].position != guest.position: continue
			if pick < 0 or list[i].rating < list[pick].rating: pick = i
		if pick >= 0: break
	if pick >= 0:
		list[pick] = guest
		held.append(guest.id)

## Both elevens. The created player is always number nine in the list of the first.
static func sides(c, f: Dictionary) -> Array:
	var pro: Dictionary = c.squad()[9]
	var own: Array = side(c,f.home_id).filter(func(p): return p.id != 10 and not p.has("hurt"))
	var first := []
	for i in 11:
		var role: String = c.ROLES[i]
		var at := own.find_custom(func(p): return p.position == role)
		if at < 0: at = own.find_custom(func(p): return p.position in preload("res://career/registrations.gd").COVER.get(role,[]) and (p.position == "GK") == (i == 0))
		if at < 0: at = own.find_custom(func(p): return p.position != "GK")
		first.append(own.pop_at(maxi(0,at)) if own.size() else side(c,f.home_id)[i])
	c.Keeper.seat(c,first)
	first[9] = pro
	var guests := people(c).filter(func(g): return g.id not in plan(c).away)
	var held := [10,pro.id]
	for g in guests: if g["with"]: _replace(first,g.player,held)
	var names := first.map(func(p): return p.id)
	var second := []
	match f.kind:
		"world": second = world(c,names)
		"nation": second = preload("res://career/nations.gd").eleven(c,f.opponent).duplicate()
		_:
			second = side(c,f.id).filter(func(p): return p.id not in names and p.id != 10).slice(0,11)
			var keeper := second.find_custom(func(p): return p.position == "GK")
			if keeper > 0: second.push_front(second.pop_at(keeper))
	for i in range(second.size(),11): second.append(side(c,f.id)[i])
	for i in 11: if second[i].is_empty() or second[i].id in names: second[i] = _spare(c,f,names+second.map(func(p): return p.get("id",-1)),i)
	var other := []
	for g in guests: if not g["with"]: _replace(second,g.player,other)
	var out := (first+second).duplicate(true)
	for p in out:
		p.fitness = 100
		if p.id != pro.id: p.erase("shirt")
	return out

static func _spare(c, f: Dictionary, taken: Array, slot: int) -> Dictionary:
	for state in [c]+c.world.values():
		for squad in state.rosters: for p in squad: if p.id not in taken and p.id != 10 and (p.position == "GK") == (slot == 0): return p
	return side(c,f.id)[slot]

# ---- what it was worth to the club ----

## Years, goals and titles with the host, and how much the supporters like him.
static func merit(c) -> float:
	var name := called(c,host(c))
	var years := 0
	var sum := 0.0
	for y in c.season_log:
		if y.club != name: continue
		years += 1
		sum += 7.0+y.goals*.40+y.assists*.30+(int(y.get("clean",0))*.40 if c.Keeper.mine(c) else 0.0)
	for h in Tour.honours(c): if h.get("club","") == name: sum += 16.0
	return sum+minf(years,6)*2.0+c.Life.of(c).fans*.20

## 0 a framed shirt, 1 the number, 2 a stand.
static func gift(c) -> int: return STEPS.filter(func(need): return merit(c) >= need).size()

static func surname_of(c) -> String: return preload("res://career/feed.gd").surname(c.squad()[9].name).to_upper()

static func number(c) -> int: return int(c.squad()[9].get("shirt",c.squad()[9].number))

static func house(c) -> Dictionary:
	var l: Dictionary = c.Legacy.ready(c)
	if not l.get("house") is Dictionary: l.house = {"numbers":{},"stands":{}}
	return l.house

## Numbers nobody wears at a club any more.
static func resting(c, id: int) -> Array:
	var l = c.legacy.get("house")
	return l.numbers.get(c.Universe.keys[id],[]) if l is Dictionary else []

static func stand(c, id: int) -> String:
	var l = c.legacy.get("house")
	return l.stands.get(c.Universe.keys[id],"") if l is Dictionary else ""

# ---- the speech ----

static func facts(c) -> Dictionary:
	var sum := Story.summary(c)
	var s := Story.of(c)
	var p: Dictionary = c.squad()[9]
	var many := func(n: int, word: String) -> String: return "%d %s%s"%[n,word,"" if n == 1 else "s"]
	var titles: int = sum.cups.values().reduce(func(x,y): return x+y,0)
	var start: int = sum.clubs[0]["from"] if sum.clubs.size() else c.season
	return {"host":called(c,host(c)),"first":sum.clubs[0].club if sum.clubs.size() else called(c,host(c)),"matches":many.call(sum.apps,"match").replace("matchs","matches"),"goals":many.call(sum.goals,"goal"),
		"saves":many.call(int(p.get("keeping",{}).get("all",{}).get("saves",0)),"save"),"clean":many.call(int(p.get("keeping",{}).get("all",{}).get("clean",0)),"match").replace("matchs","matches"),
		"titles":many.call(titles,"title") if titles else "a few medals","seasons":many.call(maxi(1,s.get("goodbye",c.season)-start+1),"season"),"number":str(number(c)),"relative":s.relative,"her":s.relative.to_lower(),
		"friend":Story.name_of(c,"friend"),"mentor":Story.name_of(c,"mentor"),"kid":Story.name_of(c,"kid"),"rival":Story.name_of(c,"rival"),"clubs":many.call(sum.clubs.size(),"club")}

static func thanks() -> Dictionary:
	_load()
	return words.thanks

static func _fits(c, line: Dictionary) -> bool:
	var s := Story.of(c)
	for need in line.get("if","").split(" ",false):
		match need:
			"friend","mentor","kid","rival": if not s.has(need): return false
			"clubs": if Story.summary(c).clubs.size() < 2: return false
			"home": if Story.summary(c).clubs.size() > 1: return false
			"goals": if Story.summary(c).goals < 40: return false
			"few": if Story.summary(c).goals >= 40: return false
			"hands": if not c.Keeper.mine(c) or int(c.Keeper.book(c).all.get("saves",0)) < 20: return false
			"field": if c.Keeper.mine(c): return false
	return true

## Four or five sentences: the start, whom it is for, and the last words.
static func speech(c, id: String, last: int) -> Array:
	_load()
	var known := facts(c)
	var rng := Tour._dice(c,["speech",id,c.squad()[9].name])
	var out := []
	for part in words.open+words.thanks[id].lines+[words.last[last].lines]:
		var able: Array = part.filter(func(l): return _fits(c,l))
		if able.is_empty(): continue
		var line: String = able[rng.randi()%able.size()].say
		for key in known: line = line.replace("{%s}"%key,known[key])
		out.append(line)
	return out

# ---- afterwards ----

static func raised(crowd: int, cause: String) -> int: return snappedi(crowd*(31 if cause != "family" else 24),1000)

## Books the match. `line` is the match line of the created player.
static func book(c, f: Dictionary, home: int, away: int, line: Dictionary, crowd: int, said := "fans") -> Dictionary:
	var s := Story.of(c)
	if s.has("farewell"): return s.farewell
	var t := plan(c)
	var level := gift(c)
	var name: String = c.squad()[9].name
	var host_name: String = f.home
	var out := {"season":c.season,"club":host_name,"against":f.opponent,"score":[home,away],"goals":int(line.get("goals",0)),"assists":int(line.get("assists",0)),"crowd":crowd,"cause":t.cause,"raised":raised(crowd,t.cause),"gift":level,"number":number(c),"said":said,
		"ground":grounds(c)[t.ground].name,"guests":people(c).filter(func(g): return g.id not in t.away).map(func(g): return g.name)}
	s.farewell = out
	var key: String = c.Universe.keys[host(c)]
	if level >= 1:
		var numbers: Dictionary = house(c).numbers
		if not numbers.has(key): numbers[key] = []
		if out.number not in numbers[key]: numbers[key].append(out.number)
	if level >= 2: house(c).stands[key] = surname_of(c)+" STAND"
	if t.cause == "family": c.earnings += out.raised
	c.Life.shift(c,{"fans":12.0 if t.cause != "family" else 6.0,"mates":8.0 if said == "mates" else 4.0,"press":6.0 if t.cause != "family" else -2.0},"The farewell match")
	c.Pathway.milestone(c,"Farewell match, %d–%d against %s"%[home,away,f.opponent])
	if level >= 1: c.Pathway.milestone(c,"%s: %s"%[host_name,GIFTS[level][0].to_lower()])
	Newsroom.file(c,"farewell_match","%s says goodbye in front of %d people."%[name,crowd],{"p":name,"who":c.squad()[9].id,"c":host_name,"o":f.opponent,"s":"%d–%d"%[home,away],"n":out.number,"g":out.ground,"k":_thousands(crowd)})
	c._save()
	return out

static func _thousands(n: int) -> String:
	var out := str(n)
	for i in range(out.length()-3,0,-3): out = out.insert(i,",")
	return out

## No match, only a handshake.
static func quiet(c) -> void:
	Story.of(c).no_match = true
	c._save()

# ---- the last home match of the last season ----

static func last_home(c) -> bool:
	if not Story.leaving(c) or c.Contract.unattached(c) or c.fixtures()[0][0] != c.club_id: return false
	for w in range(c.week+1,c.rounds()+1): if c.fixtures(w)[0][0] == c.club_id: return false
	return true
