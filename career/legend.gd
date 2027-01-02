extends RefCounted
## What a player means to a club. Every club keeps its own book in `houses` on the player:
## matches, goals, assists and clean sheets there. With titles and years they make a standing
## from newcomer to legend, and every step brings something, some of it to see in the ground.

const Tour := preload("res://career/tournaments.gd")
const FIELDS := ["apps","goals","assists","clean"]
const STEPS := [0,40,120,260,450]
const NAMES := ["New here","Part of the team","Fan favourite","Club icon","Club legend"]
## What each step brings, in words, and how many ability points.
const GIFTS := [["",0],["They know your name",1],["A song of your own and a banner at home",2],["Coloured cards for you before home matches",3],["A stand with your name on it",4]]
const SONGS := ["{S}, {S}, take us home tonight!","One more time for number {n}:  {S}!  {S}!","Wherever we go, whatever the score, {S}, give us one more!","Up on your feet, the whole street knows: that is how a {S} {x} goes!"]

static func active(c) -> bool: return c.mode == "player" and not c.background and not c.rosters.is_empty()

static func _blank() -> Dictionary: return {"apps":0,"goals":0,"assists":0,"clean":0,"years":[],"level":0}

static func of(c) -> Dictionary:
	var p: Dictionary = c.squad()[9]
	if not p.get("houses") is Dictionary:
		p.houses = {}
		_seed(c,p.houses)
	return p.houses

## A career from before this book: what the log of the seasons and the cups still know.
static func _seed(c, houses: Dictionary) -> void:
	# Older seasons do not say how many matches it were, but the sum of the career does.
	var ledger: Dictionary = c.legacy.get("lifetime",{}).get(c.squad()[9].id,{})
	var open: Array = c.season_log.filter(func(y): return y.club != "" and not y.has("apps"))
	var rest: int = int(ledger.get("apps",0))-int(c.Tally._league(c,c.season).apps)
	for y in c.season_log: rest -= int(y.get("apps",0))
	for y in c.season_log:
		if y.club == "": continue
		var h: Dictionary = houses.get_or_add(y.club,_blank())
		if y.has("apps"): h.apps += int(y.apps)
		else:
			# Shared out evenly, so that the sum is right.
			var part: int = maxi(0,rest)/open.size()+int(open.find(y) < maxi(0,rest)%open.size())
			h.apps += part
		h.goals += int(y.goals)
		h.assists += int(y.assists)
		h.clean += int(y.get("clean",0))
		if y.season not in h.years: h.years.append(y.season)
	var id: int = c.squad()[9].id
	var now: Dictionary = c.legacy.get("current",{}).get(id,{})
	if c.season_goals+c.season_assists+int(now.get("apps",0)) > 0:
		var h: Dictionary = houses.get_or_add(c.club,_blank())
		h.apps += int(now.get("apps",0))
		h.goals += c.season_goals
		h.assists += c.season_assists
		h.clean += int(now.get("clean",0)) if c.Keeper.mine(c) else 0
		if c.season not in h.years: h.years.append(c.season)
	for l in Tour.record(c):
		if not l.get("appeared",false) or int(l.get("player_id",id)) != id or str(l.get("club","")) == "": continue
		var h: Dictionary = houses.get_or_add(l.club,_blank())
		h.apps += 1
		h.goals += int(l.goals)
		h.assists += int(l.assists)
		h.clean += int(l.get("clean",false))

static func house(c, club := "") -> Dictionary: return of(c).get(club if club != "" else c.club,_blank())

static func trophies(c, club: String) -> Array:
	var cups: int = Tour.honours(c).filter(func(h): return h.get("club","") == club and h.kind != "league").size()
	return [c.season_log.filter(func(y): return y.club == club and y.rank == 1).size(),cups]

static func points(c, club: String) -> int:
	var h := house(c,club)
	var job: String = c.squad()[9].position
	var won := trophies(c,club)
	var wall: float = 2.0 if job == "GK" else 1.2 if job in ["CB","LB","RB","DM"] else 0.0
	return roundi(h.apps+h.goals*1.6+h.assists*1.2+h.clean*wall+h.years.size()*8+won[0]*30+won[1]*20)

static func level_of(sum: int) -> int: return STEPS.filter(func(s): return sum >= s).size()-1
static func level(c, club := "") -> int: return int(house(c,club).level) if active(c) else 0

## A match for the club, from the book of the season.
static func count(c, facts: Dictionary) -> void:
	if not active(c) or c.Contract.unattached(c): return
	var h: Dictionary = of(c).get_or_add(c.club,_blank())
	h.apps += 1
	h.goals += int(facts.get("goals",0))
	h.assists += int(facts.get("assists",0))
	h.clean += int(int(facts.get("ga",1)) == 0)
	if c.season not in h.years: h.years.append(c.season)
	rise(c)

## Steps that have been reached and not been celebrated yet.
static func rise(c) -> void:
	if not active(c) or not of(c).has(c.club): return
	var h: Dictionary = of(c)[c.club]
	var now := level_of(points(c,c.club))
	while int(h.level) < now:
		h.level = int(h.level)+1
		var gift: Array = GIFTS[h.level]
		c.Skills.of(c)
		c.squad()[9].xp.free += int(gift[1])
		c.Life.shift(c,{"fans":3.0+h.level*2.0,"mates":1.0},"%s at %s"%[NAMES[h.level],c.club])
		c.Inbox.send(c,"house %s %d"%[c.club,h.level],"%s: %s"%[c.club,NAMES[h.level].to_lower()],"%s. %d ability point%s for you."%[gift[0],gift[1],"" if gift[1] == 1 else "s"],"Legend")
		if h.level >= 2:
			c.Pathway.milestone(c,"%s at %s"%[NAMES[h.level],c.club])
			c.Legacy.ready(c)
			c.Legacy._story(c,"%s is a %s at %s."%[c.squad()[9].name,NAMES[h.level].to_lower(),c.club])

# ---- the song ----

static func verse(c, n: int) -> String:
	var p: Dictionary = c.squad()[9]
	return SONGS[n].replace("{S}",preload("res://career/feed.gd").surname(p.name)).replace("{n}",str(p.get("shirt",p.number))).replace("{x}","save" if c.Keeper.mine(c) else "goal")

static func song(c) -> String: return verse(c,int(house(c).get("song",0))) if level(c) >= 2 else ""

static func sing(c, n: int) -> bool:
	if level(c) < 2 or n not in range(SONGS.size()): return false
	of(c)[c.club].song = n
	c._save()
	return true

## All clubs of the career, the closest first: {club, level, sum, book}.
static func list(c) -> Array:
	if not active(c): return []
	var out := []
	for club in of(c): out.append({"club":club,"level":int(of(c)[club].level),"sum":points(c,club),"book":of(c)[club]})
	out.sort_custom(func(x,y): return x.sum > y.sum if x.sum != y.sum else x.club < y.club)
	return out
