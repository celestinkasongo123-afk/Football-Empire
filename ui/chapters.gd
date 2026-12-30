extends RefCounted
## The Storyline tab of "My story": what is running, the book of everything that has
## happened and the collection of great moments. The engine is career/saga.gd.

const Style = preload("res://ui/style.gd")
const Saga = preload("res://career/saga.gd")
const Pictures = preload("res://ui/pictures.gd")
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const NAVY = Style.NAVY
const GOLD = Style.GOLD
const ROWS := 9
static var LIME: Color:
	get: return Style.LIME
static var shelf := false	# the collection instead of the book

static func page(o, a, c) -> void:
	Saga.of(c)
	if shelf: _shelf(o,a,c)
	else: _now(o,a,c)
	var all := Saga.shelf(c)
	var have: int = all.filter(func(f): return f.done).size()
	a.button("Storyline and book" if shelf else "Great moments    %d / %d"%[have,all.size()],930,func():
		shelf = not shelf
		o.page = 0
		o.open(a,"Storyline"),442,470,72)

static func _when(row: Dictionary) -> String: return "%d–%02d, round %d"%[2025+int(row.season),(2026+int(row.season))%100,row.week]

static func _watch(o, a, row: Dictionary) -> void:
	a.cinema.run(a,row,func(): o.open(a,"Storyline"),true)

static func _now(o, a, c) -> void:
	var s_ := Saga.of(c)
	var rows := Saga.running(c)
	a.panel(94,214,1010,698,"What is happening","It grows out of what you do on the pitch" if rows.size() else "")
	if rows.is_empty():
		var last: Dictionary = s_.book[0] if s_.book.size() else {}
		a.paint(94,276,1010,636,func(s):
			Style.icon(s,"star",Vector2(505,130),92,LIME)
			Style.text(s,"IT IS QUIET AROUND YOU",Rect2(0,196,1010,70),52,WHITE,true,Style.CENTRE)
			Style.prose(s,"Play. The next chapter begins with what you do: a run of goals or a long silence, a place in the team or on the bench, a title race, a fight at the bottom, a big transfer, a match against an old club.",Rect2(135,276,740,150),29,SOFT,4)
			if not last.is_empty():
				s.draw_rect(Rect2(135,452,740,2),Color("ffffff22"))
				Style.text(s,"LAST CHAPTER",Rect2(135,470,740,30),23,LIME)
				Style.text(s,last.title,Rect2(135,500,740,46),36,WHITE,true)
				Style.prose(s,last.text,Rect2(135,548,740,76),24,SOFT,2))
	for i in mini(5,rows.size()):
		var r: Dictionary = rows[i]
		var step: float = [616.0,310.0,206.0,154.0,123.0][mini(rows.size(),5)-1]
		var card = a.paint(112,284+i*step,974,step-10,_card.bind(a,c,r,rows.size()))
		if rows.size() == 1: a.desk.developed.connect(card.queue_redraw.unbind(1))
	# The book.
	var book: Array = s_.book
	a.panel(1122,214,704,698,"Your book","%d chapter%s"%[book.size(),"" if book.size() == 1 else "s"])
	if book.is_empty(): a.home.type(a,"The first page is still empty.",1140,520,29,668,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
	o.page = clampi(o.page,0,maxi(0,(book.size()-1)/ROWS))
	for i in mini(ROWS,book.size()-o.page*ROWS):
		var row: Dictionary = book[o.page*ROWS+i]
		var plan: Dictionary = Saga.plans.get(row.key,{})
		if plan.is_empty(): continue
		var film: bool = plan.has("show")
		var b = a.row(row.title,1138,274+i*63,672,58,_watch.bind(o,a,row),func(s,ink,active):
			Style.icon(s,plan.icon,Vector2(36,29),32,ink if active else GOLD if plan.get("feat",false) else LIME)
			Style.text(s,row.title,Rect2(72,2,520,32),26,ink)
			Style.text(s,(plan.kicker.capitalize() if plan.get("loose",false) else plan.name if not plan.get("feat",false) else "Prologue" if plan.on == "start" else "Great moment")+"   •   "+_when(row)+"   •   "+str(row.get("club","")),Rect2(72,30,520,25),19,ink if active else SOFT)
			Style.text(s,"WATCH" if film else "READ",Rect2(580,0,74,58),21,ink if active else LIME if film else Style.MUTE,true,Style.RIGHT))
		if i == 0: a.first = b
	if book.size() > ROWS: a.button("Older chapters" if (o.page+1)*ROWS < book.size() else "Newest chapters",846,func():
		o.page = o.page+1 if (o.page+1)*ROWS < book.size() else 0
		o.open(a,"Storyline"),1138,672,54)

## A running storyline: chapter, words and what is at stake.
static func _card(s, a, c, r: Dictionary, many: int) -> void:
	var large := many == 1
	var small := many > 2
	var area := Rect2(Vector2.ZERO,s.size)
	var tone: Color = Pictures.colours(a,c.club).one
	Style.slab(s,area,Color(tone.darkened(.35),.62),Color("ffffff08"),20)
	var tight := many > 3	# only what it is called and what is at stake
	var y := 4.0 if tight else 10.0 if small else 26.0
	if large:
		# The picture of the chapter, as the papers have it.
		var specs := Pictures.of(a,{"text":r.title+".","kind":"saga %s %d"%[r.id,r.step] if a.Newsroom.book.has("saga %s %d"%[r.id,r.step]) else "other","x":{"p":c.squad()[9].name,"who":c.squad()[9].id,"c":c.club},"season":c.season,"week":mini(c.week,c.rounds())},1)
		if specs.size():
			Pictures.paint(a,s,specs[0],Rect2(0,0,area.size.x,310))
			Style.fade(s,Rect2(0,120,area.size.x,190),Color("0a143000"),Color("0a1430f0"),true)
		y = 326.0
	Style.icon(s,r.icon,Vector2(44,y+18),42,GOLD)
	Style.text(s,r.name.to_upper(),Rect2(82,y,560,36),28,GOLD,true)
	for k in r.steps: Style.slab(s,Rect2(area.size.x-30-(r.steps-k)*46,y+12,38,12),LIME if k <= r.step else Color("ffffff30"),null,0,12*Style.SLANT)
	Style.text(s,"CHAPTER %d"%(r.step+1),Rect2(area.size.x-230-r.steps*46,y,190,36),23,SOFT,false,Style.RIGHT)
	Style.text(s,r.title.to_upper(),Rect2(24,y+(32 if small else 36),area.size.x-48,60 if not small else 46),36 if small else 48,WHITE,true)
	if not tight: Style.prose(s,r.text,Rect2(26,y+(76 if small else 100),area.size.x-60,76),22 if small else 26,SOFT.lightened(.25),2)
	if not r.has("stake"): return
	var line := area.size.y-(32 if tight else 46 if small else 58)
	Style.text(s,r.stake.text,Rect2(26,line-10,640,34),22 if tight else 25,WHITE)
	Style.text(s,"%d / %d"%[r.stake.now,r.stake.of] if not r.stake.down else "now %d"%r.stake.now,Rect2(area.size.x-240,line-10,214,34),28,LIME,true,Style.RIGHT)
	Style.meter(s,Rect2(26,line+(21 if tight else 24 if small else 28),area.size.x-52,9 if small else 12),Saga.share(r.stake),LIME)

## Great moments: what has happened and what still can.
static func _shelf(o, a, c) -> void:
	var all := Saga.shelf(c)
	a.panel(94,214,1732,698,"Great moments","They happen once. Each has a scene of its own")
	var tall := ceili(all.size()/3.0)
	var step := minf(62.0,618.0/tall)
	for i in all.size():
		var f: Dictionary = all[i]
		var x := 112+(i/tall)*568
		var job := func(s, ink, active):
			var h := step-6
			var tone: Color = ink if active else GOLD if f.done else Color(SOFT,.4) if f.gone else SOFT
			Style.icon(s,"star" if f.done else "target",Vector2(32,h*.5),30,tone)
			Style.text(s,f.name,Rect2(62,0,330,h*.60),25,ink if active else WHITE if f.done else tone)
			Style.text(s,f.how,Rect2(62,h*.50,400,h*.5),19,ink if active else Color(SOFT,.45) if f.gone else SOFT)
			if f.done: Style.text(s,"WATCH" if not f.page.is_empty() else "DONE",Rect2(440,0,104,h),21,tone,true,Style.RIGHT)
			elif f.gone: Style.text(s,"TOO LATE",Rect2(440,0,104,h),19,tone,true,Style.RIGHT)
		if f.done and not f.page.is_empty():
			var b = a.row(f.name,x,276+(i%tall)*step,556,step-6,_watch.bind(o,a,f.page),job)
			if a.first == null or i == 0 or not a.first.has_meta("moment"): a.first = b
			b.set_meta("moment",true)
		else:
			a.paint(x,276+(i%tall)*step,556,step-6,func(s):
				Style.slab(s,Rect2(0,0,556,step-6),Color("ffffff0d"),Color("ffffff05"),12)
				job.call(s,SOFT,false))
