extends RefCounted
## The book of a season: every match the created player was in, with the mark for it. At the
## end it is read out, with a verdict, points for it and a plan for the summer. Kept in
## `book` on the player.

const Tour := preload("res://career/tournaments.gd")
const LEAST := 5	# matches for a verdict
const KEEP := 25	# seasons in the book
const KINDS := {"league":"League","cup":"Cup","nation":"Country","youth":"Academy"}
## What a summer can be used for: name, picture, what it brings.
const PLANS := {
	"work":["Work on yourself","cone","+2 in your two weakest abilities for your position, and a little overall. You start with fitness 86."],
	"rest":["Get away from it all","heart","You start fresh and with form 7.2, which is good for a first boost."],
	"people":["Be seen","people","More supporters, team mates and media on your side, and two weeks of wages from a tour."]}
const GRADES := [[88,"A+",4,"A season people will talk about."],[74,"A",3,"One of the best at what they do."],[60,"B",2,"A good season. There is more to come."],[44,"C",1,"Solid, with ups and downs."],[28,"D",0,"Not enough. Next year has to be better."],[-999,"E",0,"A season to forget."]]

static func active(c) -> bool: return c.mode == "player" and not c.background

static func of(c) -> Dictionary:
	var p: Dictionary = c.squad()[9]
	if not p.get("book") is Dictionary: p.book = {"season":c.season,"rows":[],"start":snappedf(c.skill,.1),"past":[]}
	elif p.book.season != c.season:
		p.book.season = c.season
		p.book.rows = []
		p.book.start = snappedf(c.skill,.1)
	return p.book

## One match. `facts` is the line that tells everybody else about it.
static func note(c, kind: String, facts: Dictionary) -> void:
	if not active(c) or int(facts.get("minutes",90)) <= 0: return
	if kind in ["league","cup"]:
		c.Arrival.count(c,facts)
		c.Legend.count(c,facts)
	var b := of(c)
	b.rows.append({"week":mini(c.week,c.rounds()),"kind":kind,"other":str(facts.get("opponent","")),"gf":int(facts.get("gf",0)),"ga":int(facts.get("ga",0)),
		"goals":int(facts.get("goals",0)),"assists":int(facts.get("assists",0)),"saves":int(facts.get("saves",0)),"rating":snappedf(float(facts.get("rating",6.5)),.1)})

static func sum_of(rows: Array) -> Dictionary:
	var out := {"apps":rows.size(),"goals":0,"assists":0,"saves":0,"clean":0,"wins":0,"average":0.0,"best":-1}
	for i in rows.size():
		var r: Dictionary = rows[i]
		for key in ["goals","assists","saves"]: out[key] += r[key]
		out.clean += int(r.ga == 0)
		out.wins += int(r.gf > r.ga)
		out.average += r.rating/rows.size()
		if out.best < 0 or r.rating+r.goals*.01 > rows[out.best].rating+rows[out.best].goals*.01: out.best = i
	out.average = snappedf(out.average,.01)
	return out

## How good it was, as points from 0 to about 110. Around 58 is an ordinary season for somebody
## who starts every week. Goalkeepers get lower marks than others, so they have a scale of their own.
static func points(c, s: Dictionary, prizes: int) -> float:
	var job: String = c.squad()[9].position
	var goalie := job == "GK"
	var hoped: float = {"GK":.28,"ST":1.1,"LW":.85,"RW":.85,"AM":.85,"CM":.70,"DM":.40,"LB":.35,"RB":.35,"CB":.30}.get(job,.6)
	# The youth of others is easier to beat.
	if s.get("young",false): hoped *= 1.3
	var made: float = (s.clean if goalie else s.goals+s.assists*.8)/maxf(1.0,s.apps)
	var mark: float = clampf(30.0+(s.average-(6.5 if goalie else 7.35))*38.0,0.0,58.0)
	return mark+clampf(made/hoped,0.0,1.6)*16.0+minf(18.0,prizes*9.0)+(8.0 if c.target_met else 0.0)+minf(6.0,s.apps*.2)

static func grade(value: float) -> Array:
	for g in GRADES: if value >= g[0]: return g
	return GRADES[-1]

## The season is over. Called before anything of it is forgotten.
static func close(c, rank: int) -> void:
	if not active(c): return
	var b := of(c)
	# One that nobody has looked at goes into the book as it is.
	if b.has("review"): _file(b,"")
	var s := sum_of(b.rows)
	var young: bool = preload("res://career/academy.gd").active(c)
	if young or c.Contract.unattached(c): rank = 0
	var prizes: int = int(rank == 1)+Tour.honours(c).filter(func(h): return h.season == c.season and h.kind != "league").size()
	s.young = young
	var g := grade(points(c,s,prizes))
	var told: bool = s.apps >= LEAST
	var row := {"season":c.season,"club":c.club,"rank":rank,"start":b.start,"end":snappedf(c.skill,.1),"prizes":prizes,"grade":g[1] if told else "","points":g[2] if told else 0,"words":g[3] if told else "Too few matches for a verdict."}
	row.merge(s)
	row.line = b.rows
	b.review = row
	b.season = c.season+1
	b.rows = []
	b.start = row.end

static func due(c) -> bool: return active(c) and of(c).has("review")

static func before(c) -> Dictionary:
	var past: Array = of(c).past
	return past[0] if past.size() else {}

## The book is closed: points, the plan, and a clean page.
static func finish(c, plan: String) -> void:
	if not due(c) or not PLANS.has(plan): return
	var b := of(c)
	var p: Dictionary = c.squad()[9]
	c.Skills.of(c)
	p.xp.free += int(b.review.points)
	match plan:
		"work":
			for key in weakest(c): p[key] = mini(mini(99,int(p.potential)+4),int(p[key])+2)
			c._improve(.8)
			c.fitness = mini(c.fitness,86)
			p.fitness = c.fitness
		"rest":
			c.form = maxf(c.form,7.2)
			c.fitness = 100
			p.fitness = 100
		"people":
			c.Life.shift(c,{"fans":6.0,"mates":4.0,"press":6.0},"A summer in public")
			c.earnings += c.wage*2
	_file(b,plan)
	if b.rows.is_empty(): b.start = snappedf(c.skill,.1)
	c._save()

static func _file(b: Dictionary, plan: String) -> void:
	var row: Dictionary = b.review
	# Of old seasons only the sums and the best match stay.
	row.top = row.line[row.best] if row.best >= 0 else {}
	row.erase("line")
	row.erase("words")
	row.plan = plan
	b.past.push_front(row)
	if b.past.size() > KEEP: b.past.pop_back()
	b.erase("review")

static func weakest(c) -> Array:
	var p: Dictionary = c.squad()[9]
	var list: Array = c.Talks.KEY.get(p.position,c.Talks.KEY.CM).duplicate()
	list.sort_custom(func(x,y): return p[x] < p[y])
	return list.slice(0,2)
