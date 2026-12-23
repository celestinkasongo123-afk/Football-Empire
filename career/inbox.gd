extends RefCounted

static func rows(c):
	return c.squad()[9].get("mail",[])

static func unread(c):
	return rows(c).filter(func(m):return not m.read).size()

static func send(c,key,title,body,link):
	var p=c.squad()[9]
	if not p.has("mail"): p.mail=[]
	var id=str([c.season,c.week,c.competition_key,c.club_id,key])
	for m in p.mail:
		if m.id==id: return
	p.mail.push_front({"id":id,"date":"S%02d  R%02d"%[c.season,c.week],"title":title,"body":body,"link":link,"read":false})
	if p.mail.size()>40: p.mail.pop_back()

static func update(c):
	if c.mode!="player" or c.background or c.Contract.unattached(c): return
	var p=c.squad()[9]
	if c.week in [3,14] and not c.offers.is_empty():
		send(c,"deadline","Last round to decide","%d offer%s after this league match."%[c.offers.size()," expires" if c.offers.size()==1 else "s expire"],"Offers")
	var d=c.match_plan()
	if p.get("previous_role","")!=d.role:
		p.previous_role=d.role
		send(c,"role","Selection   /   "+d.role,d.reason,"Manager")
	var loan=p.get("loan",{})
	if loan.has("end") and loan.minutes>=180 and not loan.get("alerted",false):
		loan.alerted=true
		send(c,"extend","Loan extension available","Extend before playing round %d to stay through season end."%loan.end,"Agent")

static func install(c,deal):
	var p=c.squad()[9]
	p.erase("promise")
	var target=deal.get("minutes",0)
	if target in [180,360] and not deal.get("academy",false):
		p.promise={"target":target,"played":0,"rounds":0,"status":"Active"}
		send(c,"signed","Playing time agreed","%d minutes over your first six league rounds at %s."%[target,c.club],"Manager")

static func advance(c,minutes):
	var p=c.squad()[9]
	var r=p.get("promise",{})
	if r.get("status","")!="Active" or p.has("loan"): return
	r.rounds+=1
	r.played+=minutes
	if r.rounds==6:
		r.status="Met" if r.played>=r.target else "Shortfall"
		send(c,"minutes","Playing time   /   "+r.status,"%d of %d minutes played. "%[r.played,r.target]+("Request a review with your manager." if r.status=="Shortfall" else "The club kept its word."),"Manager")

static func review(c):
	var p=c.squad()[9]
	var r=p.get("promise",{})
	if r.get("status","")!="Shortfall" or p.has("loan"): return
	r.status="Reviewed"
	c.trust=mini(100,c.trust+5)
	send(c,"review","Manager response","We fell short. You will get more consideration for selection. Trust +5.","Manager")
	c._save()
