extends RefCounted

static func reputation(c):
	var p=c.squad()[9]
	var row=c.legacy.get("lifetime",{}).get(p.id,{})
	return clampi(int(row.get("apps",0)/4)+row.get("goals",0)+row.get("assists",0)+(row.get("clean",0)+int(p.get("keeping",{}).get("all",{}).get("pens",0)) if p.position=="GK" else 0)+row.get("awards",0)*8+row.get("titles",0)*5+p.get("caps",0)*2,0,100)

static func milestone(c,title):
	var p=c.squad()[9]
	if not p.has("journal"): p.journal=[]
	p.journal.push_front("S%02d   R%02d     %s     /     %s"%[c.season,mini(c.week,c.rounds()),title,c.club])

static func appearance(c,goals,assists):
	var p=c.squad()[9]
	var row=c.legacy.get("lifetime",{}).get(p.id,{})
	for key in ["apps","goals","assists"]:
		var n=row.get(key,0)
		var goals_delta=goals if key=="goals" else assists if key=="assists" else 1
		for mark in [1,10,25,50,100,150,200,300,400,500]:
			if p.get("last_"+key,0)<mark and n>=mark and (n<mark+goals_delta or p.has("last_"+key)):
				milestone(c,{"apps":"League debut","goals":"First league goal","assists":"First league assist"}[key] if mark==1 else "%d league %s"%[mark,key])
		p["last_"+key]=n

static func honours(c):
	if c.legacy.get("honours",[]).is_empty(): return
	var year=c.legacy.honours.back()
	if year.champion==c.club: milestone(c,"League champion")
	# The real awards of the league are remembered when their evening is over.
	if c.legacy.get("nights",{}).get(year.season,{}).has("league"): return
	for i in year.awards.size():
		var podium=year.awards[i]
		if podium.size() and podium[0].id==c.squad()[9].id: milestone(c,c.Legacy.PRIZES[i])

static func talk(c,challenge):
	var p=c.squad()[9]
	if p.get("talk_round","")==str([c.season,c.week]) or c.Contract.unattached(c): return
	p.talk_round=str([c.season,c.week])
	var change=3 if challenge and c.form>=6.8 else -2 if challenge else 1
	c.trust=clampi(c.trust+change,0,100)
	p.feedback="Your form backs your case. +3 trust" if change==3 else "Show me more consistency. −2 trust" if change<0 else "Keep working and stay ready. +1 trust"
	c._save()

static func request(c):
	var p=c.squad()[9]
	if c.signed or p.has("loan") or p.get("listed",false) or c.Contract.unattached(c) or not c.Contract.agreed(c).is_empty() or preload("res://career/academy.gd").active(c): return
	p.listed=true
	c.trust=maxi(0,c.trust-4)
	c.Market.recruit(c)
	c._save()

static func negotiate(c,index):
	if index<0 or index>=c.offers.size() or c.signed or not (c.Market.open(c) or c.Contract.unattached(c)): return
	var offer=c.offers[index]
	if offer.has("reply"): return
	if offer.get("fit",0)+reputation(c)*0.1>=0:
		offer.wage+=roundi(offer.wage*.12)
		offer.reply="Accepted   /   12% higher weekly wage"
	else:
		offer.reply="Declined   /   Original terms still available"
	c._save()

static func hosts(c):
	var result=[]
	if c.mode!="player" or c.signed or not c.Market.open(c) or c.Contract.unattached(c) or c.squad()[9].has("loan") or preload("res://career/academy.gd").active(c): return result
	for i in c.rosters.size():
		if i!=c.club_id and c.Keeper.incumbent(c,c.rosters[i]).rating<=c.skill+6: result.append(i)
	result.sort_custom(func(a,b): return c.Keeper.incumbent(c,c.rosters[a]).rating<c.Keeper.incumbent(c,c.rosters[b]).rating)
	return result.slice(0,3)

static func loan(c,host,short_term=false):
	if host not in hosts(c): return
	var p=c.squad()[9]
	p.loan={"parent":c.club_id,"trust":c.trust,"minutes":0}
	if short_term: p.loan.end=c.week+5
	p.erase("listed")
	p.erase("coach_review")
	c.Market._swap(c,c.club_id,host,9,0)
	c.club_id=host
	c.trust=65
	c.signed=true
	c.offers=[]
	c.Arrival.begin(c,c.CLUBS[p.loan.parent],0,true)
	milestone(c,"Loan started")
	c._save()

static func recall(c):
	var p=c.squad()[9]
	if not p.has("loan"): return
	var parent=p.loan.parent
	if p.loan.has("bid"): c.Inbox.send(c,"expired","Loan offer expired","No contract was signed. You have returned to "+c.CLUBS[parent]+".","Agent")
	c.Market._swap(c,c.club_id,parent,9,0)
	c.club_id=parent
	c.trust=mini(100,p.loan.trust+maxi(0,roundi((c.form-6.5)*5)))
	p.erase("loan")
	p.erase("coach_review")
	milestone(c,"Loan completed")
