extends RefCounted

const DRILLS = ["Balanced","Finishing","Passing","Pace","Recovery"]

func calendar(a):
	var c = a.career
	a.clear("club")
	a.header("Calendar    /    "+c.club)
	a.label("ROUND        MATCH DATE                   FIXTURE",110,235,20,a.DIM)
	var rows = c.rounds()/2
	var step = 617/rows
	var px = mini(24,step-6)
	for i in c.rounds():
		var n = i+1
		var x = 108+866*(i/rows)
		var y = 280+step*(i%rows)
		var pair = c.fixtures(n)[0]
		var home = pair[0]==c.club_id
		var result = "Next" if n==c.week else ""
		if n<c.week:
			for j in c.CLUBS.size()/2:
				var item = c.archive[((c.season-1)*c.rounds()+i)*(c.CLUBS.size()/2)+j]
				if item[2]==pair[0] and item[3]==pair[1]:
					result = "%d – %d"%[item[4],item[5]] if home else "%d – %d"%[item[5],item[4]]
		a.rect(x,y,840,step-2,a.BLUE if n==c.week else a.PANEL)
		a.label("%02d"%n,x+21,y+1,px,a.LIME)
		a.label(c.match_date(n),x+94,y+1,px)
		a.label("H" if home else "A",x+318,y+1,px,a.DIM)
		a.label(c.CLUBS[c.opponent_id(n)],x+371,y+1,px,a.PAPER,348)
		a.label(result,x+727,y+1,px,a.LIME)
	a.button("Back",924,a.hub)
	a.label("H   Home     /     A   Away     •     Your score first",975,938,25,a.DIM)

func development(a):
	var c = a.career
	var p = c.squad()[9]
	a.clear("club")
	a.header("Development    /    "+p.name)
	a.button("Inbox   /   %d"%c.Inbox.unread(c),927,inbox.bind(a),108,310)
	a.button("My career",927,pathway.bind(a),675,263)
	if not a.Academy.active(c): a.button("Coach review",927,coach_review.bind(a),986,808)
	a.rect(108,240,830,630,a.PANEL)
	a.label("%s     /     %s foot     /     Age %d"%[p.nation,p.foot,p.age],146,275,26,a.DIM,730)
	a.label("%.1f OVR     /     %d potential"%[c.skill,p.potential],146,338,39,a.LIME,780,true)
	var attributes = ["pace","finishing","passing","control","defending","stamina"]
	for i in attributes.size():
		var y = 448+64*i
		var value = p[attributes[i]]
		a.label(attributes[i].capitalize(),147,y,26)
		a.rect(381,y+14,410,10,a.INK)
		a.rect(381,y+14,410*value/100.0,10,a.LIME)
		a.label(value,838,y,25)
	a.label("Fitness  %d     /     Trust  %d     /     Form  %.1f"%[c.fitness,c.trust,c.form],986,245,27,a.LIME)
	a.label("Session complete" if c.trained else "Choose one session this round",986,318,34,a.PAPER,830,true)
	if not c.trained:
		for i in DRILLS.size():
			a.button(DRILLS[i],416+86*i,drill.bind(a,i),986,808)
	else:
		a.label("Next session available after the match.",986,415,28,a.DIM)
	a.button("Back",927,a.hub,435,215)

func drill(a,index):
	a.career.train(index)
	development(a)

func transfers(a,note=""):
	var c = a.career
	a.clear("club")
	a.header("Transfer centre    /    "+c.club)
	var player = c.mode=="player"
	a.rect(108,240,806,619,a.PANEL)
	a.label("CONTRACT" if player else "LEAGUE BUSINESS",142,274,23,a.LIME)
	if player:
		a.label(c.squad()[9].name,142,331,46,a.PAPER,726,true)
		a.label("£%d   /   week      •      %d seasons left"%[c.wage,c.years],142,432,30)
		a.label("Career earnings     £%d"%c.earnings,142,502,29,a.DIM)
		a.label("Manager trust    %d     /     Form    %.1f"%[c.trust,c.form],142,571,27,a.DIM)
		var b=c.squad()[9].get("incentive",{})
		if b.is_empty(): a.label("Club budget    £%d"%c.budgets[c.club_id],142,636,26,a.DIM)
		else: a.label("£%d  •  %s   /   6.5+ ratings %d/3   •   Rounds %d/6"%[b.reward,b.status,b.hits,b.rounds],142,636,24,a.LIME,735)
		a.button("Extend contract",721,renew.bind(a),142,728)
		a.label("OFFERS     /     WINDOWS   01–03   &   12–14",970,274,22,a.LIME)
		for i in c.offers.size():
			var offer = c.offers[i]
			var y = 340+i*257
			a.rect(970,y,840,239,a.PANEL)
			a.label(c.CLUBS[offer.club],998,y+14,34,a.PAPER,770,true)
			a.label("£%d / wk    •    %d years    •    £%d signing bonus"%[offer.wage,offer.years,offer.bonus],998,y+75,24,a.DIM)
			a.button("Review offer",y+137,review.bind(a,i),998,780)
		if c.offers.is_empty():
			a.label("No active offers",970,363,36)
	else:
		a.label("League transfers",143,362,40)
		a.label("Budget     £%d"%c.budgets[c.club_id],143,553,30,a.LIME)
		a.label("Open the log for completed squad moves.",143,462,27)
		a.label("Player contracts are managed in Player Career.",967,359,27,a.DIM)
	a.label(note,110,866,25,a.LIME,1630)
	a.button("Back",925,a.hub,108,440)
	a.button("World scouting",925,a.global_ui.show_panel.bind(a,1,3),566,383)
	a.button("Transfer log",925,log_screen.bind(a),970,400)
	a.button("Free agents",925,agents.bind(a),1390,420)

func review(a,index,years=0,incentive=false):
	var c=a.career
	var offer=c.offers[index]
	if years==0: years=offer.years
	var deal=c.Terms.quote(offer,years,incentive)
	a.clear("offer")
	a.header("Contract talks    /    "+c.CLUBS[offer.club])
	a.rect(108,225,1700,264,a.PANEL)
	a.label("£%d per week     •     £%d on signing     •     £%d transfer fee"%[deal.wage,deal.bonus,deal.fee],145,262,37,a.LIME,1620,true)
	a.label("Earn £%d extra with a 6.50 rating in three of your first six league rounds."%deal.reward if incentive else "Guaranteed signing payment. No performance conditions.",145,348,29,a.PAPER,1620)
	a.label("U18 move ends your current mentor programme." if offer.get("academy",false) else "Each extra year adds 5% of the offered wage. Each year removed costs 5%.",145,411,26,a.DIM,1620)
	for i in [1,2,3]:
		var term_button=a.button(("•  " if years==i else "")+str(i)+(" year" if i==1 else " years"),528,review.bind(a,index,i,incentive),108+(i-1)*574,554)
		if years==i: term_button.grab_focus()
	if not offer.get("academy",false):
		a.button("Switch to guaranteed pay" if incentive else "Compare performance bonus",633,review.bind(a,index,years,not incentive),108,820)
	if offer.has("reply"): a.label(offer.reply,973,646,28,a.LIME,830)
	else: a.button("Ask for 12% more",633,counter.bind(a,index,years,incentive),973,835)
	if not offer.get("academy",false):
		var choice=offer.get("minutes",0)
		for i in 3:
			var caption=["No minutes clause","180 min   /   6 rounds","360 min   /   −5% wage"][i]
			a.button(("•  " if choice==180*i else "")+caption,722,set_minutes.bind(a,index,years,incentive,i*180),108+i*574,550,65)
	a.button("Back to offers",812,transfers.bind(a),108,540)
	a.button("Reject offer",812,reject_offer.bind(a,index),682,540)
	if c.budgets[offer.club]>=deal.fee+deal.bonus+deal.reward:
		a.button("Sign contract",812,sign_offer.bind(a,index,years,incentive),1256,552)
	else: a.label("Outside club budget",1256,825,28,a.DIM)

func reject_offer(a,index):
	a.career.offers.remove_at(index)
	a.career._save()
	transfers(a,"Offer declined.")

func sign_offer(a,index,years=0,incentive=false):
	if a.career.accept_offer(index,years,incentive):
		transfers(a,"Contract signed. Your new teammates are listed in Squad.")
	else:
		transfers(a,"This offer has expired.")

func renew(a):
	transfers(a,"Contract extended." if a.career.renew() else "An extension is unavailable under the current contract.")

func log_screen(a):
	a.clear("offer")
	a.header("Transfer log")
	var entries = a.career.transfers
	if entries.is_empty():
		a.label("No completed transfers yet.",110,310,29,a.DIM)
	for i in mini(entries.size(),11):
		a.rect(108,238+59*i,1702,55,a.PANEL)
		a.label(entries[-1-i],134,247+59*i,24,a.PAPER,1650)
	a.button("Back",937,transfers.bind(a))

func saves(a,note=""):
	a.clear("club")
	a.header("Save management    /    "+a.career.mode.capitalize())
	a.label("Manual checkpoints are separate from the automatic save.",108,249,29,a.DIM)
	a.button("Save checkpoint",351,checkpoint.bind(a))
	a.button("Load checkpoint…",442,confirm_load.bind(a,false))
	a.button("Restore backup…",533,confirm_load.bind(a,true))
	a.button("Career saves…",624,a.confirm_reset)
	if a.career.mode=="player" and a.career.squad()[9].age>=18:
		a.button("Retire into management…",351,retirement.bind(a),747,705)
	a.label(note,108,753,28,a.LIME)
	a.button("Back",914,a.hub)

func checkpoint(a):
	saves(a,"Checkpoint saved." if a.career.manual_save() else "Checkpoint could not be written.")

func confirm_load(a,backup):
	a.clear("club")
	a.header("Replace current progress with the "+("backup" if backup else "checkpoint")+"?")
	a.button("Keep current progress",351,saves.bind(a))
	a.button("Restore",442,restore.bind(a,backup))

func restore(a,backup):
	var c = a.career
	var ok = c.restore_backup(c.mode) if backup else c.load_manual()
	if ok:
		a.hub()
	else:
		saves(a,"No valid save found.")

func bench(a,slot=-1):
	var g = a.game
	a.clear("bench")
	a.header("Substitutions     /     %d of 5 used"%g.used_reserves.size())
	a.label("Choose an available starter, then a reserve. Players involved in the current move cannot leave.",110,213,25,a.DIM)
	var focus
	for i in 11:
		var p = g.lineup[i]
		var text = "%02d    %s    %s     •     %d%% energy"%[p.number,p.position,p.name,roundi(g.energy[i]*100)]
		var y = 288+i*62
		if g.can_replace(i):
			a.button(text,y,bench.bind(a,i),110,844,56)
			if slot==i:
				a.rect(98,y,8,56,a.LIME)
		else:
			a.label(text,139,y+10,25,a.DIM,808)
	for i in range(11,18):
		var p = a.career.squad()[i]
		var text = "%02d    %s    %s     •     %d OVR"%[p.number,p.position,p.name,p.rating]
		var y = 288+(i-11)*63
		if slot>=0 and not i in g.used_reserves and (slot==0)==(p.position=="GK"):
			var option = a.button(text,y,make_change.bind(a,slot,i),996,810,56)
			if not focus: focus = option
		else:
			a.label(text,1020,y+11,25,a.DIM,750)
	if focus: focus.grab_focus()
	if g.minute<1 or g.minute>=89:
		a.label("Available from minute 1 until minute 89.",998,782,26,a.LIME)
	a.button("Back to pause",900,a.pause,996,810)

func make_change(a,slot,reserve):
	if a.game.replace(slot,reserve,a.career.squad()[reserve]):
		bench(a)

func retirement(a):
	var c = a.career
	a.clear("club")
	a.header("Retire into management?")
	a.label(c.squad()[9].name+"    /    "+c.club,108,266,40,a.LIME)
	a.label("Take charge in season %d, round %d. An academy graduate will take your place."%[c.season,c.week],108,372,31)
	a.label("Your player career stays available. Management continues in a new save.",108,445,30,a.DIM)
	a.button("Keep playing",625,saves.bind(a))
	a.button("Become manager",720,appoint.bind(a))

func appoint(a):
	var coach = a.career.retire_to_management()
	if coach==null:
		saves(a,"Could not create manager save.")
		return
	a.career = coach
	a.hub()

const Free = preload("res://career/free_agents.gd")

func track_agent(a,id,index,view):
	for entry in Free.pool(a.career):
		if entry.player.id==id:
			entry.tracked=not entry.get("tracked",false)
			a.career._save()
			break
	agents(a,index,view)

func agents(a,index=0,view=0):
	var c=a.career
	if c.mode=="manager" and c.legacy.get("agent_year",0)!=c.season:
		Free.intake(c)
		c._save()
	var rows=Free.browse(c,view)
	a.clear("offer")
	a.header("Transfers   /   Free agents")
	a.button("Transfer centre",909,transfers.bind(a),108,430)
	for i in Free.VIEWS.size():
		var title=Free.VIEWS[i]
		if i==view: title="•  "+title
		a.button(title,182,agents.bind(a,0,i),108+i*430,410,50)
	if rows.is_empty():
		a.label("No players match this filter. Try All players.",108,300,31)
		return
	index=clampi(index,0,rows.size()-1)
	var e=rows[index]
	var p=e.player
	a.rect(108,240,594,615,a.PANEL)
	a.home.type(a,"UNATTACHED    /    "+p.position,139,273,27,525,a.LIME)
	a.home.type(a,p.name,139,340,44,532,a.PAPER,true)
	a.home.type(a,"Age %d     •     %d OVR     •     %d POT"%[p.age,p.rating,p.potential],139,422,26,526)
	a.home.type(a,"From "+c.CLUBS[e.from] if e.from>=0 else "Independent player",139,482,27,530,a.DIM)
	a.home.type(a,"Signing cost    £%d"%Free.cost(p),139,537,29,530,a.LIME)
	var slot=Free.opening(c,c.club_id,e)
	a.button("Remove from shortlist" if e.get("tracked",false) else "Add to shortlist",685,track_agent.bind(a,p.id,index,view),139,527,65)
	if c.mode=="manager":
		if slot>=0 and c.Market.open(c):
			var old=c.squad()[slot]
			a.home.type(a,"Releases "+old.name,139,588,25,522,a.DIM)
			a.home.type(a,"%d → %d OVR     •     %d → %d POT"%[old.rating,p.rating,old.potential,p.potential],139,629,25,522)
			a.button("Sign and release",762,sign_free.bind(a,p.id),139,527)
		else:
			a.label("No eligible opening or closed window",139,605,24,a.DIM,525)
	else:
		a.label("Your club handles recruitment.",139,605,24,a.DIM,525)
	var start=index/8*8
	for n in mini(rows.size()-start,8):
		var row=rows[start+n].player
		var prefix="★  " if rows[start+n].get("tracked",false) else ""
		var y=240+n*78
		a.rect(729,y,1080,73,a.PANEL if n%2==0 else a.INK)
		var tone=a.LIME if start+n==index else a.PAPER
		a.home.type(a,row.position,759,y+15,27,100,tone)
		a.home.type(a,prefix+row.name,885,y+13,30,600,tone,true)
		a.home.type(a,"%d OVR"%row.rating,1603,y+15,27,190,tone)
	a.button("Previous",909,agents.bind(a,posmod(index-1,rows.size()),view),750,430)
	a.button("Next",909,agents.bind(a,(index+1)%rows.size(),view),1200,430)

func sign_free(a,id):
	if a.career.mode=="manager" and Free.recruit_free(a.career,a.career.club_id,id):
		a.career._save()
		transfers(a,"Signed on a free transfer. Check the log for squad changes.")
	else: agents(a)

const Coach=preload("res://career/coach.gd")

func accept_target(a,impact):
	Coach.start(a.career,impact)
	coach_review(a)

func coach_review(a):
	var c=a.career
	var r=Coach.report(c)
	var plan=c.match_plan()
	a.clear("club")
	a.header("Coach review    /    "+c.squad()[9].name)
	a.rect(108,220,1700,162,a.PANEL)
	a.home.type(a,"%s    /    %s    •    Trust %d    •    Fitness %d"%[plan.status,plan.role,c.trust,c.fitness],142,239,38,1600,a.LIME,true)
	a.home.type(a,plan.reason,142,311,27,1600,a.PAPER)
	a.label("Meet your target in two of three senior league appearances at this club.",110,409,32,a.PAPER,1680,true)
	if not r.is_empty():
		var title="Goal or assist" if r.impact else "Rating of 6.5 or higher"
		var outcome="In progress" if r.active else ("Achieved    +%d trust"%r.bonus if r.hits>=2 else "Target missed")
		a.label("%s    /    %d of 2    •    %s"%[title,r.hits,outcome],110,477,30,a.LIME)
		for i in r.games.size():
			var g=r.games[i]
			var y=542+i*72
			a.rect(108,y,1700,67,a.PANEL)
			a.home.type(a,g.opponent,141,y+10,30,585,a.PAPER,true)
			a.label("%d min      %.2f rating      %d G      %d A"%[g.minutes,g.rating,g.goals,g.assists],770,y+13,27)
			a.label("Met" if g.hit else "Missed",1580,y+11,28,a.LIME if g.hit else a.DIM)
	else:
		a.label("Choose a focus before your next appearance.",110,530,36,a.LIME)
		a.label("Played and simulated league games count. Unused substitute appearances are skipped.",110,608,26,a.DIM)
		a.label("Changing clubs ends the review. Trust is capped at 100.",110,670,26,a.DIM)
	if not r.get("active",false):
		a.button("Consistency    /    6.5+ rating    •    +4 trust",801,accept_target.bind(a,false),108,834)
		a.button("Impact    /    Goal or assist    •    +6 trust",801,accept_target.bind(a,true),972,836)
	a.button("Development",920,development.bind(a))

const Pathway=preload("res://career/pathway.gd")

func act(a,callback,tab):
	callback.call()
	pathway(a,tab)

func counter(a,index,years=0,incentive=false):
	Pathway.negotiate(a.career,index)
	review(a,index,years,incentive)

func pathway(a,tab=0,page=0):
	var c=a.career
	var p=c.squad()[9]
	a.clear("club")
	a.header("My career    /    "+p.name)
	var tabs=["Training","Manager","Agent","Country","Milestones"]
	for i in tabs.size():
		var active=i==tab
		var button=a.button(("" if not active else "•  ")+tabs[i],209,pathway.bind(a,i),108+i*343,329)
		if active: button.grab_focus()
	a.rect(108,317,1700,546,a.PANEL)
	a.button("Development",915,development.bind(a),108,505)
	a.button("Career hub",915,a.hub,636,505)
	match tab:
		0:
			a.label("Personal session    /    Fitness %d    •    Potential %d"%[c.fitness,p.potential],149,356,38,a.LIME,1570,true)
			a.label("Session complete. Return next round." if c.trained else "Pick one attribute for +1 and +2 trust. Costs up to 9 fitness.",149,432,29)
			for i in 6:
				var key=c.Development.TRAITS[i]
				var title="%s    /    %d"%[key.capitalize(),p[key]]
				var x=149+819*(i%2)
				var y=515+102*(i/2)
				if c.trained or p[key]>=mini(99,p.potential+4):
					a.label(title+("   •   Max" if p[key]>=mini(99,p.potential+4) else ""),x,y,30,a.DIM)
				else: a.button(title,y,act.bind(a,c.train.bind([3,1,2,5,6,7][i]),0),x,785)
		1:
			var d=c.match_plan()
			var rival=c.squad()[d.reserve]
			a.label("%s    /    Trust %d    •    Form %.2f"%[d.status,c.trust,c.form],149,350,38,a.LIME,1570,true)
			a.home.type(a,d.role+"    /    "+d.reason,149,430,30,1570)
			a.home.type(a,"Competition    /    %s   %d OVR     •     You   %d OVR"%[rival.name,rival.rating,p.rating],149,500,31,1570)
			if p.get("talk_round","")==str([c.season,c.week]):
				a.label(p.feedback,149,640,33,a.LIME)
			else:
				a.label("Ask for minutes at 6.80 form or better for +3 trust. Below that you lose 2.",149,595,27,a.DIM,1580)
				a.button("Ask for more minutes",699,act.bind(a,Pathway.talk.bind(c,true),1),149,775)
				a.button("Commit to training   /   +1 trust",699,act.bind(a,Pathway.talk.bind(c,false),1),965,775)
			var r=p.get("promise",{})
			if not r.is_empty():
				a.label("%d/%d min   •   %d/6 rounds   •   %s"%[r.played,r.target,r.rounds,"Paused on loan" if p.has("loan") else r.status],144,794,27,a.LIME)
				if r.status=="Shortfall" and not p.has("loan"):
					a.button("Request review",785,act.bind(a,c.Inbox.review.bind(c),1),1164,555,65)
		2:
			a.label("£%d per week    /    %d seasons left"%[c.wage,c.years],149,350,37,a.LIME,1570,true)
			a.button("Transfer centre",915,transfers.bind(a),1164,644)
			if p.has("loan"):
				var expiry="through round %d"%p.loan.end if p.loan.has("end") else "until season end"
				a.home.type(a,"On loan from "+c.CLUBS[p.loan.parent]+" "+expiry,149,470,33,1550)
				a.label("%d league minutes played"%p.loan.get("minutes",0),149,557,31,a.LIME)
				a.button("Permanent offer" if p.loan.has("bid") else "Loan report",532,loan_report.bind(a),1010,740)
				if p.loan.has("end"):
					if p.loan.minutes>=180:
						a.button("Extend to season end",670,act.bind(a,c.Terms.extend.bind(c),2),149,820)
					else: a.label("Play 180 minutes before your final loan match to unlock an extension.",149,666,27,a.DIM)
			elif c.signed or a.Academy.active(c):
				a.label("Requests unavailable during academy development or after signing.",149,470,29)
			else:
				if not p.get("listed",false):
					a.button("Request transfer   /   −4 trust",442,act.bind(a,Pathway.request.bind(c),2),149,775)
				else: a.label("Listed for transfer",149,452,30,a.LIME)
				a.label("Review offers in Transfer centre",965,457,28,a.DIM)
				a.label("Select a loan to join immediately. Reach 180 minutes to extend a short loan.",149,558,28,a.PAPER,1580)
				var hosts=Pathway.hosts(c)
				if hosts.is_empty(): a.label("No suitable hosts. Windows open in rounds 1–3 and 12–14.",149,665,27,a.DIM)
				for i in hosts.size():
					var y=624+i*76
					a.home.type(a,c.CLUBS[hosts[i]],149,y+10,28,755,a.PAPER,true)
					a.button("Six rounds",y,act.bind(a,Pathway.loan.bind(c,hosts[i],true),2),930,390,66)
					a.button("Season",y,act.bind(a,Pathway.loan.bind(c,hosts[i]),2),1340,400,66)
		3:
			var youth=c.youth.filter(func(r):return r.status=="Selected").size()
			var caps=p.get("caps",0)
			a.label("%s    /    %d U18 games    •    %d senior caps    •    %d goals"%[p.nation,youth,caps,p.get("international_goals",0)],149,358,36,a.LIME,1580,true)
			a.label("Experience bonus    +%.2f to selection score"%preload("res://career/cups.gd").experience(c),149,464,31)
			a.label("Senior eligibility requires age 18 and 60 fitness. Selection also depends on form and squad strength.",149,550,26,a.DIM,1580)
			a.button("Youth record",695,a.global_ui.international.bind(a,c.competition_key,0,true),149,775)
			a.button("Senior record",695,a.global_ui.international.bind(a,c.competition_key),965,775)
		4:
			var row=c.legacy.get("lifetime",{}).get(p.id,{})
			a.label("Reputation %d / 100    •    %d league appearances    •    %d individual awards"%[Pathway.reputation(c),row.get("apps",0),row.get("awards",0)],149,355,34,a.LIME,1590,true)
			var log=p.get("journal",[])
			if log.is_empty(): a.label("New milestones and awards will appear here.",149,500,30,a.DIM)
			for i in mini(6,log.size()-page*6):
				a.home.type(a,log[page*6+i],149,448+i*63,29,1580)
			if page>0: a.button("Newer",915,pathway.bind(a,4,page-1),1164,310)
			if log.size()>6*(page+1): a.button("Older",915,pathway.bind(a,4,page+1),1490,318)

func set_minutes(a,index,years,incentive,minutes):
	a.career.offers[index].minutes=minutes
	a.career._save()
	review(a,index,years,incentive)

func inbox(a,page=0):
	var c=a.career
	var mail=c.Inbox.rows(c)
	a.clear("club")
	a.header("Agent inbox    /    %d unread"%c.Inbox.unread(c))
	a.button("Development",910,development.bind(a),108,430)
	if mail.is_empty(): a.label("Selection and contract updates will appear here after your next match.",112,270,31)
	for i in mini(5,mail.size()-page*5):
		var m=mail[page*5+i]
		var y=223+i*130
		a.rect(108,y,1700,119,a.PANEL)
		a.label(m.date,136,y+18,24,a.DIM)
		a.home.type(a,("•   " if not m.read else "")+m.title,325,y+10,32,1030,a.LIME if not m.read else a.PAPER,true)
		a.home.type(a,m.body,136,y+64,25,1250,a.PAPER)
		a.button(m.link,y+22,open_mail.bind(a,m),1410,370)
	if page>0: a.button("Newer",910,inbox.bind(a,page-1),573,340)
	if mail.size()>5*(page+1): a.button("Older",910,inbox.bind(a,page+1),940,340)
	if c.Inbox.unread(c)>0: a.button("Mark all read",910,read_all.bind(a,page),1310,498)

func read_all(a,page):
	for m in a.career.Inbox.rows(a.career): m.read=true
	a.career._save()
	inbox(a,page)

func open_mail(a,m):
	m.read=true
	a.career._save()
	if m.link=="Offers": transfers(a)
	elif m.link=="Loan report" and a.career.squad()[9].has("loan"): loan_report(a)
	elif m.link=="Loan report": pathway(a,2)
	else: pathway(a,2 if m.link=="Agent" else 1)

const Buyout=preload("res://career/buyout.gd")

func loan_report(a,note=""):
	var c=a.career
	var loan=c.squad()[9].loan
	a.clear("club")
	a.header("Loan report    /    "+c.club)
	a.rect(108,225,1700,238,a.PANEL)
	a.home.type(a,"PARENT CLUB    /    "+c.CLUBS[loan.parent]+"     •     FINAL ROUND    %02d"%loan.get("end",c.rounds()),145,255,28,1600,a.DIM)
	for i in 2:
		var x=145+i*824
		var score=loan.minutes if i==0 else Buyout.average(loan)
		var goal=Buyout.MINUTES if i==0 else Buyout.RATING
		var title="League minutes    %d / %d"%[score,goal] if i==0 else "Average rating    %.2f / %.2f"%[score,goal]
		a.label(title,x,318,35,a.PAPER,765,true)
		a.rect(x,401,745,10,a.INK)
		a.rect(x,401,745*clampf(float(score)/goal,0,1),10,a.LIME)
	a.button("Back to agent",905,pathway.bind(a,2),108,505)
	if loan.has("bid"):
		var d=loan.bid
		a.label("Permanent contract    /    £%d transfer fee"%d.fee,111,503,40,a.LIME,1650,true)
		a.label("£%d per week    •    %d years    •    £%d signing bonus"%[d.wage,d.years,d.bonus],111,595,31)
		a.home.type(a,"Sign before the final loan match. "+c.rosters[loan.parent][9].name+" will stay at "+c.CLUBS[loan.parent]+".",111,681,28,1650)
		a.label(note,111,772,26,a.LIME,1650)
		a.button("Decline and stay on loan",905,resolve_bid.bind(a,false),640,575)
		a.button("Sign permanently",905,resolve_bid.bind(a,true),1240,568)
	else:
		var message="Reach both targets before the final fixture to qualify for a permanent offer."
		if loan.get("declined",false): message="Offer declined. Your loan continues until the agreed return date."
		elif loan.get("unfunded",false): message="Your host cannot currently afford the transfer."
		a.home.type(a,message,110,533,32,1650,a.PAPER,true)
		a.label("Offers depend on the host club’s budget. Only senior league appearances count.",110,645,27,a.DIM,1650)

func resolve_bid(a,accept):
	if Buyout.decide(a.career,accept): pathway(a,2)
	else: loan_report(a,"The club can no longer complete this transfer.")
