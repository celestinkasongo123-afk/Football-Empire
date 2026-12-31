extends RefCounted
## What every button does in a match. The arrows, Escape and Start always keep their job, all
## others can be given another key or button on the page in ui/buttons.gd.

## Action, its name, the key, the button of a controller (a trigger is -5 for left, -6 for right)
## and the letters that stand for it in the prompts.
const LIST := [
	["up","Move up",KEY_W,null,"W"],["left","Move left",KEY_A,null,"A"],["down","Move down",KEY_S,null,"S"],["right","Move right",KEY_D,null,"D"],
	["pass_ball","Pass, call for the ball",KEY_J,JOY_BUTTON_A,"A"],["shoot","Shoot, dive",KEY_K,JOY_BUTTON_B,"B"],
	["lob","High ball, slide tackle",KEY_L,JOY_BUTTON_X,"X"],["tackle","Through ball, tackle",KEY_SPACE,JOY_BUTTON_Y,"Y"],
	["sprint","Sprint, power",KEY_SHIFT,JOY_BUTTON_RIGHT_SHOULDER,"RB"],["switch","Send a runner, switch player",KEY_Q,JOY_BUTTON_LEFT_SHOULDER,"LB"],
	["shield","Shield, jockey",KEY_CTRL,-5,"LT"],["skill","Trick, second man",KEY_E,-6,"RT"],
	["camera","Change camera",KEY_C,JOY_BUTTON_BACK,"VIEW"],
	["move1","First skill move",KEY_1,null,"1"],["move2","Second skill move",KEY_2,null,"2"],["move3","Third skill move",KEY_3,null,"3"],["move4","Fourth skill move",KEY_4,null,"4"]]
## On a controller the four moves are on the right stick: up, right, down, left.
const FLICKS := ["RS up","RS right","RS down","RS left"]
const ARROWS := {"left":KEY_LEFT,"right":KEY_RIGHT,"up":KEY_UP,"down":KEY_DOWN}
const CROSS := {"left":JOY_BUTTON_DPAD_LEFT,"right":JOY_BUTTON_DPAD_RIGHT,"up":JOY_BUTTON_DPAD_UP,"down":JOY_BUTTON_DPAD_DOWN}
const PAD_NAMES := {JOY_BUTTON_A:"A",JOY_BUTTON_B:"B",JOY_BUTTON_X:"X",JOY_BUTTON_Y:"Y",JOY_BUTTON_LEFT_SHOULDER:"LB",JOY_BUTTON_RIGHT_SHOULDER:"RB",
	JOY_BUTTON_BACK:"VIEW",JOY_BUTTON_LEFT_STICK:"L3",JOY_BUTTON_RIGHT_STICK:"R3",-5:"LT",-6:"RT"}
const TAKEN := [KEY_ESCAPE,KEY_F11,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]
static var keys := {}	# action to key, only what differs from LIST
static var buttons := {}
static var dead := .2	# how far the stick moves before anybody runs

static func row(action: String) -> Array: return LIST[LIST.find_custom(func(r): return r[0] == action)]
static func key_of(action: String) -> int: return keys.get(action,row(action)[2])
static func button_of(action: String): return buttons.get(action,row(action)[3])

static func install() -> void:
	for r in LIST:
		var action: String = r[0]
		var still: float = dead if ARROWS.has(action) else .4 if action == "skill" else .2
		if InputMap.has_action(action): InputMap.action_erase_events(action)
		else: InputMap.add_action(action)
		InputMap.action_set_deadzone(action,still)
		_key(action,key_of(action))
		if ARROWS.has(action):
			_key(action,ARROWS[action])
			_button(action,CROSS[action])
			var axis := InputEventJoypadMotion.new()
			axis.axis = JOY_AXIS_LEFT_X if action in ["left","right"] else JOY_AXIS_LEFT_Y
			axis.axis_value = -1 if action in ["left","up"] else 1
			InputMap.action_add_event(action,axis)
		elif button_of(action) != null: _button(action,button_of(action))
	if not InputMap.has_action("pause_game"):
		InputMap.add_action("pause_game",.2)
		_key("pause_game",KEY_ESCAPE)
		_button("pause_game",JOY_BUTTON_START)

static func _key(action: String, code: int) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = code
	InputMap.action_add_event(action,key)

static func _button(action: String, code: int) -> void:
	if code < 0:
		var pull := InputEventJoypadMotion.new()
		pull.axis = JOY_AXIS_TRIGGER_LEFT if code == -5 else JOY_AXIS_TRIGGER_RIGHT
		pull.axis_value = 1
		InputMap.action_add_event(action,pull)
		return
	var button := InputEventJoypadButton.new()
	button.button_index = code
	InputMap.action_add_event(action,button)

## Gives an action another key or button. Whoever had it takes the old one.
static func assign(action: String, code: int, pad: bool) -> void:
	var now: Dictionary = {}
	for r in LIST: if not (pad and r[3] == null): now[r[0]] = button_of(r[0]) if pad else key_of(r[0])
	var old: int = now[action]
	for other in now: if other != action and now[other] == code: now[other] = old
	now[action] = code
	var changed := {}
	for other in now: if now[other] != row(other)[3 if pad else 2]: changed[other] = now[other]
	if pad: buttons = changed
	else: keys = changed
	install()

static func standard() -> void:
	keys = {}
	buttons = {}
	install()

## From the settings file. Anything that does not fit is left out.
static func restore(saved_keys, saved_buttons) -> void:
	keys = {}
	buttons = {}
	for part in [[saved_keys,false],[saved_buttons,true]]:
		if not part[0] is Dictionary: continue
		var out := {}
		for action in part[0]:
			if LIST.any(func(r): return r[0] == action and not (part[1] and r[3] == null)) and part[0][action] is int and (PAD_NAMES.has(part[0][action]) if part[1] else part[0][action] > 0 and part[0][action] not in TAKEN): out[action] = part[0][action]
		var used := {}
		for r in LIST:
			if part[1] and r[3] == null: continue
			used[out.get(r[0],r[3 if part[1] else 2])] = true
		# Two jobs on one key would leave one of them without any.
		if used.size() < LIST.filter(func(r): return not (part[1] and r[3] == null)).size(): continue
		if part[1]: buttons = out
		else: keys = out
	install()

# ---- names ----

static func key_name(action: String) -> String:
	var code := key_of(action)
	if code == row(action)[2]: return {KEY_SPACE:"SPACE",KEY_SHIFT:"SHIFT",KEY_CTRL:"CTRL"}.get(code,OS.get_keycode_string(code).to_upper())
	var here := DisplayServer.keyboard_get_label_from_physical(code) if DisplayServer.get_name() != "headless" else code
	return {"SEMICOLON":";","COMMA":",","PERIOD":".","SLASH":"/","APOSTROPHE":"'","BRACKETLEFT":"[","BRACKETRIGHT":"]","MINUS":"-","EQUAL":"="}.get(OS.get_keycode_string(here if here else code).to_upper(),OS.get_keycode_string(here if here else code).to_upper())

static func button_name(action: String) -> String: return PAD_NAMES.get(button_of(action),"?") if row(action)[3] != null else "LS"

## What stands on a button now. `letter` is the one of the standard controller.
static func shown(letter: String, pad: bool) -> String:
	if letter == "LS": return letter if pad else key_name("up")+key_name("left")+key_name("down")+key_name("right")
	for r in LIST.slice(4): if r[4] == letter: return button_name(r[0]) if pad else key_name(r[0])
	return letter

## The same for the keys of the standard layout, as the page with the controls names them.
static func renamed(word: String, pad: bool) -> String:
	if pad: return shown({"View":"VIEW"}.get(word,word),true)
	for r in LIST: if {"SPACE":"Space","SHIFT":"Shift","CTRL":"Ctrl"}.get(OS.get_keycode_string(r[2]).to_upper(),OS.get_keycode_string(r[2])) == word: return word if key_of(r[0]) == r[2] else key_name(r[0])
	return word
