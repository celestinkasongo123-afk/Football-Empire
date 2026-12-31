extends RefCounted
## The agenda: everything that happens this week, day by day, and the weeks after it. Every
## line leads to the page or the match behind it. Also draws the matches of the week page.

const Style = preload("res://ui/style.gd")
const Week = preload("res://career/week.gd")
const Agenda = preload("res://career/agenda.gd")
const Flag = preload("res://ui/flag.gd")
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const GOLD = Style.GOLD
const ROWS := 10
static var LIME: Color:
	get: return Style.LIME
var page := 0
var later := 0	# first of the coming rounds on the right
var from := ""	# where Back leads
var way := []	# where a match was started from: page, season and round

func open(a, came := "", at := 0, ahead := 0) -> void:
	var c = a.career
	if came != "": from = came
	page = at
	later = ahead
	a.clear("agenda")
	a.header("Agenda    /    Round %d, %s to %s"%[c.week,Week.label(c,Week.length(c)-1),Week.label(c,0)] if c.week <= c.rounds() else "Agenda    /    After the season")
	var rows := lines(c)
	if a.options.climate == 0:
		for row in rows: if row.has("match") and not row.match.get("done",false) and not (row.match.fixture.is_empty() and row.match.kind != "league"): row.air = a.options.Climate.of_match(c,row.match.fixture)
	a.panel(94,214,1000,698,"This week","%d match%s, %d other date%s"%_count(rows))
	page = clampi(page,0,maxi(0,(rows.size()-1)/ROWS))
	var part := rows.slice(page*ROWS,page*ROWS+ROWS)
	var first = null
	for i in part.size():
		var row: Dictionary = part[i]
		var show_day: bool = i == 0 or part[i-1].before != row.before
		var b = a.row("%s. %s. %s"%[Week.weekday(c,row.before),row.title,row.text],108,272+i*60,972,57,go.bind(a,row),_line.bind(a,c,row,show_day))
		if first == null: first = b
	if rows.is_empty(): a.home.type(a,"A quiet week. Nothing but training.",126,300,30,900,SOFT)
	_ahead(a,c)
	var foot := [a.button("Back",930,back.bind(a),94,220,72)]
	if c.mode == "player" and Week.active(c): foot.append(a.button("Plan the week",930,a.week_ui.open.bind(a),326,280,72))
	var season = a.button("Season calendar",930,a.academy_ui.calendar.bind(a) if c.mode == "player" and a.Academy.active(c) else a.club_ui.calendar.bind(a),618,300,72)
	season.mark = "calendar"
	foot.append(season)
	if rows.size() > ROWS: foot.append(a.button("More of this week  %d/%d"%[page+1,(rows.size()+ROWS-1)/ROWS],930,func(): open(a,"",(page+1)%((rows.size()+ROWS-1)/ROWS),later),930,300,72))
	var fits: Array = weeks_from(c,later)
	var more: bool = fits.size() and fits[-1] < c.rounds()
	if more or later > 0: foot.append(a.button("Later weeks" if more else "First weeks",930,func(): open(a,"",page,later+fits.size() if more else 0),1526,300,72))
	a.chain(foot)
	a.first = first if first else foot[0]
	a.first.grab_focus()

func back(a) -> void:
	if from == "week" and a.career.mode == "player": a.week_ui.open(a)
	else: a.hub()

static func _count(rows: Array) -> Array:
	var games: int = rows.filter(func(r): return r.has("match")).size()
	return [games,"" if games == 1 else "es",rows.size()-games,"" if rows.size()-games == 1 else "s"]

## Matches and events in one list, day by day.
static func lines(c) -> Array:
	var out := []
	for m in Agenda.matches(c): out.append({"before":m.before,"icon":icon_of(m),"title":title_of(m),"text":text_of(c,m),"tone":"match","go":"match","match":m})
	var end := Agenda.last(c)
	if not end.is_empty(): out.append({"before":0,"icon":"stadium","title":"%s, %s"%[end.name,end.stage.to_lower()] if end.kind == "academy" else "%s, %s"%[end.name,end.stage.to_lower()],"text":("At home against %s" if end.home else "Away at %s")%end.other+("" if not end.out else "   •   without you"+(": "+end.why if end.get("why","") != "" else "")),"tone":"match","go":"last","match":end})
	var keep := out.duplicate()
	for e in Agenda.events(c): keep.append(e)
	# The match first, then what belongs to that day.
	for i in keep.size(): keep[i].at = i-(1000 if keep[i].tone == "match" else {"alarm":300,"gold":200,"quiet":-100}.get(keep[i].tone,0))
	keep.sort_custom(func(x,y): return x.before > y.before if x.before != y.before else x.at < y.at)
	return keep

static func icon_of(m: Dictionary) -> String: return "globe" if m.kind in ["nation","friendly"] else "cap" if m.kind == "young" else "trophy"

static func title_of(m: Dictionary) -> String: return Agenda.full(m.name,m.get("stage",""))

static func text_of(c, m: Dictionary) -> String:
	if m.done:
		var gap := signi(m.score[0]-m.score[1])
		var own: Array = []
		for part in [["goals","goal","goals"],["assists","assist","assists"]]:
			var n := int(m.line.get(part[0],0))
			if n: own.append("%d %s"%[n,part[1] if n == 1 else part[2]])
		return "%s %d–%d against %s"%[["Lost","Drawn","Won"][gap+1],m.score[0],m.score[1],m.other]+("   •   "+", ".join(own) if own.size() else "")
	return "%s against %s"%[m.mine,m.other]+(", on neutral ground" if m.get("neutral",false) else "" if m.home else ", away")+("   •   from the bench" if m.get("minutes",90) < 90 else "")

func _line(s, ink: Color, active: bool, a, c, row: Dictionary, show_day: bool) -> void:
	var tone: Color = ink if active else {"gold":GOLD,"alarm":Style.CORAL,"match":LIME,"quiet":Style.MUTE}.get(row.tone,LIME)
	var quiet: Color = ink if active else SOFT
	if row.has("match") and not active: Style.fade(s,Rect2(0,0,972,57),Color(LIME,.16),Color(LIME,.02))
	if show_day:
		Style.text(s,Week.weekday(c,row.before).left(3).to_upper(),Rect2(14,0,60,34),27,ink,true)
		Style.text(s,Week.label(c,row.before),Rect2(14,29,80,24),18,quiet)
	var x := 98.0
	if row.has("match"):
		_side(a,s,c,row.match,Rect2(x,8,60,41))
		x += 74
	else:
		Style.icon(s,row.icon,Vector2(x+28,28),32,tone)
		x += 74
	var room := 972-x-52
	if row.has("air"):
		# What the sky will be like, and when it starts.
		Style.icon(s,row.air.icon,Vector2(724,28),30,ink if active else Style.sky_tone(row.air.icon))
		Style.text(s,"%d°   %s"%[row.air.temp,a.options.Climate.clock(row.air.hour)],Rect2(746,0,120,57),22,quiet)
		room = 702-x
	if row.text == "": Style.text(s,row.title,Rect2(x,0,room,57),27,ink if active or row.tone != "quiet" else SOFT)
	else:
		Style.text(s,row.title,Rect2(x,3,room,32),26,ink if active or row.tone != "quiet" else SOFT)
		Style.text(s,row.text,Rect2(x,31,room,24),20,quiet)
	if row.has("match") and not row.match.get("done",false) and not row.match.get("out",false):
		Style.chip(s,Rect2(872,14,76,29),"PLAY",ink if active else LIME,Style.HOT if active else Style.NAVY,21,true)
	elif row.go != "" and not row.has("match"): Style.chevron(s,Vector2(938,28),8,ink if active else LIME)

## The other side of a match: a flag or a crest.
func _side(a, s, c, m: Dictionary, area: Rect2) -> void:
	if m.kind in ["nation","friendly"]:
		Flag.paint(s,area,m.other)
		return
	var index: int = c.kit_id(m.club) if m.has("club") else m.fixture.get("id",-1) if m.has("fixture") and not m.fixture.is_empty() else a.Newsroom.locate(c,m.other)
	if index >= 0: a.home.paint_crest(s,index,Rect2(area.position.x+area.size.x*.5-area.size.y*.48,area.position.y,area.size.y*.96,area.size.y))
	else: Style.icon(s,"stadium",area.get_center(),area.size.y*.8,LIME)

## The rounds after this one that have room on the page.
static func weeks_from(c, skip: int) -> Array:
	var out := []
	var y := 0.0
	for week in range(c.week+1+skip,c.rounds()+1):
		y += 30.0+Agenda.round_of(c,week).size()*28.0+coming(c,week).size()*24.0
		if y > 630: break
		out.append(week)
	return out

func _ahead(a, c) -> void:
	a.panel(1112,214,714,698,"The weeks ahead")
	a.paint(1112,274,714,632,func(s):
		var y := 0.0
		var end: int = c.rounds()
		var fits := weeks_from(c,later)
		for week in fits:
			var games: Array = Agenda.round_of(c,week)
			var marks := coming(c,week)
			var high := 26.0+games.size()*28.0+marks.size()*24.0
			if (week-c.week)%2: s.draw_rect(Rect2(12,y,690,high),Color("ffffff0c"))
			Style.text(s,week,Rect2(18,y+4,54,36),32,LIME,true,Style.CENTRE)
			Style.text(s,c.match_date(week).left(-5),Rect2(18,y+38,56,22),17,SOFT,false,Style.CENTRE)
			var at := y+13
			for g in games:
				var tone: Color = {"globe":Color("8fd0ff"),"trophy":GOLD,"cap":GOLD}.get(g.icon,SOFT)
				Style.icon(s,g.icon,Vector2(100,at+13),20,tone if g.sure else Color(tone,.5))
				var name: String = Agenda.full(g.name,g.stage)
				Style.text(s,name,Rect2(122,at,322,27),20,WHITE if g.sure else Style.MUTE)
				Style.text(s,(("v " if g.home else "at ")+g.other if g.other != "" else "if you get there" if not g.sure else ""),Rect2(448,at,244,27),20,SOFT if g.sure else Style.MUTE,false,Style.RIGHT)
				at += 28
			for m in marks:
				Style.icon(s,m[0],Vector2(100,at+11),17,m[2])
				Style.text(s,m[1],Rect2(122,at-1,560,24),18,m[2])
				at += 24
			y += high+4
		if fits.is_empty(): Style.text(s,"The season ends with this round. Then comes the summer.",Rect2(30,20,650,60),26,SOFT))

## Dates that are known long before: [icon, words, colour].
static func coming(c, week: int) -> Array:
	var out := []
	var young: bool = c.mode == "player" and Agenda.Academy.active(c)
	if not young:
		if week == 12: out.append(["transfer","Transfer window opens",LIME])
		elif week in [3,14]: out.append(["transfer","Transfer window closes",Style.CORAL])
	if c.season > 1 and not young:
		for show in ["uefa","ballon","best"]:
			var night: Dictionary = Agenda.Prizes.night(c,c.season-1,show)
			if night.get("open",false) and night.week == week: out.append(["star",night.title,GOLD])
	if c.mode == "player" and not young:
		if c.Contract.final_year(c) and c.Contract.agreed(c).is_empty() and week == c.Contract.half(c)-1: out.append(["file","The club decides about your contract",Style.CORAL])
		if c.squad()[9].get("loan",{}).get("end",-1) == week: out.append(["file","Your loan ends",Style.CORAL])
	if week == c.rounds(): out.append(["flag","Last round of the season",GOLD])
	return out

# ---- where a line leads ----

func go(a, row: Dictionary) -> void:
	var c = a.career
	match row.go:
		"match":
			if not row.match.done: play(a,row.match.fixture)
			elif row.match.kind == "club": a.global_ui.cups(a,c.competition_key)
			elif a.Nations.edition(c).has(row.match.id): a.nations_ui.show(a)
			else: a.youth_ui.show(a)
		"last": final(a)
		"gala": a.gala_ui.open(a,a.Prizes.tonight(c))
		"awards": a.awards_ui.show(a,"Race")
		"records": a.awards_ui.show(a,"Records")
		"transfers": a.club_ui.transfers(a)
		"table": a.hub("League")
		"medical": a.medical_ui.open(a)
		"training": a.club_ui.pathway(a,0)
		"manager": a.club_ui.pathway(a,1)
		"agent": a.club_ui.pathway(a,2)
		"country": a.youth_ui.show(a) if c.mode == "player" and (a.Academy.active(c) or c.squad()[9].age < 21) else a.nations_ui.show(a)
		"story":
			if c.Story.waiting(c).is_empty() or row.icon != "talk": a.story_ui.open(a,"Storyline")
			else: a.story_ui.moment(a)
		"academy": a.academy_ui.show(a)
		"trial": play(a,a.Academy.trial_fixture(c))
		"youth": a.youth_ui.show(a)
		"cups": a.global_ui.cups(a,c.competition_key)
		"contract": a.contract_ui.talks(a)
		"life": a.life_ui.open(a,"Sponsors")
		"office": a.office_ui.open(a)
		"bids": a.office_ui.open(a,"Market")
		"lineup": a.lineup_screen()
		"world": a.global_ui.show_panel(a)
		_: pass

## Starts a match and remembers where to come back to.
func play(a, fixture: Dictionary) -> void:
	var c = a.career
	way = [a.page,c.season,c.week]
	a.start_game(c.mode,true,fixture)
	if a.game == null: way = []

## Back to the page the match was started from. True when it has been opened.
func returns(a) -> bool:
	if way.is_empty(): return false
	var was := way
	way = []
	var c = a.career
	if was[1] != c.season or was[2] != c.week or c.mode == "player" and not Week.active(c): return false
	if was[0] == "week" and c.mode == "player": a.week_ui.open(a)
	elif was[0] == "agenda": open(a,"hub")
	else: return false
	return true

## The match that ends the week. Whatever comes before it is offered first.
func final(a) -> void:
	var c = a.career
	var next: Dictionary = Agenda.next(c)
	if not next.is_empty(): play(a,next.fixture)
	elif c.mode == "player" and a.Academy.active(c):
		var f: Dictionary = a.Academy.fixture(c)
		if f.is_empty(): a.hub()
		else: play(a,f)
	else: play(a,{})

## A match on a card of the week page.
func card(a, c, m: Dictionary, s, ink: Color, active: bool) -> void:
	var w: float = s.size.x
	var quiet: Color = ink if active else SOFT
	Style.icon(s,icon_of(m),Vector2(34,76),30,ink if active else GOLD)
	Style.prose(s,Agenda.brief(m.name),Rect2(56,58,w-66,38),23 if m.name.length() < 20 else 20,ink,2)
	Style.text(s,m.stage,Rect2(12,98,w-24,24),19,quiet,false,Style.CENTRE)
	if m.kind in ["nation","friendly"]:
		Flag.paint(s,Rect2(w*.5-88,128,72,48),m.mine)
		Flag.paint(s,Rect2(w*.5+16,128,72,48),m.other)
	else: _side(a,s,c,m,Rect2(w*.5-42,122,84,64))
	Style.text(s,m.other,Rect2(8,186,w-16,28),23,ink,false,Style.CENTRE)
	if m.done:
		var gap := signi(m.score[0]-m.score[1])
		var tone: Color = [Style.CORAL,GOLD,Color("5ce08a")][gap+1]
		Style.text(s,"%d – %d"%m.score,Rect2(8,210,w-16,42),40,ink if active else tone,true,Style.CENTRE)
		var own := []
		if int(m.line.get("goals",0)): own.append("%d G"%m.line.goals)
		if int(m.line.get("assists",0)): own.append("%d A"%m.line.assists)
		if float(m.line.get("rating",0.0)) > 0: own.append("%.1f"%m.line.rating)
		Style.text(s,"   ".join(own) if own.size() else "Played",Rect2(8,252,w-16,26),21,quiet,false,Style.CENTRE)
		return
	Style.text(s,"Neutral ground" if m.get("neutral",false) else "Home" if m.home else "Away",Rect2(8,210,w-16,24),18,quiet,false,Style.CENTRE)
	var bar := Rect2(14,240,w-28,34)
	Style.slab(s,bar,ink if active else Style.HOT,ink if active else Style.WARM,0,10)
	Style.text(s,"PLAY" if m.get("minutes",90) >= 90 else "PLAY  %d MIN"%m.minutes,bar,26,Style.HOT if active else Style.NAVY,true,Style.CENTRE)
