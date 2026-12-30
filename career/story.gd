extends RefCounted
## The story of a player: the people around them, moments that ask for a decision,
## ambitions and a dream club, what they are worth, and the farewell. Kept in
## `story` on the player. Scenes are in data/moments.json. Real players do things in
## them, but they never say anything in quotation marks.

const Tour = preload("res://career/tournaments.gd")
const Skills = preload("res://career/skills.gd")
const Hall = preload("res://career/hall.gd")
const RELATIVES := ["Your sister","Your brother","Your mother","Your father","Your grandmother","Your uncle"]
const FAME := ["Unknown","Local talent","Name to remember","Known in the league","Established player","International name","Star of the continent","World class","Global superstar","Legend of the game"]
# id: text, aim, what is counted
const AMBITIONS := {
	"goals50":["Score 50 league goals",50],"goals100":["Score 100 league goals",100],"goals200":["Score 200 league goals",200],"goals300":["Score 300 league goals",300],
	"assists50":["50 league assists",50],"assists100":["100 league assists",100],"clean50":["Keep 50 clean sheets with your team",50],
	"clean100":["100 league clean sheets",100],"clean200":["200 league clean sheets",200],"pens10":["Save ten penalties",10],"saves500":["Make 500 saves",500],"glove":["Win a prize for goalkeepers",1],
	"title":["Win a league title",1],"title5":["Win five league titles",5],"cup":["Win a national cup",1],"europe":["Win the greatest cup of your continent",1],
	"boot":["Be the top scorer of a league",1],"best":["Be the player of the season",1],"ballon":["Win the Ballon d'Or",1],"cap":["Play for your country",1],"caps50":["Play 50 times for your country",50],
	"caps100":["Play 100 times for your country",100],"nation":["Win a tournament with your country",1],"captain":["Lead your club out as captain",1],"loyal":["Stay eight seasons at one club",8],
	"abroad":["Play in three different leagues",3],"ninety":["Reach an overall of 90",90],"worth":["Be worth £20 million",20],"hall":["Reach the first 100 of the hall of fame",1],"dream":["Play for your dream club",1]}
const SLOTS := 3
const BOND := {"friend":"Friend","mentor":"Mentor","kid":"Your student","agent":"Agent","family":"Family"}

static var book := []

static func _load() -> void:
	if book.is_empty(): book = JSON.parse_string(FileAccess.get_file_as_string("res://data/moments.json")).moments

static func active(c) -> bool: return c.mode == "player" and not c.background

static func of(c) -> Dictionary:
	var p: Dictionary = c.squad()[9]
	if not p.get("story") is Dictionary or not p.story.has_all(["bonds","used","goals","done","worth"]):
		var rng := Tour._dice(c,["story",p.name])
		var Youth = preload("res://career/youth.gd")
		var first: String = Youth.name_of(null,p.nation,rng).get_slice(" ",0)
		p.story = {"bonds":{"agent":50.0,"family":65.0},"agent":Youth.name_of(null,["England","Netherlands","Portugal","Italy","Spain","Germany"][rng.randi()%6],rng),
			"relative":RELATIVES[rng.randi()%RELATIVES.size()],"family":first,"nation":p.nation,"used":[],"goals":[],"done":[],"dream":"","worth":[],"leagues":[c.competition_key],"duels":[],"quiet":0}
	# Name and country can still change until the first match.
	if p.story.get("nation",p.nation) != p.nation and c.history.is_empty(): p.story.merge({"family":preload("res://career/youth.gd").name_of(null,p.nation,Tour._dice(c,["family",p.nation])).get_slice(" ",0),"nation":p.nation},true)
	return p.story

# ---- the people ----

static func _mates(c) -> Array:
	return c.squad().filter(func(q): return q.id != c.squad()[9].id)

static func _by_id(c, id: int) -> Dictionary:
	var at: int = c.squad().find_custom(func(q): return q.id == id)
	return c.squad()[at] if at >= 0 else {}

## Looks after friend, teacher, student and the great rival. People leave clubs.
static func gather(c) -> void:
	var s := of(c)
	var p: Dictionary = c.squad()[9]
	if c.Contract.unattached(c): return
	if preload("res://career/academy.gd").active(c):
		# The first team is another world.
		for who in ["friend","mentor","kid","rival"]:
			s.erase(who)
			s.bonds.erase(who)
		return
	var mates := _mates(c)
	var taken := [s.get("friend",-1),s.get("mentor",-1),s.get("kid",-1),c.squad()[c.match_plan().reserve].id]
	var pick := func(role: String, fits: Callable, value: Callable):
		if s.has(role) and not _by_id(c,s[role]).is_empty() and fits.call(_by_id(c,s[role]),true): return
		var pool := mates.filter(func(q): return fits.call(q,false) and q.id not in taken)
		var before: int = s.get(role,-1)
		s.erase(role)
		s.bonds.erase(role)
		if pool.is_empty(): return
		pool.sort_custom(func(a,b): return value.call(a) > value.call(b))
		s[role] = pool[0].id
		taken.append(pool[0].id)
		s.bonds[role] = 40.0
		if before >= 0 or role != "friend": c.Inbox.send(c,"people "+role,"%s: %s"%[{"friend":"Somebody to talk to","mentor":"An older hand","kid":"Somebody looks up to you"}[role],pool[0].name],{"friend":"You sit next to each other in the dressing room now, and it fits.","mentor":"%d years old, and willing to pass something on."%pool[0].age,"kid":"%d years old, and always the last to leave when you stay longer."%pool[0].age}[role],"Story")
	pick.call("friend",func(_q,_now): return true,func(q): return -absi(q.age-p.age)*2.0+(4.0 if q.get("nation","") == p.nation else 0.0)+(3.0 if q.number <= 11 else 0.0)+(absi(hash([q.id,p.name]))%50)*.1)
	if p.age < 29: pick.call("mentor",func(q,now): return q.age >= (28 if now else 30) and q.age >= p.age+4,func(q): return q.age*.5+q.rating*.4)
	else:
		s.erase("mentor")
		s.bonds.erase("mentor")
	if p.age >= 28: pick.call("kid",func(q,now): return q.age <= (26 if now else 23),func(q): return q.potential*1.0-q.age)
	_rival(c,s)

## Somebody of the same kind at another club of the league: whoever is closest.
static func _rival(c, s: Dictionary) -> void:
	var p: Dictionary = c.squad()[9]
	var role: String = c.Legacy.role(p.position)
	if s.has("rival") and s.rival.league == c.competition_key:
		for n in c.rosters.size(): if n != c.club_id: for q in c.rosters[n].slice(0,11): if q.id == s.rival.id and (absf(q.rating-c.skill) < 11 or s.rival.season == c.season):
			s.rival.club = c.CLUBS[n]
			return
	s.erase("rival")
	if preload("res://career/academy.gd").active(c): return
	var best := {}
	var most := -INF
	for n in c.rosters.size():
		if n == c.club_id: continue
		for q in c.rosters[n].slice(0,11):
			if c.Legacy.role(q.position) != role: continue
			var value: float = -absf(q.rating-c.skill-1.5)*1.4-absi(q.age-p.age)*.4+(2.0 if q.position == p.position else 0.0)+c._strength(n)*.05
			if value > most:
				most = value
				best = {"id":q.id,"name":q.name,"club":c.CLUBS[n],"league":c.competition_key,"season":c.season}
	if not best.is_empty(): s.rival = best

## Goals, assists and marks of a season as one number.
static func score(row: Dictionary) -> int:
	if row.is_empty() or row.get("apps",0) == 0: return 0
	var average: float = row.total_rating/row.apps
	if row.position == "GK": return roundi(row.clean*3+int(row.get("saves",0))*.35+int(row.get("pen_saves",0))*3+maxf(0,average-6.0)*row.apps*1.5+row.goals*4)
	return roundi(row.goals*4+row.assists*3+maxf(0,average-6.0)*row.apps*1.5+(row.clean*1.2 if row.position in ["CB","LB","RB","DM","GK"] else 0.0))

static func duel(c) -> Array:
	var s := of(c)
	if not s.has("rival"): return []
	var now: Dictionary = c.legacy.get("current",{})
	return [score(now.get(c.squad()[9].id,{})),score(now.get(s.rival.id,{}))]

## The players of a club of the league.
static func c_squad(c, club: String) -> Array:
	var at: int = c.CLUBS.find(club)
	return c.rosters[at] if at >= 0 else []

static func bond(c, who: String) -> float: return of(c).bonds.get(who,0.0) if active(c) else 0.0
static func close(c, who: String) -> bool: return bond(c,who) >= 70.0

static func name_of(c, who: String) -> String:
	var s := of(c)
	match who:
		"agent": return s.agent
		"family":
			var p: Dictionary = c.squad()[9]
			return s.family if p.has("uid") or " " not in p.name else s.family+" "+p.name.get_slice(" ",p.name.get_slice_count(" ")-1)
		"rival": return s.rival.name if s.has("rival") else ""
		"reserve": return c.squad()[c.match_plan().reserve].name if not c.Contract.unattached(c) else ""
	return _by_id(c,s.get(who,-1)).get("name","")

# ---- what it is worth ----

static func value(c) -> int:
	var p: Dictionary = c.squad()[9]
	var price: float = 100000.0*exp((c.skill-55)*.16)*(1.0+maxf(0,p.potential-c.skill)*.045*(1.0 if p.age <= 23 else .35))
	if p.age >= 29: price *= pow(.86,p.age-28)
	price *= clampf(.80+(c.form-6.0)*.14,.7,1.35)*(.82+fame(c)*.005)
	price *= .5 if c.Contract.unattached(c) else {1:.72,2:.94,3:1.05}.get(c.years,1.0)
	if p.has("hurt"): price *= .85
	return 10000*roundi(price/10000.0)

static func fame(c) -> float:
	var great := 0.0
	for w in c.Prizes.own(c): great += minf(6.0,Hall.points(c.Prizes.info(w.id))*.09)
	return clampf(c.Pathway.reputation(c)*.42+maxf(0,c.skill-60)*1.05+minf(26,great)+minf(8,c.squad()[9].get("caps",0)*.12),0,100)

static func title(c) -> String:
	if preload("res://career/academy.gd").active(c): return "Academy prospect"
	return FAME[clampi(int(fame(c)/10.0),0,9)]

static func money(sum: int) -> String: return "£%.1fm"%(sum/1000000.0) if sum >= 1000000 else "£%dk"%(sum/1000)

# ---- ambitions ----

static func progress(c, id: String) -> Array:
	var p: Dictionary = c.squad()[9]
	var row: Dictionary = c.legacy.get("lifetime",{}).get(p.id,{})
	var aim: int = AMBITIONS[id][1]
	var now := 0
	match id:
		"goals50","goals100","goals200","goals300": now = row.get("goals",0)
		"assists50","assists100": now = row.get("assists",0)
		"clean50","clean100","clean200": now = row.get("clean",0)
		"pens10": now = c.Keeper.book(c).all.pens if c.Keeper.mine(c) else 0
		"saves500": now = c.Keeper.book(c).all.saves if c.Keeper.mine(c) else 0
		"glove": now = c.Prizes.own(c).filter(func(w): return c.Prizes.info(w.id).rule in ["keeper","clean","ratio","cup_keeper"]).size()
		"title","title5": now = c.titles
		"cup": now = Tour.honours(c).filter(func(h): return h.kind == "cup").size()
		"europe": now = Tour.honours(c).filter(func(h): return h.kind in ["Champions League","Copa Libertadores","CAF Champions League","AFC Champions League"]).size()
		"nation": now = Tour.honours(c).filter(func(h): return h.kind in ["World Cup","nations"]).size()
		"boot": now = c.Prizes.own(c).filter(func(w): return c.Prizes.info(w.id).rule == "goals").size()
		"best": now = c.Prizes.own(c).filter(func(w): return c.Prizes.info(w.id).rule == "best").size()
		"ballon": now = c.Prizes.count_of(c,"ballon")
		"cap","caps50","caps100": now = p.get("caps",0)
		"captain": now = int(c.Life.captain(c))
		"loyal": now = _years(c)
		"abroad": now = of(c).leagues.size()
		"ninety": now = int(c.skill)
		"worth": now = value(c)/1000000
		"hall":
			var at := Hall.place(c)
			now = int(at > 0 and at <= 100)
		"dream": now = int(of(c).dream != "" and not c.Contract.unattached(c) and c.registrations[c.club_id] == of(c).dream and not p.has("loan"))
	return [mini(now,aim),aim]

## Seasons in a row at the present club, this one included.
static func _years(c) -> int:
	var n := 1
	for i in range(c.season_log.size()-1,-1,-1):
		if c.season_log[i].club != c.club: break
		n += 1
	return n

## Goalkeepers dream of other things than strikers.
static func suits(c, id: String) -> bool:
	if c.Keeper.mine(c): return not id.begins_with("goals") and not id.begins_with("assists") and id != "boot"
	return id not in ["clean100","clean200","pens10","saves500","glove"]

static func aim(c, id: String) -> bool:
	var s := of(c)
	if id in s.goals: s.goals.erase(id)
	elif s.goals.size() < SLOTS and id not in s.done and progress(c,id)[0] < progress(c,id)[1]: s.goals.append(id)
	else: return false
	c._save()
	return true

static func _reached(c, s: Dictionary) -> void:
	for id in s.goals.duplicate():
		var now := progress(c,id)
		if now[0] < now[1]: continue
		s.goals.erase(id)
		s.done.append(id)
		Skills.of(c)
		c.squad()[9].xp.free += 2
		c.Life.shift(c,{"fans":2.0,"press":2.0},"Ambition: "+AMBITIONS[id][0])
		c.Pathway.milestone(c,"Ambition: "+AMBITIONS[id][0].to_lower())
		c.Inbox.send(c,"ambition "+id,"You have done it","%s. Two ability points, and room for a new ambition."%AMBITIONS[id][0],"Story")

static func dream(c) -> String: return of(c).dream if active(c) else ""

static func set_dream(c, key: String) -> void:
	of(c).dream = key
	c._save()

# ---- moments ----

## What is true at the moment. Scenes ask for these words.
static func signs(c) -> Dictionary:
	var p: Dictionary = c.squad()[9]
	var s := of(c)
	var Academy = preload("res://career/academy.gd")
	var academy: bool = Academy.active(c)
	var out := {"any":true,"academy":academy,"senior":not academy,"free":c.Contract.unattached(c)}
	if out.free:
		out.senior = false
		return out
	var f: Dictionary = c.Life.of(c).get("last",{}) if not academy else {}
	var there: bool = f.get("minutes",0) > 0
	var rivals = preload("res://career/rivals.gd")
	out.merge({"young":p.age <= 20,"prime":p.age in range(21,30),"old":p.age >= 31,"hurt":p.has("hurt"),"rich":c.earnings >= 600000,"poor":c.earnings < 40000,
		"form":c.form >= 7.4,"slump":c.form < 6.1,"tired":c.fitness < 68,"trusted":c.trust >= 75,"doubted":c.trust < 40,"captain":c.Life.captain(c),"window":c.Market.open(c),"offers":c.offers.size() > 0,
		"hattrick":there and f.get("goals",0) >= 3,"scored":there and f.get("goals",0) >= 1,"drought":there and int(f.get("dry",0)) >= 4 and p.position in ["ST","LW","RW","AM"],"missed":there and f.get("missed",false),"red":there and f.get("red",false),
		"bad":there and f.get("rating",6.5) < 5.9,"great":there and f.get("rating",6.5) >= 8.4,"lost":f.get("gf",0) < f.get("ga",0),"won":f.get("gf",0) > f.get("ga",0),"heavy":f.get("ga",0)-f.get("gf",0) >= 3,"bench":not academy and c.match_plan().minutes < 60,
		"derby":rivals.between(rivals.key_of(c,c.club_id),rivals.key_of(c,c.opponent_id())).get("heat",0) >= 2,"last":c.years == 1,"start":c.week <= 4,"middle":c.week > 8 and c.week < c.rounds()-6,"end":c.week >= c.rounds()-3,
		"title":c.week > c.rounds()*.7 and c.standings()[0].name == c.club,"sinking":c.week > c.rounds()*.6 and c.standings().slice(-3).any(func(r): return r.name == c.club),"abroad":preload("res://career/youth.gd").COUNTRY.get(c.competition_key.get_slice(".",0),p.nation) != p.nation,
		"new":p.get("joined",0) == c.season or _years(c) == 1 and c.season_log.size() > 0,"capped":p.get("caps",0) > 0,"loved":c.Life.of(c).fans >= 72,"unloved":c.Life.of(c).fans < 38,"friend":s.has("friend"),"mentor":s.has("mentor"),"kid":s.has("kid"),"rival":s.has("rival"),
		"goodbye":s.get("last",0) == c.season,"loan":p.has("loan")})
	out.gk = c.Keeper.mine(c)
	out.outfield = not out.gk
	out.learner = not out.gk and c.Roles.learning(c) != ""
	out.twojobs = not out.gk and c.Roles.list(p).size() > 1
	out.clean = there and f.get("clean",false)
	out.pensaved = there and f.get("pen_saves",0) > 0
	var gap := duel(c)
	out.ahead = gap.size() == 2 and c.week > 6 and gap[0] > gap[1]+3
	out.behind = gap.size() == 2 and c.week > 6 and gap[0] < gap[1]-3
	for who in BOND: out["close_"+who] = s.bonds.get(who,0.0) >= 65.0
	return out

static func scene(id: String) -> Dictionary:
	_load()
	for m in book: if m.id == id: return m
	return {}

static func fill(c, words: String) -> String:
	for who in ["friend","mentor","kid","rival","reserve","agent","family"]: if "{%s}"%who in words: words = words.replace("{%s}"%who,name_of(c,who))
	var s := of(c)
	return words.replace("{relative}",s.relative).replace("{her}",s.relative.to_lower()).replace("{club}",c.club).replace("{next}",c.opponent() if not c.Contract.unattached(c) else "").replace("{theirs}",s.rival.club if s.has("rival") else "").replace("{spot}",c.Roles.words((c.Roles.worth_it(c.squad()[9])+[c.squad()[9].position])[0]))

static func _due(c, s: Dictionary) -> void:
	_load()
	if s.has("moment"):
		# A question that nobody answers goes away.
		s.moment.left -= 1
		if s.moment.left <= 0: s.erase("moment")
		return
	s.quiet += 1
	var rng := Tour._dice(c,["moment",c.season,c.week,c.squad()[9].name])
	if s.quiet < 2 or rng.randf() > .30+.18*s.quiet: return
	var now := signs(c)
	var pool := []
	for m in book:
		if m.id in s.used: continue
		if not Array(m["when"].split(" ",false)).all(func(word): return not now.get(word.substr(1),false) if word.begins_with("!") else now.get(word,false)): continue
		pool.append([m,float(m.get("weight",1.0))*(1.0+m["when"].split(" ",false).size()*1.3)])
	if pool.is_empty(): return
	var sum: float = pool.reduce(func(total,row): return total+row[1],0.0)
	var at := rng.randf()*sum
	for row in pool:
		at -= row[1]
		if at > 0: continue
		s.moment = {"id":row[0].id,"left":3}
		s.quiet = 0
		s.used.push_front(row[0].id)
		if s.used.size() > 34: s.used.pop_back()
		return

## The scene that waits for a decision, with all names filled in.
static func waiting(c) -> Dictionary:
	if not active(c) or not of(c).has("moment"): return {}
	var m := scene(of(c).moment.id)
	if m.is_empty(): return {}
	return {"id":m.id,"who":m.get("who",""),"title":fill(c,m.title),"text":fill(c,m.text),"scene":m.scene,"suit":m.get("wear","") == "suit","options":m.options.map(func(o): return fill(c,o.say))}

## Decides. Returns the words that follow and what has changed.
static func decide(c, index: int) -> Dictionary:
	var s := of(c)
	if not s.has("moment"): return {}
	var m := scene(s.moment.id)
	var o: Dictionary = m.options[clampi(index,0,m.options.size()-1)]
	s.erase("moment")
	var luck := Tour._dice(c,["luck",m.id,c.season,c.week,index]).randf() < float(o.get("odds",1.0))
	var words: String = fill(c,o.out if luck else o.bad)
	var by: Dictionary = o.get("by",{}) if luck else o.get("worse",{})
	var done := apply(c,by,fill(c,m.title))
	c._save()
	return {"words":words,"by":done}

static func apply(c, by: Dictionary, why := "") -> Dictionary:
	var s := of(c)
	var done := {}
	var ties := {}
	for who in ["fans","mates","press","trust"]: if by.has(who): ties[who] = float(by[who])
	if not ties.is_empty(): done.merge(c.Life.shift(c,ties,why))
	for who in BOND:
		if not by.has(who) or not s.bonds.has(who): continue
		var before: float = s.bonds[who]
		s.bonds[who] = clampf(before+float(by[who]),0,100)
		done[who] = s.bonds[who]-before
	if by.has("learn") and c.Roles.active(c):
		c.Roles.learn(c,c.Roles.worth_it(c.squad()[9])[0],false)
		done.role = c.Roles.add(c,c.Roles.learning(c),1.5)
	if by.has("role") and c.Roles.learning(c) != "": done.role = c.Roles.add(c,c.Roles.learning(c),float(by.role))
	if by.has("form"):
		var before: float = c.form
		c.form = clampf(c.form+float(by.form),1,10)
		done.form = c.form-before
	if by.has("fitness"):
		var before: int = c.fitness
		c.fitness = clampi(c.fitness+int(by.fitness),45,100)
		c.squad()[9].fitness = c.fitness
		done.fitness = c.fitness-before
	if by.has("money"):
		var before: int = c.earnings
		c.earnings = maxi(0,c.earnings+int(by.money))
		done.money = c.earnings-before
	if by.has("wages"):	# in weekly wages
		var before: int = c.earnings
		c.earnings = maxi(0,c.earnings+maxi(int(float(by.wages)*c.wage),-c.earnings/4))
		done.money = c.earnings-before
	if by.has("xp"):
		Skills.gain(c,float(by.xp))
		done.xp = float(by.xp)
	return done

# ---- the calendar ----

## A new round. Called when everything else has moved on.
static func dawn(c) -> void:
	if not active(c): return
	var s := of(c)
	Skills.of(c)
	if c.competition_key not in s.leagues and not preload("res://career/academy.gd").active(c): s.leagues.append(c.competition_key)
	gather(c)
	# Friendships need care. Family forgives.
	for who in s.bonds: s.bonds[who] = lerpf(s.bonds[who],60.0 if who == "family" else 45.0,.012)
	# Every match together brings team mates closer.
	if int(c.Life.of(c).get("last",{}).get("minutes",0)) > 0: for who in ["friend","mentor","kid"]: if s.bonds.has(who): s.bonds[who] = minf(100,s.bonds[who]+.5)
	if c.week%4 == 1 or s.worth.is_empty():
		s.worth.append([c.season,c.week,value(c)])
		if s.worth.size() > 80: s.worth.pop_front()
	s.peak = maxi(s.get("peak",0),value(c))
	var rank := clampi(int(fame(c)/10.0),0,9)
	if rank > int(s.get("rank",0)) and not preload("res://career/academy.gd").active(c):
		if s.has("rank") and rank >= 2: c.Pathway.milestone(c,"Reputation: "+FAME[rank].to_lower())
		s.rank = rank
	elif not s.has("rank"): s.rank = rank
	_reached(c,s)
	_talk(c,s)
	_due(c,s)

## Rumours: clubs that would like to have the player.
static func _talk(c, s: Dictionary) -> void:
	if c.week not in [1,2,11,12] or preload("res://career/academy.gd").active(c) or c.Contract.unattached(c) or fame(c) < 25: return
	var rng := Tour._dice(c,["rumour",c.season,c.week])
	if rng.randf() > .55: return
	var pool := []
	for state in [c]+c.world.values():
		for n in state.rosters.size():
			if state.competition_key == c.competition_key and n == c.club_id: continue
			var strength := 0.0
			for i in 11: strength += state.rosters[n][i].rating/11.0
			if absf(strength-c.skill+1.5) < 4.5: pool.append(c.Universe.groups[state.league_id][n])
	if pool.is_empty(): return
	var dream_name := ""
	if s.dream != "" and c.Universe.keys.find(s.dream) >= 0:
		var at: int = c.Universe.keys.find(s.dream)
		dream_name = c.Universe.groups[c.Universe.locate(at)][at-c.Universe.offsets[c.Universe.locate(at)]]
	var club: String = dream_name if dream_name in pool and rng.randf() < .5 else pool[rng.randi()%pool.size()]
	preload("res://career/newsroom.gd").file(c,"rumour","%s are said to be watching %s."%[club,c.squad()[9].name],{"p":c.squad()[9].name,"who":c.squad()[9].id,"c":c.club,"o":club,"n":money(value(c))})

## The last match of a season has been played and nothing has been cleared yet.
static func season_over(c) -> void:
	if not active(c): return
	var s := of(c)
	var gap := duel(c)
	if gap.size() == 2 and gap[0]+gap[1] > 0:
		var won: bool = gap[0] > gap[1]
		s.duels.push_front({"season":c.season,"name":s.rival.name,"club":s.rival.club,"own":gap[0],"other":gap[1]})
		if s.duels.size() > 20: s.duels.pop_back()
		c.Life.shift(c,{"fans":2.5 if won else -.5,"press":2.0 if won else 0.0},"The duel with "+s.rival.name)
		if won: Skills.gain(c,60.0)
		c.Inbox.send(c,"duel","%d–%d against %s"%[gap[0],gap[1],s.rival.name],"You were ahead at the end. People will remember that." if won else "The season belongs to somebody else. There will be another one." if gap[0] < gap[1] else "Nobody can say who was better.","Story")
	if s.get("last",0) == c.season:
		s.goodbye = c.season
		s.goodbye_club = c.club

# ---- the farewell ----

static func announce(c) -> bool:
	var s := of(c)
	if s.has("last") or c.Contract.unattached(c) or c.squad()[9].age < 28: return false
	s.last = c.season
	c.Life.shift(c,{"fans":10.0,"mates":5.0,"press":8.0},"The last season")
	c.Pathway.milestone(c,"Announced the last season")
	preload("res://career/newsroom.gd").file(c,"farewell","%s will stop at the end of the season."%c.squad()[9].name,{"p":c.squad()[9].name,"who":c.squad()[9].id,"c":c.club,"n":c.legacy.get("lifetime",{}).get(c.squad()[9].id,{}).get("goals",0)})
	c._save()
	return true

static func play_on(c) -> void:
	var s := of(c)
	# Whoever comes back after the farewell can have another one later.
	if s.has("farewell"):
		if not s.has("comebacks"): s.comebacks = []
		s.comebacks.append(s.farewell)
		c.Pathway.milestone(c,"Came back after the farewell")
	for key in ["last","goodbye","goodbye_club","farewell","testimonial","no_match"]: s.erase(key)
	c._save()

static func leaving(c) -> bool: return active(c) and of(c).get("last",0) == c.season

## Everything a career was: clubs in order, figures, titles and prizes.
static func summary(c) -> Dictionary:
	var p: Dictionary = c.squad()[9]
	var row: Dictionary = c.legacy.get("lifetime",{}).get(p.id,{})
	var clubs := []
	var now: Dictionary = c.legacy.get("current",{}).get(p.id,{})
	var years: Array = c.season_log.map(func(y): return [y.club,y.season,y.goals,y.assists,y.get("clean",0),y.get("saves",0)])
	if now.get("apps",0) > 0: years.append([c.club,c.season,now.goals,now.assists,now.get("clean",0),now.get("saves",0)])
	for y in years:
		if clubs.is_empty() or clubs[-1].club != y[0]: clubs.append({"club":y[0],"from":y[1],"to":y[1],"goals":0,"assists":0,"clean":0,"saves":0})
		clubs[-1].to = y[1]
		clubs[-1].goals += y[2]
		clubs[-1].assists += y[3]
		clubs[-1].clean += y[4]
		clubs[-1].saves += y[5]
	var cups := {}
	for h in Tour.honours(c): cups[h.name] = cups.get(h.name,0)+1
	return {"clubs":clubs,"apps":row.get("apps",0),"goals":row.get("goals",0),"assists":row.get("assists",0),"rating":row.total_rating/row.apps if row.get("apps",0) > 0 else 0.0,"caps":p.get("caps",0),"country":p.get("international_goals",0),
		"cups":cups,"prizes":c.Prizes.own(c).size(),"earned":c.earnings,"peak":row.get("peak",roundi(c.skill)),"worth":of(c).get("peak",value(c)),"place":Hall.place(c),"title":title(c)}
