extends RefCounted
## Awards of a career: the race for the great prize, the nights so far, players of
## the month and the real marks that are still to be broken.

const Style = preload("res://ui/style.gd")
const Flag = preload("res://ui/flag.gd")
const History = preload("res://ui/legacy.gd")
const Awards = preload("res://career/awards.gd")
const Gala = preload("res://ui/gala.gd")
const Prizes = preload("res://career/prizes.gd")
const TABS = ["Race","Awards","Evenings","Months","Records"]
const ICON := {"boot":"target","glove":"shield","coach":"tactics","young":"star","star":"star","ball":"ball","silver_ball":"ball","boy":"star","orb":"globe","goal":"camera","striker":"target","shirt":"shirt","crown":"medal","figure":"person","africa":"globe","tower":"globe","foot":"person","cannon":"target","maker":"swap","plate":"people","shield":"stadium","statue":"news","amphora":"people"}
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const GOLD = Style.GOLD
static var LIME: Color:
	get: return Style.LIME
var app
var standing := []	# the race, worked out once for each round
var stamp := []
var group := 0	# list of awards on the page
var chosen := 0
var past := 0	# page of the roll of honour
var evening := 0
var evening_of := -1
var second := false	# the eleven instead of the votes

func show(a, tab := "Race", want = null) -> void:
	app = a
	var c = a.career
	a.clear("awards")
	a.home.base(a,true)
	a.home.footer(a,"",false,a.home.SUBTABS,1022)
	var strip = a.home.nav(a,TABS.map(func(t): return [t.to_upper(),222,show.bind(a,t)]),tab.to_upper())
	a.first = strip[TABS.find(tab)]
	a.first.grab_focus()
	match tab:
		"Race": _race(a,c)
		"Awards": _catalogue(a,c,want)
		"Evenings": _evenings(a,c,want)
		"Months": _months(a,c)
		"Records": _records(a,c)
	a.button("Career hub",930,a.hub,94,330,72)
	var tonight := Prizes.tonight(c)
	if tonight!="" and tab=="Race":
		var go = a.button("Tonight: "+Prizes.night(c,c.season-1,tonight).title,930,a.gala_ui.open.bind(a,tonight),1306,520,72)
		go.strong = true
		a.first = go
		go.grab_focus()

func _face(s, row: Dictionary, area: Rect2) -> void:
	if row.get("coach",false) or row.get("club_prize",false):
		var at: int = app.Newsroom.locate(app.career,row.club)
		if at>=0: app.home.paint_crest(s,at,Rect2(area.position+area.size*.14,area.size*.72))
		return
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
			Style.person(s,r.name,Rect2(162,y+3,300,32),27,LIME if own else WHITE)
			Style.text(s,r.club,Rect2(162,y+32,300,22),18,SOFT)
			Flag.paint(s,Rect2(476,y+17,36,24),r.nation)
			Style.text(s,r.position,Rect2(524,y,56,58),23,SOFT,false,Style.CENTRE)
			for fact in [[int(r.get("clean",0)),630,"CLEAN"]] if r.position=="GK" else [[r.goals,596,"G"],[r.assists,664,"A"]]:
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
			Style.person(s,r.name,Rect2(76,y+2,300,28),24,LIME if own else WHITE)
			Style.text(s,r.club,Rect2(76,y+27,300,20),16,SOFT)
			Style.text(s,"%d goals"%r.goals,Rect2(370,y,100,50),22,SOFT,false,Style.RIGHT)
			Style.text(s,str(snappedf(r.points,.5)).trim_suffix(".0"),Rect2(478,y,80,50),30,GOLD,true,Style.RIGHT))
	a.panel(1242,568,584,344,"The way to the ball")
	var night = Prizes.week_of(c,"ballon")
	a.paint(1242,626,584,286,func(s):
		var place = "%s of the world"%a.home.ordinal(mine+1).to_lower().capitalize() if mine>=0 else "Not among the first 60"
		if c.mode=="player":
			Style.text(s,"%s"%(mine+1) if mine>=0 else "–",Rect2(28,2,170,100),96,LIME if mine>=0 and mine<30 else SOFT,true)
			Style.text(s,place.to_upper(),Rect2(206,14,350,44),36,WHITE,true)
			Style.text(s,"The first 30 are nominated" if mine<0 or mine>=30 else "Good enough for a nomination",Rect2(208,58,350,32),23,SOFT)
		Style.prose(s,"Goals, assists and ratings count, more in strong leagues. Titles, the Champions League and tournaments of the summer decide close races. The night for this season is in round %d of the next."%night,Rect2(28,116,528,160),24,SOFT,6))

# ---- every award there is ----

## The lists to choose from: [title, awards].
func _groups(c) -> Array:
	var out := [[a_title(c,c.competition_key),Prizes.of_league(c.competition_key)]]
	out.append(["The world",Prizes.beyond().filter(func(x): return x["where"]=="world")])
	out.append(["Europe",Prizes.beyond().filter(func(x): return x["where"] in ["Europe","Champions League"])])
	out.append(["Continents",Prizes.beyond().filter(func(x): return x["where"]=="nations")])
	for key in c.Universe.ids:
		if key!=c.competition_key and Prizes.of_league(key)[0]["where"]==key: out.append([a_title(c,key),Prizes.of_league(key)])
	return out

func a_title(c, key: String) -> String: return app.global_ui.short_title(c.Universe.ids.find(key))

func _catalogue(a, c, want):
	var groups := _groups(c)
	if want is String and want!="":
		# Opened for one award, for instance from the mail.
		for g in groups.size():
			var at: int = groups[g][1].find_custom(func(x): return x.id==want)
			if at>=0:
				group = g
				chosen = at
				past = 0
				break
	group = clampi(group,0,groups.size()-1)
	var list: Array = groups[group][1]
	chosen = clampi(chosen,0,list.size()-1)
	var from: int = chosen/8*8
	a.panel(94,214,700,698,groups[group][0],("Page %d of %d   •   "%[from/8+1,ceili(list.size()/8.0)] if list.size()>8 else "")+"%d award%s"%[list.size(),"" if list.size()==1 else "s"],GOLD)
	var first = null
	for i in range(from,mini(from+8,list.size())):
		var item: Dictionary = list[i]
		var roll := Prizes.roll(c,item.id)
		var b = a.row(item.name,108,276+(i-from)*78,672,74,_choose.bind(a,i),func(s,ink,active):
			var mine: bool = Prizes.count_of(c,item.id)>0 and c.mode=="player"
			Style.icon(s,ICON.get(item.trophy,"trophy"),Vector2(44,37),38,ink if active else LIME if mine else GOLD)
			Style.text(s,item.name,Rect2(84,6,570,34),26,ink)
			Style.text(s,(roll[0][0]+"   •   "+roll[0][1] if roll.size() else item.by),Rect2(84,38,570,28),20,Color(ink,.75) if active else SOFT))
		b.chosen = i==chosen
		b.nudge = func(by): _turn(a,by)
		if i==chosen: first = b
	if first!=null:
		a.first = first
		first.grab_focus()
	var item: Dictionary = list[chosen]
	_detail(a,c,item)
	var pick = a.button("List    /    %s"%groups[group][0],930,func(): _turn(a,1),442,520,72)
	pick.nudge = func(by): _turn(a,by)
	if list.size()>8: a.button("More awards",930,_choose.bind(a,(from+8) if from+8<list.size() else 0),980,310,72)

func _turn(a, by: int) -> void:
	group = posmod(group+by,_groups(a.career).size())
	chosen = 0
	past = 0
	show(a,"Awards")

func _choose(a, i: int) -> void:
	chosen = i
	past = 0
	show(a,"Awards")

func _detail(a, c, item: Dictionary) -> void:
	a.panel(812,214,1014,698,item.name,"by "+item.by)
	var room := SubViewportContainer.new()
	room.stretch = true
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.put(room,824,276,350,410)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	room.add_child(view)
	var stand := Stand.new()
	stand.kind = item.trophy
	view.add_child(stand)
	var roll := Prizes.roll(c,item.id)
	var last: int = c.season-1
	var rows: Array = Prizes.rows(c,item.id,last) if last>0 and not Prizes.hidden(c,item.id,last) else []
	var own := Prizes.count_of(c,item.id) if c.mode=="player" else 0
	var card = a.paint(812,272,1014,636,func(s):
		Style.prose(s,item.text,Rect2(28,424,330,150),22,SOFT,6)
		Style.text(s,_when(c,item),Rect2(28,584,340,30),20,GOLD)
		if own: Style.chip(s,Rect2(28,12,178,34),"YOURS   ×%d"%own,LIME,Style.NAVY,22,true)
		# The nominees of last season.
		Style.text(s,"LAST SEASON" if rows.size() else "THE NEXT ONE IS STILL OPEN" if roll.size() and not roll[0][3] else "NOT DECIDED YET",Rect2(384,8,600,34),27,GOLD,true)
		if item.rule=="eleven" and rows.size():
			Gala.paint_team(s,Rect2(384,48,606,570),rows,11,_face)
			return
		var many := mini(3,rows.size())
		for i in many:
			var r: Dictionary = rows[i]
			var x := 384+i*206
			var won: bool = r.get("won",false)
			Style.slab(s,Rect2(x,48,196,236),Color(GOLD,.34) if won else Color("ffffff12"),Color(GOLD,.06) if won else Color("ffffff06"),16)
			if won: Style.frame(s,Rect2(x,48,196,236),GOLD,2,16)
			_face(s,r,Rect2(x+34,56,128,128))
			Style.text(s,(r.name if not r.get("coach",false) or r.id==10 else Style.brief(r.club)).to_upper(),Rect2(x+8,186,180,36),27,LIME if r.id==10 and c.mode=="player" else WHITE,true,Style.CENTRE)
			Style.text(s,"The manager" if r.get("coach",false) else "" if r.get("club_prize",false) else r.club,Rect2(x+8,220,180,24),17,SOFT,false,Style.CENTRE)
			Style.text(s,"%d%% of the votes"%r.votes if r.has("votes") and item.id!="ballon" else "%d votes"%r.votes if r.has("votes") else Prizes.figures(item.id,r) if item.rule in Prizes.COUNTED else "",Rect2(x+6,246,184,28),17,GOLD if won else SOFT,false,Style.CENTRE)
		var top := 312 if many else 52
		var lines := 7 if many else 12
		Style.text(s,"ROLL OF HONOUR",Rect2(384,top,400,34),27,GOLD,true)
		if roll.is_empty(): Style.text(s,"The first winner will stand here.",Rect2(384,top+44,600,36),24,SOFT)
		for i in range(past*lines,mini((past+1)*lines,roll.size())):
			var r: Array = roll[i]
			var y := top+40+(i-past*lines)*39
			if r[4]: Style.fade(s,Rect2(376,y,622,37),Color(LIME,.34),Color(LIME,.04))
			elif i%2==0: s.draw_rect(Rect2(376,y,622,37),Color("ffffff0a"))
			Style.text(s,r[0],Rect2(386,y,96,37),22,GOLD if r[3] else SOFT)
			Style.person(s,r[1],Rect2(490,y,290,37),25,LIME if r[4] else WHITE if r[3] else Color(WHITE,.80))
			Style.text(s,r[2],Rect2(780,y,208,37),19,SOFT,false,Style.RIGHT))
	a.follow_faces(card)
	var lines := 7 if rows.size() else 12
	if item.rule!="eleven" and roll.size()>lines:
		var b = a.button("Earlier winners    /    %d – %d"%[past*lines+1,mini((past+1)*lines,roll.size())],930,func():
			past = (past+1)%ceili(roll.size()/float(lines))
			show(a,"Awards"),1306,520,72)
		b.nudge = func(by):
			past = posmod(past+by,ceili(roll.size()/float(lines)))
			show(a,"Awards")

## When an award is handed over.
func _when(c, item: Dictionary) -> String:
	if item.has("show"):
		if item.show=="league": return "At the end of the season"
		return "%s, round %d"%[Prizes.SHOWS[item.show].name,Prizes.week_of(c,item.show)]
	if Prizes.NEWS_AT.has(item.id): return "Announced around round %d"%maxi(2,roundi(c.rounds()*Prizes.NEWS_AT[item.id]))
	return "Announced after the season"

## A trophy that turns slowly in the light.
class Stand extends Node3D:
	var kind := "cup"
	var cup: Node3D
	func _ready() -> void:
		var world := WorldEnvironment.new()
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0,0,0,0)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color("8fa9d8")
		env.ambient_light_energy = .5
		world.environment = env
		add_child(world)
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees = Vector3(-48,-28,0)
		lamp.light_energy = 1.1
		add_child(lamp)
		cup = preload("res://world/trophy.gd").make(kind)
		cup.scale = Vector3.ONE*(.62/maxf(cup.height,.30))
		cup.rotation.y = .35
		add_child(cup)
		var lens := Camera3D.new()
		lens.fov = 21
		lens.position = Vector3(0,.52,2.25)
		add_child(lens)
		lens.look_at(Vector3(0,.31,0))
	func _process(dt: float) -> void: cup.rotation.y += dt*.7

# ---- the evenings so far ----

func _evenings(a, c, want):
	var all := []
	for season in c.legacy.get("nights",{}):
		for name in ["league","uefa","ballon","best"]:
			if c.legacy.nights[season].has(name) and not c.legacy.nights[season][name].open: all.append([season,name])
	all.sort_custom(func(x,y): return x[0]>y[0] if x[0]!=y[0] else ["league","uefa","ballon","best"].find(x[1])>["league","uefa","ballon","best"].find(y[1]))
	if all.is_empty():
		a.panel(94,214,1732,698)
		a.paint(94,214,1732,698,func(s):
			History.trophy(s,Vector2(866,230),1.2)
			Style.text(s,"THE FIRST AWARD NIGHT IS STILL TO COME",Rect2(60,400,1612,70),58,WHITE,true,Style.CENTRE)
			Style.text(s,"The league hands out its prizes at the end of the season. UEFA, the Ballon d'Or and The Best follow in the next one.",Rect2(60,474,1612,44),28,SOFT,false,Style.CENTRE))
		return
	if want is int:
		var at := all.find_custom(func(x): return x[0]==want)
		if at>=0 and want!=evening_of: evening = at
		evening_of = want
	evening = clampi(evening,0,all.size()-1)
	var season: int = all[evening][0]
	var name: String = all[evening][1]
	var night := Prizes.night(c,season,name)
	var acts := Prizes.open_rows(c,season,name).filter(func(act): return act[1].size()>0)
	if acts.is_empty(): return
	acts.reverse()
	a.panel(94,214,860,698,"%s %d"%[night.title,Prizes.year(season)],night.city,GOLD)
	for i in mini(9,acts.size()):
		var item := Prizes.info(acts[i][0])
		var first := Prizes.winners(acts[i][1])
		if first.is_empty(): continue
		var great := i==0
		var row: Dictionary = first[0]
		for r in first: if r.id==10 and c.mode=="player": row = r
		var team: bool = item.rule=="eleven"
		var line = a.row(item.name,108,276+(0 if great else 40+i*66),832,102 if great else 62,func(): show(a,"Awards",acts[i][0]),func(s,ink,active):
			var tall := 102 if great else 62
			if not team: _face(s,row,Rect2(14,4,tall-8,tall-8))
			else: Style.icon(s,"people",Vector2(44,31),36,ink if active else GOLD)
			var x := 130 if great else 88
			var name_: String = "Eleven players" if team else Prizes.label(row)+(" and %d more"%(first.size()-1) if first.size()>1 else "")
			if team and first.any(func(r): return r.id==10) and c.mode=="player": name_ = "You and ten more"
			Style.text(s,item.name,Rect2(x,12 if great else 3,480,30),24 if great else 19,ink if active else GOLD)
			Style.text(s,name_.to_upper() if great else name_,Rect2(x,42 if great else 26,470,50 if great else 32),44 if great else 25,ink if active else LIME if row.id==10 and c.mode=="player" and not team else WHITE,great)
			if not team: Style.text(s,row.club if not row.get("coach",false) and not row.get("club_prize",false) else "",Rect2(560,0,256,tall),20,Color(ink,.8) if active else SOFT,false,Style.RIGHT))
		a.follow_faces(line)
	# The votes of the great prize, or the eleven.
	var eleven := acts.filter(func(act): return Prizes.info(act[0]).rule=="eleven")
	if eleven.size() and (second or acts[0][1].size()<4):
		a.panel(972,214,854,698,Prizes.info(eleven[0][0]).name)
		var pitch = a.paint(972,272,854,632,func(s): Gala.paint_team(s,Rect2(16,4,822,616),eleven[0][1],11,_face))
		a.follow_faces(pitch)
	else:
		var ball: Array = acts[0][1]
		var place = ball.find_custom(func(r): return r.id==10) if c.mode=="player" else -1
		var shown = range(mini(9,ball.size()))
		if place>=9: shown[8] = place
		a.panel(972,214,854,698,Prizes.info(acts[0][0]).name,"The votes")
		var list = a.paint(972,272,854,636,func(s):
			for n in shown.size():
				var i: int = shown[n]
				var r: Dictionary = ball[i]
				var tall = 118 if i==0 else 61
				var y = 4 if n==0 else 130+(n-1)*63
				var own = i==place
				Style.slab(s,Rect2(14,y,826,tall-3),Color(GOLD,.30) if i==0 else Color(LIME,.24) if own else Color("ffffff10"),Color(GOLD,.05) if i==0 else Color("ffffff06"),14)
				Style.text(s,i+1,Rect2(18,y,64 if i else 90,tall-3),34 if i else 76,GOLD if i<3 else SOFT,true,Style.CENTRE)
				var e = tall-9
				_face(s,r,Rect2(86 if i else 112,y+3,e,e))
				var x = 160 if i else 238
				Style.text(s,r.name.to_upper() if i==0 else r.name,Rect2(x,y+(16 if i==0 else 3),440,46 if i==0 else 32),42 if i==0 else 26,LIME if own else WHITE,i==0)
				Style.text(s,"%s   •   %s"%[r.club,Prizes.figures(acts[0][0],r)],Rect2(x,y+(62 if i==0 else 33),500,24),20 if i==0 else 17,SOFT)
				if r.has("votes"): Style.text(s,r.votes if acts[0][0]=="ballon" else "%d%%"%r.votes,Rect2(700,y,126,tall-3),44 if i==0 else 27,GOLD if i==0 else SOFT,true,Style.RIGHT))
		a.follow_faces(list)
	if all.size()>1:
		var pick = a.button("Evening    /    %s %d"%[night.title,Prizes.year(season)],930,func(): _step(a,1),442,700,72)
		pick.nudge = func(by): _step(a,by)
	if eleven.size() and acts[0][1].size()>=4:
		a.button("Show the votes" if second else "Show the eleven",930,func():
			second = not second
			show(a,"Evenings"),1160,320,72)

func _step(a, by: int) -> void:
	evening = maxi(0,evening+by)
	show(a,"Evenings")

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
			Style.text(s,"%d clean"%int(m.get("clean",0)) if m.get("position","")=="GK" else "%d G   %d A"%[m.goals,m.assists],Rect2(x+424,y+18,130,34),25,WHITE,false,Style.CENTRE)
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
