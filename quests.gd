extends ColorRect

const PLACE = "Millbrook"
const REWARD_GOLD = 100
const REWARD_KEY = "millbrook_town_watch"
var book:=ScrollContainer.new()
var entries:=VBoxContainer.new()
var heading:Label
var back_button:=Button.new()
var harvest_entry:Button
var craft_group:=-1
var equipment_page:=Control.new()
var equipment_items:=ItemList.new()
var equipment_tabs:Array[Button]=[]
var equipment_prompt:=Label.new()
var equipment_action:Button
var equipment_source:=0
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
var resource_rows:Array[Button]=[]
const REFINE_KEY="millbrook_refine"
const REFINE_GOLD=20
var harvest_page:=Control.new()
var harvest_counts:Array[Label]=[]
var harvest_button:Button
var harvest_hint:=Label.new()
var watch:Button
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
	label("Mayor Alder   ·   Deliver all Tier 1 requests",89,15,GOLD).reparent(summary,false)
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
		icon.texture=bag.icons[[17,8,18][i]]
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
	var scroll:=ScrollContainer.new()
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
		cell.pressed.connect(pick.bind(i))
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
	for group in [1,0,2]:
		craft_entries.append(add_entry(CRAFT_NAMES[group],PLACE,"Workshop",bag.icons[[17,8,18][group]],open_equipment.bind(group)))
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
	var badge:=portrait.duplicate() as TextureRect
	summary.add_child(badge)
	badge.position=Vector2(354,59)
	setup_footer()
	frame.size=Vector2(430,478)
	bag.changed.connect(func():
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
	return entry

func open_book():
	craft_group=-1
	harvesting=false
	refining=false
	selected=-1
	chosen=[{},{}]
	book.show()
	refresh()
	layout()

func open_watch():
	craft_group=-1
	harvesting=false
	refining=false
	book.hide()
	selected=-1
	refresh()
	layout()

func back():
	if selected>=0:
		selected=-1
		refresh()
	elif not book.visible: open_book()
	else: hide()

func layout():
	bag.layout_shortcut(shortcut,4 if town.visible else 3)
	var view:=get_viewport_rect().size
	var list_height:=minf(clampf(view.y-108,260,550),entries.get_child_count()*92-10)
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
	return town.visible and town.title==PLACE

func delivered(i:int)->int:
	if not harvesting: return progress[i]
	if town.discoveries.get_value("rewards",REFINE_KEY if refining else HARVEST_KEY,false):
		return required_count(i)
	return town.discoveries.get_value("story",delivery_key(i),0)

func delivery_key(i:int)->String:
	if not harvesting: return "defenses_"+str(i)
	return ("refine_given_" if refining else "harvest_given_")+str(i)

func required_count(i:int)->int:
	if harvesting: return 1 if refining else TARGET
	return NEED[i]

func resource_id(i:int)->int:
	return i+4 if refining else i

func remaining(row:int=selected)->int:
	var left:=required_count(row)-delivered(row)
	if not harvesting: return left
	if refining:
		return left if town.discoveries.get_value("story","refined_"+str(resource_id(row)),false) else 0
	var collected:int=town.discoveries.get_value("story","harvest_"+str(row),0)
	return maxi(0,mini(left,collected-delivered(row)))

func choose(i:int):
	if not home() or delivered(i)>=required_count(i) or (not harvesting and complete): return
	selected=i
	chosen=[{},{}]
	switch_source(0 if !stock(0).is_empty() else 1)

func switch_source(i:int):
	source=i
	refresh()

func items(i:int)->Array:
	return bag.slots if i==0 else bag.stash(PLACE)

# Distinguish rolls of one recipe while preserving plain IDs for resources.
const VARIANT_STRIDE:=1024
func variant_key(stack:Dictionary)->int:
	return stack.id+(stack.get("roll",-1)+1)*VARIANT_STRIDE

func variant_name(key:int)->String:
	var id:=key%VARIANT_STRIDE
	if key==id: return bag.NAMES[id]
	return bag.profile.description(id,key/VARIANT_STRIDE-1)

func stock(i:int,row:int=selected)->Dictionary:
	var result:={}
	for stack in items(i):
		if not stack or bag.Tiers.tier_of(stack.id)!=1: continue
		if harvesting:
			if stack.id==resource_id(row) and remaining(row)>0:
				result[stack.id]=result.get(stack.id,0)+stack.count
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
	for row in (4 if harvesting else NEED.size()):
		var added:=fill_row(row,picks,1)
		if added>0: amounts[row]=added
	return amounts

func quick_deliver():
	if not quick.is_visible_in_tree() or not home(): return
	var picks:=[{},{}]
	var amounts:=fill_delivery(picks)
	if not amounts.is_empty():
		apply_delivery(picks,amounts,harvest_hint if harvesting else hint)

func pick(i:int):
	if i>=ids.size(): return
	var id:int=ids[i]
	var n:int=chosen[source].get(id,0)
	if n>=stock(source).get(id,0) or quantity()>=remaining():
		chosen[source].erase(id)
	else: chosen[source][id]=n+1
	refresh()

func refresh():
	reward.text="%d gold"%REWARD_GOLD
	reward_heading.text="Claimed" if complete else "Reward"
	for i in NEED.size():
		progress[i]=town.discoveries.get_value("story","defenses_"+str(i),0)
		titles[i].text="%s\n%d / %d delivered"%[TYPES[i],progress[i],NEED[i]]
		var done:bool=progress[i]>=NEED[i]
		rows[i].text="Done" if done else "Select"
		rows[i].disabled=done or complete or not home()
		titles[i].add_theme_color_override("font_color",GOLD if done else CREAM)
	claim.visible=progress==NEED and not complete and home()
	hint.position.y=358 if home() and not complete else 370
	hint.size.y=46 if home() and not complete else 82
	hint.text="Deliver all three categories. You can bring a few items at a time." if home() else "Return to Millbrook to deliver supplies."
	if claim.visible: hint.text="All supplies delivered. Claim your reward!"
	if complete: hint.text="Quest complete! Mayor Alder thanks you for helping the town watch."
	frame.get_node("WindowHeader").emblem=shortcut.icon if book.visible else null
	frame.get_node("WindowHeader").queue_redraw()
	page_title.text="Quest Book" if book.visible else ("Select" if selected>=0 else "Quest")
	back_button.tooltip_text="Back to quest" if selected>=0 else "Back to Quest Book"
	page_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT if book.visible else HORIZONTAL_ALIGNMENT_CENTER
	back_button.visible=not book.visible
	heading.visible=not book.visible
	footer.visible=not book.visible
	prize_art.visible=harvesting and not refining
	reward.visible=not prize_art.visible

	picker.visible=not book.visible and selected>=0
	summary.visible=not book.visible and not picker.visible and not harvesting and craft_group<0
	harvest_page.visible=harvesting and not picker.visible
	heading.text="Harvest Resources" if harvesting else "The Town Watch"
	refresh_harvest()
	equipment_page.visible=craft_group>=0
	if craft_group>=0: refresh_equipment()
	quick.visible=(summary.visible and not complete and progress!=NEED) or (harvest_page.visible and not all_delivered())
	quick.disabled=not quick.visible or not home() or fill_delivery([{},{}]).is_empty()
	if not picker.visible: return
	var subject:String=bag.NAMES[resource_id(selected)] if harvesting else TYPES[selected]
	category.text="Tier 1 %s   ·   %d / %d delivered"%[subject,delivered(selected),required_count(selected)]
	var available:=0
	for i in 2:
		var counts:=stock(i)
		var total:=0
		for n in counts.values(): total+=n
		available+=total
		tabs[i].text="%s   %d"%["Bag" if i==0 else PLACE,total]
		tabs[i].add_theme_stylebox_override("normal",bag.box("345360","edc17c") if source==i else bag.box("101b25","415966"))
		for id in chosen[i].keys():
			if chosen[i][id]>counts.get(id,0): chosen[i].erase(id)
	var counts:=stock(source)
	ids=counts.keys()
	empty.visible=ids.is_empty()
	empty.text="No eligible Tier 1 %s here."%subject.to_lower()
	for i in cells.size():
		var c:=cells[i]
		c.visible=i<ids.size()
		if not c.visible: continue
		var id:int=ids[i]
		var n:int=chosen[source].get(id,0)
		c.icon=bag.item_icon(id%VARIANT_STRIDE)
		c.tooltip_text=variant_name(id)
		c.get_child(0).text="%d/%d"%[n,counts[id]] if n else str(counts[id])
		c.add_theme_stylebox_override("normal",bag.box("395649","edc17c") if n else bag.box("0c1b25","415966"))
	var total:=quantity()
	detail.text="Tap items or auto select from both tabs."
	if total:
		var subtotals:=[0,0]
		for i in 2:
			for n in chosen[i].values(): subtotals[i]+=n
		detail.text="Selected from Bag  ·  %d      Millbrook  ·  %d"%subtotals
	detail.add_theme_font_size_override("font_size",12 if detail.text.length()>85 else 15)
	deliver.text="Deliver  ·  %d"%total
	deliver.disabled=total==0 or not home()
	undo.disabled=total==0
	auto_pick.disabled=total>=mini(available,remaining()) or not home()

func turn_in():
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

func finish_quest():
	if not visible or selected>=0 or complete or not home() or progress!=NEED: return
	if not town.claim_gold(REWARD_KEY,REWARD_GOLD):
		hint.text="Couldn’t save your reward. Please try again."
		return
	complete=true
	refresh()

const HARVEST_KEY = "millbrook_harvest"
const TARGET = 4

func setup_harvest():
	frame.add_child(harvest_page)
	harvest_page.mouse_filter=Control.MOUSE_FILTER_IGNORE
	harvest_page.size=Vector2(430,478)
	text_block(harvest_page,resource_tip,85,52)
	resource_tip.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	resource_tip.add_theme_color_override("font_color",GOLD)
	for i in 4:
		var row:=Panel.new()
		harvest_page.add_child(row)
		row.position=Vector2(18,144+52*i)
		row.size=Vector2(394,47)
		row.add_theme_stylebox_override("panel",bag.box("0c1b25","415966"))
		var art:=TextureRect.new()
		row.add_child(art)
		art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.position=Vector2(8,4)
		art.size=Vector2(39,39)
		resource_icons.append(art)
		var title:=label("",0,16,CREAM)
		title.reparent(row,false)
		title.position=Vector2(56,12)
		resource_names.append(title)
		var count:=label("",0,15,GOLD)
		count.reparent(row,false)
		count.position=Vector2(185,13)
		harvest_counts.append(count)
		var select:=action(row,"Select",Vector2(282,4),100)
		select.size.y=39
		select.pressed.connect(choose.bind(i))
		resource_rows.append(select)
	text_block(harvest_page,harvest_hint,351,54)
	harvest_button=action(harvest_page,"Turn In",Vector2(92,414),246)
	harvest_button.pressed.connect(func():
		if refining: finish_refining()
		else: turn_in_harvest())

func open_harvest(refine:bool=false):
	refining=refine
	book.hide()
	craft_group=-1
	harvesting=true
	selected=-1
	refresh()
	layout()

func record_harvest(id:int):
	if id<0 or id>=4 or town.discoveries.get_value("rewards",HARVEST_KEY,false): return
	var key:="harvest_"+str(id)
	var n:int=town.discoveries.get_value("story",key,0)
	if n>=TARGET: return
	town.discoveries.set_value("story",key,n+1)
	if town.save_progress()!=OK: push_warning("Could not save harvest count.")
	if visible: refresh()

func record_refinement(id:int):
	if id<4 or id>7: return
	var key:="refined_"+str(id)
	if town.discoveries.get_value("story",key,false): return
	town.discoveries.set_value("story",key,true)
	if town.save_progress()!=OK: push_warning("Could not save refinement.")
	if visible: refresh()

func all_delivered()->bool:
	for i in 4:
		if delivered(i)<required_count(i): return false
	return true

func finish_refining():
	if not visible or not refining or not home() or not all_delivered(): return
	if town.discoveries.get_value("rewards",REFINE_KEY,false): return
	if not town.claim_gold(REFINE_KEY,REFINE_GOLD):
		harvest_hint.text="Couldn’t save your reward. Please try again."
		return
	refresh()

func refresh_harvest():
	if not harvesting: return
	var paid:bool=town.discoveries.get_value("rewards",REFINE_KEY if refining else HARVEST_KEY,false)
	heading.text="Refine Resources" if refining else "Harvest Resources"
	resource_tip.text="You can refine resources in the craft menu." if refining else "Enter a zone outside of town to harvest resources. Skin defeated animals for raw hides."
	reward_heading.text="Claimed" if paid else "Reward"
	if refining: reward.text="%d gold"%REFINE_GOLD
	for i in 4:
		var id:=resource_id(i)
		resource_names[i].text=bag.NAMES[id]
		resource_icons[i].texture=bag.icons[id]
		var n:=delivered(i)
		var done:=n>=required_count(i)
		harvest_counts[i].text="%d / %d"%[n,required_count(i)]
		resource_rows[i].text="Done" if done else "Select"
		resource_rows[i].disabled=done or not home()
	harvest_hint.text="Deliver one of each refined material to Millbrook." if refining else "Deliver four of each resource to Millbrook. Partial deliveries count."
	if paid: harvest_hint.text="Quest complete! Your reward has been collected."
	elif all_delivered(): harvest_hint.text="Claim your reward!" if home() else "Return to Millbrook to claim your reward."
	harvest_button.visible=all_delivered()
	harvest_button.disabled=paid or not home() or not all_delivered()
	harvest_button.text="Completed" if paid else "Complete"

func turn_in_harvest():
	if not visible or not harvesting or refining or not home() or not all_delivered() or town.discoveries.get_value("rewards",HARVEST_KEY,false): return
	var carried:Array=bag.slots.duplicate(true)
	for id in range(4,8):
		if not bag.put(carried,id,2):
			harvest_hint.text="Make room for the four materials. Your deliveries are saved."
			return
	town.discoveries.set_value("rewards",HARVEST_KEY,true)
	if town.save_progress()!=OK:
		town.discoveries.set_value("rewards",HARVEST_KEY,false)
		harvest_hint.text="Couldn’t save this delivery. Your items are safe."
		return
	bag.slots.assign(carried)
	bag.dismiss()
	bag.refresh()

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
	reward_heading=label("Reward",20,20,GOLD)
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
	if visible: refresh()

func setup_equipment():
	frame.add_child(equipment_page)
	equipment_page.mouse_filter=Control.MOUSE_FILTER_IGNORE
	equipment_page.size=Vector2(430,478)
	text_block(equipment_page,equipment_prompt,86,54)
	equipment_prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	equipment_prompt.add_theme_color_override("font_color",GOLD)
	for i in 2:
		var tab:=action(equipment_page,"Bag" if i==0 else PLACE,Vector2(20+i*198,148),192)
		equipment_tabs.append(tab)
		tab.pressed.connect(select_equipment_source.bind(i))
	equipment_page.add_child(equipment_items)
	equipment_items.position=Vector2(20,204)
	equipment_items.size=Vector2(390,194)
	equipment_items.add_theme_font_size_override("font_size",13)
	equipment_items.fixed_icon_size=Vector2i(42,42)
	equipment_items.add_theme_stylebox_override("panel",bag.box("0c1b25","415966"))
	equipment_items.add_theme_color_override("font_color",CREAM)
	equipment_items.item_selected.connect(func(_i): equipment_action.disabled=not home())
	equipment_action=action(equipment_page,"Turn In & Collect",Vector2(92,414),246)
	equipment_action.pressed.connect(turn_in_equipment)

func open_equipment(group:int):
	book.hide()
	craft_group=group
	selected=-1
	harvesting=false
	refining=false
	equipment_items.clear()
	equipment_source=1 if not eligible_gear(1).is_empty() else 0
	refresh()
	layout()

func select_equipment_source(i:int):
	equipment_source=i
	equipment_items.clear()
	refresh_equipment()

func eligible_gear(i:int)->Dictionary:
	var counts:={}
	for stack in items(i):
		if not stack or gear_group(stack.id)!=craft_group: continue
		if town.discoveries.get_value("story","made_"+str(stack.id),false):
			var key:=variant_key(stack)
			counts[key]=counts.get(key,0)+stack.count
	return counts

func equipment_id()->int:
	var indices:=equipment_items.get_selected_items()
	return -1 if indices.is_empty() else int(equipment_items.get_item_metadata(indices[0]))

func refresh_equipment():
	var done:bool=town.discoveries.get_value("rewards",CRAFT_KEYS[craft_group],false)
	heading.text=CRAFT_NAMES[craft_group]
	reward.text="%d gold"%CRAFT_GOLD
	reward_heading.text="Claimed" if done else "Reward"
	equipment_prompt.text="Craft %s and turn it in at Millbrook."%CRAFT_TYPES[craft_group]
	var previous:=equipment_id()
	equipment_items.clear()
	for i in 2:
		var counts:=eligible_gear(i)
		var tab:=equipment_tabs[i]
		tab.disabled=done
		tab.text="Bag" if i==0 else PLACE
		tab.add_theme_stylebox_override("normal",bag.box("345360","edc17c") if i==equipment_source else bag.box("101b25","415966"))
		if i!=equipment_source or done: continue
		for id in counts:
			var index:=equipment_items.add_item("%s   ×%d"%[variant_name(id),counts[id]],bag.item_icon(id%VARIANT_STRIDE))
			equipment_items.set_item_metadata(index,id)
			equipment_items.set_item_custom_fg_color(index,bag.profile.Stars.color(id/VARIANT_STRIDE-1))
			if id==previous: equipment_items.select(index)
	if equipment_items.item_count==0:
		var index:=equipment_items.add_item("Delivery complete" if done else "No eligible items here.")
		equipment_items.set_item_disabled(index,true)
		equipment_items.set_item_selectable(index,false)
	if done: equipment_prompt.text="Quest complete! You received %d gold."%CRAFT_GOLD
	equipment_action.disabled=done or not home() or equipment_id()<0
	equipment_action.text="Completed" if done else ("Turn In & Collect" if home() else "Return to Millbrook")

func turn_in_equipment():
	if not visible or craft_group<0 or not home(): return
	var id:=equipment_id()
	if not eligible_gear(equipment_source).has(id): return
	var stacks:=items(equipment_source)
	for i in stacks.size():
		if not stacks[i] or variant_key(stacks[i])!=id: continue
		if not town.claim_gold(CRAFT_KEYS[craft_group],CRAFT_GOLD):
			equipment_prompt.text="Couldn’t claim the reward. Nothing was taken."
			return
		stacks[i].count-=1
		if stacks[i].count==0: stacks[i]=null
		bag.dismiss()
		bag.refresh()
		return

