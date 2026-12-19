extends ColorRect

const FACES:=preload("res://portraits.png")
const MORE:=preload("res://portraits_more.png")
var window:=Panel.new()
var preview:=Control.new()
var walker:=preload("res://traveler.gd").new()
var faces:Array[Button]=[]
var models:Array[Button]=[]
var choice:=0
var clock:=0.0
@onready var profile=get_parent()
@onready var bag=profile.bag

static func face(index:int)->AtlasTexture:
	var tile:=AtlasTexture.new()
	tile.atlas=FACES if index<16 else MORE
	index=index%16
	var side:=FACES.get_width()/4.0
	tile.region=Rect2(Vector2(index%4,index/4)*side,Vector2.ONE*side).grow(-4)
	tile.filter_clip=true
	return tile

static func draw_face(canvas:Control,center:Vector2,radius:float,index:int,rim:=true):
	var points:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var tile:=face(index)
	var crop:=tile.region
	for i in 80:
		var dir:=Vector2.from_angle(TAU*i/80)
		points.append(center+dir*radius)
		uv.append((crop.get_center()+dir*crop.size/2)/FACES.get_size())
	canvas.draw_colored_polygon(points,Color.WHITE,uv,tile.atlas)
	if rim: canvas.draw_arc(center,radius,0,TAU,80,Color("e8bd75"),2,true)

func _ready():
	hide()
	color=Color("081323df")
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(window)
	window.add_theme_stylebox_override("panel",bag.box("13212c","bd995d"))
	window.size=Vector2(376,618)
	var close:=Button.new()
	window.add_child(close)
	close.position=Vector2(326,8)
	close.size=Vector2(38,38)
	close.pressed.connect(hide)
	preload("res://window_header.gd").install(window,close,54,bag.shortcut_icon(1))
	var title=profile.caption(window,23,"fff1d2")
	title.add_theme_font_override("font",bag.location.serif)
	title.position=Vector2(60,12)
	title.text="Appearance"
	gui_input.connect(bag.outside_press.bind(self,window))
	window.add_child(preview)
	preview.position=Vector2(12,56)
	preview.size=Vector2(115,110)
	preview.draw.connect(draw_walk)
	var heading=profile.caption(window,16,"ffda94")
	heading.position=Vector2(133,74)
	heading.text="Walking character"
	for i in 2:
		var b:=Button.new()
		window.add_child(b)
		profile.style(b)
		b.position=Vector2(133+i*115,104)
		b.size=Vector2(107,41)
		b.text=["Male","Female"][i]
		b.pressed.connect(set_model.bind(i==1))
		models.append(b)
	var label=profile.caption(window,16,"ffda94")
	label.position=Vector2(17,166)
	label.text="Profile portrait"
	for i in 16:
		var b:=Button.new()
		window.add_child(b)
		profile.style(b)
		b.size=Vector2(81,81)
		b.position=Vector2(17+i%4*87,196+i/4*87)
		b.icon=face(i)
		b.expand_icon=true
		b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		b.pressed.connect(set_face.bind(i))
		faces.append(b)
	var apply:=Button.new()
	window.add_child(apply)
	bag.location.style_button(apply)
	apply.position=Vector2(17,554)
	apply.size=Vector2(342,46)
	apply.text="Save Appearance"
	apply.pressed.connect(commit)
	resized.connect(layout)
	layout()

func layout():
	window.scale=Vector2.ONE*minf(1.12,minf((size.x-14)/376,(size.y-14)/618))
	window.position=((size-window.size*window.scale)/2).round()

func open():
	choice=profile.face_id
	set_model(profile.traveler.female)
	clock=0
	show()
	layout()

func highlight(buttons:Array,index:int):
	for i in buttons.size():
		var b:Button=buttons[i]
		for state in ["normal","hover","pressed"]:
			var border=bag.box("305461" if i==index else "10222e","ffcf77" if i==index else ("92aebb" if state=="hover" else "425764"))
			border.set_border_width_all(3 if i==index else 1)
			b.add_theme_stylebox_override(state,border)
		b.add_theme_color_override("font_color",Color("ffda94" if i==index else "e0ebef"))

func set_face(i:int):
	# Preserve the original 16 saved IDs. Each atlas has eight men then eight women.
	choice=(i/8)*16+int(walker.female)*8+i%8
	highlight(faces,i)

func set_model(female:bool):
	walker.female=female
	for i in faces.size():
		faces[i].icon=face((i/8)*16+int(female)*8+i%8)
	set_face((choice/16)*8+choice%8)
	highlight(models,int(female))
	preview.queue_redraw()

func _process(delta):
	if visible:
		clock+=delta
		preview.queue_redraw()

func draw_walk():
	var dir:Vector2=[Vector2.ONE,Vector2.RIGHT,Vector2(1,-1),Vector2.LEFT][int(clock/1.5)%4]
	walker.paint(preview,Vector2(57,88),1.97,true,fmod(clock,0.75)/0.75,clock,dir)

func commit():
	var town=bag.location
	var previous=town.discoveries.get_value("player","appearance",{})
	town.discoveries.set_value("player","appearance",{"portrait":choice,"female":walker.female})
	if town.save_progress()!=OK:
		town.discoveries.set_value("player","appearance",previous)
		hide()
		profile.notice.text="Couldn’t save appearance. Please try again."
		return
	profile.face_id=choice
	profile.traveler.female=walker.female
	hide()
	profile.refresh()
	profile.get_node("../../Board").queue_redraw()
