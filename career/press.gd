extends RefCounted
## Interviews: which questions fit what has just happened, and what the answers
## change. The script is data/interviews.json.

const Life := preload("res://career/life.gd")
const PATH := "res://data/interviews.json"
static var pool := []

# What an answer does, in the order calm, bold, sharp, and exceptions by occasion.
const USUAL := [{"mates":2.4,"trust":1,"fans":.6},{"fans":2.6,"press":2.0,"mates":-1.0},{"press":2.6,"fans":.8,"mates":-.8}]
const CASES := {
	"bad":[{"trust":1,"mates":1.0},{"fans":-1.5,"press":2.5},{"fans":2.5,"trust":1}],
	"loss":[{"mates":2.5,"trust":1},{"fans":1.0,"press":2.0,"mates":-1.0},{"fans":2.6,"mates":-1.6,"press":1.5}],
	"heavy_loss":[{"mates":2.0,"fans":1.5},{"fans":-2.5,"press":3.0},{"fans":3.4,"mates":-2.6,"trust":-1,"press":2.0}],
	"derby_loss":[{"fans":2.6,"mates":1.5},{"fans":2.0,"press":2.0},{"fans":3.0,"mates":-2.0,"press":1.5}],
	"derby_win":[{"fans":3.0,"mates":2.0},{"fans":4.0,"press":2.5},{"fans":2.6,"press":2.5}],
	"derby_goal":[{"mates":3.0,"fans":2.0},{"fans":4.0,"press":2.0,"mates":-.8},{"fans":1.2,"press":2.0}],
	"final_win":[{"mates":5.0,"fans":2.5,"trust":2},{"fans":4.5,"press":3.5},{"fans":4.0,"press":3.0,"mates":1.5}],
	"title":[{"mates":5.0,"fans":3.0,"trust":2},{"fans":4.5,"press":3.5},{"fans":4.0,"press":3.0,"mates":1.5}],
	"final_loss":[{"mates":4.5,"trust":1},{"fans":3.0,"press":2.0},{"fans":2.0,"mates":1.0}],
	"red":[{"mates":2.5,"trust":3},{"fans":1.5,"trust":-1,"press":1.5},{"press":3.5,"trust":-2,"fans":1.0}],
	"sub":[{"trust":2,"mates":1.5},{"fans":1.5,"trust":-1,"press":1.0},{"press":3.0,"trust":-3}],
	"sub_good":[{"trust":2,"mates":2.0},{"fans":2.0,"press":1.5},{"press":2.0,"trust":-1,"fans":1.0}],
	"transfer":[{"fans":3.0,"mates":1.5,"trust":1},{"press":3.5,"fans":-2.0},{"press":3.0,"fans":-3.0,"trust":-1}],
	"contract":[{"mates":1.0,"trust":1},{"press":2.5,"trust":-1},{"press":2.5,"fans":1.5,"trust":-1}],
	"cup_out":[{"mates":2.0},{"fans":2.0,"press":1.5},{"fans":2.2,"mates":-.5}],
	"captain":[{"mates":3.5,"trust":1},{"fans":2.0,"press":1.5},{"mates":1.5,"press":1.5}]}

static func _load() -> void:
	if pool.is_empty(): pool = JSON.parse_string(FileAccess.get_file_as_string(PATH)).questions

## Occasions of a match, from the facts that career/life.gd received.
static func occasions(c, f: Dictionary) -> Array:
	var p: Dictionary = c.squad()[9]
	var life: Dictionary = Life.of(c)
	var row: Dictionary = c.legacy.get("lifetime",{}).get(p.id,{})
	var gap: int = f.gf-f.ga
	var out := []
	var add := func(ok: bool, name: String): if ok: out.append(name)
	add.call(f.get("title",false),"title")
	add.call(f.get("won_cup",false),"final_win")
	add.call(f.get("final",false) and not f.get("won",false),"final_loss")
	add.call(not f.get("cup",false) and row.get("apps",0) == 1,"debut")
	add.call(f.get("red",false),"red")
	add.call(f.goals >= 3,"hattrick")
	add.call(f.get("dry",0) >= 6 and f.goals > 0 and p.position in ["ST","LW","RW","AM"],"drought_end")
	add.call(f.get("derby",false) and gap > 0,"derby_win")
	add.call(f.get("derby",false) and gap < 0,"derby_loss")
	add.call(f.get("derby",false) and f.goals > 0 and gap >= 0,"derby_goal")
	add.call(f.get("missed",false),"pen_miss")
	add.call(f.get("pens",false) and f.get("won",false),"pens_win")
	add.call(f.goals == 2,"brace")
	add.call(f.goals > 0 and gap == 1,"winner")
	add.call(f.goals == 1 and gap >= 0,"goal")
	add.call(f.assists > 0 and f.goals == 0 and gap >= 0,"assist")
	add.call(f.get("best",false) and gap >= 0,"motm")
	add.call(f.rating < 5.8 and not f.get("red",false),"bad")
	if f.get("keeper",false):
		add.call(f.get("pen_saves",0) > 0,"pen_saved")
		add.call(f.get("clean",false),"clean")
		add.call(f.get("saves",0) >= 5 and gap >= -1,"wall")
		add.call(f.get("conceded",0) >= 3,"leaky")
		add.call(f.get("clean",false) and f.get("saves",0) <= 1,"idle")
		add.call(true,"post")
	add.call(gap >= 4,"big_win")
	add.call(gap <= -4,"heavy_loss")
	add.call(gap > 0 and gap < 4,"win")
	add.call(gap < 0 and gap > -4,"loss")
	add.call(gap == 0 and f.gf > 0,"draw")
	add.call(gap == 0 and f.gf == 0,"goalless")
	add.call(c.legacy.get("current",{}).get(p.id,{}).get("streak",0) >= 4 and f.goals > 0,"run")
	add.call(f.get("dry",0) >= 6 and f.goals == 0 and p.position in ["ST","LW","RW","AM"],"drought")
	add.call(p.get("clubs_served",[]).has(f.opponent),"former")
	add.call(f.get("cup",false) and f.get("over",false) and f.get("won",false) and not f.get("final",false),"cup_through")
	add.call(f.get("cup",false) and f.get("over",false) and not f.get("won",false) and not f.get("final",false),"cup_out")
	add.call(f.get("europe",false),"europe")
	add.call(f.get("leg",0) == 1,"first_leg")
	add.call(f.minutes <= 45 and f.goals+f.assists > 0,"sub_good")
	add.call(f.minutes <= 45 and f.goals+f.assists == 0 and not f.get("red",false),"sub")
	add.call(c.offers.size() > 0 and not c.signed,"transfer")
	add.call(c.years == 1 and c.week > c.rounds()*.55 and not p.has("loan"),"contract")
	add.call(Life.captain(c) and life.get("led",-1) != p.captain,"captain")
	add.call(f.get("back",0) >= 4,"return")
	if not f.get("cup",false) and c.week > c.rounds()*.4 and c.week <= c.rounds():
		var spot: int = c.standings().find_custom(func(r): return r.name == c.club)+1
		add.call(spot == 1,"top")
		add.call(spot > c.CLUBS.size()-3,"bottom")
	add.call(p.age <= 19 and f.rating >= 7.0,"young")
	add.call(p.age >= 32,"veteran")
	out.append("any")
	# With the national team nobody asks about the club.
	if f.get("nation",false): out = out.filter(func(name): return name not in ["transfer","contract","captain","former","run","drought","drought_end","debut","top","bottom","return","win","any","big_win","heavy_loss"] and not (f.get("over",false) and name in ["draw","goalless"]))
	return out

## Questions after a match, none most of the time. how: 0 as often as written,
## 1 big moments only, 2 never.
static func due(c, f: Dictionary, how := 0) -> Array:
	if how == 2 or not Life.active(c) or f.is_empty() or not f.get("played",false) or f.minutes <= 0 or c.Contract.unattached(c) and not f.get("nation",false): return []
	_load()
	var life: Dictionary = Life.of(c)
	var there := occasions(c,f)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([c.season,c.week,c.club,f.opponent,f.gf,f.ga,"press"])
	var hands: bool = f.get("keeper",false)
	var list := pool.filter(func(q): return q.when in there and q.id not in life.asked and q.get("for","") != ("field" if hands else "gk"))
	list.sort_custom(func(a,b): return a.weight > b.weight)
	if list.is_empty(): return []
	var top: int = list[0].weight
	# The better known, the more often somebody holds out a microphone.
	var known: float = .55+life.press/110.0
	if top < 3 and (how == 1 or life.get("rest",0) > 0 and top < 2 or rng.randf() > (.55 if top == 2 else .24)*known):
		life.rest = maxi(0,int(life.get("rest",0))-1)
		return []
	var first := list.filter(func(q): return q.weight == top)
	var out := [first[rng.randi()%first.size()]]
	var second := list.filter(func(q): return q.when != out[0].when and q.weight < 4)
	if not second.is_empty() and rng.randf() < (.75 if top >= 3 else .4): out.append(second[mini(second.size()-1,rng.randi()%6)])
	for q in out:
		life.asked.append(q.id)
		if q.when == "captain": life.led = c.squad()[9].captain
	while life.asked.size() > 26: life.asked.pop_front()
	life.rest = 1
	return out

static func effects(q: Dictionary, tone: int) -> Dictionary: return CASES.get(q.when,USUAL)[tone]

static func answer(c, q: Dictionary, tone: int) -> Dictionary:
	var life: Dictionary = Life.of(c)
	var before: String = Life.nature(life)
	life[Life.TONES[tone]] += 1
	var done: Dictionary = Life.shift(c,effects(q,tone),"Interview: “%s”"%q.answers[tone])
	var now: String = Life.nature(life)
	if now != before and now != "" and not life.get("named",[]).has(now):
		life.get_or_add("named",[]).append(now)
		c.Pathway.milestone(c,"Known as "+Life.NATURE[now][0].to_lower())
		done.nature = now
	return done
