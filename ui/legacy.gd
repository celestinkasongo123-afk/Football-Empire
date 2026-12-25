extends RefCounted
## League history: your career in numbers, rankings, awards and news.

const Legacy = preload("res://career/legacy.gd")
const Style = preload("res://ui/style.gd")
var Cabinet = preload("res://ui/cabinet.gd").new()
const Backdrop = preload("res://ui/portrait_backdrop.gd")
const Preview = preload("res://ui/player_preview.gd")
const TABS = ["Legacy","Trophies","Rankings","Awards","News"]
const GOLD = Style.GOLD
static var LIME: Color:
	get: return Style.LIME
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const FIELDS = ["points","goals","assists","clean","apps"]
const SORT_LABELS = ["Impact","Goals","Assists","Clean sheets","Appearances"]
const GROUPS = ["All","GK","DEF","MID","FWD"]
const PRIZE_ICONS = ["star","chart","ball","target","shield"]
const PRIZE_UNITS = ["pts","pts","goals","assists","clean sheets"]
const RANKED = 9

## Original trophy, drawn around `at` for a height of about 230 at scale 1.
static func trophy(c: CanvasItem, at: Vector2, k := 1.0):
	var edge = Color("f8c457")
	var light = Color("fff0b0")
	var shade = Color("cf833b")
	var move = func(points): return PackedVector2Array(points.map(func(p): return at+p*k))
	for x in [-1,1]:
		c.draw_arc(at+Vector2(x*66,-52)*k,34*k,0,TAU,40,shade if x>0 else edge,10*k,true)
	c.draw_colored_polygon(move.call([Vector2(-86,-104),Vector2(86,-104),Vector2(74,-34),Vector2(46,14),Vector2(15,36),
		Vector2(11,72),Vector2(44,90),Vector2(-44,90),Vector2(-11,72),Vector2(-15,36),Vector2(-46,14),Vector2(-74,-34)]),edge)
	c.draw_colored_polygon(move.call([Vector2(18,-104),Vector2(86,-104),Vector2(74,-34),Vector2(46,14),Vector2(15,36),
		Vector2(11,72),Vector2(44,90),Vector2(4,90),Vector2(4,36),Vector2(20,-20)]),shade)
	c.draw_colored_polygon(move.call([Vector2(-70,-92),Vector2(-52,-92),Vector2(-46,-36),Vector2(-28,4),Vector2(-42,-6),Vector2(-60,-40)]),light)
	Style.slab(c,Rect2(at+Vector2(-94,-114)*k,Vector2(188,15)*k),light,edge)
	Style.slab(c,Rect2(at+Vector2(-64,90)*k,Vector2(128,26)*k),Style.blue("1d3a70"),Style.blue("0c1d3f"))
	c.draw_rect(Rect2(at+Vector2(-34,98)*k,Vector2(68,8)*k),edge)
	var star = PackedVector2Array()
	for i in 10:
		star.append(at+(Vector2.from_angle(i*TAU/10-PI/2)*(30 if i%2==0 else 12.6)+Vector2(0,-46))*k)
	c.draw_colored_polygon(star,light)

## Runtime badge index for a club name in any league, or null.
static func badge(app,club):
	var U = app.career.Universe
	var here = app.career.CLUBS.find(club)
	if here>=0: return U.offsets[app.career.league_id]+here
	for league in U.groups.size():
		var n = U.groups[league].find(club)
		if n>=0: return U.offsets[league]+n
	return null

## Current squad entry for a recorded player, or null once they have left.
static func person(app,id):
	for team in app.career.rosters:
		for p in team:
			if p.id==id: return p
	return null

func show_panel(app, tab: String="Legacy", page:=0, group:=0, metric:=0, current:=false):
	if tab=="Awards":
		app.awards_ui.show(app,"Awards")
		return
	if tab=="News":
		app.news_ui.open(app)
		return
	app.clear("legacy")
	app.home.base(app,true)
	app.home.hub_nav(app,"Legacy")
	var store = app.career.legacy
	var strip = []
	for i in TABS.size():
		var b = app.home.tile(app,94+222*i,204,228,52,show_panel.bind(app,TABS[i]))
		b.caption = ["CAREER","TROPHIES","RANKINGS","AWARDS","NEWS"][i]
		b.tab = true
		b.current = tab==TABS[i]
		b.accessibility_name = TABS[i]
		strip.append(b)
		if b.current:
			app.first = b
			b.grab_focus()
	app.home.footer(app,app.home._status(app.career),app.career.save_error,app.home.SUBTABS)
	if store.is_empty():
		app.panel(94,272,1732,676)
		app.paint(94,272,1732,676,func(s):
			trophy(s,Vector2(866,250),1.25)
			Style.text(s,"HISTORY STARTS WITH YOUR FIRST MATCH",Rect2(60,430,1612,70),58,WHITE,true,Style.CENTRE)
			Style.text(s,"Play or simulate a league match to start the records.",Rect2(60,500,1612,44),30,SOFT,false,Style.CENTRE))
		return
	app.paint(1240,204,586,52,func(s): Style.text(s,"Since %d/%02d, round %d"%[2025+store.start,(2026+store.start)%100,store.round],Rect2(0,0,586,52),25,SOFT,false,Style.RIGHT))
	match tab:
		"Legacy": _dashboard(app,store)
		"Trophies": Cabinet.show(app,page)
		"Rankings": _ranking(app,store,page,group,metric,current)

func _dashboard(app,store):
	var c = app.career
	var player = c.mode=="player"
	var rows = Legacy.ranked(store)
	var ids = c.squad().map(func(p): return p.id)
	var at = rows.find_custom(func(row): return row.id==10 if player else row.id in ids)
	var kit = app.club_kit()
	app.panel(94,272,1060,676)
	if at<0:
		app.home.type(app,"No league appearances recorded yet.",130,560,32,980,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var row = rows[at]
		var plate = Backdrop.new()
		plate.tone = kit.shirt
		plate.compact = true
		app.put(plate,96,274,430,672)
		var who = person(app,row.id)
		if who:
			var figure = app.put(Preview.new(),96,274,430,672)
			figure.studio(who,kit)
		app.paint(540,272,614,250,func(s):
			Style.text(s,"YOUR CAREER" if player else "CLUB LEADER",Rect2(16,26,400,32),27,LIME)
			Style.text(s,row.name.to_upper(),Rect2(14,58,440,72),64,WHITE,true)
			Style.text(s,"%s   •   %s   •   Peak overall %d"%[row.club,row.position,row.peak],Rect2(16,132,560,36),27,SOFT)
			Style.slab(s,Rect2(456,30,142,96),Style.HOT,Style.WARM,0,96*Style.SLANT)
			Style.text(s,"#%d"%(at+1),Rect2(456,28,142,70),58,Style.NAVY,true,Style.CENTRE)
			Style.text(s,"ALL TIME",Rect2(452,94,130,26),20,Style.NAVY,false,Style.CENTRE))
		# Everything that carries the player's own name, as in the cabinet.
		var prizes = Cabinet.collection(c).reduce(func(sum,item): return sum+(item.rows.size() if item.rows[0].get("personal",false) else 0),0) if player else row.awards
		app.stats(554,456,582,470,[["Appearances",row.apps],["Average rating","%.2f"%(row.total_rating/row.apps),Style.score(row.total_rating/row.apps)],
			["Goals",row.goals],["Assists",row.assists],["Clean sheets",row.clean],["Best scoring run",row.longest],["League titles",row.titles,GOLD],["Awards",prizes,GOLD]],2)
	app.panel(1172,272,654,676,"League records","Best single season")
	app.paint(1172,330,654,610,func(s):
		for i in 3:
			var record = store.records.get(["goals","assists","clean"][i],{})
			var y = 8+i*200
			Style.slab(s,Rect2(20,y,614,184),Color("ffffff12"),Color("ffffff06"),24)
			Style.icon(s,["ball","target","shield"][i],Vector2(82,y+92),76,GOLD)
			Style.text(s,["MOST GOALS","MOST ASSISTS","MOST CLEAN SHEETS"][i],Rect2(146,y+20,330,32),26,SOFT)
			if record.is_empty():
				Style.text(s,"No record yet",Rect2(146,y+66,440,60),38,WHITE,true)
				continue
			Style.text(s,record.name.to_upper(),Rect2(146,y+54,330,56),44,LIME if record.get("id",0)==10 and player else WHITE,true)
			Style.text(s,"Season %d–%02d"%[2025+record.season,(2026+record.season)%100],Rect2(146,y+112,330,36),26,SOFT)
			Style.text(s,record.value,Rect2(470,y+20,146,144),110,GOLD,true,Style.RIGHT))

func _ranking(app,store,page,group,metric,current):
	var span = app.button("Period    /    "+("This season" if current else "All time"),272,show_panel.bind(app,"Rankings",0,group,metric,not current),94,400,60)
	var role = app.button("Role    /    "+GROUPS[group],272,show_panel.bind(app,"Rankings",0,(group+1)%5,metric,current),506,300,60)
	var sort = app.button("Sort by    /    "+SORT_LABELS[metric],272,show_panel.bind(app,"Rankings",0,group,(metric+1)%5,current),818,420,60)
	span.nudge = func(_by): show_panel(app,"Rankings",0,group,metric,not current)
	role.nudge = func(by): show_panel(app,"Rankings",0,posmod(group+by,5),metric,current)
	sort.nudge = func(by): show_panel(app,"Rankings",0,group,posmod(metric+by,5),current)
	var rows = Legacy.ranked(store,current,GROUPS[group],FIELDS[metric])
	if page>0: app.button("Previous",272,show_panel.bind(app,"Rankings",page-1,group,metric,current),1250,282,60)
	if rows.size()>(page+1)*RANKED: app.button("Next",272,show_panel.bind(app,"Rankings",page+1,group,metric,current),1544,282,60)
	app.panel(94,346,1732,602)
	if rows.is_empty():
		app.home.type(app,"No appearances in this selection.",130,600,32,1660,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
		return
	var lines = []
	var marks = {}
	for index in range(RANKED*page,mini(rows.size(),RANKED*page+RANKED)):
		var p = rows[index]
		var impact = Legacy.points(p)
		if p.id==10 and app.career.mode=="player": marks[lines.size()] = LIME
		var line = [index+1,badge(app,p.club),p.name,p.club,p.position,p.apps,p.goals,p.assists,p.clean,p.total_rating/p.apps,"%.1f"%impact]
		var sorted_by = {0:10,1:6,2:7,3:8,4:5}[metric]
		if not marks.has(lines.size()): line[sorted_by] = [line[sorted_by],LIME]
		lines.append(line)
	app.table(112,354,1696,[{"title":"#","w":76,"align":1,"display":true,"tone":SOFT},{"kind":"crest","w":64},{"title":"PLAYER","w":390},{"title":"LAST CLUB","w":300,"tone":SOFT},{"title":"ROLE","w":90,"align":1},
		{"title":"APPS","w":100,"align":1},{"title":"GOALS","w":110,"align":1},{"title":"ASSISTS","w":120,"align":1},{"title":"CLEAN","w":110,"align":1},{"title":"RATING","w":150,"align":1,"kind":"score"},{"title":"IMPACT","w":186,"align":1,"display":true}],lines,60,marks)

