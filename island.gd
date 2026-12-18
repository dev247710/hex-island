extends Control

var layers:=preload("res://zone_layers.gd").new()
const Zone := preload("res://zone.gd")
const MILLBROOK := 155
const CREAM := Color("fff4cf")
const GOLD := Color("f5cd80")
@onready var board = $"../Board"
var background:Texture2D
var title := ""
var shown_cell := Vector2i(-1,-1)
var discoveries := ConfigFile.new()
var gold_coins:int:
	get: return discoveries.get_value("wallet","gold",0)

func claim_gold(reward_key:String,amount:int)->bool:
	if amount<=0 or discoveries.get_value("rewards",reward_key,false): return false
	var balance:=gold_coins
	discoveries.set_value("wallet","gold",balance+amount)
	discoveries.set_value("rewards",reward_key,true)
	if save_progress()==OK: return true
	discoveries.set_value("wallet","gold",balance)
	discoveries.erase_section_key("rewards",reward_key)
	return false

var discovery_path := "user://visited_zones.cfg"
var enter := Button.new()
var button := Button.new()
var serif := SystemFont.new()
var shade := GradientTexture2D.new()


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
	shade.gradient=Gradient.new()
	shade.gradient.offsets=PackedFloat32Array([0,0.5,1])
	shade.gradient.colors=PackedColorArray([Color("170f24de"),Color("21142b91"),Color("21142b00")])
	shade.fill=GradientTexture2D.FILL_RADIAL
	shade.fill_from=Vector2.ZERO
	shade.fill_to=Vector2(1,0)
	button.text = "Map"
	button.icon=$"../Inventory".shortcut_icon(4)
	button.expand_icon=true
	style_button(button)
	style_button(enter)
	enter.text = "Enter Zone"
	enter.name = "EnterZone"
	enter.hide()
	board.add_child(enter)
	enter.pressed.connect(enter_zone)
	add_child(button)
	button.pressed.connect(func(): $"../Inventory".confirm_travel(title,false,open_map))
	resized.connect(arrange)
	board.current = board.tile_numbers.find_key(MILLBROOK)
	board.town_arrived.connect(func(id): $"../Inventory".confirm_travel(board.town_names[id],true,enter_town.bind(id)))
	enter_town(MILLBROOK)
	if not discoveries.get_value("story","mayor_welcome",false):
		call_deferred("welcome")

func welcome():
	var layer := CanvasLayer.new()
	layer.layer = 90
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var mayor = preload("res://mayor.gd").new()
	$"../Inventory".hide()
	button.hide()
	get_tree().paused = true
	layer.add_child(mayor)
	mayor.finished.connect(func():
		discoveries.set_value("story","mayor_welcome",true)
		if save_progress() != OK: push_warning("Could not save introduction.")
		get_tree().paused = false
		button.show()
		$"../Inventory".show()
		$"../Inventory".quests.toggle()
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
	if not board.visible or not board.route.is_empty(): return false
	var cell:Vector2i = board.current
	if board.trail_cells.has(cell) or not board.walkable(cell): return false
	var id:int = board.tile_numbers[cell]
	return not board.VILLAGES.has(id) and id not in [board.BRIDGE,board.CHANNEL_BRIDGE,board.SLIME_BRIDGE]

func _process(_delta):
	var eligible := can_enter()
	if eligible and shown_cell!=board.current:
		shown_cell = board.current
		enter.text = "Enter Zone"
		if discoveries.has_section_key("visited",str(board.tile_numbers[shown_cell])):
			enter.text += "\n"+Zone.description(Zone.level_at(board),board.tile_numbers[shown_cell])
	enter.visible = eligible

func enter_zone():
	if not can_enter(): return
	enter.hide()
	board.hide()
	board.process_mode = Node.PROCESS_MODE_DISABLED
	var zone = preload("res://zone.tscn").instantiate()
	zone.inventory = $"../Inventory"
	zone.setup(board)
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

func return_after_defeat():
	var destination:=MILLBROOK
	var shortest:=INF
	for id in board.VILLAGES:
		var steps:Array=board.path(board.current,board.tile_numbers.find_key(id))
		if not steps.is_empty() and steps.size()<shortest:
			shortest=steps.size()
			destination=id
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

func open_map():
	hide()
	background = null
	board.pointer = Vector2.INF
	board.town_labels.clear()
	board.process_mode = Node.PROCESS_MODE_INHERIT
	board.show()
	board.layout()

func arrange():
	enter.add_theme_font_size_override("font_size",14 if size.x<360 else 17)
	var available:=size.x-minf(112,floorf(size.x*0.23))-16
	enter.size = Vector2(minf(240,available-12),62)
	enter.position = Vector2(minf((size.x-enter.size.x)/2,available-enter.size.x),size.y-78).round()
	$"../Inventory".layout_shortcut(button,0)
	button.position.x-=button.size.x+4
	queue_redraw()

func _draw():
	if not background: return
	var extent := background.get_size()
	extent *= maxf(size.x/extent.x,size.y/extent.y)
	draw_texture_rect(background,Rect2((size-extent)/2,extent),false)
	var px:=clampi(roundi(minf(size.y*0.087,size.x*0.106)),28,74)
	px=mini(px,floori(size.x*0.8*100/serif.get_string_size(title,0,-1,100).x))
	var small:=clampi(roundi(px*0.25),11,18)
	var mark:=Vector2(roundf(clampf(size.x*0.029,14,48)),roundf(clampf(size.y*0.033,12,38))+small)
	var base:=mark+Vector2(0,roundf(serif.get_ascent(px)+small*0.38))
	draw_texture_rect(shade,Rect2(Vector2.ZERO,Vector2(maxf(320,serif.get_string_size(title,0,-1,px).x*1.7+mark.x),base.y*1.9)),false)
	var hud=$"../Inventory".status_hud
	hud.position=Vector2(mark.x,base.y+serif.get_descent(px)+10).round()
	var kicker := "H E X   I S L A N D"
	var end := mark+Vector2(ThemeDB.fallback_font.get_string_size(kicker,0,-1,small).x+small, -small*0.36)
	draw_line(end,end+Vector2(small*3,0),GOLD,2,true)
	var tip := end+Vector2(small*3,0)
	draw_colored_polygon(PackedVector2Array([tip+Vector2.LEFT*5,tip+Vector2.UP*5,tip+Vector2.RIGHT*5,tip+Vector2.DOWN*5]),GOLD)
	draw_string_outline(ThemeDB.fallback_font,mark,kicker,0,-1,small,3,Color("21162bbe"))
	draw_string(ThemeDB.fallback_font,mark,kicker,0,-1,small,GOLD)
	draw_string_outline(serif,base+Vector2(0,2),title,0,-1,px,5,Color("1b1023bc"))
	draw_string(serif,base,title,0,-1,px,CREAM)
