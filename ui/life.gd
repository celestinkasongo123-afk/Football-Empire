extends RefCounted
## Off the pitch: the feed, the player's standing, sponsors and the money.

const Style = preload("res://ui/style.gd")
const Life = preload("res://career/life.gd")
const Feed = preload("res://career/feed.gd")
const TABS = ["Feed","Standing","Your club","Sponsors","Money","Suits"]
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const GOLD = Style.GOLD
const INK = {"fans":"people","mates":"shirt","press":"talk"}
static var LIME: Color:
	get: return Style.LIME

func open(a, tab := "Feed", page := 0) -> void:
	var c = a.career
	if not Life.active(c):
		a.hub()
		return
	var life: Dictionary = Life.of(c)
	a.clear("life")
	a.desk.hurry()
	depth = []
	scroll = null
	a.home.base(a,true)
	var strip = a.home.nav(a,TABS.map(func(t): return [t.to_upper(),226,open.bind(a,t)]),tab.to_upper())
	a.home.footer(a,"",false,a.home.SUBTABS,1022)
	a.first = strip[TABS.find(tab)]
	match tab:
		"Feed": _feed(a,c,life,page)
		"Standing": _standing(a,c,life)
		"Your club": a.legend_ui.paint(a,c)
		"Sponsors": _sponsors(a,c,life)
		"Money": _money(a,c,life)
		"Suits": a.tailor_ui.paint(a,c)
	a.button("Career hub",930,a.hub,94,330,72)
	a.first.grab_focus()

## The player on the left, with the number of followers.
func _figure(a, c, life: Dictionary) -> void:
	var p: Dictionary = c.squad()[9]
	a.stand(a.club_kit(),94,214,430,698,.11,p)
	a.paint(94,214,430,698,func(s):
		Style.fade(s,Rect2(2,500,426,196),Style.blue("04102a00"),Style.blue("04102af0"),true)
		Style.text(s,Life.short(life.followers),Rect2(26,20,380,76),76,LIME,true)
		Style.text(s,"FOLLOWERS",Rect2(29,92,300,30),23,SOFT)
		if Life.captain(c):
			Style.slab(s,Rect2(26,548,150,38),GOLD,null,0,38*Style.SLANT)
			Style.text(s,"CAPTAIN",Rect2(26,548,150,38),25,Style.NAVY,true,Style.CENTRE)
		Style.text(s,p.name.to_upper(),Rect2(26,592,380,50),42,WHITE,true)
		Style.text(s,Life.NATURE[Life.nature(life)][0],Rect2(28,642,380,34),26,SOFT))

# ---- the feed ----

const WIDE := 820.0
var scroll: Control		# all posts, moved behind a window
var window: Control
var cards := []
var target := 0.0
var picked := 0		# the picture that goes with your own post
var depth := []		# the post that is open

## The scenes a picture of a post is made of, and the graphic on top of it.
static func picture(a, post: Dictionary) -> Dictionary:
	var c = a.career
	var pic: Dictionary = post.get("pic",{})
	if pic.is_empty(): return {}
	var Pictures = a.news_ui.Pictures
	var star: Dictionary = c.squad()[9]
	var seed_id := hash([post.text,post.season,post.week])
	if pic.has("f"):
		var path: String = a.Album.path(c,pic.f)
		if FileAccess.file_exists(path) or a.desk.cache.has("file:"+path): return Pictures.from_file(c,pic.f)
	var facts := {"c":pic.get("c",c.club),"p":star.name,"who":star.id}
	match pic.k:
		"score","next":
			facts = {"c":pic.c,"o":pic.o}
			return Pictures.scene(a,"ground" if pic.k == "next" or hash(post.text)%3 == 0 else ["fans_flags","fans_scarves","fans_joy","spot"][absi(seed_id)%4] if int(str(pic.s).get_slice("–",0)) >= int(str(pic.s).get_slice("–",1)) else "wet",facts,seed_id)
		"star": return Pictures.scene(a,"night half fold",facts,seed_id)
		"brand": return Pictures.scene(a,["wall half thumb","office half sign","train half smile"][absi(seed_id)%3],facts,seed_id)
		"stat": return Pictures.scene(a,"goal full strike",facts,seed_id)
		"table": return Pictures.scene(a,"ground",{"c":c.club},seed_id)
	if post.by == "fan" and "selfie" in str(pic.get("s","")): facts = {"c":c.club,"fan":post.name}
	elif post.by == "rival": facts = {"c":str(c.squad()[9].life.get("last",{}).get("opponent",c.club))}
	return Pictures.scene(a,pic.get("s","* half fists"),facts,seed_id)

## What clubs and papers put on top: scores, tables, numbers.
static func graphic(a, s: CanvasItem, post: Dictionary, area: Rect2) -> void:
	var pic: Dictionary = post.get("pic",{})
	if pic.get("k","") not in ["score","next","star","stat","table","brand"]: return
	var c = a.career
	var Pictures = a.news_ui.Pictures
	var k := area.size.x/720.0
	var x := area.position.x
	var y := area.position.y
	var at := func(l: float, t: float, w: float, h: float) -> Rect2: return Rect2(x+l*k,y+t*k,w*k,h*k)
	var px := func(v: float) -> int: return maxi(8,roundi(v*k))
	var tones: Dictionary = Pictures.colours(a,pic.get("c",c.club))
	var tone: Color = tones.one
	var ink: Color = WHITE if tone.get_luminance() < .5 else Style.NAVY
	match pic.k:
		"score","next":
			var theirs: Dictionary = Pictures.colours(a,pic.o)
			s.draw_rect(area,Color(0,0,0,.34))
			Style.slab(s,at.call(0,96,350,214),Color(tone,.93),Color(tone.darkened(.35),.96),0,60*k)
			Style.slab(s,at.call(370,96,350,214),Color(theirs.one,.93),Color(theirs.one.darkened(.35),.96),0,60*k)
			for side in 2:
				var mine: Dictionary = [tones,theirs][side]
				if mine.has("crest"): a.home.paint_crest(s,mine.crest,at.call(92 if side == 0 else 484,112,142,150))
				Style.text(s,club_name(pic.c if side == 0 else pic.o),at.call(44 if side == 0 else 420,264,264,40),px.call(30),WHITE if mine.one.get_luminance() < .5 else Style.NAVY,true,Style.CENTRE)
			Style.slab(s,at.call(262,138,196,124),Style.blue("061735"),Style.blue("0d2a57"),0,34*k)
			Style.text(s,pic.s if pic.k == "score" else "v",at.call(262,138,196,124),px.call(92),WHITE,true,Style.CENTRE)
			Style.text(s,"FULL TIME" if pic.k == "score" else "NEXT MATCH",at.call(0,30,720,58),px.call(54),WHITE,true,Style.CENTRE)
			Style.text(s,(pic.get("t","") if pic.get("t","") != "" else "ROUND %d"%post.week if pic.k == "score" else "ROUND %d"%pic.w).to_upper(),at.call(0,326,720,40),px.call(32),Style.LIME,true,Style.CENTRE)
		"brand":
			Style.fade(s,Rect2(area.position,Vector2(area.size.x*.56,area.size.y)),Color("0b0d14f4"),Color("0b0d1400"))
			Style.text(s,"NEW TEAM",at.call(34,40,320,52),px.call(50),WHITE,true)
			Style.text(s,pic.b.to_upper(),at.call(34,250,330,64),px.call(60),GOLD,true)
			Style.text(s,"x  "+c.squad()[9].name.to_upper(),at.call(34,312,400,44),px.call(36),WHITE,true)
		"star":
			Style.fade(s,Rect2(area.position,Vector2(area.size.x*.62,area.size.y)),Color(tone.darkened(.25),.96),Color(tone,0))
			Style.text(s,"PLAYER OF",at.call(34,44,330,56),px.call(56),ink,true)
			Style.text(s,"THE MATCH",at.call(34,98,330,56),px.call(56),ink,true)
			Style.text(s,pic.r,at.call(34,162,260,130),px.call(128),Style.GOLD if tone.get_luminance() < .6 else Style.NAVY,true)
			Style.text(s,"%s saves   •   %s"%[pic.v,"clean sheet" if pic.z else "%s conceded"%pic.n] if pic.has("v") else "%s goals   •   %s assists"%[pic.g,pic.a],at.call(36,290,330,34),px.call(27),ink)
			Style.text(s,c.squad()[9].name.to_upper(),at.call(34,326,420,48),px.call(42),ink,true)
		"stat":
			Style.fade(s,Rect2(area.position,Vector2(area.size.x*.66,area.size.y)),Style.blue("061735f4"),Style.blue("06173500"))
			var row := 0
			for fact in ([[pic.z,"CLEAN SHEETS"],[pic.v,"SAVES"],[pic.r,"LAST RATING"]] if pic.has("v") else [[pic.g,"GOALS THIS SEASON"],[pic.a,"ASSISTS"],[pic.r,"LAST RATING"]]):
				Style.text(s,fact[0],at.call(34,34+row*104,170,96),px.call(92),Style.LIME if row == 0 else WHITE,true)
				Style.text(s,fact[1],at.call(196,58+row*104,260,46),px.call(28),SOFT,true)
				row += 1
			Style.text(s,c.squad()[9].name.to_upper(),at.call(34,344,420,40),px.call(34),Style.GOLD,true)
		"table":
			s.draw_rect(area,Color(0,0,0,.45))
			Style.slab(s,at.call(60,26,600,352),Style.blue("0d2a57f0"),Style.blue("071a3af6"),22*k)
			Style.text(s,a.brand.get("title","LEAGUE TABLE"),at.call(88,40,420,42),px.call(32),WHITE,true)
			Style.text(s,"PTS",at.call(560,40,70,42),px.call(24),SOFT,false,Style.RIGHT)
			var n := 0
			for row in pic.rows:
				var own: bool = row[1] == c.club
				if own: s.draw_rect(at.call(74,88+n*56,572,54),Color(Style.LIME,.22))
				Style.text(s,row[0],at.call(88,88+n*56,44,54),px.call(30),SOFT,true)
				var id: int = a.Newsroom.locate(c,row[1])
				if id >= 0: a.home.paint_crest(s,id,at.call(138,94+n*56,42,43))
				Style.text(s,row[1],at.call(196,88+n*56,350,54),px.call(28),Style.LIME if own else WHITE)
				Style.text(s,row[2],at.call(560,88+n*56,70,54),px.call(32),WHITE,true,Style.RIGHT)
				n += 1

static func club_name(name: String) -> String:
	for part in [" FC"," CF"," AFC","FC ","AFC "," SC"]: name = name.trim_suffix(part).trim_prefix(part)
	return name.to_upper()

## Face, badge or letter of whoever wrote it.
static func avatar(a, s: CanvasItem, post: Dictionary, area: Rect2) -> void:
	var c = a.career
	var kit: Dictionary = a.club_kit()
	var middle := area.get_center()
	var r := area.size.x*.5
	match post.by:
		"you":
			s.draw_circle(middle,r,Style.vivid(kit.shirt).darkened(.35),true,-1,true)
			a.Face.paint(s,area,a.faces,c.squad()[9],kit)
		"club": a.home.paint_crest(s,c.kit_id(c.club_id),area.grow(-2))
		"fan","rival":
			var strip := {"shirt":kit.shirt,"trim":kit.trim} if post.by == "fan" else {"shirt":Color("46506a"),"trim":Color("9aa6c0")}
			s.draw_circle(middle,r,strip.shirt.darkened(.45).lerp(Color("2c3c63"),.4),true,-1,true)
			a.Face.paint(s,area,a.faces,Feed.person(post.name),strip.merged({"shorts":Color("22283a"),"socks":Color("22283a"),"pattern":"plain","plain":true}))
		_:
			var hue: Color = GOLD if post.by == "press" else Color("8fb4ff")
			s.draw_circle(middle,r,hue.darkened(.05),true,-1,true)
			Style.text(s,post.name.trim_prefix("The ").trim_prefix("@").left(1).to_upper(),area,roundi(r*1.15),Style.NAVY,true,Style.CENTRE)

static func stamp(c, post: Dictionary) -> String:
	var ago: int = (c.season-post.season)*c.rounds()+mini(c.week,c.rounds())-post.week
	return "now" if ago <= 0 else "1 round ago" if ago == 1 else "%d rounds ago"%ago if ago < 12 else "season %d–%02d"%[2025+post.season,(2026+post.season)%100]

func _feed(a, c, life: Dictionary, _page: int) -> void:
	_sidebar(a,c,life)
	life.fresh = 0
	var posts: Array = life.posts
	window = Control.new()
	window.clip_contents = true
	a.put(window,542,206,WIDE,714)
	scroll = Control.new()
	scroll.size = Vector2(WIDE,100)
	window.add_child(scroll)
	cards = []
	target = 0.0
	if posts.is_empty():
		a.panel(542,214,820,698,"Feed")
		a.home.type(a,"Nobody has written anything yet. That changes with your next match.",570,540,28,764,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
	var y := 8.0
	for n in posts.size():
		var post: Dictionary = posts[n]
		var has: bool = not post.get("pic",{}).is_empty()
		var words: float = Style.UI.get_multiline_string_size(post.text,Style.LEFT,WIDE-150,28,-1).y
		var high := 62.0+words+(WIDE-150)*.55*float(has)+(22 if has else 8)+46
		var b = _post(a,c,post,high)
		b.reparent(scroll)
		b.position = Vector2(8,y)
		b.size = Vector2(WIDE-16,high)
		cards.append(b)
		y += high+14
	scroll.size.y = y
	if cards.size() and picked >= 0: a.first = cards[0]
	_composer(a,c,life)

## One post as it stands in the feed. Its picture is only made when it is near.
func _post(a, c, post: Dictionary, high: float):
	var b = a.button(post.text,0,_open_post.bind(a,post),0,WIDE-16,high)
	b.bare = true
	b.accessibility_name = "%s: %s"%[post.name,post.text]
	var mine: bool = post.by == "you"
	var spec := {}
	b.content = func(s,_ink,active):
		var whole := Rect2(0,0,WIDE-16,high)
		Style.rounded(s,whole,Style.blue("12356ff0") if active else Color(LIME,.14) if mine else Style.blue("0c2650f0"),16,LIME if active else Color(Style.LINE,.22),3 if active else 1)
		avatar(a,s,post,Rect2(18,14,64,64))
		var used := Style.text(s,post.name,Rect2(98,12,440,32),25,GOLD if post.by == "press" else LIME if post.by in ["you","club"] else WHITE)
		if post.by in ["you","club","press"]:
			s.draw_circle(Vector2(114+used,28),10,Color("4aa8ff"),true,-1,true)
			s.draw_polyline(PackedVector2Array([Vector2(109+used,28),Vector2(113+used,32),Vector2(119+used,24)]),Color.WHITE,2.4,true)
		Style.text(s,stamp(c,post),Rect2(WIDE-280,12,240,32),20,Style.MUTE,false,Style.RIGHT)
		var y := 44.0+Style.prose(s,post.text,Rect2(98,44,WIDE-150,300),28,WHITE,-1)+10
		if not post.get("pic",{}).is_empty():
			var area := Rect2(98,y,WIDE-150,(WIDE-150)*.55)
			# Only posts in or near the window ask for a picture.
			var top: float = b.position.y+scroll.position.y
			if top < 1300 and top+high > -500:
				if spec.is_empty(): spec.merge(picture(a,post))
				a.news_ui.Pictures.paint(a,s,spec,area,Vector2(.5,.40))
			else: s.draw_rect(area,Style.blue("0a1c3e"))
			graphic(a,s,post,area)
			s.draw_rect(area,Color(Style.LINE,.25),false,1.5)
			y += area.size.y+14
		_counts(s,post,Vector2(98,high-42))
	a.desk.developed.connect(b.queue_redraw.unbind(1))
	a.follow_faces(b)
	b.focus_entered.connect(func(): target = clampf(357.0-b.position.y-high*.5,minf(0,714.0-scroll.size.y),0))
	b.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
			target = clampf(target+(-190 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else 190),minf(0,714.0-scroll.size.y),0)
			b.accept_event())
	return b

static func _counts(s, post: Dictionary, at: Vector2) -> void:
	var liked: bool = post.get("liked",false)
	Style.icon(s,"loved" if liked else "love",at+Vector2(12,18),26,Color("ff4d6d") if liked else SOFT)
	Style.text(s,Life.short(post.likes),at_rect(at+Vector2(34,2),120),22,SOFT)
	Style.icon(s,"talk",at+Vector2(182,18),25,SOFT)
	Style.text(s,Life.short(maxi(2,post.likes/38)),at_rect(at+Vector2(204,2),120),22,SOFT)
	Style.icon(s,"share",at+Vector2(350,16),25,SOFT)
	Style.text(s,Life.short(maxi(1,post.likes/95)),at_rect(at+Vector2(372,2),120),22,SOFT)

static func at_rect(at: Vector2, wide: float) -> Rect2: return Rect2(at,Vector2(wide,32))

func tick(_a, dt: float) -> void:
	if not is_instance_valid(scroll) or not scroll.is_inside_tree(): return
	var before := scroll.position.y
	scroll.position.y = lerpf(before,target,1.0-exp(-14.0*dt)) if absf(target-before) > .5 else target
	# Cards that come into view now ask for their pictures.
	if int(before/160) != int(scroll.position.y/160): for b in cards: b.queue_redraw()

## You, your followers and what everybody talks about.
func _sidebar(a, c, life: Dictionary) -> void:
	var p: Dictionary = c.squad()[9]
	var kit: Dictionary = a.club_kit()
	var card = a.paint(94,214,430,316,func(s):
		Style.panel(s,Rect2(0,0,430,316))
		var tone := Style.vivid(kit.shirt)
		Style.fade(s,Rect2(2,2,426,150),Color(tone.darkened(.2),.85),Color(tone.darkened(.6),.6),true)
		s.draw_circle(Vector2(215,118),88,Style.blue("0d2a57"),true,-1,true)
		s.draw_circle(Vector2(215,118),82,tone.darkened(.30),true,-1,true)
		a.Face.paint(s,Rect2(133,36,164,164),a.faces,p,kit)
		Style.text(s,p.name,Rect2(20,206,390,38),32,WHITE,true,Style.CENTRE)
		Style.text(s,"@"+p.name.to_lower().replace(" ","."),Rect2(20,240,390,26),21,SOFT,false,Style.CENTRE)
		Style.text(s,Life.short(life.followers)+" followers",Rect2(20,268,390,36),29,LIME,true,Style.CENTRE))
	a.follow_faces(card)
	var list := Feed.trends(c)
	a.panel(94,546,430,366,"Trending")
	a.paint(94,606,430,300,func(s):
		for i in list.size():
			Style.text(s,i+1,Rect2(24,4+i*58,30,50),25,Style.MUTE,true)
			Style.text(s,list[i][0],Rect2(58,2+i*58,350,32),26,LIME if i == 0 else WHITE)
			Style.text(s,Life.short(int(list[i][1]))+" posts",Rect2(58,30+i*58,350,24),19,SOFT))

## Pictures you may post: the best of the last match and three of your own.
func choices(a) -> Array:
	var c = a.career
	var out := []
	for row in a.Album.list(c):
		if row.season*100+row.week < c.season*100+c.week-1 or out.size() >= 3: break
		if row.get("name","") == c.squad()[9].name and row.kind in ["joy","strike","dribble","duel","portrait","trophy","farewell"]: out.append({"k":"photo","f":row.file,"label":"Match photo"})
	for part in [["half_dressing self selfie","Selfie"],["train full dribble","Training"],["tunnel half fold","Tunnel"]]: out.append({"k":"scene","s":part[0],"label":part[1]})
	out.append({"label":"No picture"})
	return out

func _composer(a, c, life: Dictionary) -> void:
	a.panel(1380,214,446,698,"Your post","Once a round")
	if Feed.posted(c):
		var last: Array = life.posts.filter(func(post): return post.by == "you")
		a.paint(1380,274,446,600,func(s):
			Style.icon(s,"talk",Vector2(223,130),100,Color(LIME,.8))
			Style.prose(s,"Posted. People are reading it now.",Rect2(50,210,346,120),29,WHITE,3)
			if last.size(): Style.text(s,"%s likes so far"%Life.short(last[0].likes),Rect2(50,300,346,40),34,LIME,true))
		return
	var list := choices(a)
	picked = clampi(picked,0,list.size()-1)
	var pic: Dictionary = list[picked]
	var draft := {"text":"draft%d"%picked,"season":c.season,"week":c.week,"by":"you","name":c.squad()[9].name,"pic":pic if pic.has("k") else {}}
	var spec := picture(a,draft)
	var turn := func(way: int) -> void:
		picked = posmod(picked+way,list.size())
		open(a,"Feed")
		for item in a.canvas.get_children(): if item is Button and item.text.begins_with("Picture"): item.grab_focus()
	var view = a.button("Picture    /    "+pic.label,272,turn.bind(1),1396,414,228)
	view.nudge = turn
	view.sideways = true
	view.bare = true
	view.content = func(s,_ink,active):
		if spec.is_empty(): Style.slab(s,Rect2(0,0,414,228),Style.blue("0a1c3e"),Style.blue("081633"))
		else: a.news_ui.Pictures.paint(a,s,spec,Rect2(0,0,414,228))
		Style.fade(s,Rect2(0,168,414,60),Color("030b1f00"),Color("030b1fe0"),true)
		Style.text(s,pic.label,Rect2(60,186,294,34),25,WHITE,false,Style.CENTRE)
		view.stepper(28,386,203,LIME if active else WHITE,9)
		if active: for i in 3: Style.frame(s,Rect2(0,0,414,228).grow(1.0+i*2.5),Color(LIME,.45-.12*i),3)
	a.desk.developed.connect(view.queue_redraw.unbind(1))
	var drafts := Feed.drafts(c)
	for i in drafts.size():
		var d: Dictionary = drafts[i]
		var look: Array = {"calm":["heart","Thankful"],"bold":["star","Confident"],"sharp":["talk","Straight"],"tease":["whistle","Tease them"]}[d.tone]
		var high := 98 if drafts.size() == 4 else 132
		var b = a.button(d.text,508+i*(high+3),func():
			var chosen: Dictionary = pic.duplicate() if pic.has("k") else {}
			chosen.erase("label")
			Feed.post(c,i,chosen)
			open(a,"Feed"),1396,414,high)
		b.accessibility_name = "%s: %s"%[look[1],d.text]
		b.content = func(s,ink,active):
			Style.icon(s,look[0],Vector2(34,25),28,ink if active else LIME)
			Style.text(s,look[1].to_upper(),Rect2(58,8,300,32),22,ink if active else LIME,true)
			Style.prose(s,d.text,Rect2(20,38,380,high-40),24 if d.text.length() < 44 else 21,ink,3)

## One post with its picture as large as it gets, and what people say about it.
func _open_post(a, post: Dictionary) -> void:
	var c = a.career
	a.clear("life")
	a.desk.hurry()
	depth = [post]
	scroll = null
	a.home.base(a,true)
	var spec := picture(a,post)
	var rows := Feed.replies(c,post,6)
	var tall := 640.0
	var view = a.paint(94,130,1100,tall,func(s):
		if spec.is_empty():
			Style.panel(s,Rect2(0,0,1100,tall))
			Style.banner(s,"“%s”"%post.text,Rect2(90,120,920,380),84,WHITE,5,Style.CENTRE)
			return
		a.news_ui.Pictures.paint(a,s,spec,Rect2(0,0,1100,tall))
		graphic(a,s,post,Rect2(0,0,1100,tall))
		s.draw_rect(Rect2(0,0,1100,tall),Color(Style.LINE,.3),false,2))
	a.desk.developed.connect(view.queue_redraw.unbind(1))
	var head = a.paint(94,130+tall+16,1100,130,func(s):
		avatar(a,s,post,Rect2(0,6,92,92))
		Style.text(s,post.name,Rect2(112,0,600,36),28,GOLD if post.by == "press" else LIME)
		Style.text(s,stamp(c,post),Rect2(800,0,300,36),21,Style.MUTE,false,Style.RIGHT)
		Style.prose(s,post.text,Rect2(112,34,980,90),31 if post.text.length() < 70 else 27,WHITE,2))
	a.follow_faces(head)
	a.panel(1212,130,614,782,"Comments",Life.short(maxi(2,post.likes/38)))
	var talk = a.paint(1212,196,614,716,func(s):
		for i in rows.size():
			var row: Dictionary = rows[i]
			var y := 2.0+i*104
			avatar(a,s,{"by":"rival" if post.by == "rival" else "fan","name":row.name},Rect2(24,y+6,68,68))
			Style.text(s,row.name,Rect2(108,y+2,340,28),21,LIME)
			Style.prose(s,row.text,Rect2(108,y+28,420,60),25,WHITE,2)
			Style.icon(s,"love",Vector2(560,y+28),22,SOFT)
			Style.text(s,Life.short(row.likes),Rect2(524,y+42,72,28),19,SOFT,false,Style.CENTRE)
			s.draw_rect(Rect2(24,y+96,566,1),Color(Style.LINE,.18)))
	a.follow_faces(talk)
	var like = a.button("Like",930,func():
		post.liked = not post.get("liked",false)
		post.likes += 1 if post.liked else -1
		_open_post(a,post),94,300,72)
	like.content = func(s,ink,_active):
		Style.icon(s,"loved" if post.get("liked",false) else "love",Vector2(48,36),34,Color("ff4d6d") if post.get("liked",false) else ink)
		Style.text(s,Life.short(post.likes),Rect2(82,0,200,72),30,ink)
	var list: Array = c.squad()[9].life.posts
	var at := list.find(post)
	if at > 0: a.button("Newer",930,_open_post.bind(a,list[at-1]),1212,298,72)
	var next = null
	if at+1 < list.size():
		next = a.button("Older",930,_open_post.bind(a,list[at+1]),1528,298,72)
		next.strong = true
	a.button("Feed",930,open.bind(a,"Feed"),412,300,72)
	a.home.footer(a,"",false,[["A","Select"],["B","Feed"]],1022)
	(next if next else like).grab_focus()

func back(a) -> void:
	if depth.is_empty(): a.hub()
	else: open(a,"Feed")

# ---- standing ----

func _standing(a, c, life: Dictionary) -> void:
	_figure(a,c,life)
	for n in 3:
		var who: String = ["fans","mates","press"][n]
		var value: float = life[who]
		var y := 214+n*160
		a.paint(542,y,760,150,func(s):
			Style.panel(s,Rect2(0,0,760,150))
			Style.icon(s,INK[who],Vector2(66,75),68,LIME)
			Style.text(s,Life.WHO[who].to_upper(),Rect2(128,12,300,30),24,SOFT)
			Style.text(s,Life.label(who,value),Rect2(126,36,420,56),44,WHITE,true)
			Style.text(s,roundi(value),Rect2(600,16,130,80),68,Style.grade(48+value*.42),true,Style.RIGHT)
			Style.meter(s,Rect2(128,100,602,13),value/100.0,Style.grade(48+value*.42))
			Style.text(s,_effect(c,who,value),Rect2(128,116,602,30),21,SOFT))
	var kind: String = Life.nature(life)
	a.paint(542,694,760,218,func(s):
		Style.panel(s,Rect2(0,0,760,218),"Personality","%d answers"%(life.calm+life.bold+life.sharp))
		Style.text(s,Life.NATURE[kind][0].to_upper(),Rect2(28,58,700,52),42,GOLD if kind!="" else SOFT,true)
		Style.prose(s,Life.NATURE[kind][1],Rect2(29,108,700,56),24,WHITE,2)
		var sum: float = maxf(1,life.calm+life.bold+life.sharp)
		var x := 28.0
		for i in 3:
			var part: float = life[Life.TONES[i]]/sum*700
			if part<1: continue
			s.draw_rect(Rect2(x,170,part-3,12),[Color("67c4ff"),GOLD,Style.CORAL][i])
			x += part
		x = 28
		for i in 3: x += Style.text(s,"%s %d"%[["Calm","Confident","Straight"][i],life[Life.TONES[i]]],Rect2(x,184,220,28),20,[Color("67c4ff"),GOLD,Style.CORAL][i])+30)
	a.panel(1320,214,506,470,"What moved it")
	a.paint(1320,274,506,404,func(s):
		if life.log.is_empty(): Style.prose(s,"Matches, interviews and posts will show up here.",Rect2(28,20,450,100),26,SOFT,3)
		for n in mini(6,life.log.size()):
			var row: Dictionary = life.log[n]
			var y := n*66
			if n%2==0: s.draw_rect(Rect2(14,y,478,62),Color("ffffff0c"))
			Style.text(s,row.why,Rect2(24,y+4,458,28),22,WHITE)
			var x := 24.0
			for who in ["fans","mates","press","trust"]:
				var by: float = row.by.get(who,0.0)
				if absf(by)<.25: continue
				x += Style.text(s,"%s %s"%[{"fans":"Supporters","mates":"Team","press":"Media","trust":"Manager"}[who],"▲" if by>0 else "▼"],Rect2(x,y+32,200,26),20,Color("5ce08a") if by>0 else Style.CORAL)+16)
	var led: bool = Life.captain(c)
	a.paint(1320,694,506,218,func(s):
		Style.panel(s,Rect2(0,0,506,218),"Captain")
		if led: Style.prose(s,"You lead %s out. Keep the trust of the manager and the team."%c.club,Rect2(28,62,450,120),27,WHITE,3)
		else:
			var apps: int = c.legacy.get("lifetime",{}).get(c.squad()[9].id,{}).get("apps",0)
			for i in 3:
				var need: Array = [["Manager's trust",c.trust,80],["Team mates",roundi(life.mates),68],["League matches",apps,20]][i]
				var ok: bool = need[1]>=need[2]
				Style.check(s,Vector2(46,82+i*46),ok,14)
				Style.text(s,need[0],Rect2(80,62+i*46,250,40),26,WHITE if ok else SOFT)
				Style.text(s,"%d / %d"%[need[1],need[2]],Rect2(330,62+i*46,148,40),30,LIME if ok else WHITE,true,Style.RIGHT))

func _effect(c, who: String, value: float) -> String:
	match who:
		"fans": return "A banner with your name hangs at home." if value>=75 else "Contract offers are %+d%% because of the media and them."%roundi((Life.market(c)-1)*100) if absf(Life.market(c)-1)>=.01 else "From 75 a banner with your name hangs at home."
		"mates": return "They look for you more often on the pitch." if value>=58 else "They look for you less often on the pitch." if value<42 else "They pass to you when you are free."
	return "Big brands and reporters follow every step." if value>=65 else "More attention brings better sponsors."

# ---- sponsors ----

func _sponsors(a, c, life: Dictionary) -> void:
	a.panel(94,214,1040,698,"Your partners","%d of %d"%[life.deals.size(),Life.MOST])
	if life.deals.is_empty():
		a.paint(94,274,1040,600,func(s):
			Style.icon(s,"star",Vector2(520,190),130,Color(GOLD,.5))
			Style.text(s,"NO PARTNERS YET",Rect2(40,290,960,60),50,WHITE,true,Style.CENTRE)
			Style.prose(s,"Brands watch who gets talked about. Boots come first, from 3,000 followers.",Rect2(170,356,700,90),28,SOFT,2))
	for n in life.deals.size():
		var d: Dictionary = life.deals[n]
		a.paint(112,280+n*208,1004,196,func(s):
			Style.slab(s,Rect2(0,0,1004,196),Color("ffffff14"),Color("ffffff07"),24)
			Style.text(s,d.brand.to_upper(),Rect2(306,16,440,50),42,WHITE,true)
			Style.text(s,"%s   •   %d round%s left"%[d.kind,d.left,"" if d.left==1 else "s"],Rect2(308,64,440,32),25,SOFT)
			Style.text(s,"%d of %d %s"%[mini(d.done,d.goal),d.goal,"clean sheets" if c.Keeper.mine(c) else "goals and assists"],Rect2(308,104,440,32),25,LIME if d.get("hit",false) else WHITE)
			Style.meter(s,Rect2(308,144,420,14),float(d.done)/d.goal,LIME)
			Style.text(s,"£"+Life._money(d.pay),Rect2(740,18,236,56),46,GOLD,true,Style.RIGHT)
			Style.text(s,"a round",Rect2(740,70,236,28),22,SOFT,false,Style.RIGHT)
			Style.text(s,("Bonus paid: £" if d.get("hit",false) else "Bonus: £")+Life._money(d.bonus),Rect2(720,130,256,32),24,LIME if d.get("hit",false) else SOFT,false,Style.RIGHT))
		_mark(a,d.brand,138,304+n*208)
	a.panel(1152,214,674,698,"Offers","They wait a few rounds")
	if life.offers.is_empty():
		var next := Life.DEALS.filter(func(row): return row["from"]>life.followers)
		a.home.type(a,"No offers at the moment."+(" %s brands ask from %s followers."%[next[0].kind,Life.short(next[0]["from"])] if next.size() else ""),1180,500,27,618,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
	for n in life.offers.size():
		var o: Dictionary = life.offers[n]
		var y: int = 280+n*208
		a.paint(1168,y,642,196,func(s):
			Style.slab(s,Rect2(0,0,642,196),Color("ffffff14"),Color("ffffff07"),24)
			Style.icon(s,o.icon,Vector2(52,50),52,GOLD)
			Style.text(s,o.brand.to_upper(),Rect2(94,12,330,46),36,WHITE,true)
			Style.text(s,"%s   •   %d rounds"%[o.kind,o.rounds],Rect2(96,56,330,30),23,SOFT)
			Style.text(s,"£"+Life._money(o.pay),Rect2(420,14,200,46),38,GOLD,true,Style.RIGHT)
			Style.text(s,"a round",Rect2(420,58,200,28),21,SOFT,false,Style.RIGHT)
			Style.text(s,"£%s more for %d %s"%[Life._money(o.bonus),o.goal,"clean sheets" if c.Keeper.mine(c) else "goals and assists"],Rect2(28,92,590,30),23,WHITE))
		var yes = a.button("Sign",y+130,func():
			Life.sign_deal(c,n)
			open(a,"Sponsors"),1188,300,54)
		yes.strong = true
		yes.disabled = life.deals.size()>=Life.MOST
		a.button("No, thank you",y+130,func():
			Life.decline(c,n)
			open(a,"Sponsors"),1500,290,54)
		if n==0 and not yes.disabled: a.first = yes

## The logo of a brand, as it is printed on shirts.
func _mark(a, name: String, x: float, y: float) -> void:
	a.paint(x,y,250,148,func(s): Style.rounded(s,Rect2(0,0,250,148),Style.blue("050b1c"),12,Color("ffffff30"),2))
	var Kits = a.Kits
	a.launch.app = a
	var maker: int = Kits.makers().find_custom(func(m): return m.id==name.to_lower())
	if maker>=0:
		a.launch._logo(maker,x+80,y+10,90,90,true)
		a.paint(x,y+98,250,40,func(s): Style.text(s,name.to_upper(),Rect2(0,0,250,40),30,WHITE,true,Style.CENTRE))
		return
	for i in 200:
		if Kits.brand(i).name==name:
			a.launch._logo(i,x+20,y+20,210,108)
			return

# ---- money ----

func _money(a, c, life: Dictionary) -> void:
	a.paint(94,214,1732,96,func(s):
		Style.panel(s,Rect2(0,0,1732,96))
		Style.icon(s,"chart",Vector2(56,48),52,GOLD)
		Style.text(s,"£"+Life._money(c.earnings),Rect2(100,10,560,76),62,GOLD,true)
		var pay: int = life.deals.reduce(func(sum,d): return sum+d.pay,0)
		Style.text(s,"Wage  £%s a week"%Life._money(c.wage),Rect2(900,14,400,34),26,WHITE)
		Style.text(s,"Partners  £%s a round"%Life._money(pay),Rect2(900,48,400,34),26,WHITE)
		Style.text(s,"What you buy stays with you and has an effect.",Rect2(1290,30,414,36),24,SOFT,false,Style.RIGHT))
	for i in Life.SHOP.size():
		var item: Dictionary = Life.SHOP[i]
		var owned: bool = life.owned.has(item.id)
		var rich: bool = c.earnings>=item.price
		var b = a.button(item.name,322+(i/3)*198,func():
			if Life.buy(c,item.id): open(a,"Money"),94+(i%3)*582,568,188)
		b.accessibility_name = "%s, %s. %s"%[item.name,"yours" if owned else "£"+Life._money(item.price),item.does]
		b.disabled = not owned and not rich
		b.chosen = owned
		b.content = func(s,ink,active):
			var quiet: Color = ink if active else SOFT
			Style.icon(s,item.icon,Vector2(68,72),76,ink if active else LIME if owned or rich else Style.MUTE)
			Style.text(s,item.name.to_upper(),Rect2(130,16,416,44),32,ink if active or owned or rich else Style.MUTE,true)
			Style.prose(s,item.does,Rect2(131,60,410,66),24,quiet,2)
			if owned:
				Style.check(s,Vector2(147,152),true,13)
				Style.text(s,"Yours since %d–%02d"%[2025+life.owned[item.id],(2026+life.owned[item.id])%100],Rect2(172,134,370,36),25,ink if active else LIME)
			else: Style.text(s,"£"+Life._money(item.price),Rect2(131,132,410,40),32,ink if active else GOLD if rich else Style.MUTE,true)
		if a.first.disabled if a.first is Button else false: a.first = b
