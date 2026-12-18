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

func harvested(id:int):
	var key:=id%Tiers.STRIDE
	if key in HARVEST:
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
var button:=Button.new()
var modal:=ColorRect.new()
var frame:=Panel.new()
var tabs:Array[Button]=[]
var rows:=[]
var previous:Button
var next:Button
var counter:Label
var close:Button
var hint:Label
var title:Label
@onready var bag=get_parent()
@onready var town=get_node("../../Town")

func grant(group:int,key:int,amount:int):
	xp[group][key]=xp[group].get(key,0)+amount
	if modal.visible and group==category: refresh()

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

func skill_name(key:int) -> String:
	if category==2: return ["Woodcutting","Mining","Gathering","Skinning","Woodworking","Smelting","Weaving","Tanning"][key]
	if key==DUAL_WIELD: return "Dual Wield"
	if key>=17: return Tiers.GEAR[Tiers.OFFSETS.find(key)]
	if category==0: return ["Heavy Armor","Medium Armor","Light Armor"][ARMOR.find(key)]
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

func _ready():
	name="Skills"
	load_character()
	xp=town.discoveries.get_value("player","skills",xp).duplicate(true)
	bag.profile.refresh()
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	town.style_button(button)
	button.text="Skills"
	button.focus_mode=Control.FOCUS_NONE
	button.icon=bag.shortcut_icon(2)
	button.expand_icon=true
	button.pressed.connect(toggle)
	add_child(button)
	add_child(modal)
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.color=Color("081323ad")
	modal.hide()
	modal.add_child(frame)
	var bg=bag.box("13212c","bd995d")
	bg.set_corner_radius_all(16)
	frame.add_theme_stylebox_override("panel",bg)
	title=caption(frame,25,"fff1d2")
	title.text="Skills"
	title.add_theme_font_override("font",town.serif)
	close=action("×",toggle)
	preload("res://window_header.gd").install(frame,close,51,bag.shortcut_icon(2))
	for i in 3:
		var tab:=action(["Combat","Crafting","Resources"][i],choose.bind(i))
		tab.toggle_mode=true
		for state in ["pressed","hover_pressed"]:
			tab.add_theme_stylebox_override(state,bag.box("38515a","efc37c"))
			tab.add_theme_color_override("font_"+state+"_color",bag.GOLD)
		tabs.append(tab)
	for section in ["Harvesting","Refining"]:
		var heading:=caption(frame,17,"ffcf86")
		heading.text=section
		heading.add_theme_font_override("font",town.serif)
		sections.append(heading)
	hint=caption(frame,13,"abc5cf")
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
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
	for c in [bag.panel,bag.profile.modal,bag.get_node("Workshop").shade]:
		c.visibility_changed.connect(sync)
	resized.connect(layout)
	layout()
	choose(0)
	sync()

func sync():
	button.visible=not bag.panel.visible
	if not button.visible or bag.profile.modal.visible or bag.get_node("Workshop").shade.visible:
		modal.hide()

func toggle():
	if modal.visible:
		modal.hide()
		return
	bag.profile.modal.hide()
	bag.get_node("Workshop").shade.hide()
	modal.show()
	refresh()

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
	for i in 3: tabs[i].set_pressed_no_signal(i==category)
	hint.text=["Land hits with weapons and take hits in armor.","Complete equipment recipes to gain crafting XP.","Gather resources and refine them into materials."][category]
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
		row[3].text="Lv. %d"%(1+points/XP_PER_LEVEL)
		row[4].text="%d / %d XP"%[points%XP_PER_LEVEL,XP_PER_LEVEL]
		row[5].value=points%XP_PER_LEVEL

func place(c:Control,x:float,y:float,w:float,h:float):
	c.position=Vector2(x,y)
	c.size=Vector2(w,h)

func layout():
	if not counter: return
	bag.layout_shortcut(button,2)
	var mobile:=size.x<580 and size.y>size.x
	var design:=Vector2(374,758) if mobile else Vector2(708,566)
	if category==2: design.y=676 if mobile else 515
	var factor:=minf(1.15,minf((size.x-12)/design.x,(size.y-12)/design.y))
	frame.size=design
	frame.scale=Vector2.ONE*factor
	frame.position=((size-design*factor)/2).round()
	var width:=design.x
	place(title,61,6,210,40)
	place(close,width-52,7,38,38)
	for i in 3:
		tabs[i].add_theme_font_size_override("font_size",14 if mobile else 16)
		place(tabs[i],15+i*(width-22)/3,57,(width-22)/3-8,39)
	place(hint,4,98,width-8,32)
	var w:=width-30 if mobile else width/2-19
	var h:=51 if mobile else 67
	for i in 2:
		sections[i].visible=category==2
		place(sections[i],16,132+i*(265 if mobile else 185),width-32,28)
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

