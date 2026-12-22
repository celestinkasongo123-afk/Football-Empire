extends RefCounted

const Rules=preload("res://career/challenge.gd")
const TITLES={"stops":"Tackles + interceptions","chances":"Chances created","on_target":"Shots on target","dribbles":"Dribbles"}

static func live(a):
	var row=a.game.stats[9]
	if not row.has("challenge"): return null
	a.rect(60,852,506,74,a.INK)
	var l=a.home.type(a,"",84,860,22,470,a.PAPER)
	l.size.y=66
	refresh(l,row)
	return l

static func refresh(l,row):
	var d=row.challenge
	var value=Rules.count(row)
	l.text="%s    %s   %d/%d\nCompleted passes   %d/%d"%[d.position,TITLES[d.key],value,d.target,row.completed,d.passes]

static func report(a):
	var row=a.game.stats[9]
	if not row.has("challenge"): return
	var d=row.challenge
	a.rect(947,394,853,339,a.PANEL)
	a.home.type(a,"%s    /    MATCH OBJECTIVES"%d.position,986,423,34,770,a.LIME,true)
	var counts=[Rules.count(row),row.completed]
	for i in 2:
		var target=[d.target,d.passes][i]
		var y=508+i*65
		var tone=a.LIME if counts[i]>=target else a.PAPER
		a.label([TITLES[d.key],"Completed passes"][i],987,y,30,tone,488)
		a.label("%d / %d"%[counts[i],target],1520,y,31,tone,220)
	a.label("Red card   /   No bonus" if row.reds else "Manager trust    +%d"%d.bonus,987,657,29,a.LIME,740)
