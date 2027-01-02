extends RefCounted
## The battle for the place in the eleven. Somebody in the squad wants it, a team mate with a
## name and an ability of their own. Every round both get a mark, from a match or from training,
## and a bar moves between them. It weighs in the selection. Kept in `place` on the player.

const LAST := 4	# no new battle so close to the end of a season
const REST := 9	# rounds of peace after one
const FRIENDS := 3	# helping hands until the two are friends
const DEEDS := {
	"extra":["An extra shift","cone","You stay longer. The bar moves your way, fitness −7."],
	"help":["Give a hand","people","Show them what you know. Team mates and coach like it, the bar moves away from you."],
	"claim":["Ask for the place","whistle","Tell the coach that it is yours. Only works if your last marks were better."]}

static func active(c) -> bool:
	return c.mode == "player" and not c.background and not c.rosters.is_empty() and not c.Contract.unattached(c) and not preload("res://career/academy.gd").active(c)

static func _clock(c) -> int: return c.season*100+c.week

## Everybody on the bench who could play there, the strongest first: {p, level}.
static func depth(c) -> Array:
	var me: Dictionary = c.squad()[9]
	var out := []
	for i in range(11,c.squad().size()):
		var p: Dictionary = c.squad()[i]
		if (p.position == "GK") != (me.position == "GK"): continue
		var off: int = 0 if p.position == me.position else 10 if p.position in c.Selection.COVER.get(me.position,[]) else 14
		out.append({"p":p,"level":int(p.rating)-off})
	out.sort_custom(func(x,y): return x.level > y.level if x.level != y.level else x.p.id < y.p.id)
	return out

static func now(c) -> Dictionary:
	if not active(c): return {}
	var b: Dictionary = c.squad()[9].get("place",{})
	return b if b.get("club","") == c.club else {}

static func rival(c) -> Dictionary:
	var b := now(c)
	if b.is_empty(): return {}
	for p in c.squad(): if p.id == int(b.id): return p
	return {}

## Whether somebody is good enough, or young and promising enough, to want the place.
static func threat(c, row: Dictionary) -> bool:
	var gap: float = row.level-c.skill
	return gap >= -9.0 or row.p.age <= 21 and gap >= -15.0 and int(row.p.potential)-(int(row.p.rating)-int(row.level)) >= c.skill-4.0

## A new round. Ends what has no meaning any more, and begins something new after a while.
static func dawn(c) -> void:
	if not active(c): return
	var p: Dictionary = c.squad()[9]
	if p.has("place") and (now(c).is_empty() or rival(c).is_empty()):
		# One of the two has gone.
		p.erase("place")
		p.place_rest = _clock(c)+3
	if p.has("place") or c.week < 3 or c.week > c.rounds()-LAST or _clock(c) < int(p.get("place_rest",0)) or c.Medical.out(p): return
	for row in depth(c):
		# Somebody who has tried it this season leaves it at that.
		if c.Medical.out(row.p) or not threat(c,row) or row.p.id in _tried(c): continue
		p.place = {"club":c.club,"id":row.p.id,"name":row.p.name,"since":[c.season,c.week],"bar":clampf((c.skill-row.level)*3.0,-30.0,36.0),"log":[],"acted":"","helped":0,"said":""}
		_tried(c).append(row.p.id)
		c.Inbox.send(c,"place","%s wants your place"%row.p.name,"%s, %d overall, age %d. From now on every mark counts for the two of you, in matches and in training."%[row.p.position,row.p.rating,row.p.age],"Place")
		return

## Who has been a rival in this season already.
static func _tried(c) -> Array:
	var t: Dictionary = c.squad()[9].get_or_add("place_tried",{"season":c.season,"ids":[]})
	if int(t.season) != c.season:
		t.season = c.season
		t.ids = []
	return t.ids

## What it means for the selection, in points of ability.
static func pull(c) -> float:
	if not active(c): return 0.0
	var b := now(c)
	if not b.is_empty(): return float(b.bar)*.03
	var won: Dictionary = c.squad()[9].get("place_won",{})
	return 2.0 if won.get("club","") == c.club and won.get("season",0) == c.season else 0.0

static func _training(c, p: Dictionary, more := 0.0) -> float:
	var r := RandomNumberGenerator.new()
	r.seed = hash(["training",p.id,c.season,c.week])
	return 6.3+r.randf()*1.6+(float(p.rating)-c.skill)*.03+more

## After a league match, while everybody's marks of the round are still there.
static func after(c, minutes: int, rating: float) -> void:
	var b := now(c)
	var other := rival(c)
	if b.is_empty() or other.is_empty(): return
	var row: int = c.weekly.find_custom(func(r): return r.id == other.id)
	# Somebody who gets a chance at last plays for their life.
	var theirs: float = float(c.weekly[row].rating)+.3 if row >= 0 else _training(c,other)
	var mine: float = rating if minutes > 0 else _training(c,c.squad()[9],.4 if c.trained else 0.0)
	# In goal marks are lower than elsewhere, but training is not.
	if c.Keeper.mine(c):
		if minutes > 0: mine += .7
		if row >= 0: theirs += .7
	b.bar = clampf(float(b.bar)+(mine-theirs)*(13.0 if minutes > 0 else 10.0)+(2.0 if c.trained else 0.0),-100.0,100.0)
	b.log.push_front({"week":c.week,"mine":snappedf(mine,.1),"theirs":snappedf(theirs,.1),"played":minutes > 0,"they":row >= 0})
	if b.log.size() > 6: b.log.pop_back()
	_settle(c,b)

static func _settle(c, b: Dictionary) -> void:
	var p: Dictionary = c.squad()[9]
	if b.bar >= 100.0:
		c.Skills.of(c)
		p.xp.free += 2
		c.trust = mini(100,c.trust+8)
		c.Life.shift(c,{"mates":2.0,"fans":2.0},"You won the battle for your place")
		p.place_won = {"club":c.club,"season":c.season}
		p.places_won = int(p.get("places_won",0))+1
		c.Inbox.send(c,"place won","The place is yours","%s has accepted it for now. Two ability points, trust +8, and you are first choice for the rest of the season."%b.name,"Place")
		c.Pathway.milestone(c,"Won the battle with %s"%b.name)
		_end(c)
	elif b.bar <= -100.0:
		c.trust = maxi(0,c.trust-8)
		c.Skills.gain(c,40.0)
		c.Inbox.send(c,"place lost","%s is ahead of you"%b.name,"The coach has decided for now. Trust −8. You have learned something from it, and there will be another chance.","Place")
		_end(c)

static func _end(c) -> void:
	c.squad()[9].erase("place")
	c.squad()[9].place_rest = _clock(c)+REST

# ---- what the player can do, once a round ----

static func ready(c) -> bool:
	var b := now(c)
	return not b.is_empty() and b.acted != str(_clock(c))

static func averages(b: Dictionary) -> Array:
	var last: Array = b.log.slice(0,3)
	if last.is_empty(): return [0.0,0.0]
	return ["mine","theirs"].map(func(k): return last.reduce(func(sum,r): return sum+float(r[k]),0.0)/last.size())

static func act(c, deed: String) -> bool:
	if not ready(c) or not DEEDS.has(deed): return false
	var b := now(c)
	if deed == "extra" and c.fitness < 60: return false
	if deed == "claim" and b.log.is_empty(): return false
	b.acted = str(_clock(c))
	match deed:
		"extra":
			c.fitness = maxi(45,c.fitness-7)
			c.squad()[9].fitness = c.fitness
			b.bar += 9.0
			b.said = "The floodlights were already off when you left. It was noticed."
		"help":
			b.helped = int(b.helped)+1
			b.bar -= 5.0
			c.trust = mini(100,c.trust+2)
			c.Life.shift(c,{"mates":4.0},"You helped %s"%b.name)
			b.said = "%s listens, and the coach has seen it."%b.name
			if b.helped >= FRIENDS:
				c.Skills.of(c)
				c.squad()[9].xp.free += 1
				c.trust = mini(100,c.trust+4)
				c.Inbox.send(c,"place friends","No rivals any more","You and %s train together now and make each other better. One ability point, trust +4."%b.name,"Place")
				c.Pathway.milestone(c,"Turned a rival into a friend")
				_end(c)
				c._save()
				return true
		"claim":
			var means := averages(b)
			if means[0] > means[1]+.15:
				b.bar += 13.0
				b.said = "The coach nods. The marks of the last weeks speak for you."
			else:
				b.bar -= 8.0
				c.trust = maxi(0,c.trust-4)
				b.said = "The coach shows you the marks of the last weeks. Trust −4."
	b.bar = clampf(b.bar,-100.0,100.0)
	_settle(c,b)
	c._save()
	return true
