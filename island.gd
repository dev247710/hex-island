extends Control

var layers:=preload("res://zone_layers.gd").new()
const Zone := preload("res://zone.gd")
const MILLBROOK := 155
const OAKWELL := 72
const FROSTPEAK := 3
const OAK_INTRO := "oakwell_welcome"
const INTRO_KEYS := {MILLBROOK:"mayor_welcome", OAKWELL:OAK_INTRO, FROSTPEAK:"frostpeak_welcome"}
const BRIDGE_KEY := "oakwell_bridge"
const CREAM := Color("fff4cf")
const GOLD := Color("f5cd80")
@onready var board = $"../Board"
var background:Texture2D
var title := ""
var shown_cell := Vector2i(-1,-1)
var discoveries := ConfigFile.new()
var gold_coins:int:
	get: return discoveries.get_value("wallet","gold",0)

func claim_quest(reward_key:String,amount:int,points:int)->bool:
	if amount<0 or points<=0 or discoveries.get_value("rewards",reward_key,false): return false
	var bag=$"../Inventory"
	var balance:=gold_coins
	var prior_xp=discoveries.get_value("player","experience") if discoveries.has_section_key("player","experience") else null
	var version=discoveries.get_value("player","progression_version") if discoveries.has_section_key("player","progression_version") else null
	# Commit XP, gold and the claim flag together before updating the HUD.
	discoveries.set_value("player","experience",bag.skills.experience+points)
	discoveries.set_value("player","progression_version",1)
	discoveries.set_value("wallet","gold",balance+amount)
	discoveries.set_value("rewards",reward_key,true)
	if save_progress()==OK:
		bag.skills.load_character()
		bag.profile.refresh()
		return true
	discoveries.set_value("player","experience",prior_xp)
	discoveries.set_value("player","progression_version",version)
	discoveries.set_value("wallet","gold",balance)
	discoveries.erase_section_key("rewards",reward_key)
	return false

var discovery_path := "user://visited_zones.cfg"
var enter := Button.new()
var button := Button.new()
var serif := SystemFont.new()


func save_progress()->Error:
	if get_tree().has_meta("save_key"):
		if str(get_tree().get_meta("player_scope")).begins_with("guest_"): return OK
		return discoveries.save_encrypted(discovery_path,get_tree().get_meta("save_key"))
	return discoveries.save(discovery_path)

func _ready():
	if get_tree().has_meta('player_scope'):
		discovery_path = 'user://visited_' + str(get_tree().get_meta('player_scope')) + '.cfg'
	if get_tree().has_meta("save_key"):
		var legacy:=discovery_path
		discovery_path+=".secure"
		if FileAccess.file_exists(discovery_path):
			discoveries.load_encrypted(discovery_path,get_tree().get_meta("save_key"))
		elif FileAccess.file_exists(legacy) and get_tree().has_meta("session_token"):
			if discoveries.load(legacy)==OK and save_progress()==OK:
				var check:=ConfigFile.new()
				if check.load_encrypted(discovery_path,get_tree().get_meta("save_key"))==OK and check.encode_to_text()==discoveries.encode_to_text():
					DirAccess.remove_absolute(ProjectSettings.globalize_path(legacy))
	elif FileAccess.file_exists(discovery_path):
		discoveries.load(discovery_path)
	serif.font_names = PackedStringArray(["Georgia","Times New Roman","serif"])
	serif.font_weight = 700
	button.text = "Map"
	button.icon=$"../Inventory".shortcut_icon(4)
	button.expand_icon=true
	style_button(button)
	style_button(enter)
	enter.text = "Enter Zone"
	enter.name = "EnterZone"
	enter.hide()
	board.add_child(enter)
	for initial_delay in [0.35,1.75]:
		board.board.add_child(preload("res://map_sighting.gd").new(board,initial_delay))
	enter.pressed.connect(func():
		if can_enter(): $"../Inventory".fade_travel(enter_zone))
	add_child(button)
	button.pressed.connect(func(): $"../Inventory".confirm_travel(title,false,open_map))
	resized.connect(arrange)
	board.current = board.tile_numbers.find_key(MILLBROOK)
	board.town_arrived.connect(func(id): $"../Inventory".confirm_travel(board.town_names[id],true,enter_town.bind(id)))
	if discoveries.get_value("rewards",BRIDGE_KEY,false): board.repair_bridge()
	enter_town(MILLBROOK)

func welcome(id:int):
	var layer := CanvasLayer.new()
	layer.layer = 90
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var mayor = preload("res://mayor.gd").new(INTRO_KEYS[id])
	$"../Inventory".hide()
	button.hide()
	get_tree().paused = true
	layer.add_child(mayor)
	mayor.finished.connect(func():
		discoveries.set_value("story",INTRO_KEYS[id],true)
		if save_progress() != OK: push_warning("Could not save introduction.")
		get_tree().paused = false
		button.show()
		$"../Inventory".show()
		var quests=$"../Inventory".quests
		if id!=FROSTPEAK: quests.toggle()
		if id==OAKWELL: quests.book.scroll_vertical=0
		layer.queue_free()
	, CONNECT_ONE_SHOT)

func style_button(control:Button):
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	control.add_theme_font_override("font",serif)
	for state in ["normal","hover","pressed","focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("302239") if state=="normal" else Color("553953")
		if state=="pressed": style.bg_color = Color("1f1528")
		style.border_color = GOLD
		style.set_border_width_all(2)
		style.set_corner_radius_all(7)
		style.shadow_color = Color("130f1a88")
		style.shadow_size = 5
		style.shadow_offset = Vector2(0,3)
		if state=="focus":
			style.draw_center = false
			style.set_expand_margin_all(4)
			style.shadow_size = 0
		control.add_theme_stylebox_override(state,style)
		control.add_theme_color_override("font_"+state+"_color",CREAM)
	control.add_theme_color_override("font_color",CREAM)

func can_enter() -> bool:
	if board.revealing or not board.visible or not board.route.is_empty(): return false
	return board.is_zone(board.current)

func _process(_delta):
	var eligible := can_enter()
	if eligible and shown_cell!=board.current:
		shown_cell = board.current
		enter.text = "Enter Zone"
		if discoveries.has_section_key("visited",str(board.tile_numbers[shown_cell])):
			enter.text += "\n"+Zone.description(board)
	enter.visible = eligible

func enter_zone():
	if not can_enter(): return
	enter.hide()
	board.hide()
	board.process_mode = Node.PROCESS_MODE_DISABLED
	var zone = preload("res://zone.tscn").instantiate()
	zone.inventory = $"../Inventory"
	zone.setup(board)
	zone.reputation_town=nearest_town()
	zone.layers=layers
	style_button(zone.exit_button)
	zone.leaving.connect(open_map)
	zone.defeated.connect(return_after_defeat)
	get_parent().add_child(zone)
	var key := str(board.tile_numbers[board.current])
	if not discoveries.has_section_key("visited",key):
		discoveries.set_value("visited",key,true)
		if save_progress()!=OK:
			push_warning("Could not save zone discovery.")
	shown_cell = Vector2i(-1,-1)

func reputation(id:int)->int:
	return discoveries.get_value("reputation",str(id),0)

func nearest_town()->int:
	return board.nearest_village(board.current)

func return_after_defeat():
	var destination:=nearest_town()
	if destination<0: destination=MILLBROOK
	board.current=board.tile_numbers.find_key(destination)
	enter_town(destination)

func enter_town(id:int):
	var file:String = "02-Millbrook.png" if id==MILLBROOK else board.VILLAGES[id].resource_path.get_file()
	background = load("res://towns/"+file)
	title = board.town_names[id]
	board.hide()
	board.process_mode = Node.PROCESS_MODE_DISABLED
	show()
	arrange()
	if INTRO_KEYS.has(id) and not discoveries.get_value("story",INTRO_KEYS[id],false):
		welcome.call_deferred(id)

func open_map():
	hide()
	background = null
	board.pointer = Vector2.INF
	board.town_labels.clear()
	board.process_mode = Node.PROCESS_MODE_INHERIT
	board.show()
	board.layout()
	if board.reveal_pending: board.show_bridge_repair()

func arrange():
	var available:=size.x-minf(112,floorf(size.x*0.23))-16
	var width:=minf(270,available-12)
	enter.add_theme_font_size_override("font_size",clampi(floori((width-20)/14),12,17))
	enter.size = Vector2(width,62)
	enter.position = Vector2(minf((size.x-enter.size.x)/2,available-enter.size.x),size.y-78).round()
	$"../Inventory".layout_shortcut(button,0)
	button.position.x-=button.size.x+4
	queue_redraw()

func _draw():
	if not background: return
	var extent := background.get_size()
	extent *= maxf(size.x/extent.x,size.y/extent.y)
	draw_texture_rect(background,Rect2((size-extent)/2,extent),false)
	draw_sign()

func draw_sign():
	var px:=clampi(roundi(size.y*0.047),22,42)
	var room:float=size.x-2*($"../Inventory".status_hud.size.x+20)
	var stacked:=room<maxf(220,serif.get_string_size(title,0,-1,24).x+80)
	if stacked:
		px=mini(px,25)
		room=size.x-36
		if size.y<680:
			room=size.x-2*(minf(112,size.x*0.23)+10)
	while px>14 and serif.get_string_size(title,0,-1,px).x+px*3.1>room:
		px-=1
	var w:=ceilf(maxf(px*7.6,serif.get_string_size(title,0,-1,px).x+px*3.1)/2)
	var h:=ceilf(px*0.91)
	var top:=8 if stacked else 14
	var hud=$"../Inventory".status_hud
	hud.position.y=top+2*h+10 if stacked else hud.zone_rect(size).position.y
	var mid:=Vector2(roundf(size.x/2),top+h)
	var edge:=PackedVector2Array([Vector2(-w,0),Vector2(-w+9,-h+6),Vector2(-w+20,-h+6),Vector2(-w+27,-h),Vector2(w-27,-h),Vector2(w-20,-h+6),Vector2(w-9,-h+6),Vector2(w,0),Vector2(w-9,h-6),Vector2(w-20,h-6),Vector2(w-27,h),Vector2(-w+27,h),Vector2(-w+20,h-6),Vector2(-w+9,h-6),Vector2(-w,0)])
	draw_set_transform(mid+Vector2(0,4))
	draw_colored_polygon(edge,Color("241628a0"))
	draw_set_transform(mid)
	draw_colored_polygon(edge,Color("173343"))
	draw_polyline(edge,Color("402634"),7,true)
	draw_polyline(edge,GOLD,3,true)
	draw_set_transform(mid,0,Vector2((w-6)/w,(h-5)/h))
	draw_polyline(edge,Color("b18854"),1,true)
	draw_set_transform(mid)
	for side in [-1,1]:
		var stud:=Vector2(side*(w-h*0.86),0)
		draw_colored_polygon(PackedVector2Array([stud+Vector2.UP*7,stud+Vector2.RIGHT*4,stud+Vector2.DOWN*7,stud+Vector2.LEFT*4]),GOLD)
		draw_circle(stud,2,Color("fffae2"))
	var base:=Vector2(-w,roundf((serif.get_ascent(px)-serif.get_descent(px))/2))
	draw_string_outline(serif,base+Vector2.DOWN,title,HORIZONTAL_ALIGNMENT_CENTER,w*2,px,3,Color("091c2c"))
	draw_string(serif,base,title,HORIZONTAL_ALIGNMENT_CENTER,w*2,px,CREAM)
