extends RefCounted
## The first day at a new club: the shirt on the player, a number, the first words, and the stand.

const Style = preload("res://ui/style.gd")
const Pictures = preload("res://ui/pictures.gd")
const Interest = preload("res://ui/interest.gd")
const Day = preload("res://career/arrival.gd")
static var LIME: Color:
	get: return Style.LIME
const WHITE = Style.WHITE
const SOFT = Style.SOFT

## Tests open the page themselves.
func wanted(c) -> bool: return (not OS.has_environment("FE_TEST") or OS.has_environment("FE_ARRIVE")) and Day.due(c)

func open(a, focus := -1) -> void:
	var c = a.career
	if not Day.due(c):
		a.hub()
		return
	var p: Dictionary = c.squad()[9]
	var day: Dictionary = p.arrival
	var spoken: bool = day.has("tone")
	a.clear("arrival")
	a.header("Welcome    /    "+c.club)
	var figure = a.stand(a.club_kit(),94,214,560,698,.13,p,0.0 if spoken else PI-.30)
	if spoken: figure.celebrate()
	var index: int = a.home.index_of(a,c.club_id)
	a.paint(94,214,560,698,func(s):
		a.home.paint_crest(s,index,Rect2(24,24,104,112))
		Style.fade(s,Rect2(2,566,556,130),Style.blue("04102a00"),Style.blue("04102af2"),true)
		Style.text(s,p.name.to_upper(),Rect2(28,606,500,50),44,WHITE,true)
		Style.text(s,"On loan from "+day.from if day.loan else "From %s   •   %s"%[day.from,Interest.short(day.fee) if day.fee > 0 else "free"] if day.from != "" else "Free agent",Rect2(29,654,500,32),25,SOFT))
	a.first = null
	if not day.has("number"): _number(a,c,p,day,focus)
	elif not spoken: _words(a,c,day)
	else: _after(a,c,p,day)
	a.first.grab_focus()

## Back leaves the day as it is. What is still open is decided without a fuss.
func back(a) -> void:
	Day.finish(a.career)
	a.hub()

func _number(a, c, p: Dictionary, day: Dictionary, focus: int) -> void:
	var list := Day.numbers(c)
	var used := Day.taken(c)
	a.panel(672,214,1154,698,"Which number?","1 of 2")
	a.home.type(a,day.get("no","Yours was %d. Numbers that are taken cost a present of %s, and you can ask only once."%[Day.number(p),a.club_ui.money(Day.gift(c))]),702,284,26,1100,Style.GOLD if day.has("no") else SOFT)
	for i in list.size():
		var n: int = list[i]
		var who: Dictionary = used.get(n,{})
		var b = a.home.tile(a,692+(i%4)*280,340+(i/4)*280,270,268,_choose.bind(a,n))
		b.disabled = not who.is_empty() and day.has("asked")
		b.accessibility_name = "Number %d, %s"%[n,"free" if who.is_empty() else "worn by "+who.name]
		b.content = func(s,ink,active):
			var tone: Color = Color(ink,.4) if b.disabled else ink
			Style.text(s,n,Rect2(0,18,270,160),150,tone if active or b.disabled else LIME if who.is_empty() else WHITE,true,Style.CENTRE)
			Style.text(s,"Free" if who.is_empty() else who.name,Rect2(12,186,246,32),25,tone,false,Style.CENTRE)
			Style.text(s,"Your number so far" if n == Day.number(p) and who.is_empty() else "" if who.is_empty() else "Ask   •   %d %%"%roundi(Day.chance(c,n)*100) if not b.disabled else "Keeps it",Rect2(12,218,246,30),22,tone if active else SOFT,false,Style.CENTRE)
		# Nobody is asked by accident: the cursor starts on a number that is free.
		if who.is_empty() and (a.first == null or n == Day.number(p)): a.first = b

func _choose(a, n: int) -> void:
	Day.choose(a.career,n)
	open(a)

func _words(a, c, day: Dictionary) -> void:
	a.panel(672,214,1154,698,"Your first words","2 of 2")
	a.home.type(a,("%s gives you number %d. "%[day.gave,day.number] if day.has("gave") else "Number %d is yours. "%day.number)+"The microphone is on.",702,284,27,1100,WHITE)
	var ids: Array = Day.WORDS.keys()
	for i in ids.size():
		var w: Array = Day.WORDS[ids[i]]
		var gain: String = w[3]+(". %d %s in %d matches"%[Day.aim(c)[1],Day.aim(c)[2],Day.TIME] if ids[i] == "bold" else "")
		var b = a.home.tile(a,692,346+i*184,1114,172,_speak.bind(a,ids[i]))
		b.accessibility_name = w[0]+". "+gain
		b.content = func(s,ink,active):
			Style.icon(s,w[1],Vector2(76,86),76,ink if active else LIME)
			Style.text(s,w[0].to_upper(),Rect2(150,16,920,50),42,ink,true)
			Style.text(s,w[2],Rect2(151,66,940,38),27,ink)
			Style.text(s,gain,Rect2(151,112,940,34),25,ink if active else SOFT)
		if i == 0: a.first = b

func _speak(a, tone: String) -> void:
	Day.speak(a.career,tone)
	open(a)

func _after(a, c, p: Dictionary, day: Dictionary) -> void:
	var people := Day.crowd(c)
	var plate := {"plate":"fans_scarves" if people > 2500 else "fans_joy","seed":hash([c.club,c.season])}
	var tones: Dictionary = Pictures.colours(a,c.club)
	plate.merge({"one":tones.one,"two":tones.two})
	a.panel(672,214,1154,698,"The presentation")
	var view = a.paint(692,280,1114,400,func(s):
		Pictures.paint(a,s,plate,Rect2(0,0,1114,400),Vector2(.5,.4),24.0)
		Style.fade(s,Rect2(0,230,1114,170),Style.blue("04102a00"),Style.blue("04102ae6"),true)
		Style.text(s,a.club_ui.thousands(people),Rect2(28,270,700,90),96,LIME,true)
		Style.text(s,"supporters came to see you",Rect2(30,354,800,36),28,WHITE))
	a.desk.developed.connect(view.queue_redraw.unbind(1))
	a.home.type(a,Day.WORDS[day.tone][2],702,704,32,1100,WHITE)
	var v: Dictionary = p.get("pledge",{})
	a.home.type(a,"Number %d. %s"%[Day.number(p),"The supporters count: %d %s in your next %d matches, for two ability points."%[v.need,Day.aim(c)[2],v.left] if not v.is_empty() else "Somebody already has your name on their back."],702,762,27,1100,SOFT)
	var go = a.button("To the team",838,back.bind(a),692,1114,62)
	go.strong = true
	a.first = go
