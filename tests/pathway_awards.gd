extends SceneTree
func _initialize():
	assert(OS.get_environment("FE_TEST")=="1")
	var c=preload("res://career/career.gd").new()
	c.begin("player",0,0)
	c.set_origin(2,"Right","DR Congo","ST")
	c.offers=[{"club":1,"wage":1000,"years":2,"bonus":0,"fee":0,"fit":-10}]
	c.Pathway.negotiate(c,0)
	assert(c.offers[0].reply.begins_with("Declined") and c.offers[0].wage==1000)
	for i in c.rounds():
		c.advance(4,0,3,1)
	assert(c.resume("player"))
	var p=c.squad()[9]
	var log=str(p.journal)
	assert("League champion" in log and "50 league goals" in log)
	# The prize for the goals is handed over at the awards night, not before.
	assert("Golden Boot" not in log and c.Prizes.tonight(c)=="league")
	c.advance(1,0,1,0)
	assert("Golden Boot 2027" in str(c.squad()[9].journal) and "Top Scorer" not in str(c.squad()[9].journal))
	assert(c.Pathway.reputation(c)==100)
	print("Rejected counter, top scorer, champion, 50 goals and reputation cap passed")
	quit()
