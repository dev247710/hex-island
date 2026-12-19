extends Control

const Tiers:=preload("res://tiers.gd")
const WEAPONS:=[17,19,20,22,23,24,25,26,27,28,33,34]
const ARMOR:=[9,12,15]
const ACCESSORIES:=[18,29,30,21,32,31]
const DUAL_WIELD:=-1
var COMBAT:=WEAPONS+[DUAL_WIELD,21,32,31]+ARMOR
var CRAFTING:=WEAPONS+[8,9,10,11,12,13,14,15,16]+ACCESSORIES
const NAMES:=["Heavy Helm","Heavy Chest","Heavy Legs","Medium Helm","Medium Chest","Medium Legs","Light Hood","Light Chest","Light Legs"]
const XP_PER_LEVEL:=100 # Skill ranks only.
const CHARACTER_COSTS:=[25,125,160,200,240,285,335,390,450]
const COST_GROWTH:=60
const PAGE_SIZE:=10
const HARVEST:=[3,2,1,0]
var xp:=[{},{},{}]
const MATERIALS:=[7,6,5,4]
const RESOURCES:=HARVEST+MATERIALS
var finish:=preload("res://skill_icons.gd").finish()
var sections:Array[Label]=[]

func skill_keys() -> Array:
	return [COMBAT,CRAFTING,RESOURCES][category]

func skill_level(group:int,key:int)->int:
	return 1+int(xp[group].get(key,0))/XP_PER_LEVEL

static func harvest_requirement(tier:int)->int:
	if tier==1: return 1
	if tier==2: return 2
	return 10

func can_harvest(id:int)->bool:
	var key:=id%Tiers.STRIDE
	return key in HARVEST and skill_level(2,key)>=harvest_requirement(Tiers.tier_of(id))

func harvested(id:int):
	var key:=id%Tiers.STRIDE
	if can_harvest(id):
		grant(2,key,10)
		earn(5,"Skinning" if key==3 else "Gathering")

signal gained(points:float,source:String)
var experience:=0.0
var level:=1
var level_xp:=0.0
var next_cost:int=CHARACTER_COSTS[0]

static func cost_for(rank:int)->int:
	if rank<=CHARACTER_COSTS.size(): return CHARACTER_COSTS[rank-1]
	return CHARACTER_COSTS.back()+COST_GROWTH*(rank-CHARACTER_COSTS.size())

func load_character():
	experience=maxf(0.0,town.discoveries.get_value("player","experience",0))
	level=1
	level_xp=experience
	if not town.discoveries.has_section_key("player","progression_version") and experience>0:
		# Keep the old level and its fractional progress on the first load.
		level=1+int(experience)/100
		level_xp=(int(experience)%100)*cost_for(level)/100
		var n:=maxi(0,level-1-CHARACTER_COSTS.size())
		experience=level_xp+n*CHARACTER_COSTS.back()+COST_GROWTH*n*(n+1)/2
		for i in mini(level-1,CHARACTER_COSTS.size()): experience+=CHARACTER_COSTS[i]
	advance_level()

func advance_level():
	next_cost=cost_for(level)
	while level_xp>=next_cost:
		level_xp-=next_cost
		level+=1
		next_cost=cost_for(level)

func encounter_xp(enemy_level:int,won:bool)->float:
	var gap:=level-enemy_level
	if gap>=2: return 0.0
	# Reward a tougher win, capped at three levels above the player.
	var base:=9+4*(enemy_level-1)
	var reward:=base*(1.0+0.25*clampi(-gap,0,3)) if won else 3.0
	return reward*(0.5 if gap==1 else 1.0)

func earn(points:float,source:String=""):
	if points<=0:
		if points==0 and source!="": gained.emit(points,source)
		return
	experience+=points
	level_xp+=points
	advance_level()
	town.discoveries.set_value("player","progression_version",1)
	town.discoveries.set_value("player","experience",experience)
	town.discoveries.set_value("player","skills",xp.duplicate(true))
	if town.save_progress()!=OK: push_warning("Could not save player XP.")
	bag.profile.refresh()
	if source!="": gained.emit(points,source)

var category:=0
var page:=0
var frame:=Control.new()
var tabs:Array[Button]=[]
var rows:=[]
var previous:Button
var next:Button
var counter:Label
const CATEGORY_ART:=preload("res://skill_categories.png")
@onready var bag=get_parent()
@onready var town=get_node("../../Town")

func grant(group:int,key:int,amount:int):
	xp[group][key]=xp[group].get(key,0)+amount
	if frame.is_visible_in_tree() and group==category: refresh()

func combat_hit(attacking:bool,gear:Array=bag.profile.worn):
	var distinct:={}
	for slot in ([3,4] if attacking else [0,1,2]):
		if gear[slot]<0: continue
		var key:int=gear[slot]%Tiers.STRIDE
		if attacking:
			if key not in WEAPONS: continue
		else:
			key=ARMOR[(key-8)/3]
		distinct[key]=true
	var off:int=gear[4]%Tiers.STRIDE
	if attacking:
		if off in [31,32]: distinct[off]=true
		elif off in WEAPONS and gear[3]>=0 and gear[3]%Tiers.STRIDE in WEAPONS:
			distinct[DUAL_WIELD]=true
	elif off==21: distinct[off]=true
	for key in distinct: grant(0,key,5)

func crafted(id:int):
	var key:=id%Tiers.STRIDE
	if key in MATERIALS:
		grant(2,key,10)
		earn(5)
	elif key in CRAFTING:
		grant(1,key,10)
		earn(25)

func skill_name(key:int,group:int=category) -> String:
	if group==2: return ["Woodcutting","Mining","Gathering","Skinning","Woodworking","Smelting","Weaving","Tanning"][key]
	if key==DUAL_WIELD: return "Dual Wield"
	if key>=17: return Tiers.GEAR[Tiers.OFFSETS.find(key)]
	if group==0: return ["Heavy Armor","Medium Armor","Light Armor"][ARMOR.find(key)]
	return NAMES[key-8]

func caption(parent:Control,px:int,ink:String) -> Label:
	var l:=Label.new()
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",Color(ink))
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func action(text:String,callback:Callable) -> Button:
	var b:=Button.new()
	bag.profile.style(b)
	b.text=text
	b.pressed.connect(callback)
	frame.add_child(b)
	return b

func setup_categories():
	var sheet:=CATEGORY_ART
	for i in 3:
		var button:=action(["Combat","Crafting","Resources"][i],choose.bind(i))
		button.toggle_mode=true
		var label=caption(button,13,"ffdc89")
		label.text=button.text
		button.text=""
		button.tooltip_text=label.text
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.size=Vector2(100,20)
		label.position=Vector2(0,49)
		var art=TextureRect.new()
		art.mouse_filter=Control.MOUSE_FILTER_IGNORE
		art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var part=AtlasTexture.new()
		part.atlas=sheet
		part.region=Rect2(i*sheet.get_width()/3.0,0,sheet.get_width()/3.0,sheet.get_height())
		art.texture=part
		art.position=Vector2(29,4)
		art.size=Vector2(42,42)
		button.add_child(art)
		for state in ["normal","hover","pressed","hover_pressed"]:
			var on=state in ["pressed","hover_pressed"]
			var style=bag.box("51402d" if on else "112534","ffce76" if on else "668092")
			style.set_border_width_all(2 if on else 1)
			style.set_corner_radius_all(25)
			style.expand_margin_left=-25
			style.expand_margin_right=-25
			style.expand_margin_bottom=-20
			if on:
				style.shadow_size=9
				style.shadow_color=Color("f0b84a55")
			button.add_theme_stylebox_override(state,style)
		button.mouse_entered.connect(art.set_modulate.bind(Color.WHITE))
		button.mouse_exited.connect(update_button.bind(button,art,label))
		tabs.append(button)

func update_button(button,art,label):
	var on=button.button_pressed
	art.modulate=Color.WHITE if on or button.is_hovered() else Color("afb9c6")
	label.add_theme_color_override("font_color",Color("ffda87" if on else "c2d4db"))

func _ready():
	name="Skills"
	load_character()
	xp=town.discoveries.get_value("player","skills",xp).duplicate(true)
	bag.profile.refresh()
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	bag.profile.frame.add_child(frame)
	frame.hide()
	setup_categories()
	for section in ["Harvesting","Refining"]:
		var heading:=caption(frame,17,"ffcf86")
		heading.text=section
		heading.add_theme_font_override("font",town.serif)
		sections.append(heading)
	for i in PAGE_SIZE:
		var card:=Panel.new()
		card.add_theme_stylebox_override("panel",bag.box("1e333f","344f59"))
		frame.add_child(card)
		var icon:=TextureRect.new()
		icon.material=finish
		icon.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		card.add_child(icon)
		var crossed:=TextureRect.new()
		crossed.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		crossed.material=finish
		crossed.flip_h=true
		crossed.texture_filter=icon.texture_filter
		icon.add_child(crossed)
		crossed.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var label:=caption(card,15,"fff1d2")
		var level:=caption(card,13,"ffce83")
		level.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		var amount:=caption(card,12,"bdd0d7")
		amount.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		var bar:=ProgressBar.new()
		bar.show_percentage=false
		bar.max_value=XP_PER_LEVEL
		bar.add_theme_stylebox_override("background",bag.box("0c1c26","0c1c26"))
		bar.add_theme_stylebox_override("fill",bag.box("62c9b1","62c9b1"))
		card.add_child(bar)
		rows.append([card,icon,label,level,amount,bar])
	previous=action("‹",turn.bind(-1))
	next=action("›",turn.bind(1))
	counter=caption(frame,14,"efcb93")
	counter.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	resized.connect(layout)
	layout()
	choose(0)

func choose(group:int):
	category=group
	page=0
	layout()
	refresh()

func turn(step:int):
	var count:=skill_keys().size()
	page=wrapi(page+step,0,ceili(float(count)/PAGE_SIZE))
	refresh()

func refresh():
	var keys:=skill_keys()
	for i in 3:
		var button:=tabs[i]
		button.set_pressed_no_signal(i==category)
		update_button(button,button.get_child(1),button.get_child(0))
	for c in [previous,next,counter]: c.visible=keys.size()>PAGE_SIZE
	counter.text="%d / %d"%[page+1,ceili(float(keys.size())/PAGE_SIZE)]
	for i in PAGE_SIZE:
		var row:Array=rows[i]
		var index:=page*PAGE_SIZE+i
		row[0].visible=index<keys.size()
		if not row[0].visible: continue
		var key:int=keys[index]
		var points:int=xp[category].get(key,0)
		row[1].texture=bag.item_icon(Tiers.base(4 if category==0 else 1)+(17 if key==DUAL_WIELD else key))
		row[1].get_child(0).texture=row[1].texture if key==DUAL_WIELD else null
		row[2].text=skill_name(key)
		row[3].text="Lv. %d"%skill_level(category,key)
		row[4].text="%d / %d XP"%[points%XP_PER_LEVEL,XP_PER_LEVEL]
		row[5].value=points%XP_PER_LEVEL

func place(c:Control,x:float,y:float,w:float,h:float):
	c.position=Vector2(x,y)
	c.size=Vector2(w,h)

func layout():
	if not counter: return
	var mobile:bool=bag.profile.frame.size.x<600
	var design:Vector2=bag.profile.frame.size-Vector2(0,50)
	frame.size=design
	frame.position=Vector2(0,50)
	var width:=design.x
	var gap:=110 if mobile else 136
	for i in 3:
		place(tabs[i],width/2-50+(i-1)*gap,58,100,70)
	var w:=width-30 if mobile else width/2-19
	var h:=(60 if category==2 else 56) if mobile else 92
	for i in 2:
		sections[i].visible=category==2
		place(sections[i],16,132+i*(304 if mobile else 235),width-32,28)
	for i in PAGE_SIZE:
		var r:Array=rows[i]
		var side:=h-8
		var y:=133+(i if mobile else i/2)*(h+6)
		if category==2: y+=32+(i/4)*(37 if mobile else 39)
		place(r[0],15 if mobile else 15+(i%2)*(w+8),y,w,h)
		place(r[1],6,4,side,side)
		place(r[2],h+6,3,w-h-74,h/2)
		place(r[3],w-74,3,64,h/2)
		place(r[4],w-109,h*.50,99,h*.44)
		place(r[5],h+6,h*.68,w-h-116,6)
	place(previous,width/2-96,design.y-49,46,38)
	place(next,width/2+50,design.y-49,46,38)
	place(counter,width/2-48,design.y-49,96,38)

