extends RefCounted
## Medical room: who is out and until when, who stands in, who is close to a ban
## and, for the created player, the choice of treatment.

const Style = preload("res://ui/style.gd")
const Medical = preload("res://career/medical.gd")
const Face = preload("res://ui/face.gd")
const WHITE = Style.WHITE
const SOFT = Style.SOFT
static var LIME: Color:
	get: return Style.LIME

## Red cross for an injury, red card for a ban. `at` is the centre.
static func mark(s: CanvasItem, p: Dictionary, at: Vector2, size := 26.0) -> void:
	if p.has("hurt"):
		s.draw_rect(Rect2(at-Vector2.ONE*size*.5,Vector2.ONE*size),Color.WHITE)
		var arm := size*.24
		s.draw_rect(Rect2(at.x-arm*.5,at.y-size*.36,arm,size*.72),Color("e0202c"))
		s.draw_rect(Rect2(at.x-size*.36,at.y-arm*.5,size*.72,arm),Color("e0202c"))
	elif p.get("suspension",0)>0:
		s.draw_rect(Rect2(at-Vector2(size*.34,size*.5),Vector2(size*.68,size)),Color("ff3b30"))

static func surname(p: Dictionary) -> String:
	return p.name.get_slice(" ",p.name.get_slice_count(" ")-1)

## "Saka, Rice" for the match preview, or nothing.
static func missing(c, team: int) -> String:
	var out: Array = Medical.absent(c,team).filter(func(p): return not p.has("unsigned"))
	out.sort_custom(func(a,b): return a.rating>b.rating)
	if out.is_empty(): return ""
	return "OUT   "+", ".join(out.slice(0,4).map(func(p): return surname(p)))

func open(a, back := Callable()):
	var c = a.career
	var player: bool = c.mode=="player"
	a.clear("club")
	a.header("Medical room    /    "+("%s, round %d"%[c.club,c.week] if not c.Contract.unattached(c) else "Without a club"))
	var pro = c.squad()[9] if player else {}
	var kit = a.club_kit()
	var squad: Array = Medical.absent(c,c.club_id).filter(func(p): return not p.has("unsigned"))
	squad.sort_custom(func(x,y): return Medical.away(x)>Medical.away(y))
	if c.Contract.unattached(c): squad = squad.filter(func(p): return p.id==10)
	a.panel(94,214,1080,698,"Out of action","%d player%s"%[squad.size(),"" if squad.size()==1 else "s"])
	var covers: Dictionary = Medical.covers(c,c.club_id)
	if squad.is_empty():
		a.paint(94,274,1080,630,func(s):
			Style.icon(s,"heart",Vector2(540,220),150,LIME)
			Style.text(s,"EVERYBODY IS AVAILABLE",Rect2(40,330,1000,60),52,WHITE,true,Style.CENTRE)
			Style.text(s,"Injured and suspended players are listed here.",Rect2(40,394,1000,40),28,SOFT,false,Style.CENTRE))
	else:
		var list = a.paint(94,276,1080,630,func(s):
			for i in mini(6,squad.size()):
				var p = squad[i]
				var y = i*103
				if i%2==0: s.draw_rect(Rect2(16,y,1048,99),Color("ffffff0c"))
				Face.paint(s,Rect2(30,y+2,95,95),a.faces,p,kit)
				mark(s,p,Vector2(150,y+30),30)
				Style.text(s,p.name.to_upper(),Rect2(180,y+8,430,46),37,WHITE,true)
				Style.text(s,"%s   •   %s"%[p.position,Medical.reason(p)],Rect2(181,y+53,430,34),25,SOFT)
				var left = Medical.away(p)
				var total = maxi(left,p.get("hurt",{}).get("total",left))
				Style.text(s,"%d round%s"%[left,"" if left==1 else "s"],Rect2(620,y+8,190,46),35,Style.GOLD if left>1 else LIME,true)
				Style.meter(s,Rect2(620,y+62,190,12),1.0-float(left)/(total+1),LIME if left<=1 else Style.GOLD)
				var slot = c.squad().find(p)
				var stand_in = c.squad()[covers[slot]].name if covers.has(slot) else c.squad()[c.match_plan().reserve].name if p.id==10 and player else ""
				Style.text(s,"Back in round %d"%(c.week+left) if c.week+left<=c.rounds() else "Back next season",Rect2(836,y+12,226,36),25,WHITE)
				Style.text(s,"Cover: "+surname({"name":stand_in}) if stand_in!="" and not c.Contract.unattached(c) else "",Rect2(836,y+52,226,34),24,SOFT))
		a.follow_faces(list)
	if player: _own(a,c,pro)
	else: _cards(a,c,Rect2(1192,214,634,430))
	if not c.Contract.unattached(c): _opponent(a,c,Rect2(1192,662,634,250))
	else: a.panel(1192,662,634,250,"Next opponent","No match")
	a.button("Back",930,back if back.is_valid() else a.hub,94,330,72)
	if player: a.button("Development",930,a.club_ui.development.bind(a),442,330,72).mark = "cone"
	else: a.button("Starting XI",930,a.lineup_screen,442,330,72).mark = "people"

## The created player's own condition, treatment and history.
func _own(a, c, p):
	var fit = not Medical.out(p) or p.has("unsigned") and not p.has("hurt")
	var note = "Fitness %d"%c.fitness if fit else Medical.reason(p)
	a.panel(1192,214,634,430,"Your condition",note,LIME if fit else Style.CORAL)
	var choices = Medical.options(c)
	if p.has("hurt"):
		a.paint(1192,274,634,120,func(s):
			mark(s,p,Vector2(66,54),58)
			Style.text(s,"OUT FOR %d ROUND%s"%[p.hurt.left,"" if p.hurt.left==1 else "S"],Rect2(116,8,490,56),50,WHITE,true)
			Style.text(s,"Treatment: "+Medical.CARE[p.hurt.care][0].capitalize() if p.hurt.has("care") else "How do you want to come back?",Rect2(118,62,490,34),26,SOFT))
		for i in choices.size():
			var way = Medical.CARE[choices[i]]
			var b = a.home.tile(a,1210,384+i*84,598,78,func():
				Medical.treat(c,choices[i])
				open(a))
			b.accessibility_name = way[0].capitalize()+". "+way[1]
			b.content = func(s,ink,active):
				Style.text(s,way[0],Rect2(28,6,540,42),34,ink,true)
				Style.text(s,way[1]+("   •   "+a.club_ui.money(Medical.fee(c)) if choices[i]==1 else ""),Rect2(29,42,550,30),23,ink if active else SOFT)
			if i==0:
				a.first = b
				b.grab_focus()
		if choices.size(): return
	var log = p.get("injuries",[])
	var top = 118.0 if p.has("hurt") else 0.0
	a.paint(1192,274+top,634,360-top,func(s):
		if p.get("suspension",0)>0: Style.text(s,"Suspended for %d more round%s."%[p.suspension,"" if p.suspension==1 else "s"],Rect2(28,4,580,40),30,Style.CORAL)
		elif not p.has("hurt"): Style.text(s,"%d of %d bookings before a ban"%[p.get("bookings",0),Medical.BAN],Rect2(28,4,580,40),30,WHITE)
		if p.get("fragile",0)>0: Style.text(s,"Not fully healed. High risk for %d more round%s."%[p.fragile,"" if p.fragile==1 else "s"],Rect2(28,44,580,36),25,Style.GOLD)
		Style.text(s,"INJURY HISTORY",Rect2(28,88,300,30),23,LIME)
		if log.is_empty(): Style.text(s,"No injuries so far.",Rect2(28,122,580,40),28,SOFT)
		for i in mini(int((210-top)/44)+1,log.size()):
			var item = log[i]
			Style.text(s,"S%d R%02d"%[item.season,item.week],Rect2(28,122+i*44,110,40),24,SOFT)
			Style.text(s,item.name,Rect2(146,122+i*44,330,40),28,WHITE)
			Style.text(s,"%d round%s"%[item.rounds,"" if item.rounds==1 else "s"],Rect2(470,122+i*44,136,40),25,SOFT,false,Style.RIGHT))

func _cards(a, c, box):
	var rows = c.squad().filter(func(p): return p.get("bookings",0)>0)
	rows.sort_custom(func(x,y): return x.bookings>y.bookings)
	a.panel(box.position.x,box.position.y,box.size.x,box.size.y,"Bookings","%d mean a one-match ban"%Medical.BAN)
	a.paint(box.position.x,box.position.y+62,box.size.x,box.size.y-66,func(s):
		if rows.is_empty(): Style.text(s,"No bookings yet this season.",Rect2(28,10,580,44),30,SOFT)
		for i in mini(7,rows.size()):
			var p = rows[i]
			var y = i*51
			if i%2==0: s.draw_rect(Rect2(16,y,602,48),Color("ffffff0c"))
			Style.text(s,p.position,Rect2(28,y,60,48),25,LIME,true)
			Style.text(s,p.name,Rect2(92,y,330,48),28,WHITE)
			for k in Medical.BAN: s.draw_rect(Rect2(450+k*30,y+12,17,25),Color("ffd21f") if k<p.bookings else Color("ffffff22")))

func _opponent(a, c, box):
	var team = c.opponent_id()
	var out = Medical.absent(c,team)
	a.panel(box.position.x,box.position.y,box.size.x,box.size.y,"Next opponent",c.CLUBS[team])
	a.paint(box.position.x,box.position.y+62,box.size.x,box.size.y-66,func(s):
		if out.is_empty(): Style.text(s,"They have everybody available.",Rect2(28,14,580,44),30,SOFT)
		for i in mini(4,out.size()):
			mark(s,out[i],Vector2(46,24+i*45),24)
			Style.text(s,out[i].name,Rect2(76,i*45,300,46),28,WHITE)
			Style.text(s,Medical.reason(out[i]),Rect2(370,i*45,236,46),24,SOFT,false,Style.RIGHT))
