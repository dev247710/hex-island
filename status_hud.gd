extends Control

const Combat:=preload("res://combat.gd")
const GOLD:=Color("f3ce85")
@onready var bag=get_parent()
var zone
var last_hp:=-1
var last_mp:=-1
var notices:=VBoxContainer.new()

func _ready():
	mouse_filter=MOUSE_FILTER_STOP
	mouse_default_cursor_shape=CURSOR_POINTING_HAND
	tooltip_text="Profile"
	texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(notices)
	notices.mouse_filter=MOUSE_FILTER_IGNORE
	bag.skills.gained.connect(on_gain)
	bag.location.visibility_changed.connect(layout)
	get_viewport().size_changed.connect(layout)
	layout()

func _gui_input(event:InputEvent):
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		if bag.profile.button.is_visible_in_tree():
			bag.profile.toggle()

func zone_rect(view:Vector2)->Rect2:
	return Rect2(8,8,roundf(clampf(view.x*0.53,164,262)),80)

func layout():
	var area:=zone_rect(get_viewport_rect().size)
	size=area.size
	position=area.position
	notices.position=Vector2(5,size.y+2)
	notices.size.x=size.x-10
	queue_redraw()

func _process(_delta):
	var hp:int=zone.hero_hp if is_instance_valid(zone) and (zone.battling or zone.returning) else -1
	var mp:=floori(zone.fight.mana) if hp>=0 and zone.fight!=null else -1
	if hp!=last_hp or mp!=last_mp:
		last_mp=mp
		last_hp=hp
		queue_redraw()

func on_gain(points:float,source:String):
	if is_instance_valid(zone) and zone.visible:
		zone.float_xp(points,source)
		return
	var line:=Label.new()
	line.mouse_filter=MOUSE_FILTER_IGNORE
	line.text="%s   +%s XP"%[source,str(points)]
	line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	line.add_theme_font_size_override("font_size",14 if size.x>=190 else 12)
	line.add_theme_constant_override("outline_size",5)
	line.add_theme_color_override("font_outline_color",Color("17141f"))
	line.add_theme_color_override("font_color",GOLD if points else Color("e1dcd3"))
	notices.add_child(line)
	var anim:=line.create_tween()
	anim.tween_interval(1.35)
	anim.tween_property(line,"modulate:a",0.0,0.45)
	anim.tween_callback(line.queue_free)

func caption(text:String,x:float,y:float,width:float,px:int,color:Color):
	var pos:=Vector2(x,y)
	draw_string_outline(ThemeDB.fallback_font,pos,text,HORIZONTAL_ALIGNMENT_CENTER,width,px,3,Color("151422"))
	draw_string(ThemeDB.fallback_font,pos,text,HORIZONTAL_ALIGNMENT_CENTER,width,px,color)

const BEZEL:=preload("res://portrait_bezel.png")
const ART:=preload("res://hud_crest.png")

func bar_shape(area:Rect2,ink:Color,ratio:=1.0):
	var cut:=minf(area.size.y*0.55,area.size.x*0.25)
	var tip:=area.end.x
	var mid:=area.get_center().y
	var left:=area.position.x
	var right:=left+area.size.x*ratio
	if right<=left: return
	var base:=minf(right,tip-cut)
	var top:=area.position.y
	var bottom:=area.end.y
	var points:=PackedVector2Array([Vector2(left,top),Vector2(base,top)])
	if right>base:
		var inset:float=(right-base)/cut*area.size.y*0.5
		points.append(Vector2(right,top+inset))
		if bottom-inset>mid+0.01: points.append(Vector2(right,bottom-inset))
	points.append(Vector2(base,bottom))
	points.append(Vector2(left,bottom))
	draw_colored_polygon(points,ink)

func meter(y:int,h:int,value:float,total:int,tint:Color):
	var area:=Rect2(58,y,size.x-63,h)
	bar_shape(area.grow(3),Color("211820"))
	bar_shape(area.grow(2),GOLD)
	bar_shape(area.grow(1),Color("291e24"))
	bar_shape(area,Color("192431"))
	if value>0:
		var ratio:=clampf(value/maxi(1,total),0,1)
		var start:=79.0 if y<45 else 75.0
		var end:=start+ceilf((area.end.x-start)*ratio)
		bar_shape(area,tint,(end-area.position.x)/area.size.x)
	var text:="%d / %d"%[floori(value),total]
	var px:=13 if size.x>210 else 12
	while px>9 and ThemeDB.fallback_font.get_string_size(text,0,-1,px).x>area.size.x-38: px-=1
	caption(text,82,y+roundf((h+px*0.72)/2),area.size.x-30,px,Color.WHITE)

func _draw():
	var active:bool=is_instance_valid(zone) and (zone.battling or zone.returning) and zone.fight!=null
	var battle=zone.fight if active else Combat.new(bag)
	var hp:int=zone.hero_hp if active else battle.health
	var magic:bool=battle.max_mana>0
	var identity:Dictionary=get_tree().get_meta("identity",{})
	var username:=str(identity.get("username","Traveler"))
	var font:Font=bag.location.serif
	var px:=17 if size.x>210 else 15
	while px>10 and font.get_string_size(username,0,-1,px).x>size.x-90: px-=1
	if font.get_string_size(username,0,-1,px).x>size.x-90:
		while username.length()>1 and font.get_string_size(username+"…",0,-1,px).x>size.x-90:
			username=username.left(-1)
		username+="…"
	var name_pos:=Vector2(82,18 if magic else 25)
	draw_string_outline(font,name_pos,username,0,-1,px,5,Color("171223"))
	draw_string(font,name_pos,username,0,-1,px,Color("fff2d3"))
	meter(26 if magic else 34,16 if magic else 19,hp,battle.health,Color("c72b38"))
	if magic:
		meter(49,15,battle.mana,battle.max_mana,Color("2168c8"))
	draw_texture_rect(BEZEL,Rect2(0,0,80,80),false)
	bag.profile.Appearance.draw_face(self,Vector2(39.5,40),35.5,bag.profile.face_id,false)
	draw_texture_rect(BEZEL,Rect2(1,50,28,28),false)
	caption(str(bag.skills.level),1,68,28,12 if bag.skills.level<100 else 10,Color.WHITE)
	draw_xp()

func draw_xp():
	var view:=get_viewport_rect().size
	var origin:=Vector2(0,view.y-13)-global_position
	var ratio:=clampf(float(bag.skills.level_xp)/maxi(1,bag.skills.next_cost),0,1)
	draw_rect(Rect2(origin,Vector2(view.x,13)),Color("121323"))
	draw_rect(Rect2(origin,Vector2(view.x,1)),Color("cdab6b"))
	if ratio>0:
		draw_texture_rect_region(ART,Rect2(origin+Vector2(0,2),Vector2(ceilf(view.x*ratio),10)),Rect2(38,1134,1174*ratio,60))
	for i in range(1,10):
		draw_rect(Rect2(origin+Vector2(roundf(view.x*i/10),2),Vector2(1,10)),Color("ffebc060"))
	caption("%s / %d XP"%[str(bag.skills.level_xp),bag.skills.next_cost],origin.x,origin.y+11,view.x,11,Color.WHITE)
