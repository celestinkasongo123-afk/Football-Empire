extends RefCounted
## A reporter waits after the match. The player stands before the sponsor wall,
## one question at a time, and answers calm, bold or blunt.

const Style = preload("res://ui/style.gd")
const Press = preload("res://career/press.gd")
const Life = preload("res://career/life.gd")
const Box = preload("res://game/commentary.gd")
const Kits = preload("res://game/kits.gd")
const Flag = preload("res://ui/flag.gd")
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const REPORTER := "Imogen Hale"
const OUTLET := "Touchline Radio"
const LOOK := [["heart","Team first"],["star","Sure of yourself"],["talk","Straight"]]
var questions := []
var at := 0
var chosen := -1
var changed := {}
var figure
var clock := 0.0
var speaking := 0.0
var after: Callable

func open(a, list: Array, then: Callable) -> void:
	questions = list
	at = 0
	after = then
	_ask(a)

func _ask(a) -> void:
	chosen = -1
	changed = {}
	clock = 0.0
	speaking = 0.0
	_page(a)
	speaking = Box.ask(a,questions[at].ask)

func _page(a) -> void:
	var c = a.career
	var q: Dictionary = questions[at]
	var land: String = a.cup_fixture.get("country","")
	var kit: Dictionary = a.Kits.national(land) if land!="" else a.club_kit()
	var p: Dictionary = c.squad()[9]
	a.clear("interview")
	a.paint(0,0,1920,1080,_wall.bind(a,kit))
	figure = a.put(preload("res://ui/player_preview.gd").new(),40,60,900,1020)
	figure.shot = "talk"
	figure.yaw = -.10
	figure._dress(p,kit)
	a.paint(0,0,1920,1080,_front.bind(a,p))
	# The question.
	var words: String = q.ask
	a.paint(960,176,866,214,func(s):
		Style.slab(s,Rect2(0,0,866,214),Style.blue("0f2f63f2"),Style.blue("07193af8"),26)
		Style.slab(s,Rect2(0,0,10,214),Style.LIME)
		Style.icon(s,"talk",Vector2(54,46),40,Style.LIME)
		Style.text(s,REPORTER.to_upper(),Rect2(90,22,400,46),34,WHITE,true)
		Style.text(s,OUTLET,Rect2(560,24,280,42),25,SOFT,false,Style.RIGHT)
		Style.prose(s,words,Rect2(36,84,800,120),37 if words.length()<74 else 32,WHITE,3))
	if questions.size()>1: a.home.type(a,"Question %d of %d"%[at+1,questions.size()],960,132,25,866,SOFT,false,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 3:
		if chosen>=0 and i!=chosen: continue
		var y := 416+(0 if chosen>=0 else i*156)
		var line: String = q.answers[i]
		if chosen>=0:
			a.paint(960,y,866,142,_answer.bind(i,line,false,true))
			continue
		var b = a.button(line,y,func(): _choose(a,i),960,866,142)
		b.accessibility_name = "%s: %s"%[LOOK[i][1],line]
		b.bare = true
		b.content = func(s,_ink,active): _answer(s,i,line,active,false)
		if i==0:
			a.first = b
			b.grab_focus()
	if chosen>=0:
		_echo(a)
		var more := at+1<questions.size()
		var go = a.button("Next question" if more else "Leave the interview",884,func(): next(a),960,866,84)
		go.strong = true
		a.first = go
		go.grab_focus()
	else: a.button("Say nothing",900,func(): silent(a),1546,280,64)
	a.home.footer(a,"",false,[["A","Select"],["B","Say nothing" if chosen<0 else "Continue"]],1006)

func _answer(s, i: int, line: String, active: bool, said: bool) -> void:
	var area := Rect2(0,0,866,142)
	if active or said: Style.slab(s,area,Style.HOT,Style.WARM,22)
	else: Style.slab(s,area,Style.blue("163c78ee"),Style.blue("0c2550f4"),22)
	var ink: Color = Style.NAVY if active or said else WHITE
	Style.icon(s,LOOK[i][0],Vector2(62,71),58,ink if active or said else Style.LIME)
	Style.text(s,LOOK[i][1].to_upper(),Rect2(120,16,500,30),24,ink if active or said else Style.LIME)
	Style.prose(s,"“%s”"%line,Rect2(120,46,720,90),31 if line.length()<62 else 27,ink,2)

## What the answer changed.
func _echo(a) -> void:
	var rows := []
	for who in ["fans","mates","press","trust"]:
		if absf(changed.get(who,0.0))>=.25: rows.append([{"fans":"Supporters","mates":"Team mates","press":"Media","trust":"Manager"}[who],changed[who]])
	a.paint(960,582,866,276,func(s):
		for n in rows.size():
			var x := (n%2)*437
			var y := (n/2)*96
			var up: bool = rows[n][1]>0
			Style.slab(s,Rect2(x,y,428,84),Style.blue("0f2f63e8"),Style.blue("07193af0"),16)
			var tone: Color = Color("5ce08a") if up else Style.CORAL
			Style.text(s,rows[n][0],Rect2(x+26,y,250,84),31,WHITE)
			var steps := clampi(ceili(absf(rows[n][1])/1.4),1,3)
			for k in steps:
				var m := Vector2(x+386-k*30,y+42)
				var h := 11.0 if up else -11.0
				s.draw_colored_polygon(PackedVector2Array([m+Vector2(-11,h*.7),m+Vector2(0,-h),m+Vector2(11,h*.7)]),tone)
		if changed.has("nature"):
			var kind: Array = Life.NATURE[changed.nature]
			Style.slab(s,Rect2(0,196,866,78),Style.GOLD,Style.GOLD.darkened(.15),16)
			Style.text(s,"They call you "+kind[0].to_lower(),Rect2(26,200,800,38),33,Style.NAVY,true)
			Style.text(s,kind[1],Rect2(27,236,820,32),23,Style.NAVY))

func _choose(a, i: int) -> void:
	if chosen>=0: return
	chosen = i
	changed = Press.answer(a.career,questions[at],i)
	a.career._save()
	clock = 0.0
	var turned: float = figure.yaw
	_page(a)
	figure.yaw = turned
	speaking = .9+questions[at].answers[i].length()*.052

func next(a) -> void:
	if chosen<0:
		silent(a)
		return
	at += 1
	if at<questions.size(): _ask(a)
	else: _end(a)

## Walking past the microphone costs a little goodwill.
func silent(a) -> void:
	Life.shift(a.career,{"press":-2.5},"No comment")
	a.career._save()
	_end(a)

func _end(a) -> void:
	Box.hush(a)
	questions = []
	after.call()

func tick(_a, dt: float) -> void:
	clock += dt
	if not is_instance_valid(figure) or figure.model==null: return
	var m = figure.model
	# The mouth moves while the player answers, the head listens before that.
	m.talking = 1.0 if chosen>=0 and clock<speaking else 0.0
	m.mirth = .35 if questions.size()>at and questions[at].when in ["title","final_win","hattrick","derby_win","debut","motm"] else 0.0
	figure.model.rotation.y = figure.yaw+.05*sin(clock*.7)

# ---- the set ----

func _wall(s, a, kit: Dictionary) -> void:
	var tone: Color = Style.vivid(kit.shirt)
	Style.fade(s,Rect2(0,0,1920,1080),Style.blue("0a1c40"),Style.blue("050f26"),true)
	var id: int = a.career.kit_id(a.career.club_id)
	var names := [Kits.brand(int(kit.get("sponsor",id))).name,Kits.brand(int(kit.get("sponsor",id))+17).name,Kits.brand(int(kit.get("sponsor",id))+31).name]
	# After a match for the country the wall shows the flag and the competition.
	var land: String = a.cup_fixture.get("country","")
	if land!="": names = [land,str(a.cup_fixture.get("young","")).get_slice(",",0).replace("European Championship","Euro").replace("Africa Cup of Nations","AFCON").replace("International friendlies","Friendly"),land]
	# Panels of the sponsor wall, a little out of focus.
	for row in 6:
		for col in 5:
			var area := Rect2(-60+col*232+(row%2)*116,20+row*172,220,160)
			s.draw_rect(area,Color(tone,.12 if (row+col)%2 else .05))
			if (row+col)%2==0 and land!="": Flag.paint(s,Rect2(area.get_center()-Vector2(57,38),Vector2(114,76)),land)
			elif (row+col)%2==0: a.home.paint_crest(s,id,Rect2(area.get_center()-Vector2(44,47),Vector2(88,94)))
			else: Style.text(s,names[(row*2+col)%3].to_upper(),area.grow(-14),30,Color(1,1,1,.42),true,Style.CENTRE,.5)
	Style.fade(s,Rect2(560,0,520,1080),Style.blue("050f2600"),Style.blue("050f26ff"))
	s.draw_rect(Rect2(1080,0,840,1080),Style.blue("050f26"))
	Style.fade(s,Rect2(0,0,1080,260),Style.blue("050f26a0"),Style.blue("050f2600"),true)

func _front(s, a, p: Dictionary) -> void:
	# Microphones reach in from below.
	for mic in [[330,930,-.20,Style.CORAL,"TLR"],[462,900,.02,Style.LIME,"MD"],[596,936,.22,Style.GOLD,"90"]]:
		var tip := Vector2(mic[0],mic[1])
		var way := Vector2(0,1).rotated(-mic[2])
		s.draw_line(tip+way*60,tip+way*260,Color("0c0e14"),17,true)
		s.draw_circle(tip,38,Color("14161d"),true,-1,true)
		s.draw_circle(tip+Vector2(-9,-11),22,Color("2a2e3a"),true,-1,true)
		s.draw_set_transform(tip+way*74,-mic[2],Vector2.ONE)
		s.draw_rect(Rect2(-31,-22,62,46),mic[3])
		Style.text(s,mic[4],Rect2(-31,-22,62,46),25,Style.NAVY,true,Style.CENTRE)
		s.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	Style.fade(s,Rect2(0,900,960,180),Style.blue("050f2600"),Style.blue("050f26f0"),true)
	Style.text(s,p.name.to_upper(),Rect2(94,60,800,60),54,WHITE,true)
	Style.text(s,"%s   •   After the match"%a.cup_fixture.get("country",a.career.club),Rect2(96,116,700,36),27,SOFT)
