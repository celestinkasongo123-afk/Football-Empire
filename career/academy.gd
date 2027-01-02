extends RefCounted
const Prospects = preload("res://career/prospects.gd")
const Marks = preload("res://career/marks.gd")

static func active(c):
	return c.mode=="player" and c.squad()[9].age<18 and c.squad()[9].get("stage",1)==0

static func record(c):
	var p = c.squad()[9]
	if not p.has("academy"):
		p.academy = {"apps":0,"goals":0,"assists":0,"merit":0,"history":[],"titles":[],"tables":{},"fair":true}
	return p.academy

static func ready(c):
	if not active(c): return false
	var r = record(c)
	return stood_out(c) or apps(r)>=NEED.apps and r.merit>=NEED.merit and c.trust>=NEED.trust

const NEED := {"apps":6,"merit":12,"trust":45}

## League, academy cup and youth cup matches all count on the way to a contract.
static func apps(r) -> int: return r.apps+int(r.get("cup_apps",0))

## A goal or an assist against the first team convinces everybody at once.
static func stood_out(c) -> bool:
	var trial = record(c).get("trials",{}).get(c.season,{})
	return trial.get("passed",false) and (trial.get("goals",0)+trial.get("assists",0)>0 or trial.get("clean",false) and trial.get("saves",0)>=2)

## What is still missing for the offer, in words, or "".
static func missing(c) -> String:
	if not active(c) or ready(c): return ""
	var r = record(c)
	var parts = []
	for part in [[NEED.apps-apps(r),"match","matches"],[NEED.merit-r.merit,"merit","merit"],[NEED.trust-c.trust,"trust","trust"]]:
		if part[0]>0: parts.append("%d more %s"%[part[0],part[1] if part[0]==1 else part[2]])
	return " and ".join(parts) if parts.size()<3 else "%s, %s and %s"%parts

## Trust for one match. A quiet game changes little, a great one a lot.
static func credit(rating: float, goals: int, win: bool) -> int:
	return (4 if rating>=9.0 else 3 if rating>=8.0 else 2 if rating>=7.2 else 1 if rating>=6.4 else 0 if rating>=5.6 else -1)+int(win)+int(goals>=3)

## Form and trust after a match in the shirt of the academy or a youth team.
## `share` is the weight of the match. Returns the change in trust.
static func impress(c, rating: float, goals: int, win: bool, share := 1.0) -> int:
	c.form = lerpf(c.form,rating,.3*share)
	var before: int = c.trust
	c.trust = clampi(c.trust+roundi(credit(rating,goals,win)*share),0,100)
	return c.trust-before

static func estimate(goals: int, assists: int, gap: int) -> float:
	return clampf(6.5+goals*.9+assists*.55+signi(gap)*.25,5.0,10.0)

## Careers from before 0.23.1 never moved their form in the academy and got the
## same trust for one goal as for three. They receive what this season was worth.
static func catch_up(c) -> void:
	if not active(c): return
	var r = record(c)
	if r.has("fair"): return
	r.fair = true
	var rows = r.history.filter(func(g): return g.season==c.season and g.fit)
	rows.reverse()
	var owed = 0
	for g in rows:
		var rating = estimate(g.goals,g.assists,g.gf-g.ga)
		c.form = lerpf(c.form,rating,.3)
		owed += maxi(0,credit(rating,g.goals,g.get("win",g.gf>g.ga))-mini(2,g.points-1))
	c.trust = mini(100,c.trust+owed)

static func terms(c,years):
	var wage = maxi(c.wage,c.Market.salary(c,c.club_id))
	if years==1: wage = roundi(wage*1.15)
	return {"years":years,"weekly":wage,"bonus":mini(c.budgets[c.club_id],wage*5) if years==3 else 0}

static func promote(c,years=1):
	if not ready(c) or years not in [1,3]: return
	var deal = terms(c,years)
	c.years = deal.years
	c.wage = deal.weekly
	c.earnings+=deal.bonus
	c.budgets[c.club_id]-=deal.bonus
	c.signed = true
	c.offers.clear()
	var p = c.squad()[9]
	p.stage = 1
	p.academy.erase("session")
	p.academy.contract = deal
	p.academy.debut_offer = "S%d   R%d"%[c.season,c.week]
	c.trust = maxi(55,c.trust)
	c.Legacy._story(c,"%s joins the first team at %s aged %d."%[p.name,c.club,p.age])
	c._save()

static func available(c):
	return active(c) and c.fitness>=55 and not c.Medical.injured(c.squad()[9])

# Freeze the original calendar for seasons already in progress on v0.7.5.
static func games(c,week):
	var r = record(c)
	if not r.has("calendar_from"):
		r.calendar_from = c.season+int(not r.history.is_empty() and r.history[0].season==c.season)
	if c.season<r.calendar_from: return c.fixtures(week)
	var wheel = range(c.CLUBS.size())
	var half = wheel.size()-1
	var day = (week-1+c.season+2)%half
	for i in day: wheel.insert(1,wheel.pop_back())
	var pairs = []
	for i in wheel.size()/2:
		var pair = [wheel[i],wheel[-i-1]]
		if (week>half)!=((day if i==0 else i)%2==1): pair.reverse()
		if c.club_id in pair: pairs.push_front(pair)
		else: pairs.append(pair)
	return pairs

static func cup_pairs(c):
	var r = record(c)
	if not r.has("cups"): r.cups = {}
	var stage = c.week-c.rounds()+2
	if stage<0 or stage>1: return []
	if not r.cups.has(c.season):
		if stage!=0: return []
		var top = standings(c,c.season).slice(0,4).map(func(row):return c.CLUBS.find(row.name))
		r.cups[c.season] = {"draw":[[top[0],top[3]],[top[1],top[2]]],"results":[]}
	var cup = r.cups[c.season]
	return cup.draw if cup.results.size()==stage else []

static func resolve_cup(c,score=[],pens=[]):
	var draw = cup_pairs(c)
	if draw.is_empty(): return
	var r = record(c)
	Prospects.cohort(c,r)
	var cup = r.cups[c.season]
	var winners = []
	var results = []
	for pair in draw:
		var rng = RandomNumberGenerator.new()
		rng.seed = hash([c.competition_key,c.season,c.week,pair,"Youth Cup"])
		var own = c.club_id in pair
		var left = c.club_id if own else pair[0]
		var right = pair[0]+pair[1]-left
		var live = own and not score.is_empty()
		var edge = Prospects.strength(c,r,left)-Prospects.strength(c,r,right)
		var gf = score[0] if live else Prospects.score(rng,edge)
		var ga = score[1] if live else Prospects.score(rng,-edge)
		var win = gf>ga
		if gf==ga: win = pens[0]>pens[1] if live else rng.randf()<.5
		winners.append(left if win else right)
		results.append([left,right,gf,ga,winners.back(),pens.duplicate() if live else []])
		if own:
			var fit = available(c)
			var goals = score[2] if live else int(fit and gf>0 and rng.randf()<.35)
			var assists = score[3] if live else int(fit and gf>goals and rng.randf()<.25)
			_note_hands(c,r,score,gf,ga)
			Prospects.record_game(c,r,left,right,gf,ga,score,goals,assists,fit,true)
			var points = reward(c,r,fit,win,goals,assists,false,_rating(score),_hands(c,score,gf,ga),_spots(score),_work(c,score,gf,ga))
			r.history.push_front({"season":c.season,"week":c.week,"club":c.club_id,"rival":c.CLUBS[right],"gf":gf,"ga":ga,
				"goals":goals,"assists":assists,"points":points,"fit":fit,"played":live,"cup":true,"win":win,"trust":r.get("last_trust",0) if fit else 0,"rating":r.get("last_rating",0.0) if fit else 0.0}.merged(r.get("last_hands",{}) if fit else {}))
			_book(c,r.history[0])
		else:
			Prospects.record_game(c,r,left,right,gf,ga,[],0,0,false,true)
	cup.results.append(results)
	cup.draw = [winners] if winners.size()==2 else []
	if winners.size()==1:
		cup.champion = c.CLUBS[winners[0]]
		cup.won = winners[0]==c.club_id
		c.Legacy._story(c,cup.champion+" win the Academy Cup!")

# The figures of a goalkeeper, played or not. Empty for everybody else.
static func _hands(c,score,gf,ga):
	if not c.Keeper.mine(c): return {}
	return score[4][9] if score.size()>4 and score[4].size()==22 else c.Keeper.guess(hash([c.season,c.week,gf,ga]),gf,ga,c.skill+8)

static func _note_hands(c,r,score,gf,ga):
	var hands = _hands(c,score,gf,ga)
	if not hands.is_empty(): r.last_hands = {"clean":int(hands.conceded==0),"saves":int(hands.saves)}

static func reward(c,r,fit,win,goals,assists,league,rating=0.0,hands={},spots={},work={}):
	if not fit: return 0
	var points = 1+int(league and c.trained)+int(win)+mini(2,goals+assists)
	if not hands.is_empty():
		points += c.Keeper.points(hands)
		rating = hands.rating
		r.clean = r.get("clean",0)+int(hands.conceded==0)
		r.saves = r.get("saves",0)+hands.saves
	r.apps+=1
	r.goals+=goals
	r.assists+=assists
	# Whoever makes the game without scoring earns something for it as well.
	var craft = Marks.craft(work,c.Roles.today(c)) if not work.is_empty() else 0.0
	if hands.is_empty():
		if goals+assists==0 and craft>.055: points += 1
		Marks.book(c,work)
	r.merit+=points
	if rating<=0: rating = estimate(goals,assists,1 if win else 0)
	r.last_trust = impress(c,rating,goals,win)
	r.last_rating = rating
	c.Skills.learn(c,{"goals":goals,"assists":assists,"rating":rating,"places":spots if not spots.is_empty() else {c.Roles.today(c):90.0}}.merged(hands))
	c._improve(maxf(.12*points,.05+(c.Keeper.lesson(hands) if not hands.is_empty() else c.Development.lesson(90,goals,assists,rating,craft))))
	return points

## What an outfield player did besides goals and assists, played or worked out.
static func _work(c,score,gf,ga) -> Dictionary:
	if c.Keeper.mine(c): return {}
	if score.size()>4 and score[4].size()==22: return score[4][9]
	return Marks.guess(hash([c.season,c.week,gf,ga]),c.Roles.today(c),c.squad()[9].rating,c.squad()[9].rating,90)

## Which positions were played, if the match was.
static func _spots(score) -> Dictionary:
	return score[4][9].get("places",{}) if score.size()>4 and score[4].size()==22 else {}

static func _rating(score) -> float:
	return score[4][9].get("rating",0.0) if score.size()>4 and score[4].size()==22 else 0.0

static func fixture(c):
	if not available(c): return {}
	var pair = games(c,c.week)[0]
	var key = "Academy League"
	for tie in cup_pairs(c):
		if c.club_id in tie:
			pair = tie
			key = "Academy Cup • "+("Final" if c.week==c.rounds()-1 else "Semi-final")
	var other = pair[0]+pair[1]-c.club_id
	return {"academy":true,"cup":key!="Academy League","key":key,"away":pair[0]!=c.club_id,
		"id":c.kit_id(other),"other":other,"opponent":c.CLUBS[other]}

static func side(c,club):
	var players = Prospects.cohort(c,record(c))[club].duplicate(true)
	if club==c.club_id:
		c.Keeper.seat(c,players)
		players[9] = c.squad()[9].duplicate()
		players[9].erase("academy")
		if c.Roles.active(c): c.Roles.dressed(c,players,c.Roles.today(c))
	return players

static func standings(c,season):
	var r = record(c)
	if not r.tables.has(season):
		r.tables[season] = []
		for name in c.CLUBS:
			r.tables[season].append({"name":name,"pts":0,"played":0,"gf":0,"gd":0})
	var sorted = r.tables[season].duplicate()
	sorted.sort_custom(c.Universe.higher)
	return sorted

static func update(row,gf,ga):
	row.played+=1
	row.gf+=gf
	row.gd+=gf-ga
	row.pts+=3 if gf>ga else 1 if gf==ga else 0

static func advance(c,score):
	if not active(c):
		if c.mode=="player":
			var previous = c.squad()[9].get("academy",{})
			if previous.has("teams") and previous.get("origin",c.competition_key)==c.competition_key:
				preload("res://career/graduates.gd").background_round(c,previous,games(c,c.week))
		return
	var r = record(c)
	standings(c,c.season)
	var table = r.tables[c.season]
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(["academy",c.competition_key,c.season,c.week])
	var fit = available(c)
	Prospects.cohort(c,r)
	resolve_cup(c)
	for game in games(c,c.week):
		var own = c.club_id in game
		var left = c.club_id if own else game[0]
		var right = game[0]+game[1]-left
		var edge = Prospects.strength(c,r,left)-Prospects.strength(c,r,right)
		var gf = Prospects.score(rng,edge)
		var ga = Prospects.score(rng,-edge)
		if own and not score.is_empty():
			gf = score[0]
			ga = score[1]
		update(table[left],gf,ga)
		update(table[right],ga,gf)
		if not own:
			Prospects.record_game(c,r,left,right,gf,ga,[],0,0,false,false)
			continue
		var goals = 0
		var assists = 0
		if not score.is_empty():
			goals = score[2]
			assists = score[3]
		elif fit:
			for i in gf:
				var roll = rng.randf()
				if roll<.22*c.Development.goal_share(c.Roles.today(c)): goals+=1
				elif roll>.78: assists+=1
		_note_hands(c,r,score,gf,ga)
		Prospects.record_game(c,r,left,right,gf,ga,score,goals,assists,fit,false)
		var points = reward(c,r,fit,gf>ga,goals,assists,true,_rating(score),_hands(c,score,gf,ga),_spots(score),_work(c,score,gf,ga))
		r.history.push_front({"season":c.season,"week":c.week,"club":c.club_id,"rival":c.CLUBS[right],"gf":gf,"ga":ga,
			"goals":goals,"assists":assists,"points":points,"fit":fit,"played":not score.is_empty(),"trust":r.get("last_trust",0) if fit else 0,"rating":r.get("last_rating",0.0) if fit else 0.0}.merged(r.get("last_hands",{}) if fit else {}))
		_book(c,r.history[0])
	if c.week!=c.rounds() or table[c.club_id].played!=c.rounds(): return
	if not r.has("boots"): r.boots = {}
	var leaders = Prospects.rankings(c,r)
	if not leaders.is_empty() and leaders[0].goals>0:
		r.boots[c.season] = leaders[0]
		c.Legacy._story(c,"%s wins the U18 Golden Boot with %d goals."%[leaders[0].name,leaders[0].goals])
	if standings(c,c.season)[0].name==c.club:
		r.titles.append(c.season)
		c.Legacy._story(c,c.club+" win the Academy League!")

## The same match in the book of the season.
static func _book(c, row: Dictionary) -> void:
	if row.fit: c.Chronicle.note(c,"youth",row.merged({"opponent":row.rival}))

static func trial_available(c):
	if not available(c): return false
	var r = record(c)
	return r.apps>=3 and r.merit>=6 and not r.get("trials",{}).has(c.season)

static func trial_fixture(c):
	if not trial_available(c): return {}
	return {"academy":true,"trial":true,"key":"First team trial","cup":false,
		"away":false,"id":c.kit_id(c.club_id)}

static func trial_result(c,stats):
	if not trial_available(c): return
	var r = record(c)
	if not r.has("trials"): r.trials = {}
	var stops = stats.tackles+stats.interceptions
	var passed = stats.reds==0 and (stats.completed>=5 or stops>=2 or stats.goals+stats.assists>0)
	var keeper = c.Keeper.mine(c)
	if keeper: passed = stats.reds==0 and (stats.saves>=2 or stats.conceded==0)
	var gain = mini(100-c.trust,7 if passed else 1)
	c.trust+=gain
	c.form = lerpf(c.form,stats.rating,.3)
	c.learn(stats)
	r.trials[c.season] = {"passed":passed,"trust":gain,"passes":stats.completed,"stops":stops,
		"goals":stats.goals,"assists":stats.assists,"week":c.week,"club":c.club}
	if keeper: r.trials[c.season].merge({"saves":stats.saves,"clean":stats.conceded==0})
	if stood_out(c): r.trials[c.season].offer = true
	if passed:
		r.merit+=3
		c._improve(.35)
		c.Legacy._story(c,c.squad()[9].name+" impressed the first-team staff at "+c.club+".")
	c._save()
