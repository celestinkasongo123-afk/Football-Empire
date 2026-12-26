extends RefCounted
## Contract screens in Player Career: talks with the own club, deals for next
## season, the end of a contract and life without a club.

const Style = preload("res://ui/style.gd")
const Contract = preload("res://career/contract.gd")
const WHITE = Style.WHITE
const SOFT = Style.SOFT
static var LIME: Color:
	get: return Style.LIME
const VIEWS = {"key":"You are central to our plans.","fair":"We want you to stay.","short":"One more season, then we will see.","no":"We do not plan with you next season."}

func money(value): return preload("res://ui/club.gd").money(value)

static func until(c, years: int) -> String:
	return "Summer %d"%(2025+c.season+years)

## What the contract page of the transfer screen offers next: caption, action
## and whether it can be pressed.
func action(a) -> Array:
	var c = a.career
	if Contract.unattached(c):
		var t = Contract.talks(c)
		if t.get("status","")=="Open": return ["Last offer from "+c.club,talks.bind(a),true]
		return ["No club at the moment",talks.bind(a),false]
	if not Contract.agreed(c).is_empty(): return ["Pre-contract signed",talks.bind(a),false]
	if c.squad()[9].has("loan"): return ["Talks resume after the loan",talks.bind(a),false]
	if c.years>=3: return ["Contract runs three seasons",talks.bind(a),false]
	if c.signed: return ["Contract signed this window",talks.bind(a),false]
	return ["Contract talks",talks.bind(a),true]

## Shared negotiation sheet: the player in the club's shirt, today's terms beside
## the new ones, and the choices on the right.
func _sheet(a, id: int, club_name: String, deal: Dictionary, note: String, view: String):
	var kit = a.Kits.pair(id,id+1)[0]
	a.stand(kit,94,214,420,698,0.0,a.career.squad()[9])
	a.paint(94,214,420,698,func(s): a.home.paint_crest(s,id,Rect2(24,24,120,128)))
	a.club_ui._terms(a,a.career,id,club_name,deal,532,650,note)
	a.panel(1200,214,626,698,"Your terms")
	a.paint(1200,274,626,150,func(s):
		Style.icon(s,"talk",Vector2(66,58),58,LIME)
		Style.prose(s,view,Rect2(124,18,476,90),31,WHITE,2))

func _lengths(a, options: Array, chosen: int, pick: Callable):
	var c = a.career
	a.home.type(a,"LENGTH",1226,424,22,400,Style.MUTE)
	for i in options.size():
		var b = a.button(until(c,options[i]),460+i*76,pick.bind(options[i]),1218,584,66)
		b.chosen = options[i]==chosen
		if b.chosen: b.grab_focus()
	a.home.type(a,"Each extra year adds 5% to the wage",1226,466+options.size()*76,21,580,SOFT)

func _haggle(a, offer: Dictionary, again: Callable):
	if offer.has("reply"): a.home.type(a,offer.reply,1226,790,26,580,LIME)
	else: a.button("Ask for 12% more",776,func():
		Contract.ask_more(a.career,offer)
		again.call(),1218,584,62).mark = "talk"

## Talks with the club that holds the contract.
func talks(a, years := 0, note := ""):
	var c = a.career
	if not Contract.can_talk(c):
		a.club_ui.transfers(a,note)
		return
	var t = Contract.begin(c)
	c._save()
	a.clear("offer")
	a.header("Contract talks    /    "+(note if note!="" else c.club))
	var id = a.home.index_of(a,c.club_id)
	if t.status!="Open":
		_refused(a,c,t,id)
		return
	var options = Contract.lengths(c)
	if years not in options: years = options[-1]
	# Seasons in the comparison count from this one on.
	var deal = Contract.quote(t.offer,years,options[0])
	_sheet(a,id,c.club,deal,"Budget %s"%a.club_ui.millions(c.budgets[c.club_id]),VIEWS[t.view])
	_lengths(a,options,years,func(n): talks(a,n))
	_haggle(a,t.offer,func(): talks(a,years))
	a.button("Not now",930,a.club_ui.transfers.bind(a),94,330,72)
	a.button("Turn it down",930,func():
		Contract.refuse(c)
		a.club_ui.transfers(a,"You turned down %s"%c.club),442,330,72).tint = Style.CORAL
	a.button("Sign contract",930,func():
		if Contract.extend(c,years): a.club_ui.transfers(a,"New contract until %s"%until(c,c.years).to_lower())
		else: talks(a),1200,626,72).strong = true

func _refused(a, c, t, id):
	a.stand(a.club_kit(),94,214,420,698,0.0,c.squad()[9])
	a.panel(532,214,1294,698,"No agreement",c.club)
	var gap = Contract.worth(c)-c._strength(c.club_id)
	a.paint(532,274,1294,630,func(s):
		a.home.paint_crest(s,id,Rect2(40,24,150,160))
		Style.text(s,("TALKS ARE ON HOLD" if t.status=="Declined" else "NO NEW CONTRACT FOR NOW"),Rect2(230,30,1000,70),62,WHITE,true)
		Style.text(s,"You turned the last offer down." if t.status=="Declined" else VIEWS.no,Rect2(232,104,1000,44),32,SOFT)
		Style.text(s,"WHAT WOULD CHANGE THEIR MIND",Rect2(42,232,900,34),25,LIME,true)
		var rows = [["Level of the team","%.0f of %.0f"%[Contract.worth(c),c._strength(c.club_id)-10],gap>=-10],["Form of 6.8 or better","%.1f"%c.form,c.form>=6.8],["Trust of 70 settles it","%d"%c.trust,c.trust>=70]]
		for i in rows.size():
			var y = 280+i*70
			if i%2==0: s.draw_rect(Rect2(24,y,1246,66),Color("ffffff0c"))
			Style.check(s,Vector2(62,y+33),rows[i][2])
			Style.text(s,rows[i][0],Rect2(104,y,700,66),31,WHITE)
			Style.text(s,rows[i][1],Rect2(860,y,390,66),38,LIME if rows[i][2] else Style.GOLD,true,Style.RIGHT)
		Style.text(s,"You can ask again after round %d."%(t.week+Contract.PLEAS-1),Rect2(42,520,1200,40),29,SOFT))
	a.button("Back",930,a.club_ui.transfers.bind(a),94,330,72)
	a.button("My agent",930,a.club_ui.pathway.bind(a,2),442,330,72).mark = "talk"

## A free transfer for next season.
func ahead(a, index: int, years := 0):
	var c = a.career
	var list = Contract.suitors(c)
	if index>=list.size():
		a.club_ui.transfers(a)
		return
	var offer = list[index]
	if years==0: years = offer.years
	var deal = Contract.quote(offer,years,offer.years)
	a.clear("offer")
	a.header("Next season    /    "+c.CLUBS[offer.club])
	var id = a.home.index_of(a,offer.club)
	_sheet(a,id,c.CLUBS[offer.club],deal,"From summer %d"%(2026+c.season),"You finish the season at %s and join us for free."%c.CLUBS[Contract.owner(c)])
	a.home.type(a,"LENGTH",1226,424,22,400,Style.MUTE)
	for n in [1,2,3]:
		var b = a.button("%d season%s"%[n,"" if n==1 else "s"],460+(n-1)*76,ahead.bind(a,index,n),1218,584,66)
		b.chosen = n==years
		if b.chosen: b.grab_focus()
	a.home.type(a,"Signing costs 6 trust at your present club",1226,694,21,580,Style.GOLD)
	_haggle(a,offer,func(): ahead(a,index,years))
	a.button("Back to offers",930,a.club_ui.transfers.bind(a),94,330,72)
	a.button("Reject offer",930,func():
		list.remove_at(index)
		c._save()
		a.club_ui.transfers(a,"Offer declined"),442,330,72).tint = Style.CORAL
	a.button("Sign for next season",930,func():
		if Contract.agree(c,index,years): a.club_ui.transfers(a,"You join %s in the summer"%c.CLUBS[deal.club])
		else: a.club_ui.transfers(a),1200,626,72).strong = true

## Offers for next season, or the deal already made, on the transfer screen.
func next_season(a, c, forced := false) -> bool:
	var deal = Contract.agreed(c)
	if not deal.is_empty():
		var id = a.home.index_of(a,deal.club)
		a.paint(752,274,1074,630,func(s):
			a.home.paint_crest(s,id,Rect2(407,60,260,272))
			Style.text(s,"YOU JOIN %s"%c.CLUBS[deal.club].to_upper(),Rect2(40,356,994,70),60,WHITE,true,Style.CENTRE)
			Style.text(s,"on a free transfer in summer %d"%(2025+c.season+c.years),Rect2(40,426,994,40),30,SOFT,false,Style.CENTRE)
			Style.text(s,"%s a week   •   %s   •   %s signing bonus"%[money(deal.wage),a.club_ui.plural(deal.years,"season"),money(deal.bonus)],Rect2(40,484,994,44),32,LIME,true,Style.CENTRE))
		return true
	var list = Contract.suitors(c)
	if list.is_empty() or not (c.offers.is_empty() or forced): return false
	for i in list.size():
		var offer = list[i]
		var card = a.home.tile(a,776,280+i*308,1026,292,ahead.bind(a,i))
		var index = a.home.index_of(a,offer.club)
		card.accessibility_name = "Offer for next season from %s, %s a week"%[c.CLUBS[offer.club],money(offer.wage)]
		card.content = func(s,ink,active):
			var quiet = ink if active else SOFT
			a.home.paint_crest(s,index,Rect2(34,44,184,196))
			Style.chip(s,Rect2(256,22,214,36),"NEXT SEASON",Style.GOLD,Style.NAVY,24,true)
			Style.text(s,c.CLUBS[offer.club].to_upper(),Rect2(256,62,720,62),56,ink,true)
			for k in 3:
				var x = 258+k*230
				Style.text(s,["Weekly wage","Contract","Signing bonus"][k],Rect2(x,138,220,30),22,quiet)
				Style.text(s,[money(offer.wage),a.club_ui.plural(offer.years,"season"),money(offer.bonus)][k],Rect2(x,168,220,48),38,(ink if active else LIME) if k==0 else ink,true)
			Style.text(s,"REVIEW OFFER",Rect2(258,234,400,38),32,ink if active else LIME,true)
			Style.chevron(s,Vector2(982,146),20,ink if active else LIME,5)
		if i==0:
			a.first = card
			card.grab_focus()
	return true

## Shown once, on the first visit to the hub after a contract has run out.
func ended(a):
	var c = a.career
	var p = c.squad()[9]
	var u = p.unsigned
	u.seen = true
	c._save()
	a.clear("offer")
	a.header("Your contract has ended    /    "+c.CLUBS[u.from],"Career hub")
	var id = a.home.index_of(a,u.from)
	a.stand(a.Kits.pair(id,id+1)[0],94,214,520,698,0.0,p)
	var row = c.legacy.get("lifetime",{}).get(p.id,{})
	var t = Contract.talks(c)
	var open = t.get("status","")=="Open"
	a.panel(632,214,1194,330,"Thank you, "+p.name.get_slice(" ",0),"Season %d"%c.season)
	a.stats(664,292,1130,220,[["League matches",row.get("apps",0)]]+c.Keeper.tiles(p,row)+[["Overall","%.1f"%c.skill],["Last wage",money(c.wage)],["Bank account",a.club_ui.millions(c.earnings)]],3)
	var tiles = []
	if open:
		var stay = a.home.tile(a,632,562,1194,110,talks.bind(a))
		stay.title = "%s STILL WANT YOU"%c.CLUBS[u.from].to_upper()
		stay.note = "%s a week   •   valid until round %d"%[money(t.offer.wage),t.until-1]
		stay.mark = "file"
		tiles.append(stay)
	var look = a.home.tile(a,632,562+tiles.size()*122,1194,110,a.club_ui.transfers.bind(a))
	look.title = "HEAR OTHER CLUBS"
	look.note = "%s right now, more every round"%a.club_ui.plural(c.offers.size(),"offer")
	look.mark = "transfer"
	tiles.append(look)
	var alone = a.home.tile(a,632,562+tiles.size()*122,1194,110,a.hub)
	alone.title = "TAKE YOUR TIME"
	alone.note = "Train, play trial matches and wait for the right club"
	alone.mark = "clock"
	tiles.append(alone)
	for tile in tiles: tile.px = 42
	a.first = tiles[0]
	tiles[0].grab_focus()

## Trial matches: thirty minutes against the first team.
func trials(a):
	var c = a.career
	var p = c.squad()[9]
	a.clear("club")
	a.header("Trials    /    Show a club what you can do")
	a.stand(a.club_kit(),94,214,520,698,0.0,p)
	var clubs = Contract.trials(c)
	a.panel(632,214,1194,698,"Clubs that will have a look" if clubs.size() else "No trial this round","One trial each round")
	a.home.type(a,"You play the last 30 minutes with the triallists. A rating of 6.8, a goal or an assist brings an offer. Costs 8 fitness.",660,280,26,1140,SOFT)
	if clubs.is_empty():
		var why = "Your trial for this round is done." if p.get("trial_day","")==str([c.season,c.week]) else "You need a fitness of 60. Rest in Development first." if c.fitness<60 else "You are injured. Recover first." if c.Medical.injured(p) else "Every club worth a trial is already talking to you."
		a.paint(632,330,1194,560,func(s):
			Style.icon(s,"whistle",Vector2(597,170),130,Color(SOFT,.55))
			Style.text(s,why,Rect2(40,270,1114,60),34,WHITE,false,Style.CENTRE))
	for i in clubs.size():
		var team = clubs[i]
		var index = a.home.index_of(a,team)
		var b = a.home.tile(a,656,340+i*186,1146,172,a.start_game.bind("player",true,Contract.trial_fixture(c,team)))
		b.accessibility_name = "Trial at "+c.CLUBS[team]
		b.content = func(s,ink,active):
			var quiet = ink if active else SOFT
			a.home.paint_crest(s,index,Rect2(30,22,122,128))
			Style.text(s,c.CLUBS[team].to_upper(),Rect2(184,22,640,58),50,ink,true)
			Style.text(s,"Squad rating %.0f   •   their %s is %s, %d"%[c._strength(team),"goalkeeper" if c.Keeper.mine(c) else "number ten",c.Keeper.incumbent(c,c.rosters[team]).name,c.Keeper.incumbent(c,c.rosters[team]).rating],Rect2(186,80,740,32),25,quiet)
			Style.text(s,"PLAY TRIAL",Rect2(186,116,400,38),31,ink if active else LIME,true)
			Style.chevron(s,Vector2(1100,86),18,ink if active else LIME,5)
		if i==0:
			a.first = b
			b.grab_focus()
	a.button("Back",930,a.hub,94,330,72)
	a.button("Offers",930,a.club_ui.transfers.bind(a),442,330,72).mark = "transfer"

## The large tile on Central while there is no club to play for.
func hero(s, ink, active, a, c):
	var u = c.squad()[9].unsigned
	Style.fade(s,Rect2(0,0,770,300),Style.blue("04102ad8"),Style.blue("04102a78"),true)
	Style.text(s,"ROUND %d"%c.week,Rect2(34,22,240,34),32,LIME,true)
	Style.text(s,c.match_date().to_upper(),Rect2(280,22,456,34),25,WHITE,false,Style.RIGHT)
	Style.text(s,"WITHOUT A CLUB",Rect2(34,74,700,84),80,WHITE,true)
	Style.text(s,"%s since leaving %s"%[a.club_ui.plural(u.rounds,"round") if u.rounds else "Free",c.CLUBS[u.from]],Rect2(36,156,700,36),28,SOFT)
	for i in c.offers.size():
		a.home.paint_crest(s,a.home.index_of(a,c.offers[i].club),Rect2(36+i*92,206,76,82))
	if c.offers.is_empty(): Style.text(s,"Your agent is calling clubs.",Rect2(36,220,700,40),29,WHITE)
	var bar = Rect2(0,316,770,88)
	var tone = Style.NAVY
	if active: Style.slab(s,bar,Style.HOT,Style.WARM,40)
	else: tone = Style.action(s,bar,40)
	Style.text(s,"REVIEW %s"%a.club_ui.plural(c.offers.size(),"OFFER").to_upper() if c.offers.size() else "WAIT A ROUND",Rect2(34,322,440,76),54,tone,true)
	Style.text(s,"FREE AGENT",Rect2(440,328,270,32),27,tone,false,Style.RIGHT)
	Style.text(s,"FORM %.1f   •   FITNESS %d"%[c.form,c.fitness],Rect2(440,360,270,28),23,tone,false,Style.RIGHT)
	Style.chevron(s,Vector2(730,356),13,tone,4.5)

func actions(a, c) -> Array:
	return [["WAIT A ROUND","Skip to the next one","forward",a.simulate],
		["TRIALS","Play for a contract" if Contract.trials(c).size() else "None this round","whistle",trials.bind(a)],
		["OFFERS",a.club_ui.plural(c.offers.size(),"offer"),"transfer",a.club_ui.transfers.bind(a)],
		["CLUBS ABROAD","Free to join","globe",a.global_ui.show_panel.bind(a,1,3)]]
