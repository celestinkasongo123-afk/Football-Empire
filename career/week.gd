extends RefCounted
## The days between two matches. The club fills the mornings, the player the
## afternoons. A plan is kept from week to week, so nobody has to do this again and
## again. Whoever never opens the page lives exactly as before.
##
## On the player: `plan` is what happens 1 to 6 days before a match, `week` what has
## been done so far, `boost` what helps in the next match.

const Tour = preload("res://career/tournaments.gd")
const Story = preload("res://career/story.gd")
const Skills = preload("res://career/skills.gd")
const Agenda = preload("res://career/agenda.gd")
const LONG := 7
const STEP := .25	# of a point, for one extra session
const EARNED := [.15,.25,.36,.5]	# the same when it was played: no medal, bronze, silver, gold
const DEAD := [.2,.35,.45,.6]	# help for dead balls in the next match

# Name, icon, what it brings, group, and how often a week
const ACTS := {
	"free":["Free afternoon","clock","+2 fitness","Rest",9],
	"rest":["Rest","heart","+6 fitness","Rest",9],
	"physio":["Physio and ice bath","heart","+10 fitness, once a week","Rest",1],
	"hobby":["Something else","star","A little better form","Rest",2],
	"finishing":["Extra finishing","target","A quarter of a point, −8 fitness","Work",3],
	"passing":["Extra passing","ball","A quarter of a point, −8 fitness","Work",3],
	"control":["Extra ball control","forward","A quarter of a point, −8 fitness","Work",3],
	"pace":["Extra sprints","speed","A quarter of a point, −9 fitness","Work",3],
	"defending":["Extra defending","shield","A quarter of a point, −8 fitness","Work",3],
	"stamina":["Extra endurance","chart","A quarter of a point, −9 fitness","Work",3],
	"video":["Study the opponent","search","Reads passes and sees gaps in the next match","Match",1],
	"setpieces":["Free kicks and penalties","whistle","Exact dead balls in the next match, −3 fitness","Match",1],
	"coach":["Talk to the coach","talk","+2 trust","People",1],
	"friend":["Time with your friend","people","Closer to your friend","People",2],
	"mentor":["Lesson from your mentor","cap","Closer to your mentor, a little experience","People",2],
	"kid":["Help your student","cap","Closer to your student","People",2],
	"family":["Call home","person","Closer to your family","People",2],
	"night":["A night out","star","Team mates and form up, −9 fitness, and it can be noticed","People",1],
	"media":["Interviews","news","The media like it","Outside",1],
	"sponsor":["Appointment of a sponsor","file","Money, −3 fitness","Outside",1],
	"community":["Visit a school or a clinic","people","Supporters like it","Outside",1],
	"language":["Language lesson","globe","Twelve lessons, then the team understands you","Future",3],
	"role":["New position","tactics","Closer to the position you are learning, −5 fitness","Future",3],
	"course":["Coaching course","cap","Sixteen evenings to a licence, from the age of 27","Future",2]}
# Fitness: a night's sleep and what the club does, then the afternoon.
const CLUB := {"nation":0,"camp":0,"train":0,"recovery":5,"tactics":1,"final":1,"off":4,"rehab":3,"alone":1,"school":1,"cup":0}
const OWN := {"free":2,"rest":6,"physio":10,"sponsor":-3,"night":-9,"setpieces":-3,"finishing":-8,"passing":-8,"control":-8,"defending":-8,"pace":-9,"stamina":-9,"role":-5}
const GAMES := ["cup","nation"]	# days that belong to a match
const AWAY := ["coach","night","sponsor","community","course","language","role"]	# not possible at a camp of the country
const MATCH := 14	# what 90 minutes cost somebody who plans
const GROUPS := ["Rest","Work","Match","People","Outside","Future"]
const LESSONS := 12
# What work and preparation are called between the posts, see keeper.gd for the abilities.
const HANDS := {"finishing":"Extra dives","passing":"Extra kicks and throws","control":"Extra handling","pace":"Extra sprints","defending":"Extra reflexes","stamina":"Extra positioning","setpieces":"Corners and penalties"}
const GIFTS := {"setpieces":"Wins crosses and reads penalties in the next match, −3 fitness","video":"Reads shots and penalties in the next match"}
const PLAYED := {"finishing":"duels","passing":"throws","control":"claims","pace":"pace","defending":"stops","stamina":"spot"}
const EVENINGS := 16
# Plans to start from: 1 to 6 days before the match.
const PRESETS := [["Fresh legs",["rest","physio","hobby","rest","video","rest"]],["Balanced",["rest","video","physio","*","family","*"]],["Hard work",["rest","*","*","+","physio","+"]],["People first",["rest","family","friend","mentor","community","friend"]],["Match winner",["rest","video","setpieces","physio","*","rest"]],["New position",["rest","role","physio","rest","role","rest"]]]
const SPEAKS := {"English":["England","Scotland","Wales","Republic of Ireland","Ireland","Northern Ireland","USA","United States","Canada","Australia","New Zealand","Nigeria","Ghana","Jamaica","Trinidad and Tobago","South Africa","Zambia","Zimbabwe","Kenya","Uganda","Sierra Leone","Liberia","Gambia","Malta","Guyana"],
	"Spanish":["Spain","Argentina","Mexico","Colombia","Uruguay","Paraguay","Chile","Peru","Ecuador","Venezuela","Bolivia","Costa Rica","Honduras","Panama","Guatemala","El Salvador","Nicaragua","Cuba","Dominican Republic","Equatorial Guinea"],
	"German":["Germany","Austria","Switzerland","Liechtenstein"],"Italian":["Italy","San Marino"],"French":["France","Belgium","Senegal","Ivory Coast","Côte d'Ivoire","Cameroon","Mali","Guinea","Burkina Faso","Benin","Togo","Gabon","Congo","DR Congo","Haiti","Madagascar","Niger","Chad","Luxembourg","Monaco"],
	"Portuguese":["Portugal","Brazil","Angola","Mozambique","Cape Verde","Guinea-Bissau"],"Dutch":["Netherlands","Suriname","Belgium","Curaçao"],"Arabic":["Morocco","Algeria","Egypt","Tunisia","Libya","Saudi Arabia","Qatar","United Arab Emirates","Iraq","Jordan","Syria","Lebanon","Oman","Kuwait","Bahrain","Sudan"],
	"Greek":["Greece","Cyprus"],"Turkish":["Turkey"],"Japanese":["Japan"],"Chinese":["China","China PR"]}

static var words := {}

static func _load() -> void:
	if words.is_empty(): words = JSON.parse_string(FileAccess.get_file_as_string("res://data/week.json"))

static func active(c) -> bool: return Story.active(c)
static func _academy(c) -> bool: return preload("res://career/academy.gd").active(c)

# ---- the calendar ----

## Day of the match as a number, as in universe.gd.
static func _day(c, week: int) -> int: return c.Universe.day(c.league_id,week,c.club_id)

## How many days there are, the day of the match included.
static func length(c) -> int:
	if c.week <= 1: return LONG
	return clampi(_day(c,c.week)-_day(c,c.week-1),3,LONG)

static func date(c, before: int) -> Dictionary:
	var unix: int = (20454+_day(c,c.week)-before)*86400
	return Time.get_date_dict_from_unix_time(unix)

static func label(c, before: int) -> String:
	var d := date(c,before)
	return "%d %s"%[d.day,["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"][d.month-1]]

static func weekday(c, before: int) -> String: return ["Sunday","Monday","Tuesday","Wednesday","Thursday","Friday","Saturday"][date(c,before).weekday]

## What the club has planned: kind and words, for a number of days before the match.
static func club(c, before: int) -> Array:
	if before == 0: return ["match","Match"]
	if c.Contract.unattached(c): return ["alone","On your own"]
	var far := length(c)-before	# days since the last match
	var game := Agenda.on(c,before)
	if not game.is_empty(): return ["nation" if game.kind in ["nation","friendly"] else "cup",game.name]
	if c.squad()[9].has("hurt"): return ["rehab","Rehabilitation"]
	# The country calls its players together the day before.
	var trip := Agenda.on(c,before-1) if before > 1 else {}
	if not trip.is_empty() and trip.kind in ["nation","friendly"]: return ["camp","With %s"%trip.mine]
	if _academy(c) and before in [3,5]: return ["school","School, then training"]
	if before == 1: return ["final","Last session"]
	if far == 1 and c.week > 1: return ["recovery","Recovery"]
	if before == 2: return ["tactics","Tactics"]
	if length(c) >= 6 and before == 4: return ["off","Day off"]
	return ["train","Team training"]

## The first other match of the week, played or not.
static func cup_night(c) -> Dictionary:
	var all := Agenda.matches(c)
	return {} if all.is_empty() else {"before":all[0].before,"name":all[0].name,"against":all[0].other}

## Afternoons that belong to the player.
static func slots(c) -> Array:
	var out := []
	for before in range(length(c)-1,0,-1): if club(c,before)[0] not in GAMES: out.append(before)
	return out

# ---- the plan ----

static func planned(c) -> bool: return c.squad()[9].get("plan") is Array and c.squad()[9].plan.size() == LONG

static func title(c, id: String) -> String:
	if id == "role" and c.Roles.learning(c) != "": return "New position: "+c.Roles.learning(c)
	return HANDS.get(id,ACTS[id][0]) if c.Keeper.mine(c) else ACTS[id][0]

static func gift(c, id: String) -> String:
	if id == "role" and c.Roles.learning(c) != "": return "You know %d %% of the position of %s, −5 fitness"%[roundi(c.Roles.know(c.squad()[9],c.Roles.learning(c))),c.Roles.a_word(c.Roles.learning(c))]
	return GIFTS.get(id,ACTS[id][2]) if c.Keeper.mine(c) else ACTS[id][2]

## The drill that belongs to an afternoon of work.
static func game_of(c, id: String) -> String: return PLAYED.get(id,id) if c.Keeper.mine(c) else id

static func act(c, before: int) -> String:
	var id: String = c.squad()[9].plan[before] if planned(c) else "free"
	return id if ACTS.has(id) else "free"

## The part of the game somebody of this position works on.
static func suits(c, second := false) -> String:
	var by: Array = {"GK":["defending","finishing"],"ST":["finishing","control"],"LW":["control","pace"],"RW":["control","pace"],"AM":["passing","finishing"],"CM":["passing","stamina"],"DM":["defending","passing"],"CB":["defending","pace"],"LB":["defending","stamina"],"RB":["defending","stamina"]}.get(c.squad()[9].position,["passing","control"])
	return by[int(second)]

static func set_act(c, before: int, id: String, keep := true) -> void:
	var p: Dictionary = c.squad()[9]
	if not planned(c):
		p.plan = []
		for i in LONG: p.plan.append("free")
	p.plan[before] = id
	if keep: c._save()

static func preset(c, index: int) -> void:
	var list: Array = PRESETS[index][1]
	for i in 6:
		var id: String = suits(c) if list[i] == "*" else suits(c,true) if list[i] == "+" else list[i]
		if why(c,i+1,id) not in ["","full"]: id = "rest"
		set_act(c,i+1,id,false)
	c._save()

## Without a plan everything is as if there were no week.
static func forget(c) -> void:
	c.squad()[9].erase("plan")
	c._save()

## The preset that is on, one more for no plan at all, -1 for a plan of your own.
static func which(c) -> int:
	if not planned(c): return PRESETS.size()
	for k in PRESETS.size():
		var list: Array = PRESETS[k][1]
		if range(6).all(func(i):
			var id: String = suits(c) if list[i] == "*" else suits(c,true) if list[i] == "+" else list[i]
			return act(c,i+1) == id or act(c,i+1) == "rest" and why(c,i+1,id) not in ["","full"]): return k
	return -1

static func tongue(c) -> String:
	var land: String = preload("res://career/youth.gd").COUNTRY.get(c.competition_key.get_slice(".",0),"")
	for name in SPEAKS: if land in SPEAKS[name]: return name if land != "Belgium" else "Dutch"
	return ""

## Whether the team is hard to understand. English is spoken in many places.
static func foreign(c) -> bool:
	var name := tongue(c)
	if name == "" or c.league_id < 3: return false
	return c.squad()[9].nation not in SPEAKS[name] and name not in Story.of(c).get("fluent",[])

## Why something cannot be done on a day, or nothing. "full" is only a matter of the week.
static func why(c, before: int, id: String) -> String:
	var p: Dictionary = c.squad()[9]
	var item: Array = ACTS[id]
	var hurt: bool = p.has("hurt")
	var free: bool = c.Contract.unattached(c)
	match id:
		"friend","mentor","kid": if not Story.of(c).has(id): return "Nobody there"
		"coach": if free: return "No coach"
		"coach","night","video","setpieces": if free: return "No club"
		"sponsor": if c.Life.of(c).deals.is_empty(): return "No sponsor"
		"language": if not foreign(c): return "Not needed"
		"role":
			if not c.Roles.active(c): return "Not for goalkeepers"
			if c.Roles.learning(c) == "": return "Choose one under My career, Positions"
			if c.Roles.know(p,c.Roles.learning(c)) >= c.Roles.TOP: return "Only matches help now"
		"course":
			if p.age < 27: return "From 27"
			if Story.of(c).get("licence",0) >= EVENINGS: return "Done"
	if hurt and (item[3] == "Work" or id in ["setpieces","night","role"]): return "Injured"
	if item[3] == "Work" and p[id] >= mini(99,p.potential+4): return "At its limit"
	if before == 1 and (item[3] == "Work" or id in ["night","sponsor","role"]): return "Day before"
	if _academy(c) and id in ["night","media","sponsor","video"]: return "Later"
	if id in AWAY and club(c,before)[0] == "camp": return "With the national team"
	var count := 0
	for other in slots(c): if other != before and act(c,other) == id: count += 1
	if count >= item[4]: return "full"
	return ""

## What is on for a day, or a free afternoon when it is not possible this week.
static func real(c, before: int) -> String:
	var id := act(c,before)
	return "free" if why(c,before,id) not in ["","full"] else id

# ---- living it ----

static func state(c) -> Dictionary:
	var p: Dictionary = c.squad()[9]
	var stamp := str([c.season,c.week,c.competition_key])
	if not p.get("week") is Dictionary or p.week.get("stamp","") != stamp: p.week = {"stamp":stamp,"done":{}}
	return p.week

## Only looks and changes nothing.
static func diary(c) -> Dictionary:
	var w = c.squad()[9].get("week")
	return w.done if w is Dictionary and w.get("stamp","") == str([c.season,c.week,c.competition_key]) else {}

static func lived(c, before: int) -> bool: return diary(c).has(before)

## Days that are still to come, the first one first. A cup night waits for its match.
static func ahead(c) -> Array:
	return range(length(c)-1,0,-1).filter(func(b): return not over(c,b))

## Lived, or passed by because a later match of the week has been played already.
static func over(c, before: int) -> bool:
	return lived(c,before) or Agenda.matches(c).any(func(m): return m.done and m.before <= before)

# ---- sessions that can be played ----

static func _drills(): return load("res://career/drills.gd")

## What there is to play on the next day: the morning with the team, if they train, and
## the afternoon if it was planned for work.
static func sessions(c) -> Array:
	var left := ahead(c)
	if not active(c) or left.is_empty() or c.squad()[9].has("hurt"): return []
	var before: int = left[0]
	var out := []
	if club(c,before)[0] == "train": out.append({"before":before,"when":"morning","kind":_drills().coach(c,before),"act":""})
	var id := real(c,before) if club(c,before)[0] not in GAMES else "free"
	if ACTS[id][3] == "Work": out.append({"before":before,"when":"afternoon","kind":game_of(c,id),"act":id})
	elif id == "setpieces": out.append({"before":before,"when":"afternoon","kind":["claims","spot"][(c.week+c.season)%2] if c.Keeper.mine(c) else ["free","penalty","corner"][(c.week+c.season)%3],"act":id})
	elif id == "role": out.append({"before":before,"when":"afternoon","kind":c.Roles.drill(c,before),"act":id})
	for plan in out: plan.goes = played(c,before,plan.when).get("goes",0)
	return out

static func played(c, before: int, when: String) -> Dictionary:
	var w = c.squad()[9].get("week")
	if not w is Dictionary or w.get("stamp","") != str([c.season,c.week,c.competition_key]): return {}
	return w.get("played",{}).get("%d %s"%[before,when],{})

## Keeps the best of up to three tries. Returns what it is worth, in words.
static func note(c, before: int, when: String, kind: String, mark: float) -> Dictionary:
	var s := state(c)
	if not s.has("played"): s.played = {}
	var id := "%d %s"%[before,when]
	var row: Dictionary = s.played.get(id,{"goes":0,"kind":kind,"mark":mark,"medal":0})
	row.goes += 1
	if row.goes == 1 or _drills().better(kind,mark,row.mark): row.mark = mark
	row.medal = _drills().medal(kind,row.mark)
	s.played[id] = row
	c._save()
	var words := ""
	if when == "morning": words = ["The coach has seen better.   –1 trust","A normal session.","The coach is happy with that.   +1 trust","The others stop to watch.   +2 trust"][row.medal]
	elif real(c,before) == "setpieces": words = ("Crosses and penalties are yours %d %% more often in the next match." if c.Keeper.mine(c) else "Dead balls are %d %% more exact in the next match.")%roundi(DEAD[row.medal]*100)
	elif real(c,before) == "role": words = "The position of %s feels %s."%[c.Roles.a_word(c.Roles.learning(c)),["strange today","a little less strange","closer","like your own"][row.medal]]
	else: words = "+%.2f of a point in %s"%[EARNED[row.medal],c.Keeper.label(c.squad()[9],real(c,before)).to_lower()]
	var still: int = _drills().GOES-row.goes
	return {"goes":row.goes,"medal":row.medal,"words":words,"left":"The best try counts. "+("%d more %s possible."%[still,"try is" if still == 1 else "tries are"] if still > 0 else "That is enough for today.")}

static func _line(row: Dictionary) -> String:
	return "%s: %s"%[_drills().LIST[row.kind][0].capitalize(),_drills().words(row.kind,row.mark)]

static func _pick(rng: RandomNumberGenerator, list: Array) -> String: return list[rng.randi()%list.size()]

static func live(c, before: int) -> Dictionary:
	_load()
	var s := state(c)
	if s.done.has(before): return s.done[before]
	var p: Dictionary = c.squad()[9]
	var rng := Tour._dice(c,["day",c.season,c.week,before,p.name])
	var kind: String = club(c,before)[0]
	var day := {"before":before,"kind":kind,"act":real(c,before),"club":"","own":"","by":{}}
	var by := {}
	match kind:
		"train":
			var mark: float = .5+(c.form-6.5)*.10+(c.fitness-78)*.007+rng.randf_range(-.36,.36)
			day.mark = "good" if mark > .70 else "bad" if mark < .22 else "ok"
			var seen := played(c,before,"morning")
			if not seen.is_empty():
				# Whoever plays the session decides how it went.
				day.mark = ["bad","ok","good","good"][seen.medal]
				day.morning = [_line(seen),seen.medal]
			day.club = _pick(rng,(words.hands.train if c.Keeper.mine(c) else words.train)[day.mark])
			by = {"good":{"trust":1,"xp":5},"ok":{},"bad":{"trust":-1,"fitness":-1}}[day.mark]
			if seen.get("medal",0) == 3: by = {"trust":2,"xp":8,"form":.05}
		"cup","nation":
			var game := Agenda.on(c,before)
			day.club = "%s: %s %s"%[game.name,("%d–%d against"%game.score) if game.done else "The match can still be played before the week ends. It is against",game.other+"."]
	if day.club == "": day.club = _pick(rng,words[kind])
	by.fitness = int(by.get("fitness",0))+CLUB[kind]
	_add(day.by,Story.apply(c,by))
	if kind not in GAMES: _own(c,p,day,rng)
	s.done[before] = day
	return day

static func _add(sum: Dictionary, by: Dictionary) -> void:
	for key in by: sum[key] = float(sum.get(key,0.0))+float(by[key])

static func _own(c, p: Dictionary, day: Dictionary, rng: RandomNumberGenerator) -> void:
	var id: String = day.act
	if id == "free":
		_add(day.by,Story.apply(c,{"fitness":OWN.free}))
		return
	var by := {}
	var s := Story.of(c)
	day.own = Story.fill(c,_pick(rng,words.hands[id] if c.Keeper.mine(c) and words.hands.has(id) else words.acts[id]))
	var seen := played(c,day.before,"afternoon")
	if not seen.is_empty(): day.afternoon = [_line(seen),seen.medal]
	match id:
		"rest","physio": pass
		"hobby": by = {"form":.08}
		"friend": by = {"friend":4,"form":.04}
		"mentor": by = {"mentor":4,"xp":6}
		"kid": by = {"kid":5,"mates":.6}
		"family": by = {"family":4,"form":.04}
		"coach":
			by = {"trust":2}
			p.talk_round = str([c.season,c.week])
			p.feedback = "You have already talked this week. +2 trust"
		"media": by = {"press":3,"fans":.8}
		"community": by = {"fans":2.6,"form":.03}
		"sponsor": by = {"wages":.35,"press":.8}
		"night":
			by = {"mates":3,"friend":3,"form":.12}
			if rng.randf() < .22:
				day.own = "It got late, and somebody had a phone."
				by.merge({"trust":-4,"press":2},true)
		"video": _ready(c,{"nerves":.35,"mind":.35} if c.Keeper.mine(c) else {"reader":.30,"vision":.20})
		"setpieces":
			var much: float = DEAD[seen.get("medal",1)]
			_ready(c,{"air":much,"mind":much} if c.Keeper.mine(c) else {"dead":much})
		"role":
			var role: String = c.Roles.learning(c)
			var more: float = c.Roles.session(c,-1 if seen.is_empty() else seen.medal)
			by = {"xp":3 if seen.is_empty() else [2,3,5,8][seen.medal]}
			day.up = "%s %d %%"%[role,roundi(c.Roles.know(p,role))]
			day.more = snappedf(more,.1)
		"language":
			s.lessons = int(s.get("lessons",0))+1 if s.get("tongue","") == tongue(c) else 1
			s.tongue = tongue(c)
			if s.lessons >= LESSONS:
				if not s.has("fluent"): s.fluent = []
				s.fluent.append(s.tongue)
				s.lessons = 0
				by = {"mates":8,"trust":4,"fans":3}
				day.own = "The coach makes a joke, and you laugh before the others do."
				c.Pathway.milestone(c,"Speaks %s"%s.tongue)
				c.Inbox.send(c,"language","You speak %s now"%s.tongue,"No more arrows on napkins. The team, the coach and the supporters notice it.","Story")
		"course":
			s.licence = int(s.get("licence",0))+1
			by = {"xp":4}
			if s.licence >= EVENINGS:
				day.own = "A stamp, a handshake, a licence with your name on it."
				c.Pathway.milestone(c,"Coaching licence")
				c.Inbox.send(c,"licence","You are a coach, on paper","If you become a manager one day, clubs will take you more seriously and your training will be better.","Story")
		_:
			if not p.get("drill") is Dictionary: p.drill = {}
			p.drill[id] = float(p.drill.get(id,0.0))+(STEP if seen.is_empty() else EARNED[seen.medal])
			by = {"xp":3 if seen.is_empty() else [2,3,5,8][seen.medal]}
			if p.drill[id] >= .999:
				p.drill[id] = maxf(0,p.drill[id]-1.0)
				p[id] = maxi(p[id],mini(mini(99,p.potential+4),p[id]+1))
				day.up = "%s %d"%[c.Keeper.label(p,id),p[id]]
			c._improve(.03)
			# Hours with the ball also bring the next star closer.
			if id == "control": c.Flair.learn(c,6.0)
			elif id in ["finishing","passing"]: c.Flair.learn(c,5.0,true)
			# Tired legs break more easily.
			if c.fitness < 58 and c.Medical.level > 0 and rng.randf() < .07*c.Medical.level:
				c.Medical._hurt(c,p,rng,c.club_id)
				day.hurt = p.hurt.name
				day.own = "One sprint too many. %s, %d round%s."%[p.hurt.name,p.hurt.left,"" if p.hurt.left == 1 else "s"]
	if OWN.has(id): by.fitness = OWN[id]
	_add(day.by,Story.apply(c,by))

## Something that helps in the next match only.
static func _ready(c, perks: Dictionary) -> void:
	var p: Dictionary = c.squad()[9]
	var stamp := str([c.season,c.week])
	if not p.get("boost") is Dictionary or p.boost.get("stamp","") != stamp: p.boost = {"stamp":stamp,"perks":{}}
	for id in perks: p.boost.perks[id] = float(p.boost.perks.get(id,0.0))+perks[id]

static func boost(c) -> Dictionary:
	var b = c.squad()[9].get("boost",{})
	return b.perks if b is Dictionary and b.get("stamp","") == str([c.season,c.week]) else {}

## The rest of the week, or everything up to the day of a match. Only for those who plan.
static func finish(c, fixture := {}) -> void:
	if not active(c) or not planned(c) or not preload("res://career/nations.gd").summer(c).is_empty(): return
	var day := Agenda.day_of(c,fixture)
	for before in ahead(c):
		if before <= day: break
		live(c,before)

## What a match costs. Whoever has never planned a week is not asked.
static func tire(c, minutes: int) -> void:
	if not active(c) or not planned(c): return
	c.fitness = maxi(45,c.fitness-roundi(MATCH*minutes/90.0))
	c.squad()[9].fitness = c.fitness

## Fitness on the day of the match, if everything goes as planned.
static func forecast(c) -> int:
	var sum: float = c.fitness
	for b in ahead(c):
		sum = clampf(sum+CLUB[club(c,b)[0]],45,100)
		if club(c,b)[0] not in GAMES: sum = clampf(sum+OWN.get(real(c,b),0),45,100)
	return roundi(sum)
