extends RefCounted
## The book of the season: marks of every match as a line, the figures next to those of last
## year, the verdict at the end, and what the summer is used for.

const Style = preload("res://ui/style.gd")
const Book = preload("res://career/chronicle.gd")
static var LIME: Color:
	get: return Style.LIME
const WHITE = Style.WHITE
const SOFT = Style.SOFT
var sheet := false	# the figures of all competitions are open
var later := ""	# the review that was put off
const SIDE := 74.0	# room for the scale next to the line

func open(a) -> void:
	var c = a.career
	if not Book.active(c):
		a.hub()
		return
	var b := Book.of(c)
	var over := Book.due(c)
	var rows: Array = b.review.line if over else b.rows
	var s: Dictionary = b.review if over else Book.sum_of(rows)
	var last := Book.before(c)
	var p: Dictionary = c.squad()[9]
	sheet = false
	a.clear("season")
	a.header("%s    /    Season %d"%["Season review" if over else "Your season",s.season if over else c.season])
	a.stand(a.club_kit(),94,214,430,698,.09,p)
	a.paint(94,214,430,698,func(ink): _card(ink,c,p,s,over))
	_figures(a,c,p,s,last,b,over)
	_line(a,rows,s.average)
	a.first = null
	if over: _plans(a,c)
	else: _past(a,b)
	if not over:
		var back = a.button("Career hub",930,a.hub.bind("Results"),94,330,72)
		a.button("Goals and assists" if not c.Keeper.is_keeper(p) else "All figures",930,totals.bind(a),442,330,72).mark = "ball"
		if b.past.size(): a.button("All seasons",930,every.bind(a),790,330,72).mark = "calendar"
		if a.first == null: a.first = back
	a.first.grab_focus()

## Back puts the decision off. It can be made later from the results, until the next review.
func back(a) -> void:
	if not Book.due(a.career):
		a.hub("Central" if sheet else "Results")
		return
	later = _key(a.career)
	a.hub()

static func _key(c) -> String: return "%s %d %d"%[c.slot,c.squad()[9].id,Book.of(c).review.season]

## Whether the page opens by itself.
func due(c) -> bool: return Book.due(c) and later != _key(c)

func _card(s, c, p: Dictionary, sum: Dictionary, over: bool) -> void:
	Style.fade(s,Rect2(2,430,426,266),Style.blue("04102a00"),Style.blue("04102af2"),true)
	if over and sum.grade != "": Style.text(s,sum.grade,Rect2(22,12,220,140),138,LIME,true)
	Style.text(s,p.name.to_upper(),Rect2(26,536,380,46),40,WHITE,true)
	var place: String = "%s   •   %s"%[sum.club,ordinal(sum.rank) if sum.rank > 0 else "Academy" if sum.young else ""] if over else "%s   •   Age %d"%[p.position,p.age]
	Style.text(s,place.trim_suffix("   •   "),Rect2(27,582,380,30),25,SOFT)
	Style.prose(s,sum.words if over else "The review opens after the last round.",Rect2(27,616,380,70),26,WHITE,2)

static func ordinal(n: int) -> String:
	return str(n)+("th" if n%100 in [11,12,13] else {1:"st",2:"nd",3:"rd"}.get(n%10,"th"))

func _figures(a, c, p: Dictionary, s: Dictionary, last: Dictionary, b: Dictionary, over: bool) -> void:
	var goalie: bool = c.Keeper.is_keeper(p)
	var start: float = s.start if over else b.start
	var now: float = s.end if over else c.skill
	var list := [["MATCHES","apps",0],["CLEAN SHEETS" if goalie else "GOALS","clean" if goalie else "goals",0],["SAVES" if goalie else "ASSISTS","saves" if goalie else "assists",0],["AVERAGE","average",2],["TROPHIES","prizes",0]]
	if not over: list[4] = ["WINS","wins",0]
	a.paint(542,214,1284,150,func(ink):
		for i in 6:
			var box := Rect2(i*216,0,204,150)
			Style.panel(ink,box)
			var x := box.position.x+20
			if i == 5:
				Style.text(ink,"OVERALL",Rect2(x,12,170,28),22,SOFT)
				Style.text(ink,"%.1f"%now,Rect2(x,36,170,66),58,WHITE,true)
				Style.text(ink,"%+.1f this season"%(now-start),Rect2(x,106,176,30),22,SOFT)
				continue
			var f: Array = list[i]
			Style.text(ink,f[0],Rect2(x,12,176,28),22,SOFT)
			Style.text(ink,("%."+str(f[2])+"f")%s[f[1]],Rect2(x,36,170,66),58,WHITE,true)
			# A season that still runs is only compared with itself.
			if last.is_empty() or not over: continue
			var gap: float = s[f[1]]-last[f[1]]
			Style.text(ink,"Same as last year" if absf(gap) < .005 else ("%+."+str(f[2])+"f on last year")%gap,Rect2(x,106,182,30),21,SOFT))

## One line for the marks. The match under the pointer, or the best one, is told in words.
func _line(a, rows: Array, average: float) -> void:
	a.panel(542,376,1284,324,"Mark in every match")
	if rows.is_empty():
		a.home.type(a,"Your first match of the season starts the line.",572,470,29,1200,SOFT)
		return
	var best: int = Book.sum_of(rows).best
	var plot = a.paint(542,436,1284,260,func(s):
		var area := Rect2(SIDE,12,1284-SIDE-150,186)
		var low: float = minf(5.0,floorf(rows.reduce(func(m,r): return minf(m,r.rating),10.0)))
		var at := func(i: int) -> Vector2: return Vector2(area.position.x+area.size.x*(float(i)/maxi(1,rows.size()-1) if rows.size() > 1 else .5),area.end.y-area.size.y*(rows[i].rating-low)/(10.0-low))
		for mark in range(int(low),11):
			if (10-mark)%2 == 1: continue
			var y: float = area.end.y-area.size.y*(mark-low)/(10.0-low)
			s.draw_line(Vector2(area.position.x,y),Vector2(area.end.x,y),Color("ffffff1c"),1.0)
			Style.text(s,mark,Rect2(10,y-15,48,30),21,SOFT,false,Style.RIGHT)
		var mean: float = area.end.y-area.size.y*(average-low)/(10.0-low)
		s.draw_dashed_line(Vector2(area.position.x,mean),Vector2(area.end.x,mean),Color("ffffff8c"),2.0,8.0)
		Style.text(s,"Average %.1f"%average,Rect2(area.end.x+14,mean-15,134,30),21,SOFT)
		var points := PackedVector2Array()
		for i in rows.size(): points.append(at.call(i))
		if points.size() > 1: s.draw_polyline(points,LIME,2.5,true)
		var shown: int = best
		var mouse: Vector2 = s.get_local_mouse_position()
		if Rect2(area.position.x-12,0,area.size.x+24,250).has_point(mouse):
			for i in points.size(): if absf(points[i].x-mouse.x) < absf(points[shown].x-mouse.x): shown = i
		for i in points.size():
			if i != shown and points.size() > 45: continue
			s.draw_circle(points[i],8.0 if i == shown else 5.0,Style.NAVY)
			s.draw_circle(points[i],6.0 if i == shown else 3.6,WHITE if i == shown else LIME)
		s.draw_line(Vector2(points[shown].x,area.position.y),Vector2(points[shown].x,area.end.y),Color("ffffff40"),1.0)
		Style.text(s,("Best:   " if shown == best else "")+told(rows[shown]),Rect2(SIDE,212,1180,38),27,WHITE))
	plot.mouse_filter = Control.MOUSE_FILTER_STOP
	plot.gui_input.connect(func(_e): plot.queue_redraw())
	plot.mouse_exited.connect(plot.queue_redraw)

static func told(r: Dictionary) -> String:
	var out := "Week %d,  %s   •   %d–%d against %s   •   %.1f"%[r.week,Book.KINDS[r.kind].to_lower(),r.gf,r.ga,r.other,r.rating]
	for f in [["goals","goal"],["assists","assist"],["saves","save"]]: if r[f[0]] > 0: out += "   •   %d %s%s"%[r[f[0]],f[1],"" if r[f[0]] == 1 else "s"]
	return out

func _plans(a, c) -> void:
	var got: int = Book.of(c).review.points
	a.home.type(a,"YOUR SUMMER"+("      +%d ability point%s for this season"%[got,"" if got == 1 else "s"] if got > 0 else ""),544,708,30,1270,WHITE,true)
	var ids: Array = Book.PLANS.keys()
	for i in ids.size():
		var plan: Array = Book.PLANS[ids[i]]
		var words: String = plan[2]
		if ids[i] == "work": words = "+2 %s and +2 %s, and a little overall. You start with fitness 86."%Book.weakest(c).map(func(k): return c.Keeper.label(c.squad()[9],k).to_lower())
		var b = a.home.tile(a,542+i*432,754,420,194,_take.bind(a,ids[i]))
		b.content = func(s,ink,active):
			Style.icon(s,plan[1],Vector2(54,50),50,ink if active else LIME)
			Style.text(s,plan[0].to_upper(),Rect2(96,24,312,52),33,ink,true)
			Style.prose(s,words,Rect2(26,92,372,94),25,ink if active else SOFT,3)
		b.accessibility_name = plan[0]+". "+words
		if i == 0: a.first = b

func _take(a, id: String) -> void:
	Book.finish(a.career,id)
	a.hub()

func _past(a, b: Dictionary) -> void:
	a.panel(542,712,1284,200,"Last season" if b.past.size() else "How the season is judged")
	a.paint(542,772,1284,136,func(s):
		if b.past.is_empty():
			Style.prose(s,"Your average mark counts most. Goals and assists for your position, trophies and the season target come on top. Good seasons bring up to four ability points.",Rect2(28,4,1228,110),28,SOFT,3)
			return
		var r: Dictionary = b.past[0]
		Style.text(s,r.grade if r.grade != "" else "–",Rect2(28,0,130,110),104,LIME,true)
		Style.text(s,_sum(r),Rect2(176,8,1080,44),31,WHITE)
		if not r.top.is_empty(): Style.text(s,"Best:   "+told(r.top),Rect2(176,58,1080,40),26,SOFT))

func _sum(r: Dictionary) -> String:
	return "%s   •   %d matches   •   %d G   •   %d A   •   average %.2f   •   overall %.1f to %.1f"%[r.club,r.apps,r.goals,r.assists,r.average,r.start,r.end]

## All seasons in the book, the newest first.
func every(a, page := 0) -> void:
	var past: Array = Book.of(a.career).past
	a.clear("season")
	a.header("Your seasons    /    %d in the book"%past.size())
	a.panel(94,214,1732,698,"Season by season")
	var part: Array = past.slice(page*9,page*9+9)
	a.paint(94,276,1732,630,func(s):
		for i in part.size():
			var r: Dictionary = part[i]
			var y := 4+i*68
			if i%2 == 0: s.draw_rect(Rect2(16,y,1700,66),Color("ffffff0c"))
			Style.text(s,r.season,Rect2(28,y,60,66),30,SOFT,true,Style.CENTRE)
			Style.text(s,r.grade if r.grade != "" else "–",Rect2(104,y,90,66),44,LIME,true,Style.CENTRE)
			Style.text(s,_sum(r)+("   •   %s"%ordinal(r.rank) if r.rank > 0 else ""),Rect2(220,y,1230,66),28,WHITE)
			Style.text(s,Book.PLANS[r.plan][0] if r.plan != "" else "",Rect2(1460,y,250,66),24,SOFT,false,Style.RIGHT))
	var go = a.button("Your season",930,open.bind(a),94,330,72)
	if past.size() > 9: a.button("Older" if (page+1)*9 < past.size() else "Newest",930,every.bind(a,page+1 if (page+1)*9 < past.size() else 0),442,330,72)
	a.first = go
	go.grab_focus()

## Every competition on its own and all of them together, for the season or the whole career.
func totals(a, ever := false) -> void:
	var c = a.career
	if not Book.active(c):
		a.hub()
		return
	var span: int = c.Tally.EVER if ever else c.season
	var rows: Array = c.Tally.rows(c,span)
	var sum: Dictionary = c.Tally.total(c,span)
	var goalie: bool = c.Keeper.mine(c)
	sheet = true
	a.clear("season")
	a.header("%s    /    %s, all competitions"%["Your figures" if goalie else "Goals and assists","Whole career" if ever else "Season %d"%c.season])
	var two: Array = c.Keeper.two(c.squad()[9],sum)
	var big := [["MATCHES",str(sum.apps)],[two[0][0].to_upper(),str(two[0][3])],[two[1][0].to_upper(),str(two[1][3])],
		["SAVES A MATCH","%.1f"%(float(sum.saves)/maxi(1,sum.apps))] if goalie else ["GOALS + ASSISTS",str(sum.goals+sum.assists)]]
	a.paint(94,214,1732,170,func(s):
		for i in 4:
			Style.panel(s,Rect2(i*436,0,424,170))
			Style.text(s,big[i][0],Rect2(i*436+28,16,370,34),27,SOFT)
			Style.text(s,big[i][1],Rect2(i*436+28,48,370,110),100,LIME if i in [1,2] else WHITE,true))
	a.panel(94,396,1732,516,"By competition")
	if rows.is_empty(): a.home.type(a,"Your first match fills this page.",122,490,30,1200,SOFT)
	var shown: Array = rows.slice(0,8)
	if rows.size() > 8:
		# The smaller ones share the last line, so that the sum stays right.
		shown = rows.slice(0,7)
		var rest := {"name":"%d more"%(rows.size()-7),"kind":"cup"}
		for f in c.Tally.FIELDS: rest[f] = rows.slice(7).reduce(func(n,r): return n+r[f],0)
		shown.append(rest)
	a.paint(94,456,1732,450,func(s):
		var heads := ["MATCHES",two[0][1],two[1][1],"A MATCH" if goalie else "G + A","" if goalie else "A MATCH"]
		for i in 5: Style.text(s,heads[i],Rect2(740+i*192,0,170,34),23,SOFT,false,Style.RIGHT)
		for i in shown.size():
			var r: Dictionary = shown[i]
			var y := 38+i*50
			if i%2 == 0: s.draw_rect(Rect2(16,y,1700,49),Color("ffffff0c"))
			Style.icon(s,{"league":"ball","cup":"trophy","nation":"globe"}.get(r.kind,"star"),Vector2(52,y+25),28,LIME)
			Style.text(s,r.name,Rect2(88,y,640,49),29,WHITE)
			var f: Array = c.Keeper.two(c.squad()[9],r)
			# An old season of the league does not know its matches.
			var known: bool = r.apps > 0
			var cells := [str(r.apps) if known else "–",str(f[0][3]),str(f[1][3]),"%.1f"%(float(r.saves)/r.apps) if goalie and known else "–" if goalie else str(r.goals+r.assists),"" if goalie else "%.2f"%(float(r.goals+r.assists)/r.apps) if known else "–"]
			for j in 5: Style.text(s,cells[j],Rect2(740+j*192,y,170,49),31,WHITE,true,Style.RIGHT))
	var back = a.button("Career hub",930,a.hub,94,330,72)
	var other = a.button("This season" if ever else "Whole career",930,totals.bind(a,not ever),442,330,72)
	other.strong = true
	a.button("Your season",930,open.bind(a),790,330,72).mark = "chart"
	a.first = other
	other.grab_focus()
	back.accessibility_name = "Career hub"
