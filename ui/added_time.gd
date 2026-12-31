extends Control
## Added time on the screen: the board of the fourth official with what it is for, the +4
## beside the score with a clock of its own, and a sign when the referee lets an attack end.

const Style = preload("res://ui/style.gd")
const WORDS := {"changes":"Substitutions","goals":"Goals","injuries":"Injuries","cards":"Cards","penalties":"Penalty","time wasting":"Time wasting"}
var app
var corner: Vector2:	# where the scoreboard ends
	get: return app.board.corner if is_instance_valid(app.board) else Vector2(652,44)
var high: float:
	get: return app.board.high if is_instance_valid(app.board) else 60.0
var shown := 0.0	# the board
var plate := 0.0
var sign_ := 0.0
var beat := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func _process(delta: float) -> void:
	if not is_instance_valid(app.game) or not "whistle" in app.game: return
	var w = app.game.whistle
	var play: bool = app.game.message not in ["GOAL!","Half time"] and w.closing <= 0
	beat += delta
	shown = move_toward(shown,1.0 if w.board > 0 and play else 0.0,delta*(4.5 if w.board > 0 else 6.0))
	plate = move_toward(plate,1.0 if w.up and w.overtime() > 0 and app.game.added_time > 0 or w.time_up() and w.closing <= 0 and w.up else 0.0,delta*5)
	sign_ = move_toward(sign_,1.0 if not w.last.is_empty() and w.closing <= 0 else 0.0,delta*6)
	visible = shown > 0 or plate > 0 or sign_ > 0
	if visible: queue_redraw()

func _draw() -> void:
	if not is_instance_valid(app.game): return
	var w = app.game.whistle
	var g = app.game
	if plate > 0:
		var wide := 178.0*plate
		var lean := high*Style.SLANT
		Style.slab(self,Rect2(corner,Vector2(wide,high)),Style.GOLD,Style.GOLD.darkened(.12),0,lean)
		if plate > .9:
			var over: float = w.overtime()
			Style.text(self,"+%d"%g.added_time if g.added_time > 0 else "+",Rect2(corner+Vector2(12,0),Vector2(66,high)),int(high*.73),Style.NAVY,true,Style.CENTRE)
			Style.text(self,"%d:%02d"%[int(over),int(over*60)%60],Rect2(corner+Vector2(78,0),Vector2(86,high)),int(high*.53),Style.NAVY,true,Style.CENTRE)
	if sign_ > 0:
		var at := corner+Vector2(-4,high+6)
		Style.slab(self,Rect2(at,Vector2(222*sign_,34)),Style.CORAL.lerp(Style.CORAL.darkened(.25),.5+.5*sin(beat*7.0)),null,0,34*Style.SLANT)
		if sign_ > .9: Style.text(self,"LAST ATTACK",Rect2(at,Vector2(222,34)),25,Color.WHITE,true,Style.CENTRE)
	if shown > 0: _board(g,w)

func _board(g, w) -> void:
	var ease := 1.0-pow(1.0-shown,3)
	var at := Vector2(94-140*(1-ease),790)
	var fade := Color(1,1,1,ease)
	Style.slab(self,Rect2(at,Vector2(720,150)),Color(Style.blue("0f2f63f2"),.95*ease),Color(Style.blue("07193af6"),.97*ease),18)
	# The board itself: lamps on black.
	draw_rect(Rect2(at+Vector2(18,15),Vector2(190,120)),Color(.02,.03,.04,ease))
	draw_rect(Rect2(at+Vector2(18,15),Vector2(190,120)),Color(Color("3a4658"),ease),false,4)
	Style.text(self,"+%d"%g.added_time if g.added_time > 0 else "0",Rect2(at+Vector2(18,12),Vector2(190,120)),104,Color(Color("3bf07a"),ease),true,Style.CENTRE)
	Style.text(self,"NO ADDED TIME" if g.added_time == 0 else "MINUTE OF ADDED TIME" if g.added_time == 1 else "MINUTES OF ADDED TIME",Rect2(at+Vector2(232,20),Vector2(460,48)),36,Style.WHITE*fade,true)
	var keys: Array = w.lost.keys().filter(func(k): return w.lost[k] >= 8)
	keys.sort_custom(func(a,b): return w.lost[a] > w.lost[b])
	var words: String = "   •   ".join(keys.slice(0,3).map(func(k): return WORDS[k]))
	if w.lead() >= 3 and g.second_half: words = "This one is decided"
	Style.text(self,words if words != "" else "Short stops during the half",Rect2(at+Vector2(232,74),Vector2(470,40)),26,Style.SOFT*fade)
