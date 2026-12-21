extends RefCounted
const Academy = preload("res://career/academy.gd")

func show(a,table=false,page=0):
	var c = a.career
	var r = Academy.record(c)
	a.clear("academy")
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
	var cups = r.get("cups",{}).values().filter(func(item):return item.get("champion","")==c.club)
	a.label("Academy Cups   %d"%cups.size(),108,653,28,a.PAPER,415)
	if ready:
		a.button("Join first team",719,accept.bind(a),108,419)
	a.button("Match history" if table else "League table",811,show.bind(a,not table,0),108,419)
	a.button("Back to club",907,a.hub,108,419)
	if active: a.button("Fixtures",110,calendar.bind(a),1460,350,74)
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
	if page>0: a.button("Previous",907,show.bind(a,table,page-1),550,330)
	if rows.size()>(page+1)*6: a.button("Next",907,show.bind(a,table,page+1),1474,330)

func accept(a):
	Academy.promote(a.career)
	a.hub()

func calendar(a,page=-1):
	var c = a.career
	if page<0: page = (c.week-1)/8
	a.clear("academy")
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
