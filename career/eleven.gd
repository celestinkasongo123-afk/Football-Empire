extends RefCounted
## The team of the week of the own league. Every match gives a mark to everybody who was on the
## pitch, see legacy.gd. After a round the best of each position make an eleven. The last one is
## kept in `legacy.eleven`, how often the created player was in it in `elevens` on the player.

const Awards := preload("res://career/awards.gd")
const ME := 10

static func active(c) -> bool: return not c.background and not c.rosters.is_empty()

## One player in one match of the round. Called while the round is booked.
static func note(c, p: Dictionary, club: String, line: Dictionary, scored: int, conceded: int) -> void:
	if c.background: return
	var minutes := int(line.get("minutes",90))
	if minutes < 20: return
	var back: bool = p.position in ["GK","CB","LB","RB","DM"]
	var clean: bool = conceded == 0 and minutes >= 60
	var score: float = float(line.rating)+int(line.goals)*.30+int(line.assists)*.18+(.45 if clean and back else 0.0)+signi(scored-conceded)*.12+minutes*.001
	# The marks of the created player run higher than those of simulated players in these places,
	# see marks.gd. Without this every third eleven would have them in it.
	if c.mode == "player" and p.id == ME and p.position in ["CB","LB","RB","DM","CM"]: score -= .35
	c.weekly.append({"id":p.id,"name":p.name,"club":club,"position":p.position,"rating":snappedf(float(line.rating),.1),"goals":int(line.goals),"assists":int(line.assists),"clean":clean,"score":score})

static func book(c) -> Dictionary:
	var e: Dictionary = c.squad()[9].get_or_add("elevens",{"all":0,"season":c.season,"now":0,"run":0,"long":0,"best":[]})
	if int(e.season) != c.season:
		e.season = c.season
		e.now = 0
	return e

## The eleven out of everybody who played. The best of a position first.
static func pick(rows: Array) -> Array:
	var pool := rows.duplicate()
	pool.sort_custom(func(x,y): return x.score > y.score if x.score != y.score else x.id < y.id)
	var out := []
	var used := {}
	for place in Awards.ELEVEN:
		for row in pool:
			if row.position in place[1] and not used.has(row.id):
				used[row.id] = true
				out.append(row.merged({"place":place[0]}))
				break
	return out

## The round is over and the calendar has not moved on yet.
static func close(c) -> void:
	var rows: Array = c.weekly
	c.weekly = []
	if not active(c) or rows.size() < 22: return
	var team := pick(rows)
	var best: Dictionary = team.reduce(func(a,b): return b if b.score > a.score else a)
	var store := {"season":c.season,"week":c.week,"league":c.competition_key,"rows":team,"best":best.id}
	if c.mode == "player":
		var mine: int = rows.find_custom(func(r): return r.id == ME)
		var inside: bool = team.any(func(r): return r.id == ME)
		if mine >= 0:
			store.own = rows[mine].duplicate()
			if not inside:
				# Who was in the way: the last one that got a place for this position.
				var others := team.filter(func(r): return r.position == rows[mine].position)
				if others.is_empty(): others = team.filter(func(r): return Awards.ELEVEN.any(func(e): return e[0] == r.place and rows[mine].position in e[1]))
				if others.size(): store.ahead = others.reduce(func(a,b): return b if b.score < a.score else a)
		if not preload("res://career/academy.gd").active(c): _mine(c,store,inside,mine >= 0)
	c.Legacy.ready(c).eleven = store

static func _mine(c, store: Dictionary, inside: bool, there: bool) -> void:
	var e := book(c)
	if not inside:
		# Somebody who did not play has not lost a run.
		if there: e.run = 0
		return
	e.all += 1
	e.now += 1
	e.run += 1
	e.long = maxi(e.long,e.run)
	var own: Dictionary = store.own
	if e.best.is_empty() or float(own.rating) > float(e.best[0]): e.best = [own.rating,c.season,c.week,c.opponent()]
	var star: bool = store.best == ME
	c.Life.shift(c,{"fans":2.0 if star else 1.2,"press":2.5 if star else 1.5},"Player of the week" if star else "In the team of the week")
	var p: Dictionary = c.squad()[9]
	var words := "%s. Number %d this season%s."%[figures(own),e.now,", %d in a row"%e.run if e.run > 1 else ""]
	# One letter about it is enough.
	p.mail = p.get("mail",[]).filter(func(m): return m.link != "Eleven")
	c.Inbox.send(c,"eleven","Player of the week" if star else "You are in the team of the week",words,"Eleven")
	preload("res://career/newsroom.gd").file(c,"eleven","%s is in the team of the week after round %d."%[p.name,c.week],{"p":p.name,"who":p.id,"c":c.club,"n":e.now,"r":"%.1f"%own.rating,"d":figures(own)+" against %s."%c.opponent(),"t":"the best player of the round" if star else "one of the best eleven"})

static func figures(row: Dictionary) -> String:
	var bits := ["A mark of %.1f"%row.rating]
	if row.goals > 0: bits.append("%d goal%s"%[row.goals,"" if row.goals == 1 else "s"])
	if row.assists > 0: bits.append("%d assist%s"%[row.assists,"" if row.assists == 1 else "s"])
	if row.clean and row.position in ["GK","CB","LB","RB","DM"]: bits.append("a clean sheet")
	return ", ".join(bits)
