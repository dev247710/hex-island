extends RefCounted

static func paint(canvas:CanvasItem,p:Vector2):
	canvas.draw_circle(p+Vector2(0,2),11,Color("824619"),true,-1,true)
	canvas.draw_circle(p,11,Color("ffc14e"),true,-1,true)
	canvas.draw_circle(p,8,Color("d48220"),true,-1,true)
	canvas.draw_arc(p,10,PI,TAU,22,Color("fff3ad"),2,true)
	canvas.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*6,p+Vector2.RIGHT*4,p+Vector2.DOWN*6,p+Vector2.LEFT*4]),Color("ffda72"))
