extends Control

const Combat:=preload("res://combat.gd")
const GOLD:=Color("f3ce85")
@onready var bag=get_parent()
var zone
var last_hp:=-1
var notices:=VBoxContainer.new()

func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(notices)
	notices.mouse_filter=MOUSE_FILTER_IGNORE
	bag.skills.gained.connect(on_gain)
	bag.location.visibility_changed.connect(layout)
	get_viewport().size_changed.connect(layout)
	layout()

func zone_rect(view:Vector2)->Rect2:
	return Rect2(8,8,clampf(view.x*0.51,150,230),60)

func layout():
	var area:=zone_rect(get_viewport_rect().size)
	size=area.size
	if not bag.location.visible: position=area.position
	notices.position=Vector2(5,size.y+2)
	notices.size.x=size.x-10
	queue_redraw()

func _process(_delta):
	var hp:int=zone.hero_hp if is_instance_valid(zone) and (zone.battling or zone.returning) else -1
	if hp!=last_hp:
		last_hp=hp
		queue_redraw()

func on_gain(points:float,source:String):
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

func meter(y:float,n:float,total:int,tint:Color,text:String):
	var track:=Rect2(59,y,size.x-68,19)
	draw_rect(track.grow(1),Color("846946"))
	draw_rect(track,Color("101b26"))
	track.size.x*=clampf(n/total,0,1)
	draw_rect(track,tint)
	draw_rect(Rect2(track.position,Vector2(track.size.x,2)),Color(1,1,1,0.22))
	caption(text,59,y+14,size.x-68,12 if size.x>=184 else 10,Color.WHITE)

func _draw():
	var frame:=StyleBoxFlat.new()
	frame.bg_color=Color("162533f5")
	frame.border_color=Color("c59a5e")
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(12)
	frame.shadow_size=4
	frame.shadow_color=Color("120d1d70")
	draw_style_box(frame,Rect2(Vector2.ZERO,size))
	var center:=Vector2(30,25)
	draw_circle(center,22,Color("33505a"))
	draw_arc(center,22,0,TAU,48,GOLD,1.4,true)
	bag.profile.traveler.paint(self,center+Vector2(0,16),0.98,false,0,0,Vector2.ONE)
	draw_set_transform(Vector2.ZERO)
	caption("Lv %d"%bag.skills.level,2,56,56,13,GOLD)
	var active:bool=is_instance_valid(zone) and (zone.battling or zone.returning)
	var maximum:int=zone.fight.health if active else Combat.new(bag).health
	var current:int=zone.hero_hp if active else maximum
	meter(8,current,maximum,Color("ba4143"),"%d / %d HP"%[current,maximum])
	meter(33,bag.skills.level_xp,bag.skills.next_cost,Color("157f99"),"%s / %d XP"%[str(bag.skills.level_xp),bag.skills.next_cost])
