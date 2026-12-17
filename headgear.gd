extends PanelContainer

@onready var player = get_parent().traveler
var buttons:Array[Button] = []
var offset := 3
var outfit_kind := 0
var level_label := Label.new()
var arrows:Array[Button] = []
var portrait := Control.new()
var caption := Label.new()

func panel(fill:String, rim:String) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(fill)
	style.border_color = Color(rim)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(5)
	return style

func _ready():
	position = Vector2(10,10)
	add_theme_stylebox_override("panel",panel("24192bf2","ce9960"))
	var row := HBoxContainer.new()
	add_child(row)
	portrait.custom_minimum_size = Vector2(66,120)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.draw.connect(draw_portrait)
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	row.add_child(portrait)
	var stack := VBoxContainer.new()
	row.add_child(stack)
	var switcher := HBoxContainer.new()
	stack.add_child(switcher)
	for step in [-1,1]:
		var choice := Button.new()
		choice.text = "<" if step<0 else ">"
		choice.tooltip_text = "Previous level" if step<0 else "Next level"
		choice.custom_minimum_size = Vector2(36,33)
		choice.add_theme_font_size_override("font_size",13)
		choice.add_theme_stylebox_override("normal",panel("30243a","51394a"))
		choice.add_theme_stylebox_override("pressed",panel("226161","ffe28f"))
		choice.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		choice.pressed.connect(change_level.bind(step))
		switcher.add_child(choice)
		arrows.append(choice)
		if step<0:
			level_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			level_label.add_theme_font_size_override("font_size",13)
			level_label.add_theme_color_override("font_color",Color("ffda87"))
			switcher.add_child(level_label)
	var slots := HBoxContainer.new()
	stack.add_child(slots)
	for i in player.ITEMS.size():
		var button := Button.new()
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.text = player.ITEMS[i].weight
		button.add_theme_font_size_override("font_size",12)
		button.custom_minimum_size = Vector2(63,69)
		button.toggle_mode = true
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.add_theme_stylebox_override("normal",panel("45334b","705668"))
		button.add_theme_stylebox_override("hover",panel("60445b","d9af76"))
		button.add_theme_stylebox_override("pressed",panel("226161","ffe28f"))
		button.add_theme_stylebox_override("hover_pressed",panel("326d6a","ffe28f"))
		button.pressed.connect(select_outfit.bind(i))
		slots.add_child(button)
		buttons.append(button)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size",13)
	caption.add_theme_color_override("font_color",Color("fff0c8"))
	stack.add_child(caption)
	select_outfit(0)

func draw_portrait():
	player.paint(portrait,Vector2(33,86),1.57,false,0,0,Vector2(1,1))

func change_level(step:int):
	var level:int = wrapi(player.LEVELS[offset/3]+step,1,player.LEVELS.size()+1)
	offset = player.LEVELS.find(level)*3
	select_outfit(outfit_kind)

func select_outfit(index:int):
	outfit_kind = index
	var replacement := offset + outfit_kind
	for slot in [player.Slot.HEAD, player.Slot.CHEST, player.Slot.LEGS]:
		if replacement != player.selected(slot):
			player.toggle_item(slot,replacement)
	refresh()
	get_parent().queue_redraw()

func refresh():
	level_label.text = "Level %d"%player.LEVELS[offset/3]
	caption.text = player.SETS[offset/3][outfit_kind]
	for i in buttons.size():
		buttons[i].icon = player.item_icon(player.Slot.CHEST,i+offset)
		buttons[i].set_pressed_no_signal(outfit_kind==i)
		buttons[i].tooltip_text = player.SETS[offset/3][i]+" · "+player.ITEMS[i].weight
	portrait.queue_redraw()
