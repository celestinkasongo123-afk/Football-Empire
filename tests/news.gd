extends SceneTree
const Newsroom = preload("res://career/newsroom.gd")
const Album = preload("res://career/album.gd")
const Feed = preload("res://career/feed.gd")
const Pictures = preload("res://ui/pictures.gd")
const Poses = preload("res://ui/poses.gd")
const Desk = preload("res://ui/photo_desk.gd")

func _initialize():
	run.call_deferred()

func begin(mode := "player"):
	var c = preload("res://career/career.gd").new()
	var at = c.Universe.ids.find("en.1")
	c.begin(mode,at,c.Universe.lists[at].find("en.arsenal-fc"),false)
	if mode=="player": c.set_origin(6,"Right","England","ST",22,80)
	return c

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	_sentences()
	_book()
	_album()
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	for mode in ["player","manager"]: _season(a,mode)
	_posts(a)
	await _pages(a)
	await _match(a)
	a.queue_free()
	await process_frame
	print("News: every kind of story, articles without gaps, pictures for all of them, two leagues of news, album, posts, newspapers and the way from the pitch to the front page passed")
	quit()

# Every sentence the career writes is understood, also in careers of older versions.
func _sentences():
	var c = begin()
	for row in [["Arsenal FC  3–1  Everton FC     •     Idris Werner leads Arsenal FC with a 8.4 rating.","report_win",{"p":"Idris Werner","o":"Everton FC","s":"3–1"}],
		["Arsenal FC  0–0  Everton FC     •     Idris Werner leads Arsenal FC with a 6.4 rating.","report_draw",{}],["Arsenal FC  0–2  Everton FC     •     Idris Werner leads Arsenal FC with a 6.0 rating.","report_loss",{}],
		["Arsenal FC win the league. Idris Werner takes Player of the Season for Arsenal FC.","champion",{"c":"Arsenal FC","p":"Idris Werner"}],["Arsenal FC win the league. Idris Werner of Everton FC has the best figures of the season.","champion",{"c":"Arsenal FC","p":"Idris Werner","o":"Everton FC"}],["Idris Werner scores 3 against Everton FC for Arsenal FC.","hattrick",{"n":"3","c":"Arsenal FC"}],
		["Idris Werner has scored in 6 straight matches for Arsenal FC.","streak",{"n":"6"}],["Idris Werner reaches 50 league goals against Everton FC.","milestone",{"n":"50"}],["Idris Werner makes a senior league debut against Everton FC.","debut",{}],
		["Idris Werner scores on the opening day for Arsenal FC against Everton FC.","opener",{}],["Idris Werner makes league appearance number 100 for Arsenal FC.","apps",{"n":"100"}],["Idris Werner commits to Arsenal FC until 2029.","signing",{"n":"2029"}],
		["Idris Werner leaves Everton FC and joins Arsenal FC on a free transfer.","freemove",{"o":"Everton FC"}],["Idris Werner will join Everton FC on a free transfer in the summer.","freemove",{}],["Everton FC are tracking Idris Werner after 8 academy appearances.","interest",{"c":"Everton FC"}],
		["Idris Werner called up for England against France in the World Cup.","called",{"c":"England","o":"France"}],["Idris Werner lifts the FA Cup with Arsenal FC!","cupwin",{"t":"FA Cup","p":"Idris Werner"}],["Arsenal FC wins the FA Cup against Everton FC on penalties.","cupwin",{"t":"FA Cup","o":"Everton FC"}],
		["Arsenal FC lose the FA Cup final to Everton FC.","cuplost",{"o":"Everton FC"}],["Arsenal FC knock Everton FC out of the FA Cup after extra time and reach the quarter-final.","cupnext",{"o":"Everton FC","t":"FA Cup","d":"quarter-final"}],
		["Arsenal FC are out of the FA Cup. Everton FC go through.","cupout",{"t":"FA Cup","o":"Everton FC"}],["Arsenal FC finish 7th in the Champions League and go straight to the round of 16.","phase",{"t":"Champions League"}],["Arsenal FC are out of the Champions League after the first phase.","phase",{"t":"Champions League"}],
		["Arsenal FC will meet Everton FC in the FA Cup.","draw",{"t":"FA Cup"}],["Idris Werner is the new captain of Arsenal FC.","captain",{}],["Idris Werner is no longer captain of Arsenal FC.","decaptain",{}],["Idris Werner is out for 3 rounds. Diagnosis: hamstring strain.","injured",{"d":"3 rounds","t":"hamstring strain"}],
		["Idris Werner is suspended for the next match. Red card.","banned",{}],["Idris Werner scores in the North London derby. Supporters remember names like that.","derby_goal",{"t":"the North London derby"}],["Arsenal FC unveil their new kits, with navy away and lime as third colour.","kits",{}],
		["Arsenal FC win the Academy Cup!","youth",{}],["Something nobody has thought of.","other",{}]]:
		var facts = Newsroom.read(c,{"text":row[0],"season":1,"week":1})
		assert(facts.kind==row[1],"%s is %s"%[row[0],facts.kind])
		for key in row[2]: assert(facts[key]==row[2][key],"%s: %s is %s"%[row[0],key,facts[key]])
		_check(c,{"text":row[0],"season":1,"week":1})

func _check(c, item: Dictionary):
	var art = Newsroom.article(c,item)
	for line in [art.title,art.lead,art.kicker,art.outlet,art.writer]+art.body:
		assert(line!="" and "{" not in line and "  •   ." not in line and not line.begins_with(" "),"%s: %s"%[item.text,line])
	assert(art.title.length()<90,art.title)

# All scenes of the script can be photographed.
func _book():
	Newsroom._load()
	assert(Newsroom.book.size()>=45)
	var words = []
	for kind in Newsroom.book:
		var plan = Newsroom.book[kind]
		assert(plan.title.size()>0 and plan.lead.size()>0 and plan.scene.size()>0,kind)
		words.append_array(plan.scene+plan.extra)
	for kind in Feed.POSTS:
		if not kind.begins_with("back."):
			assert(Feed.PICS.has(kind),"No picture for "+kind)
			for what in Feed.PICS[kind]: if what not in ["","match","score","score2","star","stat","table","next"]: words.append(what)
	var source = FileAccess.get_file_as_string("res://ui/poses.gd")
	for line in words:
		var part = line.split(" ",false)
		if part[0] not in ["*","ground"]:
			assert(["%s","half_%s","full_%s"].any(func(f): return ResourceLoader.exists("res://art/photos/"+f%part[0]+".webp")),"No picture of "+line)
		if part.size()==1: continue
		assert(Desk.VIEWS.has(part[1]) and part.size()>=3,line)
		for pose in part[2].replace("/","+").split("+",false): assert(pose=="duel" or Poses.MOVES.has(pose) or "\"%s\""%pose in source,"No pose "+pose)
	for type in preload("res://world/bowl.gd").GROUNDS: assert(ResourceLoader.exists("res://art/photos/ground_%s.webp"%type.to_lower()),type)

func _photo(kind: String, weight: int, more := {}) -> Dictionary:
	return {"image":Image.create_empty(96,54,false,Image.FORMAT_RGB8),"kind":kind,"weight":weight,"minute":12.0,"i":9}.merged(more)

func _album():
	var c = begin()
	var rows = Album.store(c,[_photo("joy",100),_photo("strike",80)],{"match":"Arsenal FC 1–0 Everton FC"})
	Album.wait()
	assert(rows.size()==2 and Album.list(c).size()==2 and FileAccess.file_exists(Album.path(c,rows[0].file)) and rows[0].match!="")
	assert(Image.load_from_file(Album.path(c,rows[0].file)).get_size()==Vector2i(96,54))
	# Ordinary pictures make room, great moments stay.
	for i in 40: Album.store(c,[_photo("strike",10+i%5),_photo("ground",5)])
	Album.wait()
	var files = Array(DirAccess.get_files_at(Album.folder(c)))
	assert(Album.list(c).size()==Album.KEEP and files.size()==Album.KEEP and Album.list(c).any(func(r): return r.weight==100))
	assert(Album.find(c,c.season,c.week).weight==100)
	# Another career in the same place starts with an empty album, other files are left alone.
	var note = FileAccess.open(Album.folder(c)+"/notes.txt",FileAccess.WRITE)
	note.store_string("mine")
	note.close()
	var d = begin()
	Album.store(d,[_photo("joy",9)])
	Album.wait()
	assert(DirAccess.get_files_at(Album.folder(d)).size()==2 and FileAccess.file_exists(Album.folder(d)+"/notes.txt"))

func _season(a, mode: String):
	var c = begin(mode)
	a.career = c
	var kinds = {}
	var t = Time.get_ticks_msec()
	assert(Newsroom.front(c).size()==3)
	while c.season==1:
		if c.years<2: c.years = 2
		c.simulate()
		for item in c.legacy.news.slice(0,12):
			if item.week<mini(c.week,c.rounds())-1: continue
			kinds[Newsroom.read(c,item).kind] = item
	print("%s season in %d ms with %d kinds of stories"%[mode,Time.get_ticks_msec()-t,kinds.size()])
	assert(c.legacy.news.size()<=Newsroom.KEEP and kinds.size()>=16,str(kinds.keys()))
	for kind in ["report_win","result","preview","ground"]: assert(kinds.has(kind),kind)
	assert(kinds.keys().any(func(k): return k.begins_with("world_")))
	for item in c.legacy.news:
		_check(c,item)
		for spec in Pictures.of(a,item,4): _spec(spec,item.text)
	assert(c.legacy.news.any(func(item): return "Goals" in item.get("x",{}).get("scorers","")))
	# Nothing in the news is news twice.
	var texts = c.legacy.news.filter(func(i): return i.get("kind","").begins_with("world")).map(func(i): return i.text+str(i.season))
	for line in texts: assert(texts.count(line)==1,line)
	c._save()
	assert(not c.save_error and c.resume(mode) and c.legacy.news.size()>10)

func _spec(spec: Dictionary, why: String):
	assert(spec.has("plate") or spec.has("file"),why)
	if spec.has("file"): return
	var view: String = spec.get("view","")
	if view=="": assert(ResourceLoader.exists("res://art/photos/%s.webp"%spec.plate),"%s: %s"%[why,spec.plate])
	else:
		assert(spec.cast.size()>0,why)
		for man in spec.cast: assert(man.who.has("id") and (man.kit.has("shirt") or man.kit.has("suit")) and man.pose!="",why)
	assert(spec.one is Color and spec.two is Color)

func _posts(a):
	var c = begin()
	a.career = c
	for i in 14: c.simulate()
	var life = c.Life.of(c)
	var kinds = {}
	for post in life.posts:
		var pic = post.get("pic",{})
		if pic.is_empty(): continue
		kinds[pic.k] = true
		_spec(a.life_ui.picture(a,post),post.text)
		assert(Feed.replies(c,post).size()==5 and Feed.replies(c,post)==Feed.replies(c,post))
		for row in Feed.replies(c,post): assert("{" not in row.text)
	for k in ["scene","score","next"]: assert(kinds.has(k),str(kinds.keys()))
	assert(life.posts.filter(func(p): return p.has("pic")).size()*2>life.posts.size(),"Most posts have a picture")
	assert(Feed.trends(c).size()==5 and Feed.person("@a_b")==Feed.person("@a_b"))
	# A photograph of the match reaches the post that waits for it.
	life.posts.push_front({"by":"fan","name":"@x","text":"What a goal","likes":5,"season":c.season,"week":c.week,"mark":"own","pic":{"k":"match","s":"* half fists"}})
	Feed.illustrate(c,[{"file":"p1.webp","weight":3,"name":"Somebody"},{"file":"p2.webp","weight":9,"name":c.squad()[9].name}],c.season,c.week)
	assert(life.posts[0].pic.f=="p2.webp")
	var plain = Feed.post(c,0,{"k":"scene","s":"half_dressing self selfie"})
	assert(not plain.is_empty() and life.posts.filter(func(p): return p.by=="you")[0].pic.k=="scene")

func _pages(a):
	var c = a.career
	for tab in a.news_ui.TABS:
		a.news_ui.open(a,tab)
		assert(a.page=="news")
	a.news_ui.open(a,"Top stories",1)
	var rows = a.news_ui.stories(a,"Top stories")
	assert(rows.size()==c.legacy.news.size())
	for i in 6:
		a.news_ui.read(a,rows,i)
		a.news_ui.tick(a,.1)
		assert(a.page=="article" and a.canvas.get_viewport().gui_get_focus_owner()!=null)
	a.news_ui.back(a)
	assert(a.page=="news")
	a.legacy_ui.show_panel(a,"News")
	assert(a.page=="news")
	a.life_ui.open(a)
	assert(a.life_ui.cards.size()==c.Life.of(c).posts.size())
	a.life_ui.cards.back().grab_focus()
	for i in 60: a.life_ui.tick(a,.05)
	assert(a.life_ui.scroll.position.y<-500)
	a.life_ui._open_post(a,c.Life.of(c).posts[2])
	a.life_ui.back(a)
	assert(a.life_ui.cards.size()>0)
	a.life_ui.back(a)
	assert(a.page=="hub")
	await process_frame

func _match(a):
	var c = begin()
	a.career = c
	c.trust = 90
	for i in 3: c.simulate()
	while c.fixtures()[0][0]!=c.club_id: c.simulate()
	c.trust = 90
	c.fitness = 100
	for key in ["hurt","suspension"]: c.squad()[9].erase(key)
	a.start_game("player",false,{})
	a.game.set_physics_process(false)
	var man = a.game.get_node("Photographer")
	assert(man!=null and man.harvest().is_empty())
	# A clear view of the player, from inside the boards.
	for kind in ["strike","joy","save","duel","card","portrait","sorrow","trophy","ground"]:
		var shot = man.frame_shot(kind,9)
		assert(absf(shot.from.x)<62 and absf(shot.from.z)<40 and shot.fov>4 and shot.fov<62,kind)
	for picture in [_photo("strike",94,{"goal":true}),_photo("joy",100),_photo("ground",30,{"i":-1}),_photo("save",46,{"i":11})]: man.roll.append(picture)
	a.game.stats[9].goals = 3
	a.game.stats[9].shots = 3
	a.game.home = 3
	var week = c.week
	a.game.finished.emit(3,0,3,0)
	Album.wait()
	assert(a.page=="result" and Album.list(c).size()==4 and Album.list(c)[0].week==week)
	var hat = c.legacy.news.filter(func(i): return Newsroom.read(c,i).kind=="hattrick" and i.week==week and i.has("photo"))
	assert(hat.size()==1,"The hat-trick is on the picture")
	var report = c.legacy.news.filter(func(i): return i.has("gallery"))
	assert(report.size()==1 and report[0].gallery.size()==4 and report[0].has("photo") and Pictures.of(a,report[0],4)[0].has("file"))
	a.depart()
	while a.page=="interview":
		a.interview._choose(a,0)
		a.interview.next(a)
	assert(a.page=="paper","The newspapers have it the next morning")
	for i in 20: a.paper.tick(a,.1)
	a.paper.finish(a)
	assert(a.page=="hub" and a.game==null)
	a.news_ui.open(a,"Album")
	a.news_ui.look(a,Album.list(c),1)
	assert(a.page=="photo")
	a.news_ui.back(a)
	assert(a.page=="news")
	# Without the files the stories show other pictures.
	for row in Album.list(c): DirAccess.remove_absolute(Album.path(c,row.file))
	a.desk.cache.clear()
	for spec in Pictures.of(a,report[0],4): _spec(spec,"lost files")
	a.news_ui.open(a,"Album")
	# Who does not want interviews gets no newspapers either.
	a.options.interviews = 2
	assert(not Newsroom.big(c,c.season,week).is_empty())
	a.options.interviews = 0
	await process_frame
