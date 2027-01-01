extends RefCounted
## What the side does out wide: four rows to step through and a pitch that shows it.

const Style = preload("res://ui/style.gd")
const Styles = preload("res://game/styles.gd")
const Plan = preload("res://career/wing_play.gd")
const Match = preload("res://game/match.gd")
const WHITE = Style.WHITE
const SOFT = Style.SOFT
static var LIME: Color:
	get: return Style.LIME
var pitch: Control

func open(a, focus := ""):
	var c = a.career
	var manager: bool = c.mode=="manager"
	a.clear("wings")
	a.header("On the wings    /    "+("What %s do out wide"%c.club if manager else "What you ask your team mates for"),"Tactics")
	var now := Plan.of(c)
	var first = null
	for n in Plan.ROWS.size():
		var key: String = Plan.ROWS[n]
		var y := 214+n*174
		var words: String = _coach(a,key) if now[key]=="style" else Plan.WORDS["%s %s"%[key,now[key]]]
		if Plan.may(c,key):
			var row = a.button("%s    /    %s"%[Plan.NAMES[key],Plan.title(key,now[key])],y,step.bind(a,key,1),94,860,158)
			row.nudge = func(by): step(a,key,by)
			row.sideways = true
			row.content = func(s,ink,active):
				Style.text(s,Plan.NAMES[key],Rect2(34,10,400,40),30,Color(ink,.85) if active else SOFT)
				s.stepper(40,820,76,ink if active else LIME,10)
				Style.text(s,Plan.title(key,now[key]).to_upper(),Rect2(70,48,720,56),40,ink,true,Style.CENTRE)
				Style.text(s,words,Rect2(34,112,792,34),22,Color(ink,.85) if active else SOFT,false,Style.CENTRE)
			if first==null or key==focus: first = row
		else:
			var said := "The coach decides. %s"%_coach(a,key)
			a.paint(94,y,860,158,func(s):
				Style.panel(s,Rect2(0,0,860,158))
				Style.text(s,Plan.NAMES[key],Rect2(34,10,400,40),30,SOFT)
				Style.prose(s,said,Rect2(34,60,792,80),28,WHITE,2))
	pitch = a.paint(984,214,842,682,func(s): _board(s,Styles.plan(a.style_of(c.kit_id(c.club_id))),now))
	var back = a.button("Back",930,a.tactics,94,330,72)
	a.first = first if first!=null else back
	a.first.grab_focus()

func step(a, key: String, by: int) -> void:
	Plan.step(a.career,key,by)
	open(a,key)

func _coach(a, key: String) -> String:
	var c = a.career
	var plan: Dictionary = Styles.plan(a.style_of(c.kit_id(c.club_id)))
	match key:
		"wingers": return "Your wingers mostly stay on the line." if plan.wingers > .15 else "Your wingers mostly come inside." if plan.wingers < -.15 else "Your wingers go where there is room."
		"focus": return "Most of it goes down the wings." if plan.wide > 3.0 else "No side comes first."
		"delivery": return {"low":"The side likes it low or pulled back.","high":"The side likes it high.","early":"The side likes it early."}.get(plan.delivery,"The side takes the best ball there is.")
	return "The full-backs run past the winger." if plan.overlap else "The full-backs stay behind the ball."

## A pitch that is attacked to the right, with the two wingers, the full-backs behind them and
## the balls they play.
func _board(s, style: Dictionary, now: Dictionary) -> void:
	var plan := Plan.blend(style,now)
	Style.panel(s,Rect2(0,0,842,682))
	Style.text(s,"IN THEIR HALF",Rect2(32,16,500,44),32,WHITE,true)
	Style.text(s,"Attacking to the right",Rect2(430,20,380,40),22,Style.MUTE,false,Style.RIGHT)
	var box := Rect2(32,70,778,528)
	Style.fade(s,box,Color("1d6b3c"),Color("14522d"),true)
	var chalk := Color("ffffff60")
	s.draw_rect(box,chalk,false,2)
	var mid := box.get_center().y
	# 52.5 metres of length and 68 of width.
	var put := func(depth: float, z: float) -> Vector2: return Vector2(box.position.x+depth/52.5*box.size.x,mid+z/34.0*box.size.y*.5)
	s.draw_rect(Rect2(put.call(36.0,-20.16),put.call(52.5,20.16)-put.call(36.0,-20.16)),chalk,false,2)
	s.draw_rect(Rect2(put.call(47.0,-9.16),put.call(52.5,9.16)-put.call(47.0,-9.16)),chalk,false,2)
	s.draw_arc(put.call(0,0),9.15/52.5*box.size.x,-PI*.5,PI*.5,40,chalk,2,true)
	s.draw_line(put.call(52.5,-3.66),put.call(52.5,3.66),WHITE,6)
	var w: float = plan.get("wingers",0.0)
	for side: int in [-1,1]:
		var much: float = 1.0+plan.get("focus",0.0)*.5+(.35 if plan.get("side",0)==side else -.45 if plan.get("side",0)==-side else 0.0)
		much = clampf(much,.28,1.5)
		var tone := Color(LIME,clampf(.35+much*.5,.3,1.0))
		var man: Vector2 = put.call(20.0,side*27.0)
		# The run of the winger: to the corner, inside, or a thinner one each way.
		var out: float = clampf(.5+w*.5,0.0,1.0)
		if out>.12: _arrow(s,[man,put.call(34.0,side*29.5),put.call(46.0,side*25.0)],Color(tone,tone.a*clampf(out*1.5,.25,1.0)),3.0+5.0*out*much)
		if out<.88: _arrow(s,[man,put.call(28.0,side*19.0),put.call(37.0,side*9.0)],Color(tone,tone.a*clampf((1-out)*1.5,.25,1.0)),3.0+5.0*(1-out)*much)
		var back: Vector2 = put.call(6.0,side*(23.0 if w>=.15 else 27.0))
		if plan.overlap: _arrow(s,[back,put.call(18.0,side*(21.0 if w>=.15 else 32.0)),put.call(32.0,side*(20.0 if w>=.15 else 31.5))],Color(WHITE,.75),3.0)
		# The ball into the middle.
		var kind: String = plan.get("delivery","mixed")
		var gold := Color(Style.GOLD,.30+.55*minf(1.0,much))
		if kind in ["early","mixed"]: _dashes(s,[put.call(28.0,side*26.0),put.call(38.0,side*16.0),put.call(44.0,-side*3.0)],gold)
		if kind in ["high","mixed"]: _dashes(s,[put.call(42.0,side*26.0),put.call(47.0,side*12.0),put.call(43.5,-side*6.0)],gold)
		if kind in ["low","mixed"]: _dashes(s,[put.call(48.0,side*17.0),put.call(44.0,side*10.0),put.call(38.5,side*1.5)],gold)
		for spot: Vector2 in [man,back]:
			s.draw_circle(spot,13,Style.NAVY,true,-1,true)
			s.draw_circle(spot,10,LIME if spot==man else WHITE,true,-1,true)
	for p: Vector2 in [put.call(43.0,-5.0),put.call(44.5,4.0),put.call(37.0,1.0)]:
		s.draw_circle(p,11,Style.NAVY,true,-1,true)
		s.draw_circle(p,8,WHITE,true,-1,true)
	var x := 32.0
	for row in [[LIME,"Winger"],[WHITE,"Full-back"],[Style.GOLD,"Ball into the box"]]:
		s.draw_circle(Vector2(x+12,636),9,row[0],true,-1,true)
		Style.text(s,row[1],Rect2(x+32,616,240,40),25,SOFT)
		x += 200 if row[1]!="Full-back" else 210

func _curve(points: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for n in 21:
		var t := n/20.0
		out.append((points[0] as Vector2).lerp(points[1],t).lerp((points[1] as Vector2).lerp(points[2],t),t))
	return out

func _arrow(s, points: Array, tone: Color, wide: float) -> void:
	var line := _curve(points)
	s.draw_polyline(line,tone,wide,true)
	var tip := line[-1]
	var way := (tip-line[-3]).normalized()
	var aside := way.orthogonal()
	var size := 9.0+wide*1.3
	s.draw_colored_polygon(PackedVector2Array([tip+way*size,tip+aside*size*.72,tip-aside*size*.72]),tone)

func _dashes(s, points: Array, tone: Color) -> void:
	var line := _curve(points)
	for n in range(0,line.size()-1,2): s.draw_line(line[n],line[n+1],tone,4.0,true)
	s.draw_circle(line[-1],7,tone,true,-1,true)
