extends SceneTree
# Real clicks on rows with arrows, and the pop-up that shows every choice.
var a

func _initialize():
	call_deferred("run")

func click(at: Vector2) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = a.canvas.get_viewport().get_final_transform()*a.canvas.get_global_transform_with_canvas()*at
		event.global_position = event.position
		root.push_input(event)
		await process_frame

func row(text: String) -> Button:
	for b in a.canvas.get_children():
		if b is Button and b.text.begins_with(text): return b
	return null

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	a.career.begin("player",3,1,false)
	a.profile(true)
	var make = a.creator
	make.name_field.text = "John Price"
	make.draw(2)
	for i in 3: await process_frame
	# Left goes back, right goes forward, also past the ends.
	var total: int = make.options("cut").size()
	make.value.cut = 1
	make.refresh()
	for i in 2: await process_frame
	var b: Button = make.rows.cut
	assert(b.arrows.x > 0 and b.arrows.y > b.arrows.x)
	for step in [[b.arrows.x,0],[b.arrows.x,total-1],[b.arrows.x,total-2],[b.arrows.y,total-1],[b.arrows.y,0]]:
		await click(b.position+Vector2(step[0],b.size.y*.5))
		assert(a.page=="profile" and make.value.cut==step[1])
	# The middle opens every choice with the player on it.
	await click(b.position+Vector2(620,b.size.y*.5))
	assert(a.page=="picker" and a.picker.tiles.size()==total)
	assert(a.picker.tiles[0].has_focus())
	a.picker.tiles[7].grab_focus()
	assert(make.value.cut==7 and a.picker.focused==7 and make.preview.model.head.global_transform.is_finite())
	a.picker.cancel()
	assert(a.page=="profile" and make.value.cut==0 and make.name_draft=="John Price" and make.rows.cut.has_focus())
	make.press("cut")
	for i in 2: await process_frame
	var tile: Button = a.picker.tiles[3]
	await click(a.picker.box.position+tile.position+tile.size*.5)
	assert(a.page=="profile" and make.value.cut==3)
	# Escape closes the pop-up without a change.
	make.press("cut")
	a.picker.tiles[5].grab_focus()
	var escape := InputEventAction.new()
	escape.action = "ui_cancel"
	escape.pressed = true
	a._input(escape)
	assert(a.page=="profile" and make.value.cut==3)
	# Countries can be searched, with or without accents.
	make.draw(5)
	make.press("nation")
	assert(a.picker.tiles.size()==make.nations().size() and a.picker.field!=null)
	for entry in [["cote","Côte d'Ivoire"],["BRAZ","Brazil"],["congo","DR Congo"]]:
		a.picker.field.text = entry[0]
		a.picker.fill()
		var names: Array = a.picker.tiles.keys().map(func(i): return make.nations()[i])
		if entry[1] in make.nations(): assert(entry[1] in names and names.size()<6)
	var brazil: int = make.nations().find("Brazil")
	a.picker.field.text = "bra"
	a.picker.fill()
	a.picker.choose(brazil)
	assert(a.page=="profile" and make.value.nation==brazil)
	# Every row with more than three choices has a pop-up that works.
	var opened := 0
	for tab in make.TABS.size():
		make.draw(tab)
		for id in make.TABS[tab][1]:
			var before: int = make.value[id]
			make.press(id)
			if a.page!="picker":
				assert(make.options(id).size()<=3 or id in ["area","roll"])
				continue
			opened += 1
			var most: int = a.picker.MOST
			assert(a.picker.tiles.size()>=mini(most,make.options(id).size()-1))
			a.picker.tiles.values()[-1].grab_focus()
			a.picker.choose(a.picker.tiles.keys()[-1])
			assert(a.page=="profile" and make.value[id]==mini(most,make.options(id).size())-1)
			make.value[id] = before
	# Thousands of recorded names: the search finds one, and it stays on the player.
	make.draw(5)
	make.press("called")
	a.picker.field.text = "mbappe"
	a.picker.fill()
	assert(a.picker.tiles.size()==1)
	a.picker.choose(a.picker.tiles.keys()[0])
	assert(make.shown("called")=="Mbappé" and make._heard()=="mbappé")
	make.value.called = 0
	make.name_field.text = "Sam Qqxy"
	assert("No name" in make.shown("called"))
	make.name_field.text = "Sam Okafor"
	assert(make.shown("called")=="Your surname")
	assert(opened>=17)
	assert(make.options("celebration").size()==6)
	# Two choices are swapped by the row itself.
	make.draw(3)
	var foot: int = make.value.foot
	make.press("foot")
	assert(a.page=="profile" and make.value.foot==1-foot)

	# Settings and clubs follow the same rule.
	a.options.panel(a,"weather")
	for i in 3: await process_frame
	var weather: int = a.options.weather
	b = row("Conditions") if row("Conditions") else a.first
	await click(b.position+Vector2(b.arrows.x,b.size.y*.5))
	assert(a.options.weather==posmod(weather-1,a.options.Climate.CHOICES.size()))
	a.selection.choose(a,"quick")
	for i in 3: await process_frame
	var club: int = a.selection.sides[0]
	b = row("Club")
	await click(b.position+Vector2(b.arrows.x,b.size.y*.5))
	assert(a.page=="select" and a.selection.sides[0]!=club)
	b = row("Club")
	for i in 2: await process_frame
	await click(b.position+Vector2(b.arrows.y,b.size.y*.5))
	assert(a.selection.sides[0]==club)
	b = row("Club")
	await click(b.position+Vector2(60,b.size.y*.5))
	assert(a.page=="picker" and a.picker.tiles.size()>=10)
	a.picker.choose(2)
	assert(a.page=="select" and a.selection.sides[0]!=a.selection.sides[1])
	print("Arrows both ways, pop-ups with search and ",opened," creator lists passed")
	quit()
