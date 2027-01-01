extends RefCounted
## The match runs on by itself: clock, score, what happens, and the way back onto the pitch.

const Style = preload("res://ui/style.gd")
const WORK := 30	# milliseconds of each picture that go into the match
const LOOK := .9	# seconds to look at a goal
var rest := 0.0
var board: Control

## A farewell has its own script, and training has nothing to skip.
func allowed(a) -> bool:
	return is_instance_valid(a.game) and not a.drill and not a.game.over and not a.cup_fixture.get("farewell",false)

## Only for a player career: run on, and stop when it matters.
func highlights(a) -> void:
	a.game.ahead.moments = true
	open(a)

func open(a, all := false) -> void:
	if not allowed(a): return
	var g = a.game
	if all: g.ahead.moments = false
	var few: bool = g.ahead.moments
	a.clear("ahead")
	g.process_mode = Node.PROCESS_MODE_DISABLED
	g.ahead.begin()
	a.get_viewport().disable_3d = true
	rest = .3
	a.paint(0,0,1920,1080,func(s): Style.fade(s,Rect2(0,0,1920,1080),Style.blue("051636"),Style.blue("0a2a5c")))
	a.header("Key moments    /    You are on when it matters" if few else "Simulating    /    The match goes on without you","Play on")
	board = a.paint(94,214,1732,690,_paint.bind(a))
	var back = a.button("Play on from here",930,leave.bind(a),94,560,72)
	back.mark = "forward"
	back.strong = true
	back.grab_focus()
	if g.ahead.mode=="player":
		var other = a.button("Simulate to the end" if few else "Stop for my key moments",930,open.bind(a,true) if few else highlights.bind(a),672,560,72)
		other.mark = "star"

func _paint(s, a) -> void:
	if not is_instance_valid(a.game): return
	var g = a.game
	Style.panel(s,Rect2(0,0,850,690))
	a.matchday.score_plate(a,s,Rect2(70,16,710,190),92)
	Style.chip(s,Rect2(355,164,140,36),g.whistle.label() if g.minute>g.whistle.limit() else "%d′"%int(g.minute),Style.LIME,Style.NAVY,26)
	a.matchday.stat_rows(s,g,Rect2(40,232,770,440),62,0,7)
	Style.panel(s,Rect2(882,0,850,690),"What has happened")
	var y := 76.0
	var rows: Array = g.incidents.slice(-8)
	rows.reverse()
	if rows.is_empty(): Style.text(s,"Nothing yet.",Rect2(912,y,780,40),28,Style.SOFT)
	for e in rows:
		var home: bool = (e.player<11)!=(e.kind=="own_goal")
		var goal: bool = e.kind in ["goal","own_goal"]
		Style.text(s,"%s′"%e.get("label",str(e.minute)),Rect2(912,y,80,46),30,Style.LIME if goal else Style.SOFT,true)
		Style.text(s,{"goal":"GOAL","own_goal":"OWN GOAL","yellow":"YELLOW CARD","red":"RED CARD"}.get(e.kind,str(e.kind).replace("_"," ").to_upper()),Rect2(1000,y,220,46),28,Style.WHITE if goal else Style.SOFT,true)
		Style.text(s,e.get("name","No. %d"%(e.player%11+1)),Rect2(1226,y,290,46),28,Style.WHITE)
		Style.text(s,a.home_name if home else a.rival,Rect2(1520,y,188,46),22,Style.SOFT,false,Style.RIGHT)
		y += 56
	if g.ahead.mode=="player" and g.stats.size()>g.STAR:
		var row: Dictionary = g.stats[g.STAR]
		g.performance(g.STAR)
		s.draw_rect(Rect2(912,548,790,2),Color(Style.LINE,.4))
		Style.text(s,"YOU",Rect2(912,566,120,90),40,Style.LIME,true)
		var facts := [["Rating","%.1f"%row.rating],["Saves" if g.STAR==0 else "Goals",row.saves if g.STAR==0 else row.goals],["Conceded" if g.STAR==0 else "Assists",row.conceded if g.STAR==0 else row.assists],["Passes","%d/%d"%[row.completed,row.passes]]]
		for n in facts.size():
			Style.text(s,facts[n][1],Rect2(1040+n*166,560,160,56),46,Style.WHITE,true,Style.CENTRE)
			Style.text(s,facts[n][0],Rect2(1040+n*166,618,160,30),22,Style.SOFT,false,Style.CENTRE)

func tick(a, delta: float) -> void:
	if not is_instance_valid(a.game): return
	rest -= delta
	if rest<=0 and a.game.ahead.run(WORK):
		var why: String = a.game.ahead.calls() if a.page=="ahead" and a.game.ahead.moments else ""
		if why!="":
			_hand_over(a,why)
			return
		rest = LOOK
	# The last whistle has opened another page already.
	if a.page!="ahead": return
	if a.game.second_half: a.interval_seen = true
	board.queue_redraw()

## A short look at where everybody is, then it is theirs.
func _hand_over(a, why: String) -> void:
	var g = a.game
	if g.second_half: a.interval_seen = true
	g.ahead.start()
	g.ahead.end()
	close(a)
	a.hud()
	g.say(why,2.4)
	g.process_mode = Node.PROCESS_MODE_DISABLED
	a.breather = 1.1

## Every picture on the pitch, while only the key moments are played.
func watch(a, delta: float) -> void:
	if a.breather>0 or a.page!="match" or not allowed(a): return
	if a.game.ahead.past(delta):
		a.game.ahead.since = a.game.minute
		open(a)

## Called before the result is shown as well, whoever asks for it.
func close(a) -> void:
	a.get_viewport().disable_3d = false
	a.reel = {}

func leave(a) -> void:
	a.game.ahead.moments = false
	a.game.ahead.end()
	close(a)
	a.hud()
