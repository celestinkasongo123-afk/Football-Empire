extends RefCounted
## Clubs at home and abroad that watch the created player. Each has a heat from 0 to 100. It rises with
## good matches, most of all in front of their scouts or against them, and it decides who makes
## an offer once the window opens. Kept in `watch` on the player.

const MOST := 6
const ABROAD := 2	# of them from other leagues
const SCOUTS := 50.0	# from here they come to the matches
const READY := 75.0	# from here an offer comes with the next window
const STAGES := [[READY,"Ready to make an offer"],[SCOUTS,"Send scouts to your matches"],[25.0,"Ask about you"],[-1.0,"Have your name on a list"]]

static func active(c) -> bool:
	return c.mode == "player" and not c.background and not c.rosters.is_empty() and not c.Contract.unattached(c) and not c.squad()[9].has("loan") and not preload("res://career/academy.gd").active(c)

static func of(c) -> Dictionary:
	var w: Dictionary = c.squad()[9].get_or_add("watch",{"league":c.competition_key,"club":c.club,"clubs":{},"acted":"","said":""})
	# A new club, and everybody starts to look again.
	if w.league != c.competition_key or w.club != c.club: w.merge({"league":c.competition_key,"club":c.club,"clubs":{},"said":""},true)
	return w

static func team(c, key: String) -> int: return c.registrations.find(key)

static func heat(c, at: int) -> float:
	return float(of(c).clubs.get(c.registrations[at],{}).get("heat",0.0)) if active(c) else 0.0

static func stage(value: float) -> String:
	for s in STAGES: if value >= s[0]: return s[1]
	return STAGES[-1][1]

## Everything about a club, at home or abroad. `team` is its place in the own league or -1,
## `index` its place among all clubs of the game, `world` the key of a league abroad.
static func about(c, key: String) -> Dictionary:
	var index: int = c.Universe.keys.find(key)
	if index < 0: return {}
	var at := team(c,key)
	if at >= 0: return {"key":key,"team":at,"index":index,"world":"","place":at,"name":c.CLUBS[at],"roster":c.rosters[at],"budget":int(c.budgets[at]),"table":c.table}
	var i: int = c.Universe.locate(index)
	var w: Dictionary = c.world.get(c.Universe.ids[i],{})
	var n: int = index-c.Universe.offsets[i]
	if w.is_empty() or n >= w.rosters.size(): return {}
	return {"key":key,"team":-1,"index":index,"world":c.Universe.ids[i],"place":n,"name":c.Universe.groups[i][n],"roster":w.rosters[n],"budget":int(w.budgets[n]),"table":w.table}

static func strength(club: Dictionary) -> float: return club.roster.slice(0,11).reduce(func(sum,p): return sum+p.rating,0.0)/11.0

## The clubs, the keenest first: {key, team, heat} and what about() knows.
static func list(c) -> Array:
	if not active(c): return []
	var out := []
	var clubs: Dictionary = of(c).clubs
	for key in clubs:
		var club := about(c,key)
		if not club.is_empty() and club.team != c.club_id: out.append(club.merged({"heat":float(clubs[key].heat)}))
	out.sort_custom(func(x,y): return x.heat > y.heat if x.heat != y.heat else x.index < y.index)
	return out

## What a move would cost them, and whether they have it. See market.gd and universe.gd.
static func price(c, club: Dictionary) -> int:
	if club.world != "":
		var base := maxi(1000,roundi(c.skill*c.skill*(1+c.form/10)))
		return base*100*c.years+base*4
	var wage: int = c.Market.salary(c,club.team)
	return wage*(30+maxi(0,32-int(c.squad()[9].age))*10)*c.years+wage*4

static func can_pay(c, club: Dictionary) -> bool: return price(c,club) <= club.budget

## Whether a club abroad can be joined right now.
static func terms(c, club: Dictionary) -> Dictionary: return c.Universe.terms(c,club.world,club.place) if club.world != "" else {}

static func _dice(c, key: String, what: String) -> float:
	var r := RandomNumberGenerator.new()
	r.seed = hash([what,key,c.season,c.week,c.competition_key])
	return r.randf()

## Clubs whose scouts sit in the stand in this round.
static func there(c) -> Array: return list(c).filter(func(w): return w.heat >= SCOUTS and _dice(c,w.key,"scout") < .6)

## How strongly a club reacts: whether they need somebody like this, and how big they are.
static func _pull(c, club: Dictionary) -> float:
	var need := clampf(.65+c.Contract.fit_in(c,club.roster)*.05,.12,1.3)
	return need*clampf(1.0+(strength(club)-c._strength(c.club_id))*.05,.45,1.5)

## A match in the league. `rival` is the other club.
static func after(c, rating: float, minutes: int, rival: int) -> void:
	if not active(c): return
	var w := of(c)
	var seen: Array = there(c).map(func(x): return x.key)
	var played := minutes > 0
	# Goalkeepers get lower marks, see chronicle.gd.
	if c.Keeper.mine(c): rating += .75
	if played: _look_up(c,w,rating,rival)
	for key in w.clubs.keys():
		var club := about(c,key)
		if club.is_empty() or club.team == c.club_id:
			w.clubs.erase(key)
			continue
		var row: Dictionary = w.clubs[key]
		var old: float = row.heat
		var by := -2.0
		if played:
			by += (rating-6.9)*(6.0 if rating > 6.9 else 4.0)*(1.6 if key in seen or club.team == rival else 1.0)
			# The last steps are the hardest, and not every club ever gets that far.
			if by > 0: by *= _pull(c,club)*clampf(1.25-old/85.0,.12,1.0)
		row.heat = clampf(old+by,0.0,100.0)
		if row.heat <= 1.0: w.clubs.erase(key)
		else: _tell(c,row,club,old)

## Somebody new only notices a good match, and abroad it has to be a very good one.
static func _look_up(c, w: Dictionary, rating: float, rival: int) -> void:
	var fresh := {"since":[c.season,c.week]}
	# The club that has just seen it with its own eyes comes first.
	for at in [rival]+range(c.rosters.size()):
		var own: Array = w.clubs.keys().filter(func(k): return team(c,k) >= 0)
		if own.size() >= MOST-ABROAD:
			if at != rival or w.clubs.has(c.registrations[at]) or rating < 7.6: break
			# It pushes out the one that cares least.
			own.sort_custom(func(x,y): return w.clubs[x].heat < w.clubs[y].heat)
			if w.clubs[own[0]].heat > 30.0: break
			w.clubs.erase(own[0])
		var key: String = c.registrations[at]
		if at == c.club_id or w.clubs.has(key): continue
		if rating < (7.0 if at == rival else 7.3) or _dice(c,key,"new") > (.7 if at == rival else .08): continue
		if _pull(c,about(c,key)) >= .45: w.clubs[key] = fresh.merged({"heat":8.0})
	if rating < 7.6 or c.squad()[9].age < 18 or w.clubs.keys().filter(func(k): return team(c,k) < 0).size() >= ABROAD: return
	var leagues: Array = c.world.keys()
	if leagues.is_empty(): return
	var r := RandomNumberGenerator.new()
	r.seed = hash(["abroad",c.season,c.week,c.competition_key])
	for n in 6:
		var i: int = c.Universe.ids.find(leagues[r.randi()%leagues.size()])
		var key: String = c.Universe.lists[i][r.randi()%c.Universe.lists[i].size()]
		if w.clubs.has(key): continue
		var club := about(c,key)
		# Nobody is surprised by a letter from a club that is much smaller than the own one.
		if club.is_empty() or strength(club) < c._strength(c.club_id)-2.0 or _pull(c,club) < .5: continue
		w.clubs[key] = fresh.merged({"heat":10.0})
		return

static func _tell(c, row: Dictionary, club: Dictionary, old: float) -> void:
	var name: String = club.name
	var at: int = club.index
	if row.heat >= READY and old < READY and not row.get("ready",false):
		row.ready = true
		c.Inbox.send(c,"ready %d"%at,name+" want you","They are ready to make an offer as soon as the window opens.","Interest")
		preload("res://career/newsroom.gd").file(c,"rumour","%s are said to be watching %s."%[name,c.squad()[9].name],{"p":c.squad()[9].name,"who":c.squad()[9].id,"c":c.club,"o":name,"n":c.Story.money(c.Story.value(c)) if c.Story.active(c) else ""})
	elif row.heat >= SCOUTS and old < SCOUTS and not row.get("came",false):
		row.came = true
		c.Inbox.send(c,"scouts %d"%at,name+" send scouts","Somebody from %s will be in the stand from now on. A good match in front of them counts more."%name,"Interest")

## The window is open: clubs abroad that are ready say so. They wait in the list.
static func opened(c) -> void:
	for club in list(c):
		if club.world == "" or club.heat < READY or terms(c,club).is_empty(): continue
		of(c).clubs[club.key].offered = true
		c.Inbox.send(c,"abroad %d"%club.index,"%s want to sign you"%club.name,"A club from another league has an offer for you. Look at it before the window closes.","Interest")

## The window has closed. Who has made an offer in vain cools down.
static func closed(c) -> void:
	if not active(c): return
	for row in of(c).clubs.values(): if row.get("offered",false):
		row.erase("offered")
		row.erase("ready")
		row.heat = maxf(5.0,row.heat-30.0)

## An offer turned down hurts a little.
static func refuse(c, at: int) -> void:
	if not active(c): return
	var row: Dictionary = of(c).clubs.get(c.registrations[at],{})
	if row.is_empty(): return
	row.erase("offered")
	row.erase("ready")
	row.heat = maxf(5.0,row.heat-30.0)

static func offered(c, offers: Array) -> void:
	if not active(c): return
	for o in offers: if of(c).clubs.has(c.registrations[o.club]): of(c).clubs[c.registrations[o.club]].offered = true

# ---- what the player can do, once a round ----

static func _now(c) -> String: return str([c.season,c.week])
static func ready(c) -> bool: return active(c) and of(c).acted != _now(c)

## The agent rings a club up. People at the own club hear of it.
static func ring(c, key: String) -> bool:
	if not ready(c) or not of(c).clubs.has(key): return false
	var w := of(c)
	var row: Dictionary = w.clubs[key]
	var club := about(c,key)
	if club.is_empty(): return false
	var old: float = row.heat
	var by := 6.0+9.0*minf(1.2,_pull(c,club))
	w.acted = _now(c)
	row.heat = minf(100.0,old+by)
	c.trust = maxi(0,c.trust-2)
	w.said = "Your agent has spoken to %s. Trust −2 at %s."%[club.name,c.club]
	_tell(c,row,club,old)
	c._save()
	return true

## A word for the own club in front of the cameras.
static func stay(c) -> bool:
	if not ready(c) or of(c).clubs.is_empty(): return false
	var w := of(c)
	w.acted = _now(c)
	for key in w.clubs.keys():
		w.clubs[key].heat = float(w.clubs[key].heat)-25.0
		w.clubs[key].erase("ready")
		if w.clubs[key].heat <= 1.0: w.clubs.erase(key)
	c.trust = mini(100,c.trust+3)
	c.Life.shift(c,{"fans":4.0,"mates":2.0},"You said that you are happy at %s"%c.club)
	w.said = "The supporters like that. Trust +3, and everybody else looks elsewhere for now."
	c._save()
	return true
