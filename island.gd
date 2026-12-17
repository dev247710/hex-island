extends Control

const Zone := preload("res://zone.gd")
const MILLBROOK := 155
const CREAM := Color("fff4cf")
const GOLD := Color("f5cd80")
@onready var board = $"../Board"
var background:Texture2D
var title := ""
var shown_cell := Vector2i(-1,-1)
var discoveries := ConfigFile.new()
var discovery_path := "user://visited_zones.cfg"
var enter := Button.new()
var button := Button.new()
var serif := SystemFont.new()
var shade := GradientTexture2D.new()

func _ready():
	if FileAccess.file_exists(discovery_path):
		discoveries.load(discovery_path)
	serif.font_names = PackedStringArray(["Georgia","Times New Roman","serif"])
	serif.font_weight = 700
	shade.gradient = Gradient.new()
	shade.gradient.offsets = PackedFloat32Array([0,0.38,1])
	shade.gradient.colors = PackedColorArray([Color("110f21ed"),Color("20152784"),Color("20152700")])
	shade.fill = GradientTexture2D.FILL_RADIAL
	shade.fill_from = Vector2(0,1)
	shade.fill_to = Vector2(0.64,0.35)
	button.text = "Map"
	style_button(button)
	style_button(enter)
	enter.text = "Enter Zone"
	enter.name = "EnterZone"
	enter.hide()
	board.add_child(enter)
	enter.pressed.connect(enter_zone)
	add_child(button)
	button.pressed.connect(open_map)
	resized.connect(arrange)
	board.current = board.tile_numbers.find_key(MILLBROOK)
	board.town_arrived.connect(enter_town)
	enter_town(MILLBROOK)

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
	style_button(zone.exit_button)
	zone.leaving.connect(open_map)
	get_parent().add_child(zone)
	var key := str(board.tile_numbers[board.current])
	if not discoveries.has_section_key("visited",key):
		discoveries.set_value("visited",key,true)
		if discoveries.save(discovery_path)!=OK:
			push_warning("Could not save zone discovery.")
	shown_cell = Vector2i(-1,-1)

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
	enter.add_theme_font_size_override("font_size",17)
	enter.size = Vector2(240,62)
	enter.position = Vector2((size.x-enter.size.x)/2,size.y-(138 if size.x<440 else 78)).round()
	var unit := clampf(minf(size.x/1100,size.y/680),0.68,2.2)
	button.add_theme_font_size_override("font_size",roundi(25*unit))
	button.size = Vector2(164*unit,maxf(48,56*unit)).round()
	button.position = Vector2(size.x*0.06,size.y*0.91-button.size.y).round()
	if size.x<540:
		button.size = Vector2(clampf(size.x-262,56,112),52)
		button.position = Vector2(6,size.y-72)
	queue_redraw()

func _draw():
	if not background: return
	var extent := background.get_size()
	extent *= maxf(size.x/extent.x,size.y/extent.y)
	draw_texture_rect(background,Rect2((size-extent)/2,extent),false)
	draw_texture_rect(shade,Rect2(Vector2.ZERO,size),false)
	var px := mini(roundi(size.y*0.113),floori(size.x*0.88*100/serif.get_string_size(title,0,-1,100).x))
	var base := button.position-Vector2(0,roundf(px*0.53))
	var small := clampi(roundi(px*0.23),13,32)
	var mark := base-Vector2(0,serif.get_ascent(px)+small*0.38)
	var kicker := "H E X   I S L A N D"
	var end := mark+Vector2(ThemeDB.fallback_font.get_string_size(kicker,0,-1,small).x+small, -small*0.36)
	draw_line(end,end+Vector2(small*3,0),GOLD,2,true)
	var tip := end+Vector2(small*3,0)
	draw_colored_polygon(PackedVector2Array([tip+Vector2.LEFT*5,tip+Vector2.UP*5,tip+Vector2.RIGHT*5,tip+Vector2.DOWN*5]),GOLD)
	draw_string_outline(ThemeDB.fallback_font,mark,kicker,0,-1,small,3,Color("21162bbe"))
	draw_string(ThemeDB.fallback_font,mark,kicker,0,-1,small,GOLD)
	draw_string_outline(serif,base+Vector2(0,2),title,0,-1,px,5,Color("1b1023bc"))
	draw_string(serif,base,title,0,-1,px,CREAM)
