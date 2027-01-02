extends RefCounted
## The battle for the place: both players side by side, the bar between them, their marks of the
## last rounds, and three things to do. Without a battle it shows who could become one.

const Style = preload("res://ui/style.gd")
const Place = preload("res://career/place.gd")
static var LIME: Color:
	get: return Style.LIME
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const GOLD = Style.GOLD

func open(a, focus := 0) -> void:
	var c = a.career
	if not Place.active(c):
		a.hub()
		return
	var b := Place.now(c)
	var other := Place.rival(c)
	a.clear("club")
	a.header("Your place    /    "+("The battle with %s"%other.name if not other.is_empty() else "Nobody is after it right now"))
	a.first = null
	if other.is_empty(): _quiet(a,c)
	else: _battle(a,c,b,other,focus)
	var back = a.button("The coach",930,a.talks_ui.open.bind(a),94,330,72)
	back.mark = "whistle"
	a.button("Career hub",930,a.hub,442,330,72)
	if a.first == null: a.first = back
	a.first.grab_focus()

func _card(s, p: Dictionary, skill, sub: String, tone: Color, left: bool) -> void:
	Style.fade(s,Rect2(2,300,376,146),Style.blue("04102a00"),Style.blue("04102af2"),true)
	Style.text(s,str(skill),Rect2(24,14,330,76),76,tone,true,Style.LEFT if left else Style.RIGHT)
	Style.text(s,p.position,Rect2(26,90,326,32),30,WHITE,true,Style.LEFT if left else Style.RIGHT)
	Style.person(s,p.name.to_upper(),Rect2(18,362,344,40),35,WHITE,true,Style.CENTRE)
	Style.text(s,sub,Rect2(18,402,344,30),23,SOFT,false,Style.CENTRE)

func _battle(a, c, b: Dictionary, other: Dictionary, focus: int) -> void:
	var me: Dictionary = c.squad()[9]
	a.stand(a.club_kit(),94,214,380,448,.20,me,.22)
	a.paint(94,214,380,448,func(s): _card(s,me,"%.1f"%c.skill,"Age %d   •   form %.1f"%[me.age,c.form],LIME,true))
	a.stand(a.club_kit(),1446,214,380,448,.20,other,-.22)
	a.paint(1446,214,380,448,func(s): _card(s,other,other.rating,"Age %d   •   potential %d"%[other.age,other.potential],GOLD,false))
	a.panel(492,214,936,448,"Who is ahead?","Since round %d"%b.since[1])
	a.paint(492,274,936,384,func(s):
		var wide := 860.0
		var middle := 38+wide*.5
		var at: float = b.bar/100.0
		Style.slab(s,Rect2(38,14,wide,34),Color("ffffff16"),null,0,34*Style.SLANT)
		if absf(at) > .01: Style.slab(s,Rect2(minf(middle,middle-at*wide*.5),14,maxf(14.0,absf(at)*wide*.5),34),LIME if at > 0 else GOLD,null,0,34*Style.SLANT)
		s.draw_line(Vector2(middle,6),Vector2(middle,56),WHITE,3)
		Style.text(s,"The place is yours",Rect2(38,56,400,30),22,SOFT)
		Style.text(s,"%s is first choice"%preload("res://career/feed.gd").surname(other.name),Rect2(498,56,400,30),22,SOFT,false,Style.RIGHT)
		Style.text(s,"You are ahead" if at > .08 else "You are behind" if at < -.08 else "Nothing between you",Rect2(238,52,460,36),30,WHITE,true,Style.CENTRE)
		if b.log.is_empty():
			Style.prose(s,"The first marks come after the next league match. Whoever does not play is judged by training.",Rect2(60,150,816,90),28,SOFT,2)
			return
		Style.text(s,"ROUND",Rect2(388,104,160,28),21,SOFT,false,Style.CENTRE)
		for i in mini(5,b.log.size()):
			var r: Dictionary = b.log[i]
			var y := 134+i*48
			if i%2 == 0: s.draw_rect(Rect2(38,y,860,46),Color("ffffff0c"))
			Style.text(s,r.week,Rect2(388,y,160,46),28,SOFT,true,Style.CENTRE)
			for k in 2:
				var mark: float = r.mine if k == 0 else r.theirs
				var there: bool = r.played if k == 0 else r.they
				var better: bool = r.mine > r.theirs if k == 0 else r.theirs > r.mine
				Style.text(s,"%.1f"%mark,Rect2(250 if k == 0 else 578,y,108,46),34,(LIME if k == 0 else GOLD) if better else WHITE,true,Style.RIGHT if k == 0 else Style.LEFT)
				Style.text(s,"Match" if there else "Training",Rect2(56 if k == 0 else 690,y,190,46),23,SOFT,false,Style.LEFT if k == 0 else Style.RIGHT))
	var free := Place.ready(c)
	a.panel(94,674,1732,238,"This round" if free else "Done for this round",b.said if not free else "One of these")
	var ids: Array = Place.DEEDS.keys()
	for i in ids.size():
		var id: String = ids[i]
		var deed: Array = Place.DEEDS[id]
		var no: String = "" if free else "Done"
		if free and id == "extra" and c.fitness < 60: no = "You are too tired for that"
		if free and id == "claim" and b.log.is_empty(): no = "There are no marks yet"
		var note: String = deed[2]
		if id == "help": note = "Team mates and coach like it, the bar moves away from you. %d of %d times, then you are friends."%[b.helped,Place.FRIENDS]
		var tile = a.home.tile(a,110+i*572,736,558,162,_act.bind(a,id,i))
		tile.disabled = no != ""
		tile.accessibility_name = deed[0]+". "+(no if no != "" else note)
		tile.content = func(s,ink,active):
			var tone: Color = Color(ink,.45) if tile.disabled else ink
			Style.icon(s,deed[1],Vector2(56,56),52,tone if active or tile.disabled else LIME)
			Style.text(s,deed[0].to_upper(),Rect2(104,22,440,50),36,tone,true)
			Style.prose(s,no if no != "" and no != "Done" else note,Rect2(28,90,512,66),23,tone if active else SOFT,2)
		if no == "" and (a.first == null or i == focus): a.first = tile

func _act(a, id: String, i: int) -> void:
	Place.act(a.career,id)
	open(a,i)

func _quiet(a, c) -> void:
	var me: Dictionary = c.squad()[9]
	var plan: Dictionary = c.match_plan()
	a.stand(a.club_kit(),94,214,430,698,.11,me)
	a.paint(94,214,430,698,func(s):
		Style.text(s,"%.1f"%c.skill,Rect2(26,18,300,80),82,LIME,true)
		Style.text(s,me.position,Rect2(30,98,120,34),32,WHITE,true)
		Style.fade(s,Rect2(2,560,426,136),Style.blue("04102a00"),Style.blue("04102af2"),true)
		Style.text(s,me.name.to_upper(),Rect2(26,606,380,46),40,WHITE,true)
		Style.text(s,"Battles won: %d"%int(me.get("places_won",0)),Rect2(27,650,380,30),24,SOFT))
	a.panel(542,214,1284,190,plan.role,plan.status)
	a.paint(542,274,1284,126,func(s):
		var won: bool = Place.pull(c) > 0
		Style.prose(s,"You have won your battle and are first choice for the rest of the season." if won else "As soon as somebody in the squad feels strong enough, or is young and hungry, you will hear from them. Their marks are then compared with yours, in matches and in training.",Rect2(28,4,1228,110),27,SOFT,3))
	var list := Place.depth(c)
	a.panel(542,416,1284,496,"Who could play there",me.position)
	a.follow_faces(a.paint(542,476,1284,430,func(s):
		for i in mini(6,list.size()):
			var p: Dictionary = list[i].p
			var y := 2+i*70
			if i%2 == 0: s.draw_rect(Rect2(16,y,1252,68),Color("ffffff0c"))
			a.Face.paint(s,Rect2(28,y+2,64,64),a.faces,p,a.club_kit())
			Style.text(s,p.position,Rect2(108,y,70,68),27,LIME)
			Style.text(s,p.name,Rect2(184,y,520,68),30,WHITE)
			Style.text(s,"Age %d   •   potential %d"%[p.age,p.potential],Rect2(710,y,300,68),24,SOFT)
			Style.text(s,"Has tried it" if p.id in Place._tried(c) else "Could want it" if Place.threat(c,list[i]) else "",Rect2(1000,y,160,68),23,GOLD,false,Style.RIGHT)
			Style.text(s,p.rating,Rect2(1176,y,76,68),38,Style.grade(p.rating),true,Style.RIGHT)))
