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
	var items = [[a.home_name.to_upper(),430,panel.bind(a,0)],[a.rival.to_upper(),430,panel.bind(a,1)],["TIMELINE",260,timeline.bind(a)]]
	var tabs = a.home.nav(a,items,items[open][0])
	a.first = tabs[open]
	tabs[open].grab_focus()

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
			Style.text(s,"%d′"%item.minute,Rect2(812,y+10,108,46),34,Style.NAVY,true,Style.CENTRE)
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
