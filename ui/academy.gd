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
	if ready:
		a.button("Join first team",719,accept.bind(a),108,419)
	a.button("Match history" if table else "League table",811,show.bind(a,not table,0),108,419)
	a.button("Back to club",907,a.hub,108,419)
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
		a.label(text,572,y+9,26,a.LIME if table and row.name==c.club else a.PAPER,632)
		var values = [row.played,row.gd,row.pts] if table else [row.goals,row.assists,row.points]
		for j in 3: a.label(values[j],1335+j*163,y+8,28,a.PAPER,115)
		if not table: a.label("Live" if row.played else "Sim" if row.fit else "Out",1190,y+10,23,a.DIM,105)
	if page>0: a.button("Previous",907,show.bind(a,table,page-1),550,330)
	if rows.size()>(page+1)*6: a.button("Next",907,show.bind(a,table,page+1),1474,330)

func accept(a):
	Academy.promote(a.career)
	a.hub()
