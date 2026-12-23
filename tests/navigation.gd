extends SceneTree
var app
func _initialize():
	call_deferred("run")

# Verify directional navigation from initial focus, independent of tab order.
func check(screen):
	var seen = []
	var pending = [root.gui_get_focus_owner()]
	while not pending.is_empty():
		var item = pending.pop_back()
		if not item or item in seen:
			continue
		seen.append(item)
		for direction in 4:
			pending.append(item.find_valid_focus_neighbor(direction))
	for child in app.canvas.get_children():
		if child is Button and not child.disabled and child not in seen:
			push_error("Unreachable button on ",screen," at ",child.position)
			assert(false)
	print(screen,": ",seen.size()," controls reachable")

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	check("Home")
	app.open_career("player")
	check("Creation")
	app.creator.save()
	for tab in ["Central","League","Results","Season","Records","Squad"]:
		app.hub(tab)
		check(tab)
	app.club_ui.development(app)
	check("Development")
	for section in 5:
		app.club_ui.pathway(app,section)
		check("My career %d"%section)
	app.career.begin("player",12,0)
	app.career.set_origin(2,"Right","DR Congo","ST")
	for years in [1,2,3]:
		app.club_ui.review(app,0,years,true)
		check("Contract %d"%years)
	for i in 8:
		app.career.Inbox.send(app.career,str(i),"Selection","Test","Manager")
	app.hub("Central")
	check("Hub with unread mail")
	app.club_ui.inbox(app)
	check("Inbox")
	app.club_ui.inbox(app,1)
	check("Older messages")
	app.club_ui.reject_offer(app,0)
	check("Offers after rejection")
	var c=app.career
	c.Pathway.loan(c,c.Pathway.hosts(c)[0],true)
	c.squad()[9].loan.minutes=270
	preload("res://career/buyout.gd").track(c,90,8.0)
	app.club_ui.pathway(app,2)
	check("Loan options")
	app.club_ui.loan_report(app)
	check("Permanent bid")
	app.open_career("manager")
	check("Manager")
	app.career.begin("manager",12,0)
	for i in 4:
		app.club_ui.agents(app,0,i)
		check("Market %d"%i)
	app.title()
	await process_frame
	quit()
