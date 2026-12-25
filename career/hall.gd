extends RefCounted
## The hall of fame: individual awards of real players since 1948 and of everybody in
## this career, weighed the same way. It says nothing about titles of teams.

const Prizes = preload("res://career/prizes.gd")
const BIG := ["en.1","es.1","de.1","it.1","fr.1"]
const SPECIAL := {"ballon":100.0,"best":55.0,"uefa_player":35.0,"golden_boy":12.0,"golden_foot":10.0,"shoe":32.0,"kopa":14.0,"yashin":38.0,"pfa":18.0,"fwa":16.0}
static var real := {}	# name to [points, {award id: times}, first year, last year]
static var last := {}	# result for the round it was made for

static func points(a: Dictionary) -> float:
	if SPECIAL.has(a.id): return SPECIAL[a.id]
	if a.rule in ["coach","club","goal"]: return 0.0
	var base: float = {"best":14.0,"goals":11.0,"cup":20.0,"cup_goals":16.0,"cup_keeper":14.0,"cup_young":8.0,"keeper":10.0,"ratio":9.0,"clean":7.0,"assists":7.0,"young":6.0,"rookie":4.0,"eleven":4.0,"scorer":22.0,"shoe":32.0}.get(a.rule,6.0)
	match a["where"]:
		"world","Europe","Champions League": return base*1.5 if a.rule != "eleven" else 12.0
		"nations": return 18.0
	return base*(1.0 if a["where"] in BIG else .5)

static func _add(book: Dictionary, name: String, a: Dictionary, year: String, key := "") -> void:
	var worth := points(a)
	if worth <= 0 or name == "": return
	var id := key if key != "" else name
	if not book.has(id): book[id] = {"name":name,"points":0.0,"won":{},"from":year,"to":year}
	var row: Dictionary = book[id]
	row.points += worth
	row.won[a.id] = row.won.get(a.id,0)+1
	if year.left(4) < row["from"].left(4): row["from"] = year
	if year.left(4) > row.to.left(4): row.to = year

static func history() -> Dictionary:
	if real.is_empty():
		Prizes._load()
		for a in Prizes.book: for row in a.get("past",[]): _add(real,row[1],a,str(row[0]))
	return real

## Everybody with at least one award, the best first. Rows know whether they are you.
static func ranking(c) -> Array:
	var stamp := [c.season,c.week,c.competition_key,c.slot,c.squad()[9].name,Prizes.own(c).size()]
	if last.get("stamp",[]) == stamp: return last.rows
	var book: Dictionary = history().duplicate(true)
	var own: String = c.squad()[9].name if c.mode == "player" else ""
	Prizes._load()
	for season in c.legacy.get("crowns",{}):
		for id in c.legacy.crowns[season]:
			if Prizes.hidden(c,id,season): continue
			for row in Prizes.winners(c.legacy.crowns[season][id]):
				if row.id != Prizes.OWN and not row.get("coach",false) and not row.get("club_prize",false): _add(book,row.name,Prizes.info(id),str(Prizes.year(season)))
	for state in [c]+c.world.values():
		for season in state.legacy.get("prizes",{}):
			for id in state.legacy.prizes[season]:
				if Prizes.hidden(c,id,season): continue
				for row in Prizes.winners(state.legacy.prizes[season][id]):
					if row.id != Prizes.OWN and not row.get("coach",false): _add(book,row.name,Prizes.info(id),str(Prizes.year(season)))
	if own != "": for w in Prizes.own(c): _add(book,own,Prizes.info(w.id),str(Prizes.year(w.season)),"you" if not c.squad()[9].has("uid") else "")
	var rows := book.values()
	for id in ["you",own]: if own != "" and book.has(id): book[id].you = true
	rows.sort_custom(func(a,b): return a.points > b.points if a.points != b.points else a.name < b.name)
	last = {"stamp":stamp,"rows":rows}
	return rows

static func place(c) -> int: return ranking(c).find_custom(func(r): return r.get("you",false))+1

## Short names that need their league stay long.
static func _called(id: String) -> String:
	var short := Prizes.brief(id)
	for word in ["Player of","Young Player","Footballer of","Golden Boot","Top Scorer","Goalkeeper","Golden Glove"]: if short.begins_with(word): return Prizes.info(id).name.replace("UEFA Men's","UEFA")
	return short

## "3 Ballon d'Or, 2 Pichichi Trophy": the greatest awards of somebody.
static func words(row: Dictionary, count := 3) -> String:
	var ids: Array = row.won.keys()
	ids.sort_custom(func(a,b): return points(Prizes.info(a))*(1+.1*row.won[a]) > points(Prizes.info(b))*(1+.1*row.won[b]))
	var out := []
	for id in ids.slice(0,count): out.append((("%d × "%row.won[id]) if row.won[id] > 1 else "")+_called(id))
	return ", ".join(out)
