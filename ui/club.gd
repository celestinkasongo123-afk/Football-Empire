extends RefCounted
## Club screens: calendar, development, transfers, saves and substitutions.

const Style = preload("res://ui/style.gd")
const Agenda = preload("res://career/agenda.gd")
const Market = preload("res://career/market.gd")
const DRILLS = ["Balanced","Finishing","Passing","Pace","Recovery"]
const HANDS = ["Balanced","Diving","Kicking","Speed","Recovery"]	# the same sessions for a goalkeeper
const DRILL_NOTES = [["cone","Best overall gain   •   −5 fitness"],["target","+1 finishing   •   −9 fitness"],
	["ball","+1 passing   •   −9 fitness"],["speed","+1 pace   •   −9 fitness"],["heart","+30 fitness"]]
static var LIME: Color:
	get: return Style.LIME
const WHITE = Style.WHITE
const SOFT = Style.SOFT

static func money(value) -> String:
	var whole = str(absi(int(value)))
	var out = ""
	while whole.length()>3:
		out = ","+whole.right(3)+out
		whole = whole.left(-3)
	return ("−" if value<0 else "")+"£"+whole+out

static func plural(count,word) -> String:
	return "%d %s%s"%[count,word,"" if count==1 else "s"]

static func thousands(value) -> String:
	return money(value).trim_prefix("£")

static func millions(value) -> String:
	return "£%.1fM"%(value/1e6) if absf(value)>=1e6 else money(value)

func calendar(a):
	var c = a.career
	a.clear("club")
	a.header("Calendar    /    "+c.club)
	var rows = ceili(c.rounds()/2.0)
	var step = minf(60,660.0/rows)
	# Rounds with a cup match of the own club, as far as they are drawn.
	cup_weeks = [6,12,20] if a.cups_ui.Tour.waiting(c) else []
	for t in a.cups_ui.Tour.edition(c).values():
		if a.cups_ui.Tour.alive(t,a.cups_ui.Tour.own(c)): cup_weeks.append_array(a.cups_ui.Tour.weeks(c,t).slice(t.done))
		for line in t.lines: cup_weeks.append(line.week)
	# Rounds with a match of the own country.
	breaks = []
	if c.mode=="player" and not a.Academy.active(c) and not a.Nations.edition(c).is_empty():
		breaks = a.Nations.matches(c,c.squad()[9].nation).map(func(g): return g.week)
	if c.mode=="player":
		# Youth internationals, U18 friendlies and youth cups as well.
		for m in Agenda.played(c): if m.icon!="ball": (breaks if m.nation else cup_weeks).append(m.week)
		for m in Agenda.matches(c): (breaks if m.kind in ["nation","friendly"] else cup_weeks).append(c.week)
		for n in range(c.week+1,c.rounds()+1): for m in Agenda.round_of(c,n): if m.sure and m.icon!="ball": (breaks if m.icon=="globe" else cup_weeks).append(n)
	for half in 2:
		var x = 94+half*874
		a.panel(x,214,858,700)
		a.paint(x+14,226,830,680,func(s):
			for r in rows:
				var n = half*rows+r+1
				if n>c.rounds(): break
				_calendar_row(s,a,c,n,Rect2(0,r*step,830,step-3)))
	a.button("Back",930,a.hub,94,330,72)
	a.paint(450,930,1376,72,func(s):
		var x = 0
		for item in [["W","Won"],["D","Drawn"],["L","Lost"]]:
			Style.outcome(s,Rect2(x,21,30,30),item[0])
			Style.text(s,item[1],Rect2(x+42,0,90,72),25,SOFT)
			x += 140
		Style.icon(s,"trophy",Vector2(x+18,36),32,Style.GOLD)
		Style.text(s,"Cup round",Rect2(x+44,0,150,72),25,SOFT)
		Style.icon(s,"transfer",Vector2(x+216,36),32,LIME)
		Style.text(s,"Transfer window",Rect2(x+244,0,220,72),25,SOFT)
		if breaks.size():
			Style.icon(s,"globe",Vector2(x+468,36),30,Color("8fd0ff"))
			Style.text(s,"National team",Rect2(x+496,0,220,72),25,SOFT))

var cup_weeks := []
var breaks := []

func _calendar_row(s,a,c,n,area):
	var pair = c.fixtures(n)[0]
	var home = pair[0]==c.club_id
	var rival = c.opponent_id(n)
	var next = n==c.week
	var y = area.position.y
	var h = area.size.y
	var px = clampi(roundi(h*.56),18,28)
	if next:
		Style.slab(s,area,Style.HOT,Style.WARM,0)
	elif (n%2)==0:
		s.draw_rect(area,Color("ffffff0c"))
	var ink = Style.NAVY if next else WHITE
	var quiet = Style.NAVY if next else SOFT
	Style.text(s,"%02d"%n,Rect2(10,y,44,h),px,quiet,false,Style.CENTRE)
	Style.text(s,c.match_date(n).left(-5),Rect2(64,y,104,h),px,quiet)
	Style.text(s,"H" if home else "A",Rect2(168,y,40,h),px,quiet,false,Style.CENTRE)
	a.home.paint_crest(s,a.home.index_of(a,rival),Rect2(218,y+2,h,h-4))
	Style.text(s,c.CLUBS[rival],Rect2(230+h,y,318 if breaks.size() else 356,h),px+1,ink)
	var mark = 620
	if n in cup_weeks: Style.icon(s,"trophy",Vector2(mark,y+h*.5),h*.62,Style.NAVY if next else Style.GOLD)
	if n in breaks: Style.icon(s,"globe",Vector2(mark-36,y+h*.5),h*.58,Style.NAVY if next else Color("8fd0ff"))
	if n<=3 or n in [12,13,14]: Style.icon(s,"transfer",Vector2(mark+36,y+h*.5),h*.62,Style.NAVY if next else Color(LIME,.75))
	if next:
		Style.text(s,"NEXT",Rect2(690,y,126,h),px+4,ink,true,Style.RIGHT)
	elif n<c.week:
		var count = c.CLUBS.size()/2
		for j in count:
			var item = c.archive[c.archive.size()+(n-c.week)*count+j]
			if item[2]==pair[0] and item[3]==pair[1]:
				var own = item[4] if home else item[5]
				var other = item[5] if home else item[4]
				Style.text(s,"%d – %d"%[own,other],Rect2(676,y,100,h),px+3,WHITE,true,Style.CENTRE)
				var edge = minf(30,h-4)
				Style.outcome(s,Rect2(786,y+(h-edge)*.5,edge,edge),"W" if own>other else "L" if own<other else "D")

func development(a):
	var c = a.career
	var p = c.squad()[9]
	a.clear("club")
	a.header("Development    /    "+p.name)
	a.stand(a.club_kit(),94,214,540,698,.11,p)
	a.paint(94,214,540,698,func(s):
		Style.text(s,"%.1f"%c.skill,Rect2(28,18,240,90),92,LIME,true)
		Style.text(s,"OVERALL",Rect2(32,102,160,30),24,SOFT)
		Style.text(s,p.potential,Rect2(372,20,140,66),62,Style.GOLD,true,Style.RIGHT)
		Style.text(s,"POTENTIAL",Rect2(352,84,160,30),24,SOFT,false,Style.RIGHT)
		var lift: int = c.Sharpness.boost(c)
		if lift: Style.chip(s,Rect2(28,140,92,42),"+%d"%lift,Style.GOLD,Style.NAVY,30,true)
		Style.prose(s,c.Sharpness.words(c),Rect2(28,190,136,240),20,WHITE if lift else SOFT,8)
		Style.fade(s,Rect2(2,574,536,122),Style.blue("04102a00"),Style.blue("04102ae6"),true)
		Style.text(s,p.position+"   •   "+p.nation,Rect2(28,618,484,34),30,WHITE,true)
		Style.text(s,"Age %d   •   %s foot   •   %d cm"%[p.age,p.foot,p.get("height_cm",180)],Rect2(29,652,484,30),24,SOFT)
		if c.Flair.active(c):
			for i in 2:
				Style.text(s,["Skill moves","Weaker foot"][i],Rect2(28+i*256,582,130,28),22,SOFT)
				a.moves_ui.stars(s,Vector2(28+i*256+128,586),c.Flair.weak(p) if i else c.Flair.stars(p),19))
	a.panel(652,214,540,698,"Attributes")
	a.paint(652,274,540,630,func(s):
		var fields = a.formation.DEVELOPMENT.TRAITS
		for i in fields.size():
			var y = i*58
			var value = c.Keeper.shown(p,fields[i])
			Style.text(s,c.Keeper.label(p,fields[i]),Rect2(28,y,150,46),28,WHITE)
			Style.meter(s,Rect2(178,y+16,254,14),value/100.0,Style.grade(value))
			Style.text(s,value,Rect2(440,y,72,46),40,Style.grade(value),true,Style.RIGHT)
		s.draw_rect(Rect2(28,358,484,1.5),Color(Style.LINE,.35))
		var state = [["Fitness",c.fitness,c.fitness/100.0,Color("49c96d") if c.fitness>70 else Style.CORAL],["Manager trust",c.trust,c.trust/100.0,Style.BLUE.lightened(.35)],["Form","%.1f"%c.form,c.form/10.0,Style.score(c.form)]]
		for i in 3:
			var y = 376+i*82
			Style.text(s,state[i][0],Rect2(28,y,300,36),27,WHITE)
			Style.text(s,state[i][1],Rect2(330,y,182,36),36,state[i][3],true,Style.RIGHT)
			Style.meter(s,Rect2(28,y+44,484,12),state[i][2],state[i][3]))
	a.panel(1210,214,616,698,"Training","One session each round")
	if c.Medical.injured(p) and not c.trained:
		a.paint(1210,274,616,300,func(s):
			a.medical_ui.mark(s,p,Vector2(308,80),84)
			Style.text(s,p.hurt.name.to_upper(),Rect2(20,140,576,60),50,WHITE,true,Style.CENTRE)
			Style.text(s,"Out for %s. Only recovery is possible."%plural(p.hurt.left,"round"),Rect2(20,204,576,40),28,SOFT,false,Style.CENTRE))
		var rest = a.home.tile(a,1228,600,580,128,drill.bind(a,4))
		rest.title = "RECOVERY"
		rest.note = "+30 fitness"
		rest.mark = "heart"
		rest.px = 44
		var room = a.home.tile(a,1228,744,580,128,a.medical_ui.open.bind(a,development.bind(a)))
		room.title = "TREATMENT"
		room.note = "Choose how you come back"
		room.mark = "file"
		room.px = 44
		a.first = rest
		rest.grab_focus()
	elif c.trained:
		a.paint(1210,274,616,630,func(s):
			Style.icon(s,"star",Vector2(308,180),150,LIME)
			Style.text(s,"SESSION COMPLETE",Rect2(20,290,576,60),52,WHITE,true,Style.CENTRE)
			Style.text(s,"The next one opens after your match.",Rect2(20,352,576,40),28,SOFT,false,Style.CENTRE))
	else:
		for i in DRILLS.size():
			var row = a.home.tile(a,1228,282+i*110,580,102,drill.bind(a,i))
			row.title = (HANDS if c.Keeper.mine(c) else DRILLS)[i].to_upper()
			row.note = DRILL_NOTES[i][1]
			if c.Keeper.mine(c) and i in [1,2,3]: row.note = "+1 %s   •   −9 fitness"%HANDS[i].to_lower()
			row.mark = DRILL_NOTES[i][0]
			row.px = 38
			if i==0:
				a.first = row
				row.grab_focus()
	if not c.Medical.injured(p): _routine(a,c,p)
	var mail = c.Inbox.unread(c)
	# Eight ways on, as wide as their words.
	var x = 94
	for item in [["Back",a.hub,150,""],["Inbox"+("    /    %d"%mail if mail else ""),inbox.bind(a),236,"mail"],["My story",a.story_ui.open.bind(a),232,"star"],["My career",pathway.bind(a),240,"person"],["The coach",a.talks_ui.open.bind(a),272,"whistle"],["Medical room",a.medical_ui.open.bind(a,development.bind(a)),276,"heart"],["Training ground",a.drills_ui.open.bind(a,"career"),0,"cone"]]:
		if item[0]=="The coach" and a.Academy.active(c): continue
		a.button(item[0],930,item[1],x,item[2] if item[2] else 1826-x,72).mark = item[3]
		x += item[2]+10

## The same session every round without a click.
func _routine(a,c,p):
	var step = func(by):
		p.routine = posmod(int(p.get("routine",-1))+1+by,DRILLS.size()+1)-1
		c._save()
		development(a)
		for b in a.canvas.get_children(): if b is Button and not b.is_queued_for_deletion() and b.text=="Every round": b.grab_focus()
	var b = a.button("Every round",838,step.bind(1),1228,580,64)
	b.nudge = step
	b.sideways = true
	b.content = func(s,ink,active):
		var now = int(p.get("routine",-1))
		Style.text(s,"Every round",Rect2(20,0,170,64),25,ink if active else SOFT)
		s.stepper(190,560,32,ink if active else LIME,9)
		Style.text(s,(HANDS if c.Keeper.mine(c) else DRILLS)[now] if now>=0 else "I decide",Rect2(212,0,326,64),29,ink,true,Style.CENTRE)

func drill(a,index):
	a.career.train(index)
	development(a)

func transfers(a,note="",later=false):
	var c = a.career
	a.clear("club")
	a.header("Transfers    /    "+(note if note!="" else "Window open" if Market.open(c) else "Window closed"))
	var player = c.mode=="player"
	if player: _contract(a,c,later)
	else: _business(a,c)
	a.button("Back",930,a.hub,94,282 if player and c.Interest.active(c) else 330,72)
	# Who is watching comes first for a player who can be bought.
	var watch: bool = player and c.Interest.active(c)
	var wide := 282 if watch else 330
	var step := 290 if watch else 348
	if watch:
		var eyes: int = c.Interest.list(c).size()
		a.button("Watching you"+("    /    %d"%eyes if eyes else ""),930,a.interest_ui.open.bind(a),94+step,wide,72).mark = "search"
	var at := 94+step*(2 if watch else 1)
	a.button("World scouting",930,a.global_ui.show_panel.bind(a,1,3),at,wide,72).mark = "globe"
	a.button("Free agents",930,agents.bind(a),at+step,wide,72).mark = "people"
	# In the last year both lists can be open: moves now, and free moves later.
	if player and c.offers.size() and c.Contract.suitors(c).size():
		var other = a.button("Offers for now" if later else "Next season    /    %d"%c.Contract.suitors(c).size(),930,transfers.bind(a,"",not later),at+step*2,wide,72)
		other.mark = "calendar"
	else: a.button("Transfer log",930,log_screen.bind(a),at+step*2,wide,72).mark = "file"
	if player: a.button("My agent",930,pathway.bind(a,2),at+step*3,wide if watch else 340,72).mark = "talk"

func _contract(a,c,later=false):
	var p = c.squad()[9]
	a.panel(94,214,640,698,"Contract",c.club)
	var tone = a.home.tone_of(a)
	var kit = a.club_kit()
	var plate = a.paint(94,274,640,210,func(s):
		Style.fade(s,Rect2(2,0,636,210),Color(tone,.10),Color(tone,.50))
		a.Face.paint(s,Rect2(412,0,210,210),a.faces,p,kit)
		Style.text(s,p.name.to_upper(),Rect2(28,28,390,52),46,WHITE,true)
		Style.text(s,"%s   •   Age %d   •   %.1f OVR"%[p.position,p.age,c.skill],Rect2(29,80,390,34),26,SOFT)
		Style.text(s,money(c.wage),Rect2(28,126,260,60),58,LIME,true)
		var used = Style.measure(money(c.wage),58,true)
		Style.text(s,"last wage" if c.Contract.unattached(c) else "a week",Rect2(40+used,140,140,40),26,SOFT))
	a.follow_faces(plate)
	a.stats(122,508,590,270,[["Seasons left","None" if c.Contract.unattached(c) else "Last one" if c.years==1 else c.years,Style.GOLD if c.years==1 else LIME],["Bank account",millions(c.earnings)],["Manager trust",c.trust],["Club budget",millions(c.budgets[c.club_id])]],2)
	var bonus = p.get("incentive",{})
	if not bonus.is_empty():
		a.home.type(a,"Bonus %s   •   %s   •   %d of 3 ratings   •   round %d of 6"%[money(bonus.reward),bonus.status.to_lower(),bonus.hits,bonus.rounds],122,770,22,584,Style.GOLD)
	var step = a.contract_ui.action(a)
	var extend = a.button(step[0],806,step[1],122,584,78)
	extend.strong = step[2]
	extend.disabled = not step[2]
	if extend.disabled: a.first = null
	var free = c.Contract.unattached(c)
	a.panel(752,214,1074,698,"Offers","New offers every round" if free else "Windows open in rounds 1–3 and 12–14")
	if a.contract_ui.next_season(a,c,later): return
	if c.offers.is_empty():
		a.paint(752,274,1074,630,func(s):
			Style.icon(s,"transfer",Vector2(537,220),130,Color(SOFT,.55))
			Style.text(s,"NO OFFERS RIGHT NOW",Rect2(40,310,994,60),48,WHITE,true,Style.CENTRE)
			Style.text(s,"Wait a round, or earn one in a trial match." if free else "Good form brings clubs back in the next window.",Rect2(40,370,994,40),28,SOFT,false,Style.CENTRE))
	# Free agents can have three offers at once.
	var high = 292.0 if c.offers.size()<3 else 202.0
	for i in c.offers.size():
		var offer = c.offers[i]
		var card = a.home.tile(a,776,280+i*(high+(16 if high>250 else 8)),1026,high,review.bind(a,i))
		var index = a.home.index_of(a,offer.club)
		var rank = c.standings().map(func(r):return r.name).find(c.CLUBS[offer.club])+1
		card.accessibility_name = "Offer from %s, %s a week"%[c.CLUBS[offer.club],money(offer.wage)]
		card.content = func(s,ink,active):
			var quiet = ink if active else SOFT
			if high<250: s.draw_set_transform(Vector2(0,-24))
			a.home.paint_crest(s,index,Rect2(34,44,184,196) if high>250 else Rect2(56,48,142,150))
			Style.text(s,c.CLUBS[offer.club].to_upper(),Rect2(256,26,560,62),56,ink,true)
			Style.text(s,"%s in the table"%a.home.ordinal(rank).to_lower(),Rect2(258,84,500,34),27,quiet)
			for k in 4:
				var x = 258+k*184
				Style.text(s,["Weekly wage","Contract","Signing bonus","Transfer fee"][k],Rect2(x,142,176,30),22,quiet)
				Style.text(s,[money(offer.wage),plural(offer.years,"season"),money(offer.bonus),"Free" if free else millions(offer.fee)][k],Rect2(x,172,172,48),38,(ink if active else LIME) if k==0 else ink,true)
			if high>250: Style.text(s,"REVIEW OFFER",Rect2(258,234,400,38),32,ink if active else LIME,true)
			Style.chevron(s,Vector2(982,high*.5+(0 if high>250 else 24)),20,ink if active else LIME,5)
		if i==0:
			a.first = card
			card.grab_focus()

func _business(a,c):
	a.panel(94,214,640,698,"League business",c.club)
	a.stats(122,296,590,270,[["Transfer budget",millions(c.budgets[c.club_id])],["Squad rating","%.1f"%c.skill],["Moves this season",c.deals.filter(func(d):return d.season==c.season).size()],["Window","Open" if Market.open(c) else "Closed"]],2)
	var scout = a.home.tile(a,122,606,584,270,a.office_ui.open.bind(a,"Scouting"))
	scout.photo = 2
	scout.anchor = .19
	scout.title = "YOUR\nSCOUTS"
	scout.note = "Reports, bids and calls from other clubs"
	scout.px = 56
	a.first = scout
	scout.grab_focus()
	a.panel(752,214,1074,698,"Latest moves","Season %d"%c.season)
	_moves(a,c,770,274,1038,9)

func _moves(a,c,x,y,w,count):
	var deals = c.deals.slice(-count)
	deals.reverse()
	if deals.is_empty():
		a.paint(x,y,w,count*70,func(s):
			Style.icon(s,"transfer",Vector2(w*.5,190),130,Color(SOFT,.55))
			Style.text(s,"NO MOVES YET",Rect2(0,280,w,60),48,WHITE,true,Style.CENTRE)
			Style.text(s,"Clubs trade players in rounds 1–3 and 12–14.",Rect2(0,340,w,40),28,SOFT,false,Style.CENTRE))
		return
	var names = {}
	for team in c.rosters:
		for p in team: names[p.id] = p
	a.paint(x,y,w,count*70,func(s):
		for i in deals.size():
			var d = deals[i]
			var top = i*70
			if i%2==0: s.draw_rect(Rect2(0,top,w,66),Color("ffffff0c"))
			Style.text(s,"S%d   R%02d"%[d.season,d.week],Rect2(16,top,112,66),23,SOFT)
			var who = names.get(d.incoming,{})
			var back = names.get(d.outgoing,{})
			Style.text(s,who.get("name","Departed player"),Rect2(140,top+4,w*.30,34),28,WHITE)
			Style.text(s,"for "+back.name if back.has("name") else "",Rect2(140,top+36,w*.30,26),21,Style.MUTE)
			var mid = 160+w*.30
			a.home.paint_crest(s,a.home.index_of(a,d.from),Rect2(mid,top+11,44,46))
			Style.text(s,c.CLUBS[d.from],Rect2(mid+54,top,w*.17,66),25,SOFT)
			Style.chevron(s,Vector2(mid+70+w*.17,top+33),10,LIME)
			a.home.paint_crest(s,a.home.index_of(a,d.to),Rect2(mid+94+w*.17,top+11,44,46))
			Style.text(s,c.CLUBS[d.to],Rect2(mid+148+w*.17,top,w*.17,66),25,WHITE)
			Style.text(s,millions(d.fee) if d.fee else "Free",Rect2(w-126,top,112,66),30,LIME,true,Style.RIGHT))

## Contract talks: length, pay and minutes on the right change the terms shown in
## the middle. Nothing is final until the contract is signed.
func review(a,index,years=0,incentive=false):
	var c = a.career
	var offer = c.offers[index]
	if years==0: years = offer.years
	var deal = c.Terms.quote(offer,years,incentive)
	var youth = offer.get("academy",false)
	var minutes = offer.get("minutes",0)
	a.clear("offer")
	a.header("Contract talks    /    "+c.CLUBS[offer.club])
	var id = a.home.index_of(a,offer.club)
	var kit = a.Kits.pair(id,id+1)[0]
	a.stand(kit,94,214,420,698,0.0,c.squad()[9])
	a.paint(94,214,420,698,func(s): a.home.paint_crest(s,id,Rect2(24,24,120,128)))
	_terms(a,c,id,c.CLUBS[offer.club],deal,532,650,"")
	a.panel(1200,214,626,698,"Your terms","U18 move" if youth else "Budget %s"%millions(c.budgets[offer.club]))
	a.paint(1200,214,626,698,func(s):
		var y = 68
		for line in ["LENGTH","PAY","PLAYING TIME"] if not youth else ["LENGTH"]:
			Style.text(s,line,Rect2(26,y,400,30),22,Style.MUTE)
			y += 152)
	for i in [1,2,3]:
		var pick = a.button("%d year%s"%[i,"" if i==1 else "s"],316,review.bind(a,index,i,incentive),1218+(i-1)*197,190,66)
		pick.centred = true
		pick.chosen = years==i
		if years==i: pick.grab_focus()
	a.home.type(a,"Each extra year adds 5% to the wage",1226,388,21,580,SOFT)
	var y = 468
	if not youth:
		for i in 2:
			var pay = a.button(["Guaranteed","Bonus"][i],468,review.bind(a,index,years,i==1),1218+i*296,288,66)
			pick_style(pay,incentive==(i==1))
		a.home.type(a,"Half the bonus now, %s more for three ratings of 6.5 in six rounds"%money(deal.reward) if incentive else "Full signing bonus with no conditions",1226,540,21,580,SOFT)
		for i in 3:
			var clause = a.button(["No minutes clause","180 minutes in six rounds","360 minutes, wage 5% lower"][i],620+i*62,set_minutes.bind(a,index,years,incentive,i*180),1218,584,56)
			clause.chosen = minutes==180*i
		y = 838
	if offer.has("reply"): a.home.type(a,offer.reply,1226,y-2 if not youth else y+10,26,580,LIME)
	else: a.button("Ask for 12% more",y-6,counter.bind(a,index,years,incentive),1218,584,58).mark = "talk"
	a.button("Back to offers",930,transfers.bind(a),94,330,72)
	a.button("Reject offer",930,reject_offer.bind(a,index),442,330,72).tint = Style.CORAL
	var ready = c.budgets[offer.club]>=deal.fee+deal.bonus+deal.reward
	var sign = a.button("Sign contract" if ready else "Outside the club budget",930,sign_offer.bind(a,index,years,incentive),1200,626,72)
	sign.strong = ready
	sign.disabled = not ready

func pick_style(button,chosen):
	button.centred = true
	button.chosen = chosen

func set_minutes(a,index,years,incentive,minutes):
	a.career.offers[index].minutes = minutes
	a.career._save()
	review(a,index,years,incentive)

func counter(a,index,years=0,incentive=false):
	Pathway.negotiate(a.career,index)
	review(a,index,years,incentive)

func reject_offer(a,index):
	a.career.Interest.refuse(a.career,a.career.offers[index].club)
	a.career.offers.remove_at(index)
	a.career._save()
	transfers(a,"Offer declined")

## Shared page for a move at home or abroad: the player in the new strip beside
## a comparison of terms.
func p_of(a): return a.career.squad()[9]

func _move_page(a,c,p,id,club_name,offer,note):
	var kit = a.Kits.pair(id,id+1)[0]
	a.stand(kit,94,214,648,788,0.0,p)
	a.paint(94,214,648,788,func(s):
		a.home.paint_crest(s,id,Rect2(28,28,150,160)))
	_terms(a,c,id,club_name,offer,760,1066,note)

## Today's terms beside the ones on the table.
func _terms(a,c,id,club_name,offer,x,w,note):
	a.panel(x,214,w,698,"Terms",note)
	var k = w/1066.0
	a.paint(x,280,w,630,func(s):
		a.home.paint_crest(s,a.home.index_of(a,c.club_id),Rect2(477*k-43,0,86,92))
		a.home.paint_crest(s,id,Rect2(847*k-43,0,86,92))
		Style.text(s,c.club,Rect2(312*k,94,330*k,34),27,SOFT,false,Style.CENTRE)
		Style.text(s,club_name,Rect2(682*k,94,330*k,34),27,WHITE,false,Style.CENTRE)
		var now = c._strength(c.club_id)
		var rows = [["Weekly wage",money(c.wage),money(offer.wage),signi(offer.wage-c.wage)],
			["Seasons","–" if c.Contract.unattached(c) else str(c.years),str(offer.years),signi(offer.years-(0 if c.Contract.unattached(c) else c.years))],
			["Signing bonus","–",money(offer.bonus),1],["Transfer fee","–",millions(offer.fee) if offer.fee else "Free",0]]
		if offer.get("reward",0)>0: rows[2][2] += " + "+money(offer.reward)
		var next = c._strength(offer.club) if offer.has("club") else offer.strength
		rows.append(["Squad rating","%.1f"%now,"%.1f"%next,signi(roundi((next-now)*10))])
		var table = c.standings().map(func(r):return r.name)
		var here = table.find(c.club)+1
		var there = table.find(club_name)+1 if offer.has("club") else offer.place
		rows.append(["League position",a.home.ordinal(here),a.home.ordinal(there),signi(here-there)])
		if offer.has("role"): rows.append(["They see you as",p_of(a).position,offer.role,1])
		var step = 78 if rows.size()<7 else 67
		for i in rows.size():
			var y = 144+i*step
			if i%2==0: s.draw_rect(Rect2(18,y,w-36,step-4),Color("ffffff0c"))
			Style.text(s,rows[i][0],Rect2(34,y,330*k-34,74),29 if k>.9 else 25,SOFT)
			Style.text(s,rows[i][1],Rect2(330*k,y,294*k,74),38 if k>.9 else 34,WHITE,true,Style.CENTRE)
			Style.text(s,rows[i][2],Rect2(690*k,y,320*k,74),44 if k>.9 else 38,LIME if rows[i][3]>0 else Style.CORAL if rows[i][3]<0 else WHITE,true,Style.CENTRE,.5)
			if rows[i][3]!=0:
				var up = rows[i][3]>0
				var at = Vector2(662*k,y+37)
				s.draw_colored_polygon(PackedVector2Array([at+Vector2(-11,7 if up else -7),at+Vector2(11,7 if up else -7),at+Vector2(0,-9 if up else 9)]),LIME if up else Style.CORAL))

func sign_offer(a,index,years=0,incentive=false):
	if a.career.accept_offer(index,years,incentive):
		if a.arrival_ui.wanted(a.career):
			a.arrival_ui.open(a)
			return
		transfers(a,"Contract signed. Meet your new team in Squad.")
	else:
		transfers(a,"This offer has expired.")

func log_screen(a):
	a.clear("offer")
	a.header("Transfer log")
	a.panel(94,214,1732,698,"Completed moves","Newest first")
	_moves(a,a.career,112,274,1696,9)
	a.button("Back",930,transfers.bind(a),94,330,72)

func saves(a,note=""):
	var c = a.career
	a.clear("club")
	a.header("Saves    /    "+c.mode.capitalize()+" Career, save %02d"%(c.slot+1))
	var retire = c.mode=="player" and c.squad()[9].age>=18
	var items = [["SAVE CHECKPOINT","A manual copy you can return to","save",checkpoint.bind(a)],
		["LOAD CHECKPOINT","Return to your last manual save","file",confirm_load.bind(a,false)],
		["RESTORE BACKUP","The autosave before this one","clock",confirm_load.bind(a,true)],
		["CAREER SAVES","Switch career or start a new one","people",a.confirm_reset]]
	if retire: items.append(["RETIRE INTO MANAGEMENT","Take charge of your club","whistle",retirement.bind(a)])
	for i in items.size():
		var row = a.home.tile(a,94,214+i*140,840,128,items[i][3])
		row.title = items[i][0]
		row.note = items[i][1]
		row.mark = items[i][2]
		row.px = 40
		if i==0:
			a.first = row
			row.grab_focus()
	a.panel(952,214,874,698,"This career",c.club)
	var pro = c.squad()[9]
	var kit = a.club_kit()
	var tone = a.home.tone_of(a)
	var index = a.home.index_of(a,c.club_id)
	var card = a.paint(952,274,874,300,func(s):
		Style.fade(s,Rect2(2,0,870,300),Color(tone,.10),Color(tone,.50))
		a.home.paint_crest(s,index,Rect2(34,52,178,192))
		if c.mode=="player": a.Face.paint(s,Rect2(570,0,300,300),a.faces,pro,kit)
		Style.text(s,(pro.name if c.mode=="player" else c.club).to_upper(),Rect2(246,70,350,60),52,WHITE,true)
		Style.text(s,c.Universe.titles[c.league_id],Rect2(248,130,340,36),28,SOFT)
		Style.text(s,"Season %d   •   Round %d"%[c.season,c.week],Rect2(248,168,340,36),28,SOFT))
	a.follow_faces(card)
	a.stats(986,606,820,276,[["Overall","%.1f"%c.skill],["Titles",c.titles],["League position",a.home.ordinal(c.standings().map(func(r):return r.name).find(c.club)+1)],
		["Seasons",c.season_log.size()] if c.mode!="player" else c.Keeper.tiles(c.squad()[9],_ever(c))[0],["Targets met",c.targets_met] if c.mode!="player" else c.Keeper.tiles(c.squad()[9],_ever(c))[1],["Autosave","Failed" if c.save_error else "On",Style.CORAL if c.save_error else LIME]],3)
	if note!="":
		a.paint(880,930,946,72,func(s): Style.text(s,note,Rect2(0,0,946,72),30,LIME,true,Style.RIGHT))
	a.button("Back",930,a.hub,94,330,72)
	var gone = a.button("Delete this career",930,a.selection._ask_delete.bind(a,c.mode,c.slot,0,a.selection._about(c,true,c.mode),saves.bind(a)),442,420,72)
	gone.mark = "bin"
	gone.tint = Style.CORAL

func checkpoint(a):
	saves(a,"Checkpoint saved." if a.career.manual_save() else "Checkpoint could not be written.")

## Centred question with two answers. The safe answer holds focus.
func ask(a,title,lines,safe,go,mark="save"):
	a.header("")
	a.panel(410,296,1100,470)
	a.paint(410,296,1100,300,func(s):
		Style.icon(s,mark,Vector2(550,84),92,LIME)
		Style.text(s,title.to_upper(),Rect2(40,146,1020,64),54,WHITE,true,Style.CENTRE)
		for i in lines.size():
			Style.text(s,lines[i],Rect2(40,212+i*38,1020,38),28,SOFT,false,Style.CENTRE))
	var stay = a.button(safe[0],650,safe[1],450,500,80)
	stay.centred = true
	var act = a.button(go[0],650,go[1],970,500,80)
	act.centred = true
	act.tint = Style.CORAL
	return stay

func confirm_load(a,backup):
	a.clear("club")
	ask(a,"Restore your "+("backup" if backup else "checkpoint")+"?",["Progress since that save will be replaced."],
		["Keep playing",saves.bind(a)],["Restore",restore.bind(a,backup)],"clock" if backup else "file")

func restore(a,backup):
	var c = a.career
	var ok = c.restore_backup(c.mode) if backup else c.load_manual()
	if ok:
		a.hub()
	else:
		saves(a,"No valid save found.")

func bench(a,slot=-1):
	var g = a.game
	a.clear("bench")
	a.header("Substitutions    /    %d of 5 used"%g.used_reserves.size(),"Back to pause")
	var squad = a.career.Medical.arranged(a.career,a.career.club_id)
	var kit = g.kits[0]
	a.panel(94,214,1050,734,"On the pitch","Choose who comes off")
	a.panel(1162,214,664,734,"Bench","Choose who goes on" if slot>=0 else "")
	var focus
	for i in 11:
		var energy = roundi(g.energy[i]*100)
		var ready = g.can_replace(i)
		var b = a.lineup_row(g.lineup[i],kit,112,270+i*60,1014,bench.bind(a,i),energy,"energy")
		b.chosen = slot==i
		b.disabled = not ready
	for i in range(11,18):
		var p = squad[i]
		var used = i in g.used_reserves
		var allowed = slot>=0 and not used and (slot==0)==(p.position=="GK") and not a.career.Medical.out(p)
		var b = a.lineup_row(p,kit,1180,270+(i-11)*76,628,make_change.bind(a,slot,i),p.rating,"used" if used else "rating",70)
		b.disabled = not allowed
		if allowed and not focus: focus = b
	if focus: focus.grab_focus()
	if g.minute<1 or g.minute>=89:
		a.home.type(a,"Available from minute 1 until minute 89.",1190,812,25,610,LIME)
	var back = a.button("Back to pause",866,a.pause,1180,628,66)
	if a.canvas.get_viewport().gui_get_focus_owner()==null: back.grab_focus()

func make_change(a,slot,reserve):
	if a.game.replace(slot,reserve,a.career.Medical.arranged(a.career,a.career.club_id)[reserve]):
		bench(a)

func retirement(a):
	var c = a.career
	a.clear("club")
	ask(a,"Retire into management?",["%s takes charge of %s in season %d, round %d."%[c.squad()[9].name,c.club,c.season,c.week],
		"Your player career stays available in its own save."],["Keep playing",saves.bind(a)],["Become manager",appoint.bind(a)],"whistle")

func appoint(a):
	var coach = a.career.retire_to_management()
	if coach==null:
		saves(a,"Could not create manager save.")
		return
	a.career = coach
	a.hub()

# ---- free agents ----

const Free = preload("res://career/free_agents.gd")
const Coach = preload("res://career/coach.gd")
const Pathway = preload("res://career/pathway.gd")
const Buyout = preload("res://career/buyout.gd")
const Cups = preload("res://career/cups.gd")

func track_agent(a,id,index,view):
	for entry in Free.pool(a.career):
		if entry.player.id==id:
			entry.tracked = not entry.get("tracked",false)
			a.career._save()
			break
	agents(a,index,view)

func agents(a,index=0,view=0):
	var c = a.career
	if c.mode=="manager" and c.legacy.get("agent_year",0)!=c.season:
		Free.intake(c)
		c._save()
	var rows = Free.browse(c,view)
	a.clear("offer")
	a.home.base(a,true)
	var strip = []
	for i in Free.VIEWS.size(): strip.append([Free.VIEWS[i].to_upper(),330,agents.bind(a,0,i)])
	var tabs = a.home.nav(a,strip,Free.VIEWS[view].to_upper())
	a.home.footer(a,"",false,[["A","Select"],["LB+RB","Switch filter"],["B","Transfers"]],1022)
	a.button("Transfers",930,transfers.bind(a),94,330,72)
	if rows.is_empty():
		a.panel(94,214,1732,698,"Free agents")
		a.paint(94,214,1732,698,func(s):
			Style.icon(s,"people",Vector2(866,260),130,Color(SOFT,.55))
			Style.text(s,"NOBODY MATCHES THIS FILTER",Rect2(40,360,1652,60),52,WHITE,true,Style.CENTRE)
			Style.text(s,"Players join the market when clubs release them.",Rect2(40,422,1652,40),28,SOFT,false,Style.CENTRE))
		tabs[view].grab_focus()
		return
	index = clampi(index,0,rows.size()-1)
	var e = rows[index]
	var p = e.player
	var kit = a.club_kit()
	var tone = a.home.tone_of(a)
	var slot = Free.opening(c,c.club_id,e)
	var ready = c.mode=="manager" and slot>=0 and c.Market.open(c)
	a.panel(94,214,560,698)
	var card = a.paint(94,214,560,698,func(s):
		Style.fade(s,Rect2(2,2,556,270),Color(tone,.10),Color(tone,.52))
		a.Face.paint(s,Rect2(286,2,270,270),a.faces,p,kit)
		Style.chip(s,Rect2(26,24,170,36),"UNATTACHED",Style.GOLD,Style.NAVY,23)
		Style.text(s,p.rating,Rect2(26,70,170,100),108,Style.grade(p.rating),true)
		Style.text(s,"OVERALL",Rect2(29,166,160,28),23,SOFT)
		Style.text(s,p.position+"   •   "+p.get("nation",""),Rect2(28,212,300,36),28,WHITE,true)
		Style.text(s,p.name.to_upper(),Rect2(28,284,500,50),46,WHITE,true)
		Style.text(s,"Age %d   •   Potential %d   •   %s"%[p.age,p.potential,"from "+c.CLUBS[e.from] if e.from>=0 else "independent"],Rect2(29,334,500,32),24,SOFT)
		s.draw_rect(Rect2(28,382,504,1.5),Color(Style.LINE,.35))
		Style.text(s,"Signing cost",Rect2(29,394,240,44),27,SOFT)
		Style.text(s,money(Free.cost(p)),Rect2(260,394,272,44),40,LIME,true,Style.RIGHT)
		var y = 448
		if ready:
			var old = c.squad()[slot]
			Style.text(s,"Replaces "+old.name,Rect2(29,y,504,34),26,WHITE)
			for i in 2:
				var pair = [[old.rating,p.rating],[old.potential,p.potential]][i]
				Style.text(s,["Overall","Potential"][i],Rect2(29+i*256,y+42,120,40),24,SOFT)
				Style.text(s,"%d → %d"%pair,Rect2(130+i*256,y+42,124,40),30,LIME if pair[1]>pair[0] else Style.CORAL if pair[1]<pair[0] else WHITE,true)
		else:
			var why = "Your club handles recruitment." if c.mode!="manager" else "No reserve place opens up for this position." if c.Market.open(c) else "Signings open in rounds 1–3 and 12–14."
			Style.prose(s,why,Rect2(29,y,504,70),26,SOFT,2))
	a.follow_faces(card)
	a.button("Remove from shortlist" if e.get("tracked",false) else "Add to shortlist",752,track_agent.bind(a,p.id,index,view),112,524,66).mark = "star"
	if ready:
		var go = a.button("Sign and release",828,sign_free.bind(a,p.id),112,524,68)
		go.strong = true
	a.panel(672,214,1154,698,"Market","%d players"%rows.size())
	var start = index/8*8
	for n in mini(rows.size()-start,8):
		var row = rows[start+n]
		var who = row.player
		var b = a.row("%s, %s"%[who.name,who.position],690,272+n*78,1118,71,agents.bind(a,start+n,view),func(s,ink,active):
			var quiet = ink if active else SOFT
			a.Face.paint(s,Rect2(20,0,71,71),a.faces,who,kit)
			Style.text(s,who.position,Rect2(104,0,64,71),28,ink if active else LIME,true)
			Style.text(s,who.name,Rect2(176,0,370,71),32,ink)
			if row.get("tracked",false): Style.icon(s,"star",Vector2(566,35),30,ink if active else Style.GOLD)
			Style.text(s,"Age %d"%who.age,Rect2(604,0,110,71),25,quiet)
			Style.text(s,"Pot %d"%who.potential,Rect2(724,0,110,71),25,quiet)
			Style.text(s,money(Free.cost(who)),Rect2(836,0,160,71),28,ink,true,Style.RIGHT)
			Style.rating(s,Rect2(1022,15,74,42),who.rating))
		b.chosen = start+n==index
		a.follow_faces(b)
		if start+n==index: b.grab_focus()
	if start>0: a.button("Previous",930,agents.bind(a,start-8,view),1138,330,72)
	if start+8<rows.size(): a.button("Next",930,agents.bind(a,start+8,view),1486,340,72)

func sign_free(a,id):
	if a.career.mode=="manager" and Free.recruit_free(a.career,a.career.club_id,id):
		a.career._save()
		transfers(a,"Signed on a free transfer")
	else: agents(a)

# ---- coach review ----

func accept_target(a,impact):
	Coach.start(a.career,impact)
	coach_review(a)

func coach_review(a):
	var c = a.career
	var r = Coach.report(c)
	var plan = c.match_plan()
	var p = c.squad()[9]
	a.clear("club")
	a.header("Coach review    /    "+p.name)
	a.stand(a.club_kit(),94,214,430,698,0.0,p)
	a.panel(542,214,1284,220,plan.role,plan.status)
	a.paint(542,274,1284,160,func(s):
		Style.text(s,plan.reason,Rect2(28,0,1228,40),29,WHITE)
		for i in 3:
			var fact = [["Trust",c.trust],["Fitness",c.fitness],["Form","%.1f"%c.form]][i]
			Style.text(s,fact[0],Rect2(28+i*412,60,160,34),25,SOFT)
			Style.text(s,fact[1],Rect2(230+i*412,54,150,40),40,LIME,true,Style.RIGHT)
			Style.meter(s,Rect2(28+i*412,104,352,12),[c.trust/100.0,c.fitness/100.0,c.form/10.0][i]))
	var title = "Choose a target" if r.is_empty() else "Goal or assist" if r.impact else "Rating of 6.5 or higher"
	var outcome = "" if r.is_empty() else "%d of 2   •   in progress"%r.hits if r.active else "Achieved, +%d trust"%r.bonus if r.hits>=2 else "Target missed"
	a.panel(542,452,1284,460 if r.get("active",false) else 300,title,outcome)
	if r.is_empty() or r.games.is_empty():
		a.paint(542,512,1284,230,func(s):
			Style.text(s,"Meet the target in two of your next three senior league matches.",Rect2(28,20,1228,44),31,WHITE)
			Style.text(s,"Played and simulated matches count. Matches on the bench do not.",Rect2(28,72,1228,38),26,SOFT)
			Style.text(s,"Changing clubs ends the review.",Rect2(28,112,1228,38),26,SOFT))
	else:
		a.paint(542,512,1284,240,func(s):
			for i in r.games.size():
				var g = r.games[i]
				var y = i*76
				if i%2==0: s.draw_rect(Rect2(18,y,1248,72),Color("ffffff0c"))
				Style.check(s,Vector2(50,y+36),g.hit)
				Style.text(s,g.opponent,Rect2(92,y,420,72),31,WHITE)
				Style.text(s,"%d min"%g.minutes,Rect2(530,y,130,72),27,SOFT)
				Style.text(s,("Clean sheet" if g.conceded==0 else "%d conceded"%g.conceded) if g.has("conceded") else "%s   •   %s"%[plural(g.goals,"goal"),plural(g.assists,"assist")],Rect2(680,y,320,72),27,SOFT)
				Style.text(s,"%.2f"%g.rating,Rect2(1010,y,110,72),38,Style.score(g.rating),true,Style.RIGHT)
				Style.text(s,"Met" if g.hit else "Missed",Rect2(1130,y,120,72),27,LIME if g.hit else Style.MUTE,false,Style.RIGHT))
	if not r.get("active",false):
		for i in 2:
			var goal = a.home.tile(a,542+i*651,770,633,142,accept_target.bind(a,i==1))
			goal.title = ["CONSISTENCY","IMPACT"][i]
			goal.note = ["Rating of 6.5 or higher   •   +4 trust","Goal or assist   •   +6 trust"][i]
			goal.mark = ["chart","ball"][i]
			goal.px = 44
			if i==0:
				a.first = goal
				goal.grab_focus()
	a.button("Development",930,development.bind(a),94,330,72)
	a.button("My career",930,pathway.bind(a,1),442,330,72)

# ---- my career ----

const SECTIONS = ["Training","Manager","Agent","Country","Milestones","Positions"]

func act(a,callback,tab):
	callback.call()
	pathway(a,tab)

func pathway(a,tab=0,page=0):
	var c = a.career
	var p = c.squad()[9]
	if tab==5 and not c.Roles.active(c): tab = 0
	# There is no manager to see without a club.
	if tab==1 and c.Contract.unattached(c): tab = 2
	a.clear("club")
	a.home.base(a,true)
	var strip = []
	# Positions stand right behind the training, that is where people look for them.
	for i in [0,5,1,2,3,4]: if i<5 or c.Roles.active(c): strip.append([SECTIONS[i].to_upper(),260,pathway.bind(a,i)])
	var tabs = a.home.nav(a,strip,SECTIONS[tab].to_upper())
	a.home.footer(a,"",false,a.home.SUBTABS,1022)
	a.first = tabs[strip.find_custom(func(x): return x[0]==SECTIONS[tab].to_upper())]
	match tab:
		0: _training(a,c,p)
		1: _manager(a,c,p)
		2: _agent(a,c,p)
		3: _country(a,c,p)
		4: _milestones(a,c,p,page)
		5:
			a.positions_ui.show(a)
			return
	a.button("Development",930,development.bind(a),94,330,72)
	a.button("Career hub",930,a.hub,442,330,72)
	if tab==1: a.button("Team tactics",930,a.tactics,790,330,72).mark = "tactics"
	a.first.grab_focus()

func _portrait(a,c,p,x=94,w=430):
	a.stand(a.club_kit(),x,214,w,698,.09,p)
	a.paint(x,214,w,698,func(s):
		Style.fade(s,Rect2(2,574,w-4,122),Style.blue("04102a00"),Style.blue("04102ae6"),true)
		Style.text(s,"%.1f"%c.skill,Rect2(26,18,200,80),82,LIME,true)
		Style.text(s,"OVERALL",Rect2(30,94,160,30),23,SOFT)
		Style.text(s,p.name.to_upper(),Rect2(26,610,w-50,46),40,WHITE,true)
		Style.text(s,"%s   •   Age %d"%[p.position,p.age],Rect2(27,654,w-50,30),24,SOFT))

## All figures of the career of the user's player, in every competition.
func _ever(c) -> Dictionary: return c.Keeper.book(c).all if c.Keeper.mine(c) else c.Tally.total(c,c.Tally.EVER)

func _training(a,c,p):
	_portrait(a,c,p)
	a.panel(542,214,1284,698,"Personal session","Done for this round" if c.trained else "One attribute each round")
	a.home.type(a,"The next session opens after your match." if c.trained else "Adds 1 to the attribute and 2 to trust. Costs up to 9 fitness. You are at %d."%c.fitness,570,280,27,1230,SOFT)
	for i in 6:
		var key = c.Development.TRAITS[i]
		var full = p[key]>=mini(99,p.potential+4)
		var area = Rect2(560+(i%2)*632,338+(i/2)*188,616,174)
		var job = func(s,ink,active):
			Style.icon(s,["speed","target","ball","tactics","shield","heart"][i],Vector2(60,64),62,ink if active else LIME)
			Style.text(s,c.Keeper.label(p,key).to_upper(),Rect2(116,24,330,50),44,ink,true)
			Style.text(s,"At its limit" if full else "Session complete" if c.trained else "+1 this round",Rect2(118,74,330,32),25,ink if active else SOFT)
			Style.text(s,p[key],Rect2(440,18,150,90),84,ink if active else Style.grade(p[key]),true,Style.RIGHT)
			Style.meter(s,Rect2(28,128,560,14),p[key]/100.0,Style.NAVY if active else Style.grade(p[key]),Color("00000030") if active else Color("ffffff1c"))
		if c.trained or full:
			a.paint(area.position.x,area.position.y,area.size.x,area.size.y,func(s):
				Style.slab(s,Rect2(Vector2.ZERO,area.size),Style.blue("0b1f42b0"),Style.blue("081937b0"),26)
				job.call(s,SOFT,false))
		else:
			var b = a.home.tile(a,area.position.x,area.position.y,area.size.x,area.size.y,act.bind(a,c.train.bind([3,1,2,5,6,7][i]),0))
			b.accessibility_name = "%s, %d"%[c.Keeper.label(p,key),p[key]]
			b.content = job

func _manager(a,c,p):
	var plan = c.match_plan()
	var rival = c.squad()[plan.reserve]
	var kit = a.club_kit()
	var tone = a.home.tone_of(a)
	a.panel(94,214,760,698,"Your place",plan.status)
	var duel = a.paint(94,274,760,638,func(s):
		for i in 2:
			var who = [p,rival][i]
			var x = 26+i*362
			Style.slab(s,Rect2(x,0,346,300),Color(tone,.42).darkened(.3),Color(tone,.10),20)
			a.Face.paint(s,Rect2(x+46,20,254,254),a.faces,who,kit)
			Style.text(s,"YOU" if i==0 else "RIVAL",Rect2(x+18,10,150,32),25,LIME if i==0 else Style.GOLD)
			Style.rating(s,Rect2(x+252,14,76,44),who.rating)
			Style.text(s,who.name.to_upper(),Rect2(x+10,308,326,42),33,WHITE,true,Style.CENTRE)
		Style.text(s,plan.role.to_upper()+("   •   "+plan.position if plan.position!=p.position else ""),Rect2(28,372,700,58),54,LIME,true)
		Style.prose(s,plan.reason,Rect2(29,430,700,70),27,WHITE,2)
		for i in 3:
			var fact = [["Trust",c.trust,c.trust/100.0],["Form","%.1f"%c.form,c.form/10.0],["Fitness",c.fitness,c.fitness/100.0]][i]
			Style.text(s,fact[0],Rect2(28+i*238,520,110,32),24,SOFT)
			Style.text(s,fact[1],Rect2(130+i*238,514,96,40),36,WHITE,true,Style.RIGHT)
			Style.meter(s,Rect2(28+i*238,562,206,11),fact[2]))
	a.follow_faces(duel)
	var r = p.get("promise",{})
	a.panel(872,214,954,420,"Talk to the manager","Once each round")
	var spoken = p.get("talk_round","")==str([c.season,c.week])
	if spoken:
		a.paint(872,274,954,340,func(s):
			Style.icon(s,"talk",Vector2(477,100),110,LIME)
			Style.prose(s,p.feedback,Rect2(70,180,814,70),30,WHITE,2))
	else:
		for i in 2:
			var b = a.home.tile(a,890,282+i*112,918,102,act.bind(a,Pathway.talk.bind(c,i==0),1))
			b.title = ["ASK FOR MORE MINUTES","COMMIT TO TRAINING"][i]
			b.note = ["+3 trust with form of 6.8 or better, otherwise −2","+1 trust"][i]
			b.mark = ["clock","cone"][i]
			b.px = 38
	var jobs = a.home.tile(a,890,506,918,102,a.duties_ui.open.bind(a,pathway.bind(a,1)))
	jobs.title = "SET PIECES"
	jobs.note = "Ask for penalties, free kicks or corners"
	jobs.mark = "target"
	jobs.px = 38
	a.panel(872,652,954,260,"Playing time agreed","" if r.is_empty() else "Paused on loan" if p.has("loan") else r.status)
	if r.is_empty():
		a.home.type(a,"Agree minutes during contract talks to hold the club to them.",900,730,27,900,SOFT)
	else:
		a.paint(872,712,954,110,func(s):
			Style.text(s,"%d of %d minutes"%[r.played,r.target],Rect2(28,0,500,44),36,WHITE,true)
			Style.text(s,"Round %d of 6"%r.rounds,Rect2(600,0,326,44),26,SOFT,false,Style.RIGHT)
			Style.meter(s,Rect2(28,54,898,18),float(r.played)/r.target))
		if r.status=="Shortfall" and not p.has("loan"):
			a.button("Request a review",826,act.bind(a,c.Inbox.review.bind(c),1),890,918,66).strong = true

func _agent(a,c,p):
	a.panel(94,214,640,698,"Contract",c.club)
	var kit = a.club_kit()
	var tone = a.home.tone_of(a)
	var index = a.home.index_of(a,c.club_id)
	var card = a.paint(94,274,640,260,func(s):
		Style.fade(s,Rect2(2,0,636,260),Color(tone,.10),Color(tone,.50))
		a.Face.paint(s,Rect2(370,0,260,260),a.faces,p,kit)
		a.home.paint_crest(s,index,Rect2(28,22,104,112))
		Style.text(s,money(c.wage),Rect2(28,150,300,60),58,LIME,true)
		Style.text(s,"a week",Rect2(30,208,200,32),25,SOFT))
	a.follow_faces(card)
	a.stats(122,556,590,250,[["Seasons left","None" if c.Contract.unattached(c) else "Last one" if c.years==1 else c.years,Style.GOLD if c.years==1 else LIME],["Bank account",millions(c.earnings)],["Reputation","%d / 100"%Pathway.reputation(c)],["Offers",c.offers.size()]],2)
	a.button("Transfer centre",824,transfers.bind(a),112,604,70).mark = "transfer"
	if p.has("loan"):
		var loan = p.loan
		a.panel(752,214,1074,698,"On loan from "+c.CLUBS[loan.parent],"Until round %d"%loan.end if loan.has("end") else "Until the season ends")
		a.paint(752,274,1074,250,func(s):
			Style.text(s,loan.get("minutes",0),Rect2(28,16,300,130),130,LIME,true)
			Style.text(s,"league minutes played",Rect2(32,146,500,36),28,SOFT)
			if loan.has("end"):
				Style.meter(s,Rect2(28,196,1018,16),loan.minutes/180.0)
				Style.text(s,"180 minutes unlock a stay to the end of the season",Rect2(560,146,486,36),24,SOFT,false,Style.RIGHT))
		var report = a.button("Permanent offer" if loan.has("bid") else "Loan report",560,loan_report.bind(a),770,1038,80)
		report.strong = loan.has("bid")
		report.mark = "file"
		if loan.has("end") and loan.minutes>=180:
			a.button("Extend to the end of the season",656,act.bind(a,c.Terms.extend.bind(c),2),770,1038,80).strong = true
		return
	if c.Contract.unattached(c):
		a.panel(752,214,1074,698,"Free agent","Sign at any time")
		var ways = [["REVIEW OFFERS",plural(c.offers.size(),"offer")+" this round","transfer",transfers.bind(a)],["TRIAL MATCHES","Earn an offer in 30 minutes","whistle",a.contract_ui.trials.bind(a)],
			["CLUBS ABROAD","No transfer fee, no window","globe",a.global_ui.show_panel.bind(a,1,3)],["TRAIN ALONE","Keeps you fit while you wait","cone",development.bind(a)]]
		for i in ways.size():
			var way = a.home.tile(a,770,286+i*144,1038,128,ways[i][3])
			way.title = ways[i][0]
			way.note = ways[i][1]
			way.mark = ways[i][2]
			way.px = 44
		return
	a.panel(752,214,1074,698,"Next move","Windows open in rounds 1–3 and 12–14")
	if c.signed or not c.Contract.agreed(c).is_empty() or a.Academy.active(c):
		a.paint(752,274,1074,600,func(s):
			Style.icon(s,"clock",Vector2(537,200),130,Color(SOFT,.55))
			Style.text(s,"NO MOVES FOR NOW",Rect2(40,300,994,60),50,WHITE,true,Style.CENTRE)
			Style.text(s,"You join %s in the summer."%c.CLUBS[c.Contract.agreed(c).club] if not c.Contract.agreed(c).is_empty() else "Your agent waits during academy football and after a signing.",Rect2(40,362,994,40),27,SOFT,false,Style.CENTRE))
		return
	if p.get("listed",false):
		a.paint(770,282,1038,96,func(s):
			Style.slab(s,Rect2(0,0,1038,96),Style.blue("14376ff2"),Style.blue("0a2149f6"),24)
			Style.icon(s,"transfer",Vector2(56,48),50,LIME)
			Style.text(s,"LISTED FOR TRANSFER",Rect2(106,8,600,48),40,WHITE,true)
			Style.text(s,"Clubs in need of your position look at you first.",Rect2(107,52,800,32),24,SOFT))
	else:
		var ask_out = a.home.tile(a,770,282,1038,96,act.bind(a,Pathway.request.bind(c),2))
		ask_out.title = "REQUEST A TRANSFER"
		ask_out.note = "Brings more offers   •   −4 trust"
		ask_out.mark = "transfer"
		ask_out.px = 40
	a.home.type(a,"LOAN CLUBS",782,404,24,400,LIME)
	a.home.type(a,"Six rounds can be extended after 180 minutes",1200,404,23,600,SOFT,false,HORIZONTAL_ALIGNMENT_RIGHT)
	var hosts = Pathway.hosts(c)
	if hosts.is_empty():
		a.home.type(a,"No club has a place for you right now.",782,470,30,1000,WHITE)
	for i in hosts.size():
		var y = 444+i*150
		var host = hosts[i]
		a.paint(770,y,1038,138,func(s):
			Style.slab(s,Rect2(0,0,1038,138),Color("ffffff10"),Color("ffffff08"),24)
			a.home.paint_crest(s,a.home.index_of(a,host),Rect2(22,18,96,102))
			Style.text(s,c.CLUBS[host].to_upper(),Rect2(140,20,410,50),38,WHITE,true)
			Style.text(s,"You would replace %s, %d"%[c.Keeper.incumbent(c,c.rosters[host]).name,c.Keeper.incumbent(c,c.rosters[host]).rating],Rect2(141,72,410,34),23,SOFT))
		a.button("Six rounds",y+34,act.bind(a,Pathway.loan.bind(c,host,true),2),1336,218,70).centred = true
		a.button("Season",y+34,act.bind(a,Pathway.loan.bind(c,host),2),1566,218,70).centred = true

func _country(a,c,p):
	var known = a.Kits.NATIONAL.has(p.nation)
	var kit = a.Kits.national(p.nation) if known else a.club_kit()
	a.stand(kit,94,214,430,698,.06,p)
	a.paint(94,214,430,698,func(s):
		a.home.Flag.paint(s,Rect2(26,26,108,72),p.nation)
		Style.fade(s,Rect2(2,600,426,96),Style.blue("04102a00"),Style.blue("04102ae6"),true)
		Style.text(s,p.nation.to_upper(),Rect2(26,632,380,50),44,WHITE,true))
	var youth = c.youth.filter(func(r):return r.status=="Selected").size()
	a.panel(542,214,1284,300,"International career","Senior" if p.age>=18 else "Under 18")
	a.stats(570,286,1230,200,[["Senior caps",p.get("caps",0)],["Senior goals",p.get("international_goals",0)],["U18 matches",youth],["World ranking",a.Nations.place(c,p.nation) if a.Youth.region(p.nation)!="" else "–",Style.GOLD]],4)
	var Nations = a.Nations
	var place = Nations.standing(c)
	var team = {"GK":"goalkeepers","DEF":"defenders","MID":"midfielders","FWD":"forwards"}[place.kind]
	a.panel(542,532,1284,232,"Getting picked","The best 23 of the country")
	a.paint(542,592,1284,170,func(s):
		for i in 3:
			var ok = [not a.Academy.active(c),c.fitness>=60,place.rank<=place.places][i]
			Style.check(s,Vector2(48,22+i*50),ok)
			Style.text(s,["Out of the academy","Fitness of 60 or more","One of the best %d %s of %s"%[place.places,team,p.nation]][i],Rect2(86,i*50,800,44),28,WHITE if ok else SOFT)
			Style.text(s,["Age %d"%p.age,"Fitness %d"%c.fitness,"%s, needs about %d"%[a.home.ordinal(place.rank).to_lower(),place.need]][i],Rect2(880,i*50,376,44),27,SOFT,false,Style.RIGHT))
	a.button("National team",782,a.nations_ui.show.bind(a),542,633,130).mark = "globe"
	a.button("Under 18 record",782,a.global_ui.international.bind(a,c.competition_key,0,true),1193,633,130).mark = "star"

func _milestones(a,c,p,page):
	var fame = Pathway.reputation(c)
	a.panel(94,214,560,698,"Reputation","Out of 100")
	a.paint(94,274,560,320,func(s):
		var used = Style.measure(fame,220,true)
		Style.text(s,fame,Rect2(28,0,504,220),220,LIME,true)
		Style.meter(s,Rect2(28,236,504,20),fame/100.0)
		Style.text(s,"Helps your agent in wage talks",Rect2(29,266,500,36),25,SOFT))
	a.stats(122,622,510,264,[["Matches",c.Tally.total(c,c.Tally.EVER).apps]]+c.Keeper.tiles(p,_ever(c))+[["Player of the match",p.get("motm",0),Style.GOLD]],2)
	var log = p.get("journal",[])
	a.panel(672,214,1154,698,"Milestones","%d so far"%log.size())
	if log.is_empty():
		a.paint(672,274,1154,600,func(s):
			Style.icon(s,"medal",Vector2(577,200),140,Color(SOFT,.55))
			Style.text(s,"YOUR STORY STARTS HERE",Rect2(40,310,1074,60),50,WHITE,true,Style.CENTRE)
			Style.text(s,"Debuts, goals, caps, moves and awards are kept on this page.",Rect2(40,372,1074,40),27,SOFT,false,Style.CENTRE))
	a.paint(690,274,1118,630,func(s):
		for i in mini(8,log.size()-page*8):
			# Stored as date, title and club in one line.
			var part = log[page*8+i].split("     ",false)
			var y = i*78
			if i%2==0: s.draw_rect(Rect2(0,y,1118,74),Color("ffffff0c"))
			Style.icon(s,"star",Vector2(42,y+37),36,Style.GOLD)
			Style.text(s,part[0],Rect2(82,y,150,74),24,SOFT)
			Style.text(s,part[1] if part.size()>1 else "",Rect2(240,y,560,74),30,WHITE)
			Style.text(s,part[-1].trim_prefix("/").strip_edges() if part.size()>2 else "",Rect2(810,y,290,74),25,SOFT,false,Style.RIGHT))
	if page>0: a.button("Newer",930,pathway.bind(a,4,page-1),1138,330,72)
	if log.size()>8*(page+1): a.button("Older",930,pathway.bind(a,4,page+1),1486,340,72)

# ---- inbox ----

func inbox(a,page=0):
	var c = a.career
	var mail = c.Inbox.rows(c)
	var unread = c.Inbox.unread(c)
	a.clear("club")
	var boss: bool = c.Office.active(c)
	a.header(("Academy inbox    /    " if a.Academy.active(c) else "Inbox    /    " if boss else "Agent inbox    /    ")+("%d unread"%unread if unread else "All read"))
	if mail.is_empty():
		a.panel(94,214,1732,698)
		a.paint(94,214,1732,698,func(s):
			Style.icon(s,"mail",Vector2(866,250),140,Color(SOFT,.55))
			Style.text(s,"NOTHING NEW",Rect2(40,350,1652,60),52,WHITE,true,Style.CENTRE)
			Style.text(s,"The board, your staff and other clubs write here." if boss else "The academy coach writes after your matches." if a.Academy.active(c) else "Selection, contract and loan updates arrive after matches.",Rect2(40,412,1652,40),28,SOFT,false,Style.CENTRE))
	for i in mini(5,mail.size()-page*5):
		var m = mail[page*5+i]
		var b = a.home.tile(a,94,214+i*140,1732,128,open_mail.bind(a,m))
		b.accessibility_name = "%s. %s"%[m.title,m.body]
		b.content = func(s,ink,active):
			var quiet = ink if active else SOFT
			var fresh = not m.read
			Style.icon(s,{"Offers":"transfer","Manager":"whistle","Coach":"whistle","Milestones":"star","Interest":"search","Legend":"trophy","Eleven":"shield","Place":"swap","Agent":"talk","Loan report":"file","Contract":"file","Medical":"heart","Cups":"trophy","Life":"star","Youth":"cap","Nations":"globe","Awards":"star","Board":"people","Scouting":"search","Market":"transfer","Academy":"cap","Jobs":"file","Story":"person"}.get(m.link,"mail"),Vector2(70,64),60,ink if active else LIME if fresh else Style.MUTE)
			if fresh: s.draw_circle(Vector2(108,32),9,Style.NAVY if active else Style.CORAL,true,-1,true)
			Style.text(s,m.title,Rect2(136,16,1080,48),38,ink if active or fresh else SOFT,true)
			# Longer mail takes two lines.
			if Style.measure(m.body,27)<=1160: Style.text(s,m.body,Rect2(138,66,1160,40),27,quiet)
			else: Style.prose(s,Style.brief(m.body),Rect2(138,60,1160,58),23,quiet,2)
			Style.text(s,m.date,Rect2(1310,18,380,32),24,quiet,false,Style.RIGHT)
			Style.text(s,"Open "+m.link.to_lower(),Rect2(1310,64,346,40),27,ink if active else LIME,false,Style.RIGHT)
			Style.chevron(s,Vector2(1680,85),9,ink if active else LIME)
		if i==0:
			a.first = b
			b.grab_focus()
	var foot = [a.button("Manager's office",930,a.office_ui.open.bind(a),94,330,72) if boss else a.button("Development",930,development.bind(a),94,330,72)]
	if page>0: foot.append(a.button("Newer",930,inbox.bind(a,page-1),442,330,72))
	if mail.size()>5*(page+1): foot.append(a.button("Older",930,inbox.bind(a,page+1),790,330,72))
	if unread>0: foot.append(a.button("Mark all read",930,read_all.bind(a,page),1486,340,72))
	a.chain(foot)

func c_of(a): return a.career

func read_all(a,page):
	for m in a.career.Inbox.rows(a.career): m.read = true
	a.career._save()
	inbox(a,page)

func open_mail(a,m):
	m.read = true
	a.career._save()
	if a.career.Office.active(a.career) and m.link in a.office_ui.TABS: a.office_ui.open(a,m.link)
	elif m.link=="Offers": transfers(a)
	elif m.link=="Contract": a.contract_ui.talks(a)
	elif m.link=="Medical": a.medical_ui.open(a)
	elif m.link=="Cups": a.global_ui.cups(a,a.career.competition_key)
	elif m.link=="Youth":
		if m.id.contains("academy "): a.academy_ui.show(a)
		else: a.youth_ui.show(a,"Talents" if m.id.contains("talent") else "Overview")
	elif m.link=="Nations": a.nations_ui.show(a,"Record" if " record" in m.id or " ball" in m.id else "Country")
	elif m.link=="Awards":
		var prize: String = m.id.get_slice("prize ",1).get_slice("\"",0) if "prize " in m.id else ""
		if a.Prizes.tonight(c_of(a))!="" and "\"gala "+a.Prizes.tonight(c_of(a)) in m.id: a.gala_ui.open(a)
		elif prize!="" and a.Prizes.own(c_of(a)).any(func(w): return w.id==prize and w.season==c_of(a).season-1 and not w.has("photo")): a.gala_ui.picture(a,prize,c_of(a).season-1)
		elif prize!="": a.awards_ui.show(a,"Awards",prize)
		else: a.awards_ui.show(a,"Months" if "month" in m.id else "Records" if "record" in m.id else "Evenings" if "place" in m.id else "Race")
	elif m.link=="Milestones": a.story_ui.open(a,"Milestones")
	elif m.link=="Interest": a.interest_ui.open(a)
	elif m.link=="Legend": a.life_ui.open(a,"Your club")
	elif m.link=="Eleven": a.eleven_ui.open(a)
	elif m.link=="Place": a.place_ui.open(a)
	elif m.link=="Coach": a.talks_ui.open(a)
	elif m.link=="Storyline": a.story_ui.open(a,"Storyline")
	elif m.link=="Skills": a.story_ui.open(a,"Skill moves")
	elif m.link=="Story": a.story_ui.open(a,"Abilities" if m.id.contains("ability") else "Ambitions" if m.id.contains("ambition") else "People")
	elif m.link=="Life": a.life_ui.open(a,"Sponsors" if "work with you" in m.title or "bonus" in m.title or "ended" in m.title else "Standing")
	elif m.link=="Position": pathway(a,5)
	elif m.link=="Loan report" and a.career.squad()[9].has("loan"): loan_report(a)
	elif m.link=="Loan report": pathway(a,2)
	else: pathway(a,2 if m.link=="Agent" else 1)

# ---- loans ----

func loan_report(a,note=""):
	var c = a.career
	var loan = c.squad()[9].loan
	a.clear("club")
	a.header("Loan report    /    "+(note if note!="" else c.club))
	_portrait(a,c,c.squad()[9])
	a.panel(542,214,1284,330,"What "+c.club+" want to see","Final match in round %d"%loan.get("end",c.rounds()))
	a.paint(542,274,1284,260,func(s):
		for i in 2:
			var x = 28+i*632
			var score = loan.minutes if i==0 else Buyout.average(loan)
			var goal = Buyout.MINUTES if i==0 else Buyout.RATING
			var done = score>=goal
			Style.text(s,["League minutes","Average rating"][i],Rect2(x,6,340,36),28,SOFT)
			Style.text(s,("%d"%score) if i==0 else "%.2f"%score,Rect2(x,46,340,110),110,LIME if done else WHITE,true)
			Style.text(s,("of %d"%goal) if i==0 else "of %.2f"%goal,Rect2(x+300,96,290,50),34,SOFT,false,Style.RIGHT)
			Style.meter(s,Rect2(x,176,590,20),float(score)/goal,LIME if done else Style.GOLD))
	a.button("Back to agent",930,pathway.bind(a,2),94,330,72)
	if loan.has("bid"):
		var d = loan.bid
		a.panel(542,562,1284,350,"Permanent contract",c.CLUBS[loan.parent]+" agree the sale",Style.GOLD)
		a.stats(570,634,1230,130,[["Weekly wage",money(d.wage)],["Contract","%d years"%d.years],["Signing bonus",money(d.bonus)],["Transfer fee",millions(d.fee)]],4)
		a.home.type(a,"Sign before the final loan match. %s stays at %s."%[c.Keeper.incumbent(c,c.rosters[loan.parent]).name,c.CLUBS[loan.parent]],570,800,26,1230,SOFT)
		a.button("Stay on loan",930,resolve_bid.bind(a,false),1034,330,72)
		a.button("Sign permanently",930,resolve_bid.bind(a,true),1382,444,72).strong = true
		return
	var message = "Reach both targets before the final match and the club can offer you a permanent contract."
	if loan.get("declined",false): message = "You turned the offer down. The loan runs until the agreed date."
	elif loan.get("unfunded",false): message = "You have done enough, but the club cannot afford the transfer yet."
	a.panel(542,562,1284,350,"Permanent move")
	a.paint(542,622,1284,280,func(s):
		Style.prose(s,message,Rect2(28,20,1228,110),32,WHITE,2)
		Style.text(s,"Only senior league matches count.",Rect2(28,150,1228,40),26,SOFT))

func resolve_bid(a,accept):
	if Buyout.decide(a.career,accept): pathway(a,2)
	else: loan_report(a,"The club can no longer complete this transfer")
