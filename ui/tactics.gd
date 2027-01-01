extends RefCounted
## Tactics page: eight ways to play, what each one does on the pitch, the
## mentality of the side and how the next opponent plays. Managers choose the
## style. In Player Career it belongs to the coach.

const Style = preload("res://ui/style.gd")
const Styles = preload("res://game/styles.gd")
const Match = preload("res://game/match.gd")
const WHITE = Style.WHITE
const SOFT = Style.SOFT
static var LIME: Color:
	get: return Style.LIME
var shown := "balanced"
var detail: Control
var cards := []

func open(a, focus := ""):
	var c = a.career
	var manager: bool = c.mode=="manager"
	var own: String = a.style_of(c.kit_id(c.club_id))
	a.clear("tactics")
	a.header("Tactics    /    "+("Choose how %s play"%c.club if manager else "The coach picks the style at %s"%c.club),"Career hub")
	shown = focus if Styles.ALL.has(focus) else own
	cards.clear()
	for i in Styles.ORDER.size():
		var key: String = Styles.ORDER[i]
		var plan: Dictionary = Styles.ALL[key]
		var b = a.button(plan.name,214+(i/2)*116,choose.bind(a,key),94+(i%2)*436,424,104)
		b.chosen = key==own
		b.content = func(s,ink,active):
			Style.text(s,plan.name.to_upper(),Rect2(28,14,372,46),36,ink,true)
			Style.text(s,_short(plan),Rect2(29,58,380,32),23,Color(ink,.85) if active else SOFT)
			if key==own: Style.check(s,Vector2(388,34),true,15)
		b.focus_entered.connect(func():
			shown = key
			detail.queue_redraw())
		cards.append(b)
	detail = a.paint(984,214,842,698,_detail)
	var mood = a.button("Mentality    /    "+a.TACTICS[c.tactic+1],690,shift.bind(a,1),94,860,82)
	mood.nudge = func(by): shift(a,by)
	mood.sideways = true
	mood.content = func(s,ink,active):
		Style.text(s,"Mentality",Rect2(34,0,300,82),32,ink)
		s.stepper(430,820,41,ink if active else LIME,10)
		Style.text(s,a.TACTICS[c.tactic+1],Rect2(450,0,350,82),36,ink,true,Style.CENTRE)
	var rival: int = c.kit_id(c.opponent_id())
	var plan: Dictionary = Styles.plan(a.style_of(rival))
	a.paint(94,786,860,126,func(s):
		Style.panel(s,Rect2(0,0,860,126))
		a.home.paint_crest(s,rival,Rect2(26,20,86,86))
		Style.text(s,"NEXT OPPONENT",Rect2(138,14,400,30),22,SOFT)
		Style.text(s,a.selection.name_for(rival).to_upper(),Rect2(138,38,430,48),38,WHITE,true)
		Style.text(s,plan.name.to_upper(),Rect2(560,18,274,40),30,LIME,true,Style.RIGHT)
		Style.text(s,_answer(a.style_of(rival)),Rect2(138,84,696,32),24,SOFT))
	a.button("Back",930,a.hub,94,330,72)
	a.button("Set-piece takers",930,a.duties_ui.open.bind(a,open.bind(a)),442,512,72).mark = "target"
	a.button("On the wings",930,a.wings_ui.open.bind(a),984,842,72).mark = "tactics"
	a.first = mood if focus=="mentality" else cards[Styles.ORDER.find(shown)]
	a.first.grab_focus()

func choose(a, key):
	var c = a.career
	if c.mode!="manager":
		a.hub()
		return
	c.Legacy.ready(c).style = key
	c._save()
	open(a,key)

func shift(a, by):
	a.career.set_tactic(posmod(a.career.tactic+1+by,3)-1)
	open(a,"mentality")

func _short(plan) -> String:
	var line: String = "High line" if plan.line>=5 else "Deep line" if plan.line<=-5 else "Medium line"
	var press: String = "hard press" if plan.press>1 else "sits off" if plan.zone<=22 else "steady press"
	return line+"   •   "+press

## One line of advice against a style.
func _answer(key) -> String:
	return {"tiki":"Close the middle and break when they lose it.","gegen":"Release the ball early or go over their press.",
		"bus":"Be patient. Shoot from range and use the wings.","counter":"Keep men back when you attack.",
		"wing":"Double up on their wingers and guard the far post.","route":"Win the second ball after every long kick.",
		"total":"There is room behind their high line."}.get(key,"No clear weakness. Play your own game.")

func _detail(s):
	var plan: Dictionary = Styles.plan(shown)
	Style.panel(s,Rect2(0,0,842,698))
	Style.text(s,plan.name.to_upper(),Rect2(30,18,780,70),62,WHITE,true)
	Style.prose(s,plan.words,Rect2(32,88,780,70),27,SOFT,2)
	var rows = [["Pressing",clampf((plan.press-1)*.35+plan.counter*.07+clampf((plan.zone+10)/70.0,0,1)*.3+.03,.06,1)],
		["Defensive line",clampf((plan.line+11)/20.0,.06,1)],["Width",clampf((plan.width-.8)/.4,.06,1)],
		["Passing length",clampf((plan.reach-7)/24.0,.06,1)],["Patience",clampf(plan.patience/3.6 if not plan.recycle else .95,.06,1)]]
	for i in rows.size():
		var x = 32+(i%3)*268
		var y = 170+(i/3)*62
		Style.text(s,rows[i][0],Rect2(x,y,240,28),23,SOFT)
		Style.meter(s,Rect2(x,y+32,240,11),rows[i][1],LIME)
	for side in 2: _pitch(s,Rect2(32+side*398,344,380,298),plan,side==0)
	for side in 2: Style.text(s,["WITH THE BALL","WITHOUT THE BALL"][side],Rect2(32+side*398,308,380,30),23,WHITE,true)
	Style.text(s,"Attacking to the right",Rect2(32,652,778,30),22,Style.MUTE)

## Average positions with the ball in midfield, taken from the numbers the
## match itself uses.
func _pitch(s,box,plan,attacking):
	Style.fade(s,box,Color("1d6b3c"),Color("14522d"),true)
	var ink = Color("ffffff50")
	s.draw_rect(box,ink,false,2)
	s.draw_line(Vector2(box.get_center().x,box.position.y),Vector2(box.get_center().x,box.end.y),ink,2)
	s.draw_arc(box.get_center(),34,0,TAU,40,ink,2,true)
	for end in 2:
		var x = box.position.x if end==0 else box.end.x-58
		s.draw_rect(Rect2(x,box.get_center().y-88,58,176),ink,false,2)
	var place = func(p): return box.get_center()+Vector2(p.x/52.5*box.size.x*.5,p.z/34.0*box.size.y*.5)
	var spots = []
	for i in 11:
		var p: Vector3 = Match.SHAPE[i]
		if i>0:
			p.x += (13.0 if attacking else 0.0)+plan.line*(.6 if attacking else 1.0)
			p.z *= (plan.width if attacking else plan.narrow*(.72 if i<=4 else 1.0))
			if attacking and i in [1,4] and plan.overlap: p.x += 12
			if attacking and i>=8: p.x += 5+plan.runs
			if not attacking and plan.behind and i>=6: p.x = minf(p.x,-13.0 if i<8 else -9.0)
		p.x = clampf(p.x,-49,46)
		spots.append(place.call(p))
	var links = [[1,2],[2,3],[3,4],[2,5],[3,5],[5,6],[5,7],[6,8],[7,10],[6,9],[7,9],[1,8],[4,10]]
	for link in links: s.draw_line(spots[link[0]],spots[link[1]],Color(LIME,.28 if attacking else .12),2,true)
	if not attacking and plan.press>1:
		s.draw_circle(place.call(Vector3(18,0,-6)),40,Color(Style.CORAL,.22),true,-1,true)
	for i in 11:
		s.draw_circle(spots[i],10,Style.NAVY,true,-1,true)
		s.draw_circle(spots[i],8,Style.GOLD if i==0 else LIME if attacking else WHITE,true,-1,true)
