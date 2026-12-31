extends RefCounted
## Turns what happens in the career into news. Stories are stored as one
## sentence with a round, as they always were, so careers of older versions have
## illustrated news as well. Everything else is read from that sentence, from a
## few facts next to it and from data/newsroom.json.

const KEEP := 84
const WRITERS := ["Imogen Hale","Tobias Renn","Carla Mendes","Owen Pryce","Aiko Tan","Nadia Farouk","Lukas Brandt","Maeve Doyle"]
# Which sentence is which story. The first that fits counts.
const SHAPES := [
	["report","^(?<c>.+?)  (?<gf>\\d+)–(?<ga>\\d+)  (?<o>.+?)     •     (?<p>.+) leads .+ with an? (?<r>[\\d.]+) rating"],
	["champion","^(?<c>.+) win the league\\. (?<p>.+) takes Player of the Season for (?<o>.+)\\.$"],
	["champion","^(?<c>.+) win the league\\. (?<p>.+) of (?<o>.+) has the best figures of the season\\.$"],
	["youth","^(?<c>.+) win the Academy (?<t>Cup|League)!$"],["youth","^(?<p>.+) wins the U18 Golden Boot"],["youth","^(?<p>.+) impressed the first-team staff at (?<c>.+)\\.$"],["youth","^(?<p>.+) joins the first team at (?<c>.+) aged"],
	["youth","^(?<p>.+) represents (?<c>.+) U18 against"],["youth","sign academy graduate (?<p>.+?)\\."],["youth","^(?<p>.+) completed the .+ programme"],
	["signing","^(?<p>.+) (?:commits to|returns to) (?<c>.+) until (?<n>\\d+)\\.$"],["freemove","^(?<p>.+) will join (?<c>.+) on a free transfer"],["freemove","^(?<p>.+) leaves (?<o>.+) and joins (?<c>.+) on a free"],
	["freemove","^(?<c>.+) find (?<p>.+) without a club"],["interest","^(?<c>.+) are tracking (?<p>.+) after"],
	["called","^(?<p>.+) called up for (?<c>.+) against (?<o>.+) in the (?<t>.+)\\.$"],
	["cupwin","^(?<p>.+) (?:lifts|wins) the (?<t>.+) with (?<c>.+)!$"],["cupwin","^(?<c>.+) wins the (?<t>.+?) against (?<o>.+?)(?<d> on penalties| after extra time)?\\.$"],
	["cuplost","^(?<c>.+) lose the (?<t>.+) final to (?<o>.+?)(?: on penalties| after extra time)?\\.$"],["cupnext","^(?<c>.+) knock (?<o>.+) out of the (?<t>.+?)(?: on penalties| after extra time)? and reach the (?<d>.+)\\.$"],
	["cupout","^(?<c>.+) are out of the (?<t>.+?)\\. (?<o>.+?) go through"],["phase","^(?<c>.+?) (?:go through to the knockout rounds of|are out of|finish .+ in) the (?<t>.+?)(?: after the first phase| and go .+)?\\.$"],
	["draw","^(?<c>.+) will meet (?<o>.+) in the (?<t>.+)\\.$"],
	["debut","^(?<p>.+) makes a senior league debut against (?<o>.+)\\.$"],["hattrick","^(?<p>.+) scores (?<n>\\d+) against (?<o>.+) for (?<c>.+)\\.$"],["opener","^(?<p>.+) scores on the opening day for (?<c>.+) against (?<o>.+)\\.$"],
	["streak","^(?<p>.+) has scored in (?<n>\\d+) straight matches for (?<c>.+)\\.$"],["milestone","^(?<p>.+) reaches (?<n>\\d+) league goals against (?<o>.+)\\.$"],["apps","^(?<p>.+) makes league appearance number (?<n>\\d+) for (?<c>.+)\\.$"],
	["decaptain","^(?<p>.+) is no longer captain of (?<c>.+)\\.$"],["captain","^(?<p>.+) is the new captain of (?<c>.+)\\.$"],["giving","^(?<p>.+) (?:pays for a new football pitch|opens a football school)"],
	["injured","^(?<p>.+) is out for (?<d>.+)\\. Diagnosis: (?<t>.+)\\.$"],["banned","^(?<p>.+) is suspended for the next match\\. (?<d>.*)$"],["derby_goal","^(?<p>.+) scores in (?<t>.+)\\. Supporters remember"],["kits","^(?<c>.+) unveil their new kits"]
]
static var book := {}
static var shapes := []
static var known := {}
static var splash := {}	# the largest type of a front page

static func _load() -> void:
	if not book.is_empty(): return
	var file_book: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/newsroom.json"))
	book = file_book.kinds
	splash = file_book.paper
	# Storylines and great moments bring their own articles.
	var Saga = load("res://career/saga.gd")
	Saga._load()
	for key in Saga.plans:
		var sheet: Dictionary = Saga.plans[key].get("news",{})
		if sheet.is_empty(): continue
		book["saga "+key] = sheet
		if sheet.shout.size(): splash["saga "+key] = sheet.shout
	for row in SHAPES: shapes.append([row[0],RegEx.create_from_string(row[1])])

static func _dice(item: Dictionary, extra := 0) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([item.get("text",""),item.get("season",1),item.get("week",1),extra])
	return rng

## A story for the news. `x` holds facts, `kind` the kind of story.
static func file(c, kind: String, text: String, x := {}, more := {}) -> Dictionary:
	var news: Array = c.Legacy.ready(c).news
	var item := {"season":c.season,"week":mini(c.week,c.rounds()),"text":text}
	var day: int = preload("res://career/nations.gd").clock
	if day > 0: item.day = day	# the summer between two seasons
	if kind != "": item.kind = kind
	if not x.is_empty(): item.x = x
	item.merge(more)
	news.push_front(item)
	while news.size() > KEEP: news.pop_back()
	return item

## What a story is about: its kind and everything that can be put into sentences.
static func read(c, item: Dictionary) -> Dictionary:
	_load()
	var out := {"kind":item.get("kind",""),"d":item.text,"w":item.get("week",1)}
	if out.kind == "":
		out.merge(_parse(item.text),true)
		if out.kind == "" and item.get("derby","") != "": out.kind = item.derby
	out.merge(item.get("x",{}),true)
	if out.kind == "report":
		out.s = "%s–%s"%[out.gf,out.ga]
		out.kind = "report_win" if int(out.gf) > int(out.ga) else "report_loss" if int(out.gf) < int(out.ga) else "report_draw"
	if not book.has(out.kind): out.kind = "other"
	if not out.has("c"): out.c = c.club
	return out

## Sentences that were understood once. Menus ask for the same ones again and again.
static func _parse(text: String) -> Dictionary:
	if known.has(text): return known[text]
	var out := {"kind":""}
	for row in shapes:
		var hit: RegExMatch = row[1].search(text)
		if hit == null: continue
		out.kind = row[0]
		for name in hit.names: if hit.get_string(name) != "": out[name] = hit.get_string(name).strip_edges()
		break
	if known.size() > 600: known.clear()
	known[text] = out
	return out

static func surname(name: String) -> String: return preload("res://career/feed.gd").surname(name)

static func _fill(text: String, facts: Dictionary) -> String:
	var who := str(facts.get("p",""))
	text = text.replace("{P}",who).replace("{p}",surname(who)).replace("{S}",surname(who).to_upper())
	for key in ["c","o","s","n","r","t","d","w","gf","u","a","m","x","xc","land","fee","shirt","left","count","years"]: text = text.replace("{%s}"%key,str(facts.get(key,"")))
	return text

## Everything an article page needs.
static func article(c, item: Dictionary) -> Dictionary:
	var facts := read(c,item)
	var plan: Dictionary = book[facts.kind]
	var rng := _dice(item)
	var usable := func(line: String) -> bool:
		for key in ["P","p","c","o","s","n","r","t","u","d","a","m","x","xc","land","fee","shirt","left","count","years"]: if "{%s}"%key in line and str(facts.get(key.to_lower() if key == "P" else key,"")) == "": return false
		return true
	var pick := func(rows: Array) -> String:
		var good := rows.filter(usable)
		return _fill(good[rng.randi()%good.size()],facts) if good.size() else ""
	var out := {"kind":facts.kind,"facts":facts}
	out.kicker = _fill(plan.kicker,facts) if usable.call(plan.kicker) else "Football"
	out.title = pick.call(plan.title)
	if out.title == "" or facts.kind == "other": out.title = item.text.get_slice(". ",0).trim_suffix(".")
	out.lead = pick.call(plan.lead)
	if out.lead == "": out.lead = item.text
	out.body = []
	if facts.get("scorers","") != "": out.body.append(facts.scorers)
	for rows in plan.body:
		var line: String = pick.call(rows)
		if line != "" and line != out.lead: out.body.append(line)
	if out.lead != item.text and "•" not in item.text and not facts.kind.begins_with("youth") and not facts.kind.begins_with("nation") and not facts.kind.begins_with("gala") and not facts.kind.begins_with("mark") and facts.kind not in ["month","prize","honours"] and facts.kind not in ["talent","report_win","report_draw","report_loss","result","table","boot","run","crisis","kid","preview","ground","fans","other"] and not facts.kind.begins_with("world") and item.text != facts.d: out.body.append(item.text)
	out.outlet = preload("res://career/feed.gd").MEDIA[rng.randi()%6]
	out.writer = "Imogen Hale" if out.outlet == "Touchline Radio" else WRITERS[1+rng.randi()%(WRITERS.size()-1)]
	return out

## The story of a round that belongs on the front page of a newspaper, or {}.
static func big(c, season: int, week: int) -> Dictionary:
	_load()
	var best := {}
	var most := 0
	for item in c.legacy.get("news",[]):
		if item.season < season or item.season == season and item.week < week: break
		if item.season != season or item.week != week or item.get("kind","") not in ["","derby_win","youth_title","nation_title","nation_out","nation_next","nation_debut","nation_record","nation_ball","farewell_match","position_change"] or item.get("read",false): continue
		var facts := read(c,item)
		var ours: bool = facts.c == c.club and (c.mode == "manager" or facts.get("p",c.squad()[9].name) == c.squad()[9].name)
		# Stories of the country count when the player was there.
		var ours_too := func(x: Dictionary) -> bool: return x.get("p","") == c.squad()[9].name
		if facts.kind in ["nation_out","nation_title"] and not c.legacy.get("nations",{}).values().any(func(year): return year.values().any(func(t): return t.name == facts.get("t","") and t.lines.any(func(l): return l.appeared))): continue
		var worth: int = {"farewell_match":120,"champion":100 if facts.c == c.club else 0,"cupwin":96,"cuplost":60,"youth_title":84,"hattrick":80 if ours else 0,"nation_title":98,"nation_record":95,"nation_ball":88,"new_position":46 if ours else 0,"position_change":66 if ours else 0,"nation_debut":70 if ours_too.call(facts) else 0,"nation_out":54,"nation_next":0,"derby_win":56,"derby_goal":64,"debut":50 if ours else 0,"milestone":48 if ours else 0,"opener":44}.get(facts.kind,0)
		if facts.kind == "streak" and ours and int(facts.n) >= 6: worth = 46
		if facts.kind == "report_win" and int(facts.gf)-int(facts.ga) >= 5: worth = 40
		if worth > most:
			most = worth
			best = item
	if not best.is_empty() and best.get("day",0) > 0: best.read = true	# all days of a summer have the same round
	return best

static func shouted(item: Dictionary, facts: Dictionary) -> String:
	var rows: Array = splash.get(facts.kind,["{p}"] if facts.has("p") else ["{c}"])
	return _fill(rows[_dice(item,3).randi()%rows.size()],facts).to_upper()

## Headline alone, for cards.
static func headline(c, item: Dictionary) -> String: return article(c,item).title

## Which pictures fit, first the one that leads. Each is {scene:[place,view,poses..]}.
static func scenes(c, item: Dictionary, count := 1) -> Array:
	var facts := read(c,item)
	var plan: Dictionary = book[facts.kind]
	var rng := _dice(item,7)
	var first: Array = plan.scene
	var out := [first[rng.randi()%first.size()]]
	var rest: Array = plan.extra+first
	for i in rest.size():
		if out.size() >= count: break
		var next: String = rest[(i+rng.randi()%2)%rest.size()]
		if next not in out: out.append(next)
	return out

## Stories that can stand on the front page before the first match.
static func front(c) -> Array:
	var news: Array = c.legacy.get("news",[])
	if news.size() >= 3: return news
	if preload("res://career/academy.gd").active(c):
		var pair: Array = preload("res://career/academy.gd").games(c,c.week)[0]
		var rival: String = c.CLUBS[pair[0]+pair[1]-c.club_id]
		var now := {"season":c.season,"week":c.week}
		var p: Dictionary = c.squad()[9]
		return news+[{"text":"The U18s of %s begin against %s."%[c.club,rival],"kind":"youth_preview","x":{"c":c.club,"o":rival,"w":c.week,"p":p.name,"who":p.id,"young":true,"n":18,"d":"A new season, a new team, and everybody wants to be seen."}}.merged(now),
			{"text":"%s joins the academy of %s."%[p.name,c.club],"kind":"youth","x":{"c":c.club,"p":p.name,"who":p.id,"d":"%s joins the academy of %s."%[p.name,c.club]}}.merged(now),
			{"text":"The supporters of %s are ready."%c.club,"kind":"fans","x":{"c":c.club}}.merged(now)]
	var home: bool = c.week <= c.rounds() and c.fixtures()[0][0] == c.club_id
	var host: String = c.club if home else c.opponent()
	var x := {"c":c.club if home else c.opponent(),"o":c.opponent() if home else c.club,"t":arena(c,host),"w":c.week,"d":"The season is young, and both sides still believe in everything."}
	var here := {"season":c.season,"week":c.week}
	return news+[{"text":"%s against %s in round %d."%[x.c,x.o,c.week],"kind":"preview","x":x}.merged(here),
		{"text":"The home of %s is ready."%c.club,"kind":"ground","x":{"c":c.club,"t":arena(c,c.club),"d":"The grass has been cut, the lines are new, and the first match is a few days away."}}.merged(here),
		{"text":"The supporters of %s are ready."%c.club,"kind":"fans","x":{"c":c.club}}.merged(here)]

## Puts the pictures of a match that was just played next to its stories. Every
## picture leads one story at most, the report shows all of them.
static func illustrate(c, rows: Array, season: int, week: int) -> void:
	if rows.is_empty() or c.legacy.is_empty(): return
	var left := rows.duplicate()
	left.sort_custom(func(a,b): return a.weight > b.weight)
	var report := {}
	for item in c.legacy.news:
		if item.season != season or item.week != week:
			if item.season < season or item.week < week: break
			continue
		if item.has("photo"): continue
		var facts := read(c,item)
		var want: Array = {"hattrick":["joy","strike"],"opener":["joy","strike"],"milestone":["joy","strike"],"streak":["joy","strike"],"debut":["portrait","strike"],"derby_goal":["joy","strike"],"derby_win":["joy"],"cupnext":["joy"],"nation_title":["trophy","joy"],"nation_ball":["joy","portrait"],"nation_record":["joy","strike"],"nation_debut":["portrait","strike","joy"],"nation_next":["joy","strike"],"nation_match":["joy","strike"],"nation_out":["sorrow","strike"],"youth_title":["trophy","joy"],"youth_next":["joy","strike"],"youth_match":["joy","strike"],"youth_out":["sorrow","strike"],
			"farewell_match":["farewell"],"cupwin":["trophy"],"champion":["trophy"],"banned":["card"]}.get(facts.kind,[])
		if facts.kind.begins_with("report"):
			report = item
			continue
		for row in left:
			if row.kind not in want or facts.has("p") and row.get("name","") != facts.p and row.kind not in ["trophy","farewell"]: continue
			item.photo = row.file
			left.erase(row)
			break
	if report.is_empty():
		for item in c.legacy.news:
			if item.season == season and item.week == week and read(c,item).kind in ["cupnext","cupout","cupwin","cuplost","derby_win","derby_loss","derby_draw"]:
				item.gallery = rows.map(func(r): return r.file)
				if not item.has("photo") and left.size(): item.photo = left[0].file
				break
		return
	report.gallery = rows.map(func(r): return r.file)
	var facts := read(c,report)
	var lost: bool = facts.kind == "report_loss"
	for row in left:
		if row.kind == "ground" or lost and row.kind == "joy" and row.get("club","") == c.club: continue
		report.photo = row.file
		break

## The picture of a trophy leads the story of the trophy.
static func crown(c, row: Dictionary, season: int, week: int) -> void:
	for item in c.legacy.get("news",[]):
		if item.season < season: break
		if item.season == season and item.week == week and read(c,item).kind in ["cupwin","champion","youth_title","nation_title"]:
			item.photo = row.file
			return

# ---- the world around the club ----

## Called once after every round of the league. Two to four stories, all of them
## from results, tables and transfers of this career.
static func round_over(c) -> void:
	if c.background or c.legacy.is_empty(): return
	_load()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([c.club,c.season,c.week,"news"])
	_scorers(c)
	_academy(c)
	var room := 3
	room -= _transfers(c,2)
	room -= _worlds(c,1)
	var ideas := [_result,_run]
	if c.week%4 == 0: ideas.push_front(_boot)
	if c.week%5 == 0: ideas.push_front(_table)
	if c.week%6 == 2: ideas.push_front(_kid)
	if c.week%7 == 3: ideas.append(_fans)
	for idea: Callable in ideas:
		if room <= 0: break
		if idea.call(c,rng): room -= 1

## The U18 league match of somebody in the academy.
static func _academy(c) -> void:
	var Academy = preload("res://career/academy.gd")
	if not Academy.active(c): return
	for row in Academy.record(c).history:
		if row.season != c.season or row.week != c.week: break
		if row.get("cup",false): continue
		var p: Dictionary = c.squad()[9]
		var d := "%s missed the match."%p.name if not row.fit else ("%s kept a clean sheet."%p.name if row.ga == 0 else "%s made %d saves."%[p.name,row.get("saves",0)]) if c.Keeper.mine(c) else "%s scored %d."%[p.name,row.goals] if row.goals > 0 else "%s set up %d."%[p.name,row.assists] if row.assists > 0 else "%s played from start to finish."%p.name
		file(c,"youth_report","%s U18 %d–%d %s."%[c.club,row.gf,row.ga,row.rival],{"c":c.club,"o":row.rival,"s":"%d–%d"%[row.gf,row.ga],"w":row.week,"d":d,"p":p.name,"who":p.id,"young":true,"n":18})
		break

## Goals of our own match, named in the report.
static func _scorers(c) -> void:
	if c.sheet.is_empty(): return
	for item in c.legacy.news:
		if item.season != c.season or item.week != c.week: break
		if "     •     " not in item.text: continue
		var parts := []
		for team in [c.club_id,c.opponent_id()]:
			var names: Array = c.sheet.get(team,{}).get("goals",[])
			if names.size(): parts.append("%s: %s"%[c.CLUBS[team],", ".join(names.map(func(g): return surname(g[1])+(" (%d)"%g[2] if g[2] > 1 else "")))])
		if parts.size(): item.x = {"scorers":"Goals   •   "+"   •   ".join(parts),"who":c.sheet.get(c.club_id,{}).get("best",[-1])[0]}
		break

static func _result(c, _rng) -> bool:
	var best := []
	var most := 2
	for i in range(c.archive.size()-1,-1,-1):
		var g: Array = c.archive[i]
		if g[0] != c.season or g[1] != c.week: break
		if c.club_id in [g[2],g[3]]: continue
		var gap: int = absi(g[4]-g[5])*2+(g[4]+g[5])/2
		if gap > most and g[4] != g[5]:
			most = gap
			best = g
	if best.is_empty(): return false
	var flip: bool = best[5] > best[4]
	var a: int = best[3 if flip else 2]
	var b: int = best[2 if flip else 3]
	var x := {"c":c.CLUBS[a],"o":c.CLUBS[b],"gf":maxi(best[4],best[5]),"ga":mini(best[4],best[5]),"w":c.week}
	x.s = "%d–%d"%[x.gf,x.ga]
	var row: Dictionary = c.sheet.get(a,{})
	var goals: Array = row.get("goals",[])
	x.d = "The goals came from %s."%_list(goals.map(func(g): return g[1]+(" with %d"%g[2] if g[2] > 1 else ""))) if goals.size() else "It was a team effort from the first minute to the last."
	if goals.size():
		x.p = goals[0][1]
		x.who = goals[0][0]
	file(c,"result","%s beat %s %s."%[x.c,x.o,x.s],x)
	return true

static func _list(names: Array) -> String:
	if names.size() < 2: return "".join(names)
	return ", ".join(names.slice(0,-1))+" and "+str(names.back())

static func _boot(c, _rng) -> bool:
	var rows: Array = c.Legacy.ranked(c.legacy,true,"All","goals")
	if rows.size() < 3 or rows[0].goals < 3: return false
	var top: Dictionary = rows[0]
	file(c,"boot","%s leads the scorers with %d goals for %s."%[top.name,top.goals,top.club],{"p":top.name,"who":top.id,"c":top.club,"n":top.goals,"d":"Behind come %s with %d and %s with %d."%[rows[1].name,rows[1].goals,rows[2].name,rows[2].goals]})
	return true

static func _table(c, _rng) -> bool:
	var rows: Array = c.standings()
	var spot: int = rows.find_custom(func(r): return r.name == c.club)+1
	var gap: int = rows[0].pts-rows[1].pts
	var d := "%s are second, %s."%[rows[1].name,"level on points" if gap == 0 else "%d point%s behind"%[gap,"" if gap == 1 else "s"]]
	if spot > 2: d += " %s are %s with %d points."%[c.club,preload("res://career/tournaments.gd")._nth(spot),rows[spot-1].pts]
	file(c,"table","%s lead the league after %d rounds."%[rows[0].name,c.week],{"c":rows[0].name,"n":rows[0].pts,"w":c.week,"d":d})
	return true

## Teams that win or lose all the time.
static func _run(c, _rng) -> bool:
	var state := {}
	var open_still := {}
	for i in range(c.archive.size()-1,-1,-1):
		var g: Array = c.archive[i]
		if g[0] != c.season or g[1] < c.week-9: break
		for side in 2:
			var team: int = g[2+side]
			var sign_of: int = signi(g[4+side]-g[5-side])
			if not state.has(team):
				state[team] = [sign_of,0]
				open_still[team] = true
			if open_still[team] and sign_of == state[team][0]: state[team][1] += 1
			else: open_still[team] = false
	var best := -1
	for team in state:
		if state[team][0] == 0 or state[team][1] not in [5,7,9]: continue
		if best < 0 or state[team][1] > state[best][1]: best = team
	if best < 0: return false
	var good: bool = state[best][0] > 0
	file(c,"run" if good else "crisis","%s have %s %d league matches in a row."%[c.CLUBS[best],"won" if good else "lost",state[best][1]],{"c":c.CLUBS[best],"n":state[best][1]})
	return true

static func _kid(c, _rng) -> bool:
	var rows: Array = c.legacy.current.values().filter(func(r): return r.age <= 20 and r.goals+r.assists >= 3 and r.club != c.club)
	if rows.is_empty(): return false
	rows.sort_custom(func(a,b): return a.goals+a.assists > b.goals+b.assists)
	var top: Dictionary = rows[0]
	file(c,"kid","%s, %d, is the discovery of the season at %s."%[top.name,top.age,top.club],{"p":top.name,"who":top.id,"c":top.club,"n":top.age,"d":"%d goals and %d assists"%[top.goals,top.assists]})
	return true

static func _fans(c, _rng) -> bool:
	file(c,"fans","The supporters of %s set the tone."%c.club,{"c":c.club})
	return true

## Moves between other clubs that have not been in the news yet.
static func _transfers(c, most: int) -> int:
	var told := 0
	var from: int = mini(int(c.legacy.get("news_deals",maxi(0,c.deals.size()-2))),c.deals.size())
	for i in range(from,c.deals.size()):
		var deal: Dictionary = c.deals[i]
		if told >= most or not deal.has_all(["from","to","incoming","fee"]) or deal.season != c.season: continue
		var p := person(c,deal.incoming)
		if p.is_empty() or deal.to not in range(c.CLUBS.size()) or deal.from not in range(c.CLUBS.size()): continue
		file(c,"transfer","%s moves from %s to %s."%[p.name,c.CLUBS[deal.from],c.CLUBS[deal.to]],{"p":p.name,"who":p.id,"c":c.CLUBS[deal.to],"o":c.CLUBS[deal.from],"d":"The fee is said to be £%s."%money(deal.fee) if deal.fee > 0 else "The two clubs swapped players."})
		told += 1
	c.legacy.news_deals = c.deals.size()
	return told

static func money(value: int) -> String: return "%.1fM"%(value/1000000.0) if value >= 1000000 else "%dK"%(value/1000)

## Something special from another league.
static func _worlds(c, most: int) -> int:
	var found := []
	for key in c.world:
		var w: Dictionary = c.world[key]
		var title: String = c.Universe.titles[w.league_id].get_slice(" • ",1)
		for item in w.legacy.get("news",[]).slice(0,14):
			if item.get("told",false) or item.season != w.season or w.week-item.week > 2 and w.week > 2: continue
			if not (" scores " in item.text or " win the league." in item.text or " reaches " in item.text or " straight matches " in item.text): continue
			var facts := read(c,item)
			var kind: String = {"hattrick":"world_goals","champion":"world_champion","milestone":"world_mark","streak":"world_run"}.get(facts.kind,"")
			if kind == "" or kind == "world_run" and int(facts.n) < 6: continue
			facts.kind = kind
			found.append([{"world_champion":90,"world_mark":40,"world_run":30,"world_goals":20+int(facts.get("n",3))*10}[kind],item,facts,title,key])
	found.sort_custom(func(a,b): return a[0] > b[0] if a[0] != b[0] else a[1].text < b[1].text)
	var told := 0
	for row in found:
		if told >= most: break
		var x: Dictionary = row[2]
		x.erase("kind")
		x.t = row[3]
		x.league = row[4]
		row[1].told = true
		file(c,{90:"world_champion"}.get(row[0],"world_mark" if row[0] == 40 else "world_run" if row[0] == 30 else "world_goals"),row[1].text,x)
		told += 1
	return told

## Before the next match: who comes, or where the trip goes.
static func ahead(c) -> void:
	if c.background or c.legacy.is_empty() or c.week > c.rounds(): return
	_load()
	var Academy = preload("res://career/academy.gd")
	if Academy.active(c):
		# Somebody in the academy looks forward to the next match of the U18s.
		var pair: Array = Academy.games(c,c.week)[0]
		var away: bool = pair[0] != c.club_id
		var rival: String = c.CLUBS[pair[0]+pair[1]-c.club_id]
		var table: Array = Academy.standings(c,c.season)
		var place := func(name: String) -> String: return preload("res://career/tournaments.gd")._nth(table.find_custom(func(r): return r.name == name)+1)
		file(c,"youth_preview","%s U18 against %s U18 in round %d."%[rival if away else c.club,c.club if away else rival,c.week],{"c":c.club,"o":rival,"w":c.week,"p":c.squad()[9].name,"who":c.squad()[9].id,"young":true,"n":18,
			"d":"%s are %s in the academy league, %s are %s."%[c.club,place.call(c.club),rival,place.call(rival)] if c.week > 3 else "The academy league is young, and so are the players."})
		return
	var home: bool = c.fixtures()[0][0] == c.club_id
	var other: String = c.opponent()
	var host: String = c.club if home else other
	var stadium := arena(c,host)
	var rows: Array = c.standings()
	var mine: int = rows.find_custom(func(r): return r.name == c.club)+1
	var theirs: int = rows.find_custom(func(r): return r.name == other)+1
	var nth := preload("res://career/tournaments.gd")._nth
	if not home and c.week%2 == 0:
		file(c,"ground","The next trip leads to %s."%stadium,{"c":other,"t":stadium,"d":"%s are %s in the table and have scored %d goals so far."%[other,nth.call(theirs),rows[theirs-1].gf] if c.week > 3 else "Whoever wants to win something this season has to win here as well."})
		return
	var d := "%s are %s, %s are %s."%[c.club,nth.call(mine),other,nth.call(theirs)] if c.week > 3 else "The season is young, and both sides still believe in everything."
	var sky: String = preload("res://career/climate.gd").forecast(c)
	if sky != "": d += " "+sky
	var x := {"c":c.club if home else other,"o":other if home else c.club,"t":stadium,"w":c.week,"d":d}
	var squad: Array = c.squad()
	var best: Dictionary = squad[9] if c.mode == "player" and not c.Medical.out(squad[9]) else squad.slice(1,11).reduce(func(a,b): return a if a.rating >= b.rating else b)
	x.p = best.name
	x.who = best.id
	file(c,"preview","%s against %s in round %d."%[x.c,x.o,c.week],x)

static func arena(c, name: String) -> String:
	var at := locate(c,name)
	return preload("res://world/grounds.gd").profile(c.Universe.keys[at],name,false).name if at >= 0 else name

## Global index of a club by its name, or -1. The own league comes first.
static func locate(c, name: String) -> int:
	var local: int = c.CLUBS.find(name)
	if local >= 0: return c.kit_id(local)
	for i in range(0 if c.league_id < 3 else 3,c.Universe.groups.size()):
		var n: int = c.Universe.groups[i].find(name)
		if n >= 0: return c.Universe.offsets[i]+n
	return -1

## A player of this career by id, whatever the club is now.
static func person(c, id: int) -> Dictionary:
	for squad in c.rosters: for p in squad: if p.id == id: return p
	for key in c.world: for squad in c.world[key].rosters: for p in squad: if p.id == id: return p
	return {}

## A player by name, first in the club the story is about.
static func named(c, name: String, club: String) -> Dictionary:
	var local: int = c.CLUBS.find(club)
	if local >= 0: for p in c.rosters[local]: if p.name == name: return p
	for squad in c.rosters: for p in squad: if p.name == name: return p
	for key in c.world:
		for squad in c.world[key].rosters: for p in squad: if p.name == name: return p
	return {}

## The squad a club has now, or [].
static func squad_of(c, club: String) -> Array:
	var local: int = c.CLUBS.find(club)
	if local >= 0: return c.rosters[local]
	for key in c.world:
		var n: int = c.Universe.groups[c.world[key].league_id].find(club)
		if n >= 0: return c.world[key].rosters[n]
	var Youth = preload("res://career/youth.gd")
	return Youth.side(c,{"nations":true,"age":99,"senior":true},club,false) if Youth.region(club) != "" else []
