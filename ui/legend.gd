extends RefCounted
## What the player means to the club: the standing, what it brings, the song, and all the clubs
## of the career. A tab of the life page.

const Style = preload("res://ui/style.gd")
const Legend = preload("res://career/legend.gd")
static var LIME: Color:
	get: return Style.LIME
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const GOLD = Style.GOLD
const ICONS := ["person","people","heart","star","trophy"]

func paint(a, c) -> void:
	# A career from before this page collects what it has earned.
	Legend.rise(c)
	var book := Legend.house(c)
	var now := Legend.level(c)
	var sum := Legend.points(c,c.club)
	var last: bool = now == Legend.STEPS.size()-1
	var from: int = Legend.STEPS[now]
	var to: int = Legend.STEPS[-1] if last else Legend.STEPS[now+1]
	var won := Legend.trophies(c,c.club)
	var crest: int = a.home.index_of(a,c.club_id)
	var goalie: bool = c.Keeper.mine(c)
	a.panel(94,214,1080,300,c.club)
	a.paint(94,274,1080,236,func(s):
		a.home.paint_crest(s,crest,Rect2(28,6,176,190))
		Style.text(s,Legend.NAMES[now].to_upper(),Rect2(232,0,820,80),76,LIME,true)
		Style.meter(s,Rect2(234,88,816,20),1.0 if last else float(sum-from)/(to-from))
		Style.text(s,"There is nothing above this. %d points"%sum if last else "%d of %d points.  Next: %s"%[sum,to,Legend.NAMES[now+1].to_lower()],Rect2(234,114,816,34),25,SOFT)
		var facts := [["Matches",book.apps],["Clean sheets" if goalie else "Goals",book.clean if goalie else book.goals],["Assists",book.assists],["Seasons",book.years.size()],["Titles, cups",won[0]+won[1]]]
		for i in 5:
			Style.text(s,facts[i][1],Rect2(234+i*166,150,150,46),42,WHITE,true)
			Style.text(s,facts[i][0],Rect2(235+i*166,194,160,28),22,SOFT))
	a.panel(94,526,1080,386,"The way to the top","Matches, goals, assists, years and trophies count")
	a.paint(94,586,1080,322,func(s):
		for i in range(1,5):
			var y := 4+(i-1)*78
			var done: bool = i <= now
			if i%2: s.draw_rect(Rect2(14,y,1052,76),Color("ffffff0c"))
			Style.icon(s,ICONS[i],Vector2(58,y+38),46,GOLD if done else Color(SOFT,.6))
			Style.text(s,Legend.NAMES[i].to_upper(),Rect2(106,y+6,420,38),32,WHITE if done else SOFT,true)
			Style.text(s,"%s.  +%d ability point%s"%[Legend.GIFTS[i][0],Legend.GIFTS[i][1],"" if Legend.GIFTS[i][1] == 1 else "s"],Rect2(107,y+42,760,30),23,SOFT)
			Style.text(s,"Reached" if done else "%d points"%Legend.STEPS[i],Rect2(820,y,226,76),28,GOLD if done else SOFT,true,Style.RIGHT))
	_song(a,c,now,int(book.get("song",0)))
	_houses(a,c)

func _song(a, c, now: int, mine: int) -> void:
	a.panel(1192,214,634,342,"Your song","Sung when you score at home" if not c.Keeper.mine(c) else "Sung for a late save while it is still nil")
	if now < 2:
		a.paint(1192,274,634,270,func(s):
			Style.icon(s,"heart",Vector2(317,80),80,Color(SOFT,.55))
			Style.prose(s,"Fan favourites get a song of their own.",Rect2(60,150,514,80),29,SOFT,2))
		return
	for i in Legend.SONGS.size():
		var b = a.home.tile(a,1208,276+i*67,602,62,_choose.bind(a,i))
		b.accessibility_name = Legend.verse(c,i)
		b.content = func(s,ink,active):
			s.draw_circle(Vector2(30,31),11,ink if active else LIME,i == mine,-1 if i == mine else 2,true)
			Style.text(s,Legend.verse(c,i),Rect2(56,0,538,62),23,ink)
		if i == mine: a.first = b

func _choose(a, i: int) -> void:
	Legend.sing(a.career,i)
	a.life_ui.open(a,"Your club")

func _houses(a, c) -> void:
	var list := Legend.list(c)
	a.panel(1192,568,634,344,"Your clubs","%d"%list.size())
	a.paint(1192,628,634,280,func(s):
		if list.is_empty():
			Style.prose(s,"The book opens with your first match for the club.",Rect2(28,10,578,80),27,SOFT,2)
			return
		for i in mini(4,list.size()):
			var row: Dictionary = list[i]
			var y := 2+i*69
			if i%2 == 0: s.draw_rect(Rect2(14,y,606,67),Color("ffffff0c"))
			var at: int = a.Newsroom.locate(c,row.club)
			if at >= 0: a.home.paint_crest(s,at,Rect2(26,y+8,50,50))
			Style.text(s,row.club,Rect2(92,y+2,350,36),27,WHITE)
			Style.text(s,"%d matches   •   %d G   •   %d A"%[row.book.apps,row.book.goals,row.book.assists] if not c.Keeper.mine(c) else "%d matches   •   %d clean sheets"%[row.book.apps,row.book.clean],Rect2(92,y+36,360,28),21,SOFT)
			Style.text(s,Legend.NAMES[row.level],Rect2(420,y,188,67),24,GOLD if row.level >= 2 else SOFT,false,Style.RIGHT))
