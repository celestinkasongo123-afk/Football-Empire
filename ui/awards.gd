extends RefCounted
## Awards of a career: the race for the great prize, the nights so far, players of
## the month and the real marks that are still to be broken.

const Style = preload("res://ui/style.gd")
const Flag = preload("res://ui/flag.gd")
const History = preload("res://ui/legacy.gd")
const Awards = preload("res://career/awards.gd")
const Gala = preload("res://ui/gala.gd")
const TABS = ["Race","Gala","Months","Records"]
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const GOLD = Style.GOLD
static var LIME: Color:
	get: return Style.LIME
var app
var standing := []	# the race, worked out once for each round
var stamp := []

func show(a, tab := "Race", season := 0) -> void:
	app = a
	var c = a.career
	a.clear("awards")
	a.home.base(a,true)
	a.home.footer(a,"",false,a.home.SUBTABS,1022)
	var strip = a.home.nav(a,TABS.map(func(t): return [t.to_upper(),230,show.bind(a,t)]),tab.to_upper())
	a.first = strip[TABS.find(tab)]
	a.first.grab_focus()
	match tab:
		"Race": _race(a,c)
		"Gala": _gala(a,c,season)
		"Months": _months(a,c)
		"Records": _records(a,c)
	a.button("Career hub",930,a.hub,94,330,72)
	if Awards.tonight(c) and c.mode=="player":
		var go = a.button("The gala is tonight",930,a.gala_ui.open.bind(a),1306,520,72)
		go.strong = true
		a.first = go
		go.grab_focus()

func _face(s, row: Dictionary, area: Rect2) -> void:
	var who: Dictionary = app.Newsroom.person(app.career,row.id)
	if not who.is_empty(): app.Face.paint(s,area,app.faces,who,app.news_ui.Pictures.colours(app,row.club).kit)

# ---- this season ----

func _race(a, c):
	var now := [c.get_instance_id(),c.season,c.week,c.club_id]
	if stamp!=now:
		stamp = now
		standing = Awards.race(c,60)
	var rows: Array = standing
	var mine = rows.find_custom(func(r): return r.id==10) if c.mode=="player" else -1
	a.panel(94,214,1130,698,Awards.BALL+" race","If the season ended today",GOLD)
	if rows.is_empty(): a.home.type(a,"The race begins with the first matches.",130,540,30,1060,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
	var shown = range(mini(10,rows.size()))
	if mine>=10: shown[9] = mine
	var top: float = rows[0].score if rows.size() else 1.0
	var card = a.paint(94,272,1130,636,func(s):
		for n in shown.size():
			var i: int = shown[n]
			var r: Dictionary = rows[i]
			var y = 4+n*62
			var own = i==mine
			if own: Style.fade(s,Rect2(14,y,1102,58),Color(LIME,.36),Color(LIME,.06))
			elif n%2==0: s.draw_rect(Rect2(14,y,1102,58),Color("ffffff0b"))
			Style.text(s,i+1,Rect2(18,y,66,58),36,LIME if own else GOLD if i<3 else SOFT,true,Style.CENTRE)
			_face(s,r,Rect2(92,y+1,56,56))
			Style.text(s,r.name,Rect2(162,y+3,300,32),27,LIME if own else WHITE)
			Style.text(s,r.club,Rect2(162,y+32,300,22),18,SOFT)
			Flag.paint(s,Rect2(476,y+17,36,24),r.nation)
			Style.text(s,r.position,Rect2(524,y,56,58),23,SOFT,false,Style.CENTRE)
			for fact in [[r.goals,596,"G"],[r.assists,664,"A"]]:
				Style.text(s,fact[0],Rect2(fact[1],y+2,60,36),28,WHITE,true,Style.CENTRE)
				Style.text(s,fact[2],Rect2(fact[1],y+36,60,18),15,Style.MUTE,false,Style.CENTRE)
			Style.rating(s,Rect2(738,y+12,70,34),"%.1f"%r.rating,Style.score(r.rating),25)
			Style.meter(s,Rect2(832,y+23,264,12),clampf((r.score-rows[mini(29,rows.size()-1)].score+4.0)/(top-rows[mini(29,rows.size()-1)].score+4.0),.03,1),LIME if own else GOLD))
	a.follow_faces(card)
	a.panel(1242,214,584,336,"Golden Shoe","Goals times league")
	var shoe = Awards.boots(c)
	a.paint(1242,272,584,274,func(s):
		if shoe.is_empty(): Style.text(s,"No goals yet.",Rect2(30,100,520,40),26,SOFT,false,Style.CENTRE)
		for i in mini(5,shoe.size()):
			var r = shoe[i]
			var y = 2+i*53
			var own = r.id==10 and c.mode=="player"
			if own: Style.fade(s,Rect2(12,y,560,50),Color(LIME,.34),Color(LIME,.05))
			elif i%2==0: s.draw_rect(Rect2(12,y,560,50),Color("ffffff0b"))
			Style.text(s,i+1,Rect2(16,y,50,50),29,SOFT,true,Style.CENTRE)
			Style.text(s,r.name,Rect2(76,y+2,300,28),24,LIME if own else WHITE)
			Style.text(s,r.club,Rect2(76,y+27,300,20),16,SOFT)
			Style.text(s,"%d goals"%r.goals,Rect2(370,y,100,50),22,SOFT,false,Style.RIGHT)
			Style.text(s,str(snappedf(r.points,.5)).trim_suffix(".0"),Rect2(478,y,80,50),30,GOLD,true,Style.RIGHT))
	a.panel(1242,568,584,344,"The way to the ball")
	var night = Awards.gala_week(c)
	a.paint(1242,626,584,286,func(s):
		var place = "%s of the world"%a.home.ordinal(mine+1).to_lower().capitalize() if mine>=0 else "Not among the first 60"
		if c.mode=="player":
			Style.text(s,"%s"%(mine+1) if mine>=0 else "–",Rect2(28,2,170,100),96,LIME if mine>=0 and mine<30 else SOFT,true)
			Style.text(s,place.to_upper(),Rect2(206,14,350,44),36,WHITE,true)
			Style.text(s,"The first 30 are nominated" if mine<0 or mine>=30 else "Good enough for a nomination",Rect2(208,58,350,32),23,SOFT)
		Style.prose(s,"Goals, assists and ratings count, more in strong leagues. Titles, the Champions League and tournaments of the summer decide close races. The night for this season is in round %d of the next."%night,Rect2(28,116,528,160),24,SOFT,6))

# ---- the nights so far ----

func _gala(a, c, season: int):
	var all: Dictionary = c.legacy.get("gala",{})
	var years = all.keys().filter(func(s): return not all[s].open)
	years.sort()
	if years.is_empty():
		a.panel(94,214,1732,698)
		a.paint(94,214,1732,698,func(s):
			History.trophy(s,Vector2(866,230),1.2)
			Style.text(s,"THE FIRST GALA IS STILL TO COME",Rect2(60,400,1612,70),58,WHITE,true,Style.CENTRE)
			var when = "Round %d of this season"%Awards.gala_week(c) if c.season>1 and c.week<=Awards.gala_week(c) else "Round %d of the next season"%Awards.gala_week(c)
			Style.text(s,when+". Everybody in the world is judged by the season before.",Rect2(60,474,1612,44),30,SOFT,false,Style.CENTRE))
		return
	if season not in years: season = years.back()
	var night: Dictionary = all[season]
	a.panel(94,214,650,698,"%s %d"%[Awards.BALL,Awards.year(season)],night.city,GOLD)
	var ball: Array = night.ball
	var place = ball.find_custom(func(r): return r.id==10) if c.mode=="player" else -1
	var shown = range(mini(9,ball.size()))
	if place>=9: shown[8] = place
	var list = a.paint(94,272,650,636,func(s):
		for n in shown.size():
			var i: int = shown[n]
			var r: Dictionary = ball[i]
			var tall = 118 if i==0 else 61
			var y = 4 if n==0 else 130+(n-1)*63
			var own = i==place
			Style.slab(s,Rect2(14,y,622,tall-3),Color(GOLD,.30) if i==0 else Color(LIME,.24) if own else Color("ffffff10"),Color(GOLD,.05) if i==0 else Color("ffffff06"),14)
			Style.text(s,i+1,Rect2(18,y,64 if i else 90,tall-3),34 if i else 76,GOLD if i<3 else SOFT,true,Style.CENTRE)
			var e = tall-9
			_face(s,r,Rect2(86 if i else 112,y+3,e,e))
			var x = 160 if i else 238
			Style.text(s,r.name.to_upper() if i==0 else r.name,Rect2(x,y+(16 if i==0 else 3),310 if i==0 else 330,46 if i==0 else 32),42 if i==0 else 26,LIME if own else WHITE,i==0)
			Style.text(s,"%s   •   %s"%[r.club,Gala.figures(r)],Rect2(x,y+(62 if i==0 else 33),340,24),20 if i==0 else 17,SOFT)
			Style.text(s,r.votes,Rect2(500,y,124,tall-3),44 if i==0 else 27,GOLD if i==0 else SOFT,true,Style.RIGHT))
	a.follow_faces(list)
	a.panel(762,214,606,698,"Team of the year")
	var pitch = a.paint(762,272,606,632,func(s): Gala.paint_team(s,Rect2(16,4,574,616),night.team,11,_face))
	a.follow_faces(pitch)
	a.panel(1386,214,440,698,"Prizes")
	var prizes = [["GOALKEEPER OF THE YEAR",night.keeper],["GOLDEN SHOE",night.shoe],["GOAL OF THE YEAR",night.goal],["WORLD TALENT",_talent(c,season)]]
	var side = a.paint(1386,272,440,636,func(s):
		for i in 4:
			var rows: Array = prizes[i][1]
			var y = 4+i*156
			Style.slab(s,Rect2(14,y,412,148),Color("ffffff12"),Color("ffffff06"),16)
			Style.text(s,prizes[i][0],Rect2(156,y+10,262,26),20,GOLD,true)
			if rows.is_empty():
				Style.text(s,"–",Rect2(156,y+50,250,40),30,SOFT)
				continue
			var r: Dictionary = rows[0]
			_face(s,r,Rect2(22,y+8,124,132))
			Style.text(s,r.name.to_upper(),Rect2(156,y+36,262,42),34,LIME if r.id==10 and c.mode=="player" else WHITE,true)
			Style.text(s,r.club,Rect2(157,y+76,262,24),19,SOFT)
			var words: String = "%d clean sheets"%r.clean if i==0 else "%d goals"%r.goals if i==1 else r.what if i==2 else "Best player under 22"
			Style.prose(s,words.left(1).to_upper()+words.substr(1),Rect2(157,y+100,262,44),18,WHITE,2))
	a.follow_faces(side)
	if years.size()>1:
		var at = years.find(season)
		var pick = a.button("Year    /    %d"%Awards.year(season),930,show.bind(a,"Gala",years[(at+1)%years.size()]),442,420,72)
		pick.nudge = func(by): show(a,"Gala",years[clampi(at+by,0,years.size()-1)])

func _talent(c, season: int) -> Array: return c.legacy.get("talents",{}).get(season,[]).slice(0,1)

# ---- months ----

func _months(a, c):
	var list: Array = c.legacy.get("months",[])
	a.panel(94,214,1732,698,"Player of the month",a.global_ui.short_title(c.league_id))
	if list.is_empty():
		a.home.type(a,"The first winner is chosen when the first month is over.",130,540,30,1660,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
		return
	var card = a.paint(94,272,1732,636,func(s):
		for i in mini(12,list.size()):
			var m: Dictionary = list[i]
			var x = 16+(i%2)*856
			var y = 4+(i/2)*104
			var own = m.id==10 and c.mode=="player"
			Style.slab(s,Rect2(x,y,844,98),Color(LIME,.30) if own else Color("ffffff12"),Color(LIME,.05) if own else Color("ffffff06"),16)
			_face(s,m,Rect2(x+10,y+4,90,90))
			Style.text(s,m.month.to_upper(),Rect2(x+114,y+8,200,28),22,GOLD,true)
			Style.text(s,"%d–%02d"%[2025+m.season,(2026+m.season)%100],Rect2(x+114,y+66,120,24),17,Style.MUTE)
			Style.text(s,m.name.to_upper(),Rect2(x+114,y+32,300,40),32,LIME if own else WHITE,true)
			Style.text(s,m.club,Rect2(x+210,y+66,210,24),18,SOFT)
			Style.text(s,"%d G   %d A"%[m.goals,m.assists],Rect2(x+424,y+18,130,34),25,WHITE,false,Style.CENTRE)
			Style.rating(s,Rect2(x+452,y+54,74,32),"%.1f"%m.rating,Style.score(m.rating),23)
			for k in mini(2,m.next.size()): Style.text(s,"%d.  %s, %s"%[k+2,m.next[k][0],m.next[k][1]],Rect2(x+568,y+18+k*32,264,30),18,SOFT))
	a.follow_faces(card)

# ---- marks ----

func _records(a, c):
	var player: bool = c.mode=="player"
	var rows: Array = Awards.chase(c)
	a.panel(94,214,1732,698,"Real records","As of December 2026",GOLD)
	if not player:
		a.home.type(a,"These marks are chased in Player Career.",130,540,30,1660,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
		return
	a.paint(94,272,1732,636,func(s):
		var h = minf(100,628.0/ceili(rows.size()/2.0))
		for i in rows.size():
			var r: Dictionary = rows[i]
			var x = 16+(i%2)*856
			var y = 6+(i/2)*(h+8)
			var broken: bool = r.own>r.mark
			Style.slab(s,Rect2(x,y,844,h),Color(LIME,.26) if broken else Color("ffffff12"),Color("ffffff06"),18)
			Style.icon(s,"trophy" if broken else "target",Vector2(x+50,y+h*.5),46,LIME if broken else GOLD)
			Style.text(s,r.title,Rect2(x+98,y+10,480,34),28,WHITE)
			Style.text(s,"%s%s"%[r.holder,", "+r.when if r.when!="" else ""],Rect2(x+98,y+44,480,26),20,SOFT)
			Style.meter(s,Rect2(x+98,y+h-20,480,9),clampf(float(r.own)/r.mark,0,1),LIME if broken else GOLD)
			Style.text(s,r.own,Rect2(x+590,y,110,h),52,LIME if broken else WHITE,true,Style.RIGHT)
			Style.text(s,"/ %d"%r.mark,Rect2(x+706,y+6,124,h),36,SOFT,true))
