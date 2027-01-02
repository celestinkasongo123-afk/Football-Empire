extends RefCounted
## How a contract ends in Player Career. The club decides at half-season whether
## it wants to keep the player, other clubs may sign him for the next season, and
## without either he is out of contract until he finds a club.
##
## Everything lives on the player, so a move abroad carries it along and older
## builds simply ignore it:
##   talks     the club's view this season and its offer
##   suitors   offers for next season while the last year runs
##   agreed    the one that was signed
##   unsigned  present while he has no club
##   trials    clubs he impressed, as club to season and round
##
## While unsigned he keeps his place in the last club's squad list, but is never
## picked there. That keeps every save rule about the created player intact.

const Academy = preload("res://career/academy.gd")
const PLEAS := 5	# rounds before the club looks at a decision again

static func pro(c) -> Dictionary:
	return c.squad()[9]

static func unattached(c) -> bool:
	return c.mode=="player" and pro(c).has("unsigned")

static func senior(c) -> bool:
	return c.mode=="player" and not c.background and not Academy.active(c)

static func final_year(c) -> bool:
	return senior(c) and c.years==1 and not unattached(c)

static func half(c) -> int:
	return c.rounds()/2+1

## The club that holds the contract, also during a loan.
static func owner(c) -> int:
	return pro(c).get("loan",{}).get("parent",c.club_id)

## What a coach sees in him: ability now, some of the promise, form and trust.
static func worth(c) -> float:
	var p := pro(c)
	return c.skill+maxf(0,p.potential-c.skill)*.3+(c.form-6.5)*2.0+(c.trust-50)*.1-maxi(0,p.age-31)*1.5

static func stance(c) -> String:
	var gap: float = worth(c)-c._strength(owner(c))
	if gap<-10 and c.trust<70: return "no"
	if gap<-4: return "short"
	return "key" if gap>=3 else "fair"

static func talks(c) -> Dictionary:
	var t: Dictionary = pro(c).get("talks",{})
	return t if t.get("season",0)==c.season and t.get("league","")==c.competition_key and t.get("club",-1)==owner(c) else {}

static func agreed(c) -> Dictionary:
	return pro(c).get("agreed",{}) if c.mode=="player" else {}

static func suitors(c) -> Array:
	return pro(c).get("suitors",[]) if final_year(c) else []

## Whether the player can sit down with his own club at all.
static func can_talk(c) -> bool:
	if not senior(c) or pro(c).has("loan") or not agreed(c).is_empty(): return false
	return not talks(c).is_empty() if unattached(c) else not c.signed and c.years<3

## The club states its view. It keeps to it for a while.
static func begin(c) -> Dictionary:
	var t := talks(c)
	if not t.is_empty() and (t.status in ["Open","Signed"] or c.week<t.week+PLEAS): return t
	var view := stance(c)
	var club := owner(c)
	t = {"season":c.season,"week":c.week,"league":c.competition_key,"club":club,"view":view,"status":"Refused" if view=="no" else "Open"}
	if view!="no":
		var pay: int = maxi(c.Market.salary(c,club),50*roundi(c.wage*{"short":.9,"fair":1.0,"key":1.15}[view]/50.0))
		t.offer = {"club":club,"wage":pay,"bonus":mini(c.budgets[club],pay*{"short":2,"fair":4,"key":8}[view]),"fee":0,"years":0}
	pro(c).talks = t
	return t

## Seasons the club would sign for, this one included.
static func lengths(c) -> Array:
	var t := talks(c)
	if t.get("status","")!="Open": return []
	if unattached(c): return {"short":[1],"fair":[1,2],"key":[1,2,3]}[t.view]
	var out := range(c.years+1,4)
	return out.slice(0,1) if t.view=="short" else out

static func quote(offer: Dictionary, years: int, base: int) -> Dictionary:
	var deal := offer.duplicate()
	deal.years = years
	deal.wage = roundi(offer.wage*(1.0+.05*(years-base)))
	return deal

static func extend(c, years: int) -> bool:
	if not can_talk(c) or years not in lengths(c): return false
	var t := talks(c)
	var deal := quote(t.offer,years,lengths(c)[0])
	deal.bonus = mini(deal.bonus,c.budgets[t.club])
	var was_free := unattached(c)
	c.budgets[t.club] -= deal.bonus
	c.wage = deal.wage
	c.years = years
	c.earnings += deal.bonus
	c.trust = mini(100,c.trust+3)
	c.signed = true
	c.offers = []
	t.status = "Signed"
	settled(c)
	pro(c).erase("listed")
	c.Pathway.milestone(c,"New contract until %d"%(2025+c.season+years))
	c.Legacy.ready(c)
	c.Legacy._story(c,"%s %s %s until %d."%[pro(c).name,"returns to" if was_free else "commits to",c.club,2025+c.season+years])
	c._save()
	return true

static func refuse(c) -> void:
	var t := talks(c)
	if t.get("status","")!="Open": return
	t.status = "Declined"
	t.week = c.week
	c.trust = maxi(0,c.trust-2)
	c._save()

## Asking for 12% more works for players the club needs.
static func ask_more(c, offer: Dictionary) -> void:
	if offer.has("reply"): return
	if worth(c)-c._strength(offer.club)+c.Pathway.reputation(c)*.1>=0:
		offer.wage = roundi(offer.wage*1.12)
		offer.reply = "Accepted   /   12% higher weekly wage"
	else:
		offer.reply = "Declined   /   Original terms still available"
	c._save()

# How much a club in the league wants him, as in the transfer market.
static func fit(c, team: int) -> float: return fit_in(c,c.rosters[team])

static func fit_in(c, roster: Array) -> float:
	var p := pro(c)
	var rival: Dictionary = c.Keeper.incumbent(c,roster)
	return c.skill+(p.potential-c.skill)*.3+(c.form-6.5)*2-rival.rating+.5*(rival.age-p.age)

## Clubs that would take him when his contract runs out.
static func scout_ahead(c) -> void:
	if not final_year(c) or not agreed(c).is_empty(): return
	var found := []
	for team in c.rosters.size():
		if team==owner(c) or team==c.club_id or fit(c,team)<-8: continue
		var pay: int = c.Market.salary(c,team)
		if pay*6>c.budgets[team]: continue
		found.append({"club":team,"wage":pay,"bonus":pay*6,"fee":0,"years":2 if pro(c).age<31 else 1,"fit":fit(c,team)})
	found.sort_custom(func(a,b): return a.fit>b.fit)
	pro(c).suitors = found.slice(0,2)

static func agree(c, index: int, years: int) -> bool:
	if index<0 or index>=suitors(c).size() or years not in [1,2,3]: return false
	var offer: Dictionary = suitors(c)[index]
	var deal := quote(offer,years,offer.years)
	var p := pro(c)
	p.agreed = {"club":deal.club,"wage":deal.wage,"bonus":deal.bonus,"years":years,"league":c.competition_key}
	p.erase("suitors")
	p.erase("listed")
	c.offers = []
	c.trust = maxi(0,c.trust-6)
	c.Pathway.milestone(c,"Agreed to join "+c.CLUBS[deal.club])
	c.Legacy.ready(c)
	c.Legacy._story(c,"%s will join %s on a free transfer in the summer."%[p.name,c.CLUBS[deal.club]])
	c.Inbox.send(c,"agreed","Pre-contract signed","You join %s when this season ends. Trust −6 at %s."%[c.CLUBS[deal.club],c.CLUBS[owner(c)]],"Contract")
	c._save()
	return true

## Last act of the season, after loans have returned.
static func expire(c) -> void:
	var p := pro(c)
	c.years = 1
	if c.background or Academy.active(c) or p.get("stage",1)==0 and p.age<=18:
		# Scholars stay, and turn professional at 18.
		c.wage = maxi(c.wage,c.Market.salary(c,c.club_id))
		return
	var next: Dictionary = p.get("agreed",{})
	p.erase("suitors")
	p.erase("agreed")
	if next.get("league","")==c.competition_key and next.club!=c.club_id:
		join(c,next)
		return
	var t := talks(c)
	if t.is_empty() or t.status=="Refused": t = begin(c)
	if t.status!="Refused":
		# The last offer stays on the table for the first rounds.
		t.status = "Open"
		t.until = 4
		t.season = c.season+1
		t.week = 1
	p.unsigned = {"from":c.club_id,"season":c.season+1,"rounds":0,"seen":false}
	c.offers = []
	c.signed = false

## Free move inside the league.
static func join(c, deal: Dictionary) -> void:
	var p := pro(c)
	var before: String = c.club
	c.Terms.release(c)
	var bonus: int = mini(deal.bonus,c.budgets[deal.club])
	c.budgets[deal.club] -= bonus
	c.Market._swap(c,c.club_id,deal.club,9,0)
	c.club_id = deal.club
	c.wage = deal.wage
	c.years = deal.years
	c.earnings += bonus
	c.trust = 55
	c.offers = []
	p.joined = c.season+1
	for key in ["promise","coach_review","listed"]: p.erase(key)
	settled(c)
	c.Arrival.begin(c,before,0)
	c.Legacy.ready(c)
	c.Legacy._story(c,"%s leaves %s and joins %s on a free transfer."%[p.name,before,c.club])

## Any signature ends the search.
static func settled(c) -> void:
	for key in ["unsigned","suitors","agreed","trials","trial_report"]: pro(c).erase(key)

## Offers while out of contract. New clubs come in as weeks go by, for less money.
static func scout(c) -> void:
	c.offers = []
	var p := pro(c)
	var u: Dictionary = p.unsigned
	var t := talks(c)
	if t.has("until") and c.week>=t.until and t.status=="Open": t.status = "Withdrawn"
	var limit: float = -8.0-u.rounds
	var pay_cut := clampf(1.0-.04*u.rounds,.6,1.0)
	var found := []
	var spare := []
	for team in c.rosters.size():
		if team==c.club_id: continue
		var liked: bool = p.get("trials",{}).get(team,0)==c.season
		var value := fit(c,team)
		var pay: int = maxi(500,50*roundi(c.Market.salary(c,team)*pay_cut*(.9 if liked else 1.0)/50.0))
		if pay*5>c.budgets[team]: continue
		var offer := {"club":team,"wage":pay,"bonus":pay*5,"fee":0,"years":2 if value>=-4 and p.age<33 else 1,"fit":value+(20 if liked else 0)}
		spare.append(offer)
		if not liked:
			if value<limit: continue
			# Not every club that could use him calls in the same week.
			var dice := RandomNumberGenerator.new()
			dice.seed = hash(["free agent",c.competition_key,c.season,c.week,team])
			if dice.randf()>.45: continue
		found.append(offer)
	var best := func(a,b): return a.fit>b.fit
	found.sort_custom(best)
	# Nobody is left waiting for ever.
	if found.is_empty() and u.rounds>=2 and not spare.is_empty():
		spare.sort_custom(best)
		found.append(spare[0])
	c.offers = found.slice(0,3)

## Clubs above his level that still let him try.
static func trials(c) -> Array:
	var p := pro(c)
	if not unattached(c) or c.fitness<60 or c.Medical.injured(p) or p.get("trial_day","")==str([c.season,c.week]): return []
	var calling: Array = c.offers.map(func(o): return o.club)
	var out := range(c.rosters.size()).filter(func(team):
		return team!=c.club_id and team not in calling and fit(c,team)>=-26 and p.get("trials",{}).get(team,0)!=c.season)
	out.sort_custom(func(a,b): return c._strength(a)>c._strength(b))
	return out if out.size()<=3 else [out[0],out[out.size()/2],out[-1]]

static func trial_fixture(c, team: int) -> Dictionary:
	return {"academy":true,"trial":true,"free":team,"key":"Trial match","cup":false,"away":false,"id":c.kit_id(team)}

## The hopefuls: the club's bench, filled up with other triallists.
static func trial_side(c, team: int) -> Array:
	var bench: Array = c.rosters[team].slice(11,18).duplicate(true)
	var side := []
	for i in 11:
		if i==9:
			side.append(pro(c).duplicate())
			continue
		var role: String = c.Keeper.role(c,i)
		var pick := bench.find_custom(func(p): return p.position==role)
		if pick>=0:
			side.append(bench.pop_at(pick))
			continue
		var id: int = 40000000+(c.season*4001+c.week*131+team*17+i)%900000
		var guest := {"position":role,"age":18+(id%9),"rating":clampi(roundi(c._strength(team))-9+id%6,50,80),
			"name":c.FIRST[id%c.FIRST.size()]+" "+c.LAST[(id*7)%c.LAST.size()]}
		c.Development.initialize(guest,id,false)
		side.append(guest)
	for i in 11:
		side[i].number = i+1
		if i!=9: side[i].erase("shirt")
	return side

static func trial_result(c, team: int, stats: Dictionary) -> Dictionary:
	var p := pro(c)
	var good: bool = stats.get("reds",0)==0 and (stats.rating>=6.8 or stats.goals+stats.assists>0)
	p.trial_day = str([c.season,c.week])
	var report := {"club":team,"passed":good,"rating":stats.rating,"involved":stats.goals+stats.assists,"passes":stats.completed}
	p.trial_report = report
	c.learn(stats)
	c.fitness = maxi(45,c.fitness-8)
	if good:
		if not p.has("trials"): p.trials = {}
		p.trials[team] = c.season
		var pay: int = maxi(500,50*roundi(c.Market.salary(c,team)*clampf(1.0-.04*p.unsigned.rounds,.6,1.0)*.9/50.0))
		c.offers.push_front({"club":team,"wage":pay,"bonus":mini(pay*5,c.budgets[team]),"fee":0,"years":1,"fit":fit(c,team)+20})
		c.offers = c.offers.slice(0,3)
		c.Inbox.send(c,"trial%d"%team,"Offer after your trial","%s want to sign you."%c.CLUBS[team],"Offers")
	c._save()
	return report

## A round without a club: no wage, and rust unless he trains.
static func wait(c) -> void:
	var u: Dictionary = pro(c).unsigned
	u.rounds += 1
	c.form = lerpf(c.form,6.3,.12)
	c.fitness = clampi(c.fitness+(1 if c.trained else -3),45,100)
	pro(c).fitness = c.fitness

## Messages and offers once the new round is set.
static func update(c) -> void:
	if not senior(c) or c.background: return
	var p := pro(c)
	if unattached(c):
		if not c.offers.is_empty():
			c.Inbox.send(c,"free","%d club%s interested"%[c.offers.size(),"" if c.offers.size()==1 else "s"],"%s. Offers change every round."%", ".join(c.offers.map(func(o): return c.CLUBS[o.club])),"Offers")
		return
	if c.years!=1: return
	var signed_on := not agreed(c).is_empty()
	if c.week==1 and not signed_on:
		c.Inbox.send(c,"final","Last year of your contract","%s decide after round %d whether they want to keep you."%[c.CLUBS[owner(c)],half(c)-1],"Contract")
	if signed_on: return
	if c.week>=half(c) and talks(c).is_empty() and not c.signed:
		if p.has("loan"):
			c.Inbox.send(c,"parent","Your contract ends in the summer","%s will talk to you after the loan. Other clubs may already make an offer."%c.CLUBS[owner(c)],"Contract")
		elif begin(c).status=="Open":
			c.Inbox.send(c,"renew","New contract on the table","%s want you to stay. The offer stands until the season ends."%c.club,"Contract")
		else:
			c.Inbox.send(c,"leave","No new contract","%s do not plan with you next season. Better form can still change that."%c.club,"Contract")
	if c.week==half(c)+1 or c.week==c.rounds()-3:
		var before := suitors(c).size()
		scout_ahead(c)
		if suitors(c).size()>before:
			c.Inbox.send(c,"ahead%d"%c.week,"Clubs ask about next season","You can agree a free transfer for the summer now.","Offers")
	if c.week==c.rounds()-1:
		c.Inbox.send(c,"ending","Two rounds left on your contract","Without a signature you are out of contract after round %d."%c.rounds(),"Contract")
