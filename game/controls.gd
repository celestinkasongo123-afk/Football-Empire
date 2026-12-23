extends RefCounted

static func install():
	var actions = {
		"left":[KEY_A,JOY_BUTTON_DPAD_LEFT,KEY_LEFT],
		"right":[KEY_D,JOY_BUTTON_DPAD_RIGHT,KEY_RIGHT],
		"up":[KEY_W,JOY_BUTTON_DPAD_UP,KEY_UP],
		"down":[KEY_S,JOY_BUTTON_DPAD_DOWN,KEY_DOWN],
		"sprint":[KEY_SHIFT,JOY_BUTTON_RIGHT_SHOULDER],
		"pass_ball":[KEY_J,JOY_BUTTON_A], "shoot":[KEY_K,JOY_BUTTON_B],
		"lob":[KEY_L,JOY_BUTTON_X], "tackle":[KEY_SPACE,JOY_BUTTON_Y],
		"switch":[KEY_Q,JOY_BUTTON_LEFT_SHOULDER], "camera":[KEY_C,JOY_BUTTON_BACK],
		"pause_game":[KEY_ESCAPE,JOY_BUTTON_START]
	}
	for action in actions:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action,0.2)
		var keys = actions[action]
		for index in keys.size():
			if index == 1:
				var button = InputEventJoypadButton.new()
				button.button_index = keys[index]
				InputMap.action_add_event(action,button)
			else:
				var key = InputEventKey.new()
				key.physical_keycode = keys[index]
				InputMap.action_add_event(action,key)
	if not InputMap.has_action("shield"):
		InputMap.add_action("shield",0.2)
		var ctrl := InputEventKey.new()
		ctrl.physical_keycode = KEY_CTRL
		InputMap.action_add_event("shield",ctrl)
		var trigger := InputEventJoypadMotion.new()
		trigger.axis = JOY_AXIS_TRIGGER_LEFT
		trigger.axis_value = 1
		InputMap.action_add_event("shield",trigger)
	if not InputMap.has_action("skill"):
		InputMap.add_action("skill",0.4)
		var turn := InputEventKey.new()
		turn.physical_keycode = KEY_E
		InputMap.action_add_event("skill",turn)
		var pull := InputEventJoypadMotion.new()
		pull.axis = JOY_AXIS_TRIGGER_RIGHT
		pull.axis_value = 1
		InputMap.action_add_event("skill",pull)
	for i in 4:
		var axis = InputEventJoypadMotion.new()
		axis.axis = JOY_AXIS_LEFT_X if i < 2 else JOY_AXIS_LEFT_Y
		axis.axis_value = -1 if i%2 == 0 else 1
		InputMap.action_add_event(["left","right","up","down"][i],axis)
