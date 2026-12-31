extends RefCounted
## The page of a week: seven days side by side, what the club wants and what the
## player does with the afternoons. Days are lived one by one or all at once.

const Style = preload("res://ui/style.gd")
const Week = preload("res://career/week.gd")
const Story = preload("res://career/story.gd")
const Skills = preload("res://career/skills.gd")
const Agenda = preload("res://career/agenda.gd")
const ICONS := {"train":"cone","recovery":"heart","tactics":"tactics","final":"whistle","off":"clock","rehab":"heart","alone":"ball","school":"file","cup":"trophy","nation":"globe","camp":"globe","match":"stadium"}
const NAMES := {"fans":"Supporters","mates":"Team mates","press":"Media","trust":"Manager","friend":"Friend","mentor":"Mentor","kid":"Student","agent":"Agent","family":"Family","form":"Form","fitness":"Fitness","money":"Money","xp":"Experience"}
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const GOLD = Style.GOLD
static var LIME: Color:
	get: return Style.LIME
var day := -1	# chosen day, counted before the match
var told := -1	# day that has just been lived
var hint := ""	# activity under the cursor
var strip: Control

func open(a, keep := false) -> void:
	var c = a.career
	if not Week.active(c):
		a.hub()
		return
	if not a.Nations.summer(c).is_empty() and a.summer_ui.wanted(c):
		# Between the seasons the days belong to the tournaments of the summer.
		a.summer_ui.open(a)
		return
	var left := Week.ahead(c)
	if not keep: told = -1
	var free := Week.slots(c)
	if day not in free or Week.over(c,day):
		day = -1
		for b in free: if day < 0 and not Week.over(c,b): day = b
	a.clear("week")
	var end: Dictionary = Agenda.last(c)
	a.header("This week    /    "+("Without a club" if end.is_empty() else "%s %s%s"%["against" if end.home else "away at",end.other," U18" if end.kind == "academy" else ""]))
	_state(a,c)
	var size := Week.length(c)
	var wide := (1732.0-10*(size-1))/size
	for i in size:
		var before := size-1-i
		_card(a,c,before,Rect2(94+i*(wide+10),262,wide,286))
	_also(a,c)
	if told >= 0: _diary(a,c)
	elif day >= 0: _choices(a,c)
	else: _ready(a,c)
	var foot := [a.button("Career hub",930,a.hub,94,250,72),a.button("Agenda",930,a.agenda_ui.open.bind(a,"week"),356,220,72)]
	foot[1].mark = "calendar"
	var plays := Week.sessions(c).filter(func(p): return p.goes == 0)
	if told >= 0 and plays.size():
		# The next day can be played right from the diary.
		var plan: Dictionary = plays[0]
		var b = a.button("Play %s: %s"%[Week.weekday(c,plan.before),a.drills_ui.Drills.LIST[plan.kind][0].capitalize()],930,_play.bind(a,plan),588,520,72)
		b.mark = "ball"
		foot.append(b)
	elif free.size() and not c.Contract.unattached(c):
		var now := Week.which(c)
		var step := func(by):
			var next := posmod(now+by,Week.PRESETS.size()+1) if now >= 0 else 0 if by > 0 else Week.PRESETS.size()
			if next < Week.PRESETS.size() and Week.PRESETS[next][0] == "New position" and c.Roles.learning(c) == "": next = posmod(next+by,Week.PRESETS.size()+1)
			if next < Week.PRESETS.size(): Week.preset(c,next)
			else: Week.forget(c)
			told = -1
			open(a)
			_focus(a,"Plan")
		var plan = a.button("Plan",930,step.bind(1),588,520,72)
		plan.nudge = step
		plan.sideways = true
		plan.content = func(s,ink,active):
			Style.text(s,"Every week",Rect2(20,0,130,72),24,ink if active else SOFT)
			s.stepper(150,500,36,ink if active else LIME,10)
			Style.text(s,Week.PRESETS[now][0] if now in range(Week.PRESETS.size()) else "Your own" if now < 0 else "The club decides",Rect2(172,0,306,72),30,ink,true,Style.CENTRE)
		foot.append(plan)
	if left.size():
		var game: Dictionary = Agenda.on(c,left[0])
		var one
		if not game.is_empty() and not game.done:
			# A match day is played, not lived.
			one = a.button("Play "+Week.weekday(c,left[0]),930,a.agenda_ui.play.bind(a,game.fixture),1120,340,72)
			one.mark = "stadium"
		else: one = a.button("Live "+Week.weekday(c,left[0]),930,_live.bind(a),1120,340,72)
		one.strong = told < 0
		foot.append(one)
		foot.append(a.button("On to match day",930,_all.bind(a),1472,354,72))
		if told >= 0 or day < 0: a.first = one
	else:
		var go = a.button("Match day",930,a.hub,1472,354,72)
		go.strong = true
		foot.append(go)
		a.first = go
	a.chain(foot)
	if a.first: a.first.grab_focus()

func back(a) -> void: a.hub()

## What else is on, the important things first. All of it is in the agenda.
func _also(a, c) -> void:
	var rows: Array = Agenda.events(c)
	for i in rows.size(): rows[i].at = i
	rows.sort_custom(func(x,y): return _weight(x) > _weight(y) if _weight(x) != _weight(y) else x.at < y.at)
	var shown := mini(4,rows.size())
	var wide := (1732.0-190.0-10.0*shown)/maxf(1,shown)
	for i in shown:
		var row: Dictionary = rows[i]
		a.row("%s. %s. %s"%[Week.weekday(c,row.before),row.title,row.text],94+i*(wide+10),554,wide,44,a.agenda_ui.go.bind(a,row) if row.go != "" else a.agenda_ui.open.bind(a,"week"),func(s,ink,active):
			var tone: Color = ink if active else {"gold":GOLD,"alarm":Style.CORAL,"quiet":Style.MUTE}.get(row.tone,LIME)
			Style.icon(s,row.icon,Vector2(24,22),24,tone)
			Style.text(s,Week.weekday(c,row.before).left(3).to_upper(),Rect2(44,0,44,44),22,tone,true)
			Style.text(s,row.title,Rect2(88,0,s.size.x-100,44),21,ink))
	if rows.is_empty(): a.paint(94,554,1532,44,func(s): Style.text(s,"Nothing else on this week.",Rect2(16,0,1500,44),23,Style.MUTE))
	var games: int = Agenda.matches(c).size()
	a.row("Agenda, everything this week",1642,554,184,44,a.agenda_ui.open.bind(a,"week"),func(s,ink,active):
		Style.text(s,"All dates  %d"%(rows.size()+games+1),Rect2(16,0,140,44),23,ink if active else LIME)
		Style.chevron(s,Vector2(168,22),7,ink if active else LIME))

## The weather of a day: at the ground where a match is played, else at home.
static func _air(a, c, before: int, game: Dictionary) -> Dictionary:
	if a.options.climate == 1: return {}
	var Climate = a.options.Climate
	if before > 0 and not game.is_empty(): return {} if game.done or game.fixture.is_empty() else Climate.of_match(c,game.fixture)
	if before > 0: return Climate.at_home(c,before)
	var end: Dictionary = Agenda.last(c)
	return {} if end.is_empty() or end.out and end.fixture.is_empty() and end.kind == "academy" else Climate.of_match(c,end.fixture)

static func _weight(row: Dictionary) -> int: return {"alarm":3,"gold":2,"quiet":0}.get(row.tone,1)*10+int(row.icon in ["star","globe"])

func _focus(a, name: String) -> void:
	for b in a.canvas.get_children(): if b is Button and not b.is_queued_for_deletion() and b.text == name: b.grab_focus()

func _touch(c) -> void:
	# From the first look on the club keeps an eye on the week.
	if not Week.planned(c): Week.set_act(c,1,"free")

## On to the training ground. A look at the drill counts as interest in the week.
func _play(a, plan: Dictionary) -> void:
	_touch(a.career)
	a.drills_ui.play(a,plan)

func _live(a) -> void:
	var c = a.career
	_touch(c)
	var left := Week.ahead(c)
	if left.is_empty(): return
	told = left[0]
	Week.live(c,told)
	c._save()
	open(a,true)

func _all(a) -> void:
	var c = a.career
	_touch(c)
	for b in Week.ahead(c): Week.live(c,b)
	c._save()
	told = -1
	open(a)

## Fitness now and on match day, form, and what is prepared for the match.
func _state(a, c) -> void:
	var then := Week.forecast(c)
	var ready: Dictionary = Week.boost(c)
	a.paint(94,206,1732,48,func(s):
		Style.slab(s,Rect2(0,0,1732,46),Color("ffffff12"),Color("ffffff08"),12)
		Style.text(s,"Fitness",Rect2(20,0,90,46),24,SOFT)
		Style.text(s,c.fitness,Rect2(106,0,56,46),30,WHITE,true)
		Style.meter(s,Rect2(168,18,170,11),c.fitness/100.0,Color("49c96d") if c.fitness > 70 else Style.CORAL)
		Style.text(s,"on match day",Rect2(360,0,130,46),23,SOFT)
		Style.text(s,then,Rect2(492,0,60,46),30,Color("5ce08a") if then >= 85 else GOLD if then >= 68 else Style.CORAL,true)
		Style.text(s,"Form",Rect2(590,0,60,46),24,SOFT)
		Style.text(s,"%.1f"%c.form,Rect2(652,0,60,46),30,Style.score(c.form),true)
		Style.text(s,"Trust",Rect2(740,0,60,46),24,SOFT)
		Style.text(s,c.trust,Rect2(804,0,60,46),30,WHITE,true)
		var words: String = "Ready for the match: "+", ".join(ready.keys().map(func(id): return Skills.LIST[id][0].to_lower())) if ready.size() else "What you prepare helps in the next match only."
		Style.text(s,words,Rect2(900,0,812,46),24,GOLD if ready.size() else Style.MUTE,false,Style.RIGHT))

func _card(a, c, before: int, area: Rect2) -> void:
	var plan := Week.club(c,before)
	var kind: String = plan[0]
	var lived := before > 0 and Week.lived(c,before)
	var gone := before > 0 and not lived and Week.over(c,before)	# passed without a plan
	var done: Dictionary = Week.diary(c).get(before,{})
	var id := Week.real(c,before) if before > 0 else ""
	var blocked: String = Week.why(c,before,Week.act(c,before)) if before > 0 and Week.planned(c) else ""
	var today := Week.ahead(c).slice(0,1) == [before]
	var game: Dictionary = Agenda.on(c,before) if before > 0 else {}
	var end: Dictionary = Agenda.last(c) if before == 0 else {}
	var air: Dictionary = _air(a,c,before,game)
	var job := func(s,ink,active):
		var quiet: Color = ink if active else SOFT
		var w: float = s.size.x
		if (lived or gone) and not active: s.draw_rect(Rect2(0,0,w,s.size.y),Color("00000040"))
		Style.text(s,Week.weekday(c,before).left(3).to_upper(),Rect2(16,8,90,40),32,ink if active else LIME if today else WHITE,true)
		Style.text(s,Week.label(c,before),Rect2(w-116,10,100,36),23,quiet,false,Style.RIGHT)
		s.draw_rect(Rect2(16,52,w-32,1.5),Color(ink,.25))
		if not air.is_empty():
			var mid: float = w*.5-(6 if w > 260 else 2)
			Style.icon(s,air.icon,Vector2(mid-16,28),26,ink if active else Style.sky_tone(air.icon))
			Style.text(s,"%d°"%air.temp,Rect2(mid,10,56,36),22,quiet)
		if before == 0:
			if end.is_empty():
				Style.icon(s,"clock",Vector2(w*.5,130),70,quiet)
				Style.text(s,"NEXT WEEK",Rect2(10,190,w-20,44),34,ink,true,Style.CENTRE)
				return
			a.home.paint_crest(s,c.kit_id(end.club),Rect2(w*.5-40,62,80,86))
			Style.text(s,end.other+(" U18" if end.kind == "academy" else ""),Rect2(10,152,w-20,28),23,ink,false,Style.CENTRE)
			Style.text(s,"MATCH DAY",Rect2(10,178,w-20,38),32,ink if active else GOLD,true,Style.CENTRE)
			Style.text(s,("Academy   •   " if end.kind == "academy" else "")+("At home" if end.home else "Away"),Rect2(10,212,w-20,26),20,quiet,false,Style.CENTRE)
			var ready: bool = Agenda.next(c).is_empty() and not end.out
			Style.text(s,("Without you" if end.out else "Play" if ready else "After the other matches")+("   •   "+a.options.Climate.clock(air.hour) if air.has("hour") and w > 200 else ""),Rect2(10,244,w-20,28),21,ink if active else LIME if ready else SOFT,ready,Style.CENTRE)
			return
		if not game.is_empty():
			a.agenda_ui.card(a,c,game,s,ink,active)
			return
		Style.icon(s,ICONS[kind],Vector2(38,86),34,ink if active else Color("8fd0ff") if kind == "camp" else quiet)
		Style.prose(s,plan[1],Rect2(64,62,w-76,60),24 if plan[1].length() < 20 else 21,ink,2)
		if gone:
			Style.text(s,"Behind you",Rect2(16,132,w-32,36),22,quiet)
			Style.check(s,Vector2(w-34,s.size.y-32),true,14)
			return
		if lived:
			if done.has("morning"): preload("res://ui/drills.gd").medal(s,Vector2(w-30,148),11,done.morning[1])
			if done.has("afternoon"): preload("res://ui/drills.gd").medal(s,Vector2(28,s.size.y-38),11,done.afternoon[1])
			Style.icon(s,{"good":"star","bad":"clock"}.get(done.get("mark",""),"ball"),Vector2(34,150),24,GOLD if done.get("mark","") == "good" else Style.CORAL if done.get("mark","") == "bad" else quiet)
			Style.text(s,{"good":"Strong session","bad":"Weak session","ok":"Solid session"}.get(done.get("mark",""),"Done"),Rect2(54,132,w-64,36),22,quiet)
			Style.text(s,Week.title(c,done.act),Rect2(16,180,w-32,38),25,ink)
			if done.has("up"): Style.text(s,done.up,Rect2(16,214,w-32,34),25,ink if active else LIME,true)
			Style.check(s,Vector2(w-34,s.size.y-32),true,14)
			return
		Style.text(s,"YOUR AFTERNOON",Rect2(16,126,w-32,26),19,quiet)
		for i in 2:
			var seen := Week.played(c,before,["morning","afternoon"][i])
			if not seen.is_empty(): preload("res://ui/drills.gd").medal(s,Vector2(w-26,[92,160][i]),11,seen.medal)
		Style.icon(s,Week.ACTS[id][1],Vector2(w*.5,182),50,ink if active else Style.MUTE if id == "free" else LIME)
		Style.prose(s,Week.title(c,id),Rect2(14,212,w-28,56),24,ink,2)
		if blocked not in ["","full"]: Style.text(s,"%s: %s"%[Week.title(c,Week.act(c,before)),blocked.to_lower()],Rect2(14,s.size.y-24,w-28,22),16,ink if active else Style.CORAL)
	if before == 0 or not game.is_empty():
		var play: bool = not end.is_empty() and not end.out if before == 0 else not game.done
		if not play:
			a.paint(area.position.x,area.position.y,area.size.x,area.size.y,func(s):
				Style.slab(s,Rect2(Vector2.ZERO,area.size),Color(GOLD,.20),Color(GOLD,.05),18)
				job.call(s,WHITE,false))
			return
		var go = a.row("%s, %s against %s"%[Week.weekday(c,before),end.name if before == 0 else game.name,end.other if before == 0 else game.other],area.position.x,area.position.y,area.size.x,area.size.y,
			a.agenda_ui.final.bind(a) if before == 0 else a.agenda_ui.play.bind(a,game.fixture),func(s,ink,active):
			if not active: Style.slab(s,Rect2(Vector2.ZERO,area.size),Color(GOLD,.26),Color(GOLD,.06),18)
			job.call(s,ink,active))
		go.set_meta("match",before)
		return
	if gone:
		a.paint(area.position.x,area.position.y,area.size.x,area.size.y,func(s):
			Style.slab(s,Rect2(Vector2.ZERO,area.size),Color("ffffff0c"),Color("ffffff06"),18)
			job.call(s,WHITE,false))
		return
	var b = a.row("%s, %s, %s"%[Week.weekday(c,before),plan[1],Week.title(c,id)],area.position.x,area.position.y,area.size.x,area.size.y,func():
		if lived: told = before
		else:
			told = -1
			day = before
		open(a,lived)
		if not lived: _list(a),job)
	b.chosen = before == (told if told >= 0 else day)
	b.set_meta("day",before)
	if before == day and told < 0: a.first = b

## Puts the cursor on what is planned for the chosen day.
func _list(a) -> void:
	for b in a.canvas.get_children(): if b is Button and not b.is_queued_for_deletion() and b.has_meta("act") and b.get_meta("act") == Week.act(a.career,day): b.grab_focus()

func _choices(a, c) -> void:
	hint = Week.act(c,day)
	a.panel(94,602,1732,316,"%s afternoon"%Week.weekday(c,day),"")
	strip = a.paint(560,602,1240,56,func(s):
		var no := Week.why(c,day,hint)
		Style.text(s,Week.gift(c,hint)+("" if no == "" else "   •   already planned %d times"%Week.ACTS[hint][4] if no == "full" else "   •   "+no.to_lower()),Rect2(0,4,1240,48),25,GOLD if no == "" else SOFT,false,Style.RIGHT))
	for g in Week.GROUPS.size():
		var x := 108+g*286
		a.paint(x,656,280,28,func(s): Style.text(s,Week.GROUPS[g].to_upper(),Rect2(6,0,270,28),19,LIME))
		var ids: Array = Week.ACTS.keys().filter(func(id): return Week.ACTS[id][3] == Week.GROUPS[g])
		for i in ids.size():
			var id: String = ids[i]
			var no := Week.why(c,day,id)
			var on: bool = Week.act(c,day) == id
			var b = a.row(Week.title(c,id),x,684+i*38,280,35,func():
				if no != "":
					hint = id
					strip.queue_redraw()
					return
				Week.set_act(c,day,id)
				# On to the next free afternoon.
				var rest := Week.slots(c).filter(func(b): return b < day and not Week.over(c,b))
				if rest.size(): day = rest[0]
				open(a)
				if rest.size(): _list(a)
				else: _focus(a,"On to match day"),func(s,ink,active):
				var tone: Color = ink if no == "" or active else Style.MUTE
				Style.icon(s,Week.ACTS[id][1],Vector2(20,17),20,ink if active else GOLD if on else tone)
				Style.text(s,Week.title(c,id),Rect2(40,0,206,35),21,tone)
				if on: Style.check(s,Vector2(262,17),true,9))
			b.chosen = on
			b.set_meta("act",id)
			b.focus_entered.connect(func():
				hint = id
				strip.queue_redraw())
	_ground(a,c)

## The sessions of the next day that can be played, and the way to the training ground.
func _ground(a, c) -> void:
	var list := Week.sessions(c)
	for i in list.size():
		var plan: Dictionary = list[i]
		var name: String = a.drills_ui.Drills.LIST[plan.kind][0]
		var done := Week.played(c,plan.before,plan.when)
		var b = a.row("Play %s %s, %s"%[Week.weekday(c,plan.before),plan.when,name.capitalize()],1254,806+i*52-(0 if list.size() > 1 else -26),558,48,func(): if plan.goes < a.drills_ui.Drills.GOES: _play(a,plan),func(s,ink,active):
			Style.icon(s,"ball" if done.is_empty() else "clock",Vector2(26,24),26,ink if active else LIME)
			Style.text(s,("Play " if done.is_empty() else "Again " if plan.goes < 3 else "")+"%s %s"%[Week.weekday(c,plan.before),plan.when],Rect2(50,0,260,48),24,ink)
			Style.text(s,name,Rect2(300,0,212,48),25,ink if active else LIME,true,Style.RIGHT)
			if not done.is_empty(): preload("res://ui/drills.gd").medal(s,Vector2(536,20),10,done.medal))
		b.strong = false
	var ground = a.row("Training ground",680,806,280,48,func(): a.drills_ui.open(a,"week"),func(s,ink,active):
		Style.icon(s,"cone",Vector2(26,24),26,ink if active else LIME)
		Style.text(s,"Training ground",Rect2(50,0,220,48),24,ink))
	ground.set_meta("ground",true)

func _diary(a, c) -> void:
	var d: Dictionary = Week.diary(c).get(told,{})
	if d.is_empty(): return
	a.panel(94,602,1732,316,Week.weekday(c,told),Week.label(c,told))
	var rows := []
	for key in NAMES: if absf(float(d.by.get(key,0.0))) >= .05: rows.append([NAMES[key],float(d.by[key]),key])
	a.paint(94,660,1732,254,func(s):
		for i in 2:
			var words: String = [d.club,d.own][i]
			if words == "": continue
			Style.icon(s,ICONS[d.kind] if i == 0 else Week.ACTS[d.act][1],Vector2(58,42+i*100),44,GOLD if d.get("mark","") == "good" and i == 0 else LIME)
			Style.prose(s,words,Rect2(108,12+i*100,860,84),29,WHITE,2)
			var seen: Array = d.get(["morning","afternoon"][i],[])
			if seen.size():
				preload("res://ui/drills.gd").medal(s,Vector2(122,72+i*100),10,seen[1])
				Style.text(s,seen[0],Rect2(146,56+i*100,800,34),24,GOLD)
		if d.has("up"): Style.text(s,d.up+("  +%.1f"%d.more if d.has("more") else "  +1"),Rect2(108,206,600,40),30,LIME,true)
		for n in mini(8,rows.size()):
			var x := 1010+(n%2)*354
			var y := 4+(n/2)*60
			var up: bool = rows[n][1] > 0
			Style.slab(s,Rect2(x,y,344,54),Color("ffffff14"),Color("ffffff08"),12)
			Style.text(s,rows[n][0],Rect2(x+16,y,190,54),24,WHITE)
			var value: String = Story.money(int(absf(rows[n][1]))) if rows[n][2] == "money" else "%.1f"%absf(rows[n][1]) if absf(rows[n][1]) < 1 or rows[n][2] == "form" else str(roundi(absf(rows[n][1])))
			Style.text(s,("+" if up else "–")+value,Rect2(x+206,y,122,54),30,Color("5ce08a") if up else Style.CORAL,true,Style.RIGHT))

func _ready(a, c) -> void:
	a.panel(94,602,1732,316,"The week is over" if Week.ahead(c).is_empty() else "No free afternoons this week")
	var sum := {}
	for b in Week.diary(c): Week._add(sum,Week.diary(c)[b].by)
	var rows := []
	for key in NAMES: if absf(float(sum.get(key,0.0))) >= .05: rows.append([NAMES[key],float(sum[key]),key])
	a.paint(94,660,1732,254,func(s):
		if rows.is_empty(): Style.text(s,"Nothing that would be worth a line.",Rect2(28,60,1676,60),32,SOFT,false,Style.CENTRE)
		for n in mini(12,rows.size()):
			var x := 24+(n%4)*424
			var y := 10+(n/4)*78
			var up: bool = rows[n][1] > 0
			Style.slab(s,Rect2(x,y,412,68),Color("ffffff14"),Color("ffffff08"),14)
			Style.text(s,rows[n][0],Rect2(x+20,y,220,68),27,WHITE)
			var value: String = Story.money(int(absf(rows[n][1]))) if rows[n][2] == "money" else "%.1f"%absf(rows[n][1]) if absf(rows[n][1]) < 1 or rows[n][2] == "form" else str(roundi(absf(rows[n][1])))
			Style.text(s,("+" if up else "–")+value,Rect2(x+240,y,152,68),36,Color("5ce08a") if up else Style.CORAL,true,Style.RIGHT))
