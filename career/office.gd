extends RefCounted
## The work of a manager off the pitch: what the board wants and how much it trusts
## you, the supporters, staff, training, the press, your name in football, the sack
## and the next job. Scouting, bids and the academy are in career/scouts.gd.
##
## Everything lies in `legacy.office` and goes with the manager to the next club.

const Tour = preload("res://career/tournaments.gd")
const ROLES := {"assistant":["Assistant","Players learn more in training"],"fitness":["Fitness coach","Fewer injuries"],
	"scout":["Chief scout","Faster and more exact reports"],"youth":["Head of youth","Better players from the academy"]}
const FOCUS := [["Balanced","A little of everything",["finishing","passing","control","defending","pace","stamina"]],["Attacking","Finishing and control",["finishing","control"]],
	["Defending","Defending and stamina",["defending","stamina"]],["Passing","Passing and control",["passing","control"]],["Athletics","Pace and stamina",["pace","stamina"]],
	["Recovery","A third fewer injuries, hardly any progress",[]],["Youngsters","Players up to 21 learn much more, the others less",["passing","control"]]]
const LOADS := [["Light",.6,.75],["Normal",1.0,1.0],["Hard",1.35,1.35]]	# progress, injuries
const BACKGROUNDS := [["Former player","A bigger name from the first day"],["Coach's badge","Training works 15% better"],["Analyst","Scouts need one round less"]]
const SACK := 20.0	# in the middle of a season
const SUMMER := 32.0	# when the board looks back
const WARN := 36.0
const TRIAL := 8	# matches before a board loses patience
const QUESTIONS := [
	["What do you expect from this season?",["We want more than people think.",{"board":2.0,"fans":2.0,"rep":-.3}],["We go from match to match.",{"board":1.0}],["Ask me in spring. It will be hard.",{"board":-1.5,"fans":-1.0,"rep":.2}]],
	["Is the squad good enough?",["These are the players I want.",{"board":2.5}],["One or two positions could be stronger.",{"fans":1.5,"board":-1.5}],["Nobody asks a carpenter about the wood.",{"fans":-1.0,"rep":.4}]],
	["Supporters sang your name. Does that help?",["They carry us every week.",{"fans":3.5}],["It is about the players, not me.",{"fans":1.0,"board":1.0}],["Songs do not win matches.",{"fans":-3.0,"board":.5}]],
	["The young players get minutes. Is that brave?",["Good is good, at any age.",{"board":1.5,"fans":1.5}],["They must earn it like everybody.",{"board":1.0}],["We have no choice.",{"board":-2.0}]],
	["Is there pressure from above?",["We talk often, and we agree.",{"board":3.0}],["Pressure is what the driver of a night bus has.",{"fans":2.0}],["Ask the board, not me.",{"board":-3.0,"rep":.3}]],
	["Another club is said to like you.",["I have work to finish here.",{"board":2.5,"fans":2.5,"rep":-.4}],["It is nice to be liked.",{"rep":.8,"board":-1.5}],["No comment.",{"fans":-1.0}]],
	["What was missing in the last match?",["I picked the wrong plan. That is on me.",{"fans":2.0,"board":-.5}],["The last ten percent.",{"board":.5}],["Ask the players.",{"fans":-2.5,"board":-1.0}]],
	["How do you deal with bad weeks?",["By training more.",{"board":1.5}],["By laughing more.",{"fans":2.0,"board":-.5}],["What bad weeks?",{"rep":.4,"fans":-1.0}]]]

static func suit_of(c) -> Dictionary: return preload("res://world/suit.gd").whole(preload("res://world/suit.gd").SETS[of(c).suit][1])

static func active(c) -> bool: return c.mode == "manager" and not c.background
## Between two jobs.
static func idle(c) -> bool: return active(c) and c.legacy.get("office",{}).has("out")

static func of(c) -> Dictionary:
	var store: Dictionary = c.Legacy.ready(c)
	if not store.get("office") is Dictionary or not store.office.has("confidence"):
		store["office"] = {"confidence":60.0,"fans":55.0,"rep":maxf(8,need(c._strength(c.club_id))),"goals":{},"staff":{},"plan":{"focus":0,"load":1},"solo":[],
			"tasks":[],"reports":[],"bids":[],"listed":[],"youth":[],"spells":[],"jobs":[],"mail":[],"log":[],"market":{},"background":-1,"suit":3}
		_arrive(c,store.office)
	if store.office.goals.get("season",0) != c.season and not store.office.has("out"): _aims(c,store.office)
	return store.office

static func _arrive(c, o: Dictionary) -> void:
	o.spells.push_front({"club":c.club,"key":c.registrations[c.club_id],"id":c.kit_id(c.club_id),"from":[c.season,c.week],"w":0,"d":0,"l":0,"cups":0})
	o.goals = {}
	o.staff = {}
	var level := clampi(roundi((c._strength(c.club_id)-60)/7.0),1,3)
	for role in ROLES: o.staff[role] = _somebody(c,[role,"first",c.club],clampi(level,1,3))
	for field in ["tasks","bids","listed","youth","jobs","solo"]: o[field] = []
	o.market = {}

static func _somebody(c, parts: Array, stars: int) -> Dictionary:
	var rng := Tour._dice(c,["staff",c.season]+parts)
	var Youth = preload("res://career/youth.gd")
	var land: String = Youth.COUNTRY.get(c.competition_key.get_slice(".",0),"England")
	if rng.randf() < .35: land = ["Spain","Italy","Netherlands","Portugal","Germany","France","England","Argentina"][rng.randi()%8]
	return {"name":Youth.name_of(null,land,rng),"nation":land,"stars":stars,"wage":stars*stars*1500,"age":rng.randi_range(36,61)}

static func stars(c, role: String) -> int: return of(c).staff.get(role,{}).get("stars",0) if active(c) else 0

# ---- the board ----

## How big a name somebody needs for a team of this strength.
static func need(strength: float) -> float: return clampf((strength-58.0)*3.6,4,96)

## What the board wants from this season.
static func _aims(c, o: Dictionary) -> void:
	var size: int = c.CLUBS.size()
	var own: float = c._strength(c.club_id)
	var place := 1
	for i in size: if i != c.club_id and c._strength(i) > own: place += 1
	var aim: int = 1 if place == 1 else place+1 if place <= 4 else mini(size-3,place+maxi(1,roundi(size*.12)))
	# Whoever arrives late is not judged by the start of somebody else.
	if c.week > c.rounds()/2: aim = maxi(aim,rank(c)-1)
	o.goals = {"season":c.season,"rank":aim,"ties":2 if place <= size/3 else 1,"youth":maxi(4,roundi((c.rounds()-c.week+1)*.45)),"youth_from":young_apps(c),"money":int(c.budgets[c.club_id]*.35/100000.0)*100000,"won":0}

static func rank(c) -> int: return c.standings().map(func(r): return r.name).find(c.club)+1

## League matches of players up to 21 this season.
static func young_apps(c) -> int:
	var sum := 0
	for row in c.legacy.get("current",{}).values(): if row.club == c.club and row.age <= 21: sum += row.apps
	return sum

## The four aims: text, where it stands, reached so far?
static func aims(c) -> Array:
	var o := of(c)
	var g: Dictionary = o.goals
	if g.is_empty(): return []
	var now := rank(c)
	var young: int = young_apps(c)-g.youth_from
	return [["Win the league" if g.rank == 1 else "Finish %s or better"%Tour._nth(g.rank),"%s now"%Tour._nth(now),now <= g.rank],
		["Win %d cup tie%s"%[g.ties,"" if g.ties == 1 else "s"],"%d so far"%g.won,g.won >= g.ties],
		["%d matches for players up to 21"%g.youth,"%d so far"%young,young >= g.youth],
		["Keep £%s in the budget"%money(g.money),"£%s now"%money(c.budgets[c.club_id]),c.budgets[c.club_id] >= g.money]]

static func money(value: int) -> String: return "%.1fm"%(value/1000000.0) if value >= 1000000 else "%dk"%(value/1000)

static func mood(value: float) -> String: return ["About to act","Worried","Patient","Satisfied","Convinced"][clampi(int(value/20.0),0,4)]

static func shift(o: Dictionary, by: Dictionary, why := "", c = null) -> void:
	for field in {"board":"confidence","fans":"fans","rep":"rep"}:
		var key: String = {"board":"confidence","fans":"fans","rep":"rep"}[field]
		var step: float = by.get(field,0.0)
		if step == 0: continue
		# The ends of the scale are harder to reach than the middle.
		if field != "rep": step *= clampf(1.4-o[key]/85.0,.25,1.3) if step > 0 else clampf(.45+o[key]/95.0,.5,1.4)
		o[key] = clampf(o[key]+step,0,100)
	if why != "" and c != null:
		o.log.push_front([c.season,mini(c.week,c.rounds()),why,snappedf(by.get("board",0.0),.1)])
		if o.log.size() > 14: o.log.pop_back()

## A league match is over. Called before the calendar moves on.
static func after(c, scored: int, conceded: int) -> void:
	if not active(c) or idle(c): return
	var o := of(c)
	var home: bool = c.fixtures()[0][0] == c.club_id
	var other: int = c.opponent_id()
	var expect := clampf(.5+(c._strength(c.club_id)-c._strength(other))*.035+(.06 if home else -.06),.12,.9)
	var got: float = 1.0 if scored > conceded else .45 if scored == conceded else 0.0
	var rivals = preload("res://career/rivals.gd")
	var heat: int = rivals.between(rivals.key_of(c,c.club_id),rivals.key_of(c,other)).get("heat",0)
	var weight := 1.5 if heat >= 2 else 1.0
	# In a long season a single match weighs less.
	var part := clampf(sqrt(24.0/c.rounds()),.7,1.1)
	shift(o,{"board":(got-expect)*7.0*part,"fans":(got-expect)*8.0*part*weight+clampi(scored-conceded,-3,3)*.4,"rep":(got-expect)*.8},"%d–%d against %s"%[scored,conceded,c.CLUBS[other]],c)
	# A name depends on where it is made. Small clubs only carry it so far.
	o.rep = clampf(o.rep+(need(c._strength(c.club_id))+14-o.rep)*.006,0,100)
	var spell: Dictionary = o.spells[0]
	spell["w" if scored > conceded else "d" if scored == conceded else "l"] += 1
	if c.week >= 6 and not o.goals.is_empty(): o.confidence = clampf(o.confidence+clampf(float(o.goals.rank-rank(c))/c.CLUBS.size()*2.2,-.9,.6)*part+(o.fans-55)*.006,0,100)
	if home: c.budgets[c.club_id] = mini(30000000,c.budgets[c.club_id]+gate(c))

## What a home match brings in.
static func gate(c) -> int: return 1000*roundi(maxf(4,c._strength(c.club_id)-52)*2.6*(.5+of(c).fans/110.0))

## A cup tie or a final. Called by tournaments.gd.
static func cup(c, won: bool, last: bool, name: String) -> void:
	if not active(c) or idle(c): return
	var o := of(c)
	if won:
		o.goals.won = o.goals.get("won",0)+1
		if last: o.spells[0].cups += 1
		shift(o,{"board":9.0 if last else 2.0,"fans":12.0 if last else 2.5,"rep":4.0 if last else .5},("Winners of the " if last else "A round further in the ")+name,c)
	else: shift(o,{"board":-1.0 if last else -2.0,"fans":-2.0,"rep":0.0},"Out of the "+name,c)

## The last league match has been played. The table still stands.
static func season_over(c) -> void:
	if not active(c) or idle(c): return
	var o := of(c)
	var list := aims(c)
	var now := rank(c)
	var g: Dictionary = o.goals
	var step: float = 16.0+(8.0 if now == 1 else 0.0) if list[0][2] else -clampf((now-g.rank)*3.0+4.0,6,26)
	for i in [1,2,3]: step += 3.5 if list[i][2] else -3.0
	shift(o,{"board":step,"fans":step*.7,"rep":clampf((g.rank-now)*.9,-5,5)+(4.0 if now == 1 else 0.0)},"The season: %s"%Tour._nth(now),c)
	# Over the summer what was practised together is half forgotten.
	c.skill = lerpf(c.skill,c._strength(c.club_id),.6)
	var met: int = list.filter(func(a): return a[2]).size()
	if list[0][2]: c.budgets[c.club_id] = mini(30000000,c.budgets[c.club_id]+500000*met)
	c.Inbox.send(c,"season","The board looks back","%d of 4 aims reached, %s in the league.%s"%[met,Tour._nth(now)," £%s more for new players."%money(500000*met) if list[0][2] else ""],"Board")
	# Nobody goes for a near miss in the first summer, or for a season as agreed.
	var far: bool = now-g.rank > (c.CLUBS.size()/6 if o.spells[0]["from"][0] == c.season else 0)
	if o.confidence < SUMMER and far and o.spells[0].w+o.spells[0].d+o.spells[0].l >= TRIAL: sack(c)

# ---- a new round ----

static func dawn(c) -> void:
	if not active(c): return
	var o := of(c)
	if idle(c):
		vacancies(c,true)
		return
	var bill: int = o.staff.values().reduce(func(sum,s): return sum+s.wage,0)
	c.budgets[c.club_id] = maxi(0,c.budgets[c.club_id]-bill)
	_practice(c,o)
	preload("res://career/scouts.gd").dawn(c,o)
	if o.confidence < (SACK if o.spells[0]["from"][0] < c.season else SACK-6) and o.spells[0].w+o.spells[0].d+o.spells[0].l >= TRIAL:
		sack(c)
		return
	if o.confidence < WARN:
		if not o.get("warned",false):
			o.warned = true
			c.Inbox.send(c,"warning","The board is worried","Results have to improve soon, or somebody else will sit in your chair.","Board")
	elif o.confidence > WARN+12: o.erase("warned")
	if c.week%5 == 0: o.question = (c.season*3+c.week/5)%QUESTIONS.size()
	if c.week%6 == 1: vacancies(c,true)
	# A good name in a safe chair gets calls.
	if c.week in [1,c.rounds()/2+1] and (c.season > 1 or c.week > 1) and o.confidence >= 55:
		var better: Array = o.jobs.filter(func(j): return j.need <= o.rep+3 and j.strength > c._strength(c.club_id)+1.5)
		if better.size(): c.Inbox.send(c,"call",better[0].club+" ask about you","Their manager has left, and your name is on the list.","Jobs")

# ---- training ----

static func _practice(c, o: Dictionary) -> void:
	var focus: Array = FOCUS[o.plan.focus]
	var load: float = LOADS[o.plan.load][1]*(.8+.1*o.staff.get("assistant",{}).get("stars",0))*(1.15 if o.background == 1 or o.get("licence",false) else 1.0)
	var rng := Tour._dice(c,["practice",c.season,c.week])
	o.better = []
	for p in c.squad():
		if p.has("hurt"): continue
		var gain: float = .055 if p.age <= 21 else .034 if p.age <= 24 else .014 if p.age <= 28 else .004
		gain *= load*(.15 if o.plan.focus == 5 else 1.0)
		if o.plan.focus == 6: gain *= 1.6 if p.age <= 21 else .5
		if p.id in o.solo: gain *= 1.9
		if p.rating >= p.potential: continue
		if p.get("worked",[0,0])[0] != c.season: p.worked = [c.season,0]
		if p.worked[1] >= 3: continue
		p.work = p.get("work",0.0)+gain
		if p.work >= 1.0:
			p.work -= 1.0
			p.worked[1] += 1
			c.Development.adjust_rating(p,p.rating+1)
			o.better.append([p.name,"overall %d"%p.rating])
	# What is practised most shows first.
	for i in (0 if focus[2].is_empty() else 1+int(rng.randf() < load-.6)):
		var p: Dictionary = c.squad()[rng.randi()%c.squad().size()]
		var field: String = focus[2][rng.randi()%focus[2].size()]
		if p.has("hurt") or p.position == "GK" or p[field] >= mini(99,p.rating+14): continue
		p[field] += 1
		o.better.append([p.name,"%s %d"%[field,p[field]]])

## How likely injuries are with this plan and this staff.
static func risk(c) -> float:
	if not active(c) or idle(c): return 1.0
	var o := of(c)
	return LOADS[o.plan.load][2]*(1.12-.08*o.staff.get("fitness",{}).get("stars",0))*(.67 if o.plan.focus == 5 else 1.0)

static func solo(c, id: int) -> void:
	var o := of(c)
	if id in o.solo: o.solo.erase(id)
	elif o.solo.size() < 3: o.solo.append(id)
	c._save()

# ---- staff ----

## Three people for each job, new ones every half season.
static func candidates(c, role: String) -> Array:
	var o := of(c)
	var half: int = c.season*2+int(c.week > c.rounds()/2)
	if o.market.get("half",0) != half: o.market = {"half":half}
	if not o.market.has(role):
		var top := clampi(2+int(o.rep/28.0),2,5)
		o.market[role] = [top,maxi(1,top-1),maxi(1,top-2)].map(func(n): return _somebody(c,[role,half,n,c.club],n))
	return o.market[role]

static func hire(c, role: String, index: int) -> bool:
	var list := candidates(c,role)
	if idle(c) or index not in range(list.size()): return false
	var who: Dictionary = list[index]
	if c.budgets[c.club_id] < who.wage*4: return false
	c.budgets[c.club_id] -= who.wage*4
	var o := of(c)
	o.staff[role] = who
	list.remove_at(index)
	c._save()
	return true

# ---- the press ----

static func answer(c, index: int) -> void:
	var o := of(c)
	if not o.has("question") or index not in range(3): return
	var q: Array = QUESTIONS[o.question]
	o.erase("question")
	shift(o,q[1+index][1],"“%s”"%q[1+index][0],c)
	c._save()

# ---- the sack and the next job ----

static func sack(c) -> void:
	var o := of(c)
	o.spells[0].to = [c.season,c.week]
	o.out = {"season":c.season,"week":c.week,"club":c.club}
	o.erase("question")
	o.erase("warned")
	o.goals = {}
	o.rep = maxf(5,o.rep-6)
	vacancies(c,true)
	c.Legacy._story(c,"%s part with their manager%s."%[c.club," "+c.manager_name if c.manager_name != "" else ""])
	c.Inbox.send(c,"sacked","%s let you go"%c.club,"The board has decided. Thank you for your work. Other chairs are free.","Jobs")

static func resign(c) -> void:
	if idle(c) or not active(c): return
	sack(c)
	of(c).rep += 4
	c._save()

## Clubs without a manager. Somebody without a job always finds two that say yes.
static func vacancies(c, fresh := false) -> Array:
	var o := of(c)
	if not fresh and o.jobs.size(): return o.jobs
	var rng := Tour._dice(c,["jobs",c.season,c.week])
	var U = c.Universe
	var pool := []
	var today: int = (c.season-1)*365+U.day(c.league_id,mini(c.week,c.rounds()),c.club_id)
	for state in [c]+c.world.values():
		var key: String = state.competition_key
		if key != c.competition_key and (state.season-1)*365+U.day(state.league_id,state.week)<today-10: continue
		for n in state.rosters.size():
			if key == c.competition_key and n == c.club_id: continue
			var strength := 0.0
			for i in 11: strength += state.rosters[n][i].rating/11.0
			pool.append({"key":key,"n":n,"club":U.groups[state.league_id][n],"id":U.offsets[state.league_id]+n,"strength":snappedf(strength,.1),"need":snappedf(need(strength),.1)})
	for j in pool: j.at = absf(j.need-o.rep)+rng.randf_range(0,34)
	pool.sort_custom(func(a,b): return a.at < b.at)
	var out := pool.slice(0,6)
	if idle(c):
		var open := pool.filter(func(j): return j.need <= o.rep+3)
		if open.size() < 2:
			open = pool.duplicate()
			open.sort_custom(func(a,b): return a.need < b.need)
			for j in open.slice(0,2): j.need = minf(j.need,o.rep)
		for j in open.slice(0,2): if j not in out: out[-1-open.find(j)] = j
	out.sort_custom(func(a,b): return a.strength > b.strength)
	for j in out: j.erase("at")
	o.jobs = out
	return out

static func wanted(c, job: Dictionary) -> bool: return job.need <= of(c).rep+3

## Starts at another club, in this league or abroad.
static func take(c, index: int) -> bool:
	if not active(c) or index not in range(of(c).jobs.size()): return false
	var job: Dictionary = of(c).jobs[index]
	if not wanted(c,job): return false
	var o := of(c)
	var before: String = c.club
	if not o.has("out"): o.spells[0].to = [c.season,c.week]
	o.erase("out")
	o.erase("question")
	o.erase("warned")
	if job.key == c.competition_key:
		c.club_id = job.n
	else:
		if not c.world.has(job.key): return false
		c.Medical.discharge(c.rosters)
		c.Universe.exchange(c,job.key,job.n)
	c.legacy.erase("style")
	c.skill = c._strength(c.club_id)
	c.target_met = c.progress() >= c.objective()
	c.trained = false
	c.offers = []
	o.confidence = 60.0
	o.fans = 55.0
	_arrive(c,o)
	_aims(c,o)
	c.Legacy.ready(c)
	c.Legacy._story(c,"%s introduce %s as their new manager."%[c.club,c.manager_name if c.manager_name != "" else "the former manager of "+before])
	c.Inbox.send(c,"welcome","Welcome to "+c.club,"The board wants you to %s."%aims(c)[0][0].to_lower(),"Board")
	vacancies(c,true)
	c._save()
	return true

## The club somebody managed when a season ended, for trophies of earlier jobs.
static func club_in(c, season: int) -> String:
	var o: Dictionary = c.legacy.get("office",{})
	for spell in o.get("spells",[]):
		if spell["from"][0] > season: continue
		if spell.has("to") and (spell.to[0] < season or spell.to[0] == season and spell.to[1] <= 1): return ""
		if spell.has("to") and spell.to[0] == season: return ""
		return spell.key
	return c.registrations[c.club_id]
