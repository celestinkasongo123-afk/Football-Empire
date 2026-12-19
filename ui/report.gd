extends RefCounted

func player(a,i):
	if a.game.lineup.size()==22:
		return a.game.lineup[i].name
	return "Player %02d"%(i%11+1)

func panel(a,side=0):
	var g = a.game
	a.clear("report")
	a.header("Match report    /    %s    %d – %d    %s"%[a.home_name,g.home,g.away,a.rival])
	var fields = ["Player","G","A","Shots","On","Pass %","TK","INT","xG","xA","Metres","Rating"]
	var columns = [130,491,577,657,791,900,1065,1160,1278,1392,1506,1681]
	for j in fields.size():
		a.label(fields[j],columns[j],242,23,a.DIM)
	for n in 11:
		var i = side*11+n
		var row = g.stats[i]
		var y = 286+54*n
		g.performance(i)
		var accuracy = str(roundi(100.0*row.completed/row.passes))+"%" if row.passes else "–"
		var text = [player(a,i),row.goals,row.assists,row.shots,row.on_target,accuracy,row.tackles,row.interceptions,"%.2f"%row.xg,"%.2f"%row.xa,roundi(row.distance),"%.1f"%row.rating]
		a.rect(108,y,1700,51,a.BLUE if g.controlled==i else a.PANEL)
		for j in fields.size():
			a.label(text[j],columns[j],y+6,25,a.LIME if j==11 else a.PAPER,358 if j==0 else 120)
		if row.yellows or row.reds:
			a.rect(448,y+12,17,26,Color.ORANGE_RED if row.reds else Color.YELLOW)
	a.button("Back",935,a.return_from_stats,108,414)
	a.button(a.home_name,935,panel.bind(a,0),535,414)
	a.button(a.rival,935,panel.bind(a,1),962,414)
	a.button("Timeline",935,timeline.bind(a),1389,420)

func timeline(a,end=-1):
	a.clear("report")
	a.header("Match timeline")
	var events = a.game.incidents
	if end<0: end=events.size()
	if end==0:
		a.label("No goals or bookings yet.",110,330,30,a.DIM)
	for j in mini(10,end):
		var event = events[end-j-1]
		var y = 246+j*61
		a.rect(108,y,1695,58,a.PANEL)
		a.label("%d′"%event.minute,130,y+10,25,a.LIME)
		a.label(event.kind.capitalize(),273,y+10,25)
		a.label(event.get("name",player(a,event.player)),526,y+10,24,a.PAPER,570)
		a.label(a.home_name if event.player<11 else a.rival,1112,y+10,25,a.DIM)
	a.button("Back to ratings",914,panel.bind(a))
	if end>10:
		a.button("Earlier events",914,timeline.bind(a,end-10),725)

func lineups(a):
	a.clear("lineups")
	a.header("Starting lineups")
	for side in 2:
		var x = 108 + 870*side
		a.label(a.home_name if side==0 else a.rival,x,224,32,a.LIME if side==0 else Color("ffad67"),800,true)
		for n in 11:
			var i = n+side*11
			var y = 293+54*n
			var p = a.game.lineup[i]
			if i==9 and a.game.stats[i].has("outgoing"): p = a.game.stats[i].replaced.profile
			a.rect(x,y,833,50,a.BLUE if i==a.game.controlled else a.PANEL)
			a.label("%02d      %s"%[p.get("shirt",p.number),p.position],x+25,y+6,25,a.DIM)
			a.label(p.name,x+214,y+6,25,a.PAPER,480)
			a.label("%d OVR"%p.rating,x+690,y+6,25,a.PAPER,140)
	a.button("Back to matchday",927,a.preview_match)
