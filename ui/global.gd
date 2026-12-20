extends RefCounted
const U = preload("res://career/universe.gd")

func absent(a):
	var plan = a.career.match_plan()
	a.clear("global")
	a.header("Matchday   /   "+plan.role)
	a.home.type(a,plan.status.to_upper(),110,290,65,1600,a.LIME,true)
	a.label(plan.reason,110,412,34)
	a.label("You won't play this round. No appearance or rating will be recorded.",110,501,29,a.DIM)
	a.button("Simulate fixture",705,a.simulate)
	a.button("Back to club",800,a.hub)

func show_panel(a,index=-1,tab=0,page=0):
	var c = a.career
	var keys = c.world.keys()
	keys.push_front(c.competition_key)
	if index<0: index = 1 if keys.size()>1 else 0
	var key = keys[index]
	var i = U.ids.find(key)
	var active = i==c.league_id
	var w = c.world.get(key,{})
	a.clear("global")
	a.header("World football    /    "+U.titles[i])
	var tabs = ["Standings","Results"]
	if i>=3: tabs.append("History")
	if not active: tabs.append("Scouting")
	tab = mini(tab,tabs.size()-1)
	var view = tabs[tab]
	var y = 237
	for j in tabs.size():
		var b = a.button(tabs[j],y,show_panel.bind(a,index,j),108,389,65)
		if j==tab: b.grab_focus()
		y+=78
	a.button("Cup competitions",548,cups.bind(a,key),108,389,64)
	a.button("Next league   ›",624,show_panel.bind(a,(index+1)%keys.size()),108,389)
	a.button("‹   Prior league",710,show_panel.bind(a,posmod(index-1,keys.size())),108,389)
	a.button("Player archive",798,archive.bind(a),108,389)
	a.button("Back to club",920,a.hub,108,389)
	var rows = []
	var note = "SIMULATION    /    SEASON %d"% (c.season if active else w.season)
	match view:
		"Standings":
			rows = c.table.duplicate() if active else w.table.duplicate()
			rows.sort_custom(U.higher)
			note+="       •       PLAYED      /      GD      /      POINTS"
		"Results":
			rows = c.archive.duplicate() if active else w.archive.duplicate()
			rows.reverse()
		"History":
			rows = U.db.history.get(key,[]).duplicate()
			rows.reverse()
			note = "REAL RESULTS    /    OPENFOOTBALL     •     "+str(rows.size())+" MATCHES"
		"Scouting":
			rows = w.rosters.map(func(team):return team[9 if c.mode=="player" else 8])
			note = "CAREER FORWARDS   /   GOALS   /   OVR" if c.mode=="manager" else "CLUB    /    CURRENT PLAYER    /    GOALS    /    OVR    /    CONTRACT"
			if c.mode=="manager": note+="     •     £%.1fM AVAILABLE"%(c.budgets[c.club_id]/1e6)
	a.home.type(a,note,549,237,28,1250,a.LIME)
	if rows.is_empty(): a.label("No completed fixtures yet.",550,336)
	for j in mini(10,rows.size()-10*page):
		var n = page*10+j
		var row = rows[n]
		var line = 300+60*j
		a.rect(540,line,1270,57,a.PANEL if j%2==0 else a.INK)
		if view=="Standings":
			a.home.crest(a,U.groups[i].find(row.name),562,line+6,42,i)
			a.label("%02d    "%(n+1)+row.name,635,line+8,26,a.PAPER,706)
			for k in 3: a.label([row.played,row.gd,row.pts][k],1370+149*k,line+8,27,a.LIME if k==2 else a.PAPER,128)
		elif view=="Scouting":
			a.label(U.groups[i][n]+"   /   "+row.name,560,line+9,24,a.PAPER,717)
			a.label("%d G     %d OVR"%[w.legacy.get("current",{}).get(row.id,{}).get("goals",0),row.rating],1292,line+9,24,a.LIME,201)
			if c.mode=="player":
				var check = U.assessment(c,key,n)
				if check.has("reason"): a.label(check.reason,1532,line+9,24,a.DIM,273)
				else: a.button("Join  £%d/wk"%check.deal.wage,line+2,offer.bind(a,index,n,tab),1510,291,52)
			elif c.mode=="manager" and c.Market.open(c) and row.get("moved",0)!=c.season and c.budgets[c.club_id]>=U.fee(row):
				a.button("Offer   ›",line+2,offer.bind(a,index,n,tab),1510,291,52)
			else: a.label("£%.1fM"%(U.fee(row)/1e6),1532,line+9,24,a.DIM)
		else:
			var real = view=="History"
			var stamp = row[0] if real else "S%d   R%d"%[row[0],row[1]]
			var left = U.db.clubs[row[1]].name if real else U.groups[i][row[2]]
			var right = U.db.clubs[row[2]].name if real else U.groups[i][row[3]]
			a.home.type(a,stamp,564,line+8,25,180,a.DIM)
			a.home.type(a,left,751,line+8,26,416)
			a.home.type(a,"%d – %d"%[row[-2],row[-1]],1165,line+8,26,119,a.LIME)
			a.home.type(a,right,1288,line+8,26,500)
	if page>0: a.button("Previous",921,show_panel.bind(a,index,tab,page-1),540,315)
	if (page+1)*10<rows.size(): a.button("Next",921,show_panel.bind(a,index,tab,page+1),872,285)
	a.home.type(a,"PAGE  %d / %d"%[page+1,maxi(1,ceili(rows.size()/10.0))],1380,938,27,416,a.DIM,false,HORIZONTAL_ALIGNMENT_RIGHT)

func offer(a,index,n,tab):
	var c = a.career
	var key = c.world.keys()[index-1]
	var p = c.world[key].rosters[n][8]
	if c.mode=="player":
		var terms = U.terms(c,key,n)
		a.clear("global")
		var i = U.ids.find(key)
		a.header("Contract offer    /    "+U.titles[i])
		a.rect(108,232,1700,160,a.INK)
		a.home.crest(a,n,128,249,124,i)
		a.home.type(a,U.groups[i][n],285,245,49,1420,a.PAPER,true)
		a.home.type(a,"FROM   /   "+c.club+"      •      THREE SEASONS",287,325,26,1410,a.LIME)
		for j in 3:
			var x = 108+570*j
			a.rect(x,407,560,152,a.PANEL)
			a.home.type(a,["WEEKLY WAGE","SIGNING BONUS","TRANSFER FEE"][j],x+25,424,26,500,a.DIM)
			a.home.type(a,"£%d"%[terms.wage,terms.bonus,terms.fee][j],x+25,460,52,500,a.LIME,true)
		var change = terms.wage-c.wage
		a.label("Current wage   £%d/week     •     Change   %s£%d/week     •     Fee paid to your club"%[c.wage,"+" if change>=0 else "−",abs(change)],110,584,27)
		a.button("Cancel",665,show_panel.bind(a,index,tab,n/10))
		a.button("Sign contract",760,func():
			if U.move(c,key,n): a.hub())
		return
	a.clear("global")
	a.header("Transfer negotiation")
	a.label(p.name+"   /   %d OVR    •    Age %d"%[p.rating,p.age],110,315,39,a.LIME)
	a.label("Exchange "+c.squad()[16].name+" and £%d for this striker?"%U.fee(p),110,422,31)
	a.button("Cancel",668,show_panel.bind(a,index,tab,n/10))
	a.button("Complete transfer",765,func():
		U.sign_player(c,key,n)
		show_panel(a,index,tab,n/10))

# Load only on demand. Historical source entries never enter the save file.
var directory = []
func find_players(query):
	if directory.is_empty():
		directory = JSON.parse_string(FileAccess.get_file_as_string("res://data/players.json")).players
	if query.is_empty(): return directory
	return directory.filter(func(p):return query in p[4] or query in p[0].to_lower() or query in p[1].to_lower())

func archive(a,query="",page=0):
	a.clear("global")
	a.header("Player archive    /    OpenFootball")
	var rows = find_players(query)
	a.home.type(a,"HISTORICAL DIRECTORY    /    JUNE 2024",110,246,29,690,a.LIME)
	a.label("Search by name or country",110,326,27,a.DIM)
	var input = a.text_input(query,110,385,450)
	input.max_length = 60
	input.text = query
	var search = func(): archive(a,input.text.strip_edges().to_lower(),0)
	input.text_submitted.connect(func(_value): search.call())
	a.button("Search",474,search,110,450)
	a.button("Clear search",563,archive.bind(a),110,450)
	a.label("%d results"%rows.size(),110,676,34,a.LIME)
	a.label("Historical directory only.\nCareer squads are separate.",110,750,25,a.DIM)
	a.button("World football",920,show_panel.bind(a),110,450)
	a.home.type(a,"NAME",650,246,26,470,a.LIME)
	a.home.type(a,"COUNTRY",1135,246,26,300,a.LIME)
	a.home.type(a,"ROLE",1450,246,26,104,a.LIME)
	a.home.type(a,"BORN",1580,246,26,205,a.LIME)
	for j in mini(10,rows.size()-page*10):
		var p = rows[page*10+j]
		var y = 300+j*60
		a.rect(630,y,1175,57,a.PANEL if j%2==0 else a.INK)
		a.home.type(a,p[0],650,y+8,26,472)
		a.home.type(a,p[1],1135,y+8,26,300,a.DIM)
		a.home.type(a,{"G":"GK","D":"DEF","M":"MID","F":"FWD"}[p[2]],1450,y+8,26,104,a.LIME)
		a.home.type(a,p[3],1580,y+8,26,205)
	if page>0: a.button("Previous",920,archive.bind(a,query,page-1),630,300)
	if rows.size()>(page+1)*10: a.button("Next",920,archive.bind(a,query,page+1),950,300)
	a.label("Page %d / %d"%[page+1,maxi(1,ceili(rows.size()/10.0))],1440,932,27,a.DIM)

func cups(a,league,year=0,selected=0):
	var c = a.career
	if year==0: year=c.season
	var keys = [league]+preload("res://career/cups.gd").NATIONAL.keys()
	if c.league_id>=3: keys.insert(1,"Champions League")
	var key = keys[selected]
	var edition = c.cups.get(year,{})
	a.clear("global")
	if key in a.LeagueStyle.CUPS: a.brand = a.LeagueStyle.tournament(key)
	a.header("Cup competitions    /    Season %d"%year)
	for i in keys.size():
		var b = a.button("National cup" if i==0 else keys[i],218+i*58,cups.bind(a,league,year,i),108,420,53)
		if i==selected: b.grab_focus()
	if year>1 and c.cups.has(year-1): a.button("Previous season",692,cups.bind(a,league,year-1,selected),108,420,60)
	if year<c.season: a.button("Next season",761,cups.bind(a,league,year+1,selected),108,420,60)
	if c.mode=="player": a.button("International record",839,international.bind(a,league),108,420,65)
	if c.mode=="player": a.button("Club cup record",286,club_record.bind(a,league),1380,428,64)
	a.button("World football",920,show_panel.bind(a),108,420)
	var title = U.titles[U.ids.find(league)]+"   /   Cup" if selected==0 else key
	a.home.type(a,title,590,225,42,1220,a.LIME,true)
	a.home.type(a,"KNOCKOUT    /    ROUNDS 8, 14, 22" if key=="World Cup" else "KNOCKOUT    /    ROUNDS 6, 12, 20",590,300,25,1200,a.DIM)
	if year==c.season:
		var fixture = preload("res://career/cups.gd").fixture(c,key)
		if not fixture.is_empty():
			a.button("Play cup match   /   "+fixture.opponent,890,a.start_game.bind(c.mode,true,fixture),588,1180)
	if not edition.has(key):
		a.label("No results for this edition yet.",590,410,32)
		return
	var cup = edition[key]
	var games = cup.games.duplicate()
	for j in cup.teams.size()/2:
		games.append([cup.teams[j][0],cup.teams[-1-j][0],0,0,""])
	for i in games.size():
		var g = games[i]
		var y = 375+i*69
		a.rect(582,y,1226,65,a.PANEL if i%2==0 else a.INK)
		a.home.type(a,"QF" if i<4 else "SF" if i<6 else "FINAL",598,y+12,25,90,a.DIM)
		a.home.type(a,g[0],702,y+10,28,440,a.LIME if g[0]==g[4] else a.PAPER)
		a.home.type(a,"%d–%d P"%g[5] if g.size()>5 else "VS" if g[4]=="" else "%d – %d"%[g[2],g[3]]+("  PEN" if g[2]==g[3] else ""),1150,y+10,27,155)
		a.home.type(a,g[1],1320,y+10,28,465,a.LIME if g[1]==g[4] else a.PAPER)
	if cup.teams.size()==1:
		a.home.type(a,"WINNER    /    "+cup.teams[0][0],590,907,38,1200,a.LIME,true)

func international(a,league,page=0,youth=false):
	var c = a.career
	var rows = c.youth if youth else preload("res://career/cups.gd").record(c)
	a.clear("global")
	a.header("International career   /   "+c.squad()[9].nation)
	var totals = [0,0,0,0]
	for line in rows:
		if line.status=="Selected":
			totals[0]+=1
			totals[1]+=line.goals
			totals[2]+=line.assists
			if line.title: totals[3]+=1
	for i in 4:
		var x = 108+430*i
		a.rect(x,230,411,133,a.PANEL)
		a.home.type(a,["U18 CAPS" if youth else "SENIOR CAPS","GOALS","ASSISTS","TITLES"][i],x+26,244,25,348,a.DIM)
		a.home.type(a,str(totals[i]),x+26,276,55,348,a.LIME,true)
	a.home.type(a,"NATIONAL SELECTION    /    SELECTION DEPENDS ON AGE, FITNESS, FORM AND ABILITY",108,392,26,1688,a.DIM)
	if rows.is_empty(): a.label("No national team fixtures recorded yet.",108,510,32)
	for i in mini(6,rows.size()-page*6):
		var row = rows[page*6+i]
		var y = 460+70*i
		a.rect(108,y,1701,65,a.PANEL if i%2==0 else a.INK)
		a.home.type(a,"S%d   R%d"%[row.season,row.week],136,y+10,27,150,a.DIM)
		a.home.type(a,row.competition,312,y+10,27,396)
		a.home.type(a,"vs  "+row.opponent,739,y+10,27,330)
		a.home.type(a,"Champion" if row.title else "Played" if row.get("played",false) else row.status,1090,y+10,27,290,a.LIME)
		if row.status=="Selected": a.home.type(a,"%d goals     %d assists"%[row.goals,row.assists],1410,y+10,27,378)
	a.button("Cup competitions",915,cups.bind(a,league),108,365)
	a.button("Senior record" if youth else "U18 record",915,international.bind(a,league,0,not youth),490,350)
	if page>0: a.button("Newer",915,international.bind(a,league,page-1,youth),865,380)
	if rows.size()>(page+1)*6: a.button("Older",915,international.bind(a,league,page+1,youth),1270,380)

func club_record(a,league,page=0):
	var c = a.career
	var rows = preload("res://career/cups.gd").club_record(c)
	a.clear("global")
	a.header("Club cup record   /   "+c.squad()[9].name)
	var totals = [0,0,0,0]
	for row in rows:
		if row.appeared: totals[0]+=1
		totals[1]+=row.goals
		totals[2]+=row.assists
		if row.title: totals[3]+=1
	for i in 4:
		var x = 108+430*i
		a.rect(x,230,411,133,a.PANEL)
		a.home.type(a,["APPEARANCES","GOALS","ASSISTS","FINALS WON"][i],x+26,244,25,348,a.DIM)
		a.home.type(a,str(totals[i]),x+26,276,55,348,a.LIME,true)
	a.home.type(a,"DOMESTIC CUP   /   CHAMPIONS LEAGUE      •      SHOOTOUT KICKS EXCLUDED",108,390,25,1688,a.DIM)
	if rows.is_empty(): a.label("Your next club cup result will appear here.",108,510,32)
	for i in mini(5,rows.size()-page*5):
		var r = rows[page*5+i]
		var y = 445+87*i
		var colour = a.LIME if r.won else a.PAPER
		a.rect(108,y,1701,82,a.PANEL if i%2==0 else a.INK)
		a.home.type(a,"S%d   /   R%d"%[r.season,r.week],128,y+8,24,180,a.DIM)
		a.home.type(a,{8:"QF",4:"SF",2:"FINAL"}[r.stage],128,y+39,24,180,colour,true)
		a.home.type(a,"Champions League" if r.competition=="Champions League" else "Domestic cup",323,y+8,25,405,a.DIM)
		a.home.type(a,r.club,323,y+39,26,405)
		a.home.type(a,"vs  "+r.opponent,742,y+23,27,430)
		var result = ("W" if r.won else "L")+"   %d–%d"%[r.gf,r.ga]
		var tied = r.gf==r.ga
		a.home.type(a,result,1190,y+(7 if tied else 23),28,210,colour,true)
		if tied: a.home.type(a,"Pens  %d–%d"%r.kicks if r.has("kicks") else "On penalties",1190,y+41,23,210,a.DIM)
		var status = "Played" if r.played else "Simulated" if r.appeared else "Did not play"
		a.home.type(a,status,1420,y+8,24,360,a.DIM)
		if r.appeared: a.home.type(a,"G   %d      A   %d"%[r.goals,r.assists],1420,y+39,25,360)
	a.button("Cup competitions",915,cups.bind(a,league),108,410)
	if page>0: a.button("Newer",915,club_record.bind(a,league,page-1),865,380)
	if rows.size()>(page+1)*5: a.button("Older",915,club_record.bind(a,league,page+1),1270,380)
