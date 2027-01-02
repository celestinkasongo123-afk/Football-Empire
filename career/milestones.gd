extends RefCounted
## The long way: eight roads through a career, each with its marks. Every mark that is reached
## waits with ability points until it is collected. Kept in `marks_taken` on the player.

const Tour := preload("res://career/tournaments.gd")
const ROADS := {
	"apps":["Matches","calendar",[1,10,25,50,100,200,300,500]],
	"goals":["Goals","ball",[1,10,25,50,100,200,300]],
	"assists":["Assists","forward",[1,10,25,50,100,150,200]],
	"clean":["Clean sheets","shield",[1,5,15,30,60,100,150]],
	"saves":["Saves","person",[10,50,100,250,500,1000,1500]],
	"trophies":["Trophies","trophy",[1,2,4,7,12,20]],
	"awards":["Awards","star",[1,3,6,10,20,40]],
	"caps":["Matches for your country","globe",[1,10,25,50,75,100]],
	"eleven":["Team of the week","shield",[1,3,6,10,20,35,50]],
	"overall":["Overall","chart",[60,65,70,75,80,85,90,95]],
	"followers":["Followers","people",[10000,100000,500000,2000000,10000000,50000000]]}

static func active(c) -> bool: return c.mode == "player" and not c.background

static func roads(c) -> Array:
	return ["apps"]+(["clean","saves"] if c.Keeper.mine(c) else ["goals","assists"])+["trophies","awards","eleven","caps","overall","followers"]

static func now(c, road: String) -> int:
	var p: Dictionary = c.squad()[9]
	var row: Dictionary = c.legacy.get("lifetime",{}).get(p.id,{})
	match road:
		"apps": return maxi(int(row.get(road,0)),int(c.Tally.total(c,c.Tally.EVER).apps))
		"goals","assists": return int(c.Tally.total(c,c.Tally.EVER)[road])
		"clean","saves": return int(c.Keeper.book(c).all[road])
		"trophies": return c.titles+Tour.honours(c).filter(func(h): return h.kind != "league").size()
		"awards": return c.Prizes.own(c).size()
		"caps": return int(p.get("caps",0))
		"eleven": return int(p.get("elevens",{}).get("all",0))
		"overall": return int(c.skill)
		"followers": return int(c.Life.of(c).followers)
	return 0

static func _taken(c) -> Dictionary:
	var p: Dictionary = c.squad()[9]
	if not p.has("marks_taken"):
		# What somebody brings along into a career is not an achievement in it.
		p.marks_taken = {}
		for road in ["overall","followers"]: p.marks_taken[road] = reached(c,road)
	return p.marks_taken

static func reached(c, road: String) -> int:
	var at := now(c,road)
	return ROADS[road][2].filter(func(m): return m <= at).size()

static func taken(c, road: String) -> int: return int(_taken(c).get(road,0))

static func prize(road: String, mark: int) -> int: return 2 if mark >= ROADS[road][2].size()-2 else 1

## How many marks wait to be collected, on one road or on all.
static func waiting(c, road := "") -> int:
	if not active(c): return 0
	if road != "": return maxi(0,reached(c,road)-taken(c,road))
	var sum := 0
	for r in roads(c): sum += waiting(c,r)
	return sum

## Takes everything that waits on a road. Returns the ability points.
static func collect(c, road: String) -> int:
	if road not in roads(c) or waiting(c,road) == 0: return 0
	var sum := 0
	for mark in range(taken(c,road),reached(c,road)): sum += prize(road,mark)
	_taken(c)[road] = reached(c,road)
	c.Skills.of(c)
	c.squad()[9].xp.free += sum
	c.Life.shift(c,{"fans":1.0},"Milestone: "+ROADS[road][0].to_lower())
	c._save()
	return sum

## A letter for every mark, once.
static func notice(c) -> void:
	if not active(c): return
	_taken(c)
	var told: Dictionary = c.squad()[9].get_or_add("marks_told",{})
	for road in roads(c):
		var at := reached(c,road)
		if at > maxi(int(told.get(road,0)),taken(c,road)):
			# One letter is enough, the page shows everything that waits.
			var box: Array = c.squad()[9].get("mail",[])
			c.squad()[9].mail = box.filter(func(m): return m.link != "Milestones")
			c.Inbox.send(c,"mark "+road,"Milestone   /   %s: %s"%[ROADS[road][0],short(ROADS[road][2][at-1])],"Ability points are waiting for you.","Milestones")
		told[road] = at

static func short(n: int) -> String:
	return "%dM"%(n/1000000) if n >= 1000000 else "%dK"%(n/1000) if n >= 10000 else str(n)
