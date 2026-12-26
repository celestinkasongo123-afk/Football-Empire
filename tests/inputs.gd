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
	assert(g.passes[0]==0 and g.footwork.weighing.key=="lob","Held it goes further")
	press = press.duplicate()
	press.pressed = false
	Input.parse_input_event(press)
	Input.flush_buffered_events()
	await physics_frame
	await physics_frame
	assert(g.passes[0]==0 and g.footwork.busy(g.controlled),"The swing before the kick")
	for tick in 20: await physics_frame
	assert(g.passes[0]==1 and g.flight.y>0 and g.lofted)
	g.kickoff(0)
	await physics_frame
	key = InputEventKey.new()
	key.physical_keycode = KEY_K
	key.pressed = true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	# Held, the button fills the power bar. Let go, the shot follows within a third of a second.
	for tick in 20: await physics_frame
	assert(g.shots[0]==0 and g.footwork.power()>.2 and g.footwork.power()<.6)
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	for tick in 20: await physics_frame
	assert(g.shots[0]==1 and g.flight.x>10)
	print("Keyboard and synthetic gamepad checks passed")
	quit()
