extends RefCounted
## The tailor: cut, cloth, shirt and everything that goes with a suit. What is chosen
## here is worn at award nights, on the photo wall and in the pictures of the news.

const Style = preload("res://ui/style.gd")
const Suit = preload("res://world/suit.gd")
const Preview = preload("res://ui/player_preview.gd")
var app
var suit := {}
var model
var rows := []
var ready := 0	# the last outfit from the rail
var close := false

## Part of the page "Off the pitch".
func paint(a, c) -> void:
	app = a
	rows = []
	close = false
	var p: Dictionary = c.squad()[9]
	suit = Suit.own(p)
	ready = Suit.SETS.find_custom(func(s): return Suit.whole(s[1])==suit)
	var plate = preload("res://ui/portrait_backdrop.gd").new()
	plate.tone = Color("2a2338")
	a.put(plate,94,214,640,698)
	model = Preview.new()
	model.interactive = true
	a.put(model,94,214,640,698)
	model.yaw = .32
	_dress()
	a.paint(94,214,640,698,func(s):
		Style.fade(s,Rect2(2,560,636,136),Style.blue("04102a00"),Style.blue("04102af0"),true)
		Style.text(s,"YOUR SUIT",Rect2(26,606,400,54),48,Style.WHITE,true)
		Style.text(s,"For award nights and the photographers",Rect2(28,656,560,32),23,Style.SOFT))
	var fields := [["ready","Ready-made",Suit.SETS]]+Suit.FIELDS
	for i in fields.size():
		var field: Array = fields[i]
		var x := 758+(i%2)*540
		var y := 214+(i/2)*100
		var b = a.button(field[1],y,_step.bind(field,1),x,528,88)
		b.nudge = func(by): _step(field,by)
		b.content = func(s,ink,active):
			var dull := _idle(field[0])
			Style.text(s,field[1],Rect2(24,8,300,28),21,Color(ink,.75) if active else Style.SOFT)
			Style.text(s,_value(field),Rect2(24,34,390,46),36,Color(ink,.45) if dull else ink,true)
			var tone = _swatch(field)
			if tone!=null: Style.rounded(s,Rect2(430,22,44,44),tone,8,Color("ffffff90"),2)
			Style.text(s,"›",Rect2(484,14,30,56),44,ink if active else Style.LIME,true,Style.CENTRE)
		rows.append(b)
	a.button("Turn",930,func(): model.turn(),442,220,72)
	a.button("Closer",930,func():
		close = not close
		model.shot = "arms" if close else "body"
		model.frame(),680,220,72)
	a.first = rows[0]

func _value(field: Array) -> String:
	if field[0]=="ready": return Suit.SETS[ready][0] if ready>=0 else "Your own"
	return Suit.option(field[2],suit[field[0]])

## Choices that cannot be seen with the rest of the outfit.
func _idle(id: String) -> bool:
	return id in ["tie","print"] and suit.neck not in [0,1,4] or id=="print" and suit.neck==0

func _swatch(field: Array):
	match field[0]:
		"cloth","shirt","tie","shoes": return Color(field[2][suit[field[0]]][1])
		"square": return Color(Suit.SQUARE_TONES[suit.square]) if suit.square>0 else null
	return null

func _step(field: Array, by: int) -> void:
	if field[0]=="ready":
		ready = posmod(ready+by,Suit.SETS.size())
		suit = Suit.whole(Suit.SETS[ready][1])
	else:
		suit[field[0]] = posmod(suit[field[0]]+by,field[2].size())
		ready = Suit.SETS.find_custom(func(s): return Suit.whole(s[1])==suit)
	app.career.squad()[9].suit = suit.duplicate()
	app.career._save()
	_dress()
	for b in rows: b.queue_redraw()

func _dress() -> void:
	var p: Dictionary = app.career.squad()[9]
	model._dress(p.merged({"position":"ST"},true),{"suit":suit,"plain":true,"names":false})
