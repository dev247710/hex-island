extends Control

# Output IDs follow the shared inventory catalog. Costs are per finished item.
const Tiers := preload("res://tiers.gd")
var tier:=1
var tier_label:=Label.new()
var arrows: Array[Button]=[]
var RECIPES := {}
var GROUPS := [[4,5,6,7],[8,9,10,11,12,13,14,15,16],[17],[18]]
const CATEGORIES := ["Refine","Armor","Weapons","Accessories"]
@onready var bag = get_parent()
@onready var town = bag.get_node("../Town")
var entry:Button
var tracker:=Button.new()
var tracker_name:=Label.new()
var tracker_time:=Label.new()
var tracker_bar:=ProgressBar.new()
var tracker_icons:Array[TextureRect]=[]
var tracker_count:=Label.new()
var tabs := []
var choices := []
var shade := ColorRect.new()
var panel := Panel.new()
var heading := Label.new()
var preview := TextureRect.new()
var product := Label.new()
var weapon_stats:=Label.new()
var grade := Label.new()
var status := Label.new()
var make:Button
var quantity:=SpinBox.new()
var all_button:Button
var ingredients := []
var group := 0
var output := 4
var narrow := false
const CRAFT_SECONDS := 15.0
const REFINE_SECONDS := 1.0
const RAW_PER_MATERIAL := 3
class TownQueue:
	var jobs:Array[Dictionary]=[]
	var refunds:Array[Dictionary]=[]
	var elapsed:=0.0
	var waiting:=false

var queues:Dictionary={}
var local_queue:TownQueue:
	get:
		if not queues.has(town.title): queues[town.title]=TownQueue.new()
		return queues[town.title]
var jobs:Array[Dictionary]:
	get: return local_queue.jobs
var elapsed:float:
	get: return local_queue.elapsed
var waiting:bool:
	get: return local_queue.waiting
var queue_button:Button
var progress := ProgressBar.new()
var queue_view := Panel.new()
var scroll := ScrollContainer.new()
var rows := VBoxContainer.new()
var active_label:Label
var bag_changed := false

func add_button(parent:Control,caption:String,callback:Callable) -> Button:
	var b := Button.new()
	town.style_button(b)
	b.text=caption
	b.expand_icon=true
	b.add_theme_font_size_override("font_size",16)
	b.focus_mode=Control.FOCUS_NONE
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func add_label(label:Label,px:int):
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",bag.CREAM)
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)

# Save jobs alongside inventory so a reload cannot lose or double-charge paid materials.
func queue_snapshot()->Dictionary:
	var snapshot:={}
	for place in queues:
		var q:TownQueue=queues[place]
		if q.jobs.is_empty() and q.refunds.is_empty(): continue
		snapshot[place]={"jobs":q.jobs.duplicate(true),"refunds":q.refunds.duplicate(true),"elapsed":q.elapsed,"waiting":q.waiting}
	return snapshot

func restore_queues():
	var snapshot:Dictionary=town.discoveries.get_value("player","equipment",{}).get("queues",{})
	for place in snapshot:
		var data:Dictionary=snapshot[place]
		var q:=TownQueue.new()
		q.jobs.assign(data.jobs.duplicate(true))
		q.refunds.assign(data.refunds.duplicate(true))
		q.elapsed=data.elapsed
		q.waiting=data.waiting
		queues[place]=q

func _ready():
	name="Workshop"
	restore_queues()
	for level in range(1,14):
		var base:=Tiers.base(level)
		for col in Tiers.GEAR.size():
			var cost:={}
			for mat in Tiers.COSTS[col]: cost[base+mat]=Tiers.COSTS[col][mat]
			RECIPES[base+Tiers.OFFSETS[col]]=cost
		for i in 4: RECIPES[base+4+i]={base+i:RAW_PER_MATERIAL}
		for piece in 9:
			var mat:int=base+[5,7,6][piece/3]
			RECIPES[base+8+piece]={mat:[2,4,3][piece%3]}
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	entry=add_button(self,"Craft",open.bind(1))
	entry.icon=bag.shortcut_icon(3)
	setup_tracker()
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color=Color("140e1c88")
	shade.hide()
	shade.add_child(panel)
	add_label(heading,23)
	heading.add_theme_font_override("font",town.serif)
	var close:=add_button(panel,"×",shade.hide)
	close.name="Close"
	close.size=Vector2(34,34)
	for i in 4:
		var tab:=add_button(panel,CATEGORIES[i],choose_group.bind(i))
		tab.toggle_mode=true
		tabs.append(tab)
	add_label(tier_label,14)
	tier_label.add_theme_color_override("font_color",bag.GOLD)
	for step in [-1,1]:
		arrows.append(add_button(panel,"‹" if step<0 else "›",change_tier.bind(step)))
	for i in 12:
		var b:=add_button(panel,"",choose.bind(i))
		b.toggle_mode=true
		choices.append(b)
	preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	panel.add_child(preview)
	add_label(product,18)
	product.add_theme_font_override("font",town.serif)
	add_label(grade,14)
	add_label(weapon_stats,13)
	weapon_stats.add_theme_color_override("font_color",bag.GOLD)
	grade.add_theme_color_override("font_color",bag.GOLD)
	for i in 2:
		var icon:=TextureRect.new()
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon.size=Vector2(30,30)
		panel.add_child(icon)
		var label:=Label.new()
		add_label(label,13)
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		var count:=Label.new()
		add_label(count,15)
		count.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		ingredients.append([icon,label,count])
	add_label(status,14)
	make=add_button(panel,"Craft",produce)
	quantity.min_value=1
	quantity.step=1
	quantity.prefix="Qty"
	quantity.size=Vector2(118,32)
	quantity.get_line_edit().add_theme_stylebox_override("normal",bag.normal)
	quantity.get_line_edit().add_theme_color_override("font_color",bag.CREAM)
	quantity.value_changed.connect(update_amount)
	panel.add_child(quantity)
	all_button=add_button(panel,"All",select_all)
	all_button.size=Vector2(69,32)
	queue_button=add_button(panel,"Craft queue",toggle_queue)
	queue_button.clip_text=true
	panel.add_child(progress)
	progress.show_percentage=false
	progress.max_value=CRAFT_SECONDS
	progress.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.add_child(queue_view)
	queue_view.add_theme_stylebox_override("panel",bag.box("302239","302239"))
	queue_view.hide()
	queue_view.add_child(scroll)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(rows)
	rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation",8)
	decorate()
	preload("res://window_header.gd").install(panel,panel.get_node("Close"),62)
	panel.move_child(queue_view,-1)
	bag.changed.connect(func(): bag_changed=true)
	town.visibility_changed.connect(sync)
	bag.panel.visibility_changed.connect(sync)
	resized.connect(layout)
	sync()
	layout()

func setup_tracker():
	add_child(tracker)
	tracker.hide()
	tracker.focus_mode=Control.FOCUS_NONE
	tracker.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed"]:
		tracker.add_theme_stylebox_override(state,bag.box("13212c" if state=="normal" else "213945","deb673"))
	tracker.pressed.connect(func():
		open(1)
		toggle_queue())
	for i in 5:
		var icon:=TextureRect.new()
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tracker.add_child(icon)
		tracker_icons.append(icon)
		if i==0: place(icon,11,11,48,48)
		else: place(icon,72+(i-1)*43,74,36,36)
	for label in [tracker_name,tracker_time,tracker_count]:
		tracker.add_child(label)
		label.add_theme_color_override("font_color",bag.GOLD)
		label.add_theme_font_size_override("font_size",13)
	tracker_name.add_theme_font_size_override("font_size",16)
	tracker_name.add_theme_color_override("font_color",bag.CREAM)
	tracker_name.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	place(tracker_name,70,8,220,24)
	place(tracker_time,70,31,222,20)
	place(tracker_count,13,79,54,24)
	tracker.add_child(tracker_bar)
	tracker_bar.show_percentage=false
	tracker_bar.add_theme_stylebox_override("background",bag.box("08131b","08131b"))
	tracker_bar.add_theme_stylebox_override("fill",bag.box("62c9b1","62c9b1"))
	place(tracker_bar,70,55,214,6)
	for child in tracker.get_children(): child.mouse_filter=Control.MOUSE_FILTER_IGNORE

func update_tracker():
	tracker.visible=not jobs.is_empty() and not shade.visible
	if not tracker.visible: return
	var duration:=job_seconds()
	tracker_name.text=job_name(jobs[0])
	var verb:="Refining" if duration==REFINE_SECONDS else "Crafting"
	tracker_time.text=jobs[0].place+" stash full" if waiting else "%s   ·   %.1f s"%[verb,duration-elapsed]
	tracker_bar.value=100*elapsed/duration
	tracker_count.visible=jobs.size()>1
	tracker_count.text="Next" if jobs.size()<=5 else "+%d"%(jobs.size()-5)
	for i in tracker_icons.size():
		tracker_icons[i].visible=i<jobs.size()
		if i<jobs.size(): tracker_icons[i].texture=bag.item_icon(jobs[i].id)
	tracker.size=Vector2(298,118 if jobs.size()>1 else 74)
	var span:=size.x-entry.size.x-24
	tracker.scale=Vector2.ONE*minf(1,(span-12)/298)
	tracker.position=Vector2(minf(size.x/2,span-tracker.size.x*tracker.scale.x/2),size.y*0.52)-tracker.size*tracker.scale/2

func sync():
	visible=town.visible and not bag.panel.visible
	if not visible: shade.hide()
	else: update_tracker()

func _input(event):
	if visible and shade.visible and event.is_action_pressed("ui_cancel"):
		shade.hide()
		get_viewport().set_input_as_handled()

func open(index:int):
	heading.text="Workshop"
	location.text=town.title.to_upper()
	queue_view.hide()
	shade.show()
	choose_group(index)

func change_tier(step:int):
	var selected:int=GROUPS[group].find(output)
	tier=wrapi(tier-1+step,0,13)+1
	choose_group(group)
	choose(selected)

func choose_group(index:int):
	group=index
	var base:=Tiers.base(tier)
	GROUPS[0]=range(base+4,base+8)
	GROUPS[1]=range(base+8,base+17)
	GROUPS[2]=[]
	GROUPS[3]=[]
	for col in Tiers.GEAR.size():
		if col in [0,1,2,4,5,6,7,8,9,10,16,17]: GROUPS[2].append(base+Tiers.OFFSETS[col])
	for col in [11,12,13,3,15,14]: GROUPS[3].append(base+Tiers.OFFSETS[col])
	tier_label.text="Tier %d  ·  %s"%[tier,Tiers.AREAS[tier-1]]
	for i in tabs.size(): tabs[i].set_pressed_no_signal(i==group)
	for i in choices.size():
		var b:Button=choices[i]
		b.visible=i<GROUPS[group].size()
		if b.visible:
			var id:int=GROUPS[group][i]
			b.icon=bag.item_icon(id)
			b.tooltip_text=bag.NAMES[id]
	choose(0)
	layout()

func choose(index:int):
	output=GROUPS[group][index]
	quantity.value=1
	for i in choices.size(): choices[i].set_pressed_no_signal(i==index)
	preview.texture=bag.item_icon(output)
	product.text=bag.NAMES[output]
	make.text="Refine" if group==0 else "Craft"
	refresh()

var refunds:Array[Dictionary]:
	get: return local_queue.refunds

func select_all():
	quantity.value=quantity.max_value

func batch_limit() -> int:
	var limit:=2147483647
	for id in RECIPES[output]:
		var stock:int=bag.stock(id,town.title)
		# Queued refining can supply later crafts. Recheck each unit when it starts.
		if group!=0:
			for job in jobs:
				if job.place==town.title and job.id==id: stock+=job.remaining
		limit=mini(limit,floori(float(stock)/RECIPES[output][id]))
	return limit

func update_amount(value:float):
	var recipe:Dictionary=RECIPES[output]
	var verb:="Refine" if group==0 else ("Craft" if jobs.is_empty() else "Queue")
	var duration:=REFINE_SECONDS if group==0 else CRAFT_SECONDS
	make.text="%s %d  ·  %ds"%[verb,int(value),int(value*duration)]
	for i in recipe.size():
		var id:int=recipe.keys()[i]
		var needed:int=recipe[id]*int(value)
		var label:Label=ingredients[i][1]
		label.text=bag.NAMES[id]
		label=ingredients[i][2]
		label.text="%d / %d"%[bag.stock(id,town.title),needed]
		label.add_theme_color_override("font_color",Color("bde9a8") if bag.stock(id,town.title)>=needed else Color("ffb39f"))

func problem() -> String:
	if group==0: return bag.exchange(town.title,RECIPES[output])
	if not jobs.is_empty(): return ""
	return bag.exchange(town.title,RECIPES[output])

func refresh():
	var kind:String=bag.item_type(output)
	if group==1: kind=["Heavy","Medium","Light"][(output-Tiers.base(tier)-8)/3]+" Armor"
	grade.text="Tier %d  ·  %s  ·  Owned %d"%[Tiers.tier_of(output),kind,bag.stock(output,town.title)]
	weapon_stats.text=bag.profile.Loadout.weapon_summary(output)
	preview.tooltip_text=""
	if group>0:
		preview.tooltip_text="Rolls a constellation with two attributes and a random rarity."
	var recipe:Dictionary=RECIPES[output]
	for i in ingredients.size():
		var icon:TextureRect=ingredients[i][0]
		var label:Label=ingredients[i][1]
		icon.visible=i<recipe.size()
		label.visible=icon.visible
		ingredients[i][2].visible=icon.visible
		if not icon.visible: continue
		var id:int=recipe.keys()[i]
		icon.texture=bag.item_icon(id)
	status.text=problem()
	var limit:=batch_limit()
	quantity.max_value=maxi(1,limit)
	quantity.editable=limit>0
	all_button.disabled=limit==0
	update_amount(quantity.value)
	update_timer()
	make.disabled=not problem().is_empty()
	status.add_theme_color_override("font_color",Color("ffb39f"))

func produce():
	if not visible or not shade.visible: return
	if queue_view.visible or not problem().is_empty(): return
	if quantity.get_line_edit().has_focus(): quantity.apply()
	var count:=int(quantity.value)
	quantity.value=1
	jobs.append({"place":town.title,"id":output,"remaining":count})
	if jobs.size()==1: start_next()
	else:
		bag.save_inventory()
		refresh()

func job_seconds(q:TownQueue=local_queue) -> float:
	if not q.jobs.is_empty() and bag.item_type(q.jobs[0].id)=="Material": return REFINE_SECONDS
	return CRAFT_SECONDS

func toggle_queue():
	queue_view.visible=not queue_view.visible
	heading.text="Craft queue" if queue_view.visible else "Workshop"
	if queue_view.visible:
		scroll.scroll_vertical=0
		rebuild_queue()
	else: refresh()

func return_materials(q:TownQueue=local_queue):
	for i in range(q.refunds.size()-1,-1,-1):
		var part:=q.refunds[i]
		if bag.put(bag.slots if part.source=="" else bag.stash(part.source),part.id,part.count):
			q.refunds.remove_at(i)
			bag.refresh()

func start_next(q:TownQueue=local_queue):
	q.elapsed=0.0
	q.waiting=false
	var skipped:=0
	while not q.jobs.is_empty():
		var id:int=q.jobs[0].id
		# Waiting jobs have no claim on inventory. Charge only the next valid recipe.
		var cost:Dictionary=RECIPES[id]
		if bag.exchange(q.jobs[0].place,cost,q.jobs[0]).is_empty():
			break
		q.jobs.pop_front()
		skipped+=1
	if q!=local_queue: return
	if queue_view.visible: rebuild_queue()
	refresh()
	if skipped>0: status.text="Skipped %d · Missing materials"%skipped

func cancel_job(job:Dictionary):
	for i in jobs.size():
		if not is_same(jobs[i],job): continue
		jobs.remove_at(i)
		if i==0:
			refunds.append_array(job.paid)
			return_materials()
			start_next()
		else:
			rebuild_queue()
			refresh()
		bag.save_inventory()
		return

func job_name(job:Dictionary) -> String:
	var count:int=job.get("remaining",1)
	return (job.place+" · " if job.place!=town.title else "")+bag.NAMES[job.id]+(" ×%d"%count if count>1 else "")

func rebuild_queue():
	active_label=null
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	for i in jobs.size():
		var job:=jobs[i]
		var line:=HBoxContainer.new()
		var container:=PanelContainer.new()
		var row_style=bag.box("213945" if i==0 else "192c38","a88856" if i==0 else "324653")
		row_style.set_content_margin_all(9)
		container.add_theme_stylebox_override("panel",row_style)
		rows.add_child(container)
		container.add_child(line)
		line.add_theme_constant_override("separation",10)
		var icon:=TextureRect.new()
		icon.texture=bag.item_icon(job.id)
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon.custom_minimum_size=Vector2(46,46)
		line.add_child(icon)
		var label:=Label.new()
		label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		label.add_theme_font_size_override("font_size",14)
		label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		line.add_child(label)
		label.text="%s\nWaiting  ·  %d"%[job_name(job),i]
		if i==0:
			active_label=label
			label.add_theme_color_override("font_color",bag.GOLD)
		var cancel:=add_button(line,"Cancel",cancel_job.bind(job))
		skin(cancel,"452f36","815352","70404a","ffd3bd")
		cancel.custom_minimum_size=Vector2(88,44)
	if jobs.is_empty():
		var empty:=Label.new()
		empty.text="No jobs queued" if refunds.is_empty() else "Free space in the original bag or stash for refunds"
		empty.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		rows.add_child(empty)
	update_timer()

func update_timer():
	progress.max_value=job_seconds()
	var text:="Craft queue  ·  Empty" if refunds.is_empty() else "Refund pending"
	if not jobs.is_empty():
		var current:=job_name(jobs[0])
		var time_left:String=jobs[0].place+" stash full" if waiting else "%.1fs"%(job_seconds()-elapsed)
		text="Queue (%d)   ·   %s   ·   %s"%[jobs.size(),current,time_left]
		if is_instance_valid(active_label): active_label.text=current+"\n"+(jobs[0].place+" stash full" if waiting else "In progress  ·  "+time_left)
	queue_button.text="‹   Back to recipes" if queue_view.visible else text+"     ›"
	progress.value=elapsed

func _process(delta:float):
	var changed:=bag_changed
	bag_changed=false
	if changed and visible and shade.visible: refresh()
	for q in queues.values():
		if not q.jobs.is_empty() or not q.refunds.is_empty():
			advance(q,delta,changed)
	if visible:
		update_tracker()
		if shade.visible: update_timer()

func advance(q:TownQueue,delta:float,changed:bool):
	var busy:bool=bag.drag or bag.menu.visible
	if changed and not q.refunds.is_empty():
		if busy: bag_changed=true
		else:
			return_materials(q)
			if q==local_queue and queue_view.visible: rebuild_queue()
	if q.jobs.is_empty() or (q.waiting and not changed): return
	var duration:=job_seconds(q)
	q.elapsed=minf(duration,q.elapsed+delta)
	if q.elapsed<duration: return
	if busy:
		bag_changed=true
		return
	var job:=q.jobs[0]
	var id:int=job.id
	if id%Tiers.STRIDE>=8 and not job.has("roll"): job.roll=bag.profile.Stars.generate()
	q.waiting=not bag.put(bag.stash(job.place),id,1,job.get("roll",-1))
	if q.waiting:
		bag.save_inventory()
		return
	var crafted_name:=str(bag.profile.Stars.title(bag.NAMES[id],job.get("roll",-1)))
	job.erase("roll")
	job.remaining-=1
	if job.remaining==0: q.jobs.pop_front()
	start_next(q)
	bag.refresh()
	bag.skills.crafted(id)
	bag.quests.record_workshop_output(id)
	if q==local_queue and not status.text.begins_with("Skipped"):
		status.text="+1 %s → %s stash"%[crafted_name,job.place]
		status.add_theme_color_override("font_color",Color("bde9a8"))

func layout():
	if not entry or not make: return
	bag.layout_shortcut(entry,3)
	narrow=size.x<615 and size.y>=480
	var design:=Vector2(380,740) if narrow else Vector2(802,608)
	var factor:=minf(1.16,minf((size.x-14)/design.x,(size.y-14)/design.y))
	panel.size=design
	panel.scale=Vector2.ONE*factor
	panel.position=((size-design*factor)/2).round()
	var width:=design.x
	var edge:=14 if narrow else 24
	var bottom:=design.y-64
	place(panel.get_node("Close"),width-edge-38,12,38,38)
	place(emblem,edge,10,48,48)
	place(heading,edge+58,7,width-132,33)
	place(location,edge+59,38,width-132,19)
	var step:float=(width-edge*2)/4
	for i in tabs.size():
		tabs[i].add_theme_font_size_override("font_size",13 if narrow else 16)
		place(tabs[i],edge+i*step,69,step,41)
	var x:=190 if narrow else 205
	var span:=348 if narrow else 360
	place(tier_label,x-127,119,254,36)
	for i in 2:
		place(arrows[i],x-span/2+i*(span-38),119,38,36)
	var columns:int=[2,3,4,3][group]
	var row_count:int=[2,3,3,2][group]
	var cell:int=([101,70,71,108] if narrow else [145,117,91,117])[group]
	var start_y:float=(265 if narrow else 347)-row_count*cell*0.5
	for i in choices.size():
		var b:Button=choices[i]
		b.add_theme_constant_override("icon_max_width",cell-24)
		var row_width:=columns
		var row:=i/columns
		var col:=i%columns
		place(b,x-row_width*cell*0.5+col*cell+4,start_y+row*cell+4,cell-8,cell-8)
	var left:=14 if narrow else 407
	var w:=width-edge-left
	var top:=378 if narrow else 124
	place(card,left,top,w,bottom-top-10)
	var side:=72 if narrow else 122
	var cx:=left+w/2
	place(preview,left+14 if narrow else cx-side/2,top+8 if narrow else top+15,side,side)
	product.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT if narrow else HORIZONTAL_ALIGNMENT_CENTER
	grade.horizontal_alignment=product.horizontal_alignment
	weapon_stats.horizontal_alignment=product.horizontal_alignment
	product.add_theme_font_size_override("font_size",18 if narrow else 23)
	place(product,left+98 if narrow else left,top+6 if narrow else top+132,w-101 if narrow else w,30)
	place(grade,product.position.x,product.position.y+31,product.size.x,21)
	place(weapon_stats,grade.position.x,grade.position.y+20,grade.size.x,19)
	var line:=top+87 if narrow else top+207
	place(required,left+18,line,w-36,19)
	place(stock,left+18,line,w-36,19)
	for i in 2:
		place(ingredients[i][0],left+18,line+23+i*33,30,30)
		place(ingredients[i][1],left+58,line+22+i*33,w-160,32)
		place(ingredients[i][2],left+w-115,line+22+i*33,96,32)
	var at:=bottom-(91 if narrow else 104)
	place(quantity,left+16,at,102,42)
	place(all_button,left+125,at,54,42)
	place(make,left+188,at,w-204,42)
	place(status,left+6,at+49,w-12,28)
	place(queue_button,edge,bottom,width-edge*2,42)
	queue_button.add_theme_font_size_override("font_size",13 if narrow else 15)
	place(progress,edge+4,bottom+46,width-edge*2-8,5)
	place(queue_view,10,64,width-20,bottom-69)
	place(scroll,12,10,queue_view.size.x-24,queue_view.size.y-20)
	card.queue_redraw()

func place(c:Control,x:float,y:float,w:float,h:float):
	c.position=Vector2(x,y)
	c.size=Vector2(w,h)

var emblem:=TextureRect.new()
var location:=Label.new()
var card:=Panel.new()
var required:=Label.new()
var stock:=Label.new()

func skin(b:Button,fill:String,edge:String,hover:String,ink:String):
	b.remove_theme_font_override("font")
	for state in ["normal","hover","pressed","hover_pressed","disabled"]:
		var bg:String=fill if state=="normal" else hover
		if state=="disabled": bg="30434a"
		b.add_theme_stylebox_override(state,bag.box(bg,edge if state!="disabled" else "42535a"))
		b.add_theme_color_override("font_"+state+"_color",Color("a6b6ba" if state=="disabled" else ink))
	b.add_theme_color_override("font_color",Color(ink))

func decorate():
	shade.color=Color("081323a6")
	var frame=bag.box("13212c","957c53")
	frame.set_corner_radius_all(18)
	frame.shadow_size=22
	frame.shadow_color=Color("060a14ad")
	panel.add_theme_stylebox_override("panel",frame)
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	heading.text="Workshop"
	add_label(location,13)
	location.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	location.add_theme_color_override("font_color",Color("e8bb79"))
	emblem.texture=bag.workshop_icon(1)
	emblem.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	panel.add_child(emblem)
	panel.add_child(card)
	panel.move_child(card,0)
	card.mouse_filter=Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel",bag.box("1c303d","314955"))
	card.draw.connect(draw_crest)
	for caption in [required,stock]:
		add_label(caption,11)
		caption.add_theme_color_override("font_color",Color("a3bac4"))
	required.text="INGREDIENTS"
	required.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	stock.text="OWNED / NEEDED"
	stock.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	grade.add_theme_color_override("font_color",Color("bdd0d7"))
	for b in [panel.get_node("Close"),arrows[0],arrows[1],all_button,queue_button]:
		skin(b,"203644","344b58","355364","f4e9ce")
	for b in arrows: b.add_theme_font_size_override("font_size",23)
	panel.get_node("Close").add_theme_font_size_override("font_size",22)
	for b in tabs:
		skin(b,"101c26","101c26","233847","b8ced7")
		for state in ["pressed","hover_pressed"]:
			var active=bag.box("233847","efbe73")
			active.set_border_width_all(0)
			active.border_width_bottom=3
			b.add_theme_stylebox_override(state,active)
			b.add_theme_color_override("font_"+state+"_color",Color("ffda94"))
	for b in choices:
		skin(b,"1e323f","354c59","314b58","ffffff")
		var selected=bag.box("474035","ffd480")
		selected.set_border_width_all(2)
		selected.shadow_size=4
		selected.shadow_color=Color("ecaa4933")
		for state in ["pressed","hover_pressed"]: b.add_theme_stylebox_override(state,selected)
	skin(make,"efbe71","f5ce89","ffda93","272118")
	make.add_theme_font_size_override("font_size",15)
	var input_bg=bag.box("10212c","45606c")
	input_bg.content_margin_left=9
	quantity.get_line_edit().add_theme_stylebox_override("normal",input_bg)
	queue_view.add_theme_stylebox_override("panel",bag.box("13212c","13212c"))
	progress.add_theme_stylebox_override("background",bag.box("0d1922","0d1922"))
	progress.add_theme_stylebox_override("fill",bag.box("eeb967","eeb967"))

func draw_crest():
	var p:=preview.position-card.position+preview.size*0.5
	var radius:=preview.size.x*.55
	for i in range(10,0,-1):
		card.draw_circle(p,radius*i*.1,Color("ffd07009"))
	card.draw_arc(p,radius,0,TAU,72,Color("dbba7560"),1,true)
	if not narrow:
		for sign_x in [-1,1]:
			var a:=p+Vector2(sign_x*(radius+19),0)
			card.draw_line(a,a+Vector2(sign_x*58,0),Color("dbba7560"),1,true)
			card.draw_colored_polygon(PackedVector2Array([a+Vector2(-4,0),a+Vector2(0,-5),a+Vector2(4,0),a+Vector2(0,5)]),Color("edc683"))

