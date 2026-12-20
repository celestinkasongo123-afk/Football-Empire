extends Button

const Art = preload("res://ui/art.gd")
var brand = {}
var photo := -1
var tab := false
var current := false
var caption := ""
var anchor := 0.5

func _init():
	for state in ["normal","hover","focus","pressed","hover_pressed"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	gui_input.connect(preload("res://ui/pad.gd").hover.bind(self))
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)

func _draw():
	var active = has_focus()
	var accent = brand.get("accent",Art.LIME)
	var area = Rect2(Vector2.ZERO,size)
	if tab:
		if active:
			draw_rect(area,accent)
		elif current:
			draw_rect(Rect2(0,size.y-5,size.x,5),accent)
		var tone = Color("071836") if active else accent if current else Color("deebff")
		draw_string(Art.UI,Vector2(0,size.y*.5+11),caption,HORIZONTAL_ALIGNMENT_CENTER,size.x,33,tone)
		return
	draw_rect(area,Color("081932"))
	if photo>=0:
		Art.photo(self,photo,area,anchor)
		if photo==3:
			draw_rect(area,Color("0412358b"))
		else:
			Art.fade(self,area,Color("03112ce0"),Color("081c3a00"))
		Art.fade(self,area,Color("08153500"),Color("040f27c0"),true)
	else:
		Art.fade(self,area,brand.get("panel",Color("1b365a")),brand.get("base",Color("0c203e")))
	if active:
		Art.fade(self,area,Color(brand.get("stripe",Color("0b51e5")),.55),Color("0061ff00"))
		draw_rect(area.grow(3),accent,false,5)
		var end = size
		draw_colored_polygon([end,end-Vector2(51,0),end-Vector2(35,36),end-Vector2(0,36)],accent)
		draw_polyline([end-Vector2(24,27),end-Vector2(15,18),end-Vector2(24,9)],Color("061532"),4,true)
	else:
		draw_rect(area,Color("9bc6ff66"),false,2)
