extends RefCounted

# All quotes are derived from the original offer, including after a wage counter.
static func quote(offer,years,incentive):
	var deal=offer.duplicate(true)
	deal.years=years
	deal.wage=roundi(offer.wage*(1.0+0.05*(years-offer.years)))
	if offer.get("minutes",0)==360: deal.wage=roundi(deal.wage*0.95)
	deal.reward=0
	if incentive:
		deal.bonus=offer.bonus/2
		deal.reward=offer.bonus*3/4
	return deal

static func install(c,deal):
	var p=c.squad()[9]
	p.erase("incentive")
	if deal.reward>0:
		p.incentive={"reward":deal.reward,"rounds":0,"hits":0,"status":"Active"}

static func advance(c,minutes,rating):
	var p=c.squad()[9]
	if p.has("loan"):
		var loan=p.loan
		loan.minutes=loan.get("minutes",0)+minutes
		preload("res://career/buyout.gd").track(c,minutes,rating)
		return
	var bonus=p.get("incentive",{})
	if bonus.get("status","")!="Active": return
	bonus.rounds+=1
	if minutes>0 and rating>=6.5: bonus.hits+=1
	if bonus.hits==3:
		bonus.status="Paid"
		c.earnings+=bonus.reward
		c.Pathway.milestone(c,"Performance bonus paid   £%d"%bonus.reward)
	elif bonus.rounds==6:
		bonus.status="Missed"
		c.budgets[c.club_id]+=bonus.reward
		c.Pathway.milestone(c,"Performance target missed")

static func release(c):
	var p=c.squad()[9]
	var bonus=p.get("incentive",{})
	if bonus.get("status","")=="Active": c.budgets[c.club_id]+=bonus.reward
	p.erase("incentive")

static func extend(c):
	var loan=c.squad()[9].get("loan",{})
	if not loan.has("end") or loan.get("minutes",0)<180: return false
	loan.erase("end")
	c.Pathway.milestone(c,"Loan extended to season end")
	c._save()
	return true
