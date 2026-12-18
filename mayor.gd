extends Control

signal finished
const SHEET = preload("res://mayor.png")
const GOLD = Color("f4cb80")
const PAGES = [
	"Welcome to Millbrook! I’m Alder, the mayor. We’ve had so many new travelers lately, the innkeeper’s running out of beds.",
	"Strange things are happening all over the world. Even our mushrooms have started biting! I wish I knew what lies ahead.",
	"I’d like to make sure everyone here is safe. Could you help us gather a few supplies for Millbrook’s defenses?"
]
var page := 0
var page_start := 0.0
var elapsed := 0.0
var portrait := Rect2()
var actor := TextureRect.new()
var expression := ShaderMaterial.new()
var panel := Rect2()
var next := Button.new()
var words := Label.new()
var title := Label.new()

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color=Color("100c1d55")
	dim.show_behind_parent=true
	add_child(dim)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var atlas:=AtlasTexture.new()
	atlas.atlas=SHEET
	atlas.region=Rect2(0,0,724,724)
	actor.texture=atlas
	actor.texture_filter=TEXTURE_FILTER_LINEAR
	actor.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	expression.shader=preload("res://mayor.gdshader")
	actor.material=expression
	actor.show_behind_parent=true
	add_child(actor)
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia","Times New Roman","serif"])
	serif.font_weight = 700
	title.text = "Mayor Alder"
	title.add_theme_font_override("font",serif)
	title.add_theme_color_override("font_color",GOLD)
	words.text = PAGES[page]
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_theme_color_override("font_color",Color("fff6de"))
	words.visible_characters = 0
	add_child(title)
	add_child(words)
	next.text = "Continue"
	next.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = GOLD if state == "normal" else Color("ffdf99")
		style.set_corner_radius_all(8)
		if state == "focus":
			style.draw_center = false
			style.set_border_width_all(2)
			style.border_color = Color.WHITE
		next.add_theme_stylebox_override(state,style)
		next.add_theme_color_override("font_"+state+"_color",Color("14212b"))
	next.add_theme_color_override("font_color",Color("14212b"))
	next.pressed.connect(advance)
	add_child(next)
	resized.connect(layout)
	layout()

func _unhandled_key_input(event):
	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		advance()

func advance():
	if page == PAGES.size()-1:
		finished.emit()
		return
	page += 1
	page_start = elapsed
	words.text = PAGES[page]
	words.visible_characters = 0

func layout():
	var narrow := size.x < 700 and size.y > size.x
	var margin := clampf(size.x*0.04,14,58)
	var h := minf(size.y*0.73,size.x*0.48)
	if narrow: h = minf(size.y*0.55,size.x*0.95)
	var font_size := clampi(int(minf(size.x/46,size.y/27)),16,24)
	words.add_theme_font_size_override("font_size",font_size)
	title.add_theme_font_size_override("font_size",font_size+7)
	var w := size.x-margin*2 if narrow else minf(620,size.x-margin*2-h*0.76)
	var inset := 18 if w < 420 else 28
	words.size.x = w-inset*2
	var body_height := 0.0
	for line in PAGES:
		body_height = maxf(body_height,words.get_theme_font("font").get_multiline_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,words.size.x,font_size).y + 12)
	var ph := body_height + font_size + 118
	var bottom := size.y - minf(margin,32)
	var x := (size.x-w)/2 if narrow else (size.x+h*0.76-w)/2
	panel = Rect2(x,bottom-ph,w,ph)
	if narrow: h = minf(h,panel.position.y)
	portrait = Rect2((size.x-h)/2 if narrow else x-h*0.82, panel.position.y-h+12 if narrow else size.y-h,h,h)
	actor.position=portrait.position
	actor.size=portrait.size
	title.position = panel.position + Vector2(inset,14)
	words.position = title.position + Vector2(0,font_size+22)
	words.size.y = body_height
	next.size = Vector2(126,42)
	next.position = panel.end - Vector2(126+inset,58)
	queue_redraw()

func _process(delta):
	elapsed += delta
	words.visible_characters = mini(words.text.length(),int((elapsed-page_start)*29))
	var phase:=fmod(elapsed+1.9,3.6)
	var blink:=smoothstep(0.0,0.075,phase)*(1.0-smoothstep(0.115,0.23,phase))
	expression.set_shader_parameter("blink",blink)

func _draw():
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(16)
	style.set_border_width_all(2)
	style.bg_color = Color("11232dfa")
	style.border_color = GOLD
	style.shadow_color = Color("0c101988")
	style.shadow_size = 12
	draw_style_box(style,panel)


