extends RefCounted
## The first day at a new club: a shirt number, a few words, and what they lead to.
## `arrival` on the player waits until the day is over, `pledge` is a promise to the supporters.

const WISH := {"GK":[1,13,12,31,22,99],"CB":[4,5,6,3,15,26],"LB":[3,12,23,21,33,5],"RB":[2,22,12,24,20,66],"DM":[6,4,5,8,16,28],"CM":[8,6,10,16,18,23],"AM":[10,8,20,21,11,30],"LW":[11,7,10,17,19,77],"RW":[7,11,10,17,19,29],"ST":[9,10,19,11,18,99]}
const WORDS := {
	"calm":["Let the football talk","shield","“I am here to work and to learn. The rest will come.”","Trust +4, and team mates like it"],
	"bold":["Make a promise","target","“Judge me by what I do here. I will deliver.”","Supporters and media love it, but they will count"],
	"warm":["Thank those who came","heart","“So many of you on a working day. I will not forget this.”","Supporters like you from the first day"]}
const TIME := 8	# matches for a promise

static func active(c) -> bool: return c.mode == "player" and not c.background

static func begin(c, from: String, fee: int, loan := false) -> void:
	if not active(c): return
	c.squad()[9].arrival = {"club":c.club,"from":from,"fee":fee,"loan":loan}
	# Promises made elsewhere are forgotten.
	c.squad()[9].erase("pledge")

static func due(c) -> bool:
	if not active(c) or c.Contract.unattached(c): return false
	return c.squad()[9].get("arrival",{}).get("club","") == c.club

static func number(p: Dictionary) -> int: return int(p.get("shirt",p.number))

## Who wears what in the new squad, without the player.
static func taken(c) -> Dictionary:
	var out := {}
	for i in c.squad().size(): if i != 9: out[number(c.squad()[i])] = c.squad()[i]
	return out

## Eight numbers to choose from: the own one, those of the position, then free ones.
static func numbers(c) -> Array:
	var p: Dictionary = c.squad()[9]
	var out := [number(p)]
	var used := taken(c)
	var busy := int(used.has(out[0]))
	for n in WISH.get(p.position,WISH.CM):
		if n in out or used.has(n) and busy >= 3: continue
		out.append(n)
		busy += int(used.has(n))
	var n := 14
	while out.size() < 8:
		if not used.has(n) and n not in out: out.append(n)
		n += 1
	out = out.slice(0,8)
	# One can always be had.
	if out.all(func(x): return used.has(x)): out[7] = range(14,99).filter(func(x): return not used.has(x))[0]
	out.sort()
	return out

static func chance(c, n: int) -> float:
	var who: Dictionary = taken(c).get(n,{})
	if who.is_empty(): return 1.0
	# The better the other one, and the longer the name of the player is unknown, the harder it is.
	return clampf(.45+(c.skill-int(who.rating))*.03+c.Story.fame(c)*.003 if c.Story.active(c) else .4,.10,.90)

static func gift(c) -> int: return 500*maxi(2,roundi(c.wage*.5/500.0))

## Takes a number. Somebody who wears it has to be asked, once, with a present.
static func choose(c, n: int) -> bool:
	if not due(c) or n not in numbers(c): return false
	var p: Dictionary = c.squad()[9]
	var day: Dictionary = p.arrival
	var who: Dictionary = taken(c).get(n,{})
	if who.is_empty():
		p.shirt = n
		day.number = n
		day.erase("no")
		c._save()
		return true
	if day.has("asked"): return false
	day.asked = n
	var r := RandomNumberGenerator.new()
	r.seed = hash(["number",c.season,c.week,c.club,n])
	if r.randf() > chance(c,n):
		day.no = "%s keeps number %d. That is how it is."%[who.name,n]
		c._save()
		return false
	c.earnings -= mini(c.earnings,gift(c))
	var used := taken(c)
	var own := number(p)
	who.shirt = own if not used.has(own) else range(12,99).filter(func(x): return not used.has(x))[0]
	p.shirt = n
	day.number = n
	day.gave = who.name
	c._save()
	return true

static func crowd(c) -> int:
	var day: Dictionary = c.squad()[9].arrival
	var fame: float = c.Story.fame(c) if c.Story.active(c) else 20.0
	var people := (150.0+fame*fame*3.2+int(day.fee)/1000000.0*260.0)*(.35 if day.loan else 1.0)
	return mini(46000,int(people)+hash([c.club,c.season])%97)

## What the supporters will count.
static func aim(c) -> Array:
	var job: String = c.squad()[9].position
	if job in ["GK","CB","LB","RB","DM"]: return ["clean",3,"clean sheets"]
	return ["points",{"ST":6,"LW":5,"RW":5,"AM":5}.get(job,4),"goals and assists"]

static func speak(c, tone: String) -> bool:
	if not due(c) or not WORDS.has(tone) or c.squad()[9].arrival.has("tone"): return false
	var p: Dictionary = c.squad()[9]
	p.arrival.tone = tone
	if not p.arrival.has("number"):
		# Without a choice it is the own number, or the first that nobody wears.
		var used := taken(c)
		p.shirt = number(p) if not used.has(number(p)) else numbers(c).filter(func(n): return not used.has(n))[0]
		p.arrival.number = p.shirt
	match tone:
		"calm":
			c.trust = mini(100,c.trust+4)
			c.Life.shift(c,{"mates":4.0},"Your first words at "+c.club)
		"bold":
			c.Life.shift(c,{"fans":6.0,"press":5.0,"mates":-2.0},"Your first words at "+c.club)
			p.pledge = {"club":c.club,"what":aim(c)[0],"need":aim(c)[1],"have":0,"left":TIME}
		"warm": c.Life.shift(c,{"fans":6.0,"press":1.0},"Your first words at "+c.club)
	c.Legacy.ready(c)
	c.Legacy._story(c,"%s presents %s with number %d in front of %d supporters."%[c.club,p.name,number(p),crowd(c)])
	c._save()
	return true

static func finish(c) -> void:
	if not c.squad()[9].has("arrival"): return
	if due(c) and not c.squad()[9].arrival.has("tone"): speak(c,"calm")
	c.squad()[9].erase("arrival")
	c._save()

## A match for the club. Called with the book of the season.
static func count(c, facts: Dictionary) -> void:
	var p: Dictionary = c.squad()[9]
	var v: Dictionary = p.get("pledge",{})
	if v.is_empty(): return
	if v.club != c.club:
		p.erase("pledge")
		return
	v.left -= 1
	v.have += int(facts.get("goals",0))+int(facts.get("assists",0)) if v.what == "points" else int(int(facts.get("ga",1)) == 0)
	if v.have >= v.need:
		p.erase("pledge")
		c.Skills.of(c)
		p.xp.free += 2
		c.trust = mini(100,c.trust+4)
		c.Life.shift(c,{"fans":9.0,"press":3.0},"You kept your promise to the supporters")
		c.Inbox.send(c,"pledge","A promise kept","You told the supporters that you would deliver, and you have. Two ability points, trust +4.","Story")
	elif v.left <= 0:
		p.erase("pledge")
		c.Life.shift(c,{"fans":-7.0,"press":-2.0},"Your promise to the supporters")
		c.Inbox.send(c,"pledge","They remember your words","%d of %d in %d matches. The supporters had hoped for more."%[v.have,v.need,TIME],"Story")
