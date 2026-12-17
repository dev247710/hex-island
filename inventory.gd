extends CanvasLayer

signal changed

const BAG := preload("res://satchel.png")
const CAPACITY := 32
var columns:=8
var off_hand:=Button.new()
const DEFAULT_LIMIT := 20
# Local workshop playtest. Empty this list for a fresh adventurer.
const STARTER_COUNTS := [12,12,12,12,2,2,2,2]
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
	if id in [17,19,20,25]: return "One-handed"
	if id in [22,23,24,26,27,28]: return "Two-handed"
	return "Weapon"

# Plan on a copy so a failed recipe never consumes an ingredient.
func exchange(output:int,cost:Dictionary,commit:=false) -> String:
	var plan := slots.duplicate(true)
	for id in cost:
		var left:int=cost[id]
		while left>0:
			var smallest := -1
			for i in plan.size():
				if plan[i] and plan[i].id==id and (smallest<0 or plan[i].count<plan[smallest].count):
					smallest=i
			if smallest<0: return "Need more "+NAMES[id].to_lower()
			var take := mini(left,plan[smallest].count)
			left-=take
			plan[smallest].count-=take
			if plan[smallest].count==0: plan[smallest]=null
	if output>=0:
		var dest := plan.find(null)
		for i in plan.size():
			if plan[i] and plan[i].id==output and plan[i].count<DEFAULT_LIMIT:
				dest=i
				break
		if dest<0: return "Inventory full"
		if not plan[dest]: plan[dest]={"id":output,"count":0}
		plan[dest].count+=1
	if commit:
		dismiss()
		slots=plan
		refresh()
	return ""

const GOLD := Color("edc17c")
const CREAM := Color("fff2ce")
var slots:Array = []
var button := Button.new()
var panel := Panel.new()
var grid := Control.new()
var title := Label.new()
var close := Button.new()
var tip := Label.new()
var menu := Panel.new()
var details := Label.new()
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
		if slots[i] and slots[i].id==id and slots[i].count<DEFAULT_LIMIT: return i
	return slots.find(null)

func give(id:int) -> bool:
	var i := destination(id)
	if i<0: return false
	if not slots[i]: slots[i]={"id":id,"count":0}
	slots[i].count+=1
	refresh()
	return true

func move_stack(a:int,b:int):
	if a==b or not slots[a]: return
	if slots[b] and slots[a].id==slots[b].id and slots[b].count<DEFAULT_LIMIT:
		var n := mini(DEFAULT_LIMIT-slots[b].count,slots[a].count)
		slots[b].count+=n
		slots[a].count-=n
		if slots[a].count==0: slots[a]=null
	else:
		var temp=slots[b]
		slots[b]=slots[a]
		slots[a]=temp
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

func _ready():
	layer=8
	slots.resize(CAPACITY)
	for id in STARTER_COUNTS.size(): slots[id]={"id":id,"count":STARTER_COUNTS[id]}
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
	if OS.is_debug_build() and not OS.has_feature("web"): add_test_gear()
	for control in [button,close,split,discard,equip,off_hand]:
		town.style_button(control)
		control.add_theme_font_size_override("font_size",16)
		control.focus_mode=Control.FOCUS_NONE
		control.mouse_filter=Control.MOUSE_FILTER_STOP
	button.text="Inventory"
	button.icon=BAG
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
	panel.add_child(title)
	title.add_theme_font_override("font",town.serif)
	title.add_theme_font_size_override("font_size",18)
	title.add_theme_color_override("font_color",CREAM)
	title.position=Vector2(15,12)
	close.text="×"
	close.size=Vector2(32,30)
	close.pressed.connect(toggle)
	panel.add_child(close)
	panel.add_child(grid)
	grid.position=Vector2(10,47)
	grid.draw.connect(draw_grid)
	grid.gui_input.connect(on_grid)
	grid.mouse_exited.connect(func(): hover=-1; tip.hide(); grid.queue_redraw())
	menu.add_theme_stylebox_override("panel",frame)
	panel.add_child(menu)
	menu.size=Vector2(212,152)
	for child in [details,amount,split,discard,equip,off_hand]: menu.add_child(child)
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
	split.pressed.connect(split_stack)
	discard.pressed.connect(discard_stack)
	discard.add_theme_color_override("font_color",Color("ffad95"))
	menu.hide()
	tip.add_theme_stylebox_override("normal",box("201725","f1c37d"))
	tip.add_theme_color_override("font_color",CREAM)
	tip.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	tip.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	tip.mouse_filter=Control.MOUSE_FILTER_IGNORE
	tip.size=Vector2(240,57)
	tip.add_theme_font_size_override("font_size",14)
	add_child(tip)
	tip.hide()
	get_viewport().size_changed.connect(layout)
	add_child(preload("res://workshop.gd").new())
	add_child(profile)
	get_node("Workshop").shade.visibility_changed.connect(func(): profile.visible=not get_node("Workshop").shade.visible)
	town.visibility_changed.connect(profile.layout)
	layout()
	refresh()

func layout():
	var view := get_viewport().get_visible_rect().size
	var small := view.x<780
	button.add_theme_font_size_override("font_size",12 if small else 16)
	button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER if small else HORIZONTAL_ALIGNMENT_LEFT
	button.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP if small else VERTICAL_ALIGNMENT_CENTER
	button.add_theme_constant_override("icon_max_width",27 if small else 42)
	button.size=Vector2(82,52) if small else Vector2(156,52)
	button.position=view-button.size-Vector2(8 if small else 16,20)
	columns=4 if view.x<550 and view.y>view.x else 8
	var rows:=CAPACITY/columns
	cell=clampi(floori(minf((view.x-40)/columns,(view.y-145)/rows)),30,66)
	grid.size=Vector2(columns,rows)*cell
	panel.size=grid.size+Vector2(20,58)
	panel.position=Vector2(view.x-panel.size.x-10,maxf(2,view.y-panel.size.y-(140 if view.x<540 else 82)))
	close.position=Vector2(panel.size.x-41,8)
	profile.layout()
	dismiss()

func refresh():
	changed.emit()
	title.text="Inventory   %d / %d"%[CAPACITY-slots.count(null),CAPACITY]
	grid.queue_redraw()
	if selected>=0 and (not slots[selected] or slots[selected].count!=snapshot): dismiss()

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
	panel.visible=not panel.visible

func _input(event):
	if menu.visible and (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		if not menu.get_global_rect().has_point(event.position):
			dismiss()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_P and profile.visible:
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
	snapshot=slots[i].count
	mode="actions"
	details.add_theme_font_size_override("font_size",13)
	details.text=describe(slots[i].id)
	amount.hide()
	split.show()
	split.text="Split stack" if slots.has(null) else "No free slot"
	split.disabled=snapshot<2 or not slots.has(null)
	var slot:=profile.slot_for(slots[i].id)
	equip.visible=slot>=0
	equip.disabled=slot>=0 and profile.worn[slot]==slots[i].id
	equip.text="Equipped" if equip.disabled else "Equip"
	off_hand.visible=item_type(slots[i].id)=="One-handed"
	equip.size.x=91 if off_hand.visible else 188
	if off_hand.visible:
		equip.text="Main hand"
		equip.add_theme_font_size_override("font_size",14)
		off_hand.add_theme_font_size_override("font_size",14)
		off_hand.disabled=profile.worn[profile.OFF_HAND]==slots[i].id
	if equip.visible:
		var effect:=profile.bonus(slots[i].id)
		details.text=NAMES[slots[i].id]+"\nTier %d  ·  +%d %s"%[Tiers.tier_of(slots[i].id),effect[1],profile.STATS[effect[0]]]
	var shift:=40 if equip.visible else 0
	menu.size.y=152+shift
	menu.position=((panel.size-menu.size)/2).round()
	menu.position.y=maxf(-panel.position.y,menu.position.y)
	split.position.y=60+shift
	discard.position.y=104+shift
	discard.show()
	discard.text="Discard stack"
	menu.show()

func equip_selected(off:=false):
	if selected<0 or not slots[selected]: return
	var id:int=slots[selected].id
	var slot:=profile.OFF_HAND if off else profile.slot_for(id)
	if slot<0: return
	if not profile.transfer(slot,selected):
		details.text="Free bag space to swap gear"

func split_stack():
	equip.hide()
	off_hand.hide()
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
	var dest := slots.find(null)
	var n := int(amount.value)
	if dest>=0 and n>0 and n<slots[selected].count:
		slots[dest]={"id":slots[selected].id,"count":n}
		slots[selected].count-=n
	dismiss()
	refresh()

func discard_stack():
	equip.hide()
	off_hand.hide()
	if mode!="discard":
		mode="discard"
		menu.size.y=104
		discard.position.y=56
		split.hide()
		details.text="Discard %d ×\n%s?"%[snapshot,NAMES[slots[selected].id]]
		details.add_theme_font_size_override("font_size",14)
		discard.text="Confirm discard"
		return
	slots[selected]=null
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
		if pressed<0 and hover>=0 and slots[hover]:
			tip.text=describe(slots[hover].id)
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
			pressed=hover if hover>=0 and slots[hover] else -1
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
		if slots[i] and not (drag and pressed==i): draw_stack(i,r)
	if drag and pressed>=0:
		draw_stack(pressed,Rect2(cursor-Vector2.ONE*cell/2,Vector2.ONE*cell))

func draw_stack(i:int,r:Rect2):
	grid.draw_texture_rect(item_icon(slots[i].id),r.grow(-3),false)
	var text := str(slots[i].count)
	var font := ThemeDB.fallback_font
	var px := clampi(cell/4,12,17)
	var at := r.end-Vector2(font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+4,4)
	grid.draw_string_outline(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,5,Color("190e20"))
	grid.draw_string(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,CREAM)
