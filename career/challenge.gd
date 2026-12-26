extends RefCounted

# Targets use the minutes offered at kick-off, never the minutes of the outgoing starter.
static func start(row,position):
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
	row.challenge={"position":position,"key":key,"target":ceili(target*minutes/90.0),
		"passes":ceili(passes*minutes/90.0),"minutes":minutes}

static func count(row):
	match row.challenge.key:
		"stops": return row.tackles+row.interceptions
		"hands": return row.get("saves",0)+row.get("claims",0)+row.get("punches",0)+row.get("smothers",0)
		"chances": return maxi(row.chances,row.assists)
		"on_target": return maxi(row.on_target,row.goals)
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
