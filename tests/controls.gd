extends SceneTree
# Buttons that can be given away, the page for it, hints that follow, and the difficulty.
const Controls := preload("res://game/controls.gd")
const Match := preload("res://game/match.gd")
var a

func _initialize(): run.call_deferred()

func key(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	return e

func pad(code: int) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = code
	e.pressed = true
	return e

func run():
	a = load("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	# As before without any changes.
	for row in Controls.LIST:
		assert(key(row[2]).is_action(row[0]) and InputMap.action_get_events(row[0]).size() == (4 if Controls.ARROWS.has(row[0]) else 1 if row[3] == null else 2),row[0])
	assert(key(KEY_LEFT).is_action("left") and key(KEY_ESCAPE).is_action("pause_game") and pad(JOY_BUTTON_START).is_action("pause_game"))
	assert(Controls.shown("A",false) == "J" and Controls.shown("A",true) == "A" and Controls.shown("LS",false) == "WASD")
	# The page takes the next press and the two actions change places.
	a.options.panel(a,"buttons")
	a.options.change(a,"buttons")
	assert(a.page == "buttons")
	a.buttons_ui._ask(a,"pass_ball",false,4)
	a._input(key(KEY_K))
	assert(key(KEY_K).is_action("pass_ball") and key(KEY_J).is_action("shoot") and not key(KEY_J).is_action("pass_ball"))
	assert(Controls.shown("A",false) == "K" and Controls.shown("B",false) == "J" and Controls.renamed("J",false) == "K" and Controls.renamed("Space",false) == "Space")
	# Somebody else's key stays where it is, a free one is simply taken.
	a.buttons_ui._ask(a,"lob",false,0)
	a._input(key(KEY_ESCAPE))
	assert(a.page == "buttons" and Controls.key_of("lob") == KEY_L)
	a.buttons_ui._ask(a,"lob",false,0)
	a._input(key(KEY_UP))
	assert(Controls.key_of("lob") == KEY_L)
	a.buttons_ui._ask(a,"lob",false,0)
	a._input(key(KEY_H))
	assert(Controls.key_of("lob") == KEY_H and Controls.shown("X",false) == "H")
	# The controller, a trigger among them.
	a.buttons_ui._ask(a,"sprint",true,0)
	var pull := InputEventJoypadMotion.new()
	pull.axis = JOY_AXIS_TRIGGER_RIGHT
	pull.axis_value = 1.0
	a._input(pull)
	assert(pull.is_action("sprint") and pad(JOY_BUTTON_RIGHT_SHOULDER).is_action("skill") and Controls.shown("RB",true) == "RT" and Controls.shown("RT",true) == "RB")
	a.guide(a.title)
	# Kept in the file, and nonsense in it does no harm.
	a.options.panel(a,"deadzone")
	a.options.change(a,"deadzone",true,1)
	assert(is_equal_approx(InputMap.action_get_deadzone("left"),.3) and a.options.values().buttons == "Your own")
	Controls.standard()
	assert(key(KEY_J).is_action("pass_ball"))
	a.options.restore(a)
	assert(key(KEY_K).is_action("pass_ball") and Controls.button_of("sprint") == -6 and Controls.key_of("lob") == KEY_H)
	Controls.restore({"pass_ball":KEY_K,"nobody":4,"shoot":"x"},{"up":3,"pass_ball":999})
	assert(Controls.keys.is_empty() and Controls.buttons.is_empty() and key(KEY_J).is_action("pass_ball"),"two actions on one key are not accepted")
	Controls.restore(null,7)
	# Prompts of the menus keep Enter and Escape.
	var bar = a.home.Prompts.new()
	Controls.assign("pass_ball",KEY_P,false)
	assert(bar.word("A") == "ENTER" or a.home.Prompts.pad)
	bar.names = {"A":"J"}
	a.home.Prompts.pad = false
	assert(bar.word("A") == "P")
	bar.free()
	a.buttons_ui.open(a)
	a.buttons_ui.back(a)
	assert(a.page == "settings")
	Controls.standard()
	hardness()
	print("Buttons, the page for them, hints, dead zone and difficulty passed")
	quit()

func hardness():
	var seen := []
	for level in 5:
		a.options.difficulty = level
		a.options.apply(a)
		assert(Match.hardness == level)
		a.selection.sides = [40,41]
		a.start_game("quick")
		var g = a.game
		seen.append([g.attributes[14].defending,g.attributes[3].defending,g.running_speed(14,true,false),g.rigor(20)])
		a.leave()
	for level in 4:
		assert(seen[level+1][0] > seen[level][0] and seen[level+1][1] == seen[level][1] and seen[level+1][2] > seen[level][2] and seen[level+1][3] < seen[level][3])
	a.options.difficulty = 2
	a.options.apply(a)
	# Drills are the same for everybody.
	a.options.difficulty = 4
	a.options.apply(a)
	a.start_game("practice defending")
	assert(a.game.rigor(12) == a.game.rigor())
	a.leave()
	assert(a.options.values().difficulty == "Legend")
