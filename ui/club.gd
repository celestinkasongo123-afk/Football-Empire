extends RefCounted
## Club screens: calendar, development, transfers, saves and substitutions.

const Style = preload("res://ui/style.gd")
const Market = preload("res://career/market.gd")
const DRILLS = ["Balanced","Finishing","Passing","Pace","Recovery"]
const DRILL_NOTES = [["cone","Best overall gain   •   −5 fitness"],["target","+1 finishing   •   −9 fitness"],
	["ball","+1 passing   •   −9 fitness"],["speed","+1 pace   •   −9 fitness"],["heart","+30 fitness"]]
const LIME = Style.LIME
const WHITE = Style.WHITE
const SOFT = Style.SOFT

static func money(value) -> String:
	var whole = str(absi(int(value)))
	var out = ""
	while whole.length()>3:
		out = ","+whole.right(3)+out
		whole = whole.left(-3)
	return ("−" if value<0 else "")+"£"+whole+out

static func millions(value) -> String:
	return "£%.1fM"%(value/1e6) if absf(value)>=1e6 else money(value)

func calendar(a):
	var c = a.career
	a.clear("club")
	a.header("Calendar    /    "+c.club)
	var rows = ceili(c.rounds()/2.0)
	var step = minf(60,660.0/rows)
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
		Style.text(s,"Transfer window",Rect2(x+244,0,220,72),25,SOFT))

func _calendar_row(s,a,c,n,area):
	var pair = c.fixtures(n)[0]
	var home = pair[0]==c.club_id
	var rival = c.opponent_id(n)
	var next = n==c.week
	var y = area.position.y
	var h = area.size.y
	var px = clampi(roundi(h*.56),18,28)
	if next:
		Style.slab(s,area,Color("defe84"),Color("b4ec24"),0)
	elif (n%2)==0:
		s.draw_rect(area,Color("ffffff0c"))
	var ink = Style.NAVY if next else WHITE
	var quiet = Style.NAVY if next else SOFT
	Style.text(s,"%02d"%n,Rect2(10,y,44,h),px,quiet,false,Style.CENTRE)
	Style.text(s,c.match_date(n).left(-5),Rect2(64,y,104,h),px,quiet)
	Style.text(s,"H" if home else "A",Rect2(168,y,40,h),px,quiet,false,Style.CENTRE)
	a.home.paint_crest(s,a.home.index_of(a,rival),Rect2(218,y+2,h,h-4))
	Style.text(s,c.CLUBS[rival],Rect2(230+h,y,356,h),px+1,ink)
	var mark = 620
	if n in [6,12,20]: Style.icon(s,"trophy",Vector2(mark,y+h*.5),h*.62,Style.NAVY if next else Style.GOLD)
	if n<=3 or n in [12,13,14]: Style.icon(s,"transfer",Vector2(mark+36,y+h*.5),h*.62,Style.NAVY if next else Color(LIME,.75))
	if next:
		Style.text(s,"NEXT",Rect2(690,y,126,h),px+4,ink,true,Style.RIGHT)
	elif n<c.week:
		var count = c.CLUBS.size()/2
		for j in count:
			var item = c.archive[((c.season-1)*c.rounds()+n-1)*count+j]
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
		Style.fade(s,Rect2(2,574,536,122),Color("04102a00"),Color("04102ae6"),true)
		Style.text(s,p.position+"   •   "+p.nation,Rect2(28,618,484,34),30,WHITE,true)
		Style.text(s,"Age %d   •   %s foot   •   %d cm"%[p.age,p.foot,p.get("height_cm",180)],Rect2(29,652,484,30),24,SOFT))
	a.panel(652,214,540,698,"Attributes")
	a.paint(652,274,540,630,func(s):
		var fields = a.formation.DEVELOPMENT.TRAITS
		for i in fields.size():
			var y = i*58
			var value = p[fields[i]]
			Style.text(s,fields[i].capitalize(),Rect2(28,y,150,46),28,WHITE)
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
	if c.trained:
		a.paint(1210,274,616,630,func(s):
			Style.icon(s,"star",Vector2(308,180),150,LIME)
			Style.text(s,"SESSION COMPLETE",Rect2(20,290,576,60),52,WHITE,true,Style.CENTRE)
			Style.text(s,"The next one opens after your match.",Rect2(20,352,576,40),28,SOFT,false,Style.CENTRE))
	else:
		for i in DRILLS.size():
			var row = a.home.tile(a,1228,282+i*125,580,112,drill.bind(a,i))
			row.title = DRILLS[i].to_upper()
			row.note = DRILL_NOTES[i][1]
			row.mark = DRILL_NOTES[i][0]
			row.px = 40
			if i==0:
				a.first = row
				row.grab_focus()
	a.button("Back",930,a.hub,94,330,72)

func drill(a,index):
	a.career.train(index)
	development(a)

func transfers(a,note=""):
	var c = a.career
	a.clear("club")
	a.header("Transfers    /    "+("Window open" if Market.open(c) else "Window closed"))
	var player = c.mode=="player"
	if player: _contract(a,c)
	else: _business(a,c)
	if note!="":
		a.paint(1240,930,586,72,func(s): Style.text(s,note,Rect2(0,0,586,72),26,LIME,false,Style.RIGHT))
	a.button("Back",930,a.hub,94,330,72)
	a.button("World scouting",930,a.global_ui.show_panel.bind(a,1,3),442,380,72).mark = "globe"
	a.button("Transfer log",930,log_screen.bind(a),840,380,72).mark = "file"

func _contract(a,c):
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
		Style.text(s,"a week",Rect2(40+used,140,120,40),26,SOFT))
	a.follow_faces(plate)
	a.stats(122,508,590,270,[["Seasons left",c.years],["Career earnings",millions(c.earnings)],["Manager trust",c.trust],["Club budget",millions(c.budgets[c.club_id])]],2)
	var extend = a.button("Extend contract",806,renew.bind(a),122,584,78)
	extend.strong = true
	extend.disabled = c.signed or c.years>=3
	if extend.disabled:
		extend.text = "Contract runs three seasons" if c.years>=3 else "Contract signed this window"
		a.first = null
	a.panel(752,214,1074,698,"Offers","Windows open in rounds 1–3 and 12–14")
	if c.offers.is_empty():
		a.paint(752,274,1074,630,func(s):
			Style.icon(s,"transfer",Vector2(537,220),130,Color(SOFT,.55))
			Style.text(s,"NO OFFERS RIGHT NOW",Rect2(40,310,994,60),48,WHITE,true,Style.CENTRE)
			Style.text(s,"Good form brings clubs back in the next window.",Rect2(40,370,994,40),28,SOFT,false,Style.CENTRE))
	for i in c.offers.size():
		var offer = c.offers[i]
		var card = a.home.tile(a,776,280+i*308,1026,292,review.bind(a,i))
		var index = a.home.index_of(a,offer.club)
		var rank = c.standings().map(func(r):return r.name).find(c.CLUBS[offer.club])+1
		card.accessibility_name = "Offer from %s, %s a week"%[c.CLUBS[offer.club],money(offer.wage)]
		card.content = func(s,ink,active):
			var quiet = ink if active else SOFT
			a.home.paint_crest(s,index,Rect2(34,44,184,196))
			Style.text(s,c.CLUBS[offer.club].to_upper(),Rect2(256,26,560,62),56,ink,true)
			Style.text(s,"%s in the table"%a.home.ordinal(rank).to_lower(),Rect2(258,84,500,34),27,quiet)
			for k in 4:
				var x = 258+k*184
				Style.text(s,["Weekly wage","Contract","Signing bonus","Transfer fee"][k],Rect2(x,142,176,30),22,quiet)
				Style.text(s,[money(offer.wage),"%d seasons"%offer.years,money(offer.bonus),millions(offer.fee)][k],Rect2(x,172,172,48),38,(ink if active else LIME) if k==0 else ink,true)
			Style.text(s,"REVIEW OFFER",Rect2(258,234,400,38),32,ink if active else LIME,true)
			Style.chevron(s,Vector2(982,146),20,ink if active else LIME,5)
		if i==0:
			a.first = card
			card.grab_focus()

func _business(a,c):
	a.panel(94,214,640,698,"League business",c.club)
	a.stats(122,296,590,270,[["Transfer budget",millions(c.budgets[c.club_id])],["Squad rating","%.1f"%c.skill],["Moves this season",c.deals.filter(func(d):return d.season==c.season).size()],["Window","Open" if Market.open(c) else "Closed"]],2)
	var scout = a.home.tile(a,122,606,584,270,a.global_ui.show_panel.bind(a,1,3))
	scout.photo = 2
	scout.anchor = .19
	scout.title = "SCOUT A\nSTRIKER"
	scout.note = "Sign forwards from other leagues"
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

func review(a,index):
	var c = a.career
	var offer = c.offers[index]
	var p = c.squad()[9]
	a.clear("offer")
	a.header("Join "+c.CLUBS[offer.club]+"?")
	var id = a.home.index_of(a,offer.club)
	_move_page(a,c,p,id,c.CLUBS[offer.club],offer,"Your squad and fixtures change straight away.")
	a.button("Back to offers",930,transfers.bind(a),760,430,72)
	var sign = a.button("Sign contract",930,sign_offer.bind(a,index),1206,620,72)
	sign.strong = true

## Shared page for a move at home or abroad: the player in the new strip beside
## a comparison of terms.
func _move_page(a,c,p,id,club_name,offer,note):
	var kit = a.Kits.pair(id,id+1)[0]
	a.stand(kit,94,214,648,788,0.0,p)
	a.paint(94,214,648,788,func(s):
		a.home.paint_crest(s,id,Rect2(28,28,150,160)))
	a.panel(760,214,1066,698,"Terms",note)
	a.paint(760,280,1066,630,func(s):
		a.home.paint_crest(s,a.home.index_of(a,c.club_id),Rect2(434,0,86,92))
		a.home.paint_crest(s,id,Rect2(804,0,86,92))
		Style.text(s,c.club,Rect2(330,94,294,34),27,SOFT,false,Style.CENTRE)
		Style.text(s,club_name,Rect2(700,94,294,34),27,WHITE,false,Style.CENTRE)
		var now = c._strength(c.club_id)
		var rows = [["Weekly wage",money(c.wage),money(offer.wage),signi(offer.wage-c.wage)],
			["Seasons",str(c.years),str(offer.years),signi(offer.years-c.years)],
			["Signing bonus","–",money(offer.bonus),1],["Transfer fee","–",millions(offer.fee),0]]
		var next = c._strength(offer.club) if offer.has("club") else offer.strength
		rows.append(["Squad rating","%.1f"%now,"%.1f"%next,signi(roundi((next-now)*10))])
		var table = c.standings().map(func(r):return r.name)
		var here = table.find(c.club)+1
		var there = table.find(club_name)+1 if offer.has("club") else offer.place
		rows.append(["League position",a.home.ordinal(here),a.home.ordinal(there),signi(here-there)])
		for i in rows.size():
			var y = 144+i*78
			if i%2==0: s.draw_rect(Rect2(18,y,1030,74),Color("ffffff0c"))
			Style.text(s,rows[i][0],Rect2(40,y,290,74),29,SOFT)
			Style.text(s,rows[i][1],Rect2(330,y,294,74),38,WHITE,true,Style.CENTRE)
			Style.text(s,rows[i][2],Rect2(700,y,294,74),44,LIME if rows[i][3]>0 else Style.CORAL if rows[i][3]<0 else WHITE,true,Style.CENTRE)
			if rows[i][3]!=0:
				var up = rows[i][3]>0
				var at = Vector2(662,y+37)
				s.draw_colored_polygon(PackedVector2Array([at+Vector2(-11,7 if up else -7),at+Vector2(11,7 if up else -7),at+Vector2(0,-9 if up else 9)]),LIME if up else Style.CORAL))

func sign_offer(a,index):
	if a.career.accept_offer(index):
		transfers(a,"Contract signed. Meet your new team in Squad.")
	else:
		transfers(a,"This offer has expired.")

func renew(a):
	transfers(a,"Contract extended." if a.career.renew() else "An extension is unavailable under the current contract.")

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
		["Goals",c.goals] if c.mode=="player" else ["Seasons",c.season_log.size()],["Assists",c.assists] if c.mode=="player" else ["Targets met",c.targets_met],["Autosave","Failed" if c.save_error else "On",Style.CORAL if c.save_error else LIME]],3)
	if note!="":
		a.paint(450,930,1376,72,func(s): Style.text(s,note,Rect2(0,0,1376,72),30,LIME,true,Style.RIGHT))
	a.button("Back",930,a.hub,94,330,72)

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
	var squad = a.career.squad()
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
		var allowed = slot>=0 and not used and (slot==0)==(p.position=="GK")
		var b = a.lineup_row(p,kit,1180,270+(i-11)*76,628,make_change.bind(a,slot,i),p.rating,"used" if used else "rating",70)
		b.disabled = not allowed
		if allowed and not focus: focus = b
	if focus: focus.grab_focus()
	if g.minute<1 or g.minute>=89:
		a.home.type(a,"Available from minute 1 until minute 89.",1190,812,25,610,LIME)
	var back = a.button("Back to pause",866,a.pause,1180,628,66)
	if a.canvas.get_viewport().gui_get_focus_owner()==null: back.grab_focus()

func make_change(a,slot,reserve):
	if a.game.replace(slot,reserve,a.career.squad()[reserve]):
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
