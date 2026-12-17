extends RefCounted

# Transparent equipment sheets use the base atlas dimensions and registration.
# Rows: southeast, east, northeast. Columns: idle, contact, extended stride.
enum Slot { LEGS, CHEST, CLOAK, HEAD }
const BASE := preload("res://traveler.png")
const CENTERS := [233,626,1030]
const FEET := [401,819,1237]
var equipment: Array[Texture2D] = [null,null,null,null]
var facing := Vector2(1,1)

func equip(slot:Slot, sheet:Texture2D) -> bool:
	if sheet and sheet.get_size()!=BASE.get_size(): return false
	equipment[slot] = sheet
	return true

func paint(canvas:Node2D, anchor:Vector2, scale_factor:float, moving:bool, phase:float, clock:float):
	var row := 1 if facing.y==0 else (2 if facing.y<0 else 0)
	var column := 0
	var rise := sin(clock*3)*0.55
	if moving:
		column = [0,1,2,1][mini(int(phase*4),3)]
		rise = 2.8*sin(phase*PI)
	var source := Rect2(CENTERS[column]-184,FEET[row]-401,368,406)
	var target := Rect2(-23,10-rise-50.125,46,50.75)
	var flip := -1.0 if facing.x<0 else 1.0
	canvas.draw_set_transform(anchor,0,Vector2(flip,1)*scale_factor)
	if row!=2 and equipment[Slot.CLOAK]:
		canvas.draw_texture_rect_region(equipment[Slot.CLOAK],target,source)
	canvas.draw_texture_rect_region(BASE,target,source)
	for slot in [Slot.LEGS,Slot.CHEST,Slot.CLOAK,Slot.HEAD]:
		if slot==Slot.CLOAK and row!=2: continue
		if equipment[slot]: canvas.draw_texture_rect_region(equipment[slot],target,source)
