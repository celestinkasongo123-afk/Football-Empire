extends Control

const Art = preload("res://ui/art.gd")
var compact := false
var plinth_x := 0.5

func _draw():
	var center = size*0.5
	Art.fade(self,Rect2(Vector2.ZERO,size),Color("0e2767"),Color("2874f6"),true)
	for i in 6:
		var x = size.x*.34+i*size.x*.11
		draw_colored_polygon([Vector2(x,0),Vector2(x+size.x*.053,0),Vector2(x-size.x*.28,size.y),Vector2(x-size.x*.333,size.y)],Color("7aaeff18"))
	for radius in [.35,.40,.41]:
		draw_arc(center,size.y*radius,0,TAU,120,Color("bddaff58"),2,true)
	if compact:
		return
	draw_set_transform(Vector2(size.x*plinth_x,size.y*0.925),0,Vector2(1,.16)*size.y/790.0)
	draw_circle(Vector2.ZERO,210,Color("1033a9"),true,-1,true)
	draw_circle(Vector2.ZERO,186,Color("7095ff"),false,3,true)
