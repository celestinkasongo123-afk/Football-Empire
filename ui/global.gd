extends RefCounted
## World football: other leagues, scouting, cups, international and club cup
## records, and the historical player directory.

const U = preload("res://career/universe.gd")
const Cups = preload("res://career/cups.gd")
const Style = preload("res://ui/style.gd")
const Flag = preload("res://ui/flag.gd")
const History = preload("res://ui/legacy.gd")
static var LIME: Color:
	get: return Style.LIME
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const GOLD = Style.GOLD
const PAGE = 10
const SHOWN = 12

const PROMPTS = [["A","Select"],["LB+RB","Switch tab"],["B","Back"]]

func absent(a):
	var c = a.career
	var plan = c.match_plan()
	a.clear("global")
	a.header("Matchday    /    Round %d"%c.week)
	var p = c.squad()[9]
	a.stand(a.club_kit(),94,214,560,698,0.0,p)
	a.panel(672,214,1154,698)
	a.paint(672,214,1154,470,func(s):
		Style.chip(s,Rect2(34,34,Style.measure(plan.status.to_upper(),28,true)+60,44),plan.status.to_upper(),Style.GOLD,Style.NAVY,28,true)
		Style.text(s,"NOT IN THE SQUAD THIS ROUND",Rect2(34,92,1080,80),72,WHITE,true)
		Style.text(s,plan.reason,Rect2(36,172,1080,44),34,LIME)
		var pair = [c.club_id,c.opponent_id()]
		if c.fixtures()[0][0]!=c.club_id: pair.reverse()
		for i in 2:
			var x = 210+i*520
			a.home.paint_crest(s,a.home.index_of(a,pair[i]),Rect2(x+40,250,134,143))
			Style.text(s,c.CLUBS[pair[i]].to_upper(),Rect2(x-60,402,334,42),36,WHITE,true,Style.CENTRE)
		Style.text(s,"V",Rect2(500,270,154,100),80,LIME,true,Style.CENTRE))
	a.home.type(a,"The match counts for your club. It adds no appearance or rating to your record.",706,694,27,1080,SOFT)
	a.button("Simulate fixture",770,a.simulate,706,530,84).strong = true
	a.button("Back to club",770,a.hub,1256,530,84)

# ---- leagues ----

static func country(key) -> String:
	return U.db.get("archive",{}).get(key,{}).get("country","")

static func short_title(i) -> String:
	return U.titles[i].get_slice(" • ",1) if " • " in U.titles[i] else U.titles[i].replace("Campeonato Brasileiro ","Brasileiro ")

func _tabs(i,active) -> Array:
	var tabs = ["Standings","Results"]
	if i>=3: tabs.append("History")
	if not active: tabs.append("Scouting")
	return tabs

## One strip for every world football page, so the bumpers reach all of them.
func _strip(a,index,open):
	var keys = a.career.world.keys()
	keys.push_front(a.career.competition_key)
	var i = U.ids.find(keys[index])
	var items = []
	var tabs = _tabs(i,i==a.career.league_id)
	for j in tabs.size(): items.append([tabs[j].to_upper(),210,show_panel.bind(a,index,j)])
	items.append(["CUPS",170,cups.bind(a,keys[index])])
	items.append(["PLAYER ARCHIVE",290,archive.bind(a)])
	var strip = a.home.nav(a,items,open)
	for b in strip:
		if b.current:
			a.first = b
			b.grab_focus()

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
	a.home.base(a,true)
	a.home.footer(a,"",false,PROMPTS)
	var tabs = _tabs(i,active)
	tab = mini(tab,tabs.size()-1)
	var view = tabs[tab]
	_strip(a,index,view.to_upper())
	# Every league in this world, the user's own first.
	a.panel(94,214,420,734,"Leagues")
	# Twelve at a time keeps the rows large enough to read and hit.
	var group = index/SHOWN
	var step = minf(64,(664.0 if keys.size()<=SHOWN else 610.0)/mini(SHOWN,keys.size()))
	if keys.size()>SHOWN:
		var first = (group+1)*SHOWN if (group+1)*SHOWN<keys.size() else 0
		a.button("More leagues    /    %d"%keys.size(),886,show_panel.bind(a,first,mini(tab,1)),108,392,50)
	for n in range(group*SHOWN,mini((group+1)*SHOWN,keys.size())):
		var other = U.ids.find(keys[n])
		var b = a.row(U.titles[other],108,272+(n-group*SHOWN)*step,392,step-5,show_panel.bind(a,n,mini(tab,1)),func(s,ink,_active):
			var h = s.size.y
			if Flag.paint(s,Rect2(18,h*.5-12,36,24),country(keys[n]))==0: Style.icon(s,"globe",Vector2(36,h*.5),26,ink)
			Style.text(s,short_title(other),Rect2(70,0,270,h),25,ink)
			if n==0: Style.icon(s,"star",Vector2(362,h*.5),24,ink if s.has_focus() else GOLD))
		b.chosen = n==index
	var season = c.season if active else w.season
	var rows = []
	var note = "Simulated   •   Season %d"%season
	match view:
		"Standings":
			rows = c.table.duplicate() if active else w.table.duplicate()
			rows.sort_custom(U.higher)
		"Results":
			rows = c.archive.duplicate() if active else w.archive.duplicate()
			rows.reverse()
		"History":
			rows = U.db.history.get(key,[]).duplicate()
			rows.reverse()
			note = "Real results from OpenFootball   •   %d matches"%rows.size()
		"Scouting":
			rows = w.rosters.map(func(team):return team[9 if c.mode=="player" else 8])
			note = "Budget %s"%a.club_ui.millions(c.budgets[c.club_id]) if c.mode=="manager" else "Clubs that would sign you"
	a.panel(532,214,1294,734,short_title(i)+"  –  "+view,note)
	if rows.is_empty():
		a.home.type(a,"No completed fixtures yet.",560,540,30,1240,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
	if view=="Standings":
		_standings(a,rows,i,active)
		return
	var shown = rows.slice(page*PAGE,(page+1)*PAGE)
	if view=="Scouting":
		for j in shown.size(): _target(a,c,w,key,i,index,tab,page*PAGE+j,shown[j],Rect2(550,276+j*59,1258,54))
	else:
		_scores(a,shown,i,view=="History")
	if page>0: a.button("Previous",874,show_panel.bind(a,index,tab,page-1),550,260,58)
	if (page+1)*PAGE<rows.size(): a.button("Next",874,show_panel.bind(a,index,tab,page+1),1548,260,58)
	if rows.size()>PAGE: a.home.type(a,"Page %d of %d"%[page+1,ceili(rows.size()/float(PAGE))],980,886,26,400,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)

func _standings(a,rows,i,active):
	var lines = []
	var marks = {}
	for n in rows.size():
		var r = rows[n]
		if active and r.name==a.career.club: marks[n] = LIME
		lines.append([n+1,U.offsets[i]+U.groups[i].find(r.name),r.name,r.played,r.wins,r.draws,r.losses,r.gf,r.ga,"%+d"%r.gd if r.gd else "0",r.pts])
	var columns = [{"w":70,"align":1,"tone":SOFT},{"kind":"crest","w":62},{"title":"CLUB","w":430}]
	for head in ["P","W","D","L","GF","GA","GD"]: columns.append({"title":head,"w":82,"align":1,"tone":SOFT})
	columns.append({"title":"PTS","w":122,"align":1,"display":true})
	var step = mini(54,roundi(634.0/rows.size()))
	var grid = a.table(550,270,1258,columns,lines,step,marks)
	grid.px = clampi(step-5,20,27)

func _scores(a,rows,i,real):
	a.paint(550,276,1258,590,func(s):
		for j in rows.size():
			var row = rows[j]
			var y = j*59
			if j%2==0: s.draw_rect(Rect2(0,y,1258,55),Color("ffffff0c"))
			var stamp = row[0] if real else "S%d   R%02d"%[row[0],row[1]]
			Style.text(s,stamp,Rect2(20,y,150,55),24,SOFT)
			var gap = row[-2]-row[-1]
			for k in 2:
				var name = U.db.clubs[row[1+k]].name if real else U.groups[i][row[2+k]]
				var index = U.keys.find(row[1+k]) if real else U.offsets[i]+row[2+k]
				var won = gap==0 or (gap>0)==(k==0)
				Style.text(s,name,Rect2(180 if k==0 else 806,y,384,55),27,WHITE if won else SOFT,false,Style.RIGHT if k==0 else Style.LEFT)
				if index>=0: a.home.paint_crest(s,index,Rect2(578 if k==0 else 754,y+7,38,41))
			Style.slab(s,Rect2(630,y+6,110,43),Style.blue("1a4185"),Style.blue("123064"),0,43*Style.SLANT)
			Style.text(s,"%d – %d"%[row[-2],row[-1]],Rect2(630,y,110,55),32,WHITE,true,Style.CENTRE))

## A forward's club in Player Career, or a forward to buy in Manager Career.
func _target(a,c,w,key,i,index,tab,n,p,area):
	var goals = w.legacy.get("current",{}).get(p.id,{}).get("goals",0)
	var crest = U.offsets[i]+n
	var kit = a.Kits.pair(crest,crest+1)[0]
	var words = ""
	var can = false
	if c.mode=="player":
		var check = U.assessment(c,key,n)
		can = not check.has("reason")
		words = check.reason if not can else a.club_ui.money(check.deal.wage)+" a week"
	else:
		can = c.Market.open(c) and p.get("moved",0)!=c.season and c.budgets[c.club_id]>=U.fee(p)
		words = a.club_ui.millions(U.fee(p))
	var draw = func(s,ink,active):
		var quiet = ink if active else SOFT
		a.home.paint_crest(s,crest,Rect2(18,6,40,43))
		Style.text(s,U.groups[i][n],Rect2(72,0,300,54),27,ink)
		a.Face.paint(s,Rect2(390,0,54,54),a.faces,p,kit)
		Style.text(s,p.name,Rect2(456,0,260,54),26,quiet)
		Style.text(s,"Age %d"%p.age,Rect2(724,0,90,54),24,quiet)
		Style.text(s,"%d goals"%goals,Rect2(818,0,110,54),24,quiet)
		Style.rating(s,Rect2(936,9,62,36),p.rating,Color.TRANSPARENT,27)
		Style.text(s,words,Rect2(1010,0,206 if can else 232,54),26,(ink if active else LIME) if can else Style.MUTE,false,Style.RIGHT)
		if can: Style.chevron(s,Vector2(1238,27),8,ink if active else LIME)
	var view
	if can:
		view = a.row("%s, %s"%[U.groups[i][n],p.name],area.position.x,area.position.y,area.size.x,area.size.y,offer.bind(a,index,n,tab),draw)
	else:
		view = a.paint(area.position.x,area.position.y,area.size.x,area.size.y,func(s):
			if n%2==0: s.draw_rect(Rect2(Vector2.ZERO,area.size),Color("ffffff0c"))
			draw.call(s,WHITE,false))
	a.follow_faces(view)

func offer(a,index,n,tab):
	var c = a.career
	var key = c.world.keys()[index-1]
	var i = U.ids.find(key)
	var back = show_panel.bind(a,index,tab,n/PAGE)
	a.clear("global")
	if c.mode=="player":
		var terms = U.terms(c,key,n)
		if terms.is_empty():
			back.call()
			return
		var w = c.world[key]
		var table = w.table.duplicate()
		table.sort_custom(U.higher)
		var total = 0
		for player in w.rosters[n].slice(0,11): total += player.rating
		terms = terms.merged({"years":3,"strength":total/11.0,"place":table.find_custom(func(r): return r.name==U.groups[i][n])+1})
		a.header("Join "+U.groups[i][n]+"?    /    "+short_title(i))
		a.club_ui._move_page(a,c,c.squad()[9],U.offsets[i]+n,U.groups[i][n],terms,"You start in their next round.")
		a.button("Back to scouting",930,back,760,430,72)
		var sign = a.button("Sign contract",930,func():
			if U.move(c,key,n): a.hub(),1206,620,72)
		sign.strong = true
		return
	_exchange(a,c,c.world[key].rosters[n][8],U.offsets[i]+n,U.groups[i][n],func():
		U.sign_player(c,key,n)
		show_panel(a,index,tab,n/PAGE),back)

## Part-exchange deal: the new forward arrives, your reserve forward leaves.
func _exchange(a,c,p,crest,club_name,accept,back):
	a.header("Sign "+p.name+"?    /    "+club_name)
	var old = c.squad()[16]
	var kits = [a.club_kit(),a.Kits.pair(crest,crest+1)[0]]
	var who = [p,old]
	for k in 2:
		var x = 94+k*1212
		a.stand(kits[k],x,214,520,698,.13,who[k],.3-.6*k)
		a.paint(x,214,520,698,func(s):
			Style.chip(s,Rect2(26,26,170,42),["COMES IN","GOES OUT"][k],[LIME,Style.CORAL][k],Style.NAVY,27,true)
			Style.fade(s,Rect2(2,560,516,136),Style.blue("04102a00"),Style.blue("04102ae6"),true)
			Style.text(s,who[k].name.to_upper(),Rect2(28,602,464,50),46,WHITE,true)
			Style.text(s,"%s   •   Age %d"%[who[k].position,who[k].age],Rect2(29,650,464,32),25,SOFT))
	a.panel(632,214,656,698,"The deal","Exchange plus fee")
	a.paint(632,280,656,630,func(s):
		var rows = [["Overall",p.rating,old.rating],["Potential",p.potential,old.potential]]
		for field in a.formation.DEVELOPMENT.TRAITS: rows.append([field.capitalize(),p[field],old[field]])
		for r in rows.size():
			var y = r*50
			Style.text(s,rows[r][1],Rect2(28,y,90,40),34,LIME if rows[r][1]>=rows[r][2] else WHITE,true)
			Style.text(s,rows[r][2],Rect2(538,y,90,40),34,LIME if rows[r][2]>rows[r][1] else WHITE,true,Style.RIGHT)
			Style.text(s,rows[r][0],Rect2(130,y,396,40),25,SOFT,false,Style.CENTRE)
			Style.duel(s,Rect2(28,y+39,600,6),rows[r][1],rows[r][2],LIME,Color("8fb0ea"))
		Style.text(s,"FEE",Rect2(28,424,600,32),25,SOFT,false,Style.CENTRE)
		Style.text(s,a.club_ui.millions(U.fee(p)),Rect2(28,452,600,90),88,LIME,true,Style.CENTRE)
		Style.text(s,"Budget after the deal   "+a.club_ui.millions(c.budgets[c.club_id]-U.fee(p)),Rect2(28,552,600,36),26,SOFT,false,Style.CENTRE))
	a.button("Back to scouting",930,back,632,320,72)
	a.button("Complete transfer",930,accept,968,320,72).strong = true

# ---- historical player directory ----

# Load only on demand. Historical source entries never enter the save file.
var directory = []
func find_players(query):
	if directory.is_empty():
		directory = JSON.parse_string(FileAccess.get_file_as_string("res://data/players.json")).players
	if query.is_empty(): return directory
	return directory.filter(func(p):return query in p[4] or query in p[0].to_lower() or query in p[1].to_lower())

func archive(a,query="",page=0):
	a.clear("global")
	a.home.base(a,true)
	a.home.footer(a,"",false,PROMPTS)
	_strip(a,1 if a.career.world.size() else 0,"PLAYER ARCHIVE")
	var rows = find_players(query)
	a.panel(94,214,470,734,"Find a player")
	a.home.type(a,"Name or country",120,276,25,420,SOFT)
	var input = a.text_input(query,120,316,418)
	input.max_length = 60
	input.text = query
	var search = func(): archive(a,input.text.strip_edges().to_lower(),0)
	input.text_submitted.connect(func(_value): search.call())
	a.button("Search",392,search,120,418,68).mark = "search"
	if query!="": a.button("Clear search",470,archive.bind(a),120,418,68)
	a.paint(94,560,470,380,func(s):
		Style.text(s,a.club_ui.money(rows.size()).trim_prefix("£"),Rect2(26,0,420,100),92,LIME,true)
		Style.text(s,"player" if rows.size()==1 else "players",Rect2(30,96,420,36),28,SOFT)
		Style.prose(s,"Real names from OpenFootball, June 2024. This directory is for reference. Career squads are separate.",Rect2(30,166,410,160),26,SOFT))
	a.panel(582,214,1244,734,"Player directory","" if query=="" else "Matching “%s”"%query)
	var lines = []
	for p in rows.slice(page*PAGE,(page+1)*PAGE):
		lines.append([p[0],p[1],p[1],{"G":"GK","D":"DEF","M":"MID","F":"FWD"}[p[2]],p[3]])
	if lines.is_empty(): a.home.type(a,"No players match this search.",610,540,30,1190,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
	else: a.table(600,268,1208,[{"title":"NAME","w":486},{"kind":"flag","w":76},{"title":"COUNTRY","w":326,"tone":SOFT},{"title":"ROLE","w":120,"align":1,"tone":LIME},{"title":"BORN","w":200,"align":2,"tone":SOFT}],lines,56)
	if page>0: a.button("Previous",876,archive.bind(a,query,page-1),600,260,56)
	if rows.size()>(page+1)*PAGE: a.button("Next",876,archive.bind(a,query,page+1),1548,260,56)
	a.home.type(a,"Page %d of %d"%[page+1,maxi(1,ceili(rows.size()/float(PAGE)))],1004,887,26,400,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)

# ---- knockout cups ----

const ROUNDS = {8:"Quarter-final",4:"Semi-final",2:"Final"}

func cups(a,league,year=0,selected=0):
	var c = a.career
	if year==0: year = c.season
	var keys = [league]+Cups.NATIONAL.keys()
	if c.league_id>=3: keys.insert(1,"Champions League")
	var key = keys[selected]
	var edition = c.cups.get(year,{})
	var national = key in Cups.NATIONAL
	a.clear("global")
	if key in a.LeagueStyle.CUPS: a.wear(a.LeagueStyle.tournament(key))
	a.home.base(a,true)
	a.home.footer(a,"",false,PROMPTS)
	var places = c.world.keys()
	places.push_front(c.competition_key)
	_strip(a,maxi(0,places.find(league)),"CUPS")
	a.panel(94,214,420,734,"Competitions")
	for i in keys.size():
		var b = a.row("National cup" if i==0 else keys[i],108,272+i*59,392,54,cups.bind(a,league,year,i),func(s,ink,active):
			if i>0 or Flag.paint(s,Rect2(18,15,36,24),country(league))==0:
				Style.icon(s,"globe" if keys[i] in Cups.NATIONAL else "trophy",Vector2(36,27),30,ink if active else GOLD)
			Style.text(s,"Domestic cup" if i==0 else keys[i],Rect2(70,0,300,54),25,ink))
		b.chosen = i==selected
	if c.season>1:
		var pick = a.button("Season    /    %d–%02d"%[2025+year,(2026+year)%100],754,cups.bind(a,league,posmod(year,c.season)+1,selected),108,392,54)
		pick.nudge = func(by): cups(a,league,clampi(year+by,1,c.season),selected)
	if c.mode=="player":
		a.button("International record",816,international.bind(a,league),108,392,54).mark = "globe"
		a.button("Club cup record",878,club_record.bind(a,league),108,392,54).mark = "trophy"
	var title = short_title(U.ids.find(league))+" cup" if selected==0 else key
	a.panel(532,214,1294,734,title,"Season %d–%02d"%[2025+year,(2026+year)%100],GOLD)
	if not edition.has(key):
		a.paint(532,272,1294,670,func(s):
			History.trophy(s,Vector2(647,230),1.3)
			Style.text(s,"THE DRAW IS STILL TO COME",Rect2(40,420,1214,66),56,WHITE,true,Style.CENTRE)
			Style.text(s,"Eight teams go in after round 5.",Rect2(40,486,1214,40),29,SOFT,false,Style.CENTRE))
		return
	a.paint(532,214,1294,734,_bracket.bind(a,edition[key],national,2 if key=="World Cup" else 0))
	if year==c.season:
		var fixture = Cups.fixture(c,key)
		if not fixture.is_empty():
			var play = a.button("Play cup match    /    "+fixture.opponent,864,a.start_game.bind(c.mode,true,fixture),1230,572,70)
			play.strong = true

func _bracket(s,a,cup,national,later):
	var games = cup.games.duplicate()
	for j in cup.teams.size()/2:
		games.append([cup.teams[j][0],cup.teams[-1-j][0],0,0,""])
	# Winners meet first against last, so the ties are listed in bracket order.
	var spots = [[28,92],[28,404],[28,560],[28,248],[402,170],[402,482],[762,326]]
	var wide = [330,330,330,330,330,330,508]
	for i in 3:
		Style.text(s,["QUARTER-FINALS","SEMI-FINALS","FINAL"][i],Rect2([28,402,762][i],56,260,30),23,SOFT)
		Style.text(s,"Round %d"%([6,12,20][i]+later),Rect2([28,402,762][i],56,wide[i*2+2],30),23,Style.MUTE,false,Style.RIGHT)
	var ink = Color(Style.LINE,.45)
	for link in [[0,4],[3,4],[1,5],[2,5],[4,6],[5,6]]:
		var from = Vector2(spots[link[0]][0]+wide[link[0]],spots[link[0]][1]+59)
		var to = Vector2(spots[link[1]][0],spots[link[1]][1]+59)
		var x = to.x-20
		s.draw_polyline(PackedVector2Array([from,Vector2(x,from.y),Vector2(x,to.y),to]),ink,2)
	for i in 7:
		var area = Rect2(spots[i][0],spots[i][1],wide[i],118)
		Style.slab(s,area,Style.blue("163c78e8"),Style.blue("0c2550f0"),18)
		Style.frame(s,area,Color(GOLD if i==6 else Style.LINE,.6 if i==6 else .3),1.6,18)
		if i>=games.size():
			Style.text(s,"To be decided",area,25,Style.MUTE,false,Style.CENTRE)
			continue
		var g = games[i]
		for k in 2:
			var y = area.position.y+4+k*56
			var done = g[4]!=""
			var won = done and g[k]==g[4]
			var own = g[k]==(a.career.squad()[9].nation if national else a.career.club)
			if own: Style.fade(s,Rect2(area.position.x+2,y,area.size.x-4,54),Color(LIME,.26),Color(LIME,.03))
			_emblem(a,s,g[k],national,Rect2(area.position.x+14,y+6,44,42))
			Style.text(s,g[k],Rect2(area.position.x+68,y,area.size.x-150,54),29 if i==6 else 26,LIME if own else WHITE if won or not done else Style.MUTE)
			if not done: continue
			Style.text(s,g[2+k],Rect2(area.end.x-52,y,34,54),36,LIME if won else SOFT,true,Style.RIGHT)
			if g.size()>5: Style.text(s,"(%d)"%g[5][k],Rect2(area.end.x-98,y,44,54),23,SOFT,false,Style.RIGHT)
			elif won and g[2]==g[3]: Style.text(s,"pens",Rect2(area.end.x-98,y,44,54),20,SOFT,false,Style.RIGHT)
	History.trophy(s,Vector2(1016,196),.86)
	if cup.teams.size()==1:
		var name = cup.teams[0][0]
		Style.text(s,"WINNERS",Rect2(762,466,508,34),27,GOLD,false,Style.CENTRE)
		_emblem(a,s,name,national,Rect2(961,506,110,96))
		Style.text(s,name.to_upper(),Rect2(762,610,508,60),52,WHITE,true,Style.CENTRE)

## Flag for a nation or badge for a club.
func _emblem(a,s,name,national,area):
	if national:
		var h = minf(area.size.y*.72,area.size.x/1.5)
		Flag.paint(s,Rect2(area.position+(area.size-Vector2(h*1.5,h))*.5,Vector2(h*1.5,h)),name)
	else:
		var index = History.badge(a,name)
		if index!=null: a.home.paint_crest(s,index,Rect2(area.position+Vector2((area.size.x-area.size.y/1.07)*.5,0),Vector2(area.size.y/1.07,area.size.y)))

# ---- cup and international records ----

## Player figure on the left, totals on the right and a table below.
func _record_page(a,kit,name,note,totals):
	a.stand(kit,94,214,420,698,.125,a.career.squad()[9])
	a.paint(94,214,420,698,func(s):
		Style.fade(s,Rect2(2,560,416,136),Style.blue("04102a00"),Style.blue("04102ae6"),true)
		Style.text(s,name.to_upper(),Rect2(26,606,370,48),44,WHITE,true)
		Style.text(s,note,Rect2(27,652,370,32),25,SOFT))
	a.panel(532,214,1294,146)
	a.stats(560,236,1260,112,totals,4)

func international(a,league,page=0,youth=false):
	var c = a.career
	var nation = c.squad()[9].nation
	var rows = c.youth if youth else Cups.record(c)
	a.clear("global")
	a.header("International career    /    "+("Under 18" if youth else "Senior"))
	var totals = [0,0,0,0]
	for line in rows:
		if line.status=="Selected":
			totals[0]+=1
			totals[1]+=line.goals
			totals[2]+=line.assists
			if line.title: totals[3]+=1
	_record_page(a,a.Kits.national(nation) if a.Kits.NATIONAL.has(nation) else a.club_kit(),nation,"%s   •   Overall %d"%[c.squad()[9].position,roundi(c.skill)],
		[["Caps",totals[0]],["Goals",totals[1]],["Assists",totals[2]],["Titles",totals[3],GOLD]])
	a.paint(94,214,420,120,func(s): Flag.paint(s,Rect2(26,26,96,64),nation))
	a.panel(532,378,1294,534,"Call-ups","Age, fitness, form and rating decide selection")
	if rows.is_empty(): a.home.type(a,"No national team fixtures recorded yet.",560,620,30,1240,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
	var lines = []
	for row in rows.slice(page*7,(page+1)*7):
		var picked = row.status=="Selected"
		lines.append(["S%d   R%02d"%[row.season,row.week],row.competition.replace("    ","  "),row.opponent,row.opponent,["Champions" if row.title else "Played" if row.get("played",false) else row.status,GOLD if row.title else LIME if picked else SOFT],row.goals if picked else "–",row.assists if picked else "–"])
	if not lines.is_empty():
		a.table(550,432,1258,[{"title":"ROUND","w":140,"tone":SOFT},{"title":"COMPETITION","w":380},{"kind":"flag","w":72},{"title":"OPPONENT","w":266},{"title":"STATUS","w":200,"fixed":true},{"title":"GOALS","w":100,"align":1},{"title":"ASSISTS","w":100,"align":1}],lines,62)
	a.button("Cups",930,cups.bind(a,league),94,300,72)
	a.button("Senior record" if youth else "Under-18 record",930,international.bind(a,league,0,not youth),412,380,72)
	if page>0: a.button("Newer",930,international.bind(a,league,page-1,youth),1190,310,72)
	if rows.size()>(page+1)*7: a.button("Older",930,international.bind(a,league,page+1,youth),1516,310,72)

func club_record(a,league,page=0):
	var c = a.career
	var rows = Cups.club_record(c)
	a.clear("global")
	a.header("Club cup record    /    "+c.squad()[9].name)
	var totals = [0,0,0,0]
	for row in rows:
		if row.appeared: totals[0]+=1
		totals[1]+=row.goals
		totals[2]+=row.assists
		if row.title: totals[3]+=1
	_record_page(a,a.club_kit(),c.club,"%s   •   Overall %d"%[c.squad()[9].position,roundi(c.skill)],
		[["Appearances",totals[0]],["Goals",totals[1]],["Assists",totals[2]],["Finals won",totals[3],GOLD]])
	a.panel(532,378,1294,534,"Cup ties","Shootout kicks are not counted as goals")
	if rows.is_empty(): a.home.type(a,"Your next club cup result will appear here.",560,620,30,1240,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
	var lines = []
	for r in rows.slice(page*7,(page+1)*7):
		var pens = " (%d–%d)"%r.kicks if r.has("kicks") else " (pens)" if r.gf==r.ga else ""
		lines.append(["S%d   R%02d"%[r.season,r.week],["Champions League" if r.competition=="Champions League" else "Domestic cup",WHITE],ROUNDS[r.stage],History.badge(a,r.club),History.badge(a,r.opponent),r.opponent,
			"W" if r.won else "L","%d–%d%s"%[r.gf,r.ga,pens],r.goals if r.appeared else "–",r.assists if r.appeared else "–",["Played" if r.played else "Simulated" if r.appeared else "Left out",SOFT]])
	if not lines.is_empty():
		a.table(550,432,1258,[{"title":"ROUND","w":120,"tone":SOFT},{"title":"COMPETITION","w":196},{"title":"STAGE","w":140,"tone":SOFT},{"kind":"crest","w":52},{"kind":"crest","w":52},{"title":"OPPONENT","w":222},{"kind":"result","w":50},{"title":"SCORE","w":148,"align":1},{"title":"G","w":56,"align":1},{"title":"A","w":56,"align":1},{"title":"","w":166,"align":2}],lines,62)
	a.button("Cups",930,cups.bind(a,league),94,300,72)
	if page>0: a.button("Newer",930,club_record.bind(a,league,page-1),1190,310,72)
	if rows.size()>(page+1)*7: a.button("Older",930,club_record.bind(a,league,page+1),1516,310,72)
