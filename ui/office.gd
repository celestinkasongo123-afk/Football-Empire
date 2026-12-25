extends RefCounted
## The manager's office: board and press, training, staff, scouts, bids, the
## academy, and the way to the next club.

const Style = preload("res://ui/style.gd")
const Office = preload("res://career/office.gd")
const Scouts = preload("res://career/scouts.gd")
const Tour = preload("res://career/tournaments.gd")
const Suit = preload("res://world/suit.gd")
const TABS = ["Board","Training","Staff","Scouting","Market","Academy","Jobs"]
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const GOLD = Style.GOLD
static var LIME: Color:
	get: return Style.LIME
var wish := [0,0,0]	# area, position and age of the next search
var report := 0
var page := 0
var note := ""
var target := {}	# the player somebody is bidding for
var share := 1.0
var partner := 0

func open(a, tab := "Board") -> void:
	var c = a.career
	if not Office.active(c):
		a.hub()
		return
	var o := Office.of(c)
	var idle := Office.idle(c)
	if idle: tab = "Jobs"
	if tab != "Jobs": note_job = ""
	if tab != "Scouting": target = {}
	a.clear("office")
	a.home.base(a,true)
	var strip = a.home.nav(a,TABS.map(func(t): return [t.to_upper(),236,open.bind(a,t)]),tab.to_upper())
	a.home.footer(a,note,false,a.home.SUBTABS if not idle else [["A","Select"],["B","Main menu"]],1022)
	note = ""
	a.first = strip[TABS.find(tab)]
	match tab:
		"Board": _board(a,c,o)
		"Training": _training(a,c,o)
		"Staff": _staff(a,c,o)
		"Scouting": _scouting(a,c,o)
		"Market": _market(a,c,o)
		"Academy": _academy(a,c,o)
		"Jobs": _jobs(a,c,o)
	if idle: a.button("Wait a round",930,func():
		c.simulate()
		open(a,"Jobs"),94,330,72)
	else: a.button("Career hub",930,a.hub,94,330,72)
	a.first.grab_focus()

func again(a, tab: String, index := -1) -> void:
	open(a,tab)
	var list = a.canvas.find_children("*","BaseButton",true,false).filter(func(b): return not b.is_queued_for_deletion())
	if index in range(list.size()): list[index].grab_focus()

## Runs something and comes back to the same button.
func _do(a, tab: String, job: Callable) -> void:
	var list = a.canvas.find_children("*","BaseButton",true,false).filter(func(b): return not b.is_queued_for_deletion())
	var index: int = list.find(a.canvas.get_viewport().gui_get_focus_owner())
	job.call()
	again(a,tab,index)

func _tone(value: float) -> Color: return Style.CORAL if value < Office.WARN else GOLD if value < 50 else LIME

# ---- board ----

func _board(a, c, o: Dictionary) -> void:
	a.panel(94,214,640,698,"How you are seen",c.club)
	a.paint(94,274,640,640,func(s):
		var facts := [["The board",o.confidence,Office.mood(o.confidence)],["Supporters",o.fans,["Against you","Restless","Behind the team","Singing your name","In love"][clampi(int(o.fans/20),0,4)]],["Your name in football",o.rep,["Unknown","Known in the league","Respected","Famous","A legend"][clampi(int(o.rep/20),0,4)]]]
		for i in 3:
			var y: int = 10+i*104
			Style.text(s,facts[i][0],Rect2(28,y,300,34),27,SOFT)
			Style.text(s,facts[i][2],Rect2(300,y,312,34),28,WHITE,false,Style.RIGHT)
			Style.meter(s,Rect2(28,y+44,584,20),facts[i][1]/100.0,_tone(facts[i][1]) if i < 2 else GOLD)
		Style.text(s,"LATELY",Rect2(28,326,300,30),23,SOFT)
		for i in mini(7,o.log.size()):
			var row: Array = o.log[i]
			Style.text(s,"R%02d"%row[1],Rect2(28,360+i*38,60,36),22,Style.MUTE)
			Style.text(s,row[2],Rect2(92,360+i*38,440,36),24,WHITE)
			Style.text(s,"%+.1f"%row[3],Rect2(530,360+i*38,82,36),24,LIME if row[3] > 0 else Style.CORAL if row[3] < 0 else SOFT,true,Style.RIGHT))
	a.panel(752,214,1074,350,"What the board wants","This season")
	var list := Office.aims(c)
	a.paint(752,272,1074,290,func(s):
		for i in list.size():
			var y: int = 4+i*70
			s.draw_rect(Rect2(18,y,1038,64),Color("ffffff0c"))
			Style.check(s,Vector2(52,y+32),list[i][2],15)
			Style.text(s,list[i][0],Rect2(90,y,600,64),31,WHITE)
			Style.text(s,list[i][1],Rect2(700,y,336,64),28,LIME if list[i][2] else SOFT,false,Style.RIGHT))
	a.panel(752,582,1074,330,"Press room","",GOLD)
	if not o.has("question"):
		a.paint(752,642,1074,260,func(s):
			Style.icon(s,"talk",Vector2(537,86),90,Color(SOFT,.55))
			Style.text(s,"NO QUESTIONS TODAY",Rect2(40,144,994,50),42,WHITE,true,Style.CENTRE)
			Style.text(s,"The reporters come back every five rounds.",Rect2(40,194,994,36),26,SOFT,false,Style.CENTRE))
		return
	var q: Array = Office.QUESTIONS[o.question]
	a.paint(752,640,1074,60,func(s): Style.text(s,"“%s”"%q[0],Rect2(28,0,1018,54),34,WHITE))
	for i in 3:
		var b = a.button(q[1+i][0],700+i*68,_do.bind(a,"Board",func():
			Office.answer(c,i)
			note = "The reporters write it down."),770,1038,62)
		if i == 0: a.first = b

# ---- training ----

func _training(a, c, o: Dictionary) -> void:
	a.panel(94,214,860,698,"The week","Every round")
	for i in Office.FOCUS.size():
		var item: Array = Office.FOCUS[i]
		var b = a.row(item[0],112,272+i*64,824,59,_do.bind(a,"Training",func():
			o.plan.focus = i
			c._save()),func(s,ink,active):
			Style.text(s,item[0],Rect2(24,0,220,59),30,ink,true)
			Style.text(s,item[1],Rect2(250,0,500,59),25,ink if active else SOFT)
			if o.plan.focus == i: Style.check(s,Vector2(786,29),true,14))
		b.chosen = o.plan.focus == i
		if b.chosen: a.first = b
	var step := func(by): _do(a,"Training",func():
		o.plan.load = posmod(o.plan.load+by,3)
		c._save())
	var load = a.button("Intensity",732,step.bind(1),112,824,72)
	load.nudge = step
	load.sideways = true
	load.content = func(s,ink,active):
		Style.text(s,"Intensity",Rect2(24,0,300,72),30,ink)
		s.stepper(400,790,36,ink if active else LIME,10)
		Style.text(s,Office.LOADS[o.plan.load][0],Rect2(420,0,350,72),34,ink,true,Style.CENTRE)
	var lead = a.button("Session led this round" if c.trained else "Lead today's session yourself",816,_do.bind(a,"Training",func():
		if not c.trained:
			c.train()
			note = "Squad rating %.1f"%c.skill),112,824,72)
	lead.strong = not c.trained
	var risk := Office.risk(c)
	a.panel(972,214,854,698,"Extra work","%d of 3   •   injury risk %d%%"%[o.solo.size(),roundi(risk*100)],Style.CORAL if risk > 1.25 else LIME)
	var kit = a.club_kit()
	var list: Array = c.squad().duplicate()
	list.sort_custom(func(x,y): return x.age < y.age if x.age != y.age else x.id < y.id)
	for i in 9:
		var p: Dictionary = list[page*9+i]
		var b = a.row(p.name,990,272+i*60,818,55,_do.bind(a,"Training",func(): Office.solo(c,p.id)),func(s,ink,active):
			var quiet = ink if active else SOFT
			a.Face.paint(s,Rect2(12,0,55,55),a.faces,p,kit)
			Style.text(s,p.position,Rect2(80,0,54,55),25,ink if active else LIME)
			Style.person(s,p.name,Rect2(140,0,270,55),27,ink)
			Style.text(s,"%d years"%p.age,Rect2(416,0,100,55),23,quiet)
			Style.text(s,"can reach %d"%p.potential,Rect2(520,0,140,55),22,quiet)
			Style.meter(s,Rect2(666,24,54,8),p.get("work",0.0),ink if active else GOLD)
			if p.id in o.solo: Style.icon(s,"star",Vector2(736,27),24,ink if active else GOLD)
			Style.rating(s,Rect2(754,9,54,37),p.rating,Color.TRANSPARENT,26))
		b.chosen = p.id in o.solo
		a.follow_faces(b)
	a.button("Older players" if page == 0 else "Younger players",824,func():
		page = 1-page
		open(a,"Training"),990,390,64)
	var better: Array = o.get("better",[])
	a.paint(1396,816,420,84,func(s): Style.prose(s,"This week: "+", ".join(better.slice(0,3).map(func(r): return r[0].get_slice(" ",r[0].get_slice_count(" ")-1)+" "+r[1]))+"." if better.size() else "The bar shows how close somebody is to the next point.",Rect2(0,0,420,84),22,SOFT,3))

# ---- staff ----

func _staff(a, c, o: Dictionary) -> void:
	var bill: int = o.staff.values().reduce(func(sum,s): return sum+s.wage,0)
	var roles: Array = Office.ROLES.keys()
	for i in 4:
		var role: String = roles[i]
		var who: Dictionary = o.staff.get(role,{})
		var x := 94+i*437
		a.panel(x,214,421,698,Office.ROLES[role][0],"")
		a.paint(x,272,421,250,func(s):
			Style.prose(s,Office.ROLES[role][1],Rect2(26,0,370,60),24,SOFT,2)
			Style.text(s,who.name.to_upper(),Rect2(26,70,370,48),38,WHITE,true)
			Style.text(s,"%s, %d years"%[who.nation,who.age],Rect2(27,116,370,30),23,SOFT)
			_stars(s,Vector2(40,176),who.stars,GOLD)
			Style.text(s,"£%s a round"%Office.money(who.wage),Rect2(200,156,196,40),25,WHITE,false,Style.RIGHT)
			Style.text(s,"ON THE MARKET",Rect2(26,212,370,30),22,LIME))
		var list := Office.candidates(c,role)
		for k in mini(3,list.size()):
			var man: Dictionary = list[k]
			var can: bool = c.budgets[c.club_id] >= man.wage*4
			var b = a.row("%s, %d stars"%[man.name,man.stars],x+14,522+k*124,393,116,_do.bind(a,"Staff",func(): note = man.name+" starts today." if Office.hire(c,role,k) else "The budget is too small."),func(s,ink,active):
				Style.text(s,man.name,Rect2(18,8,350,38),28,ink if can else Style.MUTE)
				_stars(s,Vector2(32,64),man.stars,ink if active else GOLD)
				Style.text(s,"%d years"%man.age,Rect2(200,46,172,36),22,ink if active else SOFT,false,Style.RIGHT)
				Style.text(s,"£%s now, £%s a round"%[Office.money(man.wage*4),Office.money(man.wage)],Rect2(18,80,350,30),21,ink if active else SOFT))
			if i == 0 and k == 0: a.first = b
	a.paint(442,930,1384,72,func(s): Style.text(s,"Budget £%s   •   staff £%s a round   •   a home match brings about £%s"%[Office.money(c.budgets[c.club_id]),Office.money(bill),Office.money(Office.gate(c))],Rect2(0,0,1384,72),27,SOFT,false,Style.RIGHT))

func _stars(s, at: Vector2, count: int, tone: Color) -> void:
	for i in 5: Style.icon(s,"star",at+Vector2(i*30,0),24,tone if i < count else Color(tone,.22))

# ---- scouts ----

func _scouting(a, c, o: Dictionary) -> void:
	if not target.is_empty():
		_offer(a,c,o)
		return
	var areas := Scouts.areas(c)
	wish[0] = mini(wish[0],areas.size()-1)
	a.panel(94,214,560,698,"Send a scout","%d of %d on the road"%[o.tasks.size(),Scouts.places(c)])
	var lists := [areas,Scouts.LINES,Scouts.AGES]
	for i in 3:
		var step := func(by): _do(a,"Scouting",func(): wish[i] = posmod(wish[i]+by,lists[i].size()))
		var b = a.button(["Where","Who","Age"][i],276+i*92,step.bind(1),112,524,82)
		b.nudge = step
		b.sideways = true
		b.content = func(s,ink,active):
			Style.text(s,["Where","Who","Age"][i],Rect2(22,0,110,82),24,ink if active else SOFT)
			s.stepper(140,500,41,ink if active else LIME,10)
			Style.text(s,lists[i][wish[i]],Rect2(160,0,320,82),31,ink,true,Style.CENTRE)
		if i == 0: a.first = b
	var full: bool = o.tasks.size() >= Scouts.places(c)
	var go = a.button("Everybody is away" if full else "Send, back in %d round%s"%[Scouts.rounds_for(c),"" if Scouts.rounds_for(c) == 1 else "s"],560,_do.bind(a,"Scouting",func(): note = "The scout packs a bag." if Scouts.send(c,wish[0],wish[1],wish[2]) else "This search is already under way, or everybody is away."),112,524,74)
	go.strong = not full
	a.paint(94,654,560,250,func(s):
		for i in o.tasks.size():
			var t: Dictionary = o.tasks[i]
			Style.icon(s,"search",Vector2(44,30+i*70),30,LIME)
			Style.text(s,"%s, %s"%[Scouts.LINES[t.line],areas[mini(t.area,areas.size()-1)]],Rect2(76,8+i*70,460,32),25,WHITE)
			Style.text(s,"%s, back in %d"%[Scouts.AGES[t.age],t.left],Rect2(76,38+i*70,460,28),21,SOFT)
		if o.tasks.is_empty(): Style.prose(s,"Reports name players you can pay for and say what they may become. A better chief scout is faster and more exact.",Rect2(26,10,500,150),25,SOFT,4))
	report = clampi(report,0,maxi(0,o.reports.size()-1))
	if o.reports.is_empty():
		a.panel(672,214,1154,698,"Reports")
		a.paint(672,214,1154,698,func(s):
			Style.icon(s,"search",Vector2(577,260),130,Color(SOFT,.55))
			Style.text(s,"NO REPORTS YET",Rect2(40,360,1074,60),52,WHITE,true,Style.CENTRE)
			Style.text(s,"Send somebody on the road.",Rect2(40,422,1074,40),28,SOFT,false,Style.CENTRE))
		return
	var r: Dictionary = o.reports[report]
	a.panel(672,214,1154,698,"%s, %s"%[Scouts.LINES[r.line],areas[mini(r.area,areas.size()-1)].to_lower()],"Round %d   •   %s"%[r.week,Scouts.AGES[r.age].to_lower()])
	for i in r.rows.size():
		var row: Dictionary = r.rows[i]
		var at := Scouts.find(c,row.id)
		if at.is_empty(): continue
		var p: Dictionary = at[0].rosters[at[1]][at[2]]
		var ours := Scouts._ours(c,at)
		var club: int = c.Universe.offsets[at[0].league_id]+at[1]
		var kit = a.Kits.pair(club,club+1)[0]
		var why := "Plays for you" if ours else Scouts.wish(c,at[0],at[1],p)
		var b = a.row(p.name,690,274+i*122,1118,114,func():
			if ours: return
			target = {"id":p.id,"low":row.low,"high":row.high}
			share = 1.0
			partner = 0
			open(a,"Scouting"),func(s,ink,active):
			var quiet = ink if active else SOFT
			a.Face.paint(s,Rect2(10,0,114,114),a.faces,p,kit)
			Style.text(s,p.position,Rect2(140,14,70,40),30,ink if active else LIME,true)
			Style.person(s,p.name,Rect2(214,12,420,44),36,ink)
			a.home.paint_crest(s,club,Rect2(142,60,38,42))
			Style.text(s,a.selection.name_for(club),Rect2(190,60,330,42),25,quiet)
			Style.text(s,"%d years"%p.age,Rect2(530,60,110,42),25,quiet)
			Style.text(s,"MAY REACH",Rect2(660,14,150,26),20,quiet)
			Style.text(s,"%d–%d"%[row.low,row.high] if row.low != row.high else row.low,Rect2(660,42,150,56),42,ink,true)
			Style.text(s,"WORTH",Rect2(818,14,160,26),20,quiet)
			Style.text(s,"£"+Office.money(Scouts.value(p)),Rect2(818,42,170,56),38,ink if active else LIME,true)
			Style.rating(s,Rect2(1020,30,78,52),p.rating)
			if why != "": Style.text(s,why,Rect2(660,92,440,22),18,ink if active else GOLD))
		a.follow_faces(b)
	if o.reports.size() > 1:
		var turn := func(by): _do(a,"Scouting",func(): report = posmod(report+by,o.reports.size()))
		var b = a.button("Report    /    %d of %d"%[report+1,o.reports.size()],930,turn.bind(1),1290,536,72)
		b.nudge = turn

func _offer(a, c, _o: Dictionary) -> void:
	var at := Scouts.find(c,target.id)
	if at.is_empty() or Scouts._ours(c,at):
		target = {}
		open(a,"Scouting")
		return
	var p: Dictionary = at[0].rosters[at[1]][at[2]]
	var club: int = c.Universe.offsets[at[0].league_id]+at[1]
	var kit = a.Kits.pair(club,club+1)[0]
	var slots := Scouts.partners(c,p.position)
	a.stand(kit,94,214,470,698,.13,p)
	a.paint(94,214,470,698,func(s):
		Style.fade(s,Rect2(2,540,466,156),Style.blue("04102a00"),Style.blue("04102af0"),true)
		Style.person(s,p.name.to_upper(),Rect2(26,594,420,50),42,WHITE,true)
		Style.text(s,"%s   •   %s"%[p.position,a.selection.name_for(club)],Rect2(28,644,420,34),25,SOFT))
	a.panel(582,214,1244,698,"Make an offer","Window open" if c.Market.open(c) else "Rounds 1–3 and 12–14")
	a.stats(610,286,1190,130,[["Overall",p.rating],["May reach","%d–%d"%[target.low,target.high]],["Worth","£"+Office.money(Scouts.value(p))],["Your budget","£"+Office.money(c.budgets[c.club_id])]],4)
	if slots.is_empty():
		a.home.type(a,"Nobody in your squad can make room for this position.",620,520,30,1160,GOLD)
	else:
		partner = posmod(partner,slots.size())
		var out: Dictionary = c.squad()[slots[partner]]
		var turn := func(by): _do(a,"Scouting",func(): partner += by)
		var b = a.button("Goes the other way",450,turn.bind(1),610,1190,88)
		b.nudge = turn
		b.sideways = true
		b.content = func(s,ink,active):
			Style.text(s,"Goes the other way",Rect2(24,0,300,88),27,ink if active else SOFT)
			s.stepper(340,1150,44,ink if active else LIME,10)
			Style.text(s,"%s, %d years, overall %d"%[out.name,out.age,out.rating],Rect2(370,0,750,88),33,ink,true,Style.CENTRE)
		var offer := 10000*roundi(Scouts.value(p)*share/10000.0)
		var pay := func(by): _do(a,"Scouting",func(): share = clampf(share+by*.05,.6,1.6))
		var money = a.button("Your offer",552,pay.bind(1),610,1190,88)
		money.nudge = pay
		money.sideways = true
		money.content = func(s,ink,active):
			Style.text(s,"Your offer",Rect2(24,0,300,88),27,ink if active else SOFT)
			s.stepper(340,1150,44,ink if active else LIME,10)
			Style.text(s,"£%s   (%d%%)"%[Office.money(offer),roundi(share*100)],Rect2(370,0,750,88),38,ink,true,Style.CENTRE)
		a.paint(610,654,1190,70,func(s): Style.text(s,"Half of what %s is worth counts. You pay £%s."%[out.name,Office.money(Scouts.net(c,offer,slots[partner]))],Rect2(24,0,1150,60),27,SOFT))
		var send = a.button("Send the offer",740,func():
			var answer := Scouts.bid(c,target.id,share,slots[partner])
			note = answer.words
			if answer.ok: target = {}
			open(a,"Scouting"),610,1190,84)
		send.strong = c.Market.open(c)
		a.first = send
	a.button("Back to the reports",930,func():
		target = {}
		open(a,"Scouting"),442,400,72)

# ---- bids and the list ----

func _market(a, c, o: Dictionary) -> void:
	a.panel(94,214,1000,698,"Clubs that call","Rounds 1–3 and 12–14")
	if o.bids.is_empty():
		a.paint(94,274,1000,630,func(s):
			Style.icon(s,"transfer",Vector2(500,200),130,Color(SOFT,.55))
			Style.text(s,"THE PHONE IS QUIET",Rect2(40,290,920,60),48,WHITE,true,Style.CENTRE)
			Style.text(s,"Put somebody on the list and it will ring in the next window.",Rect2(40,350,920,40),27,SOFT,false,Style.CENTRE))
	for i in o.bids.size():
		var b: Dictionary = o.bids[i]
		var slot: int = c.squad().find_custom(func(q): return q.id == b.id)
		var at := Scouts.find(c,b.back)
		if slot < 0 or at.is_empty(): continue
		var p: Dictionary = c.squad()[slot]
		var q: Dictionary = at[0].rosters[at[1]][at[2]]
		var club: int = c.Universe.offsets[c.Universe.ids.find(b.key)]+b.n
		var y: int = 276+i*210
		var card = a.paint(112,y,964,200,func(s):
			Style.slab(s,Rect2(0,0,964,200),Color("ffffff14"),Color("ffffff08"),20)
			a.home.paint_crest(s,club,Rect2(20,20,72,78))
			Style.text(s,a.selection.name_for(club).to_upper(),Rect2(108,14,420,48),36,WHITE,true)
			Style.text(s,"want %s, %d years, overall %d"%[p.name,p.age,p.rating],Rect2(108,60,560,34),25,SOFT)
			Style.text(s,"In return %s, %d years, overall %d"%[q.name,q.age,q.rating],Rect2(24,112,640,34),25,WHITE)
			Style.text(s,"Worth £%s and £%s"%[Office.money(Scouts.value(p)),Office.money(Scouts.value(q))],Rect2(24,148,600,30),22,SOFT)
			Style.text(s,"£"+Office.money(b.fee),Rect2(690,18,254,76),64,LIME,true,Style.RIGHT))
		a.follow_faces(card)
		var yes = a.button("Accept",y+112,_do.bind(a,"Market",func(): note = "%s leaves for £%s."%[p.name,Office.money(b.fee)] if Scouts.sell(c,i,true) else "The deal is off."),792,134,72)
		yes.strong = true
		var no = a.button("Refuse",y+112,_do.bind(a,"Market",func():
			Scouts.sell(c,i,false)
			note = "You hang up."),934,134,72)
		a.chain([yes,no])
		if i == 0: a.first = yes
	a.panel(1112,214,714,698,"Transfer list","%d on it"%o.listed.size())
	var kit = a.club_kit()
	for i in 9:
		var p: Dictionary = c.squad()[page*9+i]
		var b = a.row(p.name,1130,272+i*60,678,55,_do.bind(a,"Market",func(): Scouts.list(c,p.id)),func(s,ink,active):
			a.Face.paint(s,Rect2(12,0,55,55),a.faces,p,kit)
			Style.text(s,p.position,Rect2(80,0,54,55),25,ink if active else LIME)
			Style.person(s,p.name,Rect2(140,0,250,55),27,ink)
			Style.text(s,"£"+Office.money(Scouts.value(p)),Rect2(396,0,120,55),25,ink if active else SOFT,false,Style.RIGHT)
			if p.id in o.listed: Style.text(s,"FOR SALE",Rect2(520,0,84,55),19,ink if active else GOLD,false,Style.RIGHT)
			Style.rating(s,Rect2(614,9,54,37),p.rating,Color.TRANSPARENT,26))
		b.chosen = p.id in o.listed
		a.follow_faces(b)
	a.button("Reserves" if page == 0 else "First eleven",824,func():
		page = 1-page
		open(a,"Market"),1130,678,64)
	a.button("Free agents",930,a.club_ui.agents.bind(a),442,330,72).mark = "people"

# ---- academy ----

func _academy(a, c, o: Dictionary) -> void:
	a.panel(94,214,1732,698,"Young players of "+c.club,"A new class in round %d"%maxi(4,c.rounds()/5))
	if o.youth.is_empty():
		a.paint(94,274,1732,630,func(s):
			Style.icon(s,"cap",Vector2(866,200),130,Color(SOFT,.55))
			Style.text(s,"THE NEXT CLASS IS STILL AT SCHOOL",Rect2(40,290,1652,60),48,WHITE,true,Style.CENTRE)
			Style.text(s,"Three players come up every season. A better head of youth brings better ones.",Rect2(40,350,1652,40),27,SOFT,false,Style.CENTRE))
	var kit = a.club_kit()
	var blur: int = 6-Office.stars(c,"youth")
	for i in o.youth.size():
		var p: Dictionary = o.youth[i]
		var slot := Scouts.seat(c,p)
		var b = a.row(p.name,112,276+i*104,1696,97,_do.bind(a,"Academy",func():
			var gone: String = c.squad()[slot].name if slot >= 0 else ""
			note = "%s joins the squad. %s is released."%[p.name,gone] if Scouts.promote(c,i) else "No reserve place in this position."),func(s,ink,active):
			var quiet = ink if active else SOFT
			a.Face.paint(s,Rect2(14,0,97,97),a.faces,p,kit)
			Style.text(s,p.position,Rect2(128,0,70,97),32,ink if active else LIME,true)
			Style.person(s,p.name,Rect2(204,8,460,46),36,ink)
			Style.text(s,"%d years, %s"%[p.age,p.nation],Rect2(205,54,460,32),24,quiet)
			Style.text(s,"May reach %d–%d"%[clampi(p.potential-blur,p.rating,99),mini(99,p.potential+blur)],Rect2(690,0,280,97),29,ink)
			if slot >= 0: Style.text(s,"for %s, %d"%[c.squad()[slot].name,c.squad()[slot].rating],Rect2(990,0,400,97),25,quiet)
			Style.text(s,"MOVE UP",Rect2(1400,0,150,97),30,ink if active else LIME,true,Style.RIGHT)
			Style.rating(s,Rect2(1590,22,80,52),p.rating))
		a.follow_faces(b)
		if i == 0: a.first = b

# ---- jobs and the career ----

func _jobs(a, c, o: Dictionary) -> void:
	var idle := Office.idle(c)
	a.panel(94,214,1090,698,"Without a club" if idle else "Clubs without a manager","You left %s"%o.out.club if idle else "New ones every six rounds",Style.CORAL if idle else LIME)
	var jobs := Office.vacancies(c)
	for i in jobs.size():
		var j: Dictionary = jobs[i]
		var can := Office.wanted(c,j)
		var b = a.row(j.club,112,276+i*104,1054,97,func():
			if not can:
				note = "%s want a bigger name."%j.club
				open(a,"Jobs")
			elif idle or note_job == j.club:
				note_job = ""
				if Office.take(c,i): a.hub()
				else: open(a,"Jobs")
			else:
				# Leaving a club takes a second press.
				note_job = j.club
				_do(a,"Jobs",func(): note = "Press again to leave %s for %s."%[c.club,j.club]),func(s,ink,active):
			var quiet = ink if active else SOFT
			a.home.paint_crest(s,j.id,Rect2(22,10,70,76))
			Style.text(s,j.club.to_upper(),Rect2(112,8,520,48),38,ink if can else Style.MUTE,true)
			Style.text(s,c.Universe.titles[c.Universe.ids.find(j.key)],Rect2(113,54,520,32),24,quiet)
			Style.text(s,"strength %d"%roundi(j.strength),Rect2(640,0,150,97),25,quiet)
			Style.text(s,("SURE?" if note_job == j.club else "TAKE OVER") if can else "Wants a bigger name",Rect2(790,0,240,97),32 if can else 24,(ink if active else LIME) if can else Style.MUTE,can,Style.RIGHT))
		if i == 0: a.first = b
	a.panel(1202,214,624,698,c.manager_name if c.manager_name != "" else "You","Career")
	var input = a.text_input(c.manager_name if c.manager_name != "" else "Your name",1220,276,588)
	input.text = c.manager_name
	input.max_length = 24
	input.placeholder_text = "Your name"
	var keep := func(_x = null):
		c.manager_name = input.text.strip_edges().left(24)
		c._save()
	input.text_submitted.connect(keep)
	input.focus_exited.connect(keep)
	var fresh: bool = c.season == 1 and c.week == 1 and o.spells.size() == 1
	var ground := func(by): _do(a,"Jobs",func():
		if not fresh: return
		if o.background == 0: o.rep -= 8
		o.background = posmod(o.background+1+by,4)-1
		if o.background == 0: o.rep += 8
		c._save())
	var past = a.button("Background",356,ground.bind(1),1220,588,88)
	past.nudge = ground
	past.content = func(s,ink,active):
		var now: Array = Office.BACKGROUNDS[o.background] if o.background >= 0 else ["No special background","Can be chosen before the first match"]
		Style.text(s,now[0],Rect2(22,8,540,40),31,ink,true)
		Style.text(s,now[1],Rect2(22,48,540,30),22,ink if active else SOFT)
	var dress := func(by): _do(a,"Jobs",func():
		o.suit = posmod(o.suit+by,Suit.SETS.size())
		c._save())
	var suit = a.button("Suit",454,dress.bind(1),1220,588,70)
	suit.nudge = dress
	suit.sideways = true
	suit.content = func(s,ink,active):
		Style.text(s,"Suit",Rect2(22,0,120,70),26,ink if active else SOFT)
		s.stepper(170,566,35,ink if active else LIME,10)
		Style.text(s,Suit.SETS[o.suit][0],Rect2(190,0,356,70),30,ink,true,Style.CENTRE)
	a.paint(1202,536,624,370,func(s):
		var sum := [0,0,0,0]
		for spell in o.spells:
			sum[0] += spell.w
			sum[1] += spell.d
			sum[2] += spell.l
			sum[3] += spell.cups
		var games: int = sum[0]+sum[1]+sum[2]
		Style.text(s,"%d matches   •   %d won (%d%%)   •   %d title%s"%[games,sum[0],roundi(100.0*sum[0]/maxi(1,games)),c.titles+sum[3],"" if c.titles+sum[3] == 1 else "s"],Rect2(22,0,580,40),25,WHITE)
		for i in mini(5,o.spells.size()):
			var spell: Dictionary = o.spells[i]
			var y: int = 48+i*64
			s.draw_rect(Rect2(18,y,588,58),Color("ffffff0c"))
			a.home.paint_crest(s,spell.id,Rect2(28,y+8,40,43))
			Style.text(s,spell.club,Rect2(82,y+2,300,32),25,WHITE)
			Style.text(s,"%d–%02d"%[2025+spell["from"][0],(2026+spell["from"][0])%100]+("" if not spell.has("to") else " to %d–%02d"%[2025+spell.to[0],(2026+spell.to[0])%100]),Rect2(82,y+32,300,24),19,SOFT)
			Style.text(s,"%d W  %d D  %d L"%[spell.w,spell.d,spell.l],Rect2(390,y,206,58),24,SOFT,false,Style.RIGHT))
	if not idle: a.button("Sure? Leave without a new club" if note_job == "leave" else "Resign",930,func():
		if note_job == "leave":
			note_job = ""
			Office.resign(c)
			open(a,"Jobs")
		else:
			note_job = "leave"
			open(a,"Jobs"),1386,440,72)

var note_job := ""	# what has been pressed once and needs a second press
