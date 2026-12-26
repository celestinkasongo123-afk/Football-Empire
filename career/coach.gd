extends RefCounted

static func report(c):
	var r=c.squad()[9].get("coach_review",{})
	return r if r.get("club","")==c.club else {}

static func start(c,impact):
	if c.mode!="player" or c.Contract.unattached(c) or preload("res://career/academy.gd").active(c): return false
	var prior=report(c)
	if prior.get("games",[]).size() in [1,2] or prior.get("active",false): return false
	c.squad()[9].coach_review={"club":c.club,"active":true,"impact":impact,"games":[],"hits":0,"bonus":0}
	c._save()
	return true

static func record(c,minutes,rating,goals,assists,conceded=1):
	var r=report(c)
	if minutes<=0 or not r.get("active",false): return
	var hit=goals+assists>0 if r.impact else rating>=6.5
	if c.Keeper.mine(c) and r.impact: hit=conceded==0 or rating>=7.4
	if hit: r.hits+=1
	r.games.append({"opponent":c.opponent(),"minutes":minutes,"rating":rating,"goals":goals,"assists":assists,"hit":hit}.merged({"conceded":conceded} if c.Keeper.mine(c) else {}))
	if r.games.size()==3:
		r.active=false
		if r.hits>=2:
			r.bonus=mini(100-c.trust,6 if r.impact else 4)
			c.trust+=r.bonus
