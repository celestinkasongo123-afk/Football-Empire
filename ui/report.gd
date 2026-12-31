extends RefCounted
## Player ratings, match timeline and starting line-ups.

const Style = preload("res://ui/style.gd")
static var LIME: Color:
	get: return Style.LIME
const WHITE = Style.WHITE
const SOFT = Style.SOFT

func player(a,i):
	if a.game.lineup.size()==22:
		return a.game.lineup[i].name
	return "Player %02d"%(i%11+1)

func _tabs(a,open):
	# In Player Career your own match comes first. `open` counts from the home side, -1 is yours.
	var items = [[a.home_name.to_upper(),430,panel.bind(a,0)],[a.rival.to_upper(),430,panel.bind(a,1)],["TIMELINE",260,timeline.bind(a)]]
	if a.game.mode=="player":
		items.push_front(["MY MATCH",260,mine.bind(a)])
		open += 1
	var tabs = a.home.nav(a,items,items[open][0])
	a.first = tabs[open]
	tabs[open].grab_focus()

## What the rating is made of, the largest first.
const HINTS = {"ST":"Strikers live from goals. Shots on target, headers and the last pass help.","LW":"Wingers earn it with goals, assists, crosses and dribbles.","RW":"Wingers earn it with goals, assists, crosses and dribbles.",
	"AM":"Playmakers earn it with chances, through balls and passes into the box, with or without an assist.","CM":"Midfielders earn it with passes forward, long passes, chances and tackles.",
	"DM":"Holding midfielders earn it with tackles, interceptions and passes that get the game going.","LB":"Full-backs earn it with crosses, duels and clean sheets.","RB":"Full-backs earn it with crosses, duels and clean sheets.",
	"CB":"Centre-backs earn it with duels, headers, long passes and clean sheets.","GK":"Goalkeepers earn it with saves, claimed crosses and clean sheets."}

func mine(a):
	var g = a.game
	a.clear("report")
	a.home.base(a,true)
	_tabs(a,-1)
	g.performance(g.STAR)
	var row = g.stats[g.STAR]
	var place = g.Marks.place(g.slot_for(g.STAR))
	var parts = g.Marks.parts(row,place,g.away,g.minute)
	if g.STAR==0:
		parts = [["Saves",row.saves,minf(2.7,row.saves*.13+row.worth*.80+row.claims*.05+row.punches*.05+row.smothers*.12)],["Clean sheet" if g.away==0 else "Goals conceded",maxi(1,g.away),.55*clampf((g.minute-30.0)/60.0,0,1) if g.away==0 else -g.away*.24],["Balls dropped",row.fumbles,-row.fumbles*.2]]+parts
		parts = parts.filter(func(p): return absf(p[2])>=.005)
	parts = parts.slice(0,11)
	a.panel(94,214,520,734,"")
	var kit = g.kits[0]
	var card = a.paint(94,214,520,734,func(s):
		Style.fade(s,Rect2(2,2,516,330),Color(Style.vivid(kit.shirt),.10),Color(Style.vivid(kit.shirt),.50))
		if g.lineup.size()==22: a.Face.paint(s,Rect2(216,30,300,300),a.faces,g.lineup[g.STAR],kit)
		Style.text(s,"%.1f"%row.rating,Rect2(28,40,230,130),136,Style.score(row.rating),true)
		Style.text(s,"MATCH RATING",Rect2(34,166,240,30),24,SOFT)
		Style.text(s,player(a,g.STAR).to_upper(),Rect2(28,350,470,56),48,WHITE,true)
		Style.text(s,"%s   •   %d minutes"%[a.career.Roles.words(place).capitalize(),row.minutes],Rect2(30,404,470,34),26,SOFT)
		Style.prose(s,HINTS.get(place,""),Rect2(30,462,460,150),28,WHITE,4)
		if row.moves>0 or row.fooled>0:
			var done = ["%d skill move%s"%[row.moves,"" if row.moves==1 else "s"]]
			if row.fooled>0: done.append("%d fooled"%row.fooled)
			if row.megs>0: done.append("%d nutmeg%s"%[row.megs,"" if row.megs==1 else "s"])
			Style.text(s,"   •   ".join(done),Rect2(30,600,470,32),25,LIME)
		Style.text(s,"A match begins at %.1f."%(g.Marks.ROLES[place][6]),Rect2(30,640,460,32),25,SOFT)
		Style.text(s,"Everything on the right was added or taken away.",Rect2(30,672,470,32),25,SOFT))
	a.follow_faces(card)
	a.panel(634,214,1192,734,"What made your rating")
	a.paint(634,274,1192,664,func(s):
		if parts.is_empty(): Style.text(s,"You have not had the ball yet.",Rect2(30,20,1100,50),30,SOFT)
		var top = .4
		for p in parts: top = maxf(top,absf(p[2]))
		for i in parts.size():
			var p = parts[i]
			var y = 2+i*59
			var good = p[2]>0
			if i%2==0: s.draw_rect(Rect2(14,y,1164,57),Color("ffffff0c"))
			Style.text(s,p[0],Rect2(34,y,440,57),30,WHITE)
			Style.text(s,p[1] if p[1]>0 else "",Rect2(470,y,80,57),32,SOFT,true,Style.CENTRE)
			var wide = 440.0*absf(p[2])/top
			Style.slab(s,Rect2(580,y+18,maxf(8,wide),21),LIME if good else Style.CORAL,(LIME if good else Style.CORAL).darkened(.15),0,8)
			Style.text(s,"%+.1f"%p[2] if absf(p[2])>=.05 else ("+0.0" if good else "–0.0"),Rect2(1040,y,120,57),34,LIME if good else Style.CORAL,true,Style.RIGHT))
	a.home.footer(a,"",false,[["A","Select"],["LB+RB","Switch tab"],["B","Back"]])

func panel(a,side=0):
	var g = a.game
	a.clear("report")
	a.home.base(a,true)
	_tabs(a,side)
	var kit = g.kits[side]
	var full = g.lineup.size()==22
	var rows = []
	var marks = {}
	var cards = {}
	var list = []	# places, and before each one who had it earlier
	for n in 11:
		g.performance(side*11+n)
		if g.stats[side*11+n].has("replaced") and g.stats[side*11+n].replaced.has("profile"): list.append([side*11+n,true])
		list.append([side*11+n,false])
	for n in list.size():
		var i = list[n][0]
		var off = list[n][1]
		var row = g.stats[i].replaced if off else g.stats[i]
		var accuracy = "%d%%"%roundi(100.0*row.completed/row.passes) if row.passes else "–"
		var face = row.profile if off else g.lineup[i] if full else null
		var name = face.name if off else player(a,i)
		if off: name += "   off %d′"%g.stats[i].get("on",row.minutes)
		elif g.stats[i].has("on"): name += "   on %d′"%g.stats[i].on
		rows.append([int(face.get("shirt",face.number)) if off else a.matchday.shirt_number(g,i),face,name,face.position if full else "",row.goals,row.assists,row.saves if i%11==0 else "",row.shots,row.on_target,accuracy,row.tackles,row.interceptions,"%.2f"%row.xg,"%.2f"%row.xa,"%.1f"%(row.distance/1000.0),row.rating])
		if g.controlled==i and not off: marks[n] = LIME
		if row.yellows or row.reds: cards[n] = Color("ff4c40") if row.reds else Color("ffd21f")
	var columns = [{"title":"#","w":58,"align":1,"tone":SOFT},{"kind":"face","w":70},{"title":"PLAYER","w":376},{"title":"ROLE","w":84,"align":1,"tone":LIME}]
	for item in [["GOALS",92],["ASSISTS",98],["SAVES",76],["SHOTS",92],["ON",74],["PASS",96],["TACKLES",104],["INT",76],["xG",92],["xA",92],["KM",84]]:
		columns.append({"title":item[0],"w":item[1],"align":1})
	columns.append({"title":"RATING","w":134,"align":1,"kind":"score"})
	a.panel(94,214,1732,734,a.home_name+"  %d – %d  "%[g.home,g.away]+a.rival,a.matchday.competition(a).capitalize())
	var high = mini(57,640/rows.size())	# more rows when there were changes
	var grid = a.table(110,266,1698,columns,rows,high,marks)
	grid.kit = kit
	a.paint(110,304,640,640,func(s):
		for n in cards: s.draw_rect(Rect2(588,n*high+high*.25,17,mini(25,high-20)),cards[n]))
	a.home.footer(a,"",false,[["A","Select"],["LB+RB","Switch tab"],["B","Back"]])

const EVENTS = {"goal":["Goal","ball"],"own_goal":["Own goal","ball"],"yellow":["Yellow card",""],"red":["Red card",""],"injury":["Injury","heart"],"substitution":["Substitution","swap"]}

func timeline(a,end=-1):
	a.clear("report")
	a.home.base(a,true)
	_tabs(a,2)
	var g = a.game
	var events = g.incidents
	if end<0: end=events.size()
	a.panel(94,214,1732,734,"Match timeline","%s  %d – %d  %s"%[a.home_name,g.home,g.away,a.rival])
	if end==0:
		a.paint(94,274,1732,600,func(s):
			Style.icon(s,"clock",Vector2(866,210),130,Color(SOFT,.55))
			Style.text(s,"NOTHING TO REPORT YET",Rect2(40,300,1652,60),48,WHITE,true,Style.CENTRE)
			Style.text(s,"Goals, cards and substitutions appear here.",Rect2(40,360,1652,40),28,SOFT,false,Style.CENTRE))
	a.paint(94,274,1732,660,func(s):
		var shown = mini(9,end)
		if shown: s.draw_rect(Rect2(864,6,4,shown*70),Color(Style.LINE,.45))
		for j in shown:
			var item = events[end-j-1]
			var side = item.player/11
			if item.kind=="own_goal": side = 1-side
			var y = j*70
			Style.slab(s,Rect2(812,y+10,108,46),Style.HOT,Style.WARM,0,46*Style.SLANT)
			var when = item.get("label",str(item.minute))
			Style.text(s,"%s′"%when,Rect2(812,y+10,108,46),34 if when.length()<4 else 29,Style.NAVY,true,Style.CENTRE)
			var kind = EVENTS.get(item.kind,[item.kind.capitalize(),"star"])
			var at = 740 if side==0 else 992
			if item.kind in ["yellow","red"]:
				s.draw_rect(Rect2(at-11,y+16,22,33),Color("ff4c40") if item.kind=="red" else Color("ffd21f"))
			else: Style.icon(s,kind[1],Vector2(at,y+33),36,LIME if item.kind=="goal" else WHITE)
			var box = Rect2(60 if side==0 else 1036,y,640,66)
			var where = Style.RIGHT if side==0 else Style.LEFT
			Style.text(s,item.get("name",player(a,item.player)),Rect2(box.position.x,y+4,640,36),31,WHITE,false,where)
			Style.text(s,kind[0],Rect2(box.position.x,y+36,640,26),22,SOFT,false,where))
	if end>9:
		a.button("Earlier events",870,timeline.bind(a,end-9),1400,404,62)
	a.home.footer(a,"",false,[["A","Select"],["LB+RB","Switch tab"],["B","Back"]])

func lineups(a):
	a.clear("lineups")
	a.header("Line-ups    /    "+a.home_name+" v "+a.rival,"Back")
	var g = a.game
	for side in 2:
		var x = 94+874*side
		var kit = g.kits[side]
		var tone = Style.vivid(kit.shirt)
		var team = []
		var total = 0
		for n in 11:
			var i = n+side*11
			var p = g.lineup[i]
			if i==9 and g.stats[i].has("outgoing"): p = g.stats[i].replaced.profile
			team.append(p)
			total += p.rating
		a.panel(x,214,858,698)
		var sheet = a.paint(x,214,858,698,func(s):
			Style.fade(s,Rect2(2,2,854,74),Color(tone,.62),Color(tone,.08))
			a.matchday.emblem(a,s,side,Rect2(20,8,58,62))
			Style.text(s,[a.home_name,a.rival][side].to_upper(),Rect2(94,4,540,70),46,WHITE,true)
			Style.text(s,"AVERAGE",Rect2(620,4,130,70),22,SOFT,false,Style.RIGHT)
			Style.rating(s,Rect2(764,20,72,40),roundi(total/11.0),Color.TRANSPARENT,32)
			for n in 11:
				var p = team[n]
				var y = 82+n*55
				if side==0 and g.controlled==n:
					Style.fade(s,Rect2(14,y,830,52),Color(LIME,.36),Color(LIME,.06))
				elif n%2==0: s.draw_rect(Rect2(14,y,830,52),Color("ffffff0c"))
				Style.text(s,p.get("shirt",p.number),Rect2(22,y,50,52),30,SOFT,true,Style.CENTRE)
				a.Face.paint(s,Rect2(80,y,52,52),a.faces,p,kit)
				Style.text(s,p.position,Rect2(148,y,54,52),25,LIME)
				Style.text(s,p.name,Rect2(214,y,430,52),29,WHITE)
				a.home.Flag.paint(s,Rect2(686,y+12,44,28),p.get("nation",""))
				Style.rating(s,Rect2(768,y+8,66,36),p.rating,Color.TRANSPARENT,28))
		a.follow_faces(sheet)
	a.button("Back to matchday",930,a.preview_match,94,420,72)
