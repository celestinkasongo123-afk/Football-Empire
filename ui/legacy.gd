extends RefCounted

const Legacy = preload("res://career/legacy.gd")
const TABS = ["Legacy","Rankings","Awards","News"]
const GOLD = Color("ffda79")
const FIELDS = ["points","goals","assists","clean","apps"]
const SORT_LABELS = ["Impact","Goals","Assists","Clean sheets","Appearances"]
const GROUPS = ["All","GK","DEF","MID","FWD"]

# Original trophy drawn at the UI's internal resolution.
class Cup extends Control:
	func _draw():
		var edge = Color("f8c457")
		var light = Color("fff0b0")
		var shade = Color("cf833b")
		for radius in [140,157,175]:
			draw_arc(Vector2.ZERO,radius,0,TAU,100,Color("4584f8"),2,true)
		for x in [-1,1]:
			draw_arc(Vector2(x*68,-31),45,0,TAU,50,edge,11,true)
		draw_colored_polygon([Vector2(-92,-100),Vector2(92,-100),Vector2(70,-20),Vector2(16,32),
			Vector2(11,77),Vector2(54,92),Vector2(-54,92),Vector2(-11,77),Vector2(-16,32),Vector2(-70,-20)],edge)
		draw_colored_polygon([Vector2(0,-100),Vector2(92,-100),Vector2(70,-20),Vector2(16,32),
			Vector2(11,77),Vector2(54,92),Vector2(0,92)],shade)
		draw_rect(Rect2(-98,-106,196,15),light)
		draw_rect(Rect2(-68,92,136,23),Color("142648"))
		draw_rect(Rect2(-37,99,74,8),edge)
		var star = PackedVector2Array()
		for i in 10:
			star.append(Vector2.from_angle(i*TAU/10-PI/2)*(33 if i%2==0 else 14)+Vector2(0,-43))
		draw_colored_polygon(star,light)

func show_panel(app, tab: String="Legacy", page:=0, group:=0, metric:=0, current:=false):
	app.clear("legacy")
	app.header("League archives")
	var store = app.career.legacy
	for i in TABS.size():
		var x = 110+340*i
		var button = app.button(TABS[i],230,show_panel.bind(app,TABS[i]),x,325,66)
		if tab == TABS[i]:
			button.grab_focus()
			app.rect(x,298,325,5,app.LIME)
	app.button("Back",230,app.hub,1470,338,66)
	if store.is_empty():
		app.label("Play or simulate your first match to start recording league history.",112,398,32,app.DIM)
		return
	var text = "Tracking from %d/%02d  •  Round %d" % [2025+store.start,(2026+store.start)%100,store.round]
	app.label(text,1290,67,23,app.DIM,530)
	match tab:
		"Legacy": _dashboard(app,store)
		"Rankings": _ranking(app,store,page,group,metric,current)
		"Awards": _awards(app,store,page,metric)
		"News": _news(app,store,page)

func _dashboard(app,store):
	var c = app.career
	var rows = Legacy.ranked(store)
	var ids = c.squad().map(func(p): return p.id)
	var rank = 1
	app.rect(110,347,775,570,app.BLUE)
	for row in rows:
		if (c.mode=="player" and row.id==10) or (c.mode=="manager" and row.id in ids):
			app.label("YOUR CAREER" if c.mode=="player" else "CLUB LEADER",154,388,23,app.LIME)
			app.label(row.name,150,439,46,app.PAPER,700,true)
			app.label("%s    /    %s    /    Peak %d OVR"%[row.club,row.position,row.peak],155,521,26,app.PAPER)
			var stats = [
				["Apps",row.apps],["Goals",row.goals],["Assists",row.assists],["Titles",row.titles],
				["Awards",row.awards],["Best streak",row.longest],["Avg rating","%.2f"%(row.total_rating/row.apps)],["All-time","#%d"%rank]
			]
			for i in stats.size():
				var x = 155 + 178*(i%4)
				var y = 612 + 134*(i/4)
				app.label(stats[i][0],x,y,22,app.PAPER,170)
				app.label(stats[i][1],x,y+34,39,app.LIME,175,true)
			break
		rank += 1
	app.rect(920,347,888,570,app.PANEL)
	app.label("BEST LEAGUE SEASONS",965,388,23,app.LIME)
	var i = 0
	for key in ["goals","assists","clean"]:
		var record = store.records.get(key,{})
		var y = 470+i*130
		app.label(["Most goals","Most assists","Most clean sheets"][i],965,y,23,app.DIM)
		if record.is_empty():
			app.label("No record yet",965,y+41,30)
		else:
			app.label("%d     %s"%[record.value,record.name],965,y+35,33,app.PAPER,560,true)
			app.label("S%02d"%record.season,1635,y+37,29,app.LIME,120)
		i += 1
	app.label("Streak counts consecutive scoring appearances.  •  Club and name reflect the latest appearance.",112,963,24,app.DIM,1680)

func _ranking(app,store,page,group,metric,current):
	app.button("Season" if current else "All-time",333,show_panel.bind(app,"Rankings",0,group,metric,not current),110,281,58)
	app.button("Role   /   "+GROUPS[group],333,show_panel.bind(app,"Rankings",0,(group+1)%5,metric,current),412,339,58)
	app.button("Sort   /   "+SORT_LABELS[metric],333,show_panel.bind(app,"Rankings",0,group,(metric+1)%5,current),773,445,58)
	var rows = Legacy.ranked(store,current,GROUPS[group],FIELDS[metric])
	var columns = [132,228,632,978,1100,1230,1330,1440,1604]
	var heads = ["#","PLAYER","LAST CLUB","POS","APP","G","A","CS","IMPACT"]
	for i in columns.size():
		app.label(heads[i],columns[i],430,22,app.DIM,253)
	if rows.is_empty():
		app.label("No appearances in this selection.",135,500,30)
	for index in range(9*page,mini(rows.size(),9*page+9)):
		var p = rows[index]
		var values = [index+1,p.name,p.club,p.position,p.apps,p.goals,p.assists,p.clean,"%.1f"%Legacy.points(p)]
		var y = 471+53*(index%9)
		if index%2==0:
			app.rect(110,y,1698,52,app.PANEL)
		for i in columns.size():
			var width = columns[i+1]-columns[i]-12 if i+1<columns.size() else 185
			app.label(values[i],columns[i],y+5,26,app.LIME if p.id==10 and app.career.mode=="player" else app.PAPER,width)
	app.label("Impact weighs rating, minutes, positional output and titles. Lifetime totals also reward peak form and awards.",110,968,22,app.DIM,1700)
	if page>0:
		app.button("Previous",333,show_panel.bind(app,"Rankings",page-1,group,metric,current),1244,265,58)
	if rows.size()>(page+1)*9:
		app.button("Next",333,show_panel.bind(app,"Rankings",page+1,group,metric,current),1530,278,58)

func _awards(app,store,page,category):
	if store.honours.is_empty():
		app.label("Complete the season to see the winners and shortlists.",112,398,32,app.DIM)
		return
	var year = store.honours[-1-page]
	var list = year.awards[category]
	app.rect(110,346,600,584,app.BLUE)
	var cup = Cup.new()
	cup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	app.put(cup,410,624,1,1)
	app.label("LEAGUE HONOURS     /     %d – %d"%[2025+year.season,2026+year.season],155,386,24,GOLD,530,true)
	app.label("Champions    •    "+year.champion,155,842,28,app.PAPER,540,true)
	app.label(Legacy.PRIZES[category],769,345,45,GOLD,1010,true)
	if list.is_empty():
		app.label("No qualifying players this season.",775,472,32)
	for i in list.size():
		var p = list[i]
		var y = 445+i*145
		app.rect(772,y,1036,133,app.PANEL)
		var color = GOLD if i==0 else app.PAPER
		app.label("0%d"%(i+1),805,y+31,41,color,85,true)
		app.label(p.name,920,y+14,34,color,580,true)
		app.label("%s    •    %s    •    %d min    •    %.2f avg"%[p.club,p.position,p.minutes,p.rating],920,y+73,23,app.DIM,648)
		var unit = ["pts","pts","goals","assists","CS"][category]
		var value = "%.1f"%p.value if category<2 else str(p.value)
		app.label(value+" "+unit,1582,y+39,28,color,209,true)
	if page+1<store.honours.size():
		app.button("Earlier",958,show_panel.bind(app,"Awards",page+1,0,category),110,290,60)
	if page>0:
		app.button("Later",958,show_panel.bind(app,"Awards",page-1,0,category),420,290,60)
	app.button("Next award    →",958,show_panel.bind(app,"Awards",page,0,(category+1)%5),772,442,60)
	app.label("Rising Star eligibility    •    Age 21 or under",1260,975,21,app.DIM,550)

func _news(app,store,page):
	for n in range(page*7,mini(store.news.size(),(page+1)*7)):
		var item = store.news[n]
		var y = 340+(n%7)*83
		app.rect(110,y,1698,76,app.PANEL)
		app.label("S%02d    /    R%02d"%[item.season,item.week],134,y+19,23,app.LIME,229,true)
		app.label(item.text,370,y+16,26,app.PAPER,1427)
	if page>0: app.button("Newer",950,show_panel.bind(app,"News",page-1),110,425,65)
	if (page+1)*7<store.news.size(): app.button("Older",950,show_panel.bind(app,"News",page+1),565,425,65)
