extends Control

const BRASS = Color("c39454")
const LIGHT = Color("ffe3a2")
var emblem:Texture2D
var height:float

static func install(panel:Panel,close:Button,h:float,icon:Texture2D=null):
	var bar=load("res://window_header.gd").new()
	bar.name="WindowHeader"
	bar.height=h
	bar.emblem=icon
	bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.add_child(bar)
	panel.move_child(bar,0)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom=h
	bar.resized.connect(bar.queue_redraw)
	var border=panel.get_theme_stylebox("panel").duplicate()
	border.corner_radius_top_left=14
	border.corner_radius_top_right=14
	border.border_color=BRASS
	panel.add_theme_stylebox_override("panel",border)
	bar.style_button(close,false)

func style_button(close:Button,back:bool):
	close.text=""
	close.tooltip_text="Back to Quest Book" if back else "Close"
	close.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","focus","disabled"]:
		close.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	close.draw.connect(paint_button.bind(close,back))
	close.mouse_entered.connect(close.queue_redraw)
	close.mouse_exited.connect(close.queue_redraw)

func paint_button(b:Button,back:bool):
	var center:=b.size*0.5
	var hot:=b.is_hovered() or b.has_focus()
	var r:=minf(17,center.y-1)
	b.draw_circle(center,r,Color("0b1923"),true,-1,true)
	b.draw_circle(center,r-1,Color("904430") if hot else Color("582c30"),true,-1,true)
	b.draw_arc(center,r-1,0,TAU,48,LIGHT if hot else BRASS,1.6,true)
	b.draw_arc(center,r-3,PI,TAU,24,Color("ffedbb52"),1,true)
	if back:
		var tip:=center+Vector2(-7,0)
		b.draw_line(tip,center+Vector2(8,0),LIGHT,2.5,true)
		b.draw_polyline(PackedVector2Array([center+Vector2(0,-7),tip,center+Vector2(0,7)]),LIGHT,2.5,true)
		return
	for side in [-1,1]:
		var d:=Vector2(5.5,side*5.5)
		b.draw_line(center-d,center+d,LIGHT,2.4,true)

func _draw():
	var w:=size.x
	if w<60: return
	var h:=height
	var bg:=StyleBoxFlat.new()
	bg.corner_radius_top_left=13
	bg.corner_radius_top_right=13
	bg.bg_color=Color("233e4a")
	draw_style_box(bg,Rect2(1,1,w-2,h-1))
	for y in range(12,int(h)):
		draw_line(Vector2(1,y),Vector2(w-1,y),Color("233e4a").lerp(Color("152631"),(y-12)/(h-12)),1)
	draw_line(Vector2(2,h),Vector2(w-2,h),BRASS,1,true)
	var mid:=Vector2(w/2,h)
	for side in [-1,1]:
		draw_line(mid+Vector2(9*side,-3),mid+Vector2(36*side,-3),BRASS,1,true)
		draw_line(mid+Vector2(36*side,-3),mid+Vector2(42*side,0),BRASS,1,true)
	draw_colored_polygon(PackedVector2Array([mid+Vector2(-8,0),mid+Vector2(0,-5),mid+Vector2(8,0),mid+Vector2(0,5)]),BRASS)
	draw_circle(mid,2.2,LIGHT,true,-1,true)
	if emblem:
		draw_texture_rect(emblem,Rect2(14,(h-38)/2,38,38),false)


const PAGE_BLUE:="203c50"
const TAB_EDGE:="7ba6bc"

static func add_tab_body(panel:Panel,top:int):
	var body:=Panel.new()
	body.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.add_child(body)
	panel.move_child(body,0)
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.offset_top=top
	body.offset_left=1
	body.offset_right=-1
	body.offset_bottom=-1
	var style:=StyleBoxFlat.new()
	style.bg_color=Color(PAGE_BLUE)
	style.corner_radius_bottom_left=15
	style.corner_radius_bottom_right=15
	style.border_color=Color(TAB_EDGE)
	style.border_width_top=2
	body.add_theme_stylebox_override("panel",style)

static func style_page_tab(tab:Button,font:Font):
	tab.add_theme_font_override("font",font)
	tab.toggle_mode=true
	tab.focus_mode=Control.FOCUS_NONE
	tab.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","hover_pressed"]:
		var active:bool=state in ["pressed","hover_pressed"]
		var style:=StyleBoxFlat.new()
		style.bg_color=Color(PAGE_BLUE if active else ("1d3548" if state=="hover" else "101e2b"))
		style.border_color=Color(TAB_EDGE if active else "415c70")
		style.corner_radius_top_left=8
		style.corner_radius_top_right=8
		style.border_width_top=2 if active else 1
		style.border_width_left=1
		style.border_width_right=1
		tab.add_theme_stylebox_override(state,style)
		var key:String="font_color" if state=="normal" else "font_"+state+"_color"
		tab.add_theme_color_override(key,Color("ffda93" if active else ("eef7ff" if state=="hover" else "b2c9d7")))
