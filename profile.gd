extends Control

const Tiers:=preload("res://tiers.gd")
const LABELS:=["Head","Chest","Legs","Main hand","Off-hand","Ring","Necklace","Trinket"]
const HAND:=3
const OFF_HAND:=4
var worn:=[-1,-1,-1,-1,-1,-1,-1,-1]
var button:=Button.new()
var modal:=ColorRect.new()
var frame:=Panel.new()
var portrait:=Control.new()
var cards:Array[Button]=[]
const STATS:=["Strength","Agility","Intellect","Wisdom","Stamina"]
var totals:=[0,0,0,0,0]
var stat_labels:Array[Label]=[]
var tip:Label
var notice:Label

# Preview bonuses only. Combat remains independent of equipment.
func bonus(id:int) -> Array:
	var offset:=id%Tiers.STRIDE
	var level:=Tiers.tier_of(id)
	var attribute:=0
	if offset<17: attribute=(offset-8)/3
	elif offset in [27,28]: attribute=1
	elif offset in [25,26,32]: attribute=2
	elif offset in [18,29,30,31]: attribute=3
	elif offset==21: attribute=4
	return [attribute,level*(2 if bag.item_type(id)=="Two-handed" else 1)]

var heading:Label
var close:=Button.new()
var inventory_button:=Button.new()
@onready var bag=get_parent()
@onready var traveler=get_node("../../Board").traveler

func slot_for(id:int) -> int:
	var offset:=id%Tiers.STRIDE
	if offset<8: return -1
	if offset<17: return (offset-8)%3
	match offset:
		21,31,32: return OFF_HAND
		18: return 5
		29: return 6
		30: return 7
	return HAND

# Commit both hands and the bag together. A failed swap leaves everything intact.
func transfer(index:int,source:int=-1) -> bool:
	var plan:Array=bag.slots.duplicate(true)
	var next:=worn.duplicate()
	var id:=-1
	if source>=0:
		if not plan[source]: return false
		id=plan[source].id
		if id==worn[index]: return false
		if slot_for(id)!=index and not (index==OFF_HAND and bag.item_type(id)=="One-handed"): return false
		plan[source].count-=1
		if plan[source].count==0: plan[source]=null
	next[index]=id
	if id>=0:
		if index==HAND and bag.item_type(id)=="Two-handed": next[OFF_HAND]=-1
		if index==OFF_HAND and worn[HAND]>=0 and bag.item_type(worn[HAND])=="Two-handed": next[HAND]=-1
	for i in worn.size():
		if worn[i]==next[i] or worn[i]<0: continue
		var dest:=plan.find(null)
		for j in plan.size():
			if plan[j] and plan[j].id==worn[i] and plan[j].count<bag.DEFAULT_LIMIT:
				dest=j
				break
		if dest<0: return false
		if plan[dest]==null: plan[dest]={"id":worn[i],"count":0}
		plan[dest].count+=1
	bag.dismiss()
	bag.slots=plan
	worn=next
	for i in 3:
		var slot:int=[3,1,0][i]
		var gear:int=worn[i]
		var current:int=traveler.selected(slot)
		var desired:=-1
		if gear>=0: desired=traveler.LEVELS.find(Tiers.tier_of(gear))*3+(gear%Tiers.STRIDE-8)/3
		if desired!=current: traveler.toggle_item(slot,current if desired<0 else desired)
	get_node("../../Board").queue_redraw()
	bag.refresh()
	refresh()
	return true

func remove_item(i:int):
	if worn[i]<0: return
	var item:String=bag.NAMES[worn[i]]
	notice.text=item+" returned to bag" if transfer(i) else "Bag full · Free a slot to remove this item"

func caption(parent:Control,px:int,ink:String) -> Label:
	var label:=Label.new()
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",Color(ink))
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func style(b:Button):
	b.focus_mode=Control.FOCUS_NONE
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for state in ["normal","disabled","hover","pressed"]:
		b.add_theme_stylebox_override(state,bag.box("304e59" if state in ["pressed","hover"] else "1e333f","ceaa65" if state=="hover" else "38505a"))

func _ready():
	name="Profile"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var town=get_node("../../Town")
	town.style_button(button)
	button.focus_mode=Control.FOCUS_NONE
	button.text="Profile"
	button.icon=bag.item_icon(8)
	button.expand_icon=true
	button.pressed.connect(toggle)
	add_child(button)
	add_child(modal)
	modal.color=Color("081323ad")
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.hide()
	modal.add_child(frame)
	var bg=bag.box("13212c","bd995d")
	bg.set_corner_radius_all(16)
	frame.add_theme_stylebox_override("panel",bg)
	heading=caption(frame,25,"fff1d2")
	heading.add_theme_font_override("font",town.serif)
	heading.text="Player profile"
	heading.position=Vector2(19,14)
	frame.add_child(close)
	style(close)
	close.text="×"
	close.size=Vector2(38,38)
	close.pressed.connect(toggle)
	frame.add_child(portrait)
	portrait.draw.connect(draw_hero)
	for i in LABELS.size():
		var card:=Button.new()
		style(card)
		card.pressed.connect(remove_item.bind(i))
		frame.add_child(card)
		cards.append(card)
		var icon:=TextureRect.new()
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
		card.add_child(icon)
		card.mouse_entered.connect(show_item.bind(i))
		card.mouse_exited.connect(func(): tip.hide())
	for stat in STATS:
		var value:=caption(frame,14,"f1cc89")
		value.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		value.add_theme_stylebox_override("normal",bag.box("1e333f","38505a"))
		stat_labels.append(value)
	notice=caption(frame,13,"eac897")
	notice.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	frame.add_child(inventory_button)
	style(inventory_button)
	inventory_button.text="Open inventory"
	inventory_button.pressed.connect(bag.toggle)
	tip=caption(frame,14,"ffe7b4")
	tip.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	tip.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	tip.add_theme_stylebox_override("normal",bag.box("0c1823","efbd73"))
	tip.hide()
	resized.connect(layout)
	bag.panel.visibility_changed.connect(layout)
	layout()
	refresh()

func draw_hero():
	var center:=portrait.size/2
	portrait.draw_circle(center,86,Color("203b46"))
	portrait.draw_arc(center,86,0,TAU,80,Color("977f59"),1.5,true)
	traveler.paint(portrait,center+Vector2(0,47),3.05,false,0,0,Vector2.ONE)

func show_item(i:int):
	var id:int=worn[i]
	tip.text=LABELS[i]
	if id>=0:
		var effect:=bonus(id)
		tip.text=bag.NAMES[id]+"\n"+LABELS[i]+"  ·  Tier %d\n+%d %s"%[Tiers.tier_of(id),effect[1],STATS[effect[0]]]
	elif i==OFF_HAND and worn[HAND]>=0 and bag.item_type(worn[HAND])=="Two-handed":
		tip.text="Both hands in use"
	tip.size=Vector2(204,80 if id>=0 else 36)
	var card:=cards[i]
	tip.position=Vector2((frame.size.x-tip.size.x)/2,card.position.y+(card.size.y-tip.size.y)/2)
	tip.show()

func refresh():
	tip.hide()
	totals.fill(0)
	for i in cards.size():
		var b:=cards[i]
		var id:int=worn[i]
		b.disabled=id<0
		b.mouse_default_cursor_shape=Control.CURSOR_ARROW if id<0 else Control.CURSOR_POINTING_HAND
		b.get_child(0).texture=null if id<0 else bag.item_icon(id)
		if id>=0:
			var effect:=bonus(id)
			totals[effect[0]]+=effect[1]
	for i in STATS.size():
		stat_labels[i].text="%s\n+%d"%[STATS[i],totals[i]]
	portrait.queue_redraw()

func toggle():
	if modal.visible:
		modal.hide()
	else:
		if bag.panel.visible: bag.toggle()
		notice.text="Select an equipped item to return it to your bag."
		modal.show()
		refresh()

func layout():
	if cards.size()!=8: return
	var small:=size.x<780
	button.add_theme_font_size_override("font_size",12 if small else 16)
	button.add_theme_constant_override("icon_max_width",25 if small else 40)
	button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER if small else HORIZONTAL_ALIGNMENT_LEFT
	button.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP if small else VERTICAL_ALIGNMENT_CENTER
	button.size=bag.button.size
	button.position=bag.button.position-Vector2(0,60)
	if not get_node("../../Town").visible:
		if size.x<540: button.position=Vector2(7,size.y-72)
		elif size.x>=970: button.position=bag.button.position-Vector2(button.size.x+8,0)
	button.visible=not bag.panel.visible
	var narrow:=size.x<600 and size.y>size.x
	var design:=Vector2(376,528) if narrow else Vector2(532,580)
	var scale_factor:=minf(1.18,minf((size.x-12)/design.x,(size.y-12)/design.y))
	frame.size=design
	frame.scale=Vector2.ONE*scale_factor
	frame.position=((size-design*scale_factor)/2).round()
	close.position=Vector2(design.x-52,12)
	portrait.size=Vector2(180,180)
	var side:=66 if narrow else 78
	var gap:=side+9
	portrait.scale=Vector2.ONE*(1.0 if narrow else 1.38)
	portrait.position=Vector2(design.x/2,66+gap*2-4)-portrait.size*portrait.scale/2
	for i in cards.size():
		var b:=cards[i]
		b.size=Vector2.ONE*side
		b.position=Vector2(16 if i<4 else design.x-side-16,66+(i%4)*gap)
		var icon=b.get_child(0)
		icon.position=Vector2(5,5)
		icon.size=b.size-Vector2(10,10)
	var step:float=(design.x-24)/5
	for i in stat_labels.size():
		stat_labels[i].position=Vector2(14+i*step,design.y-150)
		stat_labels[i].size=Vector2(step-4,51)
		stat_labels[i].vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		stat_labels[i].add_theme_font_size_override("font_size",12 if narrow else 15)
	notice.size=Vector2(design.x,24)
	notice.position=Vector2(0,design.y-89)
	inventory_button.size=Vector2(192,42)
	inventory_button.position=Vector2(design.x/2-96,design.y-59)

