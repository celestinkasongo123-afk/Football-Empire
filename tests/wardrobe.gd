extends SceneTree
const K = preload("res://game/kits.gd")
func _initialize(): call_deferred("run")
func capture(name):
	if OS.get_environment("FE_CAPTURE")=="": return
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(OS.get_environment("FE_CAPTURE")+"/"+name+".png")==OK)
func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	for id in range(36,a.career.Universe.keys.size()):
		var rows = []
		for i in 3:
			var k = K.strip(id,i)
			assert(k.badge_id==id and k.shirt not in rows)
			rows.append(k.shirt)
	a.start_game("quick",true)
	var w = a.wardrobe
	var event = InputEventJoypadButton.new()
	event.pressed = true
	event.button_index = JOY_BUTTON_DPAD_UP
	assert(a.pad.handle(a,event))
	event.button_index = JOY_BUTTON_A
	assert(a.pad.handle(a,event) and a.page=="wardrobe")
	assert(a.pad.handle(a,event) and w.draft[0]==0)
	w.cycle(a,1)
	w.apply(a)
	assert(a.page=="wardrobe")
	await capture("clash")
	w.cycle(a,0)
	w.cycle(a,0)
	assert(w.draft==[2,0])
	await capture("strips")
	w.toggle(a)
	await capture("keepers")
	w.apply(a)
	assert(a.page=="preview" and a.game.kits==w.pair)
	w.open(a)
	assert(w.draft==[2,0])
	w.cycle(a,1)
	a.preview_match()
	assert(a.game.kits[1].shirt==K.strip(37,0).shirt)
	a.hud()
	for i in 180: a.game._physics_process(1.0/60)
	await capture("match")
	a.leave()
	a.career.begin("player",3,0)
	a.start_game("player",true)
	assert(w.chosen==[-1,-1])
	var before = a.game.lineup.duplicate(true)
	w.open(a)
	w.apply(a)
	assert(a.page=="preview" and before==a.game.lineup)
	print("442 three-strip sets, clash guard, keeper preview, apply, cancel, reset and career lineups passed")
	quit()
