extends RefCounted
## Who is watching: the clubs of the league that follow the player, how keen they are, what
## stands in the way, and two things to do about it.

const Style = preload("res://ui/style.gd")
const Watch = preload("res://career/interest.gd")
static var LIME: Color:
	get: return Style.LIME
const WHITE = Style.WHITE
const SOFT = Style.SOFT

func open(a, focus := 0) -> void:
	var c = a.career
	if not Watch.active(c):
		a.club_ui.transfers(a)
		return
	var w := Watch.of(c)
	var list := Watch.list(c).slice(0,Watch.MOST)
	var there: Array = Watch.there(c).map(func(x): return x.key)
	var free := Watch.ready(c)
	a.clear("club")
	a.header("Who is watching    /    %d club%s"%[list.size(),"" if list.size() == 1 else "s"])
	a.first = null
	a.panel(94,214,1180,698,"Clubs that follow you",window(c))
	if list.is_empty():
		a.paint(94,274,1180,630,func(s):
			Style.icon(s,"search",Vector2(590,210),120,Color(SOFT,.55))
			Style.text(s,"NOBODY YET",Rect2(40,300,1100,60),48,WHITE,true,Style.CENTRE)
			Style.text(s,"A match with a mark above 7.3 makes people look up.",Rect2(40,362,1100,40),28,SOFT,false,Style.CENTRE))
	for i in list.size():
		var row: Dictionary = list[i]
		var index: int = row.index
		var order: Array = row.table.duplicate()
		order.sort_custom(c.Universe.higher)
		var place: int = order.find_custom(func(r): return r.name == row.name)+1
		var ready: bool = row.world != "" and row.heat >= Watch.READY and not Watch.terms(c,row).is_empty()
		var words := note(c,row,row.key in there)
		var card = a.home.tile(a,112,280+i*104,1144,96,_offer.bind(a,row) if ready else _ring.bind(a,row.key,i))
		card.disabled = not free and not ready
		card.accessibility_name = "%s, %s. %s"%[row.name,Watch.stage(row.heat),words]
		card.content = func(s,ink,active):
			var quiet: Color = ink if active else SOFT
			a.home.paint_crest(s,index,Rect2(20,14,68,68))
			Style.text(s,row.name.to_upper(),Rect2(108,10,600,44),36,ink,true)
			Style.text(s,"%s%s   •   %s"%[a.home.ordinal(place).to_lower(),"" if row.world == "" else ", "+a.global_ui.short_title(c.Universe.ids.find(row.world)),words],Rect2(109,52,600,32),23,quiet)
			Style.text(s,"OPEN THEIR OFFER" if ready else Watch.stage(row.heat) if row.heat < Watch.READY or Watch.can_pay(c,row) else "Want you, but cannot pay",Rect2(720,14,396,32),25,ink if active else LIME if row.heat >= Watch.READY else WHITE,false,Style.RIGHT)
			Style.meter(s,Rect2(770,58,346,16),row.heat/100.0,Style.NAVY if active else LIME,Color("00000030") if active else Color("ffffff1c"))
		if (free or ready) and (a.first == null or i == focus): a.first = card
	a.panel(1292,214,534,698,"What you can do","Once a round")
	a.paint(1292,274,534,420,func(s):
		if w.said != "" and not free:
			Style.icon(s,"talk",Vector2(56,44),46,LIME)
			Style.prose(s,w.said,Rect2(100,14,410,150),27,WHITE,4)
		else:
			Style.icon(s,"talk",Vector2(56,44),46,LIME)
			Style.prose(s,"Select a club and your agent rings them up. They get keener, but it costs you two points of trust.",Rect2(100,14,410,150),27,WHITE,4)
		for i in 3:
			Style.icon(s,["star","search","transfer"][i],Vector2(56,212+i*74),36,LIME)
			Style.prose(s,["Good matches raise the interest, above all against the club itself.","With scouts in the stand, every mark counts one and a half times.","At three quarters of the bar an offer comes with the next window."][i],Rect2(100,184+i*74,410,70),24,SOFT,2))
	var stay = a.button("Say you are happy here",836,_stay.bind(a),1312,494,62)
	stay.mark = "heart"
	stay.disabled = not free or list.is_empty()
	a.home.type(a,"Supporters like it. Other clubs lose interest.",1314,792,23,490,SOFT)
	var back = a.button("Transfers",930,a.club_ui.transfers.bind(a),94,330,72)
	a.button("Career hub",930,a.hub,442,330,72)
	a.button("My agent",930,a.club_ui.pathway.bind(a,2),790,330,72).mark = "talk"
	if a.first == null: a.first = back
	a.first.grab_focus()

static func window(c) -> String:
	if c.Market.open(c): return "The window is open"
	return "The window opens in round 12" if c.week < 12 else "The window opens after the season"

## The one thing worth knowing about a club at the moment.
static func note(c, row: Dictionary, here: bool) -> String:
	if here: return "Scouts at your next match"
	if row.team >= 0 and c.opponent_id() == row.team: return "You play against them now"
	if not Watch.can_pay(c,row): return "They would need %s and have %s"%[short(Watch.price(c,row)),short(row.budget)]
	var rival: Dictionary = c.Keeper.incumbent(c,row.roster)
	return "%s plays there, %d, age %d"%[rival.name,rival.rating,rival.age]

static func short(n: int) -> String: return "£%.1fm"%(n/1000000.0) if n >= 1000000 else "£%dk"%(n/1000)

func _ring(a, key: String, i: int) -> void:
	Watch.ring(a.career,key)
	open(a,i)

## A club abroad: the same page of terms as in World scouting.
func _offer(a, row: Dictionary) -> void:
	a.global_ui.offer(a,a.career.world.keys().find(row.world)+1,row.place,3)

func _stay(a) -> void:
	Watch.stay(a.career)
	open(a)
