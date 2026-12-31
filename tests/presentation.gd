extends SceneTree
const U = preload("res://career/universe.gd")
const K = preload("res://game/kits.gd")
func _initialize():
	call_deferred("run")
func capture(name):
	var dir = OS.get_environment("FE_CAPTURE")
	if dir=="": return
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(dir+"/"+name+".png")==OK)

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	assert(a.score_codes("CA Osasuna","FC Barcelona")==["OSA","BAR"])
	var cuts = {}
	var styles = {}
	for id in range(36,U.keys.size()):
		var kit = K.pair(id,36)[0]
		cuts[kit.cut] = true
		styles[kit.pattern] = true
	assert(cuts.size()==5 and styles.size()>=16)
	for d in range(3,U.ids.size()):
		a.match_ids = [U.offsets[d],U.offsets[d]+1]
		assert(a.LeagueStyle.PALETTES.has(U.ids[d]))
		a.career.league_id = d
		assert(a.LeagueStyle.resolve(a).key==U.ids[d])
	for key in ["en.1","de.1","es.1","jp.1"]:
		var d = U.ids.find(key)
		a.selection.sides = [U.offsets[d],U.offsets[d]+1]
		if key=="de.1": a.selection.sides=[U.keys.find("de.borussia-dortmund"),U.keys.find("de.fc-bayern-munchen")]
		a.selection.choose(a,"quick")
		await capture(key+"-kits")
		a.selection.confirm(a)
		a.game.set_physics_process(false)
		a.hud()
		for p in a.game.players:
			# Shirt, shorts and badge are printed on one surface.
			var cloth = p.outfit.material_override
			assert(cloth.get_shader_parameter("cut")==p.strip.cut and p.strip.cut in range(5))
			assert(cloth.get_shader_parameter("letters")!=null and cloth.get_shader_parameter("mark")!=null)
		a.game.minute = 32.5
		a.game.home = 2
		a.game.away = 1
		a._process(0)
		assert(a.brand.key==key and a.clock_label.text=="32:30" and a.score.text=="2  –  1")
		assert(a.board.time=="32:30" and a.board.goals==[2,1] and a.board.joy>0)
		# Use live opening play for the capture after checking the scripted score.
		a.game.minute = 0
		a.game.home = 0
		a.game.away = 0
		if OS.get_environment("FE_CAPTURE")!="":
			for tick in 300: a.game._physics_process(1.0/60)
			a._process(0)
		await capture(key+"-match")
		a.leave()
		a.career.begin("manager",d,0,false)
		a.hub()
		assert(a.brand.key==key)
		await capture(key+"-hub")
		a.hub("League")
		assert(a.brand.key==key)
		a.title()
		assert(a.brand.is_empty())
	print("10 shirts, 5 shorts, 24 league palettes and their scoreboards passed")
	quit()
