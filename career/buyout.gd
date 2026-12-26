extends RefCounted

const MINUTES=270
const RATING=6.8

static func average(loan):
	return loan.get("rating_sum",0.0)/maxi(1,loan.get("apps",0))

static func track(c,minutes,rating):
	var p=c.squad()[9]
	var loan=p.loan
	if minutes>0:
		loan.apps=loan.get("apps",0)+1
		loan.rating_sum=loan.get("rating_sum",0.0)+rating
	if loan.has("bid") or loan.get("declined",false): return
	if loan.minutes<MINUTES or average(loan)<RATING: return
	# There must be a decision round before the scheduled return.
	if c.week>=loan.get("end",c.rounds()): return
	var wage=maxi(1000,c.Market.salary(c,c.club_id))
	var fee=wage*(30+maxi(0,32-p.age)*10)*c.years
	loan.unfunded=c.budgets[c.club_id]<fee+wage*4
	if loan.unfunded: return
	loan.bid={"fee":fee,"wage":wage,"bonus":wage*4,"years":3 if p.age<28 else 2,
		"other":c.Keeper.incumbent(c,c.rosters[loan.parent]).id}
	c.Inbox.send(c,"buyout","Permanent offer from "+c.club,"Decide before your final loan fixture.","Loan report")

static func decide(c,accept):
	if c.mode!="player": return false
	var p=c.squad()[9]
	var loan=p.get("loan",{})
	if not loan.has("bid"): return false
	if not accept:
		loan.erase("bid")
		loan.declined=true
		c.Inbox.send(c,"decline","Permanent offer declined","Your current loan continues as agreed.","Agent")
		c._save()
		return true
	var deal=loan.bid
	var parent=loan.parent
	var other=c.Keeper.incumbent(c,c.rosters[parent])
	var cost=deal.fee+deal.bonus
	if other.id!=deal.other or c.budgets[c.club_id]<cost: return false
	# The exchange already happened at loan registration. Settle ownership only.
	var old=p.get("incentive",{})
	if old.get("status","")=="Active": c.budgets[parent]+=old.reward
	p.erase("incentive")
	p.erase("promise")
	p.erase("loan")
	c.budgets[parent]+=deal.fee
	c.budgets[c.club_id]-=cost
	c.wage=deal.wage
	c.years=deal.years
	c.earnings+=deal.bonus
	c.signed=true
	c.offers=[]
	c.transfers.append("S%d W%02d   %s signs for %s   /   £%d   •   %s stays at %s"%[c.season,c.week,p.name,c.club,deal.fee,other.name,c.CLUBS[parent]])
	c.deals.append({"season":c.season,"week":c.week,"from":parent,"to":c.club_id,"incoming":p.id,"outgoing":other.id,"fee":deal.fee,"buyout":true})
	c.Pathway.milestone(c,"Loan made permanent")
	c.Inbox.send(c,"permanent","Contract signed","Your loan is now permanent. Your signing bonus is £%d."%deal.bonus,"Offers")
	c._save()
	return true
