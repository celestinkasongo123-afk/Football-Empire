extends "res://ui/youth.gd"
## National teams: a country with its squad and matches, every competition of
## the season, the world ranking and the player's own record for the country.

const Nations = preload("res://career/nations.gd")
const TABS = ["Country","Competitions","Ranking","Record"]
const ORDER = ["World Cup","European Championship","Copa América","Africa Cup of Nations","Asian Cup","Gold Cup","UEFA Nations League","African Nations League","AFC Nations League","CONCACAF Nations League",
	"World Cup qualifying, Europe","World Cup qualifying, South America","World Cup qualifying, Africa","World Cup qualifying, Asia","World Cup qualifying, North America","European Championship qualifying","Africa Cup of Nations qualifying","International friendlies"]
const KINDS = {"GK":"goalkeepers","DEF":"defenders","MID":"midfielders","FWD":"forwards"}
var country := ""
var sure := false	# the button that ends an international career was pressed once

func _init() -> void:
	super()
	room = "nations"
	nations = true

func _strip(a, tab: String) -> void:
	if tab in ["Nations","Clubs"]: tab = "Competitions"
	var strip = a.home.nav(a,TABS.map(func(p): return [p.to_upper(),250,show.bind(a,p)]),tab.to_upper())
	a.first = strip[TABS.find(tab)]
	a.first.grab_focus()

func back(a) -> void:
	if country!="" and a.career.mode=="player" and country!=a.career.squad()[9].nation: show(a,"Ranking")
	else: a.hub()

## `who` is a country for the first page.
func show(a, tab := "Country", page := 0, who := "") -> void:
	app = a
	var c = a.career
	country = who if who!="" else _home(c) if tab=="Country" else ""
	if tab=="Competitions":
		open(a,c.competition_key)
		return
	a.clear("nations")
	a.home.base(a,true)
	a.home.footer(a,"",false,a.home.SUBTABS,1022)
	_strip(a,tab)
	match tab:
		"Country": _country(a,c)
		"Ranking": _ranking(a,c,page)
		"Record": _own(a,c,page)
	a.button("Career hub",930,a.hub,94,330,72)
	if tab=="Country": _retire(a,c)

func _home(c) -> String:
	if c.mode=="player" and Youth.region(c.squad()[9].nation)!="": return c.squad()[9].nation
	var land: String = Youth.COUNTRY.get(Youth.Tour.country(c.competition_key),"England")
	return land if Youth.region(land)!="" else "England"

# ---- a country ----

func _country(a, c):
	Nations.points(c)
	var p: Dictionary = c.squad()[9]
	var mine: bool = c.mode=="player" and country==p.nation
	var team: Array = Youth.side(c,{"nations":true,"age":99,"senior":true},country,false)
	var star: Dictionary = p if mine else team.slice(1).reduce(func(x,y): return x if x.rating>=y.rating else y)
	a.stand(a.Kits.national(country) if a.Kits.NATIONAL.has(country) else a.club_kit(),94,214,430,698,.14,star)
	var hands = c.Keeper.sum(p,Youth.record(c,true).filter(func(l): return l.appeared)) if mine and c.Keeper.mine(c) else {}
	a.paint(94,214,430,698,func(s):
		Flag.paint(s,Rect2(26,26,108,72),country)
		Style.text(s,Nations.place(c,country),Rect2(300,20,104,60),62,LIME,true,Style.RIGHT)
		Style.text(s,"IN THE WORLD",Rect2(250,78,154,24),18,SOFT,false,Style.RIGHT)
		Style.fade(s,Rect2(2,500,426,196),Style.blue("04102a00"),Style.blue("04102af2"),true)
		Style.text(s,country.to_upper(),Rect2(26,548,380,54),46,WHITE,true)
		var facts = [[p.get("caps",0),"CAPS"],[hands.clean if hands else p.get("international_goals",0),"CLEAN SHEETS" if hands else "GOALS"],[hands.saves if hands else p.get("international_assists",0),"SAVES" if hands else "ASSISTS"]] if mine else [[star.name.get_slice(" ",star.name.count(" ")),star.position]]
		for i in facts.size():
			Style.text(s,facts[i][0],Rect2(26+i*126,606,120 if mine else 360,50),42 if mine else 34,LIME if mine else SOFT,true)
			Style.text(s,facts[i][1],Rect2(26+i*126,654,120,24),18,SOFT)
		if mine and Nations.captain(c): Style.chip(s,Rect2(24,512,120,30),"CAPTAIN",GOLD,Style.NAVY,20,true))
	# The 23, with the player in the place of the last one when called up.
	var list: Array = Nations.squad(c,country).map(func(q): return {"name":q.name,"pos":q.position,"kind":Nations.KIND.get(q.position,"MID"),"rating":q.rating,"me":false,"club":_short(Nations.club_of(c,q))})
	var state: Dictionary = Nations.role(c) if mine else {"in":false,"why":""}
	if state["in"]:
		var kind: String = Nations.KIND.get(p.position,"MID")
		var last := {}
		for q in list: if q.kind==kind and (last.is_empty() or q.rating<=last.rating): last = q
		last.merge({"name":p.name,"pos":p.position,"rating":roundi(c.skill),"me":true,"club":_short(c.club)},true)
	a.panel(542,214,700,698,"The squad","23 players")
	a.paint(542,272,700,636,func(s):
		var y = 0.0
		for kind in Nations.PLACES:
			var rows = list.filter(func(q): return q.kind==kind)
			rows.sort_custom(func(x,z): return x.rating>z.rating)
			Style.text(s,KINDS[kind].to_upper(),Rect2(22,y,300,24),18,GOLD,true)
			y += 24
			for i in rows.size():
				var q = rows[i]
				var x = 16+(i%2)*336
				if q.me: Style.fade(s,Rect2(x,y,328,35),Color(LIME,.36),Color(LIME,.06))
				else: s.draw_rect(Rect2(x,y,328,35),Color("ffffff10") if i<Nations.START[kind] else Color("ffffff07"))
				Style.text(s,q.pos,Rect2(x+8,y,40,35),19,LIME if q.me else Style.MUTE,true)
				Style.person(s,q.name,Rect2(x+52,y,150 if q.club!="" else 226,35),22,LIME if q.me else WHITE if i<Nations.START[kind] else SOFT)
				Style.text(s,q.club,Rect2(x+206,y,76,35),16,Style.MUTE)
				Style.rating(s,Rect2(x+284,y+5,40,25),q.rating,Color.TRANSPARENT,21)
				if i%2==1 or i==rows.size()-1: y += 38
			y += 7)
	var top = 214
	if mine:
		var at = Nations.standing(c)
		a.panel(1260,214,566,236,"Your place","",LIME if state["in"] else GOLD)
		a.paint(1260,272,566,174,func(s):
			Style.check(s,Vector2(44,28),state["in"])
			Style.text(s,"CALLED UP" if state["in"] else "NOT CALLED UP",Rect2(76,2,460,50),42,LIME if state["in"] else GOLD,true)
			Style.prose(s,state.why+".",Rect2(28,54,510,60),24,WHITE,2)
			Style.text(s,"%s of the %s"%[a.home.ordinal(at.rank).to_lower(),KINDS[at.kind]],Rect2(28,118,250,30),24,SOFT)
			Style.text(s,"%d places, %d start"%[at.places,Nations.START[at.kind]],Rect2(280,118,258,30),24,SOFT,false,Style.RIGHT)
			Style.meter(s,Rect2(28,152,510,10),clampf(float(at.places+3-at.rank)/(at.places+2),0,1),LIME if state["in"] else GOLD))
		top = 468
	var games: Array = Nations.matches(c,country)
	var next = games.find_custom(func(g): return g.score.is_empty())
	var rows_fit = (912-top-62)/60
	var from = clampi((next if next>=0 else games.size())-rows_fit/2,0,maxi(0,games.size()-rows_fit))
	a.panel(1260,top,566,912-top,"Matches","%d–%02d"%[2025+c.season,(2026+c.season)%100])
	a.paint(1260,top+58,566,850-top,func(s):
		if games.is_empty(): Style.prose(s,"The first international break is a few rounds away.",Rect2(40,120,486,90),26,SOFT,3)
		for i in mini(rows_fit,games.size()-from):
			var g = games[from+i]
			var y = 2+i*60
			s.draw_rect(Rect2(14,y,538,56),Color("ffffff0c") if i%2==0 else Color("ffffff05"))
			Flag.paint(s,Rect2(26,y+13,45,30),g.other)
			Style.text(s,("v " if g.home else "at ")+g.other if g.other!="" else "Opponent open",Rect2(84,y+4,300,30),25,WHITE)
			Style.text(s,"%s   •   %s"%[g.name,g.stage],Rect2(84,y+32,330,21),16,SOFT)
			if g.score.is_empty(): Style.text(s,g.when,Rect2(386,y,156,56),22,SOFT,false,Style.RIGHT)
			else:
				Style.outcome(s,Rect2(432,y+14,28,28),"W" if g.score[0]>g.score[1] else "L" if g.score[0]<g.score[1] else "D")
				Style.text(s,"%d–%d"%g.score,Rect2(462,y,80,56),32,WHITE,true,Style.RIGHT))

## Ending an international career takes two presses.
func _retire(a, c):
	var p: Dictionary = c.squad()[9]
	if c.mode!="player" or country!=p.nation or p.get("caps",0)<1 or p.get("intl_retired",0)>0:
		sure = false
		return
	a.button("Press again to say goodbye" if sure else "Retire from "+p.nation,930,func():
		if sure:
			sure = false
			Nations.retire(c)
		else: sure = true
		show(a,"Country"),1306,520,72)

# ---- competitions ----

func _edition(c, season: int) -> Dictionary: return Nations.edition(c,season)

func _waiting(c) -> String:
	return "The matches of this season are in the cup lists of the old calendar." if c.cups.has(year) else "The draws take place after round 1."

func _items(now: Dictionary) -> Array: return ORDER.filter(func(id): return now.has(id))

func _list(a, c, national: bool):
	super(a,c,national)
	if c.cups.has(year): a.button("Old cup list",820,a.cups_ui.open.bind(a,c.competition_key,year,"World Cup"),108,392,54)

func _views(t: Dictionary) -> Array:
	var out = super(t)
	if t.get("friendly",false): out.erase("Table")
	return out

# Seasons that are over keep their scorers, not their fixtures.
func _start(c, t: Dictionary) -> String: return "Matches" if t.get("friendly",false) and not t.has("top") else super(c,t)

func _list_title() -> String: return "Competitions"

func _short(club: String) -> String:
	club = Style.brief(club)
	for part in [" FC"," CF","FC ","AFC "," AFC"]: club = club.trim_suffix(part) if part.begins_with(" ") else club.trim_prefix(part)
	return club

func _zones(_t: Dictionary) -> Array: return [[6,"World Cup",LIME],[7,"Play-off in the summer",GOLD]]

## Tiers of a Nations League have letters, their groups have numbers.
func _group_name(t: Dictionary, g: int) -> String:
	if not t.has("tier"): return super(t,g)
	return "%s%d"%["ABC"[g/t.tier],g%int(t.tier)+1]

func _tone(t: Dictionary, g: int, i: int, club: String) -> Color:
	if t.has("tier"): return (LIME if g<t.tier else GOLD) if i<(2 if g<t.tier else 1) else Color(Style.MUTE,.5)
	if t.has("qualified"): return LIME if club in t.qualified else Color(Style.MUTE,.5)
	if t.has("direct"): return LIME if i<t.direct/t.groups.size() else GOLD if i<=t.direct/t.groups.size() else Color(Style.MUTE,.5)
	if not t.rounds.is_empty(): return LIME if t.rounds[0].ties.any(func(tie): return club in [tie.a,tie.b]) else Color(Style.MUTE,.5)
	return LIME if i<2 else GOLD if i==2 and t.get("thirds",0)>0 else Color(Style.MUTE,.5)

func _legend(t: Dictionary) -> String:
	if t.has("tier"): return "The first two of each group in the top tier play for the title. The others play for their place in the ranking."
	if t.has("direct"): return "%d places at the finals%s. Winners first, then the best of the others."%[t.direct+t.ties,", %d of them through play-offs in March"%t.ties if t.ties else ""]
	if t.get("thirds",0)>0: return "The first two of each group and the %d best third places go on."%t.thirds
	return super(t)

# ---- the world ranking ----

func _ranking(a, c, page: int):
	var now: Dictionary = Nations.points(c)
	var before: Dictionary = c.legacy.get("ranking_from",now)
	var names: Array = Nations.by_rank(c,now.keys())
	var old := now.keys()
	old.sort_custom(func(x,y): return before.get(x,900.0)>before.get(y,900.0) if before.get(x,900.0)!=before.get(y,900.0) else x<y)
	var home: String = _home(c)
	a.panel(94,214,430,698,"World ranking","%d countries"%names.size(),GOLD)
	a.paint(94,274,430,634,func(s):
		Style.slab(s,Rect2(16,6,398,170),Color(LIME,.22),Color(LIME,.04),20)
		Flag.paint(s,Rect2(36,30,96,64),home)
		Style.text(s,names.find(home)+1,Rect2(150,16,240,90),92,LIME,true,Style.RIGHT)
		Style.text(s,home.to_upper(),Rect2(36,108,240,36),32,WHITE,true)
		Style.text(s,"%d points"%roundi(now[home]),Rect2(230,110,160,34),24,SOFT,false,Style.RIGHT)
		Style.text(s,"THE BEST OF EACH CONTINENT",Rect2(22,198,390,28),21,GOLD,true)
		var y = 232
		for region in Youth.REGIONS:
			var first: String = names.filter(func(n): return n in Youth.REGIONS[region])[0]
			s.draw_rect(Rect2(16,y,398,58),Color("ffffff0b"))
			Flag.paint(s,Rect2(28,y+14,45,30),first)
			Style.text(s,first,Rect2(88,y+4,230,30),25,WHITE)
			Style.text(s,region,Rect2(88,y+32,230,22),17,SOFT)
			Style.text(s,names.find(first)+1,Rect2(330,y,72,58),34,WHITE,true,Style.RIGHT)
			y += 63
		Style.text(s,"Every senior international moves points.",Rect2(22,606,390,28),19,Style.MUTE))
	a.panel(542,214,1284,698,"Places %d to %d"%[page*24+1,mini(names.size(),(page+1)*24)],"Choose a country to see its team")
	for i in range(page*24,mini(names.size(),(page+1)*24)):
		var n = i-page*24
		var nation: String = names[i]
		var move: int = old.find(nation)-i
		var b = a.row("%d %s"%[i+1,nation],558+(n/12)*630,274+(n%12)*52,622,48,show.bind(a,"Country",0,nation),func(s,ink,active):
			Style.text(s,i+1,Rect2(8,0,62,48),30,ink if active or nation!=home else LIME,true,Style.CENTRE)
			Flag.paint(s,Rect2(82,10,42,28),nation)
			Style.text(s,nation,Rect2(140,0,280,48),25,ink if active or nation!=home else LIME)
			if move!=0:
				var tone: Color = ink if active else LIME if move>0 else Style.CORAL
				var at = Vector2(452,24)
				s.draw_colored_polygon(PackedVector2Array([at+Vector2(-7,5),at+Vector2(7,5),at+Vector2(0,-7)] if move>0 else [at+Vector2(-7,-5),at+Vector2(7,-5),at+Vector2(0,7)]),tone)
				Style.text(s,absi(move),Rect2(464,0,40,48),21,tone)
			Style.text(s,roundi(now[nation]),Rect2(500,0,108,48),27,ink if active else SOFT,true,Style.RIGHT))
		b.chosen = nation==home
	if page>0: a.button("Previous",930,show.bind(a,"Ranking",page-1),1158,326,72)
	if (page+1)*24<names.size(): a.button("Next",930,show.bind(a,"Ranking",page+1),1500,326,72)

# ---- the player's record ----

func _own(a, c, page: int):
	var p: Dictionary = c.squad()[9]
	var rows: Array = Youth.record(c,true).filter(func(l): return l.appeared) if c.mode=="player" else []
	var nation: String = _home(c)
	var mark: Array = Nations.record_of(nation)
	var goals: int = p.get("international_goals",0) if c.mode=="player" else 0
	var hands: bool = c.mode == "player" and c.Keeper.mine(c)
	a.panel(94,214,540,250,"In goal for "+nation if hands else "Record scorer of "+nation,"",GOLD)
	a.paint(94,272,540,190,func(s):
		if hands:
			var clean: int = rows.filter(func(l): return int(l.get("ga",1)) == 0).size()
			Style.text(s,clean,Rect2(26,0,150,84),86,LIME,true)
			Style.text(s,"CLEAN SHEETS",Rect2(28,84,200,26),20,SOFT)
			Style.text(s,p.get("caps",0),Rect2(364,0,150,84),86,WHITE,true,Style.RIGHT)
			Style.text(s,"MATCHES",Rect2(280,84,234,26),20,SOFT,false,Style.RIGHT)
			Style.meter(s,Rect2(28,122,484,14),clean/maxf(1,rows.size()),LIME)
			return
		if mark.is_empty():
			Style.prose(s,"No record is known to the game.",Rect2(28,40,480,80),26,SOFT,2)
			return
		var best = goals>mark[1]
		Style.text(s,goals,Rect2(26,0,150,84),86,LIME if best else WHITE,true)
		Style.text(s,"YOUR GOALS",Rect2(28,84,170,26),20,SOFT)
		Style.text(s,mark[1],Rect2(364,0,150,84),86,SOFT if best else GOLD,true,Style.RIGHT)
		Style.text(s,mark[0],Rect2(180,84,334,26),20,SOFT,false,Style.RIGHT)
		Style.meter(s,Rect2(28,122,484,14),clampf(float(goals)/mark[1],0,1),LIME if best else GOLD)
		Style.text(s,"The record is yours." if best else "%d more to break it. As of December 2026."%(mark[1]-goals+1),Rect2(28,144,484,30),22,LIME if best else SOFT))
	_honours(a,c,Youth.honours(c,true),"Honours with "+nation,"Titles and prizes with the national team will stand here.",542)
	_lines(a,c,rows,page,"Senior internationals","Your first senior international will be listed here.")
	if page>0: a.button("Newer",930,show.bind(a,"Record",page-1),1158,326,72)
	if (page+1)*10<rows.size(): a.button("Older",930,show.bind(a,"Record",page+1),1500,326,72)
