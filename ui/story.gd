extends RefCounted
## The story of a player: abilities, people, ambitions, worth, the hall of fame and
## the farewell. Also the page on which a moment asks for a decision.

const Style = preload("res://ui/style.gd")
const Story = preload("res://career/story.gd")
const Skills = preload("res://career/skills.gd")
const Hall = preload("res://career/hall.gd")
const Pictures = preload("res://ui/pictures.gd")
const TABS = ["Storyline","Abilities","Skill moves","People","Ambitions","Milestones","Worth","Hall of fame","Farewell"]
const TIERS := [Color("5d6a86"),Color("d08a55"),Color("cfd8e6"),Color("ffd35c")]
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const GOLD = Style.GOLD
static var LIME: Color:
	get: return Style.LIME
var chosen := ""
var page := 0
var sure := false
var note := ""
var answer := {}

func open(a, tab := "Abilities") -> void:
	var c = a.career
	if not Story.active(c):
		a.hub()
		return
	if tab != "Farewell": sure = false
	Story.of(c)
	a.moves_ui.forget()
	a.clear("story")
	a.desk.hurry()
	a.home.base(a,true)
	# Goalkeepers have no skill moves.
	var tabs := TABS.filter(func(t): return t != "Skill moves" or c.Flair.active(c))
	if tab not in tabs: tab = "Abilities"
	var strip = a.home.nav(a,tabs.map(func(t): return [t.to_upper(),192 if tabs.size() > 8 else 215 if tabs.size() > 7 else 244,_tab.bind(a,t)]),tab.to_upper())
	a.home.footer(a,note,false,a.home.SUBTABS,1022)
	note = ""
	a.first = strip[tabs.find(tab)]
	match tab:
		"Storyline": preload("res://ui/chapters.gd").page(self,a,c)
		"Abilities": _abilities(a,c)
		"Skill moves": a.moves_ui.show(a,c)
		"People": _people(a,c)
		"Ambitions": _ambitions(a,c)
		"Milestones": _milestones(a,c)
		"Worth": _worth(a,c)
		"Hall of fame": _hall(a,c)
		"Farewell": _farewell(a,c)
	a.button("Career hub",930,a.hub,94,330,72)
	a.first.grab_focus()

func _tab(a, tab: String) -> void:
	page = 0
	open(a,tab)

func back(a) -> void:
	if a.moves_ui.placing != "" and a.moves_ui.let_go(a): return
	a.hub()

func _buttons(a) -> Array:
	return a.canvas.find_children("*","BaseButton",true,false).filter(func(b): return not b.is_queued_for_deletion())

## Runs something and comes back to the same button.
func _do(a, tab: String, job: Callable) -> void:
	var index: int = _buttons(a).find(a.canvas.get_viewport().gui_get_focus_owner())
	job.call()
	open(a,tab)
	var list := _buttons(a)
	if index in range(list.size()): list[index].grab_focus()

# ---- abilities ----

func _abilities(a, c) -> void:
	var p: Dictionary = c.squad()[9]
	var ids: Array = Skills.suited(p)
	var free := Skills.points(c)
	a.panel(94,214,1732,698,"Abilities","%d point%s to spend"%[free,"" if free == 1 else "s"],GOLD if free > 0 else LIME)
	a.paint(94,272,1732,48,func(s):
		Style.text(s,"Experience",Rect2(28,0,140,40),24,SOFT)
		Style.meter(s,Rect2(170,14,640,14),p.xp.have/Skills.need(p.xp.earned),GOLD)
		Style.text(s,"%d of %d for the next point"%[p.xp.have,Skills.need(p.xp.earned)],Rect2(830,0,420,40),24,SOFT)
		Style.text(s,"Best for your position first",Rect2(1300,0,404,40),23,Style.MUTE,false,Style.RIGHT))
	for i in ids.size():
		var id: String = ids[i]
		var item: Array = Skills.LIST[id]
		var now := Skills.level(c,id)
		var why := Skills.why(c,id)
		var b = a.row(item[0],112+(i%3)*568,330+(i/3)*114,560,106,_do.bind(a,"Abilities",func():
			if Skills.buy(c,id): note = "%s: %s."%[item[0],Skills.LEVELS[Skills.level(c,id)].to_lower()]
			else: note = "%s. %s."%[item[0],why]),func(s,ink,active):
			var tone: Color = ink if active else TIERS[now]
			Style.icon(s,item[1],Vector2(50,53),50,tone)
			Style.text(s,item[0].to_upper(),Rect2(96,8,330,40),31,ink,true)
			Style.prose(s,item[2],Rect2(97,44,340,58),20,ink if active else SOFT,2)
			for k in 3: s.draw_circle(Vector2(462+k*32,32),11,(ink if active else TIERS[now]) if k < now else Color(ink,.18),true,-1,true)
			Style.text(s,why if why != "" else "Buy for %d"%(now+1),Rect2(430,54,118,40),22,(ink if active else LIME) if why == "" else ink if active else Style.MUTE,why == "",Style.RIGHT))
		b.accessibility_name = "%s, %s. %s"%[item[0],Skills.LEVELS[now],item[2]]
		if i == 0: a.first = b

# ---- milestones ----

func _milestones(a, c) -> void:
	var M = c.Milestones
	var wait: int = M.waiting(c)
	a.panel(94,214,1732,698,"Milestones","%d to collect"%wait if wait else "Ability points for every mark",GOLD if wait else LIME)
	var list: Array = M.roads(c)
	for i in list.size():
		var road: String = list[i]
		var item: Array = M.ROADS[road]
		var at: int = M.now(c,road)
		var done: int = M.reached(c,road)
		var open_: int = M.waiting(c,road)
		var full: bool = done == item[2].size()
		var next: int = item[2][-1] if full else item[2][done]
		var from: int = item[2][done-1] if done else 0
		var b = a.row(item[0],112+(i%2)*852,282+(i/2)*154,844,144,_do.bind(a,"Milestones",func():
			var got: int = M.collect(c,road)
			note = "%d ability point%s for you."%[got,"" if got == 1 else "s"] if got else "The next mark is %s."%M.short(next) if not full else "You have been all the way."),func(s,ink,active):
			Style.icon(s,item[1],Vector2(62,72),62,ink if active else GOLD if open_ else LIME)
			Style.text(s,item[0].to_upper(),Rect2(122,12,440,42),33,ink,true)
			Style.text(s,M.short(at),Rect2(560,8,256,54),46,ink,true,Style.RIGHT)
			Style.meter(s,Rect2(124,66,692,14),1.0 if full else clampf((at-from)/float(maxi(1,next-from)),0,1),ink if active else GOLD if open_ else LIME)
			for k in item[2].size(): s.draw_circle(Vector2(134+k*30,112),9,(ink if active else GOLD) if k < done else Color(ink,.2),true,-1,true)
			Style.text(s,"COLLECT  +%d"%range(M.taken(c,road),done).reduce(func(sum,k): return sum+M.prize(road,k),0) if open_ else "Complete" if full else "Next %s, +%d ability"%[M.short(next),M.prize(road,done)],Rect2(420,92,396,40),30 if open_ else 24,(ink if active else GOLD) if open_ else ink if active else SOFT,open_ > 0,Style.RIGHT))
		b.accessibility_name = "%s, %s. %s"%[item[0],M.short(at),"%d to collect"%open_ if open_ else "Next %s"%M.short(next)]
		if i == 0 or open_ and not a.first.has_meta("waits"):
			a.first = b
			if open_: b.set_meta("waits",true)

# ---- people ----

func _people(a, c) -> void:
	var s_ := Story.of(c)
	var kit = a.club_kit()
	a.panel(94,214,1090,698,"People around you","What you decide moves these")
	var list := []
	for who in ["family","agent","friend","mentor","kid"]: if s_.bonds.has(who): list.append(who)
	var help := {"family":"Bad days weigh less on your form","agent":"4% better wages in offers","friend":"Looks for you first on the pitch","mentor":"6% more growth from every match","kid":"Proud of you, and it shows"}
	for i in list.size():
		var who: String = list[i]
		var bond: float = s_.bonds[who]
		var mate: Dictionary = Story._by_id(c,s_.get(who,-1)) if who in ["friend","mentor","kid"] else {}
		var card = a.paint(112,276+i*124,1054,116,func(s):
			Style.slab(s,Rect2(0,0,1054,116),Color("ffffff14"),Color("ffffff06"),18)
			if not mate.is_empty(): a.Face.paint(s,Rect2(14,4,108,108),a.faces,mate,kit)
			else: Style.icon(s,"heart" if who == "family" else "talk",Vector2(68,58),64,LIME)
			Style.text(s,(s_.relative.trim_prefix("Your ").capitalize() if who == "family" else Story.BOND[who]).to_upper(),Rect2(140,10,300,28),22,LIME)
			Style.person(s,Story.name_of(c,who),Rect2(139,34,400,46),37,WHITE,true)
			Style.text(s,"%s, %d years, overall %d"%[mate.position,mate.age,mate.rating] if not mate.is_empty() else "At home, and always on your side" if who == "family" else "Looks after your contracts",Rect2(141,78,400,28),21,SOFT)
			Style.meter(s,Rect2(570,30,460,16),bond/100.0,GOLD if bond >= 70 else LIME if bond >= 40 else Style.CORAL)
			Style.text(s,help[who]+("" if bond >= 70 else ", from 70") if who != "kid" else help[who],Rect2(570,58,400,34),23,WHITE if bond >= 70 else SOFT)
			Style.text(s,roundi(bond),Rect2(960,54,70,40),34,WHITE,true,Style.RIGHT))
		a.follow_faces(card)
	a.panel(1202,214,624,698,"The duel","This season")
	if not s_.has("rival"):
		a.home.type(a,"Nobody is close to you yet.",1220,460,28,588,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
		return
	var gap := Story.duel(c)
	var them: Dictionary = {}
	for q in Story.c_squad(c,s_.rival.club): if q.id == s_.rival.id: them = q
	var other = Pictures.colours(a,s_.rival.club).kit
	var now: Dictionary = c.legacy.get("current",{})
	var rows := [now.get(c.squad()[9].id,{}),now.get(s_.rival.id,{})]
	var face = a.paint(1202,272,624,636,func(s):
		for i in 2:
			var x := 22+i*294
			Style.slab(s,Rect2(x,0,286,246),Color(LIME if i == 0 else Style.CORAL,.22),Color("ffffff06"),18)
			var who: Dictionary = c.squad()[9] if i == 0 else them
			if not who.is_empty(): a.Face.paint(s,Rect2(x+48,8,190,190),a.faces,who,kit if i == 0 else other)
			Style.person(s,(c.squad()[9].name if i == 0 else s_.rival.name).to_upper(),Rect2(x+10,200,266,38),29,WHITE,true,Style.CENTRE)
			Style.text(s,gap[i],Rect2(x,250,286,90),84,LIME if gap[i] >= gap[1-i] else SOFT,true,Style.CENTRE)
			var r: Dictionary = rows[i]
			Style.text(s,"%d %s   %d %s   %.2f"%[c.Keeper.two(c.squad()[9],r)[0][3],c.Keeper.two(c.squad()[9])[0][2],c.Keeper.two(c.squad()[9],r)[1][3],c.Keeper.two(c.squad()[9])[1][2],r.total_rating/r.apps] if r.get("apps",0) > 0 else "No match yet",Rect2(x,342,286,32),24,SOFT,false,Style.CENTRE)
		Style.text(s,"Clean sheets count three, saves and good marks a little." if c.Keeper.mine(c) else "Goals count four, assists three, good marks a little.",Rect2(22,382,580,30),20,Style.MUTE,false,Style.CENTRE)
		for i in mini(4,s_.duels.size()):
			var d: Dictionary = s_.duels[i]
			var y := 424+i*50
			s.draw_rect(Rect2(20,y,584,45),Color("ffffff0c"))
			Style.text(s,"%d–%02d"%[2025+d.season,(2026+d.season)%100],Rect2(32,y,90,45),22,SOFT)
			Style.person(s,d.name,Rect2(128,y,300,45),24,WHITE)
			Style.text(s,"%d – %d"%[d.own,d.other],Rect2(440,y,150,45),28,LIME if d.own > d.other else Style.CORAL if d.own < d.other else WHITE,true,Style.RIGHT))
	a.follow_faces(face)

# ---- ambitions ----

func _ambitions(a, c) -> void:
	var s_ := Story.of(c)
	a.panel(94,214,1090,698,"Ambitions","%d of %d chosen   •   two ability points each"%[s_.goals.size(),Story.SLOTS])
	var ids: Array = Story.AMBITIONS.keys().filter(func(id): return Story.suits(c,id) and id not in s_.goals and id not in s_.done and Story.progress(c,id)[0] < Story.progress(c,id)[1])
	ids = s_.goals+ids
	page = clampi(page,0,maxi(0,(ids.size()-1)/9))
	for i in mini(9,ids.size()-page*9):
		var id: String = ids[page*9+i]
		var now := Story.progress(c,id)
		var on: bool = id in s_.goals
		var b = a.row(Story.AMBITIONS[id][0],112,274+i*62,1054,57,_do.bind(a,"Ambitions",func():
			if not Story.aim(c,id): note = "Three at a time. Drop one first."),func(s,ink,active):
			Style.icon(s,"star" if on else "target",Vector2(36,28),30,ink if active else GOLD if on else Style.MUTE)
			Style.text(s,Story.AMBITIONS[id][0],Rect2(72,0,520,57),28,ink)
			Style.meter(s,Rect2(610,23,220,11),float(now[0])/now[1],ink if active else GOLD if on else LIME)
			Style.text(s,"%d / %d"%now,Rect2(840,0,100,57),25,ink if active else SOFT,false,Style.RIGHT)
			Style.text(s,"DROP" if on else "CHOOSE",Rect2(950,0,90,57),23,ink if active else GOLD if on else LIME,true,Style.RIGHT))
		b.chosen = on
		if i == 0: a.first = b
	if ids.size() > 9: a.button("More ambitions" if page == 0 else "Back to the first",842,func():
		page = 0 if (page+1)*9 >= ids.size() else page+1
		open(a,"Ambitions"),112,1054,58)
	# The dream club.
	var U = c.Universe
	var at: int = U.keys.find(s_.dream) if s_.dream != "" else -1
	var first: int = 0 if c.league_id < 3 else 3
	a.panel(1202,214,624,380,"Dream club","Listens to you more easily")
	a.paint(1202,272,624,170,func(s):
		if at < 0:
			Style.icon(s,"heart",Vector2(312,60),76,Color(SOFT,.6))
			Style.text(s,"WHERE DID YOU WANT TO PLAY AS A CHILD?",Rect2(20,112,584,40),28,WHITE,true,Style.CENTRE)
			return
		a.home.paint_crest(s,at,Rect2(30,14,134,146))
		Style.text(s,a.selection.name_for(at).to_upper(),Rect2(190,30,410,54),42,WHITE,true)
		Style.text(s,"You are there" if Story.progress(c,"dream")[0] > 0 else U.titles[U.locate(at)],Rect2(192,86,410,34),25,GOLD if Story.progress(c,"dream")[0] > 0 else SOFT))
	var league := func(by): _do(a,"Ambitions",func():
		var l: int = U.locate(at) if at >= 0 else c.league_id
		var top: int = 3 if c.league_id < 3 else U.groups.size()
		l = first+posmod(l-first+by,top-first) if at >= 0 else l
		Story.set_dream(c,U.lists[l][0]))
	var club := func(by): _do(a,"Ambitions",func():
		if at < 0:
			Story.set_dream(c,U.lists[c.league_id][0])
			return
		var l: int = U.locate(at)
		Story.set_dream(c,U.lists[l][posmod(at-U.offsets[l]+by,U.lists[l].size())]))
	for i in 2:
		var step: Callable = [league,club][i]
		var b = a.button(["League","Club"][i],446+i*70,step.bind(1),1220,588,62)
		b.nudge = step
		b.sideways = true
		b.content = func(s,ink,active):
			Style.text(s,["League","Club"][i],Rect2(20,0,110,62),24,ink if active else SOFT)
			s.stepper(130,566,31,ink if active else LIME,9)
			Style.text(s,"Choose" if at < 0 else U.titles[U.locate(at)] if i == 0 else a.selection.name_for(at),Rect2(152,0,392,62),27,ink,true,Style.CENTRE)
	a.panel(1202,612,624,300,"Reached","%d"%s_.done.size(),GOLD)
	a.paint(1202,670,624,236,func(s):
		if s_.done.is_empty(): Style.text(s,"The first one is the hardest.",Rect2(20,70,584,40),26,SOFT,false,Style.CENTRE)
		for i in mini(5,s_.done.size()):
			Style.check(s,Vector2(46,24+i*46),true,13)
			Style.text(s,Story.AMBITIONS[s_.done[-1-i]][0],Rect2(78,4+i*46,520,40),26,WHITE))

# ---- worth ----

func _worth(a, c) -> void:
	var s_ := Story.of(c)
	var now := Story.value(c)
	a.panel(94,214,640,698,"What you are worth",c.club if not c.Contract.unattached(c) else "Without a club")
	a.paint(94,272,640,636,func(s):
		Style.text(s,Story.money(now),Rect2(28,0,590,130),122,LIME,true)
		Style.text(s,"Highest so far %s"%Story.money(maxi(now,s_.get("peak",now))),Rect2(32,128,580,34),26,SOFT)
		var facts := [["Ability","%.1f"%c.skill,(c.skill-50)/50.0],["Can still grow",maxi(0,c.squad()[9].potential-int(c.skill)),clampf((c.squad()[9].potential-c.skill)/25.0,0,1)],["Age",c.squad()[9].age,clampf(1.0-absf(c.squad()[9].age-24)/16.0,0,1)],
			["Form","%.1f"%c.form,c.form/10.0],["Contract","none" if c.Contract.unattached(c) else "%d season%s"%[c.years,"" if c.years == 1 else "s"],0.0 if c.Contract.unattached(c) else c.years/3.0],["Fame",roundi(Story.fame(c)),Story.fame(c)/100.0]]
		for i in 6:
			var y := 190+i*70
			Style.text(s,facts[i][0],Rect2(30,y,260,36),27,WHITE)
			Style.text(s,facts[i][1],Rect2(330,y,280,36),29,WHITE,true,Style.RIGHT)
			Style.meter(s,Rect2(30,y+42,580,11),facts[i][2],Style.grade(48+facts[i][2]*46)))
	a.panel(752,214,1074,420,"The curve","Every four rounds")
	a.paint(752,272,1074,356,func(s):
		var rows: Array = s_.worth.map(func(r): return r)+[[c.season,c.week,now]]
		var top := 1.0
		for r in rows: top = maxf(top,r[2])
		for k in 4:
			var y := 24+k*88
			s.draw_line(Vector2(130,y),Vector2(1046,y),Color(Style.LINE,.22),1.5)
			Style.text(s,Story.money(int(top*(3-k)/3.0)),Rect2(16,y-16,104,32),21,SOFT,false,Style.RIGHT)
		var line := PackedVector2Array()
		for i in rows.size(): line.append(Vector2(130+916.0*(i/maxf(1,rows.size()-1)),288-264.0*rows[i][2]/top))
		if line.size() > 1:
			for i in line.size()-1: s.draw_colored_polygon(PackedVector2Array([line[i],line[i+1],Vector2(line[i+1].x,288),Vector2(line[i].x,288)]),Color(LIME,.16))
			s.draw_polyline(line,LIME,4,true)
		s.draw_circle(line[-1],8,GOLD,true,-1,true)
		var before := -1
		for i in rows.size(): if rows[i][0] != before and (i == 0 or line[i].x > 200):
			before = rows[i][0]
			Style.text(s,"%d–%02d"%[2025+before,(2026+before)%100],Rect2(line[i].x-4,300,110,30),20,SOFT))
	a.panel(752,652,1074,260,"Your name in football",Story.title(c),GOLD)
	a.paint(752,710,1074,196,func(s):
		var at := clampi(int(Story.fame(c)/10.0),0,9)
		for i in 10:
			var x := 24+(i%5)*206
			var y := 4+(i/5)*92
			Style.slab(s,Rect2(x,y,200,84),Color(GOLD,.30) if i == at else Color(LIME,.14) if i < at else Color("ffffff0a"),Color("ffffff05"),14)
			Style.prose(s,Story.FAME[i],Rect2(x+14,y+8,176,70),24,WHITE if i <= at else Style.MUTE,2))

# ---- hall of fame ----

func _hall(a, c) -> void:
	var rows := Hall.ranking(c)
	var at := Hall.place(c)
	var pages := ceili(rows.size()/10.0)
	page = clampi(page,0,pages-1)
	a.panel(94,214,1290,698,"Hall of fame","%d players with an award since 1948"%rows.size(),GOLD)
	a.paint(94,272,1290,636,func(s):
		for i in mini(10,rows.size()-page*10):
			var r: Dictionary = rows[page*10+i]
			var place := page*10+i+1
			var y := i*62
			var me: bool = r.get("you",false)
			if me: Style.fade(s,Rect2(14,y,1262,58),Color(LIME,.34),Color(LIME,.05))
			elif i%2 == 0: s.draw_rect(Rect2(14,y,1262,58),Color("ffffff0b"))
			Style.text(s,place,Rect2(20,y,80,58),36 if place < 100 else 28,GOLD if place <= 3 else LIME if me else SOFT,true,Style.CENTRE)
			Style.text(s,r.name,Rect2(116,y,330,58),30,LIME if me else WHITE)
			Style.text(s,"%s–%s"%[r["from"].left(4),r.to.left(4)] if r["from"].left(4) != r.to.left(4) else r["from"].left(4),Rect2(452,y,130,58),23,SOFT)
			Style.text(s,Hall.words(r),Rect2(590,y,560,58),22,SOFT)
			Style.text(s,roundi(r.points),Rect2(1156,y,108,58),34,GOLD if place <= 3 else WHITE,true,Style.RIGHT))
	a.panel(1402,214,424,698,"You","")
	var mine = a.paint(1402,272,424,636,func(s):
		var p: Dictionary = c.squad()[9]
		a.Face.paint(s,Rect2(92,0,240,240),a.faces,p,a.club_kit())
		Style.text(s,"#%d"%at if at > 0 else "NOT YET",Rect2(20,240,384,90),84 if at > 0 else 60,LIME if at > 0 else SOFT,true,Style.CENTRE)
		Style.text(s,"%d points"%roundi(rows[at-1].points) if at > 0 else "One award opens the door",Rect2(20,330,384,36),26,SOFT,false,Style.CENTRE)
		if at > 1:
			var next: Dictionary = rows[at-2]
			Style.text(s,"Next: %s"%next.name,Rect2(20,372,384,34),24,WHITE,false,Style.CENTRE)
			Style.text(s,"%d points away"%ceili(next.points-rows[at-1].points),Rect2(20,404,384,30),22,SOFT,false,Style.CENTRE)
		Style.prose(s,"Only individual awards count, the same for everybody. Lists of real winners have gaps, and titles of teams are not in them.",Rect2(28,470,370,150),22,Style.MUTE,6))
	a.follow_faces(mine)
	var foot := []
	if page > 0: foot.append(a.button("Higher",930,func():
		page -= 1
		open(a,"Hall of fame"),442,280,72))
	if page < pages-1: foot.append(a.button("Lower",930,func():
		page += 1
		open(a,"Hall of fame"),738,280,72))
	if at > 0: foot.append(a.button("Show me",930,func():
		page = (at-1)/10
		open(a,"Hall of fame"),1034,280,72))
	if foot.size(): a.first = foot[0]
	a.chain(foot)

# ---- farewell ----

func _farewell(a, c) -> void:
	_career(a,c,214)
	var s_ := Story.of(c)
	var age: int = c.squad()[9].age
	if s_.has("last"): a.button("Take it back, I play on",930,func():
		Story.play_on(c)
		open(a,"Farewell"),1226,600,72)
	elif age >= 28 and not c.Contract.unattached(c): a.button("Sure? This is the last season" if sure else "Announce the last season",930,func():
		if sure:
			sure = false
			if Story.announce(c): note = "It is out. Every ground is a last one now."
		else: sure = true
		open(a,"Farewell"),1226,600,72)
	else: a.home.type(a,"You can announce your last season from the age of 28.",1000,950,24,826,Style.MUTE,false,HORIZONTAL_ALIGNMENT_RIGHT)

## One page about everything.
func _career(a, c, top: int) -> void:
	var sum := Story.summary(c)
	var p: Dictionary = c.squad()[9]
	a.stand(a.club_kit(),94,top,400,698,.12,p)
	a.paint(94,top,400,698,func(s):
		Style.fade(s,Rect2(2,540,396,156),Style.blue("04102a00"),Style.blue("04102af0"),true)
		Style.text(s,p.name.to_upper(),Rect2(24,590,356,50),42,WHITE,true)
		Style.text(s,"%s   •   %s"%[p.position,sum.title],Rect2(25,640,356,32),23,GOLD))
	a.panel(512,top,1314,206,"In figures","Peak overall %d   •   worth up to %s"%[sum.peak,Story.money(sum.worth)])
	a.stats(536,top+66,1270,120,[["League matches",sum.apps]]+c.Keeper.tiles(p,c.legacy.get("lifetime",{}).get(p.id,{}))+[["Average","%.2f"%sum.rating if sum.apps > 0 else "–"],["Caps",sum.caps],["Awards",sum.prizes,GOLD],["Hall of fame","#%d"%sum.place if sum.place > 0 else "–",GOLD]],7)
	a.panel(512,top+222,760,476,"Clubs","%d"%sum.clubs.size())
	a.paint(512,top+280,760,412,func(s):
		if sum.clubs.is_empty(): Style.text(s,"The first match is still to come.",Rect2(20,150,720,40),27,SOFT,false,Style.CENTRE)
		var list: Array = sum.clubs.slice(-6)
		for i in list.size():
			var r: Dictionary = list[i]
			var y := i*66
			if i%2 == 0: s.draw_rect(Rect2(14,y,732,62),Color("ffffff0c"))
			var at: int = a.Newsroom.locate(c,r.club)
			if at >= 0: a.home.paint_crest(s,at,Rect2(28,y+7,44,48))
			Style.text(s,r.club,Rect2(88,y,330,62),28,WHITE)
			Style.text(s,"%d–%02d"%[2025+r["from"],(2026+r.to)%100],Rect2(424,y,110,62),24,SOFT)
			Style.text(s,"%d clean   %d saves"%[r.get("clean",0),r.get("saves",0)] if c.Keeper.mine(c) else "%d goals   %d assists"%[r.goals,r.assists],Rect2(540,y,196,62),23,LIME,false,Style.RIGHT))
	a.panel(1290,top+222,536,476,"Titles","%d"%sum.cups.values().reduce(func(x,y): return x+y,0),GOLD)
	a.paint(1290,top+280,536,412,func(s):
		var names: Array = sum.cups.keys()
		if names.is_empty(): Style.text(s,"The shelf is waiting.",Rect2(20,150,496,40),27,SOFT,false,Style.CENTRE)
		for i in mini(7,names.size()):
			Style.icon(s,"trophy",Vector2(44,28+i*56),32,GOLD)
			Style.text(s,names[i],Rect2(78,i*56,360,56),26,WHITE)
			Style.text(s,"%d ×"%sum.cups[names[i]],Rect2(440,i*56,78,56),30,GOLD,true,Style.RIGHT))

## After the last match of the last season.
func farewell(a) -> void:
	var c = a.career
	a.clear("farewell")
	var end: Dictionary = c.Farewell.done(c)
	a.header("Thank you, %s"%c.squad()[9].name+("" if end.is_empty() else "    /    %d–%d against %s, %s people, %s raised"%[end.score[0],end.score[1],end.against,a.club_ui.thousands(end.crowd),Story.money(end.raised)]),"Main menu")
	_career(a,c,214)
	var coach = a.button("Become a manager",930,a.club_ui.appoint.bind(a),442,440,72)
	coach.strong = true
	a.button("One more year" if end.is_empty() else "A comeback",930,func():
		Story.play_on(c)
		a.hub(),898,400,72)
	a.button("Trophies",930,a.legacy_ui.show_panel.bind(a,"Trophies"),1314,250,72).mark = "trophy"
	a.button("Main menu",930,a.title,94,330,72)
	a.first = coach
	coach.grab_focus()

# ---- a moment ----

## Opens by itself once.
func due(a) -> bool:
	var c = a.career
	if not Story.active(c) or Story.waiting(c).is_empty() or Story.of(c).moment.get("seen",false): return false
	return true

func moment(a) -> void:
	var c = a.career
	var m := Story.waiting(c)
	if m.is_empty():
		a.hub()
		return
	Story.of(c).moment.seen = true
	answer = {}
	_scene(a,c,m)

func later(a) -> void: a.hub()

func _scene(a, c, m: Dictionary) -> void:
	a.clear("moment")
	a.desk.hurry()
	a.home.base(a,true)
	var spec := Pictures.scene(a,m.scene,{"who":c.squad()[9].id,"p":c.squad()[9].name,"c":c.club},hash([m.id,c.season]))
	if m.suit and spec.get("cast",[]).size() > 0: spec.cast[0].kit = {"suit":preload("res://world/suit.gd").own(c.squad()[9]).merged({"neck":2},true),"plain":true,"names":false}
	var view = a.paint(94,120,900,780,func(s):
		Pictures.paint(a,s,spec,Rect2(0,0,900,780),Vector2(-1,0),30)
		Style.fade(s,Rect2(0,560,900,220),Color("04102a00"),Color("04102ad0"),true)
		Style.banner(s,m.title,Rect2(40,640,820,120),64,WHITE,2))
	a.desk.developed.connect(view.queue_redraw.unbind(1))
	if not answer.is_empty():
		_after(a,m)
		return
	a.paint(1020,120,806,300,func(s):
		Style.slab(s,Rect2(0,0,806,300),Style.blue("0f2f63f2"),Style.blue("07193af8"),26)
		Style.slab(s,Rect2(0,0,10,300),LIME)
		Style.prose(s,m.text,Rect2(42,26,730,260),33 if m.text.length() < 190 else 29,WHITE,7))
	for i in m.options.size():
		var b = a.button(m.options[i],440+i*146,func():
			answer = Story.decide(c,i)
			answer.said = m.options[i]
			_scene(a,c,m),1020,806,132)
		b.content = func(s,ink,active):
			Style.text(s,i+1,Rect2(24,0,60,132),64,ink if active else LIME,true,Style.CENTRE)
			Style.prose(s,m.options[i],Rect2(108,38 if Style.measure(m.options[i],33) < 660 else 22,670,90),33,ink,2)
		if i == 0:
			a.first = b
			b.grab_focus()
	a.button("Decide later",914,later.bind(a),1546,280,60)
	a.home.footer(a,"",false,[["A","Select"],["B","Decide later"]],1006)

func _after(a, m: Dictionary) -> void:
	const NAMES := {"fans":"Supporters","mates":"Team mates","press":"Media","trust":"Manager","friend":"Friend","mentor":"Mentor","kid":"Your student","agent":"Agent","family":"Family","form":"Form","fitness":"Fitness","money":"Bank account","xp":"Experience","role":"New position"}
	var rows := []
	for key in NAMES: if absf(float(answer.by.get(key,0.0))) > .04: rows.append([NAMES[key],float(answer.by[key]),key])
	a.paint(1020,120,806,300,func(s):
		Style.slab(s,Rect2(0,0,806,300),Style.blue("0f2f63f2"),Style.blue("07193af8"),26)
		Style.slab(s,Rect2(0,0,10,300),GOLD)
		Style.text(s,answer.said,Rect2(42,20,730,40),25,GOLD)
		Style.prose(s,answer.words,Rect2(42,72,730,210),36 if answer.words.length() < 110 else 31,WHITE,5))
	a.paint(1020,440,806,420,func(s):
		for n in rows.size():
			var x := (n%2)*407
			var y := (n/2)*92
			var up: bool = rows[n][1] > 0
			Style.slab(s,Rect2(x,y,399,82),Style.blue("0f2f63e8"),Style.blue("07193af0"),16)
			Style.text(s,rows[n][0],Rect2(x+24,y,220,82),29,WHITE)
			var words: String = ("+" if up else "–")+(Story.money(int(absf(rows[n][1]))) if rows[n][2] == "money" else "%.1f"%absf(rows[n][1]) if rows[n][2] in ["form","role"] else str(maxi(1,roundi(absf(rows[n][1])))))
			Style.text(s,words,Rect2(x+230,y,148,82),38,Color("5ce08a") if up else Style.CORAL,true,Style.RIGHT))
	var go = a.button("Continue",880,a.hub,1020,806,84)
	go.strong = true
	a.first = go
	go.grab_focus()
	a.home.footer(a,"",false,[["A","Continue"]],1006)
