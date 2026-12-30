extends SceneTree

func _initialize():
	call_deferred("run")

func press(index):
	for state in [true,false]:
		var e = InputEventJoypadButton.new()
		e.button_index = index
		e.pressed = state
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func axis(value):
	var e = InputEventJoypadMotion.new()
	e.axis = JOY_AXIS_LEFT_X
	e.axis_value = value
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	var first = a.first
	axis(.21)
	assert(first.has_focus())
	axis(.91)
	assert(root.gui_get_focus_owner().photo==2)
	axis(0)
	press(JOY_BUTTON_DPAD_DOWN)
	assert(root.gui_get_focus_owner().photo==1)
	press(JOY_BUTTON_DPAD_UP)
	assert(root.gui_get_focus_owner().photo==2)
	press(JOY_BUTTON_DPAD_LEFT)
	assert(first.has_focus())
	press(JOY_BUTTON_A)
	assert(a.page=="select")
	press(JOY_BUTTON_A)
	assert(a.page=="leagues")
	press(JOY_BUTTON_DPAD_RIGHT)
	press(JOY_BUTTON_A)
	assert(a.selection.sides[0]==56)
	press(JOY_BUTTON_DPAD_DOWN)
	press(JOY_BUTTON_A)
	assert(a.page=="picker")
	press(JOY_BUTTON_B)
	assert(a.page=="select" and a.selection.sides[0]==56)
	press(JOY_BUTTON_RIGHT_SHOULDER)
	assert(a.selection.sides[0]==57)
	press(JOY_BUTTON_DPAD_DOWN)
	press(JOY_BUTTON_A)
	assert(a.page=="profile" and a.career.league_id==4 and a.career.club_id==1)
	var old = a.creator.value.shade
	press(JOY_BUTTON_DPAD_RIGHT)
	press(JOY_BUTTON_DPAD_LEFT)
	assert(a.creator.value.shade==old)
	# The pop-up is steered with the pad as well.
	press(JOY_BUTTON_A)
	assert(a.page=="picker")
	press(JOY_BUTTON_DPAD_RIGHT)
	press(JOY_BUTTON_A)
	assert(a.page=="profile" and a.creator.value.shade==old+1)
	press(JOY_BUTTON_B)
	assert(a.page=="title" and not FileAccess.file_exists("user://player.career"))
	press(JOY_BUTTON_DPAD_RIGHT)
	press(JOY_BUTTON_DPAD_DOWN)
	press(JOY_BUTTON_A)
	assert(a.page=="select" and a.selection.kind=="quick")
	press(JOY_BUTTON_DPAD_DOWN)
	press(JOY_BUTTON_DPAD_DOWN)
	press(JOY_BUTTON_A)
	assert(a.page=="preview")
	var e = InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_A
	e.pressed = true
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	assert(a.page=="match")
	await physics_frame
	await physics_frame
	assert(a.game.passes[0]==0)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	press(JOY_BUTTON_START)
	assert(a.page=="pause")
	press(JOY_BUTTON_DPAD_DOWN)
	press(JOY_BUTTON_A)
	assert(a.page=="guide")
	press(JOY_BUTTON_B)
	assert(a.page=="pause")
	a.leave()
	print("Menu A/B, D-pad, stick, dead zone and Start passed")
	quit()
