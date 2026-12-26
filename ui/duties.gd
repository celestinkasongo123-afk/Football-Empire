extends RefCounted
## Set-piece takers: who has each job, and how to get it or give it.

const Style = preload("res://ui/style.gd")
const Duties = preload("res://career/duties.gd")
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const ICONS = {"penalty":"target","free":"ball","corner":"tactics"}
static var LIME: Color:
	get: return Style.LIME

var way_back: Callable

func open(a, back: Callable, focus := ""):
	way_back = back
	var c = a.career
	var manager: bool = c.mode=="manager"
	a.clear("duties")
	a.header("Set pieces    /    "+("Choose who takes them for %s"%c.club if manager else "Your manager decides at %s"%c.club),"Back")
	var takers: Dictionary = Duties.order(c)
	var side: Array = c.Medical.arranged(c,c.club_id).slice(1,11)
	var kit = a.club_kit()
	var tone = a.home.tone_of(a)
	var first
	for n in 3:
		var job: String = Duties.JOBS[n]
		var x = 94+n*586
		var who := {}
		for p in side: if p.id==takers.get(job,-1): who = p
		if who.is_empty(): who = side[8]
		a.panel(x,214,560,698,Duties.NAMES[job],"%d"%roundi(Duties.skill(who,job)))
		a.follow_faces(a.paint(x,274,560,300,func(s):
			Style.fade(s,Rect2(2,0,556,300),Color(tone,.45),Color(tone,.06),true)
			a.Face.paint(s,Rect2(150,6,260,260),a.faces,who,kit)
			Style.slab(s,Rect2(24,236,512,58),Style.blue("0f2f63f2"),Style.blue("07193af2"),0,58*Style.SLANT)
			Style.text(s,who.name.to_upper(),Rect2(48,236,464,58),40,WHITE,true,Style.CENTRE)))
		if manager:
			var list = side.filter(func(p): return p.position!="GK")
			list.sort_custom(func(p,q): return Duties.skill(p,job)>Duties.skill(q,job))
			list = list.slice(0,4)
			for k in list.size():
				var p = list[k]
				var b = a.button(p.name,590+k*78,choose.bind(a,back,job,p.id),x+16,528,70)
				b.chosen = p.id==who.id
				b.content = func(s,ink,active):
					Style.text(s,p.name,Rect2(24,0,350,70),30,ink)
					Style.text(s,p.position,Rect2(376,0,60,70),24,Color(ink,.8) if active else SOFT,false,Style.CENTRE)
					Style.text(s,roundi(Duties.skill(p,job)),Rect2(430,0,56,70),34,ink,true,Style.RIGHT)
					if p.id==who.id: Style.check(s,Vector2(506,35),true,11)
				if first==null or (job==focus and p.id==who.id): first = b
		else: first = _ask(a,back,c,job,x,takers,first,focus)
	var done = a.button("Back",930,back,94,330,72)
	if not manager and Duties.spoken(c) and c.squad()[9].get("feedback","")!="":
		a.paint(442,930,1384,72,func(s):
			Style.icon(s,"talk",Vector2(38,36),46,LIME)
			Style.text(s,"\u201c%s.\u201d"%c.squad()[9].feedback.trim_suffix("."),Rect2(84,0,1290,72),30,WHITE))
	a.first = first if first!=null else done
	a.first.grab_focus()

func _ask(a,back,c,job,x,takers,first,focus):
	var p = c.squad()[9]
	if c.Keeper.mine(c):
		a.paint(x,584,560,230,func(s): Style.prose(s,{"penalty":"You wait at the other end. Your turn comes when they get one.","free":"You set the wall when it is on the other side.","corner":"You stay on the halfway line, in case it comes back."}.get(job,""),Rect2(28,28,504,120),29,SOFT,3))
		return first
	var yours: bool = takers.get(job,-1)==p.id
	var own := Duties.skill(p,job)
	var price := Duties.price(c,job)
	a.paint(x,584,560,230,func(s):
		Style.text(s,"You",Rect2(28,0,200,36),26,SOFT)
		Style.text(s,roundi(own),Rect2(430,-4,102,44),40,LIME if yours else WHITE,true,Style.RIGHT)
		Style.meter(s,Rect2(28,44,504,12),own/100.0)
		if yours: Style.prose(s,"The manager trusts you with these.",Rect2(28,78,504,80),28,WHITE,2)
		else:
			Style.text(s,"Trust",Rect2(28,76,200,36),26,SOFT)
			Style.text(s,"%d / %d"%[c.trust,price],Rect2(330,72,202,44),40,LIME if c.trust>=price else WHITE,true,Style.RIGHT)
			Style.meter(s,Rect2(28,120,504,12),minf(1,c.trust/float(price)),LIME if c.trust>=price else Style.GOLD)
		var record = {"penalty":"Scored %d of %d"%[p.get("pen_goals",0),p.get("pens",0)] if p.get("pens",0)>0 else "None taken yet","free":"Goals from free kicks    %d"%p.get("free_goals",0),"corner":""}[job]
		Style.text(s,record,Rect2(28,150,504,36),25,SOFT))
	if yours: return first
	if Duties.spoken(c):
		a.paint(x,822,560,80,func(s): Style.prose(s,"You have spoken to the manager this round.",Rect2(28,4,504,76),25,SOFT,2))
		return first
	var b = a.button("Ask for them",826,func():
		Duties.ask(c,job)
		open(a,back,job),x+16,528,72)
	b.strong = true
	return b if first==null or job==focus else first

func choose(a,back,job,id):
	Duties.pick(a.career,job,id)
	open(a,back,job)
