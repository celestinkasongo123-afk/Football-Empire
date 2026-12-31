extends RefCounted
## Academy screens for a pro under 18: progress, mentors, trial, U18 league and
## cup, squads, the Golden Boot, contract and graduates.

const Academy = preload("res://career/academy.gd")
const Pool = preload("res://career/prospects.gd")
const Graduates = preload("res://career/graduates.gd")
const Style = preload("res://ui/style.gd")
static var LIME: Color:
	get: return Style.LIME
const WHITE = Style.WHITE
const SOFT = Style.SOFT

## One strip for every academy page. A graduate keeps the record pages.
func _strip(a,open):
	var items = [["TABLE",168,details.bind(a,true)],["FIXTURES",196,calendar.bind(a)],["GRADUATES",222,graduates.bind(a)],["HISTORY",186,details.bind(a,false)]]
	if Academy.active(a.career):
		items = [["ACADEMY",194,show.bind(a)],["MENTORS",192,mentors.bind(a)],["TRIAL",158,trial.bind(a)],items[0],items[1],
			["SQUADS",180,scouts.bind(a)],["GOLDEN BOOT",246,leaders.bind(a)],items[2],items[3]]
	a.home.nav(a,items,open)
	a.home.footer(a,"",false,a.home.SUBTABS,1022)

func _open(a,tab,main=false):
	a.clear("academy" if main or not Academy.active(a.career) else "academy_sub")
	a.home.base(a,true)
	_strip(a,tab)

## Three bars towards a first team contract.
func _targets(s,a,c,r,area):
	for i in 3:
		var t = [["Matches",Academy.apps(r),6],["Merit",r.merit,12],["Coach's trust",c.trust,45]][i]
		var w = area.size.x/3.0
		var x = area.position.x+i*w
		var done = t[1]>=t[2]
		Style.text(s,t[0],Rect2(x,area.position.y,w-150,40),26,SOFT)
		Style.text(s,"%d / %d"%[t[1],t[2]],Rect2(x+w-198,area.position.y-4,150,46),42,LIME if done else WHITE,true,Style.RIGHT)
		Style.meter(s,Rect2(x,area.position.y+50,w-48,16),float(t[1])/t[2],LIME if done else Style.GOLD)

func show(a,table=false,page=0):
	var c = a.career
	if table or not Academy.active(c):
		details(a,table,page)
		return
	var r = Academy.record(c)
	var p = c.squad()[9]
	var ready = Academy.ready(c)
	_open(a,"ACADEMY",true)
	a.stand(a.club_kit(),94,214,470,698,.10,p)
	a.paint(94,214,470,698,func(s):
		Style.fade(s,Rect2(2,560,466,136),Style.blue("04102a00"),Style.blue("04102ae6"),true)
		Style.text(s,p.rating,Rect2(26,16,200,86),88,LIME,true)
		Style.text(s,"OVERALL",Rect2(30,98,160,30),23,SOFT)
		Style.text(s,p.name.to_upper(),Rect2(26,602,420,48),44,WHITE,true)
		Style.text(s,"%s   •   Age %d   •   %s"%[p.position,p.age,c.Keeper.line(p,r)],Rect2(27,650,420,30),24,SOFT))
	a.panel(582,214,1244,262,"First team offer" if ready else "Road to the first team","Season %d   •   Round %d"%[c.season,c.week])
	var note = "Still needed: "+Academy.missing(c)+"."
	if not r.get("trials",{}).has(c.season): note += (" Or keep a clean sheet with two saves in your trial%s." if c.Keeper.mine(c) else " Or score or set up a goal in your trial%s.")%(", the invitation is here" if Academy.trial_available(c) else "")
	if ready: note = "Your trial convinced them. Sign now, or stay and play for the U18 titles." if Academy.stood_out(c) else "Sign now, or stay and play for the U18 titles."
	elif not Academy.available(c): note = "Rest until your fitness is back to 55 and any injury has cleared."
	a.paint(582,214,1244,262,func(s):
		_targets(s,a,c,r,Rect2(28,84,1228,70))
		Style.text(s,note,Rect2(28,190,1188,44),28,WHITE))
	var session = r.get("session",r.get("last_session",{}))
	var mentor = a.home.tile(a,582,494,613,418,mentors.bind(a))
	mentor.accessibility_name = "Mentor programme"
	mentor.content = func(s,ink,active):
		var quiet = ink if active else SOFT
		Style.icon(s,"whistle",Vector2(62,66),62,ink if active else LIME)
		Style.text(s,"SENIOR MENTOR",Rect2(116,28,460,32),25,ink if active else LIME)
		var track = Pool.tracks(c)[session.track] if not session.is_empty() else []
		Style.text(s,track[0].to_upper() if track else "CHOOSE YOUR FOCUS",Rect2(116,58,470,50),46,ink,true)
		if track.is_empty():
			Style.prose(s,"Three matches with a first team player. Meet the target for +2 to an attribute and +4 trust.",Rect2(30,150,550,140),30,ink,4)
			return
		Style.text(s,"with "+session.mentor,Rect2(30,140,550,38),29,ink)
		Style.prose(s,track[1],Rect2(30,184,550,76),26,quiet,2)
		Style.text(s,"%d of %d"%[session.progress,track[3]],Rect2(30,276,300,48),44,ink if active else LIME,true)
		var state = "%d matches left"%(3-session.games)
		if session.has("passed"): state = "Passed" if session.passed else "Target missed"
		Style.text(s,state,Rect2(300,276,284,48),27,quiet,false,Style.RIGHT)
		Style.meter(s,Rect2(30,340,553,16),float(session.progress)/track[3],Style.NAVY if active else LIME,Color("00000030") if active else Color("ffffff1c"))
	var interest = r.merit+4*r.get("completed",0)
	a.panel(1213,494,613,418,"Scout interest","Merit + 4 per programme")
	a.paint(1213,554,613,350,func(s):
		Style.text(s,interest,Rect2(28,0,300,150),150,LIME if interest>=18 else WHITE,true)
		Style.text(s,"of 18 for a report",Rect2(290,90,295,40),28,SOFT,false,Style.RIGHT)
		Style.meter(s,Rect2(28,164,557,16),interest/18.0)
		var line = "%d club%s made an offer"%[c.offers.size(),"" if c.offers.size()==1 else "s have"] if c.offers.size() else "Clubs decide in round 12 and at the start of a season."
		if c.offers.size()==1: line = "One club made an offer"
		Style.prose(s,line,Rect2(28,206,557,80),28,WHITE,2))
	if ready: a.button("Review contract",930,contract.bind(a),94,380,72).strong = true
	else: a.button("Match history",930,details.bind(a),94,380,72)
	if Academy.trial_available(c): a.button("Trial invitation",930,trial.bind(a),492,340,72).mark = "star"
	a.button("Youth cups",930,a.youth_ui.show.bind(a),846 if Academy.trial_available(c) else 790,278 if Academy.trial_available(c) else 330,72).mark = "trophy"
	a.button("Transfers",930,a.club_ui.transfers.bind(a),1138,330,72).mark = "transfer"
	a.button("Career hub",930,a.hub,1486,340,72)

func mentors(a):
	var c = a.career
	var r = Academy.record(c)
	_open(a,"MENTORS")
	var kit = a.club_kit()
	for i in 3:
		var track = Pool.tracks(c)[i]
		var guide = Pool.mentor(c,i)
		var x = 94+584*i
		var running = r.has("session") and r.session.track==i
		a.panel(x,214,564,698,track[0],"Active" if running else "")
		var tone = a.home.tone_of(a)
		var card = a.paint(x,274,564,520,func(s):
			Style.fade(s,Rect2(2,0,560,260),Color(tone,.10),Color(tone,.50))
			a.Face.paint(s,Rect2(152,0,260,260),a.faces,guide,kit)
			Style.text(s,guide.name.to_upper(),Rect2(20,268,524,48),42,WHITE,true,Style.CENTRE)
			Style.text(s,"%s   •   %s %d"%[guide.position,c.Keeper.label(c.squad()[9],track[2]),c.Keeper.shown(guide,track[2])],Rect2(20,314,524,34),26,SOFT,false,Style.CENTRE)
			Style.prose(s,track[1],Rect2(40,370,484,70),28,WHITE,2)
			Style.text(s,"+2 %s   •   +4 trust"%c.Keeper.label(c.squad()[9],track[2]).to_lower(),Rect2(40,450,484,44),32,LIME,true))
		a.follow_faces(card)
		if not r.has("session"):
			a.button("Start programme",816,enrol.bind(a,i),x+18,528,78).strong = true
		elif running:
			a.paint(x+18,806,528,90,func(s):
				Style.text(s,"%d of %d"%[r.session.progress,track[3]],Rect2(0,0,260,44),38,LIME,true)
				Style.text(s,"%d matches left"%(3-r.session.games),Rect2(240,0,288,44),26,SOFT,false,Style.RIGHT)
				Style.meter(s,Rect2(0,54,528,14),float(r.session.progress)/track[3]))
	a.home.type(a,"League and cup matches of the U18 team count.",462,948,27,1000,SOFT)
	a.button("Academy",930,show.bind(a),94,330,72)

func enrol(a,i):
	Pool.start(a.career,Academy.record(a.career),i)
	show(a)

func scouts(a,club=-1):
	var c = a.career
	var r = Academy.record(c)
	if club<0: club = c.club_id
	var team = Academy.side(c,club)
	var pair = Academy.games(c,c.week)[0]
	var other = pair[0]+pair[1]-c.club_id
	var table = Academy.standings(c,c.season)
	var rank = table.map(func(row):return row.name).find(c.CLUBS[club])
	_open(a,"SQUADS")
	a.panel(94,214,470,698)
	a.paint(94,214,470,698,func(s):
		a.home.paint_crest(s,a.home.index_of(a,club),Rect2(125,40,220,236))
		Style.text(s,c.CLUBS[club].to_upper(),Rect2(20,300,430,56),48,WHITE,true,Style.CENTRE)
		Style.text(s,"%s   •   %d points"%[a.home.ordinal(rank+1),table[rank].pts],Rect2(20,356,430,40),30,LIME,true,Style.CENTRE)
		Style.prose(s,"Potential is a scout's estimate. Growth counts from the start of the season, and totals include the cup.",Rect2(36,440,400,180),26,SOFT,6))
	var rows = []
	var marks = {}
	for i in 11:
		var p = team[i]
		var line = [p.get("apps",0),p.get("goals",0),p.get("assists",0)]
		if p.id==10:
			marks[i] = LIME
			line = [0,0,0]
			for game in r.history:
				if game.season==c.season and game.fit:
					line[0] += 1
					line[1] += game.goals
					line[2] += game.assists
		var gain = p.rating-p.get("base",r.get("base",p.rating))
		rows.append([p,p.position,p.name,p.rating,p.potential,["%+d"%gain if gain else "0",LIME if gain>0 else SOFT],line[0],line[1],line[2]])
	a.panel(582,214,1244,698,"Under 18 eleven","Your club" if club==c.club_id else "Rival")
	var columns = [{"kind":"face","w":72},{"title":"ROLE","w":90,"align":1,"tone":LIME},{"title":"PLAYER","w":390},{"title":"OVR","w":100,"align":1,"kind":"rating"}]
	for item in [["POT",100],["GROWTH",120],["APPS",110],["GOALS",110],["ASSISTS",116]]: columns.append({"title":item[0],"w":item[1],"align":1,"fixed":item[0]=="GROWTH"})
	a.table(600,268,1208,columns,rows,54,marks).kit = a.Kits.pair(a.home.index_of(a,club),0)[0]
	a.button("Your club",930,scouts.bind(a,c.club_id),94,330,72)
	a.button("Next opponent",930,scouts.bind(a,other),442,330,72)
	a.button("Previous club",930,scouts.bind(a,posmod(club-1,c.CLUBS.size())),1138,330,72)
	a.button("Next club",930,scouts.bind(a,(club+1)%c.CLUBS.size()),1486,340,72)

func details(a,table=false,page=0):
	var c = a.career
	var r = Academy.record(c)
	var active = Academy.active(c)
	var ready = Academy.ready(c)
	_open(a,"TABLE" if table else "HISTORY")
	a.panel(94,214,470,698,"Career totals","Under 18")
	var cups = r.get("cups",{}).values().filter(func(item):return item.get("won",item.get("champion","")==c.club))
	var boots = r.get("boots",{}).values().filter(func(item):return item.id==10)
	a.stats(122,290,420,360,[["Appearances",r.apps],["Merit",r.merit]]+c.Keeper.tiles(c.squad()[9],r)+[["League titles",r.titles.size(),Style.GOLD],["Academy Cups",cups.size(),Style.GOLD]],2)
	var words = "Golden Boots   %d"%boots.size()
	var message = "First team offer waiting." if ready else "Recover before the next match." if active and not Academy.available(c) else "Joined the first team: %s"%r.get("debut_offer","at 18") if not active else "Still needed for an offer: %s."%Academy.missing(c)
	a.paint(94,660,470,240,func(s):
		Style.icon(s,"medal",Vector2(56,36),48,Style.GOLD)
		Style.text(s,words,Rect2(96,10,350,52),28,WHITE)
		Style.prose(s,message,Rect2(30,86,410,120),27,LIME if ready else SOFT,3))
	var season = c.season if active or r.history.is_empty() else r.history[0].season
	if table:
		var rows = Academy.standings(c,season)
		a.panel(582,214,1244,698,"Under 18 league","Season %d"%season)
		var lines = []
		for n in rows.size():
			var row = rows[n]
			lines.append([n+1,a.home.index_of(a,c.CLUBS.find(row.name)),row.name,row.played,row.gf,"%+d"%row.gd if row.gd else "0",row.pts])
		var grid = a.table(600,268,1208,[{"w":66,"align":1,"tone":SOFT},{"kind":"crest","w":58},{"title":"CLUB","w":524},{"title":"P","w":120,"align":1},{"title":"GF","w":140,"align":1,"tone":SOFT},{"title":"GD","w":140,"align":1,"tone":SOFT},{"title":"PTS","w":160,"align":1,"display":true}],lines,minf(54,598.0/rows.size()),{rows.map(func(row):return row.name).find(c.club):LIME})
		grid.px = 27 if rows.size()<=12 else 23
	else:
		a.panel(582,214,1244,698,"Match history","%d matches"%r.history.size())
		if r.history.is_empty():
			a.home.type(a,"Play or simulate your first academy round.",610,300,30,1180,SOFT)
		var lines = []
		for row in r.history.slice(page*11,(page+1)*11):
			var won = row.win if row.has("win") else row.gf>row.ga
			lines.append(["S%d   R%02d"%[row.season,row.week],preload("res://ui/legacy.gd").badge(a,row.rival),row.rival,["Cup" if row.get("cup",false) else "League",Style.GOLD if row.get("cup",false) else SOFT],
				"W" if won else "D" if row.gf==row.ga and not row.has("win") else "L","%d – %d"%[row.gf,row.ga],["Played" if row.played else "Simulated" if row.fit else "Missed",SOFT],c.Keeper.two(c.squad()[9],row)[0][3],c.Keeper.two(c.squad()[9],row)[1][3],"+%d"%row.points])
		if not lines.is_empty():
			a.table(600,268,1208,[{"title":"ROUND","w":130,"tone":SOFT},{"kind":"crest","w":54},{"title":"OPPONENT","w":310},{"title":"","w":100,"fixed":true},{"kind":"result","w":56},{"title":"SCORE","w":110,"align":1,"display":true},{"title":"","w":140,"align":1,"fixed":true},{"title":c.Keeper.two(c.squad()[9])[0][1],"w":96,"align":1},{"title":c.Keeper.two(c.squad()[9])[1][1],"w":100,"align":1},{"title":"MERIT","w":112,"align":1,"display":true}],lines,54)
	if ready: a.button("Review contract",930,contract.bind(a),94,380,72).strong = true
	a.button("Career hub",930,a.hub,492 if ready else 94,330,72)
	if not table:
		if page>0: a.button("Newer",930,details.bind(a,false,page-1),1138,330,72)
		if r.history.size()>(page+1)*11: a.button("Older",930,details.bind(a,false,page+1),1486,340,72)

func contract(a):
	var c = a.career
	if not Academy.ready(c): return
	var p = c.squad()[9]
	a.clear("academy_sub")
	a.header("First team contract    /    "+c.club)
	a.button("Stay in the academy",930,show.bind(a),94,430,72)
	a.stand(a.club_kit(),94,214,430,698,0.0,p)
	a.paint(94,214,430,698,func(s): a.home.paint_crest(s,a.home.index_of(a,c.club_id),Rect2(24,24,120,128)))
	for i in 2:
		var deal = Academy.terms(c,[1,3][i])
		var x = 542+i*651
		a.panel(x,214,633,570,["One season","Three seasons"][i],["Higher wage","Signing bonus"][i])
		a.paint(x,274,633,400,func(s):
			Style.text(s,a.club_ui.money(deal.weekly),Rect2(28,20,577,110),104,LIME,true)
			Style.text(s,"a week",Rect2(32,126,400,40),30,SOFT)
			var lines = [["Signing bonus",a.club_ui.money(deal.bonus) if deal.bonus else "None"],["Contract","%d season%s"%[deal.years,"" if deal.years==1 else "s"]]]
			for j in 2:
				if j==0: s.draw_rect(Rect2(28,196,577,1.5),Color(Style.LINE,.35))
				Style.text(s,lines[j][0],Rect2(28,214+j*64,280,56),29,SOFT)
				Style.text(s,lines[j][1],Rect2(300,214+j*64,305,56),36,WHITE,true,Style.RIGHT))
		a.button("Sign for one season" if i==0 else "Sign for three seasons",690,accept.bind(a,deal.years),x+18,597,76).strong = true
	a.panel(542,802,1284,110)
	a.home.type(a,"Signing ends your U18 matches, your mentor programme and any transfer offers. Playing time depends on selection.",570,836,27,1230,SOFT)

func accept(a,years):
	Academy.promote(a.career,years)
	a.hub()

func calendar(a,page=-1):
	var c = a.career
	const ROWS = 11
	if page<0: page = (c.week-1)/ROWS
	_open(a,"FIXTURES")
	var r = Academy.record(c)
	var table = Academy.standings(c,c.season)
	var rank = table.map(func(row):return row.name).find(c.club)
	var cup = r.get("cups",{}).get(c.season,{})
	a.panel(94,214,560,698,"Academy Cup",cup.get("champion","Rounds %d and %d"%[c.rounds()-2,c.rounds()-1]),Style.GOLD)
	a.paint(94,274,560,630,func(s):
		if cup.is_empty():
			preload("res://ui/legacy.gd").trophy(s,Vector2(280,150),.95)
			Style.text(s,"TOP FOUR QUALIFY",Rect2(20,300,520,56),48,WHITE,true,Style.CENTRE)
			Style.text(s,"after round %d"%(c.rounds()-3),Rect2(20,354,520,38),28,SOFT,false,Style.CENTRE)
			Style.text(s,"%s now   •   %d points"%[a.home.ordinal(rank+1),table[rank].pts],Rect2(20,430,520,44),36,LIME,true,Style.CENTRE)
			Style.text(s,"Fourth place has %d"%table[mini(3,table.size()-1)].pts,Rect2(20,476,520,38),27,SOFT,false,Style.CENTRE)
			return
		var y = 6
		var rows = []
		for stage in cup.results:
			for game in stage: rows.append(game)
		for pair in cup.draw: rows.append([pair[0],pair[1],-1,-1])
		for game in rows:
			Style.slab(s,Rect2(18,y,524,124),Color("ffffff10"),Color("ffffff08"),18)
			for k in 2:
				var won = game.size()>4 and game[4]==game[k]
				a.home.paint_crest(s,a.home.index_of(a,game[k]),Rect2(34,y+10+k*56,46,48))
				Style.text(s,c.CLUBS[game[k]],Rect2(94,y+8+k*56,330,52),29,LIME if game[k]==c.club_id else WHITE if won or game[2]<0 else SOFT)
				if game[2]>=0:
					var pens = "" if game[2]!=game[3] else "  (%s)"%(str(game[5][k]) if game.size()>5 and game[5].size()==2 else "W" if won else "L")
					Style.text(s,str(game[2+k])+pens,Rect2(404,y+8+k*56,122,52),34,LIME if won else SOFT,true,Style.RIGHT)
			y += 138)
	a.panel(672,214,1154,698,"Under 18 league","Round %d of %d"%[c.week,c.rounds()])
	# Youth cups and internationals of the same rounds, as far as they are drawn.
	var extra = {}
	for t in a.Youth.edition(c).values():
		var me = a.Youth.mine(c,t)
		if t.key=="Under-21 League" or me not in t.clubs or c.squad()[9].age>t.age: continue
		var when = t.lines.map(func(l): return l.week)
		if a.Youth.alive(t,me) and t.winner=="": when.append_array(t.weeks.slice(t.done))
		for w in when: extra[w] = "globe" if t.nations else extra.get(w,"trophy")
	if a.Kits.NATIONAL.has(c.squad()[9].nation): for w in a.Youth.FRIENDLY: extra[w] = "globe"
	a.paint(690,274,1118,630,func(s):
		for i in mini(ROWS,c.rounds()-page*ROWS):
			var week = page*ROWS+i+1
			var pair = Academy.games(c,week)[0]
			var opponent = pair[0]+pair[1]-c.club_id
			var y = i*57
			var next = week==c.week
			if next: Style.slab(s,Rect2(0,y,1118,54),Style.HOT,Style.WARM,0)
			elif i%2==0: s.draw_rect(Rect2(0,y,1118,54),Color("ffffff0c"))
			var ink = Style.NAVY if next else WHITE
			var quiet = Style.NAVY if next else SOFT
			Style.text(s,"%02d"%week,Rect2(16,y,60,54),29,quiet)
			Style.text(s,"H" if pair[0]==c.club_id else "A",Rect2(86,y,40,54),28,quiet,false,Style.CENTRE)
			a.home.paint_crest(s,a.home.index_of(a,opponent),Rect2(146,y+5,44,45))
			Style.text(s,c.CLUBS[opponent],Rect2(208,y,600,54),30,ink)
			if next: Style.text(s,"NEXT",Rect2(900,y,200,54),34,ink,true,Style.RIGHT)
			if extra.has(week): Style.icon(s,extra[week],Vector2(846,y+27),30,Style.NAVY if next else Style.GOLD)
			for row in r.history:
				if row.season==c.season and row.week==week and not row.get("cup",false):
					Style.text(s,"%d – %d"%[row.gf,row.ga],Rect2(900,y,150,54),33,WHITE,true,Style.RIGHT)
					Style.outcome(s,Rect2(1070,y+12,30,30),"W" if row.gf>row.ga else "L" if row.gf<row.ga else "D")
					break)
	a.button("Academy",930,show.bind(a),94,330,72)
	if page>0: a.button("Previous",930,calendar.bind(a,page-1),1138,330,72)
	if (page+1)*ROWS<c.rounds(): a.button("Next",930,calendar.bind(a,page+1),1486,340,72)

func trial(a):
	var c = a.career
	var r = Academy.record(c)
	var past = r.get("trials",{}).get(c.season,{})
	var invited = Academy.trial_available(c)
	_open(a,"TRIAL")
	if invited: a.button("Play trial",930,a.start_game.bind("player",true,Academy.trial_fixture(c)),1200,626,72).strong = true
	var picture = preload("res://ui/art.gd")
	a.paint(94,214,700,698,func(s):
		var area = Rect2(0,0,700,698)
		picture.plate(s,picture.STADIUM,picture.cover(picture.STADIUM,area,Vector2(.6,.5)),area,40)
		Style.slab(s,area,Style.blue("05163696"),Style.blue("051636e6"),40)
		Style.frame(s,area,Color(Style.LINE,.34),1.5,40)
		a.home.paint_crest(s,a.home.index_of(a,c.club_id),Rect2(220,90,260,278))
		Style.text(s,"ACADEMY v FIRST TEAM",Rect2(20,410,660,70),58,WHITE,true,Style.CENTRE)
		Style.text(s,"Training match   •   last 30 minutes",Rect2(20,480,660,42),30,SOFT,false,Style.CENTRE))
	a.panel(812,214,1014,698,"First team trial","Passed" if past.get("passed",false) else "Finished" if past else "Invitation ready" if invited else "No invitation yet")
	a.paint(812,274,1014,630,func(s):
		var note = "One trial each season." if invited else "Three appearances, 6 merit and full fitness bring an invitation."
		if past: note = "%d passes   •   %d stops   •   +%d trust"%[past.passes,past.stops,past.trust]
		var hands = c.Keeper.mine(c)
		if past and past.has("saves"): note = "%d saves   •   %s   •   +%d trust"%[past.saves,"nothing conceded" if past.clean else "beaten",past.trust]
		Style.text(s,note,Rect2(28,4,958,50),32,LIME)
		Style.text(s,"Meet any one of these without a red card",Rect2(28,72,958,40),27,SOFT)
		for i in 3:
			var y = 130+i*106
			Style.slab(s,Rect2(18,y,978,94),Color("ffffff10"),Color("ffffff08"),18)
			Style.icon(s,["swap","shield","ball"][i],Vector2(74,y+47),50,LIME)
			Style.text(s,(["Make two saves","Concede nothing in half an hour","Both: two saves and a clean sheet"] if hands else ["Complete five passes","Make two tackles or interceptions","Score or set up a goal"])[i],Rect2(126,y,840,94),34,WHITE)
		Style.text(s,("BOTH TOGETHER" if hands else "A GOAL OR AN ASSIST")+": CONTRACT OFFER AT ONCE   •   +7 TRUST, +3 MERIT",Rect2(28,480,958,60),38,Style.GOLD,true))
	a.button("Academy",930,show.bind(a),94,330,72)

func review(a):
	var c = a.career
	var r = Academy.record(c)
	var line = r.history[0]
	a.clear("academy_sub")
	a.header("Academy round %d    /    Simulated"%line.week)
	a.button("Continue",930,a.hub,94,440,72).strong = true
	a.button("Academy",930,show.bind(a),552,330,72)
	var art = preload("res://ui/art.gd")
	a.paint(94,214,1732,360,func(s):
		var area = Rect2(0,0,1732,360)
		art.plate(s,art.STADIUM,art.cover(art.STADIUM,area,Vector2(.5,.62)),area,40)
		Style.slab(s,area,Style.blue("05163696"),Style.blue("051636e6"),40)
		Style.frame(s,area,Color(Style.LINE,.34),1.5,40)
		for i in 2:
			var name = [c.club,line.rival][i]
			var x = 250+i*1000
			a.home.paint_crest(s,preload("res://ui/legacy.gd").badge(a,name),Rect2(x+30,40,172,184))
			Style.text(s,name.to_upper(),Rect2(x-130,244,492,60),46,WHITE,true,Style.CENTRE)
		Style.text(s,"%d – %d"%[line.gf,line.ga],Rect2(616,60,500,180),160,LIME,true,Style.CENTRE)
		Style.text(s,"UNDER 18 LEAGUE",Rect2(616,250,500,40),27,SOFT,false,Style.CENTRE))
	for i in 3:
		var x = 94+584*i
		a.panel(x,592,564,210,[c.Keeper.two(c.squad()[9])[0][0],c.Keeper.two(c.squad()[9])[1][0],"Merit"][i])
		a.home.type(a,[c.Keeper.two(c.squad()[9],line)[0][3],c.Keeper.two(c.squad()[9],line)[1][3],"+%d"%line.points][i],x+28,648,100,500,LIME,true)
	var summary = "First team offer waiting" if Academy.ready(c) else "Your first team trial is ready" if Academy.trial_available(c) else "For an offer: %s"%Academy.missing(c)
	if line.fit: summary = "Rating %.1f   •   Trust %+d   •   Form %.1f   •   %s"%[line.get("rating",6.5),line.get("trust",0),c.form,summary]
	if not line.fit: summary = "You missed the match. Recover before the next one."
	if r.history.size()>1 and r.history[1].get("cup",false) and r.history[1].week==line.week:
		summary = ("Cup win" if r.history[1].win else "Cup defeat")+" against "+r.history[1].rival+"   •   "+summary
	a.paint(94,820,1732,92,func(s):
		Style.panel(s,Rect2(0,0,1732,92),"","",LIME,18)
		Style.icon(s,"star",Vector2(56,46),44,LIME)
		Style.text(s,summary,Rect2(100,0,1600,92),34,WHITE))

func leaders(a,page=0):
	var c = a.career
	var rows = Pool.rankings(c,Academy.record(c))
	_open(a,"GOLDEN BOOT")
	a.panel(94,214,1732,698,"U18 Golden Boot","League and cup   •   Season %d"%c.season,Style.GOLD)
	if rows.is_empty(): a.home.type(a,"Complete your first round to see the rankings.",122,300,30,1500,SOFT)
	var lines = []
	var marks = {}
	for i in mini(11,rows.size()-page*11):
		var p = rows[i+page*11]
		if p.id==10: marks[i] = LIME
		lines.append([i+page*11+1,a.home.index_of(a,p.club),p.name,c.CLUBS[p.club],p.apps,p.assists,p.goals])
	if not lines.is_empty():
		a.table(112,268,1696,[{"title":"#","w":80,"align":1,"tone":SOFT},{"kind":"crest","w":64},{"title":"PLAYER","w":580},{"title":"CLUB","w":470,"tone":SOFT},{"title":"APPS","w":160,"align":1},{"title":"ASSISTS","w":170,"align":1},{"title":"GOALS","w":172,"align":1,"display":true}],lines,54,marks)
	a.button("Academy",930,show.bind(a),94,330,72)
	if page>0: a.button("Previous",930,leaders.bind(a,page-1),1138,330,72)
	if (page+1)*11<rows.size(): a.button("Next",930,leaders.bind(a,page+1),1486,340,72)

func graduates(a,index=0):
	var c = a.career
	var r = Academy.record(c)
	var rows = Graduates.report(c,r)
	_open(a,"GRADUATES")
	if rows.is_empty():
		a.panel(94,214,1732,698)
		a.paint(94,214,1732,698,func(s):
			Style.icon(s,"cap",Vector2(866,250),150,Color(SOFT,.55))
			Style.text(s,"FIRST CLASS AT THE END OF THE SEASON",Rect2(40,360,1652,60),52,WHITE,true,Style.CENTRE)
			Style.text(s,"Clubs take on 17-year-olds with five appearances when a place opens up.",Rect2(40,422,1652,40),28,SOFT,false,Style.CENTRE))
		a.button("Academy" if Academy.active(c) else "Career hub",930,show.bind(a) if Academy.active(c) else a.hub,94,330,72)
		return
	index = clampi(index,0,rows.size()-1)
	var p = rows[index]
	var origin = c.Universe.ids.find(r.get("origin",c.competition_key))
	var team = c.Universe.groups[origin].find(p.club)
	a.panel(94,214,520,698,"Class of %d"%(2026+p.year))
	a.paint(94,274,520,630,func(s):
		if team>=0: a.home.paint_crest(s,a.home.index_of(a,team,origin),Rect2(170,4,180,192))
		Style.text(s,p.name.to_upper(),Rect2(20,214,480,54),46,WHITE,true,Style.CENTRE)
		Style.text(s,"%s   •   %s"%[p.position,p.club],Rect2(20,268,480,36),27,SOFT,false,Style.CENTRE)
		for i in 3:
			Style.text(s,[p.apps,p.goals,p.assists][i],Rect2(20+i*160,330,160,60),54,LIME,true,Style.CENTRE)
			Style.text(s,["U18 apps","U18 goals","U18 assists"][i],Rect2(20+i*160,390,160,30),22,SOFT,false,Style.CENTRE)
		Style.text(s,"Overall %d → %d"%[p.rating,p.overall] if p.overall else "Left the division",Rect2(20,460,480,50),38,WHITE,true,Style.CENTRE)
		Style.text(s,p.debut,Rect2(20,520,480,40),25,LIME,false,Style.CENTRE))
	a.panel(632,214,1194,698,"Senior careers","Goals and assists in the league")
	var start = index/9*9
	for n in mini(9,rows.size()-start):
		var row = rows[start+n]
		var b = a.row(row.name,650,274+n*70,1158,64,graduates.bind(a,start+n),func(s,ink,active):
			var quiet = ink if active else SOFT
			Style.text(s,row.name,Rect2(24,0,380,64),30,ink)
			Style.text(s,row.current,Rect2(420,0,380,64),26,quiet)
			for j in 3:
				Style.text(s,[row.senior,row.scored,row.created][j],Rect2(810+j*112,0,70,64),32,ink,true,Style.RIGHT)
				Style.text(s,["apps","G","A"][j],Rect2(884+j*112,0,44,64),21,quiet))
		b.chosen = start+n==index
		if start+n==index: b.grab_focus()
	a.button("Academy" if Academy.active(c) else "Career hub",930,show.bind(a) if Academy.active(c) else a.hub,94,330,72)
	if start>0: a.button("Previous",930,graduates.bind(a,start-9),1138,330,72)
	if start+9<rows.size(): a.button("Next",930,graduates.bind(a,start+9),1486,340,72)
