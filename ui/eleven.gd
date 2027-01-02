extends RefCounted
## The team of the week: eleven faces on a pitch with their marks, the best of them, and how
## far the created player was from it.

const Style = preload("res://ui/style.gd")
const Gala = preload("res://ui/gala.gd")
const Eleven = preload("res://career/eleven.gd")
static var LIME: Color:
	get: return Style.LIME
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const GOLD = Style.GOLD

func open(a) -> void:
	var c = a.career
	var week: Dictionary = c.legacy.get("eleven",{})
	if week.get("league","") != c.competition_key: week = {}
	a.clear("club")
	a.header("Team of the week    /    "+("Round %d"%week.week+("" if week.season == c.season else ", last season") if not week.is_empty() else "After the next round"))
	var rows: Array = week.get("rows",[])
	a.panel(94,214,1060,698,c.Universe.titles[c.league_id])
	if rows.is_empty(): a.home.type(a,"The best eleven of the league are chosen after every round.",122,300,30,1000,SOFT)
	else:
		var own := func(r): return c.mode == "player" and r.id == Eleven.ME or c.mode != "player" and r.club == c.club
		a.follow_faces(a.paint(110,272,1028,626,func(s): _pitch(a,s,Rect2(0,0,1028,626),rows,week.best,own)))
		_best(a,c,rows,week)
	if c.mode == "player": _own(a,c,week)
	else: _club(a,c,rows)
	var back = a.button("Results",930,a.hub.bind("Results"),94,330,72)
	a.button("Career hub",930,a.hub,442,330,72)
	if c.mode == "player": a.button("Milestones",930,a.story_ui.open.bind(a,"Milestones"),790,330,72).mark = "star"
	a.first = back
	back.grab_focus()

func _face(a, s, row: Dictionary, area: Rect2) -> void:
	var who: Dictionary = a.Newsroom.person(a.career,row.id)
	if not who.is_empty(): a.Face.paint(s,area,a.faces,who,a.news_ui.Pictures.colours(a,row.club).kit)

func _pitch(a, s, area: Rect2, rows: Array, best: int, own: Callable) -> void:
	Gala.paint_team(s,area,rows,0,func(_s,_r,_b): pass)
	var second := false
	for row in rows:
		var at: Vector2 = Gala.SPOTS.get(row.place,Vector2(.5,.5))
		if row.place == "CB":
			if second: at.x = 1.0-at.x
			second = true
		var spot := area.position+at*area.size
		var mine: bool = own.call(row)
		_face(a,s,row,Rect2(spot-Vector2(48,58),Vector2(96,96)))
		var crest: int = a.Newsroom.locate(a.career,row.club)
		if crest >= 0: a.home.paint_crest(s,crest,Rect2(spot+Vector2(-82,0),Vector2(34,34)))
		Style.slab(s,Rect2(spot+Vector2(48,-2),Vector2(54,34)),GOLD if row.id == best else Style.score(row.rating),null,0,34*Style.SLANT)
		Style.text(s,"%.1f"%row.rating,Rect2(spot+Vector2(48,-2),Vector2(54,34)),25,Style.NAVY,true,Style.CENTRE)
		Style.person(s,row.name.to_upper(),Rect2(spot.x-130,spot.y+36,260,30),25,LIME if mine else WHITE,true,Style.CENTRE)

func _best(a, c, rows: Array, week: Dictionary) -> void:
	var star: Dictionary = rows[rows.find_custom(func(r): return r.id == week.best)]
	a.panel(1172,214,654,250,"Player of the week","",GOLD)
	a.follow_faces(a.paint(1172,272,654,188,func(s):
		_face(a,s,star,Rect2(20,2,180,180))
		Style.person(s,star.name.to_upper(),Rect2(220,8,414,50),42,LIME if star.id == Eleven.ME and c.mode == "player" else WHITE,true,Style.LEFT)
		Style.text(s,star.club,Rect2(221,60,410,34),25,SOFT)
		Style.prose(s,Eleven.figures(star),Rect2(221,100,410,76),27,GOLD,2)))

func _own(a, c, week: Dictionary) -> void:
	var e := Eleven.book(c)
	a.panel(1172,482,654,430,"You")
	a.paint(1172,542,654,366,func(s):
		for i in 4:
			var x := 28+i*154
			Style.text(s,[e.now,e.all,e.run,e.long][i],Rect2(x,0,140,64),60,LIME if i < 2 else WHITE,true)
			Style.text(s,["This season","Career","In a row","Longest run"][i],Rect2(x+1,64,150,28),22,SOFT)
		var own: Dictionary = week.get("own",{})
		var words := "You did not play in this round." if own.is_empty() else ""
		if not own.is_empty():
			if week.rows.any(func(r): return r.id == Eleven.ME): words = "You were in it. %s."%Eleven.figures(own)
			elif week.has("ahead"): words = "%s, but %s got the place with %s."%[Eleven.figures(own),week.ahead.name,Eleven.figures(week.ahead).to_lower()]
			else: words = Eleven.figures(own)+". Not enough this time."
		Style.prose(s,words,Rect2(28,116,598,120),28,WHITE,3)
		Style.prose(s,"The mark counts most, then goals, assists, a clean sheet at the back and the result." if e.best.is_empty() else "Your best week: %.1f in round %d of season %d, against %s."%[e.best[0],e.best[2],e.best[1],e.best[3]],Rect2(28,262,598,90),25,SOFT,2))

func _club(a, c, rows: Array) -> void:
	var ours := rows.filter(func(r): return r.club == c.club)
	a.panel(1172,482,654,430,c.club,"%d in the eleven"%ours.size())
	a.follow_faces(a.paint(1172,542,654,366,func(s):
		if ours.is_empty(): Style.prose(s,"Nobody of your squad this time.",Rect2(28,10,598,60),28,SOFT,2)
		for i in mini(4,ours.size()):
			_face(a,s,ours[i],Rect2(24,i*88,80,80))
			Style.text(s,ours[i].name,Rect2(124,i*88+6,500,38),30,WHITE)
			Style.text(s,Eleven.figures(ours[i]),Rect2(124,i*88+44,500,30),23,SOFT)))
