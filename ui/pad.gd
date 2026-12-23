extends RefCounted

const SIDES = {JOY_BUTTON_DPAD_LEFT:SIDE_LEFT, JOY_BUTTON_DPAD_UP:SIDE_TOP,
	JOY_BUTTON_DPAD_RIGHT:SIDE_RIGHT, JOY_BUTTON_DPAD_DOWN:SIDE_BOTTOM}
var stick := Vector2.ZERO
var held := -1
var repeat_in := 0.0

static func hover(event,button):
	if event is InputEventMouseMotion and event.relative.length_squared()>0:
		button.grab_focus()

func reset():
	stick = Vector2.ZERO
	held = -1

func focus(a):
	var current = a.get_viewport().gui_get_focus_owner()
	if current and a.canvas.is_ancestor_of(current):
		return current
	for item in a.canvas.get_children():
		if item is Button and not item.disabled and item.is_visible_in_tree():
			item.grab_focus()
			return item
	return null

func step(a,side):
	var current = focus(a)
	if current and side in [SIDE_LEFT,SIDE_RIGHT] and current.get("sideways"):
		current.nudge.call(-1 if side==SIDE_LEFT else 1)
		return
	if current:
		var next = current.find_valid_focus_neighbor(side)
		if next:
			next.grab_focus()

func tick(a,delta):
	if held>=0:
		repeat_in-=delta
		if repeat_in<=0:
			repeat_in = .155
			step(a,held)

func handle(a,event):
	if a.page in ["match","replay"]:
		return false
	var side = -1
	if event is InputEventJoypadMotion:
		if event.axis not in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
			return false
		stick[event.axis] = event.axis_value
		var magnitude = maxf(absf(stick.x),absf(stick.y))
		if magnitude < .35:
			held = -1
		if magnitude < .63:
			return true
		if absf(stick.x)>absf(stick.y):
			side = SIDE_LEFT if stick.x<0 else SIDE_RIGHT
		else:
			side = SIDE_TOP if stick.y<0 else SIDE_BOTTOM
	elif event is InputEventJoypadButton:
		if event.button_index==JOY_BUTTON_A:
			if event.pressed:
				var current = focus(a)
				if current is Button and not current.disabled:
					current.pressed.emit()
				elif current is LineEdit:
					current.text_submitted.emit(current.text)
			return true
		if not SIDES.has(event.button_index):
			return false
		side = SIDES[event.button_index]
		if not event.pressed:
			if held==side:
				held = -1
			return true
	else:
		return false
	if side!=held:
		held = side
		repeat_in = .38
		step(a,side)
	return true
