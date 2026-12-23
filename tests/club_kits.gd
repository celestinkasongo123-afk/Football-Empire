extends SceneTree
const U = preload("res://career/universe.gd")
const Kits = preload("res://game/kits.gd")

func _initialize():
	call_deferred("run")

func capture(title):
	var path = OS.get_environment("FE_CAPTURE")
	if path=="": return
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(path+"/"+title+".png")==OK)

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	var seen = {}
	var sourced = 0
	for i in range(36,U.keys.size()):
		var badge = Kits.crest(i)
		assert(badge and not seen.has(U.keys[i]))
		seen[U.keys[i]]=true
		if not badge is AtlasTexture: sourced+=1
	assert(seen.size()==442 and sourced>=12)
	a.selection.choose(a,"quick")
	var urls = {}
	for key in Kits.sources:
		var url = Kits.sources[key].url
		assert(seen.has(key) and not urls.has(url))
		urls[url] = true
	assert(urls.size()>=374)
	var clash = Kits.pair(36,37)
	assert(clash[1].badge_id==37 and clash[1].shirt!=Kits.pair(37,36)[0].shirt)
	await capture("clubs")
	a.selection.leagues(a,0)
	await capture("leagues")
	a.selection.select_league(a,0,4)
	assert(U.locate(a.selection.sides[0])==4)
	a.selection.sides=[U.keys.find("de.borussia-dortmund"),U.keys.find("de.fc-bayern-munchen")]
	a.selection.panel(a)
	await capture("badges")
	a.selection.confirm(a)
	a.game.set_physics_process(false)
	for i in 22:
		var player = a.game.players[i]
		assert(player.strip.mark==Kits.crest(a.match_ids[i/11]))
		# The shirt itself must read that part of the badge sheet.
		var worn = player.outfit.material_override
		assert(worn.get_shader_parameter("mark")!=null and worn.get_shader_parameter("mark_rect").z>0)
	a.leave()
	a.selection.sides=[U.offsets[-1],U.offsets[20]]
	a.selection.choose(a,"quick")
	await capture("egypt")
	a.selection.cycle(a,0,true)
	assert(U.locate(a.selection.sides[0])==3)
	var c = a.career
	c.begin("player",U.ids.find("jp.1"),0)
	assert(c.resume("player") and c.world.size()==23)
	a.global_ui.show_panel(a,0)
	await capture("japan")
	c.begin("player",3,0)
	for key in U.EXTRA: c.world.erase(key)
	c._save()
	assert(c.resume("player") and c.world.size()==23 and c.squad()[9].id==10)
	print("442 club marks, ",sourced+Kits.sources.size()," sourced badges, kit binding, menu wrap, Japan save and 14-league migration passed")
	quit()
