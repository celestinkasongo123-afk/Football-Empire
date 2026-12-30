extends RefCounted
## The news of a career: a front page led by photographs, articles with a
## gallery, and the album with every picture the photographers took.

const Style = preload("res://ui/style.gd")
const Pictures = preload("res://ui/pictures.gd")
const Newsroom = preload("res://career/newsroom.gd")
const Album = preload("res://career/album.gd")
const Feed = preload("res://career/feed.gd")
const TABS = ["Top stories","Club","Country","Youth","League","World","Album"]
const LEAGUE = ["honours","month","result","boot","table","run","crisis","kid","transfer","preview","ground","interest","rumour"]
const WORLD = ["gala_ball","prize","gala_list","world_goals","world_champion","world_mark","world_run","europe","called"]
const PER_PAGE = 8
const Academy = preload("res://career/academy.gd")
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const NAVY = Style.NAVY
static var LIME: Color:
	get: return Style.LIME
var zoom := 0.0
var lead: Control	# the large picture, which moves slowly
var from := []		# tab and page to go back to
var frame_at := 0

func stories(a, tab: String) -> Array:
	var c = a.career
	var rows: Array = Newsroom.front(c)
	if tab == "Top stories": return _ranked(c,rows)
	return rows.filter(func(item):
		var kind: String = Newsroom.read(c,item).kind
		if tab == "Youth": return is_young(kind)
		if is_young(kind): return tab == "World" and kind in ["youth_world","talent"]
		if tab == "Country": return kind.begins_with("nation") or kind == "called"
		if kind.begins_with("nation"): return tab == "World" and kind == "nation_world"
		return tab == "League" and kind in LEAGUE or tab == "World" and kind in WORLD or tab == "Club" and kind not in LEAGUE and kind not in WORLD)

static func is_young(kind: String) -> bool: return kind.begins_with("youth") or kind == "talent"

## The front page starts with what mattered most in the latest round.
func _ranked(c, rows: Array) -> Array:
	var out := rows.duplicate()
	if Academy.active(c):
		# The first team has its own section. Here the academy comes first.
		out = rows.filter(func(item):
			var facts := Newsroom.read(c,item)
			return is_young(facts.kind) or facts.kind in ["youth","called","interest","rumour"] or facts.get("p","") == c.squad()[9].name and facts.kind not in ["preview","ground"] or facts.c != c.club and facts.get("o","") != c.club and facts.kind in LEAGUE+WORLD)
	if out.is_empty(): return out
	var now: int = out[0].season*100+out[0].week
	var worth := func(item) -> int:
		var kind: String = Newsroom.read(c,item).kind
		var fresh: int = item.season*100+item.week
		var value := fresh*100
		if now-fresh <= 1: value = now*100
		if kind.begins_with("saga"): value += 71 if kind.begins_with("saga feat") and kind != "saga feat debut" else 47
		value += {"farewell_match":72,"champion":60,"cupwin":60,"hattrick":50,"derby_win":46,"derby_goal":48,"captain":45,"cupnext":42,"cuplost":42,"cupout":38,"report_win":36,"report_loss":36,"report_draw":36,"signing":40,"new_position":42,"position_change":52,"freemove":36,"debut":40,"milestone":38,"streak":37,"called":35,"injured":34,"gala_ball":57,"prize":46,"honours":40,"gala_named":55,"gala_list":36,"month":38,"mark_broken":66,"mark_close":43,"nation_title":70,"nation_record":62,"nation_ball":61,"nation_debut":56,"nation_captain":50,"nation_farewell":50,"nation_caps":44,"nation_call":47,"nation_chase":42,"nation_next":43,"nation_out":43,"nation_match":39,"nation_world":37,"youth_title":58,"youth_call":46,"youth_next":40,"youth_out":39,"youth_match":37,"youth_report":36 if Academy.active(c) else 12,"youth_preview":26,"youth_world":28,"talent":41,"youth":38,"rumour":40,"farewell":68}.get(kind,20)
		if item.has("photo"): value += 8
		return value
	var order := {}
	for i in out.size(): order[out[i]] = worth.call(out[i])*1000-i
	out.sort_custom(func(x,y): return order[x] > order[y])
	return out

func open(a, tab := "Top stories", page := 0) -> void:
	var c = a.career
	a.clear("news")
	a.desk.hurry()
	lead = null
	from = [tab,page]
	a.home.base(a,true)
	var strip = a.home.nav(a,TABS.map(func(t): return [t.to_upper(),270 if t == TABS[0] else 200,open.bind(a,t)]),tab.to_upper())
	a.home.footer(a,"",false,a.home.SUBTABS,1022)
	a.first = strip[TABS.find(tab)]
	if tab == "Album":
		_album(a,c,page)
		return
	var rows := stories(a,tab)
	var shown := rows.slice(page*PER_PAGE,(page+1)*PER_PAGE)
	if shown.is_empty():
		a.panel(94,214,1732,698)
		a.home.type(a,"Nothing here yet. The season will take care of that.",560,540,30,800,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
	for i in shown.size():
		var area: Rect2
		if i == 0: area = Rect2(94,214,1096,448)
		elif i < 4: area = Rect2(1206,214+(i-1)*152,620,144)
		else: area = Rect2(94+(i-4)*436,678,424,234)
		var b = card(a,shown[i],area,"lead" if i == 0 else "row" if i < 4 else "tile",read.bind(a,rows,page*PER_PAGE+i))
		if i == 0: a.first = b
	_buttons(a,func(p): open(a,tab,p),page,(page+1)*PER_PAGE < rows.size())
	a.first.grab_focus()

func _buttons(a, turn: Callable, page: int, more: bool) -> void:
	a.button("Career hub",930,a.hub,94,330,72)
	if page > 0: a.button("Newer",930,turn.bind(page-1),1206,302,72)
	if more: a.button("Older",930,turn.bind(page+1),1524,302,72)

## One story with its picture. Three shapes share the same parts.
func card(a, item: Dictionary, area: Rect2, shape: String, go: Callable):
	var c = a.career
	var art := Newsroom.article(c,item)
	var spec: Dictionary = Pictures.of(a,item)[0]
	var when := "Summer %d"%(2025+item.season) if item.get("day",0) > 0 else "Round %d"%item.week if item.season == c.season else "Season %d"%item.season
	var b = a.button(art.title,area.position.y,go,area.position.x,area.size.x,area.size.y)
	b.bare = true
	b.accessibility_name = art.title
	b.content = func(s,_ink,active):
		var whole := Rect2(Vector2.ZERO,area.size)
		if active: for i in 3: Style.frame(s,whole.grow(2.0+i*2.5),Color(LIME,.34-.09*i),3)
		if shape == "row":
			Style.slab(s,whole,Style.blue("1c4c97") if active else Style.blue("0d2a57f0"),Style.blue("12356f") if active else Style.blue("071a3af4"))
			Pictures.paint(a,s,spec,Rect2(0,0,248,area.size.y))
			_kicker(s,art.kicker,Vector2(268,12),20)
			Style.banner(s,art.title,Rect2(268,42,336,72),32,WHITE,2)
			Style.text(s,"%s   •   %s"%[when,art.outlet],Rect2(268,area.size.y-32,336,26),19,SOFT)
			return
		Pictures.paint(a,s,spec,whole)
		var low := area.size.y*(.62 if shape == "lead" else .74)
		Style.fade(s,Rect2(0,area.size.y-low,area.size.x,low),Color("030b1f00"),Color("030b1ff2"),true)
		if shape == "lead":
			_kicker(s,art.kicker,Vector2(34,area.size.y-196),25)
			var high := Style.banner(s,art.title,Rect2(34,area.size.y-160,1000,112),62,WHITE,2)
			Style.text(s,art.lead,Rect2(34,area.size.y-160+maxf(high,64)+2,1010,34),25,SOFT)
		else:
			_kicker(s,art.kicker,Vector2(18,area.size.y-112),19)
			Style.banner(s,art.title,Rect2(18,area.size.y-84,area.size.x-34,72),32,WHITE,2)
			Style.text(s,when,Rect2(area.size.x-150,10,138,26),19,Color(WHITE,.85),false,Style.RIGHT)
	a.desk.developed.connect(b.queue_redraw.unbind(1))
	return b

static func _kicker(s, words: String, at: Vector2, px: int) -> void:
	var wide := Style.measure(words.to_upper(),px,true)+26
	Style.slab(s,Rect2(at,Vector2(wide,px+9)),LIME,null,0,(px+9)*Style.SLANT)
	Style.text(s,words.to_upper(),Rect2(at,Vector2(wide,px+8)),px,NAVY if LIME.get_luminance() > .4 else WHITE,true,Style.CENTRE)

# ---- one article ----

func read(a, rows: Array, index: int, shown := 0) -> void:
	var c = a.career
	var item: Dictionary = rows[index]
	var art := Newsroom.article(c,item)
	var views: Array = Pictures.of(a,item,4)
	shown = clampi(shown,0,views.size()-1)
	var same: bool = a.page == "article"
	a.clear("article")
	a.desk.hurry()
	a.home.base(a,true)
	if not same: zoom = 0.0
	frame_at = shown
	lead = a.paint(94,112,1060,596,func(s):
		var grow := 1.0+.10*smoothstep(0,1,minf(1,zoom/16.0))
		var area := Rect2(0,0,1060,596)
		s.clip_contents = true
		Pictures.paint(a,s,views[shown],Rect2(area.get_center()-area.size*.5*grow,area.size*grow))
		Style.fade(s,Rect2(0,500,1060,96),Color("030b1f00"),Color("030b1fa0"),true)
		Style.text(s,_caption(c,item,art,views[shown]),Rect2(20,556,800,32),21,Color(WHITE,.92))
		Style.text(s,"Photo: "+("Pitchside" if views[shown].has("file") else "Empire Pictures"),Rect2(800,556,240,32),19,Color(WHITE,.6),false,Style.RIGHT))
	a.desk.developed.connect(lead.queue_redraw.unbind(1))
	for i in views.size():
		if views.size() < 2: break
		var b = a.button("Picture %d"%(i+1),724,func():
			zoom = 0.0
			read(a,rows,index,i),94+i*158,150,92)
		b.bare = true
		b.content = func(s,_ink,active):
			Pictures.paint(a,s,views[i],Rect2(0,0,150,92))
			if i == shown: s.draw_rect(Rect2(0,87,150,5),LIME)
			if active: for k in 3: Style.frame(s,Rect2(0,0,150,92).grow(1.0+k*2),Color(LIME,.5-.13*k),3)
		a.desk.developed.connect(b.queue_redraw.unbind(1))
	_reaction(a,c,item,art,0,94,832 if views.size() > 1 else 726)
	_reaction(a,c,item,art,1,628,832 if views.size() > 1 else 726)
	var when := "Round %d, %d–%02d"%[item.week,2025+item.season,(2026+item.season)%100] if item.get("day",0) == 0 else preload("res://career/nations.gd").date(item.season-1,item.day)
	a.paint(1190,130,636,782,func(s):
		_kicker(s,art.kicker,Vector2(0,0),24)
		var y := 48.0+Style.banner(s,art.title,Rect2(0,48,636,236),64,WHITE,4)+14
		s.draw_circle(Vector2(20,y+22),20,Style.GOLD,true,-1,true)
		Style.text(s,art.outlet.trim_prefix("The ").left(1),Rect2(0,y+2,40,40),28,NAVY,true,Style.CENTRE)
		Style.text(s,art.outlet,Rect2(54,y,560,26),23,Style.GOLD)
		Style.text(s,"%s   •   %s"%[art.writer,when],Rect2(54,y+24,560,24),20,SOFT)
		y += 66
		s.draw_rect(Rect2(0,y-6,636,2),Color(Style.LINE,.3))
		y += Style.prose(s,art.lead,Rect2(0,y+4,636,150),32,WHITE,4)+24
		for line in art.body:
			var high: float = Style.UI.get_multiline_string_size(line,Style.LEFT,636,28,-1).y
			if y+high > 782: break
			y += Style.prose(s,line,Rect2(0,y,636,782-y),28,SOFT)+18)
	var tab: String = from[0] if from.size() else TABS[0]
	var back = a.button("All news",930,open.bind(a,tab,from[1] if from.size() else 0),94,330,72)
	if index > 0: a.button("Previous story",930,read.bind(a,rows,index-1),1190,310,72)
	if index+1 < rows.size():
		var next = a.button("Next story",930,read.bind(a,rows,index+1),1516,310,72)
		next.strong = true
		back = next
	a.home.footer(a,"",false,[["A","Select"],["B","All news"]],1022)
	a.tabs = []
	back.grab_focus()

func back(a) -> void: open(a,from[0] if from.size() else TABS[0],from[1] if from.size() else 0)

func tick(a, dt: float) -> void:
	if not is_instance_valid(lead) or zoom > 16.0: return
	zoom += dt
	lead.queue_redraw()

static func _caption(c, item: Dictionary, art: Dictionary, spec: Dictionary) -> String:
	if spec.has("file"):
		var name: String = spec.file.get_file()
		for row in Album.list(c): if row.file == name: return describe(row)
	var plate: String = spec.get("plate","")
	var club: String = art.facts.get("c",c.club)
	if plate.begins_with("ground"): return Newsroom.arena(c,art.facts.get("home",club))
	if plate.begins_with("fans"): return "Supporters of %s"%club
	if spec.has("cast"):
		var names: Array = spec.cast.map(func(man): return man.who.get("name","")).filter(func(n): return n != "")
		return Newsroom._list(names)
	return club

## What a photograph from a match shows.
static func describe(row: Dictionary) -> String:
	var who: String = row.get("name","")
	var words: String = {"joy":"%s celebrates","strike":"%s scores" if row.get("goal",false) else "%s shoots","save":"%s saves","sorrow":"%s cannot believe it","card":"%s is booked","duel":"%s in a duel","dribble":"%s on the ball","portrait":"%s waits for the ball","trophy":"%s lifts the trophy","farewell":"%s flies one last time","ground":"Before kick-off"}.get(row.kind,"%s")
	var line := words%who if "%s" in words else words
	if row.get("minute",0) > 0 and row.kind not in ["ground","trophy","farewell"]: line += ", %d′"%row.minute
	if row.get("match","") != "": line += "   •   "+row.match
	return line

## What a supporter writes under the story.
func _reaction(a, c, item: Dictionary, art: Dictionary, which: int, x: float, y: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([item.text,"reaction"])
	var words := Feed.reaction(c,art.facts,rng)
	for again in 8*which:
		var other := Feed.reaction(c,art.facts,rng)
		if other != words:
			words = other
			break
	var name := "@"+Feed.handle(rng)
	var fan := Feed.person(name)
	var kit: Dictionary = Pictures.colours(a,art.facts.get("c",c.club)).kit
	var strip := {"shirt":kit.shirt,"trim":kit.trim,"shorts":Color("22283a"),"socks":Color("22283a"),"pattern":"plain","plain":true}
	var wide := 526.0
	var card = a.paint(x,y,wide,84,func(s):
		Style.slab(s,Rect2(0,0,wide,84),Color("ffffff14"),Color("ffffff08"),16)
		a.Face.paint(s,Rect2(8,4,80,80),a.faces,fan,strip)
		Style.text(s,name,Rect2(100,8,wide-120,24),20,LIME)
		Style.prose(s,words,Rect2(100,30,wide-120,50),22,WHITE,2))
	a.follow_faces(card)

# ---- the album ----

func _album(a, c, page: int) -> void:
	var rows: Array = Album.list(c).filter(func(row): return FileAccess.file_exists(Album.path(c,row.file)) or a.desk.cache.has("file:"+Album.path(c,row.file)))
	if rows.is_empty():
		a.panel(94,214,1732,698)
		a.paint(94,214,1732,698,func(s):
			Style.icon(s,"camera",Vector2(866,270),150,Color(LIME,.8))
			Style.text(s,"No pictures yet",Rect2(266,370,1200,60),52,WHITE,true,Style.CENTRE)
			Style.text(s,"Photographers are at the side of the pitch in every match you play. Their best pictures are kept here.",Rect2(266,436,1200,40),28,SOFT,false,Style.CENTRE))
	var shown := rows.slice(page*12,(page+1)*12)
	for i in shown.size():
		var row: Dictionary = shown[i]
		var area := Rect2(94+(i%4)*436,214+(i/4)*236,424,228)
		var b = a.button(describe(row),area.position.y,look.bind(a,rows,page*12+i),area.position.x,area.size.x,area.size.y)
		b.bare = true
		b.content = func(s,_ink,active):
			var whole := Rect2(Vector2.ZERO,area.size)
			if active: for k in 3: Style.frame(s,whole.grow(2.0+k*2.5),Color(LIME,.34-.09*k),3)
			Pictures.paint(a,s,Pictures.from_file(c,row.file),whole)
			Style.fade(s,Rect2(0,150,424,78),Color("030b1f00"),Color("030b1fe0"),true)
			Style.text(s,describe(row),Rect2(14,190,396,32),21,WHITE)
		a.desk.developed.connect(b.queue_redraw.unbind(1))
		if i == 0: a.first = b
	_buttons(a,func(p): open(a,"Album",p),page,(page+1)*12 < rows.size())
	a.first.grab_focus()

## One photograph on the whole screen.
func look(a, rows: Array, index: int) -> void:
	var c = a.career
	var row: Dictionary = rows[index]
	a.clear("photo")
	from = ["Album",index/12]
	zoom = 0.0
	lead = a.paint(0,0,1920,1080,func(s):
		s.draw_rect(Rect2(0,0,1920,1080),Color.BLACK)
		var grow := 1.0+.05*smoothstep(0,1,minf(1,zoom/16.0))
		Pictures.paint(a,s,Pictures.from_file(c,row.file),Rect2(Vector2(960,540)*(1-grow),Vector2(1920,1080)*grow),Vector2(.5,.5))
		Style.fade(s,Rect2(0,800,1920,280),Color("030b1f00"),Color("030b1ff0"),true)
		Style.banner(s,describe(row).get_slice("   •   ",0),Rect2(94,876,1200,60),54,WHITE,1)
		Style.text(s,"%sRound %d, %d–%02d"%[row.get("match","")+"   •   " if row.get("match","") != "" else "",row.week,2025+row.season,(2026+row.season)%100],Rect2(96,934,1200,34),25,SOFT))
	a.desk.developed.connect(lead.queue_redraw.unbind(1))
	var back = a.button("Album",984,open.bind(a,"Album",index/12),94,300,64)
	if index > 0: a.button("Newer",984,look.bind(a,rows,index-1),1206,302,64)
	if index+1 < rows.size(): back = a.button("Older",984,look.bind(a,rows,index+1),1524,302,64)
	back.grab_focus()
