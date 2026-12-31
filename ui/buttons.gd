extends RefCounted
## The page where keys and controller buttons are given to the actions of a match.

const Style := preload("res://ui/style.gd")
const Controls := preload("res://game/controls.gd")
var asking := []	# action and whether it is the controller, while a press is awaited
var at := 0
var note := ""

func open(a, focus := -1) -> void:
	if focus >= 0: at = focus
	asking = []
	a.clear("buttons")
	a.header("Buttons    /    Press a field, then the new key or button")
	a.panel(94,214,1732,698,"")
	var rows := Controls.LIST
	a.paint(94,214,1732,698,func(s):
		for half in 2:
			var x := _spot(half*4).x-94+448
			Style.text(s,"KEYBOARD",Rect2(x,10,190,34),21,Style.MUTE,false,Style.CENTRE)
			if half: Style.text(s,"CONTROLLER",Rect2(x+206,10,190,34),21,Style.MUTE,false,Style.CENTRE)
		for i in rows.size():
			var spot := _spot(i)
			if i%2 == 0: s.draw_rect(Rect2(spot.x-94,spot.y-214+6,854 if i > 3 and i < 13 else 650,68),Color("ffffff0b"))
			Style.text(s,rows[i][1],Rect2(spot.x-76,spot.y-214+6,410,68),28,Style.WHITE)
		Style.text(s,"The arrows always move, Escape and Start always pause. On a controller,",Rect2(18,618,830,34),21,Style.SOFT)
		Style.text(s,"the four skill moves are on the right stick: up, right, down and left." if note == "" else note,Rect2(18,648,830,36),21 if note == "" else 25,Style.SOFT if note == "" else Style.GOLD))
	var fields := []
	for i in rows.size():
		var spot := _spot(i)
		for pad in ([false,true] if rows[i][3] != null else [false]):
			var n := fields.size()
			var b = a.row("%s. %s"%[rows[i][1],"Controller" if pad else "Keyboard"],spot.x+448+(206 if pad else 0),spot.y+10,190,62,_ask.bind(a,rows[i][0],pad,n),func(s,ink,_active):
				var waits: bool = asking == [rows[i][0],pad]
				var word: String = "..." if waits else Controls.button_name(rows[i][0]) if pad else Controls.key_name(rows[i][0])
				var wide := Style.glyph_width(word,42)
				if waits: Style.text(s,"PRESS",Rect2(0,0,190,62),30,ink,true,Style.CENTRE)
				else: Style.glyph(s,word,Vector2(95-wide*.5,10),42,not pad))
			fields.append(b)
	a.button("Back",930,a.options.panel.bind(a,"buttons"),94,330,72)
	a.button("Standard buttons",930,func():
		Controls.standard()
		a.options.keep()
		note = "Everything is as it was at the beginning."
		open(a),1406,420,72).mark = "swap"
	a.first = fields[clampi(at,0,fields.size()-1)]
	a.first.grab_focus()
	note = ""

func _spot(i: int) -> Vector2:
	# Movement and the camera on the left, everything with a controller button on the right.
	return Vector2(112,264+i*70) if i < 4 else Vector2(112,264+(i-9)*70) if i > 12 else Vector2(962,264+(i-4)*70)

func _ask(a, action: String, pad: bool, n: int) -> void:
	at = n
	asking = [action,pad]
	a.canvas.propagate_call("queue_redraw")

func back(a) -> void:
	if asking.is_empty(): a.options.panel(a,"buttons")
	else: open(a)

## The press that was asked for. Everything else waits until it is over.
func take(a, event: InputEvent) -> bool:
	if asking.is_empty(): return false
	var code := 0
	if event is InputEventKey:
		if not event.pressed or event.echo: return true
		if event.physical_keycode == KEY_ESCAPE:
			open(a)
			return true
		if asking[1]: return true
		code = event.physical_keycode if event.physical_keycode else event.keycode
		if code in Controls.TAKEN:
			note = "This key keeps its job."
			open(a)
			return true
	elif event is InputEventJoypadButton:
		if not event.pressed: return true
		if event.button_index == JOY_BUTTON_START:
			open(a)
			return true
		if not asking[1] or not Controls.PAD_NAMES.has(event.button_index): return true
		code = event.button_index
	elif event is InputEventJoypadMotion:
		if not asking[1] or event.axis not in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT] or event.axis_value < .6: return true
		code = -5 if event.axis == JOY_AXIS_TRIGGER_LEFT else -6
	else: return event is InputEventMouseButton
	if code == 0: return true
	var had := ""
	for r in Controls.LIST: if r[0] != asking[0] and not (asking[1] and r[3] == null) and (Controls.button_of(r[0]) if asking[1] else Controls.key_of(r[0])) == code: had = r[1]
	Controls.assign(asking[0],code,asking[1])
	note = "\"%s\" has taken the old one in exchange."%had if had != "" else ""
	a.options.keep()
	open(a)
	return true
