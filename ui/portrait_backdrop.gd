extends Control

func _draw():
	var center = size*0.5
	draw_rect(Rect2(Vector2.ZERO,size),Color("1543cd"))
	draw_circle(center,318,Color("2154ec"),true,-1,true)
	for radius in [282,318,340]:
		draw_arc(center,radius,0,TAU,120,Color("5889fe"),2,true)
	draw_set_transform(Vector2(center.x, size.y-63),0,Vector2(1,0.16))
	draw_circle(Vector2.ZERO,210,Color("1033a9"),true,-1,true)
	draw_circle(Vector2.ZERO,186,Color("7095ff"),false,3,true)
