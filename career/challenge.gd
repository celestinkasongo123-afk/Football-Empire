extends RefCounted

# Targets use the minutes offered at kick-off, never the minutes of the outgoing starter.
# `turn` picks one of the jobs of a position, 0 is the usual one.
const JOBS = {"ST":[["on_target",2],["on_target",3],["box",1]],"LW":[["dribbles",2],["crosses_ok",2],["chances",2]],"RW":[["dribbles",2],["crosses_ok",2],["chances",2]],
	"DM":[["stops",3],["progress",4],["longs_ok",2]],"CB":[["stops",3],["longs_ok",2],["stops",4]],"LB":[["stops",3],["crosses_ok",2],["progress",3]],"RB":[["stops",3],["crosses_ok",2],["progress",3]],
	"AM":[["chances",1],["box",3],["throughs_ok",2],["chances",3]],"CM":[["chances",1],["progress",5],["longs_ok",2],["stops",3]]}

static func start(row,position,turn=0):
	var minutes=row.get("minutes",0)
	if minutes<=0: return
	var key="chances"
	var target=1
	var passes=8
	match position:
		"ST":
			key="on_target"
			target=2
			passes=4
		"LW","RW":
			key="dribbles"
			target=2
			passes=5
		"DM","CB","LB","RB":
			key="stops"
			target=3
			passes=6
		"AM","CM":
			passes=10
		"GK":
			key="hands"
			target=4
			passes=4
	if turn>0 and JOBS.has(position):
		var job=JOBS[position][turn%JOBS[position].size()]
		key=job[0]
		target=job[1]
	row.challenge={"position":position,"key":key,"target":ceili(target*minutes/90.0),
		"passes":ceili(passes*minutes/90.0),"minutes":minutes}

static func count(row):
	match row.challenge.key:
		"stops": return row.tackles+row.interceptions
		"hands": return row.get("saves",0)+row.get("claims",0)+row.get("punches",0)+row.get("smothers",0)
		"chances": return maxi(row.chances,row.assists)
		"on_target": return maxi(row.on_target,row.goals)
		"crosses_ok","longs_ok","throughs_ok","progress","box": return row.get(row.challenge.key,0)
	return row.dribbles

static func settle(c,row):
	if not row.has("challenge") or row.challenge.has("bonus"): return
	var d=row.challenge
	var hits=int(row.completed>=d.passes)+int(count(row)>=d.target)
	d.bonus=mini(hits,100-c.trust) if row.get("minutes",0)>0 and row.get("reds",0)==0 else 0
	c.trust+=d.bonus
	var p=c.squad()[9]
	p.challenge_hits=p.get("challenge_hits",0)+hits
	if p.challenge_hits/10>(p.challenge_hits-hits)/10:
		c.Pathway.milestone(c,"%d match objectives completed"%(p.challenge_hits/10*10))
