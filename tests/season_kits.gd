extends SceneTree

# Season kits, sponsors, the launch screen and a manager's sponsor choice.
const K = preload("res://game/kits.gd")

func _initialize(): call_deferred("run")

func capture(name):
	if OS.get_environment("FE_CAPTURE")=="": return
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(OS.get_environment("FE_CAPTURE")+"/"+name+".png")==OK)

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	var U = a.career.Universe
	assert(K.brand(0).has("rect") and K.makers().size()==6)
	var brands = K.trade.brands
	assert(brands.size()>=690 and brands.filter(func(b): return b.big).size()==36)
	for b in brands: assert(ResourceLoader.exists("res://art/sponsors_%d.png"%int(b.sheet)) and (b.big or b.home.size()>0 or b.trade!=""))
	var patterns = {}
	var origins = {}
	var changed := 0
	var terms_seen := 0
	for id in range(36,U.keys.size()):
		assert(K._palette(id).home.size()==4)
		for year in range(1,7):
			var strips = K.season_set(id,year)
			assert(strips.size()==3)
			for i in 3:
				var kit = strips[i]
				# One idea per shirt: a strong design never meets extra lines or a V neck.
				if kit.pattern in K.FEATURES: assert(kit.piping==0 and kit.weave==0)
				if kit.loud or kit.raglan: assert(kit.neck!=1)
				assert(K._reads(kit.print,kit.shirt)>=3.0)
				patterns[kit.pattern] = true
				origins[kit.origin] = origins.get(kit.origin,0)+1
				assert(kit.pattern in preload("res://world/athlete_look.gd").PATTERNS and kit.badge_id==id and kit.season==year)
				for j in i: assert(K.distance(kit.shirt,strips[j].shirt)>.30,U.keys[id])
			# The home shirt keeps the club's colour every year.
			assert(strips[0].shirt==K.season_set(id,1)[0].shirt)
			var deal = K.deal(id,year)
			assert(deal.brand in range(brands.size()) and deal.since<=year and deal.until>=year and deal.signed<=year)
			if year>1:
				terms_seen += 1
				var before = K.deal(id,year-1)
				if deal.since==year:
					changed += 1
					assert(deal.before==before.brand and deal.brand!=before.brand)
				else: assert(deal.brand==before.brand)
	print("Designs ",patterns.size(),"   colours ",origins,"   new sponsor in %.0f%% of seasons"%(100.0*changed/terms_seen))
	assert(patterns.size()>=25 and origins.past>500 and origins.new>500 and origins.now>150)
	assert(changed>terms_seen/12 and changed<terms_seen/3)
	# Local companies back one club at a time, big ones a single club in a league.
	var shared := {}
	for year in [1,2,4,8]:
		var local := {}
		var leagues := {}
		for id in range(36,U.keys.size()):
			var n: int = K.deal(id,year).brand
			if brands[n].big:
				var spot = "%d %d"%[U.locate(id),n]
				assert(not leagues.has(spot),spot)
				leagues[spot] = true
				shared[n] = shared.get(n,0)+1
			else:
				assert(not local.has(n),brands[n].name)
				local[n] = true
				assert(brands[n].home[0]==U.keys[id].get_slice(".",0))
		print("Season ",year,": ",leagues.size()," clubs with a big sponsor, ",local.size()," with a local one")
	assert(shared.values().max()>=8)
	var stars := 0
	for key in ["es.real-madrid-cf","en.manchester-city-fc","de.fc-bayern-munchen","en.arsenal-fc","fr.paris-saint-germain-fc","es.fc-barcelona"]:
		if brands[K.deal(U.keys.find(key),1).brand].big: stars += 1
	assert(stars>=5)
	# The same season always gives the same kits.
	var real = U.keys.find("es.real-madrid-cf")
	var first = K.season_set(real,5).duplicate(true)
	K.sets.clear()
	assert(first==K.season_set(real,5))
	var seen = {}
	for year in range(1,13):
		for i in [1,2]: seen[K.shade(K.season_set(real,year)[i].shirt)] = true
	print("Real Madrid change colours over 12 seasons: ",", ".join(PackedStringArray(seen.keys())))
	assert(seen.has("Purple") and seen.size()>=8)

	# Visitors change when shirts are alike, and wear their own kit to do it.
	var alike := 0
	for n in range(36,U.keys.size()-1,7):
		var pair = K.pair(n,n+1)
		assert(K.distance(pair[0].shirt,pair[1].shirt)>=.65)
		if pair[1].shirt!=K.strip(n+1,0).shirt: alike += 1
	assert(alike>5)

	# Career: new season, launch once, kits on the pitch, sponsor on the shirt.
	var c = a.career
	var league = U.locate(real)
	c.begin("player",league,real-U.offsets[league],false)
	a.hub()
	assert(a.page=="hub" and K.season==1)
	while c.season==1: c.simulate()
	assert(c.legacy.news.any(func(row): return "unveil their new kits" in row.text))
	c.legacy.summer_seen = c.season	# the summer has its own suite
	c.legacy.gala_seen = "%d league"%c.season	# and so have the award nights
	a.hub()
	assert(a.page=="launch" and K.season==2 and a.first.has_focus() and a.launch.models.size()==3)
	await capture("launch")
	a.launch.browse(1)
	assert(a.page=="launch" and a.launch.team!=c.club_id)
	a.launch.done()
	assert(a.page=="hub")
	a.hub()
	assert(a.page=="hub" and c.resume("player") and c.legacy.launch==2)
	a.start_game("player",true)
	if is_instance_valid(a.game):
		var strip = a.game.players[0].strip
		assert(strip.sponsor_rect==K.brand(K.deal(a.match_ids[0],2).brand).rect)
		a.leave()
	a.selection.choose(a,"quick")
	assert(K.season==1)

	# Manager: choose between three offers when the deal has run out.
	var club := -1
	for n in range(U.offsets[3],U.offsets[4]):
		if K.deal(n,2).signed==2:
			club = n
			break
	assert(club>=0)
	c.begin("manager",3,club-U.offsets[3],false)
	while c.season==1:
		c.Office.of(c).confidence = 80.0	# the board has its own suite
		c.simulate()
	a.hub()
	var offers = K.proposals(club,2,c._strength(c.club_id))
	assert(a.page=="launch" and offers.size()==3 and offers[0].brand==K.deal(club,1).brand)
	assert(offers.all(func(o): return o.payment>0 and o.seasons in range(1,5)) and offers[1].brand!=offers[2].brand)
	await capture("sponsor_offers")
	var cash = c.budgets[c.club_id]
	a.launch.sign(offers[1])
	assert(c.budgets[c.club_id]==mini(30000000,cash+offers[1].payment))
	assert(K.deal(club,2).brand==offers[1].brand and K.deal(club,2).before==offers[0].brand and K.proposals(club,2,75).is_empty())
	assert(K.season_set(club,2)[0].sponsor==offers[1].brand)
	a.launch.done()
	assert(c.resume("manager") and c.legacy.sponsors.values()[0][0][1]==offers[1].brand)
	a.hub()
	assert(K.deal(club,1+offers[1].seasons).brand==offers[1].brand)
	print("Six seasons of kits for 442 clubs, clash kits, launch, news, match shirt and sponsor signing passed")
	quit()
