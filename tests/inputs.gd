extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	app.start_game("quick")
	var g = app.game
	await physics_frame
	var key = InputEventKey.new()
	key.physical_keycode = KEY_C
	key.keycode = KEY_C
	key.pressed = true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	await physics_frame
	await physics_frame
	assert(g.camera_name=="Chase")
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	var press = InputEventJoypadButton.new()
	press.button_index = JOY_BUTTON_X
	press.pressed = true
	Input.parse_input_event(press)
	Input.flush_buffered_events()
	await physics_frame
	await physics_frame
	assert(g.passes[0]==1 and g.flight.y>2)
	press = press.duplicate()
	press.pressed = false
	Input.parse_input_event(press)
	Input.flush_buffered_events()
	g.kickoff(0)
	await physics_frame
	key = InputEventKey.new()
	key.physical_keycode = KEY_K
	key.pressed = true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	await physics_frame
	await physics_frame
	assert(g.shots[0]==1 and g.flight.x>10)
	print("Keyboard and synthetic gamepad checks passed")
	quit()
