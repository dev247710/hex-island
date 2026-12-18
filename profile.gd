extends Control

const Stars:=preload("res://constellations.gd")
const Tiers:=preload("res://tiers.gd")
const Loadout:=preload("res://loadout.gd")
var move_speed:=240.0
const LABELS:=["Head","Chest","Legs","Main hand","Off-hand","Ring","Necklace","Trinket"]
const HAND:=3
const OFF_HAND:=4
var rolls:=[-1,-1,-1,-1,-1,-1,-1,-1]
var worn:=[-1,-1,-1,-1,-1,-1,-1,-1]
var button:=Button.new()
var modal:=ColorRect.new()
var frame:=Panel.new()
var player_name:=Button.new()
var portrait:=Control.new()
var cards:Array[Button]=[]
const STATS:=["Strength","Agility","Intellect","Wisdom","Stamina","Endurance"]
var totals:=[0,0,0,0,0,0]
const Sheet:=preload("res://profile_stats.gd")
var sheet:Sheet
var tip:=preload("res://item_tooltip.gd").new()
var notice:Label

const EFFECTS:=[
	"Strength improves movement speed and melee damage with swords, axes, maces and polearms.",
	"Agility helps evade and parry, and boosts daggers, bows and crossbows.",
	"Intellect increases damage with wands and staffs.",
	"Wisdom boosts magic damage and reduces enemy special attacks.",
	"Stamina increases health and movement speed in zones.",
	"Endurance increases movement speed and shield block chance."
]
var rank_label:Label

func bonus(id:int) -> Array:
	var offset:=id%Tiers.STRIDE
	var level:=Tiers.tier_of(id)
	var attribute:=0
	if offset<17: attribute=(offset-8)/3
	elif offset in [27,28,33]: attribute=1
	elif offset in [25,26,32]: attribute=2
	elif offset in [18,29,30,31]: attribute=3
	elif offset==21: return [4,1.5]
	return [attribute,level*(2 if bag.item_type(id)=="Two-handed" else 1)]

func effects(id:int,roll:int)->Array:
	if roll<0: return [bonus(id)]
	var pair:Array=Stars.PAIRS[roll%Stars.PAIRS.size()]
	var value:=(Tiers.tier_of(id)+Stars.grade_of(roll))*(2 if bag.item_type(id)=="Two-handed" else 1)
	var result:=[[pair[1],value],[pair[2],value]]
	if id%Tiers.STRIDE==21: result.append([4,1.5])
	return result

func bonus_text(id:int,roll:int=-1)->String:
	var parts:=PackedStringArray()
	for effect in effects(id,roll).slice(0,2):
		parts.append("+%s %s"%[str(effect[1]),STATS[effect[0]]])
	return " · ".join(parts)

func description(id:int,roll:int)->String:
	var rarity:String=Stars.RARITY[Stars.grade_of(roll)] if roll>=0 else "Standard"
	var text:="%s\n%s  ·  Tier %d  ·  %s\n%s"%[Stars.title(bag.NAMES[id],roll),rarity,Tiers.tier_of(id),bag.item_type(id),bonus_text(id,roll)]
	var summary:=Loadout.weapon_summary(id)
	return text if summary.is_empty() else text+"\n"+summary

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
func transfer(index:int,source:int=-1,local:bool=false) -> bool:
	if local and not bag.location.visible: return false
	var storage:Array=bag.stash(bag.location.title) if local else bag.slots
	var plan:=storage.duplicate(true)
	var roll:=-1
	var next:=worn.duplicate()
	var id:=-1
	if source>=0:
		if not plan[source]: return false
		id=plan[source].id
		roll=plan[source].get("roll",-1)
		if id==worn[index] and roll==rolls[index]: return false
		if slot_for(id)!=index and not (index==OFF_HAND and bag.item_type(id)=="One-handed"): return false
		plan[source].count-=1
		if plan[source].count==0: plan[source]=null
	next[index]=id
	if id>=0:
		if index<3:
			for slot in 3:
				if next[slot]>=0 and Loadout.armor_weight(next[slot])!=Loadout.armor_weight(id):
					next[slot]=-1
		if index==HAND and bag.item_type(id)=="Two-handed": next[OFF_HAND]=-1
		if index==OFF_HAND and worn[HAND]>=0 and bag.item_type(worn[HAND])=="Two-handed": next[HAND]=-1
	for i in worn.size():
		if worn[i]<0 or (i!=index and worn[i]==next[i]): continue
		if not bag.put(plan,worn[i],1,rolls[i]): return false
	bag.dismiss()
	storage.assign(plan)
	worn=next
	rolls[index]=roll
	for i in worn.size():
		if worn[i]<0: rolls[i]=-1
	sync_appearance()
	bag.refresh()
	refresh()
	return true

func sync_appearance():
	for i in 3:
		var slot:int=[3,1,0][i]
		var gear:int=worn[i]
		var current:int=traveler.selected(slot)
		var desired:=-1
		if gear>=0: desired=traveler.LEVELS.find(Tiers.tier_of(gear))*3+(gear%Tiers.STRIDE-8)/3
		if desired!=current: traveler.toggle_item(slot,current if desired<0 else desired)
	get_node("../../Board").queue_redraw()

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
	button.icon=bag.shortcut_icon(1)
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
	heading.text="Profile"
	heading.position=Vector2(61,12)
	frame.add_child(close)
	style(close)
	close.text="×"
	close.size=Vector2(38,38)
	close.pressed.connect(toggle)
	preload("res://window_header.gd").install(frame,close,57,bag.shortcut_icon(1))
	frame.add_child(player_name)
	player_name.flat=true
	player_name.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	player_name.add_theme_font_override("font",town.serif)
	player_name.add_theme_color_override("font_color",Color("ffdc98"))
	player_name.pressed.connect(edit_name)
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
	rank_label=caption(frame,14,"ffda94")
	rank_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	sheet=Sheet.new(self)
	modal.visibility_changed.connect(func(): sheet.clear(sheet.selected))
	notice=caption(frame,13,"eac897")
	notice.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	frame.add_child(inventory_button)
	style(inventory_button)
	inventory_button.text="Open inventory"
	inventory_button.pressed.connect(bag.toggle)
	frame.add_child(tip)
	resized.connect(layout)
	bag.panel.visibility_changed.connect(layout)
	layout()
	refresh()

func edit_name():
	if not get_tree().has_meta("identity"): return
	var editor=preload("res://account.tscn").instantiate()
	editor.profile_mode=true
	editor.renaming=not get_tree().get_meta("identity").guest
	editor.process_mode=Node.PROCESS_MODE_ALWAYS
	get_tree().paused=true
	bag.add_child(editor)
	var changed=await editor.profile_closed
	editor.queue_free()
	get_tree().paused=false
	if changed:
		var town=get_node("../../Town")
		town.discovery_path="user://visited_"+str(get_tree().get_meta("player_scope"))+".cfg.secure"
		notice.text="Account updated." if town.save_progress()==OK else "Account updated. Local save failed."
		refresh()

func draw_hero():
	var center:=portrait.size/2
	portrait.draw_circle(center,86,Color("203b46"))
	portrait.draw_arc(center,86,0,TAU,80,Color("977f59"),1.5,true)
	traveler.paint(portrait,center+Vector2(0,47),3.05,false,0,0,Vector2.ONE)

func show_item(i:int):
	var id:int=worn[i]
	tip.populate(bag,id,rolls[i],i)
	var card:=cards[i]
	tip.position=Vector2((374-tip.size.x)/2,card.position.y-tip.size.y-5 if card.position.y>=tip.size.y+64 else card.position.y+card.size.y+5)
	tip.show()

func refresh():
	tip.hide()
	var identity:Dictionary=get_tree().get_meta("identity",{"username":"Traveler","guest":true})
	player_name.text=identity.username
	player_name.tooltip_text="Create an account to keep this name" if identity.guest else "Edit username"
	player_name.add_theme_font_size_override("font_size",19 if player_name.text.length()<=15 else 14)
	if identity.guest: notice.text="Guest · Tap your name to create an account."
	elif notice.text.begins_with("Guest"): notice.text="Tap your name to edit it."
	var level:int=bag.skills.level
	rank_label.text="Level %d   ·   %s / %d XP"%[level,str(bag.skills.level_xp),bag.skills.next_cost]
	totals.fill(1)
	for i in cards.size():
		var b:=cards[i]
		var id:int=worn[i]
		b.disabled=id<0
		b.mouse_default_cursor_shape=Control.CURSOR_ARROW if id<0 else Control.CURSOR_POINTING_HAND
		b.get_child(0).texture=null if id<0 else bag.item_icon(id)
		if id>=0:
			for effect in effects(id,rolls[i]):
				totals[effect[0]]+=effect[1]
	if worn[OFF_HAND]%Tiers.STRIDE==21:
		var converted:float=totals[0]*0.25
		totals[0]-=converted
		totals[4]+=converted
	move_speed=Loadout.movement(totals,worn)
	sheet.refresh(self)
	portrait.queue_redraw()
	bag.status_hud.queue_redraw()

func toggle():
	if modal.visible:
		modal.hide()
	else:
		if bag.panel.visible: bag.toggle()
		notice.text="Tap a stat for details or an item to unequip."
		modal.show()
		refresh()

func layout():
	if cards.size()!=8: return
	bag.layout_shortcut(button,1)
	button.visible=not bag.panel.visible
	var narrow:=size.x<600 and size.y>size.x
	var design:=Vector2(376,820) if narrow else Vector2(760,706)
	var scale_factor:=minf(1.18,minf((size.x-12)/design.x,(size.y-12)/design.y))
	frame.size=design
	frame.scale=Vector2.ONE*scale_factor
	frame.position=((size-design*scale_factor)/2).round()
	close.position=Vector2(design.x-52,9)
	portrait.size=Vector2(180,180)
	var side:=53 if narrow else 61
	var gear_width:=376 if narrow else 374
	var gap:=side+9
	player_name.position=Vector2(gear_width/2-102,68)
	player_name.size=Vector2(204,32)
	portrait.scale=Vector2.ONE*(0.94 if narrow else 1.07)
	portrait.position=Vector2(gear_width/2,66+gap*2+10)-portrait.size*portrait.scale/2
	for i in cards.size():
		var b:=cards[i]
		b.size=Vector2.ONE*side
		b.position=Vector2(18 if i<4 else gear_width-side-18,66+(i%4)*gap)
		var icon=b.get_child(0)
		icon.position=Vector2(5,5)
		icon.size=b.size-Vector2(10,10)
	rank_label.position=Vector2(0,310 if narrow else 350)
	rank_label.size=Vector2(gear_width,24)
	sheet.layout(narrow)
	notice.size=Vector2(design.x,24)
	notice.position=Vector2(0,design.y-89)
	inventory_button.size=Vector2(192,42)
	inventory_button.position=Vector2(design.x/2-96,design.y-59)

