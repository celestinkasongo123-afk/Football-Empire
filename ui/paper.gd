extends RefCounted
## The morning after a great match: newspapers on the table, with the picture of
## the night on the front page.

const Style = preload("res://ui/style.gd")
const Pictures = preload("res://ui/pictures.gd")
const Newsroom = preload("res://career/newsroom.gd")
const Feed = preload("res://career/feed.gd")
const INK := Color("17181c")
const GREY := Color("4c4d52")
const SHEET := Color("efe9dc")
var clock := 0.0
var sheets := []
var way_on: Callable

func open(a, item: Dictionary, then: Callable) -> void:
	var c = a.career
	a.clear("paper")
	a.desk.hurry()
	way_on = then
	clock = 0.0
	var art := Newsroom.article(c,item)
	var views: Array = Pictures.of(a,item,3)
	a.paint(0,0,1920,1080,func(s):
		# A dark table under one lamp.
		Style.fade(s,Rect2(0,0,1920,1080),Color("3a2618"),Color("1c110a"),true)
		for i in 9:
			s.draw_rect(Rect2(0,i*128,1920,2),Color("0000004a"))
			s.draw_rect(Rect2(0,i*128+2,1920,1),Color("ffffff0a"))
			for k in 5: s.draw_rect(Rect2((i*311+k*427)%1920,i*128+18+k*21,220+k*60,1),Color("00000022"))
		for ring in 9: s.draw_circle(Vector2(960,420),980-ring*90,Color(1,.86,.62,.016),true,-1,true))
	sheets = []
	# The second paper lies underneath and tells it in its own way.
	var others: Array = Feed.MEDIA.filter(func(m): return m != art.outlet)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([item.text,"paper"])
	var second: String = others[rng.randi()%others.size()]
	for part in [[second,2,.085,Vector2(1310,150),art.title.to_upper()],[art.outlet,0,-.030,Vector2(480,70),Newsroom.shouted(item,art.facts)]]:
		var spec: Dictionary = views[mini(part[1],views.size()-1)]
		var sheet = a.paint(part[3].x,part[3].y,900,1240,_front.bind(a,c,item,art,part[0],part[4],spec,part[1] == 0))
		sheet.pivot_offset = Vector2(450,560)
		sheets.append([sheet,part[2],part[3]])
		a.desk.developed.connect(sheet.queue_redraw.unbind(1))
	a.paint(0,860,1920,220,func(s): Style.fade(s,Rect2(0,0,1920,220),Color("0a060300"),Color("0a0603f4"),true))
	var go = a.button("Continue",956,finish.bind(a),94,360,76)
	go.strong = true
	a.home.footer(a,"",false,[["A","Continue"]],1038)
	a.first = go
	go.grab_focus()
	tick(a,0.0)

func finish(_a) -> void: way_on.call()

func tick(_a, dt: float) -> void:
	clock += dt
	for i in sheets.size():
		var row: Array = sheets[i]
		if not is_instance_valid(row[0]): return
		var t := clampf((clock-i*.28)/.55,0,1)
		if OS.has_environment("FE_TEST") and dt == 0.0: t = 1.0
		var ease := 1-pow(1-t,3)
		row[0].position = row[2]+Vector2(0,1100*(1-ease))
		row[0].rotation = row[1]+.5*(1-ease)

func _front(s, a, c, item: Dictionary, art: Dictionary, outlet: String, shout: String, spec: Dictionary, main: bool) -> void:
	for i in 5: s.draw_rect(Rect2(-8+i*2,-4+i*3,916-i*4,1246-i*3),Color(0,0,0,.10))
	Style.fade(s,Rect2(0,0,900,1240),SHEET.lightened(.25),SHEET.darkened(.05),true)
	Style.fade(s,Rect2(0,0,26,1240),Color(0,0,0,.10),Color(0,0,0,0))
	var hot := Color("b3151d") if main else Color("123c74")
	if main:
		s.draw_rect(Rect2(28,26,844,104),hot)
		Style.text(s,outlet.to_upper(),Rect2(40,28,820,96),88,Color("fbf7ec"),true,Style.CENTRE)
	else:
		Style.text(s,outlet.to_upper(),Rect2(30,26,840,96),84,hot,true,Style.CENTRE)
		s.draw_rect(Rect2(28,122,844,4),hot)
	Style.text(s,"%s"%(c.match_date(clampi(item.week,1,c.rounds())) if item.get("day",0) == 0 else preload("res://career/nations.gd").date(item.season-1,item.day)),Rect2(32,136,300,26),20,GREY)
	Style.text(s,"SPORT",Rect2(300,136,300,26),20,GREY,false,Style.CENTRE)
	Style.text(s,"No. %d"%(4000+item.season*365+item.week*7),Rect2(568,136,300,26),20,GREY,false,Style.RIGHT)
	s.draw_rect(Rect2(28,166,844,2),INK)
	var high := Style.banner(s,shout,Rect2(28,174,844,190 if main else 230),172 if main else 92,INK,1 if main and shout.length() < 16 else 3,Style.CENTRE)
	var y := 174+high+(2 if main else 10)
	var tall := 470.0
	Pictures.paint(a,s,spec,Rect2(28,y,844,tall))
	s.draw_rect(Rect2(28,y,844,tall),Color(INK,.5),false,1.5)
	# A corner note over the picture.
	if main and art.facts.has("s"):
		s.draw_circle(Vector2(782,y+84),70,Color("ffd21f"),true,-1,true)
		Style.text(s,art.facts.s,Rect2(712,y+40,140,88),62,INK,true,Style.CENTRE)
	y += tall+8
	Style.banner(s,art.title,Rect2(28,y,844,64),46,INK,1)
	y += 60
	var body: String = art.lead+" "+" ".join(art.body.filter(func(line): return "•" not in line))+" "+"The whole story, every picture and all the ratings are inside. Our reporter %s was there from the first minute to the last."%art.writer
	var words := body.split(" ")
	for col in 3:
		var part := " ".join(words.slice(words.size()*col/3,words.size()*(col+1)/3))
		s.draw_multiline_string(Style.UI,Vector2(28+col*288,y+22),part,Style.LEFT,268,21,14,Color("2b2c31"))
		if col > 0: s.draw_rect(Rect2(20+col*288,y+4,1,320),Color(INK,.3))
	# The fold.
	Style.fade(s,Rect2(0,596,900,14),Color(0,0,0,0),Color(0,0,0,.07),true)
	Style.fade(s,Rect2(0,610,900,18),Color(1,1,1,.16),Color(1,1,1,0),true)
