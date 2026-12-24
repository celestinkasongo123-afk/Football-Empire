extends RefCounted
## Derbies, head to head records and what is at stake in a match. The match
## screens, the commentary, the news and the manager's trust all read from here.
## Real meetings come from data/world.json, everything else from this career.

const Style = preload("res://game/styles.gd")
static var pairs: Array = []

static func _load() -> void:
	if pairs.is_empty(): pairs = JSON.parse_string(FileAccess.get_file_as_string("res://data/rivals.json")).pairs

## The rivalry between two clubs by their database keys: id, name and heat 1–3.
static func between(a: String, b: String) -> Dictionary:
	_load()
	for row in pairs:
		if row[0]==a and row[1]==b or row[0]==b and row[1]==a:
			return {"id":row[2],"name":row[3],"heat":int(row[4])}
	return {}

static func of(key: String) -> Array:
	_load()
	var out := []
	for row in pairs:
		if key in [row[0],row[1]]: out.append({"key":row[1] if row[0]==key else row[0],"name":row[3],"heat":int(row[4])})
	out.sort_custom(func(x,y): return x.heat>y.heat)
	return out

static func key_of(c, local: int) -> String:
	return c.Universe.keys[c.kit_id(local)]

## This career's league record against one club: won, drawn, lost, goals for and against.
static func record(c, rival: String) -> Array:
	return c.legacy.get("versus",{}).get(key_of(c,c.club_id)+"|"+rival,[0,0,0,0,0])

## Results between the two clubs before this career began, newest first.
static func history(c, a: String, b: String) -> Array:
	var out := []
	for rows in c.Universe.db.get("history",{}).values():
		for row in rows:
			if row[1]==a and row[2]==b or row[1]==b and row[2]==a: out.append(row)
	out.sort_custom(func(x,y): return str(x[0])>str(y[0]))
	return out

const WON = ["%s belongs to %s. The celebrations go on long after the final whistle.","Bragging rights: %s goes the way of %s.","%s is settled, and %s supporters will talk about it for months."]
const LOST = ["%s slips away from %s. A long, quiet journey home for the fans.","A painful %s for %s. The supporters wanted far more.","No bragging rights this time: %s ends badly for %s."]
const DREW = ["%s ends level. %s leave with a point and plenty to argue about.","Honours even in %s. %s will have to wait for bragging rights."]

## A derby in the middle of a sentence.
static func called(derby: Dictionary) -> String:
	if derby.is_empty(): return ""
	if derby.id in ["title","old-rivals"]: return "the meeting of old rivals"
	for word in ["El ","Le ","De ","Der ","O "]: if derby.name.begins_with(word): return derby.name
	return derby.name if derby.id in ["fla-flu","grenal","italy"] else "the "+derby.name

## Books one league match of our club. Called once per round.
static func settle(c, rival_id: int, scored: int, conceded: int, personal: int, created: int, minutes: int, stats: Array, performance: float) -> void:
	if c.background or c.legacy.is_empty(): return
	var ours := key_of(c,c.club_id)
	var theirs := key_of(c,rival_id)
	if not c.legacy.has("versus"): c.legacy.versus = {}
	var row: Array = c.legacy.versus.get(ours+"|"+theirs,[0,0,0,0,0])
	row[0 if scored>conceded else 1 if scored==conceded else 2] += 1
	row[3] += scored
	row[4] += conceded
	c.legacy.versus[ours+"|"+theirs] = row
	var derby := between(ours,theirs)
	var played: bool = c.mode=="player" and minutes>0 and not c.Contract.unattached(c)
	if played:
		# The simulated match has no rival line-up to compare with, so a clearly
		# outstanding game in a side that did not lose counts.
		var star: bool = stats[9].get("motm",false) if stats.size()==22 else performance>=8.2 and scored>=conceded
		if star: _best(c)
	if derby.is_empty(): return
	var lines: Array = WON if scored>conceded else DREW if scored==conceded else LOST
	var title := called(derby)
	var text: String = lines[(c.season*7+c.week)%lines.size()]%[title,c.club]
	text = text.left(1).to_upper()+text.substr(1)
	preload("res://career/newsroom.gd").file(c,"derby_win" if scored>conceded else "derby_draw" if scored==conceded else "derby_loss",text,{"c":c.club,"o":c.CLUBS[rival_id],"t":title,"d":text,"s":"%d–%d"%[scored,conceded]})
	if not played: return
	var p = c.squad()[9]
	var change: int = derby.heat if scored>conceded else -maxi(1,derby.heat-1) if scored<conceded else 0
	c.trust = clampi(c.trust+change,0,100)
	if personal>0:
		p.derby_goals = int(p.get("derby_goals",0))+personal
		if p.derby_goals==personal: c.Pathway.milestone(c,"First goal in %s"%title)
		if scored>conceded: c.Legacy._story(c,"%s scores in %s. Supporters remember names like that."%[p.name,title])

static func _best(c) -> void:
	var p = c.squad()[9]
	p.motm = int(p.get("motm",0))+1
	if p.motm in [1,10,25,50,75,100,150,200]:
		c.Pathway.milestone(c,"First player of the match award" if p.motm==1 else "%d player of the match awards"%p.motm)

## A word from the manager in the week of a derby.
static func preview(c) -> void:
	if c.mode!="player" or c.background or c.Contract.unattached(c) or c.week>c.rounds() or preload("res://career/academy.gd").active(c): return
	var derby := between(key_of(c,c.club_id),key_of(c,c.opponent_id()))
	if derby.is_empty() or derby.heat<2 or derby.id in ["title","old-rivals"]: return
	var row := record(c,key_of(c,c.opponent_id()))
	var past := "Your league record against them: won %d, drawn %d, lost %d."%row.slice(0,3) if row[0]+row[1]+row[2] else "It is your first league meeting with them."
	c.Inbox.send(c,"derby",derby.name+" next","%s in round %d. The whole city is waiting for this one. A win lifts my trust in you by %d. %s"%[c.opponent(),c.week,derby.heat,past],"Manager")

## What hangs on the next league match, for the titles and the commentary.
static func stakes(c) -> String:
	var remain: int = c.rounds()-c.week+1
	if c.week==1: return "opener"
	if remain>10: return ""
	var rows: Array = c.standings()
	var place := func(id): return rows.find_custom(func(r): return r.name==c.CLUBS[id])
	var ours: int = place.call(c.club_id)
	var theirs: int = place.call(c.opponent_id())
	if ours<0 or theirs<0: return "lastday" if remain==1 else ""
	var top: int = rows[0].pts
	for at in [ours,theirs]:
		if at<=3 and top-rows[at].pts<=mini(6,3*remain): return "title"
	if maxi(ours,theirs)>=rows.size()-4: return "drop"
	return "lastday" if remain==1 else ""

## Side that is champion for certain if it wins now, or -1.
static func crown(c) -> int:
	var rows: Array = c.standings()
	var remain: int = c.rounds()-c.week
	for side in 2:
		var id: int = [c.club_id,c.opponent_id()][side]
		var mine := 0
		var best := 0
		for r in rows:
			if r.name==c.CLUBS[id]: mine = r.pts
			else: best = maxi(best,r.pts)
		if mine<=best+3*(remain+1) and mine+3>best+3*(remain+1): return side
	return -1
