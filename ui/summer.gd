extends RefCounted
## The summer between two seasons: the tournaments of national teams, one match
## day after the other, with the player's own matches among them.

const Style = preload("res://ui/style.gd")
const Flag = preload("res://ui/flag.gd")
const History = preload("res://ui/legacy.gd")
const Youth = preload("res://career/youth.gd")
const Nations = preload("res://career/nations.gd")
const Academy = preload("res://career/academy.gd")
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const GOLD = Style.GOLD
static var LIME: Color:
	get: return Style.LIME

## Whether this career spends its summers with national teams.
func wanted(c) -> bool: return c.mode=="player" and not c.legacy.is_empty() and not Academy.active(c)

## The page opens by itself once every summer.
func due(c) -> bool: return wanted(c) and int(c.legacy.get("summer_seen",1))<c.season and not Nations.summer(c).is_empty()

func open(a) -> void:
	var c = a.career
	if int(c.legacy.get("summer_seen",1))<c.season:
		c.legacy.summer_seen = c.season
		c._save()
	# The rest of the day goes on when the own match has been played.
	var now: Dictionary = Nations.summer(c)
	if not now.is_empty() and Nations.today(c).is_empty() and _played(c,now):
		Nations.next_day(c)
		c._save()
		now = Nations.summer(c)
	var season: int = c.season-1
	var all: Array = Nations.edition(c,season).values().filter(func(t): return t.get("summer",false) or t.has("tier"))
	if all.is_empty():
		a.hub()
		return
	var main: Dictionary = _main(c,all)
	a.clear("summer")
	if main.key in a.LeagueStyle.CUPS: a.wear(a.LeagueStyle.tournament(main.key))
	a.header("The summer of %d    /    %s"%[Nations.year(season),"Day %d   •   %s"%[now.day,Nations.date(season,now.day)] if not now.is_empty() else "It is over. Everybody goes home."],"Career hub")
	_side(a,c,season,main,now)
	if now.is_empty(): _winners(a,c,all.filter(func(t): return t.get("summer",false)) if all.any(func(t): return t.get("summer",false)) else all)
	else:
		var before: Array = Nations.day_of(c,season,now.day-1) if now.day>1 else []
		if before.is_empty(): _field(a,c,now.open)
		else: _games(a,c,before,542,"Last match day",Nations.date(season,now.day-1))
		_games(a,c,Nations.day_of(c,season,now.day),1192,"Today",Nations.date(season,now.day))
	_buttons(a,c,season,main,now)

## Competitions with the own country first, then the greatest.
func _main(c, all: Array) -> Dictionary:
	var best := {}
	var most := -1
	for t in all:
		var me: String = c.squad()[9].nation
		var worth: int = (100 if t.get("summer",false) and me in t.clubs or t.has("tier") and t.rounds.size()>0 and t.rounds[-1].ties.any(func(tie): return me in [tie.a,tie.b]) else 0)+int({"World Cup":9,"European Championship":8,"Copa América":7,"Africa Cup of Nations":6,"Asian Cup":5,"Gold Cup":4}.get(t.key,1))
		if worth>most:
			most = worth
			best = t
	return best

func _played(c, now: Dictionary) -> bool:
	var me: String = c.squad()[9].nation
	for t in now.today:
		var g = Youth._game(t,me)
		if g is Array and g.size()>2 or g is Dictionary and not g.legs.is_empty(): return true
	return false

## The own country: who is there and how it is going.
func _side(a, c, season: int, main: Dictionary, now: Dictionary):
	var p: Dictionary = c.squad()[9]
	var nation: String = p.nation
	var part: Dictionary = Nations.role(c)
	var there: bool = nation in main.clubs
	var lines: Array = main.lines.filter(func(l): return l.appeared)
	if a.Kits.NATIONAL.has(nation): a.stand(a.Kits.national(nation),94,214,430,698,.20,p)
	else: a.panel(94,214,430,698)
	var on: bool = there and Youth.alive(main,nation) and main.winner==""
	a.paint(94,214,430,698,func(s):
		Flag.paint(s,Rect2(26,26,96,64),nation)
		Style.fade(s,Rect2(2,440,426,256),Style.blue("04102a00"),Style.blue("04102af6"),true)
		var words = "WINNERS" if main.winner==nation else "STILL IN IT" if on else "OUT" if there else "NOT AT THE FINALS"
		Style.chip(s,Rect2(24,500,Style.measure(words,24,true)+36,34),words,GOLD if main.winner==nation else LIME if on else Color(SOFT,.8),Style.NAVY,24,true)
		Style.text(s,nation.to_upper(),Rect2(26,538,380,50),44,WHITE,true)
		Style.text(s,main.name if there else "%s without %s"%[main.name,nation],Rect2(26,586,380,30),23,GOLD)
		if lines.size():
			var facts = [["MATCHES",lines.size()],[c.Keeper.two(c.squad()[9])[0][1],c.Keeper.two(c.squad()[9],c.Keeper.sum(c.squad()[9],lines))[0][3]],[c.Keeper.two(c.squad()[9])[1][1],c.Keeper.two(c.squad()[9],c.Keeper.sum(c.squad()[9],lines))[1][3]]]
			for i in 3:
				Style.text(s,facts[i][1],Rect2(26+i*128,614,110,44),38,LIME,true)
				Style.text(s,facts[i][0],Rect2(26+i*128,656,120,24),18,SOFT)
		else: Style.prose(s,(part.why if there else "You follow it on television, like everybody else")+".",Rect2(26,618,380,62),23,SOFT,2))

## Who takes part, before the first day.
func _field(a, c, open: Array):
	var me: String = c.squad()[9].nation
	a.panel(542,214,632,698,"The tournaments","%d this summer"%open.size())
	a.paint(542,272,632,636,func(s):
		var h = minf(200,630.0/open.size())
		for i in open.size():
			var t: Dictionary = open[i]
			var y = 2+i*h
			var look = Color(a.LeagueStyle.CUPS.get(t.key,"0 0 ffd35c 0 0").split(" ")[2])
			Style.slab(s,Rect2(14,y,604,h-10),Color(look,.20),Color(look,.04),18)
			Style.icon(s,"trophy",Vector2(60,y+(h-10)*.5),50,look)
			Style.text(s,t.name,Rect2(108,y+8,490,42),32,WHITE,true)
			Style.text(s,"%s%d teams"%["In "+t.place+"   •   " if t.get("place","")!="" else "",(t.clubs.size() if not t.has("tier") else t.tier) if t.pre==0 else t.clubs.size()-1],Rect2(108,y+48,490,28),21,SOFT)
			if h>110:
				var group = t.groups.filter(func(g): return me in g)
				var names: Array = group[0] if group.size() and t.get("summer",false) else Nations.by_rank(c,t.clubs).slice(0,4)
				Style.text(s,"YOUR GROUP" if group.size() and t.get("summer",false) else "FAVOURITES",Rect2(108,y+82,130,26),17,look,true)
				for n in mini(4,names.size()):
					Flag.paint(s,Rect2(228+n*94,y+82,33,22),names[n])
					Style.text(s,Nations.code(names[n]),Rect2(266+n*94,y+80,56,26),21,LIME if names[n]==me else WHITE,true))

## Matches of a day under the names of their competitions.
func _games(a, c, day: Array, x: int, title: String, note: String):
	var me: String = c.squad()[9].nation
	a.panel(x,214,634,698,title,note)
	var count: int = day.reduce(func(sum,row): return sum+row[2].size(),0)
	a.paint(x,272,634,636,func(s):
		if count==0:
			Style.text(s,"The pairings follow after the last match day.",Rect2(20,280,594,40),25,SOFT,false,Style.CENTRE)
			return
		var wide = count>14	# two columns with the letters of the scoreboard
		var lines = 0
		for row in day: lines += (ceili(row[2].size()/2.0) if wide else row[2].size())
		var h = minf(54,(628.0-day.size()*34)/lines)
		var y = 0.0
		for row in day:
			var t: Dictionary = row[0]
			var look = Color(a.LeagueStyle.CUPS.get(t.key,"0 0 ffd35c 0 0").split(" ")[2])
			Style.text(s,t.name.to_upper(),Rect2(20,y,390,30),23,look,true)
			Style.text(s,row[1],Rect2(410,y,204,30),19,SOFT,false,Style.RIGHT)
			y += 32
			var games: Array = row[2].duplicate()
			games.sort_custom(func(p,q): return int(me in [p[0],p[1]])>int(me in [q[0],q[1]]))
			for i in games.size():
				var g = games[i]
				var box = Rect2(16+(i%2)*304,y+(i/2)*h,298,h-4) if wide else Rect2(16,y+i*h,602,h-4)
				var mine = me in [g[0],g[1]]
				if mine: Style.fade(s,box,Color(LIME,.36),Color(LIME,.07))
				else: s.draw_rect(box,Color("ffffff0d"))
				var mid = box.position.x+box.size.x*.5
				var px = clampi(roundi(h*.5),17,25)
				var f = minf(26,h-14)
				for side in 2:
					var name = Nations.code(g[side]) if wide else g[side]
					var tone = LIME if g[side]==me else WHITE
					if side==0:
						Flag.paint(s,Rect2(mid-52-f*1.5,box.position.y+(box.size.y-f)*.5,f*1.5,f),g[0])
						Style.text(s,name,Rect2(box.position.x+8,box.position.y,mid-60-f*1.5-box.position.x-12,box.size.y),px,tone,wide,Style.RIGHT)
					else:
						Flag.paint(s,Rect2(mid+52,box.position.y+(box.size.y-f)*.5,f*1.5,f),g[1])
						Style.text(s,name,Rect2(mid+60+f*1.5,box.position.y,box.end.x-mid-66-f*1.5,box.size.y),px,tone,wide)
				var tall = box.size.y if g[3]=="" else box.size.y*.68
				if g[2].is_empty(): Style.text(s,"v",Rect2(mid-46,box.position.y,92,box.size.y),px,SOFT,false,Style.CENTRE)
				else: Style.text(s,"%d – %d"%g[2],Rect2(mid-46,box.position.y,92,tall),px+5,WHITE,true,Style.CENTRE)
				if g[3]!="": Style.text(s,g[3],Rect2(mid-60,box.position.y+box.size.y*.6,120,box.size.y*.38),14,SOFT,false,Style.CENTRE)
			y += ceili(games.size()/2.0)*h if wide else games.size()*h
			y += 2)

## What the summer leaves behind.
func _winners(a, c, all: Array):
	var me: String = c.squad()[9].nation
	a.panel(542,214,1284,698,"The winners","",GOLD)
	var n: int = mini(4,all.size())
	a.paint(542,272,1284,636,func(s):
		var wide = 1256.0/maxi(2,n)
		var left = 14+(1256-wide*n)*.5
		for i in n:
			var t: Dictionary = all[i]
			var x = left+i*wide
			var look = Color(a.LeagueStyle.CUPS.get(t.key,"0 0 ffd35c 0 0").split(" ")[2])
			Style.slab(s,Rect2(x+6,4,wide-12,624),Color(look,.20),Color(look,.03),24)
			Style.text(s,t.name.to_upper(),Rect2(x+18,14,wide-36,38),29,look,true,Style.CENTRE)
			History.trophy(s,Vector2(x+wide*.5,136),.62)
			Flag.paint(s,Rect2(x+wide*.5-48,232,96,64),t.winner)
			Style.text(s,t.winner.to_upper(),Rect2(x+14,304,wide-28,52),44,LIME if t.winner==me else WHITE,true,Style.CENTRE)
			var last: Dictionary = t.rounds.back().ties[0]
			var first: bool = last.a==t.winner
			var leg: Array = last.legs[0]
			var how = " (%d–%d pens)"%([last.pens[0],last.pens[1]] if first else [last.pens[1],last.pens[0]]) if last.has("pens") else ""
			Style.text(s,"%d–%d v %s%s"%[leg[0] if first else leg[1],leg[1] if first else leg[0],last.b if first else last.a,how],Rect2(x+14,354,wide-28,30),22,SOFT,false,Style.CENTRE)
			var top = Youth.scorers(t,1)
			var facts = [["PLAYER OF THE TOURNAMENT",t.get("ball",{}).get("name","–"),t.get("ball",{}).get("club","")],["YOUNG PLAYER",t.get("young",{}).get("name","–"),t.get("young",{}).get("club","")],["TOP SCORER","%s, %d"%[top[0][1],top[0][3]] if top.size() else "–",top[0][2] if top.size() else ""]]
			for k in 3:
				var y = 400+k*74
				s.draw_rect(Rect2(x+18,y,wide-36,68),Color("ffffff0c"))
				Style.text(s,facts[k][0],Rect2(x+30,y+4,wide-60,22),16,look,true)
				if facts[k][2]!="": Flag.paint(s,Rect2(x+30,y+32,39,26),facts[k][2])
				Style.text(s,facts[k][1],Rect2(x+80,y+26,wide-110,38),24,LIME if str(facts[k][1]).begins_with(c.squad()[9].name) else WHITE))

func _buttons(a, c, season: int, main: Dictionary, now: Dictionary):
	var row := []
	if now.is_empty():
		row.append(a.button("On to the new season",930,a.hub,1306,520,72))
		row[0].strong = true
		a.first = row[0]
	else:
		var f: Dictionary = Nations.today(c)
		var skip = a.button("Rest of the summer",930,_rest.bind(a),542,360,72)
		var next = a.button("Next match day" if f.is_empty() else "Simulate the day",930,_day.bind(a),920,360 if not f.is_empty() else 906,72)
		row = [skip,next]
		if f.is_empty():
			next.strong = true
			a.first = next
		else:
			var play = a.button("Play    /    "+f.opponent,930,a.start_game.bind("player",true,f),1298,528,72)
			play.strong = true
			a.first = play
			row.append(play)
	row.push_front(a.button("Tables and brackets",930,a.nations_ui.open.bind(a,c.competition_key,season,main.key),94,430,72))
	a.chain(row)
	a.first.grab_focus()

func _day(a):
	Nations.next_day(a.career)
	a.career._save()
	open(a)

func _rest(a):
	Nations.finish(a.career)
	a.career._save()
	open(a)
