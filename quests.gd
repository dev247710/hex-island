extends ColorRect

const PLACE = "Millbrook"
const REWARD_GOLD = 100
const INTRO_XP = 10
const CRAFT_XP = 25
const WATCH_XP = 50
const BRIDGE_XP = 100
var xp_label:Label
const REWARD_KEY = "millbrook_town_watch"
var book:=ScrollContainer.new()
var entries:=VBoxContainer.new()
var no_quests:=Label.new()
var completion:=Button.new()
var completed_title:=Label.new()
var completed_reward:=Label.new()
var celebration:Tween
var remaining_entries:=0
var heading:Label
var back_button:=Button.new()
var harvest_entry:Button
var craft_group:=-1
var equipment_page:=Control.new()
var equipment_icon:=TextureRect.new()
var equipment_count:=Label.new()
var equipment_hint:=Label.new()
var gear_scroll:=ScrollContainer.new()
var item_tip:=preload("res://item_tooltip.gd").new()
var glow:=TextureRect.new()
var equipment_prompt:=Label.new()
var equipment_action:Button
const CRAFT_ICONS=[17,8,18]
var craft_entries:Array[Button]=[]
const CRAFT_GOLD=5
var quick:Button
const CRAFT_NAMES=["Craft a Weapon","Craft Armor","Craft an Accessory"]
const CRAFT_TYPES=["a Tier 1 weapon","a piece of Tier 1 armor","a Tier 1 accessory"]
const CRAFT_KEYS=["quest_weapon","quest_armor","quest_accessory"]
var harvesting:=false
var refining:=false
var refine_entry:Button
var resource_tip:=Label.new()
var resource_icons:Array[TextureRect]=[]
var resource_names:Array[Label]=[]
const REFINE_KEY="millbrook_refine"
const REFINE_GOLD=20
var harvest_page:=Control.new()
var harvest_counts:Array[Label]=[]
var harvest_button:Button
var harvest_hint:=Label.new()
var watch:Button
var bridge_entry:Button
var bridge:=false
const BRIDGE_NEED=[20,5]
const BRIDGE_TYPES=["Oak Planks","Copper Ingots"]
const BRIDGE_IDS=[4,5]
var giver:Label
var badge:TextureRect
var row_icons:Array[TextureRect]=[]

func destination()->String:
	return "Oakwell" if bridge else PLACE

func requirements()->Array:
	return BRIDGE_NEED if bridge else NEED

func delivery_key(i:int)->String:
	return ("bridge_supply_" if bridge else "defenses_")+str(i)

var footer:=Control.new()
var prize_art:=Control.new()
var reward_heading:Label
var page_title:Label
var claim:Button
var reward:Label
const NEED = [5,10,10]
const TYPES = ["Weapons","Armor","Accessories"]
const GOLD = Color("f4cb80")
const CREAM = Color("fff4dc")
@onready var bag = get_parent()
@onready var town = bag.location
var shortcut := Button.new()
var frame := Panel.new()
var rows:Array[Button]=[]
var hint := Label.new()
var deliver:Button
var selected := -1
var complete := false
var progress := [0,0,0]
var tabs:Array[Button]=[]
var cells:Array[Button]=[]
var titles:Array[Label]=[]
var picker:=Control.new()
var summary:=Control.new()
var source:=0
var chosen:=[{},{}]
var ids:=[]
var detail:=Label.new()
var category:Label
var undo:Button
var auto_pick:Button
var empty:=Label.new()

func _ready():
	name = "Quests"
	color = Color("091328ad")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hide()
	complete = town.discoveries.get_value("rewards",REWARD_KEY,false)
	shortcut.text = "Quests"
	shortcut.icon = preload("res://quests.png")
	shortcut.expand_icon = true
	shortcut.tooltip_text = "Quests (Q)"
	shortcut.pressed.connect(toggle)
	bag.add_child(shortcut)
	bag.move_child(shortcut,bag.button.get_index())
	add_child(frame)
	frame.add_theme_stylebox_override("panel",bag.box("11232e","dfb66b"))
	gui_input.connect(bag.outside_press.bind(self,frame))
	page_title=label("Quest Book",11,25,CREAM)
	page_title.position.x=62
	page_title.size.x=306
	page_title.add_theme_font_override("font",town.serif)
	back_button.position=Vector2(8,5)
	back_button.size=Vector2(42,42)
	back_button.pressed.connect(back)
	frame.add_child(back_button)
	heading = label("The Town Watch",56,22,CREAM)
	heading.add_theme_font_override("font",town.serif)
	frame.add_child(summary)
	summary.size=Vector2(430,478)
	giver=label("",89,15,GOLD)
	giver.reparent(summary,false)
	var close := Button.new()
	close.text="×"
	close.flat=true
	close.add_theme_font_size_override("font_size",26)
	close.position=Vector2(380,5)
	close.size=Vector2(42,42)
	close.pressed.connect(hide)
	frame.add_child(close)
	preload("res://window_header.gd").install(frame,close,51)
	frame.get_node("WindowHeader").style_button(back_button,true)
	for i in NEED.size():
		var strip:=Panel.new()
		summary.add_child(strip)
		strip.position=Vector2(18,130+77*i)
		strip.size=Vector2(394,66)
		strip.add_theme_stylebox_override("panel",bag.box("0c1b25","415966"))
		var icon:=TextureRect.new()
		strip.add_child(icon)
		row_icons.append(icon)
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position=Vector2(8,7)
		icon.size=Vector2(52,52)
		var l:=label("",0,17,CREAM)
		l.reparent(strip,false)
		l.position=Vector2(70,10)
		titles.append(l)
		var row:=action(strip,"Select",Vector2(282,11),100)
		row.pressed.connect(choose.bind(i))
		rows.append(row)
	text_block(summary,hint,370,82)
	claim=action(summary,"Complete",Vector2(100,411),230)
	claim.pressed.connect(finish_quest)
	claim.hide()
	frame.add_child(picker)
	picker.size=Vector2(430,478)
	category=label("",85,16,GOLD)
	category.reparent(picker,false)
	for i in 2:
		var b:=action(picker,"Bag" if i==0 else PLACE,Vector2(20+i*198,119),192)
		b.pressed.connect(switch_source.bind(i))
		tabs.append(b)
	var scroll:=gear_scroll
	scroll.position=Vector2(20,174)
	scroll.size=Vector2(406,152)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	picker.add_child(scroll)
	var grid:=GridContainer.new()
	grid.columns=5
	grid.add_theme_constant_override("h_separation",5)
	grid.add_theme_constant_override("v_separation",5)
	scroll.add_child(grid)
	for i in bag.CAPACITY:
		var cell:=Button.new()
		grid.add_child(cell)
		cell.custom_minimum_size=Vector2(73,72)
		cell.expand_icon=true
		cell.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		cell.add_theme_constant_override("icon_max_width",51)
		cell.pressed.connect(select_cell.bind(i))
		cell.mouse_entered.connect(show_item.bind(i))
		cell.mouse_exited.connect(item_tip.hide)
		cell.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		var count:=Label.new()
		count.mouse_filter=Control.MOUSE_FILTER_IGNORE
		count.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		count.add_theme_constant_override("outline_size",5)
		count.add_theme_color_override("font_outline_color",Color.BLACK)
		count.size=Vector2(67,22)
		count.position.y=45
		cell.add_child(count)
		cells.append(cell)
	text_block(picker,empty,182,130)
	empty.mouse_filter=Control.MOUSE_FILTER_IGNORE
	text_block(picker,detail,326,36)
	auto_pick=action(picker,"Auto Select",Vector2(20,362),192)
	auto_pick.pressed.connect(auto_select)
	undo=action(picker,"Clear",Vector2(218,362),192)
	undo.pressed.connect(func(): chosen=[{},{}]; refresh())
	deliver=action(picker,"Deliver",Vector2(20,416),390)
	deliver.pressed.connect(turn_in)
	summary.mouse_filter=Control.MOUSE_FILTER_IGNORE
	picker.mouse_filter=Control.MOUSE_FILTER_IGNORE
	frame.move_child(close,-1)
	frame.add_child(book)
	book.position=Vector2(14,68)
	book.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	book.add_child(entries)
	entries.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	entries.add_theme_constant_override("separation",10)
	harvest_entry=add_entry("Harvest Resources",PLACE,"Gathering",bag.icons[0],open_harvest)
	refine_entry=add_entry("Refine Resources",PLACE,"Workshop",bag.icons[5],open_harvest.bind(true))
	setup_harvest()
	craft_entries.resize(CRAFT_KEYS.size())
	for group in [1,0,2]:
		craft_entries[group]=add_entry(CRAFT_NAMES[group],PLACE,"Workshop",bag.icons[CRAFT_ICONS[group]],open_equipment.bind(group))
	setup_equipment()
	quick=action(frame,"Autofill & Deliver",Vector2(92,414),246)
	quick.pressed.connect(quick_deliver)
	var mayor:=AtlasTexture.new()
	mayor.atlas=preload("res://mayor.png")
	mayor.region=Rect2(115,0,450,450)
	watch=add_entry("The Town Watch",PLACE,"Mayor Alder",mayor,open_watch)
	var portrait:=watch.get_child(0) as TextureRect
	var medal:=ShaderMaterial.new()
	medal.shader=preload("res://mayor_icon.gdshader")
	portrait.material=medal
	portrait.texture_filter=TEXTURE_FILTER_LINEAR
	var rowan:=AtlasTexture.new()
	rowan.atlas=preload("res://rowan.png")
	rowan.region=Rect2(205,0,450,450)
	bridge_entry=add_entry("Repair the Bridge","Oakwell","Mayor Rowan",rowan,open_watch.bind(true))
	entries.move_child(bridge_entry,0)
	var oak_icon:=bridge_entry.get_child(0) as TextureRect
	oak_icon.material=medal.duplicate()
	oak_icon.material.set_shader_parameter("origin",Vector2(205,0))
	oak_icon.texture_filter=TEXTURE_FILTER_LINEAR
	badge=portrait.duplicate() as TextureRect
	summary.add_child(badge)
	badge.position=Vector2(354,59)
	setup_footer()
	setup_completion()
	add_child(item_tip)
	visibility_changed.connect(item_tip.hide)
	gear_scroll.get_v_scroll_bar().value_changed.connect(func(_v): item_tip.hide())
	setup_glow()
	frame.size=Vector2(430,478)
	bag.changed.connect(func():
		update_glow()
		if visible: refresh())
	get_viewport().size_changed.connect(layout)
	layout()

func action(parent:Control,value:String,pos:Vector2,width:int)->Button:
	var b:=Button.new()
	parent.add_child(b)
	town.style_button(b)
	b.text=value
	b.position=pos
	b.size=Vector2(width,44)
	b.add_theme_font_size_override("font_size",16)
	return b

func text_block(parent:Control,l:Label,y:int,height:int):
	parent.add_child(l)
	l.position=Vector2(20,y)
	l.size=Vector2(390,height)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color",CREAM)
	l.add_theme_font_size_override("font_size",15)

func label(value:String,y:int,px:int,tint:Color)->Label:
	var l:=Label.new()
	frame.add_child(l)
	l.position=Vector2(22,y)
	l.text=value
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",tint)
	return l

func add_entry(title:String,place:String,giver:String,icon:Texture2D,open:Callable)->Button:
	var entry:=Button.new()
	entries.add_child(entry)
	entry.custom_minimum_size.y=82
	entry.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	entry.add_theme_stylebox_override("normal",bag.box("182f3b","516472"))
	entry.add_theme_stylebox_override("hover",bag.box("254652","edc17c"))
	entry.pressed.connect(open)
	var art:=TextureRect.new()
	art.texture=icon
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.size=Vector2(58,58)
	art.position=Vector2(12,12)
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	entry.add_child(art)
	for field in [[title,80,12,20,CREAM],[place+"   ·   "+giver,80,42,14,Color("c0d4d9")]]:
		var text_node:=Label.new()
		entry.add_child(text_node)
		text_node.text=field[0]
		text_node.mouse_filter=Control.MOUSE_FILTER_IGNORE
		text_node.position=Vector2(field[1],field[2])
		text_node.add_theme_font_size_override("font_size",field[3])
		text_node.add_theme_color_override("font_color",field[4])
		if field[0]==title: text_node.add_theme_font_override("font",town.serif)
	var tag:=Label.new()
	tag.name="Ready"
	tag.text="Ready"
	tag.mouse_filter=Control.MOUSE_FILTER_IGNORE
	tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	tag.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size",15)
	tag.add_theme_color_override("font_color",Color("17252b"))
	tag.add_theme_stylebox_override("normal",bag.box("f4cb80","ffe5a6"))
	entry.add_child(tag)
	tag.set_anchors_and_offsets_preset(PRESET_CENTER_RIGHT)
	tag.size=Vector2(72,30)
	tag.position=Vector2(entry.size.x-87,26)
	tag.hide()
	return entry

func mark_ready(entry:Button,active:bool):
	var tag:=entry.get_node("Ready") as Label
	if tag.visible==active: return
	tag.visible=active
	for state in ["normal","hover"]:
		var style:StyleBoxFlat=bag.box("254652","edc17c") if state=="hover" else bag.box("182f3b","516472")
		if active:
			style.bg_color=Color("3c514b" if state=="hover" else "253d3c")
			style.border_color=Color("ffe5a6" if state=="hover" else "f4cb80")
			style.set_border_width_all(2)
		entry.add_theme_stylebox_override(state,style)

func setup_completion():
	entries.add_child(no_quests)
	no_quests.text="All quests complete"
	no_quests.custom_minimum_size.y=82
	no_quests.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	no_quests.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	no_quests.add_theme_color_override("font_color",CREAM)
	add_child(completion)
	completion.hide()
	completion.size=Vector2(390,178)
	completion.focus_mode=FOCUS_NONE
	for state in ["normal","hover","pressed"]:
		completion.add_theme_stylebox_override(state,bag.box("102531","deb36a"))
	var emblem:=TextureRect.new()
	completion.add_child(emblem)
	emblem.texture=shortcut.icon
	emblem.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.position=Vector2(166,7)
	emblem.size=Vector2(58,55)
	emblem.mouse_filter=MOUSE_FILTER_IGNORE
	var title:=Label.new()
	title.text="Quest Complete"
	for line in [title,completed_title,completed_reward]:
		completion.add_child(line)
		line.mouse_filter=MOUSE_FILTER_IGNORE
		line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		line.size.x=390
		line.add_theme_color_override("font_color",CREAM)
	title.position.y=61
	title.add_theme_font_override("font",town.serif)
	title.add_theme_font_size_override("font_size",27)
	title.add_theme_color_override("font_color",GOLD)
	completed_title.position.y=99
	completed_title.add_theme_font_size_override("font_size",19)
	completed_reward.position.y=135
	completed_reward.add_theme_color_override("font_color",Color("97e2ce"))
	completion.pressed.connect(dismiss_completion)
	hidden.connect(dismiss_completion)

func dismiss_completion():
	if celebration: celebration.kill()
	completion.hide()
	frame.show()

func celebrate(title:String,prize:String,points:int):
	open_book()
	frame.hide()
	completed_title.text=title
	completed_reward.text=prize+"   ·   +%d XP"%points
	completion.modulate.a=0.0
	completion.show()
	celebration=create_tween()
	celebration.tween_property(completion,"modulate:a",1.0,0.14)
	celebration.tween_interval(1.6)
	celebration.tween_property(completion,"modulate:a",0.0,0.2)
	celebration.tween_callback(completion.hide)
	celebration.tween_callback(frame.show)

func open_book():
	bridge=false
	dismiss_completion()
	item_tip.hide()
	var rewards:=[HARVEST_KEY,REFINE_KEY,CRAFT_KEYS[0],CRAFT_KEYS[1],CRAFT_KEYS[2],REWARD_KEY]
	var buttons:=[harvest_entry,refine_entry,craft_entries[0],craft_entries[1],craft_entries[2],watch]
	bridge_entry.visible=town.discoveries.get_value("story",town.OAK_INTRO,false) and not town.discoveries.get_value("rewards",town.BRIDGE_KEY,false)
	remaining_entries=int(bridge_entry.visible)
	for i in rewards.size():
		buttons[i].visible=not town.discoveries.get_value("rewards",rewards[i],false)
		if buttons[i].visible: remaining_entries+=1
	no_quests.visible=remaining_entries==0
	update_glow()
	craft_group=-1
	harvesting=false
	refining=false
	selected=-1
	chosen=[{},{}]
	book.show()
	refresh()
	layout()

func open_watch(repair:=false):
	bridge=repair
	var icon=(bridge_entry if bridge else watch).get_child(0) as TextureRect
	badge.texture=icon.texture
	badge.material=icon.material
	craft_group=-1
	harvesting=false
	refining=false
	book.hide()
	selected=-1
	refresh()
	layout()

func back():
	if completion.visible:
		dismiss_completion()
		return
	item_tip.hide()
	if selected>=0:
		selected=-1
		refresh()
	elif not book.visible: open_book()
	else: hide()

func layout():
	item_tip.hide()
	bag.layout_shortcut(shortcut,3 if town.visible else 2)
	var view:=get_viewport_rect().size
	completion.scale=Vector2.ONE*minf(1,(view.x-18)/390)
	completion.position=((view-completion.size*completion.scale)/2).round()
	var list_height:=minf(clampf(view.y-108,260,550),maxi(1,remaining_entries)*92-10)
	frame.size.y=86+list_height if book.visible else 546
	book.size=Vector2(402,list_height)
	frame.scale=Vector2.ONE*minf(1,minf((view.x-18)/430,(view.y-18)/frame.size.y))
	frame.position=((view-frame.size*frame.scale)*0.5).round()

func toggle():
	if visible:
		hide()
		return
	if bag.panel.visible: bag.toggle()
	show()
	open_book()

func home()->bool:
	return town.visible and town.title==destination()

func delivered(i:int)->int:
	if not harvesting: return progress[i]
	if town.discoveries.get_value("rewards",REFINE_KEY if refining else HARVEST_KEY,false):
		return required_count(i)
	if refining:
		return int(town.discoveries.get_value("story","refined_"+str(resource_id(i)),false))
	return mini(TARGET,town.discoveries.get_value("story","harvest_"+str(HARVEST_IDS[i]),0))

func required_count(i:int)->int:
	if harvesting: return 1 if refining else TARGET
	return requirements()[i]

func resource_id(i:int)->int:
	return REFINE_IDS[i] if refining else HARVEST_IDS[i]

func remaining(row:int=selected)->int:
	return required_count(row)-delivered(row)

func choose(i:int):
	if harvesting or not home() or delivered(i)>=required_count(i) or complete: return
	selected=i
	chosen=[{},{}]
	switch_source(0 if !stock(0).is_empty() else 1)

func switch_source(i:int):
	item_tip.hide()
	gear_scroll.scroll_vertical=0
	source=i
	refresh()

func items(i:int)->Array:
	return bag.slots if i==0 else bag.stash(destination())

# Distinguish rolls of one recipe while preserving plain IDs for resources.
const VARIANT_STRIDE:=1024
func variant_key(stack:Dictionary)->int:
	return stack.id+(stack.get("roll",-1)+1)*VARIANT_STRIDE

func show_item(i:int):
	if i>=ids.size() or not cells[i].is_visible_in_tree(): return
	var cell:=cells[i]
	var key:int=ids[i]
	item_tip.populate(bag,key%VARIANT_STRIDE,key/VARIANT_STRIDE-1,-1,cell.get_meta("quantity",1))
	var bounds:=cell.get_global_rect()
	var view:=get_viewport_rect().size
	var pos:=Vector2(bounds.get_center().x-item_tip.size.x/2,bounds.position.y-item_tip.size.y-6)
	if frame.position.x>item_tip.size.x+12:
		pos=Vector2(frame.position.x-item_tip.size.x-8,bounds.get_center().y-item_tip.size.y/2)
	elif pos.y<4: pos.y=bounds.end.y+6
	item_tip.position=pos.clamp(Vector2.ONE*4,view-item_tip.size-Vector2.ONE*4)
	item_tip.show()

func select_cell(i:int):
	if i>=ids.size(): return
	pick(i)
	show_item(i)

func display_grid(counts:Dictionary,picks:Dictionary):
	ids=counts.keys()
	for i in cells.size():
		var c:=cells[i]
		c.visible=i<ids.size()
		if not c.visible: continue
		var id:int=ids[i]
		var n:int=picks.get(id,0)
		c.icon=bag.item_icon(id%VARIANT_STRIDE)
		c.set_meta("quantity",counts[id])
		c.get_child(0).text="%d/%d"%[n,counts[id]] if n else str(counts[id])
		for state in ["normal","hover","pressed","focus"]:
			var style=bag.box("395649" if n else "0c1b25","edc17c" if n else ("7495a6" if state=="hover" else "415966"))
			if state=="focus": style.draw_center=false
			c.add_theme_stylebox_override(state,style)

func stock(i:int,row:int=selected)->Dictionary:
	var result:={}
	for stack in items(i):
		if not stack or bag.Tiers.tier_of(stack.id)!=1: continue
		if bridge:
			if stack.id==BRIDGE_IDS[row]:
				var key:=variant_key(stack)
				result[key]=result.get(key,0)+stack.count
			continue
		var kind:String=bag.item_type(stack.id)
		var group:=-1
		if kind in ["One-handed","Two-handed","Weapon"]: group=0
		elif kind=="Armor": group=1
		elif kind in ["Accessory","Off-hand"]: group=2
		if group==row:
			var key:=variant_key(stack)
			result[key]=result.get(key,0)+stack.count
	return result

func quantity()->int:
	var total:=0
	for tab in chosen:
		for n in tab.values(): total+=n
	return total

func auto_select():
	if selected<0 or (complete and not harvesting) or not home(): return
	fill_row(selected,chosen,source,quantity())
	refresh()

func fill_row(row:int,picks:Array,first:int,held_total:int=0)->int:
	var needed:=remaining(row)-held_total
	var left:=needed
	for tab in [first,1-first]:
		if left<=0: break
		var counts:=stock(tab,row)
		for id in counts:
			var held:int=picks[tab].get(id,0)
			var take:=mini(left,counts[id]-held)
			if take<=0: continue
			picks[tab][id]=held+take
			left-=take
			if left==0: break
	return needed-left

func fill_delivery(picks:Array)->Dictionary:
	var amounts:={}
	if harvesting: return amounts
	for row in requirements().size():
		var added:=fill_row(row,picks,1)
		if added>0: amounts[row]=added
	return amounts

func quick_deliver():
	if not quick.is_visible_in_tree() or not home(): return
	var picks:=[{},{}]
	var amounts:=fill_delivery(picks)
	if not amounts.is_empty():
		apply_delivery(picks,amounts,hint)

func pick(i:int):
	if i>=ids.size(): return
	var id:int=ids[i]
	var n:int=chosen[source].get(id,0)
	if n>=stock(source).get(id,0) or quantity()>=remaining():
		chosen[source].erase(id)
	else: chosen[source][id]=n+1
	refresh()

func quest_xp()->int:
	if harvesting: return INTRO_XP
	if craft_group>=0: return CRAFT_XP
	return BRIDGE_XP if bridge else WATCH_XP

func refresh():
	var need:=requirements()
	var types:=BRIDGE_TYPES if bridge else TYPES
	complete=town.discoveries.get_value("rewards",town.BRIDGE_KEY if bridge else REWARD_KEY,false)
	giver.text="Mayor Rowan   ·   Oakwell" if bridge else "Mayor Alder   ·   Deliver all Tier 1 requests"
	reward.text="%d gold"%REWARD_GOLD
	progress.resize(need.size())
	reward_heading.text="Claimed" if complete else "Reward"
	for i in rows.size():
		rows[i].get_parent().visible=i<need.size()
		if i>=need.size(): continue
		row_icons[i].texture=bag.icons[BRIDGE_IDS[i] if bridge else [17,8,18][i]]
		progress[i]=town.discoveries.get_value("story",delivery_key(i),0)
		titles[i].text="%s\n%d / %d delivered"%[types[i],progress[i],need[i]]
		var done:bool=progress[i]>=need[i]
		rows[i].text="Done" if done else "Select"
		rows[i].disabled=done or complete or not home()
		titles[i].add_theme_color_override("font_color",GOLD if done else CREAM)
	claim.visible=progress==need and not complete and home()
	hint.position.y=358 if home() and not complete else 370
	hint.size.y=46 if home() and not complete else 82
	hint.text="Deliver all three categories. You can bring a few items at a time." if home() else "Return to Millbrook to deliver supplies."
	if bridge:
		hint.position.y=290
		hint.size.y=100
		hint.text="Bring planks for the deck and ingots for the fastenings to Oakwell." if not home() else "Deliver supplies to rebuild the bridge. You can make several trips."
	if claim.visible: hint.text="All supplies delivered. Claim your reward!"
	if complete and not bridge: hint.text="Quest complete! Mayor Alder thanks you for helping the town watch."
	frame.get_node("WindowHeader").emblem=shortcut.icon if book.visible else null
	frame.get_node("WindowHeader").queue_redraw()
	page_title.text="Quest Book" if book.visible else ("Select" if selected>=0 else "Quest")
	back_button.tooltip_text="Back to quest" if selected>=0 else "Back to Quest Book"
	page_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT if book.visible else HORIZONTAL_ALIGNMENT_CENTER
	back_button.visible=not book.visible
	heading.visible=not book.visible
	footer.visible=not book.visible
	xp_label.text="+%d XP"%quest_xp()
	prize_art.visible=harvesting and not refining
	reward.visible=not prize_art.visible

	picker.visible=not book.visible and selected>=0
	summary.visible=not book.visible and not picker.visible and not harvesting and craft_group<0
	harvest_page.visible=harvesting and not picker.visible
	heading.text="Harvest Resources" if harvesting else ("Repair the Bridge" if bridge else "The Town Watch")
	refresh_harvest()
	equipment_page.visible=craft_group>=0
	if craft_group>=0: refresh_equipment()
	quick.visible=(summary.visible and not complete and progress!=need)
	quick.disabled=not quick.visible or not home() or fill_delivery([{},{}]).is_empty()
	if not picker.visible: return
	var subject:String=bag.NAMES[resource_id(selected)] if harvesting else types[selected]
	category.text="Tier 1 %s   ·   %d / %d delivered"%[subject,delivered(selected),required_count(selected)]
	var available:=0
	for i in 2:
		var counts:=stock(i)
		var total:=0
		for n in counts.values(): total+=n
		available+=total
		tabs[i].text="%s   %d"%["Bag" if i==0 else destination(),total]
		tabs[i].add_theme_stylebox_override("normal",bag.box("345360","edc17c") if source==i else bag.box("101b25","415966"))
		for id in chosen[i].keys():
			if chosen[i][id]>counts.get(id,0): chosen[i].erase(id)
	var counts:=stock(source)
	display_grid(counts,chosen[source])
	empty.visible=ids.is_empty()
	empty.text="No eligible Tier 1 %s here."%subject.to_lower()
	var total:=quantity()
	detail.text="Tap items or auto select from both tabs."
	if total:
		var subtotals:=[0,0]
		for i in 2:
			for n in chosen[i].values(): subtotals[i]+=n
		detail.text="Selected from Bag  ·  %d      %s  ·  %d"%[subtotals[0],destination(),subtotals[1]]
	detail.add_theme_font_size_override("font_size",12 if detail.text.length()>85 else 15)
	deliver.text="Deliver  ·  %d"%total
	deliver.disabled=total==0 or not home()
	undo.disabled=total==0
	auto_pick.disabled=total>=mini(available,remaining()) or not home()

func turn_in():
	item_tip.hide()
	if not picker.is_visible_in_tree() or (complete and not harvesting) or not home() or selected<0: return
	var total:=quantity()
	if total==0 or total>remaining(): return
	for i in 2:
		var counts:=stock(i)
		for id in chosen[i]:
			if counts.get(id,0)<chosen[i][id]: return
	apply_delivery(chosen,{selected:total},detail)

func apply_delivery(picks:Array,amounts:Dictionary,message:Label):
	var previous:={}
	for row in amounts:
		var key:=delivery_key(row)
		previous[key]=delivered(row)
		town.discoveries.set_value("story",key,previous[key]+amounts[row])
	if town.save_progress()!=OK:
		for key in previous:
			town.discoveries.set_value("story",key,previous[key])
		message.text="Couldn’t save this delivery. Your items are safe."
		return
	for i in 2:
		var stacks:=items(i)
		for index in stacks.size():
			var stack=stacks[index]
			if not stack: continue
			var variant_id:=variant_key(stack)
			if not picks[i].has(variant_id): continue
			var n:=mini(stack.count,picks[i][variant_id])
			stack.count-=n
			picks[i][variant_id]-=n
			if stack.count==0: stacks[index]=null
	selected=-1
	chosen=[{},{}]
	bag.dismiss()
	bag.refresh()
	if bridge and bridge_ready(): finish_quest()

func finish_quest():
	if not summary.is_visible_in_tree() or selected>=0 or complete or not home() or progress!=requirements(): return
	if bridge and not bridge_ready(): return
	if not town.claim_quest(town.BRIDGE_KEY if bridge else REWARD_KEY,REWARD_GOLD,quest_xp()):
		hint.text="Couldn’t save your reward. Please try again."
		return
	complete=true
	if bridge: town.board.repair_bridge(true)
	celebrate("Repair the Bridge" if bridge else "The Town Watch","+%d gold"%REWARD_GOLD,quest_xp())

const HARVEST_KEY = "millbrook_harvest"
const TARGET = 4
const HARVEST_IDS = [0,1,2] # Oak logs, copper ore, flax
const REFINE_IDS = [4,5,6] # Oak plank, copper ingot, linen cloth

func setup_harvest():
	frame.add_child(harvest_page)
	harvest_page.mouse_filter=Control.MOUSE_FILTER_IGNORE
	harvest_page.size=Vector2(430,478)
	text_block(harvest_page,resource_tip,85,52)
	resource_tip.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	resource_tip.add_theme_color_override("font_color",GOLD)
	for i in HARVEST_IDS.size():
		var row:=Panel.new()
		harvest_page.add_child(row)
		row.position=Vector2(18,144+70*i)
		row.size=Vector2(394,60)
		row.add_theme_stylebox_override("panel",bag.box("0c1b25","415966"))
		var art:=TextureRect.new()
		row.add_child(art)
		art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.position=Vector2(8,10)
		art.size=Vector2(39,39)
		resource_icons.append(art)
		var title:=label("",0,16,CREAM)
		title.reparent(row,false)
		title.position=Vector2(56,18)
		resource_names.append(title)
		var count:=label("",0,15,GOLD)
		count.reparent(row,false)
		count.position=Vector2(281,19)
		count.size.x=94
		count.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		harvest_counts.append(count)
	text_block(harvest_page,harvest_hint,351,54)
	harvest_button=action(harvest_page,"Complete",Vector2(92,414),246)
	harvest_button.add_theme_stylebox_override("disabled",bag.box("1c303b","425766"))
	harvest_button.add_theme_color_override("font_disabled_color",Color("93a6ad"))
	for state in ["normal","hover","pressed"]:
		var lit:=harvest_button.get_theme_stylebox(state).duplicate() as StyleBoxFlat
		lit.bg_color=Color("186151") if state=="normal" else Color("217764")
		lit.shadow_color=Color("ffcf6866")
		lit.shadow_offset=Vector2.ZERO
		harvest_button.add_theme_stylebox_override(state,lit)
	harvest_button.pressed.connect(func():
		if refining: finish_refining()
		else: finish_harvest())

func open_harvest(refine:bool=false):
	refining=refine
	book.hide()
	craft_group=-1
	harvesting=true
	selected=-1
	refresh()
	layout()

func record_harvest(id:int):
	if id not in HARVEST_IDS or town.discoveries.get_value("rewards",HARVEST_KEY,false): return
	var key:="harvest_"+str(id)
	var n:int=town.discoveries.get_value("story",key,0)
	if n>=TARGET: return
	town.discoveries.set_value("story",key,n+1)
	if town.save_progress()!=OK: push_warning("Could not save harvest count.")
	update_glow()
	if visible: refresh()

func record_refinement(id:int):
	if id not in REFINE_IDS: return
	var key:="refined_"+str(id)
	if town.discoveries.get_value("story",key,false): return
	town.discoveries.set_value("story",key,true)
	if town.save_progress()!=OK: push_warning("Could not save refinement.")
	update_glow()
	if visible: refresh()

func all_delivered()->bool:
	for i in HARVEST_IDS.size():
		if delivered(i)<required_count(i): return false
	return true

func finish_refining():
	if not visible or not refining or not all_delivered(): return
	if town.discoveries.get_value("rewards",REFINE_KEY,false): return
	if not town.claim_quest(REFINE_KEY,REFINE_GOLD,quest_xp()):
		harvest_hint.text="Couldn’t save your reward. Please try again."
		return
	celebrate("Refine Resources","+%d gold"%REFINE_GOLD,quest_xp())

func refresh_harvest():
	if not harvesting: return
	var paid:bool=town.discoveries.get_value("rewards",REFINE_KEY if refining else HARVEST_KEY,false)
	heading.text="Refine Resources" if refining else "Harvest Resources"
	resource_tip.text="You can refine resources in the craft menu." if refining else "Enter a zone outside of town to harvest resources."
	reward_heading.text="Claimed" if paid else "Reward"
	if refining: reward.text="%d gold"%REFINE_GOLD
	for i in HARVEST_IDS.size():
		var id:=resource_id(i)
		resource_names[i].text=bag.NAMES[id]
		resource_icons[i].texture=bag.icons[id]
		var n:=delivered(i)
		var done:=n>=required_count(i)
		harvest_counts[i].text="%d / %d"%[n,required_count(i)]
		harvest_counts[i].add_theme_color_override("font_color",Color("89e3b6") if done else GOLD)
	harvest_hint.text="Refine one of each material." if refining else "Harvest four of each resource."
	if paid: harvest_hint.text="Quest complete! Your reward has been collected."
	elif all_delivered(): harvest_hint.text="Claim your reward!"
	harvest_button.disabled=paid or not all_delivered()
	harvest_button.text="Completed" if paid else "Complete"

func finish_harvest():
	if not visible or not harvesting or refining or not all_delivered() or town.discoveries.get_value("rewards",HARVEST_KEY,false): return
	var carried:Array=bag.slots.duplicate(true)
	for id in range(4,8):
		if not bag.put(carried,id,2):
			harvest_hint.text="Make room for the four materials. Your progress is saved."
			return
	if not town.claim_quest(HARVEST_KEY,0,quest_xp()):
		harvest_hint.text="Couldn’t save your reward. Please try again."
		return
	bag.slots.assign(carried)
	bag.dismiss()
	bag.refresh()
	celebrate("Harvest Resources","2 of each Tier 1 material",quest_xp())

func setup_footer():
	frame.add_child(footer)
	footer.position=Vector2(0,478)
	footer.size=Vector2(430,68)
	footer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	# Mirror the header trim so the brass divider sits above the reward.
	var trim:=preload("res://window_header.gd").new()
	trim.height=footer.size.y
	trim.size=footer.size
	trim.position=footer.size
	trim.rotation=PI
	trim.mouse_filter=Control.MOUSE_FILTER_IGNORE
	footer.add_child(trim)
	xp_label=label("",35,15,Color("97e2ce"))
	xp_label.reparent(footer,false)
	reward_heading=label("Reward",9,20,GOLD)
	reward_heading.reparent(footer,false)
	reward_heading.add_theme_font_override("font",town.serif)
	reward=label("",19,21,CREAM)
	reward.reparent(footer,false)
	reward.position.x=237
	reward.size.x=169
	reward.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	reward.draw.connect(draw_coins)
	footer.add_child(prize_art)
	prize_art.position=Vector2(116,0)
	prize_art.size=Vector2(310,68)
	for i in 4:
		var art:=TextureRect.new()
		prize_art.add_child(art)
		art.texture=bag.icons[4+i]
		art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.position=Vector2(76*i,14)
		art.size=Vector2(40,40)
		art.tooltip_text=bag.NAMES[4+i]
		var qty:=label("×2",23,16,CREAM)
		qty.reparent(prize_art,false)
		qty.position.x=76*i+42

func draw_coins():
	var origin:=Vector2(31,14)
	for i in 3:
		var p:=origin+Vector2(i*6,-i*4+6)
		preload("res://gold_coin.gd").paint(reward,p)

func gear_group(id:int)->int:
	if bag.Tiers.tier_of(id)!=1: return -1
	match bag.item_type(id):
		"One-handed","Two-handed","Weapon": return 0
		"Armor": return 1
		"Accessory","Off-hand": return 2
	return -1

func record_workshop_output(id:int):
	if bag.item_type(id)=="Material":
		record_refinement(id)
		return
	var group:=gear_group(id)
	if group<0 or town.discoveries.get_value("rewards",CRAFT_KEYS[group],false): return
	var key:="made_"+str(id)
	if town.discoveries.get_value("story",key,false): return
	town.discoveries.set_value("story",key,true)
	if town.save_progress()!=OK: push_warning("Could not save crafting progress.")
	update_glow()
	if visible: refresh()

func setup_equipment():
	frame.add_child(equipment_page)
	equipment_page.mouse_filter=Control.MOUSE_FILTER_IGNORE
	equipment_page.size=Vector2(430,478)
	text_block(equipment_page,equipment_prompt,86,54)
	equipment_prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	equipment_prompt.add_theme_color_override("font_color",GOLD)
	var panel:=Panel.new()
	panel.position=Vector2(18,144)
	panel.size=Vector2(394,200)
	panel.add_theme_stylebox_override("panel",bag.box("0c1b25","415966"))
	equipment_page.add_child(panel)
	panel.add_child(equipment_icon)
	equipment_icon.position=Vector2(133,9)
	equipment_icon.size=Vector2(128,128)
	equipment_icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	equipment_icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	text_block(equipment_page,equipment_count,287,44)
	equipment_count.add_theme_font_size_override("font_size",18)
	text_block(equipment_page,equipment_hint,351,54)
	equipment_action=action(equipment_page,"Complete",Vector2(92,414),246)
	for state in ["normal","hover","pressed","disabled"]:
		equipment_action.add_theme_stylebox_override(state,harvest_button.get_theme_stylebox(state))
	equipment_action.add_theme_color_override("font_disabled_color",Color("93a6ad"))
	equipment_action.pressed.connect(finish_equipment)

func open_equipment(group:int):
	book.hide()
	craft_group=group
	selected=-1
	harvesting=false
	refining=false
	refresh()
	layout()

# Existing saves record successful workshop outputs by recipe, even after gear moves.
func crafted_item(group:int)->int:
	for id in range(8,bag.Tiers.STRIDE):
		if town.discoveries.get_value("story","made_"+str(id),false) and gear_group(id)==group:
			return id
	return -1

func refresh_equipment():
	var id:=crafted_item(craft_group)
	heading.text=CRAFT_NAMES[craft_group]
	reward.text="%d gold"%CRAFT_GOLD
	reward_heading.text="Reward"
	equipment_prompt.text="Craft %s."%CRAFT_TYPES[craft_group]
	equipment_icon.texture=bag.icons[id if id>=0 else CRAFT_ICONS[craft_group]]
	equipment_count.text=("%s   ·   1 / 1"%bag.NAMES[id]) if id>=0 else "0 / 1 crafted"
	equipment_count.add_theme_color_override("font_color",Color("89e3b6") if id>=0 else GOLD)
	equipment_hint.text="Claim your reward!" if id>=0 else "Use the craft menu in any town."
	equipment_action.disabled=id<0 or town.discoveries.get_value("rewards",CRAFT_KEYS[craft_group],false)

func finish_equipment():
	if not equipment_page.is_visible_in_tree() or craft_group<0 or crafted_item(craft_group)<0: return
	if not town.claim_quest(CRAFT_KEYS[craft_group],CRAFT_GOLD,quest_xp()):
		equipment_hint.text="Couldn’t save your reward. Please try again."
		return
	celebrate(CRAFT_NAMES[craft_group],"+%d gold"%CRAFT_GOLD,quest_xp())

func setup_glow():
	var light:=GradientTexture2D.new()
	light.width=128
	light.height=128
	light.fill=GradientTexture2D.FILL_RADIAL
	light.fill_from=Vector2(0.5,0.5)
	light.fill_to=Vector2(1,0.5)
	light.gradient=Gradient.new()
	light.gradient.offsets=PackedFloat32Array([0,0.53,1])
	light.gradient.colors=PackedColorArray([Color("fff8b8"),Color("ffd448ec"),Color("ffad1400")])
	glow.texture=light
	glow.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	glow.mouse_filter=Control.MOUSE_FILTER_IGNORE
	glow.show_behind_parent=true
	shortcut.add_child(glow)
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.set_offset(SIDE_TOP,-16)
	glow.set_offset(SIDE_BOTTOM,-4)
	glow.hide()
	town.visibility_changed.connect(update_glow)
	call_deferred("update_glow")

var pulse:Tween
func update_glow():
	var ready_entries:=claimable_entries()
	for entry in [harvest_entry,refine_entry,watch,bridge_entry]+craft_entries:
		mark_ready(entry,entry in ready_entries)
	var ready_now:=not ready_entries.is_empty()
	if glow.visible==ready_now: return
	glow.visible=ready_now
	shortcut.tooltip_text="Quest ready (Q)" if ready_now else "Quests (Q)"
	if pulse:
		pulse.kill()
		pulse=null
	if ready_now:
		glow.modulate.a=0.38
		pulse=create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		pulse.tween_property(glow,"modulate:a",1.0,0.85)
		pulse.tween_property(glow,"modulate:a",0.38,0.85)

func bridge_ready()->bool:
	var data=town.discoveries
	if not town.visible or town.title!="Oakwell" or not data.get_value("story",town.OAK_INTRO,false) or data.get_value("rewards",town.BRIDGE_KEY,false): return false
	for i in BRIDGE_NEED.size():
		if data.get_value("story","bridge_supply_"+str(i),0)<BRIDGE_NEED[i]: return false
	return true

func claimable_entries()->Array[Button]:
	var result:Array[Button]=[]
	var data=town.discoveries
	var gathered:bool=not data.get_value("rewards",HARVEST_KEY,false)
	var refined:bool=not data.get_value("rewards",REFINE_KEY,false)
	for id in HARVEST_IDS:
		if data.get_value("story","harvest_"+str(id),0)<TARGET: gathered=false
	for id in REFINE_IDS:
		if not data.get_value("story","refined_"+str(id),false): refined=false
	if gathered: result.append(harvest_entry)
	if refined: result.append(refine_entry)
	for group in CRAFT_KEYS.size():
		if not data.get_value("rewards",CRAFT_KEYS[group],false) and crafted_item(group)>=0:
			result.append(craft_entries[group])
	if bridge_ready(): result.append(bridge_entry)
	if not town.visible or town.title!=PLACE or data.get_value("rewards",REWARD_KEY,false): return result
	for i in NEED.size():
		if data.get_value("story","defenses_"+str(i),0)<NEED[i]: return result
	result.append(watch)
	return result
