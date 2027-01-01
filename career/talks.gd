extends RefCounted
## What the player asks of the coach. One talk in a round. The coach says yes or no by what
## he has seen, never by chance, and remembers what was said. Kept in `talks` on the player.

const TOPICS := {
	"start":["Let me start","whistle"],
	"rest":["I need a rest","heart"],
	"advice":["What am I missing?","chart"],
	"promise":["You can count on me","star"]}
const GAMES := 4	# matches for a promise
const KEPT := 12
const BROKEN := 8
const KEY := {"GK":["defending","control","finishing"],"CB":["defending","stamina","passing"],"LB":["defending","pace","stamina"],"RB":["defending","pace","stamina"],"DM":["defending","passing","stamina"],"CM":["passing","control","stamina"],"AM":["passing","control","finishing"],"LW":["pace","control","finishing"],"RW":["pace","control","finishing"],"ST":["finishing","pace","control"]}

static func active(c) -> bool: return c.mode == "player" and not c.background and not c.Contract.unattached(c) and not preload("res://career/academy.gd").active(c)

static func of(c) -> Dictionary: return c.squad()[9].get_or_add("talks",{})

static func _now(c) -> String: return str([c.season,c.week,c.competition_key,c.club_id])

static func spoken(c) -> bool: return of(c).get("when","") == _now(c)

## How much he would bend to let somebody start. Form and trust speak for them.
static func _credit(c) -> float: return clampf(4.0+(c.form-6.5)*4.0+(c.trust-50)*.06,0.0,10.0)

## Why it makes no sense to ask now, or nothing.
static func why(c, topic: String) -> String:
	if spoken(c): return "You have talked this round"
	var plan: Dictionary = c.match_plan()
	match topic:
		"start":
			if plan.role == "Starter": return "You start already"
			if plan.role == "Omitted": return "Not available for the next match"
		"rest":
			if plan.role == "Omitted": return "You do not play anyway"
			if c.fitness >= 95: return "You are fresh"
		"promise":
			if of(c).has("promise"): return "Keep the one you gave first"
	return ""

## What is asked for, in one line.
static func words(c, topic: String) -> String:
	match topic:
		"start": return "Form and trust decide. Play badly and it costs trust"
		"rest": return "Miss the next match, +20 fitness"+("" if c.fitness < 80 else ", −2 trust")
		"advice": return "He names one ability. Its next session counts twice"
		"promise": return "%s in your next %d matches, +%d or −%d trust"%[_target(c)[1],GAMES,KEPT,BROKEN]
	return ""

static func _target(c) -> Array:
	var job: String = c.squad()[9].position
	if job == "GK": return [2,"Two clean sheets"]
	if job in ["CB","LB","RB","DM"]: return [3,"Three ratings of 7.0"]
	return [4 if job == "ST" else 3,"%s goals and assists"%("Four" if job == "ST" else "Three")]

static func say(c, topic: String) -> String:
	if not active(c) or not TOPICS.has(topic) or why(c,topic) != "": return ""
	var t := of(c)
	t.when = _now(c)
	var said := ""
	match topic:
		"start":
			var credit := _credit(c)
			var plan: Dictionary = c.match_plan()
			if c.fitness >= 70 and c.trust >= 40 and plan.score+credit >= 0.0:
				t.start = {"when":_now(c),"much":credit}
				said = "Fine. You start. Show me that I was right."
			else:
				c.trust = maxi(0,c.trust-1)
				said = "You are too tired for that." if c.fitness < 70 else "I do not trust you enough yet. Work for it." if c.trust < 40 else "Not now. %s is ahead of you. Get your form up first."%plan.rival
		"rest":
			t.rest = _now(c)
			if c.fitness >= 80: c.trust = maxi(0,c.trust-2)
			said = "All right, you have the day off. Come back fresh."
		"advice":
			var p: Dictionary = c.squad()[9]
			var list: Array = KEY.get(p.position,KEY.CM).filter(func(k): return p[k] < mini(99,p.potential+4))
			if list.is_empty(): said = "Nothing. Just keep going."
			else:
				list.sort_custom(func(a,b): return p[a] < p[b])
				t.hint = list[0]
				said = "%s. Work on that, I will stay behind with you."%c.Keeper.label(p,list[0])
		"promise":
			t.promise = {"need":_target(c)[0],"have":0,"left":GAMES,"club":c.club_id,"key":c.competition_key}
			said = "I will hold you to that."
	t.said = said
	c._save()
	return said

## For the selection: no match at all, or that much more in favour.
static func rests(c) -> bool: return of(c).get("rest","") == _now(c)
static func pull(c) -> float:
	var s: Dictionary = of(c).get("start",{})
	return s.much if s.get("when","") == _now(c) else 0.0

## Twice as much from the session he spoke of, once.
static func taught(c, key: String) -> bool:
	if of(c).get("hint","") != key: return false
	of(c).erase("hint")
	return true

## After a league match, before the week moves on.
static func after(c, minutes: int, made: int, rating: float, conceded: int) -> void:
	if not active(c): return
	var t := of(c)
	if rests(c): c.fitness = mini(100,c.fitness+20)
	elif pull(c) > 0.0 and minutes > 0:
		var good := rating >= 6.8
		c.trust = clampi(c.trust+(3 if good else -3 if rating < 6.3 else 0),0,100)
		if rating >= 6.8 or rating < 6.3: c.Inbox.send(c,"talk start","You got your start","That was worth it. +3 trust." if good else "That was not enough. −3 trust.","Coach")
	t.erase("rest")
	t.erase("start")
	if not t.has("promise"): return
	var w: Dictionary = t.promise
	if w.club != c.club_id or w.key != c.competition_key:
		t.erase("promise")
		return
	if minutes <= 0: return
	w.left -= 1
	match c.squad()[9].position:
		"GK": w.have += int(conceded == 0 and minutes >= 60)
		"CB","LB","RB","DM": w.have += int(rating >= 7.0)
		_: w.have += made
	if w.have >= w.need:
		c.trust = mini(100,c.trust+KEPT)
		c.Skills.gain(c,60.0)
		c.Inbox.send(c,"promise kept","A promise kept","You said it and you did it. +%d trust and experience."%KEPT,"Coach")
		c.Pathway.milestone(c,"Kept a promise to the coach")
		t.erase("promise")
	elif w.left <= 0:
		c.trust = maxi(0,c.trust-BROKEN)
		c.Inbox.send(c,"promise broken","A promise broken","%d of %d. Words are easy. −%d trust."%[w.have,w.need,BROKEN],"Coach")
		t.erase("promise")
