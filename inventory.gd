extends CanvasLayer

signal changed

var quests:=preload("res://quests.gd").new()
var travel:=ColorRect.new()
var dialog:=Panel.new()
var question:=Label.new()
var accept:=Button.new()
var decline:=Button.new()
var travel_action:Callable
var travel_fade:=ColorRect.new()

func begin_travel():
	if not travel.visible or travel_fade.visible: return
	travel.hide()
	fade_travel(travel_action)

func fade_travel(change_scene:Callable):
	if travel_fade.visible: return
	travel_fade.move_to_front()
	travel_fade.modulate.a=0.0
	travel_fade.show()
	var fade:=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade.tween_property(travel_fade,"modulate:a",1.0,0.24)
	fade.tween_callback(change_scene)
	fade.tween_property(travel_fade,"modulate:a",0.0,0.34)
	fade.tween_callback(travel_fade.hide)

func setup_dialogs(town):
	var workshop=get_node("Workshop")
	add_child(travel_fade)
	travel_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	travel_fade.color=Color("091625")
	travel_fade.hide()
	add_child(travel)
	travel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	travel.color=Color("081323ad")
	travel.hide()
	travel.add_child(dialog)
	dialog.add_theme_stylebox_override("panel",box("13212c","bd995d"))
	dialog.size=Vector2(360,210)
	var travel_close:=Button.new()
	dialog.add_child(travel_close)
	travel_close.size=Vector2(38,38)
	travel_close.position=Vector2(312,6)
	travel_close.pressed.connect(travel.hide)
	preload("res://window_header.gd").install(dialog,travel_close,50,shortcut_icon(4))
	var travel_title:=Label.new()
	dialog.add_child(travel_title)
	travel_title.text="Travel"
	travel_title.position=Vector2(61,9)
	travel_title.add_theme_font_override("font",town.serif)
	travel_title.add_theme_font_size_override("font_size",23)
	travel_title.add_theme_color_override("font_color",CREAM)
	dialog.add_child(question)
	question.position=Vector2(12,58)
	question.size=Vector2(336,78)
	question.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	question.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	question.add_theme_font_override("font",town.serif)
	question.add_theme_font_size_override("font_size",21)
	question.add_theme_color_override("font_color",CREAM)
	for b in [decline,accept]:
		dialog.add_child(b)
		town.style_button(b)
		b.size=Vector2(148,46)
		b.position=Vector2(24 if b==decline else 188,144)
	decline.text="Cancel"
	decline.pressed.connect(travel.hide)
	accept.pressed.connect(begin_travel)
	for pair in [[profile.modal,profile.frame],[workshop.shade,workshop.panel],[travel,dialog]]:
		pair[0].gui_input.connect(outside_press.bind(pair[0],pair[1]))

func outside_press(event:InputEvent,overlay:Control,window:Control):
	if (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT or event is InputEventScreenTouch) and event.pressed:
		if not window.get_global_rect().has_point(event.position):
			overlay.accept_event()
			overlay.hide()

func confirm_travel(place:String,entering:bool,action:Callable):
	travel_action=action
	accept.text="Enter" if entering else "Leave"
	question.text="Are you sure you want to %s\n%s?"%[accept.text.to_lower(),place]
	travel.show()

const HUD := preload("res://hud.png")
const CAPACITY := 32
var columns:=8
var off_hand:=Button.new()
const DEFAULT_LIMIT := 20
const Tiers := preload("res://tiers.gd")
var NAMES := ["Oak Logs","Copper Ore","Flax","Raw Hide","Oak Plank","Copper Ingot","Linen Cloth","Leather",
	"Copper Helm","Copper Plate","Copper Greaves","Leather Cap","Leather Vest","Leather Pants",
	"Linen Hood","Linen Tunic","Linen Pants"]
const ICONS := [
	preload("res://resources/millbrook/oak_logs.png"),preload("res://resources/millbrook/copper_ore.png"),
	preload("res://resources/millbrook/flax.png"),preload("res://resources/millbrook/raw_hide.png"),
	preload("res://resources/millbrook/oak_plank.png"),preload("res://resources/millbrook/copper_ingot.png"),
	preload("res://resources/millbrook/linen_cloth.png"),preload("res://resources/millbrook/leather.png")]
const WORKSHOP := preload("res://workshop.png")
var icons := ICONS.duplicate()

func workshop_icon(i:int) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas=WORKSHOP
	texture.region=Rect2((i%2)*192,(i/2)*192,192,192)
	texture.filter_clip=true
	return texture

func item_type(id:int) -> String:
	id-=Tiers.base(Tiers.tier_of(id))
	if id<4: return "Resource"
	if id<8: return "Material"
	if id<17: return "Armor"
	if id in [18,29,30]: return "Accessory"
	if id in [21,31,32]: return "Off-hand"
	if id in [17,19,20,25,33]: return "One-handed"
	if id in [22,23,24,26,27,28,34]: return "Two-handed"
	return "Weapon"

var skinning_enabled:=true
var stashes:Dictionary={}
var showing_stash:=false
var bag_tab:=Button.new()
var stash_tab:=Button.new()
var transfer_button:=Button.new()
@onready var location=get_node("../Town")
var displayed:Array:
	get: return stash(location.title) if showing_stash else slots

func stash(place:String)->Array:
	if not stashes.has(place):
		var empty: Array=[]
		empty.resize(CAPACITY)
		stashes[place]=empty
	return stashes[place]

func stock(id:int,place:String)->int:
	var count:=total(id)
	for stack in stash(place):
		if stack and stack.id==id: count+=stack.count
	return count

func put(items:Array,id:int,count:=1,roll:int=-1)->bool:
	var room:=items.count(null)*DEFAULT_LIMIT
	for stack in items:
		if stack and stack.id==id and stack.get("roll",-1)==roll: room+=DEFAULT_LIMIT-stack.count
	if room<count: return false
	for stack in items:
		if stack and stack.id==id and stack.get("roll",-1)==roll:
			var n:=mini(count,DEFAULT_LIMIT-stack.count)
			stack.count+=n
			count-=n
			if count==0: return true
	while count>0:
		var n:=mini(count,DEFAULT_LIMIT)
		var entry:={"id":id,"count":n}
		if roll>=0: entry.roll=roll
		items[items.find(null)]=entry
		count-=n
	return true

# Check the entire recipe before charging either inventory.
func exchange(place:String,cost:Dictionary,job:Dictionary={}) -> String:
	for id in cost:
		if stock(id,place)<cost[id]: return "Need more "+NAMES[id].to_lower()
	if job.is_empty(): return ""
	job.paid=[]
	for id in cost:
		var left:int=cost[id]
		for source in [place,""]:
			var items:Array=slots if source=="" else stash(source)
			for i in items.size():
				if left==0: break
				if not items[i] or items[i].id!=id: continue
				var n:=mini(left,items[i].count)
				job.paid.append({"source":source,"id":id,"count":n})
				left-=n
				items[i].count-=n
				if items[i].count==0: items[i]=null
	dismiss()
	refresh()
	return ""

func select_storage(local:bool):
	dismiss()
	showing_stash=local and location.visible
	update_header()

func update_header():
	bag_tab.text="%d/%d"%[CAPACITY-slots.count(null),CAPACITY]
	bag_tab.set_pressed_no_signal(not showing_stash)
	stash_tab.visible=location.visible
	stash_tab.set_pressed_no_signal(showing_stash)
	if location.visible:
		stash_tab.text=location.title+("\n" if panel.size.x<380 else "   ")+"%d/%d"%[CAPACITY-stash(location.title).count(null),CAPACITY]
		stash_tab.queue_redraw()

func style_tab(tab:Button,has_icon:=false):
	tab.add_theme_font_override("font",location.serif)
	tab.toggle_mode=true
	tab.focus_mode=Control.FOCUS_NONE
	tab.add_theme_color_override("font_pressed_color",CREAM)
	tab.add_theme_color_override("font_color",Color("d3c5b2"))
	for state in ["normal","hover","pressed","hover_pressed"]:
		var active:bool=state in ["pressed","hover_pressed"]
		var style:=box("493449" if active else ("35263a" if state=="hover" else "201928"),"edc17c" if active else "705346")
		style.corner_radius_bottom_left=0
		style.corner_radius_bottom_right=0
		style.border_width_top=3 if active else 1
		style.border_width_bottom=0 if active else 2
		style.content_margin_left=28 if has_icon else 0
		style.content_margin_right=0
		tab.add_theme_stylebox_override(state,style)

func draw_storage_tab(tab:Button):
	var active:=tab.button_pressed
	var ink:=GOLD if active else Color("d3c5b2")
	var x:=tab.size.x/2
	if not tab.text.is_empty():
		var width:=tab.get_theme_font("font").get_string_size(tab.text.get_slice("\n",0),0,-1,tab.get_theme_font_size("font_size")).x
		x=maxf(13,x-width/2-4)
	tab.draw_set_transform(Vector2(roundf(x)-11,roundf(tab.size.y/2)-11))
	if tab==bag_tab:
		# Cinched neck, flared cloth and a rounded base.
		tab.draw_colored_polygon(PackedVector2Array([
			Vector2(5,2),Vector2(8,1),Vector2(11,2),Vector2(15,1),
			Vector2(17,2),Vector2(14,6),Vector2(8,6)]),ink)
		tab.draw_colored_polygon(PackedVector2Array([
			Vector2(8,7),Vector2(14,7),Vector2(18,11),Vector2(20,15),
			Vector2(20,18),Vector2(18,20),Vector2(15,21),Vector2(7,21),
			Vector2(4,20),Vector2(2,18),Vector2(2,15),Vector2(4,11)]),ink)
		tab.draw_line(Vector2(14,7),Vector2(19,6),ink,1.5,true)
	else:
		tab.draw_colored_polygon(PackedVector2Array([
			Vector2(0,11),Vector2(11,1),Vector2(22,11),Vector2(19,11),
			Vector2(19,20),Vector2(13,20),Vector2(13,13),Vector2(9,13),
			Vector2(9,20),Vector2(3,20),Vector2(3,11)]),ink)

func transfer_stack():
	if not location.visible or selected<0 or not displayed[selected]: return
	var stack=displayed[selected]
	if not put(slots if showing_stash else stash(location.title),stack.id,stack.count,stack.get("roll",-1)):
		details.text="Not enough space in "+("bag" if showing_stash else "stash")
		return
	displayed[selected]=null
	dismiss()
	refresh()

const GOLD := Color("edc17c")
const CREAM := Color("fff2ce")
var slots:Array = []
var button := Button.new()
var panel := Panel.new()
var grid := Control.new()
var close := Button.new()
var tip := preload("res://item_tooltip.gd").new()
var menu := Panel.new()
var details := Label.new()
var skills:=preload("res://skills.gd").new()
var profile:=preload("res://profile.gd").new()
var equip:=Button.new()
var split := Button.new()
var discard := Button.new()
var amount := HSlider.new()
var normal := box("201928","705346")
var highlight := box("50394a","f4cc80")
var cell := 66
var selected := -1
var hover := -1
var pressed := -1
var drag := false
var start := Vector2.ZERO
var cursor := Vector2.ZERO
var mode := ""
var snapshot := 0

static func box(fill:String,edge:String) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(fill)
	style.border_color = Color(edge)
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	return style

func total(id:int) -> int:
	var n := 0
	for stack in slots:
		if stack and stack.id==id: n+=stack.count
	return n

func destination(id:int) -> int:
	for i in slots.size():
		if slots[i] and slots[i].id==id and not slots[i].has("roll") and slots[i].count<DEFAULT_LIMIT: return i
	return slots.find(null)

func give(id:int) -> bool:
	var i := destination(id)
	if i<0: return false
	if not slots[i]: slots[i]={"id":id,"count":0}
	slots[i].count+=1
	refresh()
	return true

func move_stack(a:int,b:int):
	if a==b or not displayed[a]: return
	if displayed[b] and displayed[a].id==displayed[b].id and displayed[a].get("roll",-1)==displayed[b].get("roll",-1) and displayed[b].count<DEFAULT_LIMIT:
		var n := mini(DEFAULT_LIMIT-displayed[b].count,displayed[a].count)
		displayed[b].count+=n
		displayed[a].count-=n
		if displayed[a].count==0: displayed[a]=null
	else:
		var temp=displayed[b]
		displayed[b]=displayed[a]
		displayed[a]=temp
	refresh()

# Load equipment sheets only when a tier is viewed or held in the bag.
func item_icon(id:int) -> Texture2D:
	if icons[id]==null:
		var traveler=get_node("../Board").traveler
		var tier:=Tiers.tier_of(id)
		var piece:=id-Tiers.base(tier)-8
		var index:int=traveler.LEVELS.find(tier)*3+piece/3
		icons[id]=traveler.item_icon([3,1,0][piece%3],index)
	return icons[id]

func add_armory(tier:int):
	var goods:Array=Tiers.GOODS[tier-1]
	for offset in range(17,Tiers.STRIDE):
		var col:=Tiers.OFFSETS.find(offset)
		var prefix:String=goods[0] if col in [7,8,9] else goods[1]
		NAMES.append(prefix+" "+Tiers.GEAR[col])
		icons.append(Tiers.armory_icon(tier,col))

# Local playtest kit. Leave eight empty spaces for gathering and crafting.
func add_test_gear():
	var rng:=RandomNumberGenerator.new()
	rng.randomize()
	var tiers:=range(1,Tiers.GOODS.size()+1)
	for i in range(tiers.size()-1,0,-1):
		var j:=rng.randi_range(0,i)
		var old:int=tiers[i]
		tiers[i]=tiers[j]
		tiers[j]=old
	var melee:=rng.randi_range(0,2)
	var hands:=[17,19,20]
	var samples:=[8,9,10,18,29,30,hands[melee],hands[(melee+1)%3],25,21,32,31,
		rng.randi_range(22,24),rng.randi_range(26,28),rng.randi_range(11,13),rng.randi_range(14,16)]
	for i in samples.size():
		var dest:=slots.find(null)
		if dest<0: break
		slots[dest]={"id":Tiers.base(tiers[i%tiers.size()])+samples[i],"count":1}

var status_hud:=preload("res://status_hud.gd").new()

func _ready():
	layer=8
	slots.resize(CAPACITY)
	var town=get_node("../Town")
	var traveler=get_node("../Board").traveler
	for kind in 3:
		for slot in [3,1,0]: icons.append(traveler.item_icon(slot,3+kind))
	add_armory(1)
	for tier in range(2,14):
		var goods:Array=Tiers.GOODS[tier-1]
		NAMES.append_array([goods[0]+" Logs",goods[1]+" Ore",goods[2],goods[3]+" Hide",
			goods[0]+" Plank",goods[1]+" Ingot",goods[4],goods[5]])
		for col in 8: icons.append(Tiers.art(tier,col))
		for weight in 3:
			var index:int=traveler.LEVELS.find(tier)*3+weight
			for slot in [3,1,0]:
				var title:String=traveler.item_name(slot,index)
				if tier==2 and weight==2: title="Gold "+title
				if tier==4 and weight==1: title="Fine "+title
				NAMES.append(title)
				icons.append(null)
		add_armory(tier)
	for control in [button,close,split,discard,equip,off_hand]:
		town.style_button(control)
		control.add_theme_font_size_override("font_size",16)
		control.focus_mode=Control.FOCUS_NONE
		control.mouse_filter=Control.MOUSE_FILTER_STOP
	button.text="Inventory"
	button.icon=shortcut_icon(0)
	button.expand_icon=true
	button.add_theme_constant_override("icon_max_width",42)
	button.add_theme_constant_override("h_separation",6)
	button.pressed.connect(toggle)
	add_child(button)
	var frame := box("322338","e4b36a")
	frame.set_border_width_all(2)
	frame.shadow_size=6
	frame.shadow_color=Color("150f2066")
	panel.add_theme_stylebox_override("panel",frame)
	add_child(panel)
	panel.hide()
	for tab in [bag_tab,stash_tab]:
		panel.add_child(tab)
		tab.draw.connect(draw_storage_tab.bind(tab))
		style_tab(tab,true)
		tab.pressed.connect(select_storage.bind(tab==stash_tab))

	bag_tab.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	bag_tab.tooltip_text="Bag"
	town.visibility_changed.connect(select_storage.bind(false))
	close.text="×"
	close.size=Vector2(32,30)
	close.pressed.connect(toggle)
	panel.add_child(close)
	preload("res://window_header.gd").install(panel,close,46)
	panel.add_child(grid)
	grid.position=Vector2(10,47)
	grid.draw.connect(draw_grid)
	grid.gui_input.connect(on_grid)
	grid.mouse_exited.connect(func(): hover=-1; tip.hide(); grid.queue_redraw())
	menu.add_theme_stylebox_override("panel",frame)
	panel.add_child(menu)
	menu.size=Vector2(212,152)
	for child in [details,amount,split,discard,equip,off_hand,transfer_button]: menu.add_child(child)
	details.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	details.add_theme_color_override("font_color",CREAM)
	details.size=Vector2(204,44)
	details.position=Vector2(4,8)
	amount.position=Vector2(15,55)
	amount.size=Vector2(182,26)
	amount.min_value=1
	amount.step=1
	amount.value_changed.connect(func(n): split.text="Split off %d"%int(n))
	for i in 2:
		var action:Button=[split,discard][i]
		action.size=Vector2(188,36)
		action.position=Vector2(12,60+i*44)
	equip.position=Vector2(12,56)
	equip.size=Vector2(188,36)
	equip.add_theme_stylebox_override("normal",box("276055","edc17c"))
	equip.pressed.connect(equip_selected)
	off_hand.text="Off-hand"
	off_hand.position=Vector2(109,56)
	off_hand.size=Vector2(91,36)
	off_hand.add_theme_stylebox_override("normal",box("276055","edc17c"))
	off_hand.pressed.connect(equip_selected.bind(true))
	town.style_button(transfer_button)
	transfer_button.size=Vector2(188,36)
	transfer_button.pressed.connect(transfer_stack)
	split.pressed.connect(split_stack)
	discard.pressed.connect(discard_stack)
	discard.add_theme_color_override("font_color",Color("ffad95"))
	menu.hide()
	add_child(tip)
	tip.hide()
	get_viewport().size_changed.connect(layout)
	restore_inventory()
	add_child(preload("res://workshop.gd").new())
	add_child(profile)
	profile.sync_appearance()
	add_child(skills)
	add_child(status_hud)
	move_child(status_hud,0)
	setup_dialogs(town)
	add_child(quests)
	town.visibility_changed.connect(quests.layout)
	get_node("Workshop").shade.visibility_changed.connect(func(): profile.visible=not get_node("Workshop").shade.visible)
	town.visibility_changed.connect(profile.layout)
	layout()
	refresh()

func shortcut_icon(index:int) -> AtlasTexture:
	var icon:=AtlasTexture.new()
	icon.atlas=HUD
	icon.region=Rect2((index%3)*512,(index/3)*512,512,512)
	icon.filter_clip=true
	return icon

func layout_shortcut(control:Button, row:int):
	var view := get_viewport().get_visible_rect().size
	var pitch := minf(106, floorf((view.y-20)/5))
	var width := minf(112, floorf(view.x*0.23))
	var px := clampi(int(minf(pitch*0.16,width*0.14)),10,15)
	if not control.flat:
		control.flat=true
		control.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		control.text=control.text.to_upper()
		var lettering:=FontVariation.new()
		lettering.base_font=ThemeDB.fallback_font
		lettering.variation_embolden=0.7
		lettering.spacing_glyph=1
		control.add_theme_font_override("font",lettering)
		control.add_theme_color_override("font_color",Color("fff2cd"))
		control.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		control.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
		for state in ["normal","hover","pressed","hover_pressed","focus","disabled"]:
			control.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		control.add_theme_color_override("font_outline_color",Color("201425"))
		control.add_theme_color_override("font_hover_color",Color("ffda78"))
		control.add_theme_color_override("icon_hover_color",Color(1.22,1.22,1.22))
		control.add_theme_color_override("icon_pressed_color",Color("d9b77f"))
		control.add_theme_constant_override("h_separation",0)
	control.add_theme_font_size_override("font_size",px)
	control.add_theme_constant_override("outline_size",maxi(3,roundi(px*0.34)))
	control.add_theme_constant_override("icon_max_width",int(minf(pitch-px-14,width*0.8)))
	control.size=Vector2(width,pitch-5)
	control.position=Vector2(view.x-width-(10 if view.x>=600 else 3),view.y-14-pitch*(row+1))

func layout():
	var view := get_viewport().get_visible_rect().size
	dialog.scale=Vector2.ONE*minf(1.0,minf((view.x-20)/360,(view.y-20)/210))
	dialog.position=((view-dialog.size*dialog.scale)/2).round()
	layout_shortcut(button,0)
	columns=4 if view.x<550 and view.y>view.x else 8
	var rows:=CAPACITY/columns
	cell=clampi(floori(minf((view.x-40)/columns,(view.y-145)/rows)),30,66)
	grid.size=Vector2(columns,rows)*cell
	panel.size=grid.size+Vector2(20,58)
	panel.position=Vector2(view.x-panel.size.x-10,maxf(2,view.y-panel.size.y-(140 if view.x<540 else button.size.y+16)))
	close.position=Vector2(panel.size.x-41,8)
	var compact:=panel.size.x<380
	bag_tab.position=Vector2(9,7)
	bag_tab.size=Vector2(82 if compact else 135,39)
	stash_tab.clip_text=true
	stash_tab.position=Vector2(bag_tab.size.x+11,7)
	stash_tab.size=Vector2(panel.size.x-stash_tab.position.x-47,39)
	for tab in [bag_tab,stash_tab]: tab.add_theme_font_size_override("font_size",12 if compact else 16)
	profile.layout()
	update_header()
	dismiss()

# Keep the original equipment key so older gear-only saves still load.
func restore_inventory():
	if not get_tree().has_meta("save_key"): return
	var data:Dictionary=location.discoveries.get_value("player","equipment",{})
	if data.is_empty(): return
	profile.worn.assign(data.worn)
	profile.rolls.assign(data.rolls)
	for place in data.storage:
		var items:Array=slots if place=="" else stash(place)
		for i in data.storage[place]: items[i]=data.storage[place][i].duplicate()

func save_inventory():
	if not get_tree().has_meta("save_key") or not is_node_ready(): return
	var storage:={}
	var sources:=stashes.duplicate()
	sources[""]=slots
	for place in sources:
		var items:Array=sources[place]
		for i in items.size():
			if not items[i]: continue
			if not storage.has(place): storage[place]={}
			storage[place][i]=items[i].duplicate()
	var data:={"worn":profile.worn.duplicate(),"rolls":profile.rolls.duplicate(),"storage":storage}
	data.queues=get_node("Workshop").queue_snapshot()
	if data==location.discoveries.get_value("player","equipment",{}): return
	location.discoveries.set_value("player","equipment",data)
	if location.save_progress()!=OK: push_warning("Could not save inventory.")

func refresh():
	save_inventory()
	changed.emit()
	update_header()
	if selected>=0 and (not displayed[selected] or displayed[selected].count!=snapshot): dismiss()

func dismiss():
	menu.hide()
	tip.hide()
	pressed=-1
	drag=false
	selected=-1
	hover=-1
	grid.queue_redraw()

func toggle():
	dismiss()
	profile.modal.hide()
	select_storage(false)
	panel.visible=not panel.visible

func _input(event):
	if travel_fade.visible or location.board.revealing:
		get_viewport().set_input_as_handled()
		return
	if quests.visible:
		if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_Q):
			if event.is_action_pressed("ui_cancel"): quests.back()
			else: quests.hide()
			get_viewport().set_input_as_handled()
		return
	if travel.visible:
		if event.is_action_pressed("ui_cancel"):
			travel.hide()
			get_viewport().set_input_as_handled()
		return
	if menu.visible and (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		if not menu.get_global_rect().has_point(event.position):
			dismiss()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_Q and not (profile.modal.visible or get_node("Workshop").shade.visible):
			quests.toggle()
		elif event.keycode==KEY_P and profile.visible:
			profile.toggle()
		elif event.keycode==KEY_ESCAPE and profile.modal.visible:
			profile.toggle()
		elif event.keycode==KEY_I and not get_node("Workshop").shade.visible:
			toggle()
		elif event.keycode==KEY_ESCAPE and panel.visible:
			if menu.visible or drag: dismiss()
			else: toggle()
		else: return
		get_viewport().set_input_as_handled()

func describe(id:int) -> String:
	var kind:=item_type(id)
	if kind.ends_with("-handed"): kind+=" weapon"
	return "%s\nTier %d  ·  %s"%[NAMES[id],Tiers.tier_of(id),kind]

func open_actions(i:int):
	dismiss()
	selected=i
	snapshot=displayed[i].count
	mode="actions"
	details.add_theme_font_size_override("font_size",13)
	details.text=describe(displayed[i].id)
	amount.hide()
	split.show()
	split.text="Split stack" if displayed.has(null) else "No free slot"
	split.disabled=snapshot<2 or not displayed.has(null)
	var slot:=profile.slot_for(displayed[i].id)
	var roll:int=displayed[i].get("roll",-1)
	equip.visible=slot>=0
	equip.disabled=slot>=0 and profile.worn[slot]==displayed[i].id and profile.rolls[slot]==roll
	equip.text="Equipped" if equip.disabled else "Equip"
	off_hand.visible= item_type(displayed[i].id)=="One-handed"
	equip.size.x=91 if off_hand.visible else 188
	if off_hand.visible:
		equip.text="Main hand"
		equip.add_theme_font_size_override("font_size",14)
		off_hand.add_theme_font_size_override("font_size",14)
		off_hand.disabled=profile.worn[profile.OFF_HAND]==displayed[i].id and profile.rolls[profile.OFF_HAND]==roll
	if equip.visible:
		details.text=profile.description(displayed[i].id,roll)
		details.add_theme_font_size_override("font_size",11)
	details.add_theme_color_override("font_color",profile.Stars.color(roll))
	var extra:=18 if details.text.count("\n")>=3 else 0
	equip.position.y=64+extra
	off_hand.position.y=64+extra
	var shift:=48+extra if equip.visible else 0
	transfer_button.visible=location.visible
	transfer_button.text="Withdraw stack" if showing_stash else "Store stack"
	transfer_button.position=Vector2(12,58+shift)
	if location.visible: shift+=40
	menu.size.y=152+shift
	menu.position=((panel.size-menu.size)/2).round()
	menu.position.y=maxf(-panel.position.y,menu.position.y)
	split.position.y=60+shift
	discard.position.y=104+shift
	discard.show()
	discard.text="Discard stack"
	menu.show()

func equip_selected(off:=false):
	if selected<0 or not displayed[selected]: return
	var id:int=displayed[selected].id
	var slot:=profile.OFF_HAND if off else profile.slot_for(id)
	if slot<0: return
	if not profile.transfer(slot,selected,showing_stash):
		details.text="Free stash space to swap gear" if showing_stash else "Free bag space to swap gear"

func split_stack():
	equip.hide()
	off_hand.hide()
	transfer_button.hide()
	if mode!="split":
		mode="split"
		menu.size.y=149
		discard.hide()
		amount.max_value=snapshot-1
		amount.value=maxi(1,snapshot/2)
		amount.show()
		split.position.y=101
		split.text="Split off %d"%int(amount.value)
		return
	var dest := displayed.find(null)
	var n := int(amount.value)
	if dest>=0 and n>0 and n<displayed[selected].count:
		displayed[dest]=displayed[selected].duplicate()
		displayed[dest].count=n
		displayed[selected].count-=n
	dismiss()
	refresh()

func discard_stack():
	equip.hide()
	off_hand.hide()
	transfer_button.hide()
	if mode!="discard":
		mode="discard"
		menu.size.y=104
		discard.position.y=56
		split.hide()
		details.text="Discard %d ×\n%s?"%[snapshot,NAMES[displayed[selected].id]]
		details.add_theme_font_size_override("font_size",14)
		discard.text="Confirm discard"
		return
	displayed[selected]=null
	dismiss()
	refresh()

func slot_at(p:Vector2) -> int:
	if not Rect2(Vector2.ZERO,grid.size).has_point(p): return -1
	return floori(p.y/cell)*columns+floori(p.x/cell)

func on_grid(event):
	if not (event is InputEventMouseMotion or event is InputEventMouseButton): return
	grid.accept_event()
	cursor=event.position
	hover=slot_at(cursor)
	tip.hide()
	grid.queue_redraw()
	if menu.visible:
		if event is InputEventMouseButton and event.pressed: dismiss()
		return
	if event is InputEventMouseMotion:
		if pressed>=0 and cursor.distance_to(start)>5: drag=true
		if pressed<0 and hover>=0 and displayed[hover]:
			tip.populate(self,displayed[hover].id,displayed[hover].get("roll",-1),-1,displayed[hover].count)
			var pos := grid.global_position+cursor-Vector2(tip.size.x/2,tip.size.y+16)
			if panel.position.x>tip.size.x+12:
				pos=Vector2(panel.position.x-tip.size.x-8,grid.global_position.y+(hover/columns+0.5)*cell-tip.size.y/2)
			elif panel.position.y>tip.size.y+12:
				pos=panel.position-Vector2(0,tip.size.y+8)
			tip.position=pos.clamp(Vector2.ONE*3,get_viewport().get_visible_rect().size-tip.size-Vector2.ONE*3)
			tip.show()
	elif event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			start=cursor
			pressed=hover if hover>=0 and displayed[hover] else -1
			drag=false
		elif pressed>=0:
			if drag and hover>=0: move_stack(pressed,hover)
			elif hover==pressed and not drag: open_actions(pressed)
			pressed=-1
			drag=false

func draw_grid():
	for i in CAPACITY:
		var r := Rect2(Vector2(i%columns,i/columns)*cell+Vector2.ONE*2,Vector2.ONE*(cell-4))
		grid.draw_style_box(highlight if i==hover or i==selected else normal,r)
		if displayed[i] and not (drag and pressed==i): draw_stack(i,r)
	if drag and pressed>=0:
		draw_stack(pressed,Rect2(cursor-Vector2.ONE*cell/2,Vector2.ONE*cell))

func draw_stack(i:int,r:Rect2):
	grid.draw_texture_rect(item_icon(displayed[i].id),r.grow(-3),false)
	if displayed[i].has("roll"):
		grid.draw_line(r.position+Vector2(6,3),Vector2(r.end.x-6,r.position.y+3),profile.Stars.color(displayed[i].roll),3,true)
	var text := str(displayed[i].count)
	var font := ThemeDB.fallback_font
	var px := clampi(cell/4,12,17)
	var at := r.end-Vector2(font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+4,4)
	grid.draw_string_outline(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,5,Color("190e20"))
	grid.draw_string(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,CREAM)
