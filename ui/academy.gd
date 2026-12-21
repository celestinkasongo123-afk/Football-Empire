extends RefCounted
const Academy = preload("res://career/academy.gd")
const Pool = preload("res://career/prospects.gd")

func show(a,table=false,page=0):
	var c = a.career
	if table or not Academy.active(c):
		details(a,table,page)
		return
	var r = Academy.record(c)
	var p = c.squad()[9]
	var ready = Academy.ready(c)
	a.clear("academy")
	a.header("Academy   /   U18")
	a.home.type(a,c.club.to_upper(),920,125,36,774,a.PAPER,true,HORIZONTAL_ALIGNMENT_RIGHT)
	a.home.crest(a,c.club_id,1720,100,90)
	var backdrop = preload("res://ui/portrait_backdrop.gd").new()
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.plinth_x = .62
	a.put(backdrop,108,221,510,480)
	var portrait = a.put(preload("res://ui/player_preview.gd").new(),210,221,418,480)
	portrait.show_kit(p.skin,p.hair,p.boots,p.merged({"kit":a.club_kit()},true))
	portrait.stage.render_target_update_mode = SubViewport.UPDATE_ONCE
	a.home.type(a,p.rating,133,227,90,166,a.PAPER,true)
	a.home.type(a,p.position,139,340,36,157,a.PAPER,true)
	a.home.type(a,"AGE  %d"%p.age,139,395,25,157)
	a.rect(108,701,510,154,a.PANEL)
	a.home.type(a,p.name.to_upper(),135,712,46,455,a.PAPER,true)
	a.home.type(a,"%d APPS      %d GOALS      %d ASSISTS"%[r.apps,r.goals,r.assists],137,787,25,456,a.LIME)
	a.rect(639,221,1173,256,a.PANEL)
	a.home.type(a,"FIRST TEAM OFFER" if ready else "ROAD TO THE FIRST TEAM",671,239,40,845,a.PAPER,true)
	a.home.type(a,"S%02d    /    R%02d"%[c.season,c.week],1523,249,24,254,a.DIM,false,HORIZONTAL_ALIGNMENT_RIGHT)
	var targets = [[r.apps,6,"APPS"],[r.merit,12,"MERIT"],[c.trust,45,"TRUST"]]
	for i in 3:
		var t = targets[i]
		var x = 674+376*i
		a.home.type(a,t[2],x,316,24,154,a.DIM)
		a.home.type(a,"%d / %d"%[t[0],t[1]],x+105,304,34,235,a.LIME,true,HORIZONTAL_ALIGNMENT_RIGHT)
		a.rect(x,368,340,8,Color("405275"))
		a.rect(x,368,340*minf(1,float(t[0])/t[1]),8,a.LIME)
	var note = "Earn merit by playing, training, winning and contributing goals or assists."
	if ready: note = "Signing ends your academy career. Stay to compete for U18 honours."
	elif not Academy.available(c): note = "Rest until your injury clears and fitness reaches 55."
	a.home.type(a,note,674,409,25,1100)
	for x in [639,1234]: a.rect(x,496,578,359,a.PANEL)
	a.home.type(a,"SENIOR MENTOR",671,518,26,505,a.LIME)
	var session = r.get("session",r.get("last_session",{}))
	var headline = "Choose your focus"
	var summary = "Three games with a first-team mentor"
	var detail = "Earn +2 to an attribute and +4 trust."
	if not session.is_empty():
		var track = Pool.TRACKS[session.track]
		headline = track[0]+"   /   "+session.mentor
		summary = track[1]
		detail = "%d / %d     •     %d games left"%[session.progress,track[3],3-session.games]
		if session.has("passed"):
			detail = "+2 "+track[2]+"   /   +4 trust" if session.passed else "Target missed. Choose another focus."
	a.home.type(a,headline,671,575,36,515,a.PAPER,true)
	a.home.type(a,summary,671,640,23,519,a.DIM)
	a.home.type(a,detail,671,691,23,519)
	a.home.type(a,"SCOUT REPORT",1264,518,26,505,a.LIME)
	var rep = r.merit+4*r.get("completed",0)
	a.home.type(a,"%d   /   18   interest"%rep,1264,575,36,511,a.PAPER,true)
	a.home.type(a,"Merit + 4 per completed programme",1264,640,23,512,a.DIM)
	a.home.type(a,"%d offers available"%c.offers.size() if c.offers.size() else "Review in round 12 and at season start",1264,691,23,519)
	if ready: a.button("Review contract",875,contract.bind(a),108,510,81)
	else: a.button("Match history",875,details.bind(a),108,510,81)
	a.button("Trial invite" if Academy.trial_available(c) else "Senior trial",109,trial.bind(a),566,323,74)
	a.button("Graduates",109,graduates.bind(a),903,292,74)
	a.button("Mentor programmes",759,mentors.bind(a),668,520,72)
	a.button("Squads",759,scouts.bind(a),1263,220,72)
	a.button("Golden Boot",759,leaders.bind(a),1498,288,72)
	a.button("Records" if ready else "Table",875,details.bind(a,not ready),639,249,81)
	a.button("Fixtures",875,calendar.bind(a),906,270,81)
	a.button("Transfers",875,a.club_ui.transfers.bind(a),1194,290,81)
	a.button("Back to club",875,a.hub,1502,310,81)

func mentors(a):
	var c = a.career
	var r = Academy.record(c)
	a.clear("academy_sub")
	a.header("First team   /   Mentors")
	a.label("Meet the target in your next three U18 club appearances. Cup ties count.",108,208,30,a.DIM,1690)
	for i in 3:
		var track = Pool.TRACKS[i]
		var mentor = Pool.mentor(c,i)
		var x = 108+574*i
		a.rect(x,300,550,532,a.PANEL)
		a.rect(x,300,550,6,a.LIME)
		a.home.type(a,track[0].to_upper(),x+28,330,49,480,a.PAPER,true)
		a.home.crest(a,c.club_id,x+27,430,85)
		a.home.type(a,mentor.name,x+135,423,32,390,a.PAPER,true)
		a.home.type(a,"%s    /    %d %s"%[mentor.position,mentor[track[2]],track[2]],x+135,480,23,390,a.DIM)
		a.home.type(a,track[1],x+28,572,23,495)
		a.home.type(a,"+2 "+track[2]+"      +4 trust",x+28,634,27,495,a.LIME)
		if not r.has("session"):
			a.button("Start programme",727,enrol.bind(a,i),x+27,494,75)
		elif r.session.track==i:
			a.label("Active    /    %d games left"%(3-r.session.games),x+28,739,26,a.LIME,480)
	a.button("Academy",890,show.bind(a),108,500)

func enrol(a,i):
	Pool.start(a.career,Academy.record(a.career),i)
	show(a)

func scouts(a,club=-1):
	var c = a.career
	var r = Academy.record(c)
	if club<0: club = c.club_id
	var team = Academy.side(c,club)
	var opponent = Academy.games(c,c.week)[0]
	var other = opponent[0]+opponent[1]-c.club_id
	var rows = Academy.standings(c,c.season)
	a.clear("academy_sub")
	a.header("Scouting   /   Academy XI")
	a.rect(108,222,518,631,a.PANEL)
	a.home.crest(a,club,270,254,182)
	a.home.type(a,c.CLUBS[club],133,468,38,468,a.PAPER,true,HORIZONTAL_ALIGNMENT_CENTER)
	var rank = rows.map(func(row):return row.name).find(c.CLUBS[club])
	a.home.type(a,"#%d     /     %d points"%[rank+1,rows[rank].pts],133,533,26,468,a.LIME,false,HORIZONTAL_ALIGNMENT_CENTER)
	a.home.type(a,"Potential is a scout estimate.",139,636,24,462,a.DIM)
	a.home.type(a,"Growth is measured from intake.",139,687,24,469,a.DIM)
	a.home.type(a,"Season totals include cup games.",139,738,24,468,a.DIM)
	for j in 6:
		a.home.type(a,["OVR","POT","GAIN","APP","G","A"][j],1200+j*100,215,21,98,a.LIME)
	for i in 11:
		var p = team[i]
		var y = 260+i*54
		a.rect(653,y,1159,51,a.PANEL if i%2==0 else a.INK)
		var tone = a.LIME if p.id==10 else a.PAPER
		a.home.type(a,p.position,675,y+7,24,87,tone)
		a.home.type(a,p.name,770,y+5,26,400,tone)
		var values = [p.rating,p.potential,p.rating-p.get("base",r.get("base",p.rating)),p.get("apps",0),p.get("goals",0),p.get("assists",0)]
		if p.id==10:
			values[3]=0
			values[4]=0
			values[5]=0
			for row in r.history:
				if row.season==c.season and row.fit:
					values[3]+=1
					values[4]+=row.goals
					values[5]+=row.assists
		for j in 6: a.home.type(a,values[j],1200+j*100,y+8,23,98,tone)
	a.button("Your club",891,scouts.bind(a,c.club_id),108,316)
	a.button("Next rival",891,scouts.bind(a,other),442,317)
	a.button("Previous",891,scouts.bind(a,posmod(club-1,c.CLUBS.size())),777,317)
	a.button("Next",891,scouts.bind(a,(club+1)%c.CLUBS.size()),1112,317)
	a.button("Academy",891,show.bind(a),1447,365)

func details(a,table=false,page=0):
	var c = a.career
	var r = Academy.record(c)
	a.clear("academy_sub" if Academy.active(c) else "academy")
	a.header("Academy   /   "+c.squad()[9].name)
	var active = Academy.active(c)
	var ready = Academy.ready(c)
	var targets = [[r.apps,6,"APPEARANCES"],[r.merit,12,"MERIT"],[c.trust,45,"TRUST"]]
	for i in 3:
		var x = 108+571*i
		var item = targets[i]
		a.rect(x,222,553,137,a.PANEL)
		a.home.type(a,item[2],x+24,233,24,490,a.DIM)
		a.home.type(a,"%d   /   %d"%[item[0],item[1]],x+24,266,47,492,a.LIME,true)
		a.rect(x,350,553*minf(1,float(item[0])/item[1]),9,a.LIME)
	var message = "Earn 1 for playing, 1 for training, 1 for a win and up to 2 for goals or assists."
	if ready: message = "Your coach offers a first team place. Accept to leave academy football or stay for the title."
	elif not active: message = "First team   /   "+r.get("debut_offer","Graduated at 18")
	elif not Academy.available(c): message = "Unavailable for selection. Recover fitness or wait for your injury to heal."
	a.label(message,108,384,30,a.PAPER,1690)
	a.home.type(a,"CAREER TOTALS",108,470,28,405,a.DIM)
	a.home.type(a,"%d G    %d A"%[r.goals,r.assists],108,516,58,410,a.LIME,true)
	a.label("League titles   %d"%r.titles.size(),108,612,28,a.PAPER,415)
	var cups = r.get("cups",{}).values().filter(func(item):return item.get("won",item.get("champion","")==c.club))
	a.label("Academy Cups   %d"%cups.size(),108,653,28,a.PAPER,415)
	var boots = r.get("boots",{}).values().filter(func(item):return item.id==10)
	a.label("Golden Boots   %d"%boots.size(),108,692,25,a.PAPER,415)
	if ready:
		a.button("Review contract",731,contract.bind(a),108,419,67)
	a.button("Match history" if table else "League table",811,details.bind(a,not table,0),108,419)
	a.button("Back to club",907,a.hub,108,419)
	if active: a.button("Fixtures",110,calendar.bind(a),1460,350,74)
	a.button("Graduates",110,graduates.bind(a),1110,326,74)
	var season = c.season if active or r.history.is_empty() else r.history[0].season
	var rows = Academy.standings(c,season) if table else r.history
	a.home.type(a,"U18    /    SEASON %d"%season if table else "MATCH HISTORY",555,464,26,700,a.LIME)
	for j in 3: a.label((["P","GD","PTS"] if table else ["GOALS","ASSISTS","MERIT"])[j],1335+j*163,464,23,a.LIME,150)
	if rows.is_empty(): a.label("Play or simulate your first academy round.",555,560,30)
	for i in mini(6,rows.size()-page*6):
		var n = i+page*6
		var row = rows[n]
		var y = 517+i*61
		a.rect(550,y,1254,57,a.INK if i%2 else a.PANEL)
		var text = "%02d    %s"%[n+1,row.name] if table else "S%d R%d    %d–%d    %s"%[row.season,row.week,row.gf,row.ga,row.rival]
		if row.get("cup",false): text = ("CUP W   " if row.win else "CUP L   ")+text
		a.label(text,572,y+9,26,a.LIME if table and row.name==c.club else a.PAPER,632)
		var values = [row.played,row.gd,row.pts] if table else [row.goals,row.assists,row.points]
		for j in 3: a.label(values[j],1335+j*163,y+8,28,a.PAPER,115)
		if not table: a.label("Live" if row.played else "Sim" if row.fit else "Out",1190,y+10,23,a.DIM,105)
	if page>0: a.button("Previous",907,details.bind(a,table,page-1),550,330)
	if rows.size()>(page+1)*6: a.button("Next",907,details.bind(a,table,page+1),1474,330)

func contract(a):
	var c = a.career
	if not Academy.ready(c): return
	a.clear("academy_sub")
	a.header("First team   /   Contract offer")
	a.home.crest(a,c.club_id,1677,91,111)
	a.home.type(a,c.club+" want you in the senior squad. Playing time depends on selection.",108,236,30,1655)
	a.button("Stay in academy",906,show.bind(a),108,518)
	for index in 2:
		var x = 108+index*864
		var deal = Academy.terms(c,[1,3][index])
		a.rect(x,327,840,445,a.PANEL)
		a.rect(x,327,840,6,a.LIME)
		a.home.type(a,["ONE SEASON","THREE SEASONS"][index],x+36,359,43,748,a.PAPER,true)
		a.home.type(a,"£%d   /   week"%deal.weekly,x+36,451,53,760,a.LIME,true)
		a.home.type(a,"Higher weekly wage" if index==0 else "£%d signing bonus"%deal.bonus,x+36,553,29,760,a.DIM)
		a.button("Sign for one season" if index==0 else "Sign for three seasons",650,accept.bind(a,deal.years),x+36,763)
	a.home.type(a,"Signing ends your U18 club career, active mentorship and current transfer offers.",108,813,27,1690)

func accept(a,years):
	Academy.promote(a.career,years)
	a.hub()

func calendar(a,page=-1):
	var c = a.career
	if page<0: page = (c.week-1)/8
	a.clear("academy_sub" if Academy.active(c) else "academy")
	a.header("Academy   /   Fixtures")
	a.label("Top four after round %d qualify for the Academy Cup."%(c.rounds()-3),108,202,32,a.LIME,1690)
	var r = Academy.record(c)
	var table = Academy.standings(c,c.season)
	var rank = table.map(func(row):return row.name).find(c.club)
	a.rect(108,284,535,579,a.PANEL)
	a.label("U18    /    "+c.club,136,310,30,a.PAPER,472)
	a.label("Position   %d    •    %d pts"%[rank+1,table[rank].pts],136,369,36,a.LIME,480)
	a.label("ACADEMY CUP",136,469,28,a.DIM,480)
	var cup = r.get("cups",{}).get(c.season,{})
	var y = 531
	if cup.is_empty():
		a.label("4th place    /    %d pts"%table[3].pts,136,y,28,a.PAPER,470)
		a.label("Semi-finals    /    R%d"%(c.rounds()-2),136,y+65,28,a.PAPER,470)
		a.label("Final    /    R%d"%(c.rounds()-1),136,y+130,28,a.PAPER,470)
	else:
		for stage in cup.results:
			for game in stage:
				var score = "%d–%d"%[game[2],game[3]]
				if game[2]==game[3]:
					score = "(%d–%d pens)"%game[5] if game.size()>5 and game[5].size()==2 else ("W pens" if game[4]==game[0] else "L pens")
				a.home.type(a,"%s  %s  %s"%[c.CLUBS[game[0]],score,c.CLUBS[game[1]]],136,y,21,479)
				y+=54
		for pair in cup.draw:
			a.home.type(a,c.CLUBS[pair[0]]+"  v  "+c.CLUBS[pair[1]],136,y,22,479)
			y+=54
		if cup.has("champion"): a.home.type(a,"Winner   /   "+cup.champion,136,y,26,479,a.LIME)
	for i in mini(8,c.rounds()-page*8):
		var week = page*8+i+1
		var pair = Academy.games(c,week)[0]
		var opponent = pair[0]+pair[1]-c.club_id
		y = 284+i*73
		a.rect(663,y,1141,68,a.PANEL if i%2==0 else a.INK)
		var tone = a.LIME if week==c.week else a.PAPER
		a.label("R%02d"%week,690,y+12,28,tone,96)
		a.label("HOME" if pair[0]==c.club_id else "AWAY",795,y+12,26,tone,133)
		a.home.crest(a,opponent,949,y+9,49)
		a.home.type(a,c.CLUBS[opponent],1023,y+11,30,526,tone)
		var status = "Next" if week==c.week else ""
		for row in r.history:
			if row.season==c.season and row.week==week and not row.get("cup",false):
				status = "%d – %d"%[row.gf,row.ga]
				break
		a.label(status,1600,y+11,30,tone,177)
	a.button("Academy",902,show.bind(a),108,430)
	if page>0: a.button("Previous",902,calendar.bind(a,page-1),663,330)
	if (page+1)*8<c.rounds(): a.button("Next",902,calendar.bind(a,page+1),1474,330)

func trial(a):
	var c = a.career
	var r = Academy.record(c)
	var result = r.get("trials",{}).get(c.season,{})
	a.clear("academy_sub")
	a.header("Academy   /   First team trial")
	a.rect(108,235,539,609,a.PANEL)
	a.home.crest(a,c.club_id,260,316,232)
	a.home.type(a,c.club,132,608,40,490,a.PAPER,true,HORIZONTAL_ALIGNMENT_CENTER)
	a.home.type(a,"U18    v    FIRST TEAM",132,689,29,490,a.LIME,false,HORIZONTAL_ALIGNMENT_CENTER)
	a.rect(668,235,1144,609,a.PANEL)
	a.home.type(a,"30 MINUTES    /    TRAINING MATCH",710,279,43,1040,a.PAPER,true)
	var note = "Earn an invitation with 3 appearances and 6 merit. You must be fit."
	if Academy.trial_available(c): note = "Your invitation is ready. One completed trial per season."
	if result:
		note = ("Passed" if result.passed else "Finished")+"   /   %d passes   •   %d stops   •   +%d trust"%[result.passes,result.stops,result.trust]
	a.home.type(a,note,710,378,27,1040,a.LIME)
	a.home.type(a,"Meet any one target without a red card",710,474,31,1048)
	for i in 3:
		a.home.type(a,["01    Complete five passes","02    Make two tackles or interceptions","03    Score or assist a goal"][i],710,545+i*62,28,1048,a.DIM)
	a.home.type(a,"Reward    /    +7 trust, +3 merit and an overall boost",710,760,29,1050,a.LIME)
	if Academy.trial_available(c):
		a.button("Play trial",897,a.start_game.bind("player",true,Academy.trial_fixture(c)),108,539)
	a.button("Academy",897,show.bind(a),668,453)

func review(a):
	var c = a.career
	var r = Academy.record(c)
	var line = r.history[0]
	a.clear("academy_sub")
	a.header("Academy   /   Round %02d"%line.week)
	a.rect(108,241,1704,342,a.PANEL)
	a.home.crest(a,c.club_id,336,278,176)
	a.home.crest(a,c.CLUBS.find(line.rival),1408,278,176)
	a.home.type(a,c.club,135,479,34,582,a.PAPER,true,HORIZONTAL_ALIGNMENT_CENTER)
	a.home.type(a,line.rival,1204,479,34,582,a.PAPER,true,HORIZONTAL_ALIGNMENT_CENTER)
	a.home.type(a,"%d   –   %d"%[line.gf,line.ga],701,296,103,518,a.LIME,true,HORIZONTAL_ALIGNMENT_CENTER)
	a.home.type(a,"U18 LEAGUE",700,465,26,520,a.DIM,false,HORIZONTAL_ALIGNMENT_CENTER)
	for i in 3:
		var x = 108+574*i
		a.rect(x,605,555,161,a.PANEL)
		a.home.type(a,["GOALS","ASSISTS","MERIT"][i],x+31,624,25,445,a.DIM)
		a.home.type(a,[line.goals,line.assists,"+%d"%line.points][i],x+31,661,54,445,a.LIME,true)
	var summary = "First team offer available" if Academy.ready(c) else "Your trial is available" if Academy.trial_available(c) else "Visit Academy to review your progress"
	if not line.fit: summary = "Missed the match. Recover your fitness before the next game."
	if r.history.size()>1 and r.history[1].get("cup",false) and r.history[1].week==line.week:
		summary = ("Cup win" if r.history[1].win else "Cup loss")+"   /   "+r.history[1].rival+"      •      "+summary
	a.home.type(a,summary,109,801,28,1690)
	a.button("Continue",898,a.hub,108,539)
	a.button("Academy",898,show.bind(a),668,540)

func leaders(a,page=0):
	var c = a.career
	var r = Academy.record(c)
	var rows = Pool.rankings(c,r)
	a.clear("academy_sub")
	a.header("Academy   /   Golden Boot")
	a.home.type(a,"U18 LEAGUE + CUP     /     SEASON %02d"%c.season,108,213,26,985,a.LIME)
	a.home.type(a,"APPS             ASSISTS             GOALS",1281,213,25,530,a.DIM)
	if rows.is_empty(): a.label("Complete your first round to see the rankings.",108,329,33)
	for i in mini(9,rows.size()-page*9):
		var n = i+page*9
		var player = rows[n]
		var y = 270+i*67
		a.rect(108,y,1704,63,a.PANEL if i%2==0 else a.INK)
		var tone = a.LIME if player.id==10 or n==0 else a.PAPER
		a.home.type(a,"%02d"%(n+1),136,y+9,29,106,tone,true)
		a.home.crest(a,player.club,257,y+8,46)
		a.home.type(a,player.name,341,y+10,29,461,tone,true)
		a.home.type(a,c.CLUBS[player.club],820,y+12,25,439,a.DIM)
		for j in 3:
			a.home.type(a,[player.apps,player.assists,player.goals][j],1283+j*185,y+9,29,108,tone,true)
	a.button("Academy",902,show.bind(a),108,370)
	a.button("Scout reports",902,scouts.bind(a),495,405)
	if page>0: a.button("Previous",902,leaders.bind(a,page-1),1038,378)
	if (page+1)*9<rows.size(): a.button("Next",902,leaders.bind(a,page+1),1434,378)

func graduates(a,index=0):
	var c = a.career
	var r = Academy.record(c)
	var rows = preload("res://career/graduates.gd").report(c,r)
	a.clear("academy_sub")
	a.header("Academy   /   Graduates")
	a.home.type(a,"SENIOR LEAGUE RECORDS",110,222,24,690,a.LIME)
	if rows.is_empty():
		a.label("The first class is announced at the end of the season.",109,341,38,a.PAPER,1550)
		a.label("Clubs scout 17-year-olds with five appearances and a suitable opening in the squad.",109,433,28,a.DIM,1650)
		a.button("Academy",883,show.bind(a))
		return
	var p = rows[index]
	var league = c.Universe.ids.find(r.get("origin",c.competition_key))
	var team = c.Universe.groups[league].find(p.club)
	a.rect(108,286,536,571,a.PANEL)
	a.rect(108,286,536,6,a.LIME)
	if team>=0: a.home.crest(a,team,301,314,150,league)
	a.home.type(a,p.name.to_upper(),128,484,40,496,a.PAPER,true,HORIZONTAL_ALIGNMENT_CENTER)
	a.home.type(a,"%s     /     CLASS OF %d"%[p.position,2026+p.year],132,549,25,488,a.LIME,false,HORIZONTAL_ALIGNMENT_CENTER)
	a.home.type(a,p.club+" U18",132,600,26,488,a.PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
	a.home.type(a,"%d APP     %d G     %d A"%[p.apps,p.goals,p.assists],127,651,24,498,a.DIM,false,HORIZONTAL_ALIGNMENT_CENTER)
	a.home.type(a,"OVR   %d    →    %d"%[p.rating,p.overall] if p.overall else "Left the division",133,718,29,480,a.PAPER,true,HORIZONTAL_ALIGNMENT_CENTER)
	a.home.type(a,p.debut,133,787,22,487,a.LIME,false,HORIZONTAL_ALIGNMENT_CENTER)
	var start = (index/8)*8
	for j in 5:
		a.home.type(a,["PLAYER","CLUB","APP","G","A"][j],[697,1134,1537,1631,1726][j],222,23,410 if j<2 else 80,a.DIM)
	for n in mini(8,rows.size()-start):
		var row = rows[start+n]
		var y = 286+n*72
		a.rect(668,y,1144,68,a.PANEL if n%2==0 else a.INK)
		var color = a.LIME if index==start+n else a.PAPER
		if index==start+n: a.rect(668,y,6,68,a.LIME)
		a.home.type(a,row.name,697,y+14,27,417,color,true)
		a.home.type(a,row.current,1134,y+16,24,379,color)
		for j in 3: a.home.type(a,[row.senior,row.scored,row.created][j],1537+j*95,y+15,25,79,color)
	a.button("Next player",901,graduates.bind(a,(index+1)%rows.size()),108,360)
	a.button("Previous",901,graduates.bind(a,posmod(index-1,rows.size())),487,320)
	a.button("Next page",901,graduates.bind(a,start+8 if start+8<rows.size() else 0),826,330)
	a.button("Academy",901,show.bind(a),1440,372)
