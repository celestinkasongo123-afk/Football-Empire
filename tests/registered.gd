extends SceneTree
const U = preload("res://career/universe.gd")
const R = preload("res://career/registrations.gd")
func _initialize():
	call_deferred("run")
func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c = a.career
	assert(a.score_codes("Real Madrid CF","Real Sociedad")==["RMA","RSO"])
	var id = U.keys.find("es.real-madrid-cf")
	a.selection.kind="player"
	a.selection.sides=[id,0]
	a.selection.panel(a)
	await capture("mixed")
	a.selection.players(a,1)
	await capture("registered")
	var star = R.plan("es.real-madrid-cf",true).find_key(R.card("Q21621995"))
	a.selection.start_registered(a,id,star)
	assert(c.squad()[9].uid=="Q21621995" and c.squad()[9].id==10)
	await capture("existing")
	a.selection.biography(a)
	await capture("playerfile")
	var seen = {}
	for league in [c]+c.world.values():
		for team in league.rosters:
			for p in team:
				if p.has("uid"):
					assert(not seen.has(p.uid))
					seen[p.uid]=true
	assert(seen.size()>700)
	print("%d real players placed"%seen.size())
	a.hub("Squad")
	await capture("roster")
	a.options.change(a,"length",false)
	a.start_game("player")
	assert(a.game.duration_seconds==360 and a.game.lineup[9].uid=="Q21621995")
	var shirts = []
	for p in a.game.lineup.slice(0,11):
		assert(p.shirt not in shirts)
		shirts.append(p.shirt)
	await capture("broadcast64")
	a.leave()
	c.simulate()
	assert(c.resume("player") and c.squad()[9].uid=="Q21621995" and c.legacy.lifetime[10].apps==1)
	c.begin("manager",U.locate(id),id-U.offsets[U.locate(id)])
	assert(c.squad()[R.plan("es.real-madrid-cf").find_key(R.card("Q21621995"))].uid=="Q21621995")
	print("Unique source IDs, existing pro, match, duration, lineup, legacy and reload passed")
	quit()
func capture(title):
	var path = OS.get_environment("FE_CAPTURE")
	if path=="": return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path+"/"+title+".png")
