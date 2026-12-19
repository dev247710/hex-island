extends Node2D

signal town_arrived(number:int)
var town_labels := {}
var town_masks := {}

# Odd rows are offset half a tile to the right. The coastline bounds the board.
# g meadow, f pine grove, b beach, r red earth, m peaks, p prairie, w wheat
# s snow, n snowy peaks, l basalt, v lava pool
# a amethyst, c azure, t toxic marsh, e crowlands. Capitals mark landmarks.
const ROWS := [
	"........sns...nss........",
	".....ssnnssnsnnsss......",
	"....snssnsnnsssnnss..ss..",
	"..rsssnssssssnssffsssns.",
	"..rrmrrrmrrsssffggffgfg..",
	".rmrrrmmrrggfgfggfggfggb",
	"rrrmrmrrrmrrgggfgggb..gb.",
	"rrgrrrmrrrggfggggffb....",
	".rrggrgrrggggggfgpppppwb.",
	"..bgggggggfggggppwwppwpb",
	".bgggggffgggggppwppwpwpb.",
	"..ffgfggfggggpwppwppppwb",
	".gfggggggggggppwwppbppbb.",
	"gfggggggbgglgpwppbb.ggbc",
	"aaggbaAllvlllvvllbccCccc.",
	"aAaaaAvlvllvllvlvllccCcc",
	"aaAaalllvvlvlvllcclvccCcc",
	".aaaAaalvlttllvlCcccCcc.",
	"..aAa.atTttTttttTccCcc...",
	".......tttTttTttt..cc...",
	".......etTtttTttTe.......",
	"......eEeeetttteEe......",
	".....eeeeeEeeeEeeee......",
	"......eEe..eEee.eE......",
	"...........eee...........",
]
const R := 48.0
# The western highlands meet the coast at both ends of this ridge.
const RIDGE := [38,39,40,41,42,43,44,45,67,88,113,134,153,152,151,150,130,129,128,125,124]
const RIVER := [68,455,456,69,70,49,50,51,52,74,75,76,77,78]
const BRIDGE := 51
const VIOLET_RIDGE := [280,281,282,283,285,286,310,334,358,378]
const CROW_RIDGE := [416,428,427,426,425,424,423,422,421]
const SAPPHIRE_RIDGE := [293,294,295,296,297,274,275,494,276,277,279]
const PRAIRIE_LAKES := [141,142,143,159,160,180,181,202,212,213,214,215,216,217,222,223,240,246,270]
const SAPPHIRE_CHANNEL := [320,344,364,365,366,367,368,518]
const CHANNEL_BRIDGE := 389
const SLIME_RIVER := [379,380,381,382,362,363]
const SLIME_BRIDGE := 382
const IRON_FENCE := [287,288,289,291,292]
const IRON_GATE := 290
const CARAVAN_HEX := 171
const ROCKFALL_HEX := 264
const SHORE_ROCKS := 194
const PUMPKIN_HEX := 203
const FROST_ORB_HEX := 56
const FROST_ORB := preload("res://frost_orb.png")
const OBSTACLES := preload("res://obstacles.png")
# Tight atlas regions, with transparent gutters for mipmapped rendering.
const OBSTACLE_REGIONS := [
	Rect2(23,54,374,341), Rect2(436,41,379,354), Rect2(857,64,380,320),
	Rect2(6,533,405,205), Rect2(523,424,205,409), Rect2(847,484,398,300),
	Rect2(6,907,409,266), Rect2(424,883,406,299), Rect2(835,918,413,242)
]
const FOG := [482,483,484,485,486,490,491,492,493,96,97,98,99,100,101,121,122,123]
var fog_lifted := false
var rocks_cleared := false
var shore_rocks_cleared := false
var pumpkin_cleared := false
var bridge_repaired := false
var caravan_cleared := false

func lift_fog():
	fog_lifted = true
	refresh_obstacles()

func clear_rocks(id:int = ROCKFALL_HEX):
	if id==SHORE_ROCKS:
		shore_rocks_cleared = true
	elif id==ROCKFALL_HEX:
		rocks_cleared = true
	refresh_obstacles()

func clear_pumpkin():
	pumpkin_cleared = true
	refresh_obstacles()

var reveal_pending:=false
var revealing:=false
var reveal_focus:=0.0
var dust_phase:=-1.0

func repair_bridge(animate_on_exit:=false):
	if bridge_repaired: return
	bridge_repaired = true
	reveal_pending=animate_on_exit
	refresh_obstacles()

func show_bridge_repair():
	if not reveal_pending or revealing: return
	revealing=true
	pointer=Vector2.INF
	var shot:=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	shot.tween_interval(0.38)
	shot.tween_property(self,"reveal_focus",1.0,0.88)
	shot.tween_interval(0.48)
	shot.tween_method(rebuild_crossing,0.0,1.0,0.86).set_trans(Tween.TRANS_LINEAR)
	shot.tween_interval(0.72)
	shot.tween_property(self,"reveal_focus",0.0,0.82)
	shot.tween_callback(end_bridge_repair)

func rebuild_crossing(amount:float):
	dust_phase=amount
	if amount>=0.32 and reveal_pending:
		reveal_pending=false
		details.queue_redraw()

func end_bridge_repair():
	dust_phase=-1.0
	revealing=false
	town_labels.clear()
	layout()

func clear_caravan():
	caravan_cleared = true
	refresh_obstacles()

func refresh_obstacles():
	preview_start = NONE
	details.queue_redraw()
	queue_redraw()

var gate_locked := true
const VILLAGES := {
	268: preload("res://villages/18-Lantern-Glen.png"),
	226: preload("res://villages/14-Ambervale.png"),
	101: preload("res://villages/15-Saltwind.png"),
	440: preload("res://villages/09-Ghostmarsh.png"),
	343: preload("res://villages/08-Blackthorn.png"),
	396: preload("res://villages/07-Venom.png"),
	326: preload("res://villages/05-Sapphire.png"),
	329: preload("res://villages/06-Violet.png"),
	210: preload("res://villages/11-Honeyfield.png"),
	147: preload("res://villages/13-Pinewatch.png"),
	86: preload("res://villages/04-Emberforge.png"),
	3: preload("res://villages/03-Frostpeak.png"),
	262: preload("res://villages/17-Lavender-Hill.png"),
	72: preload("res://villages/01-Oakwell.png"),
	155: preload("res://millbrook.png"),
}
const DX := 83.13843876
const STEP := 0.22
const NONE := Vector2i(-100,-100)
const GOLD := Color("ffdd77")
const OUTLINE := Color("123945")
var cells := {}
var tile_numbers := {}
var numbered := false
var ring := PackedVector2Array()
var current := Vector2i(12,9)
var route: Array[Vector2i] = []
var hover := NONE
var phase := 0.0
var traveler := preload("res://traveler.gd").new()
var scale_board := 1.0
var center := Vector2.ZERO
var zoom_factor := 1.0
var focus := Vector2.ZERO
var pointer := Vector2.INF
var clock := 0.0
var hint := true
var preview:Array[Vector2i] = []
var preview_start := NONE
var preview_target := NONE
var terrain_layer := Node2D.new()
var board := Node2D.new()
var details := Node2D.new()
var town_names := {}
var town_points := {}
var brush:ImageTexture
var sea := Node2D.new()
var rng := RandomNumberGenerator.new()

func _ready():
	get_window().title = "Hex Island" if OS.has_feature("web") else "Hex Island - Local Preview"
	for i in 6:
		ring.append(Vector2.UP.rotated(i*PI/3)*R)
	for y in ROWS.size():
		for x in ROWS[y].length():
			if ROWS[y][x]!=".":
				# Lift the north bank two rows without renumbering the original board.
				var id := cells.size()+1
				var north := id<=36 or (id>=46 and id<=57) or id in [69,70,74,75,76,77,78]
				var south:bool = (x<=5 and y>=15 and ROWS[y][x] in ["a","A"]) or (x>=20 and y>=14 and ROWS[y][x] in ["c","C"])
				var offset := -2 if north else (2 if south or y>=22 else 0)
				add_hex(Vector2i(x,y+offset),ROWS[y][x])
	add_hex(Vector2i(12,3),"g")
	add_hex(Vector2i(12,2),"s")
	for y in range(1,5):
		for x in range(3 if y==1 else 4,23):
			var cell := Vector2i(x,y)
			if cells.has(cell): continue
			var kind := "s" if x<12 else "g"
			if cell in [Vector2i(5,1),Vector2i(9,2)]: kind="n"
			if cell in [Vector2i(14,3),Vector2i(19,3),Vector2i(21,4)]: kind="f"
			add_hex(cell,kind)
	# Extend both crystal coasts while keeping the original town and pass IDs.
	add_hex(Vector2i(19,13),"c") # 494
	cells[Vector2i(5,16)] = "a" # The old basalt pocket now lies inside Violet's ridge.
	for y in range(15,21):
		for x in range(0 if y<19 else 1,6):
			var cell := Vector2i(x,y)
			if not cells.has(cell):
				add_hex(cell,"A" if (x+2*y)%5==0 else "a")
	for y in range(14,21):
		for x in range(18 if y>=19 else 20,24 if y<=18 else 23):
			var cell := Vector2i(x,y)
			if not cells.has(cell):
				add_hex(cell,"C" if (x+3*y)%5==0 else "c")
	for y in [22,23]:
		for x in range(6 if y==22 else 5,18 if y==22 else 19):
			var cell := Vector2i(x,y)
			var perch := cell in [Vector2i(7,22),Vector2i(14,22),Vector2i(11,23),Vector2i(17,23)]
			add_hex(cell,"E" if perch else "e")
	# Carve out the shoreline after numbering so surrounding hex IDs stay stable.
	for id in PRAIRIE_LAKES + SAPPHIRE_CHANNEL:
		var lake_cell:Vector2i = tile_numbers.find_key(id)
		cells.erase(lake_cell)
		tile_numbers.erase(lake_cell)
	# Extend Lantern Glen's terrain to its four meadow neighbors.
	for id in [244,245,267,269]:
		cells[tile_numbers.find_key(id)] = cells[tile_numbers.find_key(268)]
	build_trails()
	if "--overview" in OS.get_cmdline_user_args():
		zoom_factor = 0.0
	for id in VILLAGES:
		var title := (VILLAGES[id] as Texture2D).resource_path.get_file().get_basename().replace("-", " ").capitalize()
		town_names[id] = title.substr(3) if title.left(2).is_valid_int() else title
		town_points[id] = pos(tile_numbers.find_key(id))
	for layer in [sea,board]:
		layer.show_behind_parent = true
		add_child(layer)
	var water := ShaderMaterial.new()
	water.shader = preload("res://sea.gdshader")
	water.set_shader_parameter("coast",coast_texture())
	sea.material = water
	sea.draw.connect(draw_sea)
	brush = make_brush()
	grain = tile_grain()
	cache_ground()
	board.add_child(details)
	details.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	details.draw.connect(draw_land)
	get_viewport().size_changed.connect(layout)
	layout()

func cache_ground():
	# Only the static ground and road marks are rasterized. Landmarks and
	# labels stay at native resolution as the camera moves and zooms.
	var cache := SubViewport.new()
	cache.size = Vector2i(2700,2810)
	cache.transparent_bg = true
	cache.disable_3d = true
	cache.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(cache)
	cache.add_child(terrain_layer)
	terrain_layer.position = Vector2(cache.size)*0.5
	terrain_layer.scale = Vector2.ONE*1.25
	terrain_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	terrain_layer.draw.connect(draw_ground)
	var surface := Sprite2D.new()
	surface.texture = cache.get_texture()
	surface.scale = Vector2.ONE/1.25
	surface.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	board.add_child(surface)

func add_hex(cell:Vector2i,kind:String):
	assert(not cells.has(cell))
	cells[cell] = kind
	tile_numbers[cell] = cells.size()

func layout():
	var view := get_viewport_rect().size.max(Vector2.ONE)
	var overview := minf(view.x/2160.0,view.y/2248.0)
	var close := maxf(view.x,view.y)/930.0
	close = minf(close,minf(view.x/490.0,view.y/400.0))
	var normal:=maxf(overview,close*zoom_factor)
	zoom_factor = normal/close
	scale_board=normal
	focus = player_point()
	if revealing:
		var closeup:=maxf(normal,minf(view.x,view.y)/265.0)
		scale_board=lerpf(normal,closeup,reveal_focus)
		var limit:=(Vector2(1080,1124)-view/(2*normal)).max(Vector2.ZERO)
		focus=focus.clamp(-limit,limit).lerp(pos(tile_numbers.find_key(BRIDGE)),reveal_focus)
	board.scale = Vector2.ONE*scale_board
	sea.queue_redraw()
	update_view()
	queue_redraw()

func player_point() -> Vector2:
	return pos(current) if route.is_empty() else pos(current).lerp(pos(route[0]),phase)

func update_view():
	var view := get_viewport_rect().size.max(Vector2.ONE)
	var limit := (Vector2(1080,1124)-view/(2*scale_board)).max(Vector2.ZERO)
	var target:=focus if revealing else focus.clamp(-limit,limit)
	var next_center := view/2-target*scale_board
	if center!=next_center: sea.queue_redraw()
	center = next_center
	board.position = center
	hover = destination_at(pointer) if pointer.is_finite() else NONE

func destination_at(screen:Vector2) -> Vector2i:
	for id in town_labels:
		if town_labels[id].has_point(screen):
			return tile_numbers.find_key(id)
	var point := (screen-center)/scale_board
	for id in town_points:
		if not fog_lifted and id in FOG: continue
		var sprite:Texture2D = VILLAGES[id]
		var area := village_bounds(town_points[id],sprite)
		if not area.has_point(point): continue
		if not town_masks.has(id):
			var mask := BitMap.new()
			mask.create_from_image_alpha(sprite.get_image(),0.3)
			town_masks[id] = mask
		if town_masks[id].get_bitv(Vector2i((point-area.position)/area.size*sprite.get_size())):
			return tile_numbers.find_key(id)
	return pick(screen)

func pos(cell:Vector2i) -> Vector2:
	return Vector2((cell.x-12+0.5*(cell.y&1))*DX,(cell.y-12)*R*1.5)

func pick(screen:Vector2) -> Vector2i:
	var pt := (screen-center)/scale_board
	var row := pt.y/(R*1.5)+12.0
	for y in range(floori(row),floori(row)+2):
		var cell := Vector2i(roundi(pt.x/DX+12.0-0.5*(y&1)),y)
		if not cells.has(cell): continue
		var d := (pt-pos(cell)).abs()
		if d.x<=DX/2 and d.y+d.x/sqrt(3.0)<=R:
			return cell
	return NONE

func is_zone(cell:Vector2i)->bool:
	if trail_cells.has(cell) or not walkable(cell): return false
	var id:int=tile_numbers[cell]
	return not VILLAGES.has(id) and id not in [BRIDGE,CHANNEL_BRIDGE,SLIME_BRIDGE]

func walkable(cell:Vector2i, laying_road := false) -> bool:
	if not cells.has(cell): return false
	var id:int = tile_numbers[cell]
	if not laying_road:
		if id==CARAVAN_HEX and not caravan_cleared: return false
		if id==PUMPKIN_HEX and not pumpkin_cleared: return false
		if id==FROST_ORB_HEX: return false
		if id==BRIDGE and not bridge_repaired: return false
		if not fog_lifted and id in FOG: return false
		if id==SHORE_ROCKS and not shore_rocks_cleared: return false
		if id==ROCKFALL_HEX and not rocks_cleared: return false
	if id in SLIME_RIVER: return id==SLIME_BRIDGE
	if id in CROW_RIDGE or id in IRON_FENCE or (id==IRON_GATE and gate_locked): return false
	return id not in RIDGE and id not in VIOLET_RIDGE and id not in SAPPHIRE_RIDGE and (id not in RIVER or id == BRIDGE)

func bridge_edge(a:Vector2i,b:Vector2i) -> bool:
	if tile_numbers[a]==SLIME_BRIDGE: return tile_numbers[b] in [361,397]
	if tile_numbers[b]==SLIME_BRIDGE: return tile_numbers[a] in [361,397]
	if tile_numbers[a]==CHANNEL_BRIDGE: return tile_numbers[b] in [388,390]
	if tile_numbers[b]==CHANNEL_BRIDGE: return tile_numbers[a] in [388,390]
	return true

# Search by hex distance along walkable paths. Only the destination is needed.
func nearest_village(start:Vector2i)->int:
	var seen:={start:true}
	var frontier:Array[Vector2i]=[start]
	while not frontier.is_empty():
		var next:Array[Vector2i]=[]
		var found:={}
		for cell in frontier:
			var side:=cell.y&1
			for delta in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i(side-1,-1),Vector2i(side,-1),Vector2i(side-1,1),Vector2i(side,1)]:
				var neighbor:Vector2i=cell+delta
				if seen.has(neighbor) or not walkable(neighbor) or not bridge_edge(cell,neighbor): continue
				seen[neighbor]=true
				var id:int=tile_numbers[neighbor]
				if VILLAGES.has(id): found[id]=true
				else: next.append(neighbor)
		# Keep the original village order when multiple towns are equally close.
		if not found.is_empty():
			for id in VILLAGES:
				if found.has(id): return id
		frontier=next
	return -1

func path(start:Vector2i,target:Vector2i,laying_road := false) -> Array[Vector2i]:
	var result:Array[Vector2i] = []
	if not walkable(target,laying_road) or target==start: return result
	var previous := {start:NONE}
	var depth := {start:0}
	var elapsed := {start:0.0}
	var frontier := [start]
	var index := 0
	while index<frontier.size():
		var cell:Vector2i = frontier[index]
		if cell==target: break
		index += 1
		var hops:int = depth[cell]+1
		var side := cell.y&1
		for delta in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i(side-1,-1),Vector2i(side,-1),Vector2i(side-1,1),Vector2i(side,1)]:
			var neighbor:Vector2i = cell+delta
			if depth.get(neighbor,hops)<hops: continue
			if not walkable(neighbor,laying_road) or not bridge_edge(cell,neighbor): continue
			# Finish the previous BFS layer before deciding among equally short routes.
			var time:float = elapsed[cell]+step_duration(cell,neighbor)
			if time+0.000001>=elapsed.get(neighbor,INF): continue
			if not previous.has(neighbor): frontier.append(neighbor)
			previous[neighbor] = cell
			depth[neighbor] = hops
			elapsed[neighbor] = time
	if previous.has(target):
		while target!=start:
			result.push_front(target)
			target = previous[target]
	return result

func move_to(target:Vector2i):
	if not walkable(target): return
	hint = false
	if route.is_empty():
		route = path(current,target)
		if current==target and VILLAGES.has(tile_numbers[current]):
			town_arrived.emit(tile_numbers[current])
	else:
		# Finish the current edge before turning, even on a rapid second click.
		var next := route[0]
		var redirected := path(next,target)
		if redirected.is_empty() and target!=next: return
		route = redirected
		route.push_front(next)

func _unhandled_input(event):
	if revealing: return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_N:
		numbered = not numbered
		return
	if event is InputEventMouseMotion:
		pointer = event.position
	elif event is InputEventMouseButton and event.pressed:
		pointer = event.position
		match event.button_index:
			MOUSE_BUTTON_LEFT: move_to(destination_at(pointer))
			MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
				zoom_factor = minf(1.6,zoom_factor*(1.2 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.2))
				layout()

func step_duration(a:Vector2i,b:Vector2i) -> float:
	var link := Vector2i(tile_numbers[a],tile_numbers[b])
	return STEP if trail_links.has(link) else STEP*2.0

func _process(delta):
	clock += delta
	if revealing:
		layout()
		return
	var remaining:float = delta
	while remaining>0 and not route.is_empty():
		traveler.facing = pos(route[0])-pos(current)
		var duration := step_duration(current,route[0])
		var needed := (1.0-phase)*duration
		if remaining+0.00000001<needed:
			phase += remaining/duration
			break
		remaining -= needed
		current = route.pop_front()
		phase = 0.0
		if route.is_empty() and VILLAGES.has(tile_numbers[current]):
			town_arrived.emit(tile_numbers[current])
	focus = focus.lerp(player_point(),1.0-exp(-12.0*delta))
	if focus.distance_squared_to(player_point())<0.0001: focus = player_point()
	update_view()
	queue_redraw()

func hex(p:Vector2,ratio:float=1.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	for v in ring: points.append(p+v*ratio)
	return points

func rim(p:Vector2,color:Color,width:float,ratio:float,canvas:Node2D=self):
	var line := hex(p,ratio)
	line.append(line[0])
	canvas.draw_polyline(line,color,width,true)

func make_brush() -> ImageTexture:
	var image := Image.create(64,64,false,Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var r := Vector2(x-31.5,y-31.5).length()
			image.set_pixel(x,y,Color(1,1,1,clampf(32-r,0,1)))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func oval(p:Vector2,s:Vector2,color:Color,canvas:Node2D=self):
	if canvas!=self:
		canvas.draw_texture_rect(brush,Rect2(p-s,s*2),false,color)
		return
	var points := PackedVector2Array()
	for i in 20: points.append(p+Vector2.from_angle(i*TAU/20)*s)
	canvas.draw_colored_polygon(points,color)

const ART := preload("res://terrain.png")
const PALETTE := {
	"g":"96c75b","f":"6caa49","b":"f7d483","r":"d87c50","m":"c35f3e",
	"s":"e4f5ff","n":"bedff6","p":"f7c44c","w":"efad34","v":"623544",
	"l":"664354","a":"a775dc","c":"4a99ed","t":"91a734","e":"8a4561",
}
var grain:ImageTexture

# A softly bevelled, mottled tile face shared by every terrain color.
func tile_grain() -> ImageTexture:
	var img := Image.create(168,192,false,Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.043
	noise.fractal_octaves = 4
	for y in 192:
		for x in 168:
			var u := (x-83.5)/84
			var v := (y-95.5)/96
			var edge := maxf(absf(u),absf(v)+absf(u)*0.5)
			if edge>1: continue
			var light := 0.90-0.045*u-0.085*v+noise.get_noise_2d(x,y)*0.13
			light += noise.get_noise_2d(x*6,y*6)*0.045
			if edge>0.935: light -= (v+0.45*u)*0.16
			img.set_pixel(x,y,Color(light,light,light))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func prop(p:Vector2,id:int,size:float,canvas:Node2D=details):
	var row := id>>2
	var column := id%4
	var cuts := [0,315,617,923,1254]
	var source := Rect2(column*313.5+3,cuts[row]+3,307.5,cuts[row+1]-cuts[row]-6)
	var extent := Vector2(size,size*source.size.y/source.size.x)
	var foot := p+Vector2(2,extent.y*0.34)
	oval(foot,Vector2(size*0.42,size*0.095),Color("25153152"),canvas)
	oval(foot,Vector2(size*0.30,size*0.065),Color("23142442"),canvas)
	canvas.draw_texture_rect_region(ART,Rect2(p-extent/2,extent),source)

func ground(cell:Vector2i):
	var p := pos(cell)
	var id:int = tile_numbers[cell]
	if id in RIVER or id in SLIME_RIVER:
		water_hex(p,id)
		return
	var kind:String = cells[cell]
	if id in RIDGE and kind not in ["s","n"]: kind="r"
	if id in VIOLET_RIDGE: kind="a"
	if id in SAPPHIRE_RIDGE: kind="c"
	if id in CROW_RIDGE: kind="e"
	rng.seed=424+id*67
	var tone := Color(PALETTE[kind.to_lower()])
	if not walkable(cell,true) and id not in SLIME_RIVER: tone=tone.darkened(0.24)
	var base := tone.lerp(Color("291c31"),0.51)
	terrain_layer.draw_colored_polygon(hex(p,1.006),base)
	var surface := tone.lerp(Color("ffdd87"),rng.randf_range(0,0.075))
	terrain_layer.draw_texture_rect(grain,Rect2(p-Vector2(DX,96)*0.489,Vector2(DX,96)*0.978),false,surface*Color(1.09,1.09,1.09))
	for i in 9:
		var q := p+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(16,36)
		oval(q,Vector2(rng.randf_range(1,3),1.1),Color("fff6bb62") if i%2 else Color("301b3934"),terrain_layer)
		if kind in ["f","g","w","p"] and i%3==0:
			for side in [-1,1]:
				terrain_layer.draw_line(q,q+Vector2(2*side,-rng.randf_range(2,5)),base.lightened(0.12),1.2,true)

func landscape(cell:Vector2i):
	var p := pos(cell)
	var id:int = tile_numbers[cell]
	if id in RIVER or id in SLIME_RIVER or id in IRON_FENCE or id==IRON_GATE or VILLAGES.has(id): return
	var kind:String=cells[cell]
	if id==FROST_ORB_HEX:
		oval(p+Vector2(0,26),Vector2(34,9),Color("25235066"),details)
		details.draw_texture_rect(FROST_ORB,Rect2(p-Vector2(42,54),Vector2(84,84)),false)
		return
	var mountain := -1
	if id in RIDGE: mountain=5 if kind in ["s","n"] else 4
	elif id in VIOLET_RIDGE: mountain=6
	elif id in SAPPHIRE_RIDGE: mountain=7
	elif id in CROW_RIDGE: mountain=8
	rng.seed=703+id*199
	if mountain>=0:
		prop(p+Vector2(0,-9),mountain,rng.randf_range(85,93))
		return
	if trail_cells.has(cell):
		if kind in ["f","w"]:
			var verge := Vector2(0,-29) if id in [175,204,227,492] else Vector2(27,-4)
			prop(p+verge,3 if kind=="w" else 0,29)
		return
	var accent := p+Vector2(rng.randf_range(-16,16),rng.randf_range(-14,9))
	match kind:
		"g":
			if id==267 or rng.randf()<0.39: prop(accent,2,rng.randf_range(16,29))
		"f": prop(p+Vector2(0,-7),0 if rng.randf()<0.68 else 1,rng.randf_range(52,70))
		"m","n": prop(p+Vector2(0,-5),4 if kind=="m" else 5,46)
		"s":
			if rng.randf()<0.2: prop(accent,5,24)
		"w": prop(p+Vector2(0,-4),3,rng.randf_range(46,58))
		"p":
			if rng.randf()<0.24: prop(accent,3,22)
		"r","l":
			if rng.randf()<0.48: prop(accent,15,rng.randf_range(19,32))
		"A","C": prop(p+Vector2(0,-5),12 if kind=="A" else 13,55)
		"a","c":
			if rng.randf()<0.46: prop(accent,12 if kind=="a" else 13,22)
		"v": prop(p,9,rng.randf_range(46,62))
		"T": prop(p,10,58)
		"t":
			if rng.randf()<0.29: prop(accent,10,24)
		"E": prop(p+Vector2(0,-6),11,65)
		"e":
			if rng.randf()<0.35: prop(accent,15,26)
		"b":
			if id not in [278,284] and rng.randf()<0.52: prop(accent,14,26)


# Bake distance to the exposed coast at four world units per texel.
# Only edge hexes contribute. The bridge across open water has no shoreline.
func coast_texture() -> ImageTexture:
	const SIZE := 704
	const REACH := 56
	var stamps := {}
	var coast := PackedByteArray()
	coast.resize(SIZE*SIZE)
	coast.fill(255)
	var land := cells.duplicate()
	land.erase(tile_numbers.find_key(CHANNEL_BRIDGE))
	for cell in land:
		var side:int = cell.y&1
		var exposed := false
		for delta in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i(side-1,-1),Vector2i(side,-1),Vector2i(side-1,1),Vector2i(side,1)]:
			if not land.has(cell+delta):
				exposed = true
				break
		if not exposed: continue
		var origin := (pos(cell)+Vector2(0,7))*0.25+Vector2.ONE*(SIZE/2-0.5)
		# Y always has the same fraction on this grid. Reuse four quarter-texel
		# X offsets instead of recomputing the edge distance at every stamp.
		var x0 := floori(origin.x)
		var key := roundi((origin.x-x0)*4)
		if not stamps.has(key):
			stamps[key]=coast_stamp(key*0.25,origin.y-floorf(origin.y),REACH)
		var stamp:PackedByteArray = stamps[key]
		var index := 0
		for y in range(int(origin.y)-REACH,int(origin.y)+REACH):
			var first := y*SIZE+x0-REACH
			for x in range(first,first+REACH*2):
				if stamp[index]<coast[x]: coast[x]=stamp[index]
				index+=1
	return ImageTexture.create_from_image(Image.create_from_data(SIZE,SIZE,false,Image.FORMAT_R8,coast))

func coast_stamp(cx:float,cy:float,reach:int) -> PackedByteArray:
	var stamp := PackedByteArray()
	for y in range(-reach,reach):
		var dy := absf(y-cy)
		for x in range(-reach,reach):
			var dx := absf(x-cx)
			var u := dx*0.5+dy*0.8660254
			var v := absf(dx*0.8660254-dy*0.5)
			if dx>u:
				u=dx
				v=dy
			var a := maxf(0,u-10.392305)
			var b := maxf(0,v-6)
			stamp.append(mini(255,roundi(sqrt(a*a+b*b)*6)))
	return stamp

func draw_sea():
	var view := get_viewport_rect().size.max(Vector2.ONE)
	sea.draw_set_transform(center,0,Vector2.ONE*scale_board)
	sea.draw_rect(Rect2(-center/scale_board,view/scale_board).grow(2),Color.WHITE)

func draw_ground():
	var land := cells.keys()
	land.erase(tile_numbers.find_key(CHANNEL_BRIDGE))
	for cell in land:
		terrain_layer.draw_colored_polygon(hex(pos(cell)+Vector2(0,9),1.015),Color("734937"))
	for cell in land:
		terrain_layer.draw_colored_polygon(hex(pos(cell)+Vector2(0,6)),Color("bb844a"))
	for cell in land: ground(cell)
	draw_dirt_paths()

func draw_land():
	var land := cells.keys()
	land.erase(tile_numbers.find_key(CHANNEL_BRIDGE))
	land.sort_custom(func(a,b): return a.y<b.y)
	for cell in land: landscape(cell)
	for crossing in [BRIDGE,SLIME_BRIDGE,CHANNEL_BRIDGE]:
		draw_crossing(crossing)
	for id in IRON_FENCE:
		draw_iron(pos(tile_numbers.find_key(id)),false)
	if gate_locked:
		draw_iron(pos(tile_numbers.find_key(IRON_GATE)),true)
	if not caravan_cleared:
		var wreck := pos(tile_numbers.find_key(CARAVAN_HEX))
		oval(wreck+Vector2(0,13),Vector2(39,15),Color("45262066"),details)
		draw_obstacle(0,wreck-Vector2(0,10),86)
	if not pumpkin_cleared:
		var patch := pos(tile_numbers.find_key(PUMPKIN_HEX))
		oval(patch+Vector2(0,18),Vector2(35,12),Color("69371e70"),details)
		draw_obstacle(1,patch-Vector2(0,8),79)
	if not rocks_cleared:
		var rocks := pos(tile_numbers.find_key(ROCKFALL_HEX))
		draw_obstacle(2,rocks-Vector2(0,6),72)
	if not shore_rocks_cleared:
		draw_obstacle(2,pos(tile_numbers.find_key(SHORE_ROCKS))-Vector2(0,5),67)
	for cell in cells:
		var number:int = tile_numbers[cell]
		if VILLAGES.has(number) and (fog_lifted or number not in FOG):
			draw_village(pos(cell),VILLAGES[number])
	if not fog_lifted: draw_saltwind_clouds()

func draw_obstacle(index:int, at:Vector2, width:float):
	var region:Rect2 = OBSTACLE_REGIONS[index]
	var extent := region.size*(width/region.size.x)
	details.draw_texture_rect_region(OBSTACLES,Rect2(at-extent*0.5,extent),region)

func draw_saltwind_clouds():
	rng.seed = 482
	for id in FOG:
		var at := pos(tile_numbers.find_key(id))
		draw_obstacle(7,at+Vector2(0,-9),164)
	for id in FOG:
		var at := pos(tile_numbers.find_key(id))
		var drift := Vector2(rng.randf_range(-11,11),rng.randf_range(4,15))
		draw_obstacle(6+rng.randi_range(0,2),at+drift,rng.randf_range(145,193))

const TRAIL_TOWNS := [268,147,262,72,226]
const REGIONAL_TRAILS := [
	[147,86], [72,3], [72,101], [226,210], [210,326], [262,329]
]
var trail_cells := {}
var trail_links := {}
var trail_branches := []

func build_trails():
	trail_cells.clear()
	trail_links.clear()
	trail_branches.clear()
	var connections := []
	for town in TRAIL_TOWNS:
		connections.append([155,town])
	connections.append_array(REGIONAL_TRAILS)
	var painted := {}
	for pair in connections:
		var start:Vector2i = tile_numbers.find_key(pair[0])
		# Keep the original road under temporary obstacles.
		var steps := path(start,tile_numbers.find_key(pair[1]),true)
		steps.push_front(start)
		for cell in steps: trail_cells[cell]=true
		# Shared segments can run in either direction at a junction.
		var branch:Array[Vector2i] = [start]
		for i in range(1,steps.size()):
			var a:int = tile_numbers[steps[i-1]]
			var b:int = tile_numbers[steps[i]]
			var edge := Vector2i(mini(a,b),maxi(a,b))
			if painted.has(edge):
				if branch.size()>1: trail_branches.append(branch)
				branch = [steps[i]]
			else:
				branch.append(steps[i])
				painted[edge]=true
		if branch.size()>1: trail_branches.append(branch)
	# Register speed bonuses only after laying out all branches.
	for steps in trail_branches:
		for i in range(1,steps.size()):
			var link := Vector2i(tile_numbers[steps[i-1]],tile_numbers[steps[i]])
			trail_links[link]=true
			trail_links[Vector2i(link.y,link.x)]=true

func draw_dirt_paths():
	var samples := PackedVector2Array()
	var widths := PackedFloat32Array()
	var stones := []
	for steps in trail_branches:
		sample_trail(steps,samples,widths,stones)
	# Paint each layer across the entire network so junctions have no seams.
	var under_bridge := pos(tile_numbers.find_key(BRIDGE))
	for layer in [[3.0,"8462373d"],[1.0,"996735"],[-0.6,"c28b4d"],[-2.2,"e4b671"]]:
		for i in samples.size():
			if samples[i].distance_squared_to(under_bridge)<32*32: continue
			oval(samples[i],Vector2.ONE*(widths[i]+layer[0]),Color(layer[1]),terrain_layer)
	for stone in stones:
		var q:Vector2=stone[0]
		if q.distance_squared_to(under_bridge)<32*32: continue
		var size:float=stone[1]
		var shade:Color=stone[2]
		oval(q,Vector2(size*1.3,size),shade,terrain_layer)
		oval(q-Vector2(0,size*0.55),Vector2(size,size*0.68),shade.lightened(0.43),terrain_layer)

func sample_trail(steps:Array[Vector2i],samples:PackedVector2Array,widths:PackedFloat32Array,stones:Array):
	var start_id:int = tile_numbers[steps[0]]
	var first := samples.size()
	var curve := Curve2D.new()
	for i in steps.size():
		var tangent := (pos(steps[mini(i+1,steps.size()-1)])-pos(steps[maxi(i-1,0)]))*0.18
		if tile_numbers[steps[i]]==BRIDGE:
			# Curve onto the landings and stay centered on the north-south deck.
			var approach := Vector2.DOWN*signf(tangent.y)
			for side in [-1,1]:
				curve.add_point(pos(steps[i])+approach*39*float(side),-approach*16,approach*16)
		else:
			curve.add_point(pos(steps[i]),-tangent,tangent)
	var length := int(curve.get_baked_length())
	var noise := FastNoiseLite.new()
	noise.seed = start_id
	noise.frequency = 0.13
	for d in range(0,length,2):
		var frame := curve.sample_baked_with_rotation(d)
		samples.append(frame.origin+frame.y*noise.get_noise_2d(d*0.23,0)*5)
		widths.append(9+noise.get_noise_2d(d*0.45,10)*2.5)
	rng.seed = start_id
	for d in range(6,length-4,3):
		var frame := curve.sample_baked_with_rotation(d)
		var offset := rng.randf_range(-13,13)
		var q := samples[first+d/2]+frame.y*offset
		var edge := absf(offset)>8
		var shade := Color("956437") if edge else Color("bb8149")
		var size := rng.randf_range(0.7,2.0) if edge else rng.randf_range(0.5,1.4)
		stones.append([q,size,shade])

func draw_iron(p:Vector2,gate:bool):
	var ink := Color("111622")
	var steel := Color("55627a")
	var glint := Color("a5b6c2")
	var brass := Color("ffca59")
	var half := DX/2
	details.draw_set_transform(p,0,Vector2.ONE)
	details.draw_rect(Rect2(-half,9,DX,9),Color("160f2077"))
	for i in range(-3,4):
		var x := i*10.5
		var top := -20.0-(16-absf(x)*0.45 if gate else 0.0)
		details.draw_line(Vector2(x,top),Vector2(x,13),ink,6)
		details.draw_line(Vector2(x-1,top),Vector2(x-1,11),glint,1.8)
		var tip := Vector2(x,top-8)
		details.draw_colored_polygon([tip,Vector2(x-5,top+3),Vector2(x+5,top+3)],ink)
		details.draw_colored_polygon([tip,Vector2(x-4,top+1),Vector2(x,top-1)],brass if gate else glint)
	for y in [-13,8]:
		details.draw_rect(Rect2(-half,y-3,DX,7),ink)
		details.draw_rect(Rect2(-half,y-2,DX,3),steel)
		details.draw_line(Vector2(-half,y-2),Vector2(half,y-2),glint,1)
	for side in [-1,1]:
		var x:float = side*half
		details.draw_rect(Rect2(x-5,-26,10,42),ink)
		details.draw_rect(Rect2(x-3,-25,5,38),steel)
		for y in [-25,12]:
			details.draw_rect(Rect2(x-7,y-3,14,7),ink)
			details.draw_rect(Rect2(x-6,y-2,12,3),brass if gate else glint)
	if gate:
		details.draw_circle(Vector2(0,-5),19,ink)
		details.draw_arc(Vector2(0,-10),8,PI,TAU,20,brass,4,true)
		details.draw_rect(Rect2(-12,-10,24,18),Color("c17a25"))
		details.draw_rect(Rect2(-11,-10,22,15),brass)
		details.draw_circle(Vector2(0,-4),3,ink)
		details.draw_rect(Rect2(-2,-4,4,7),ink)
	details.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

const BANKS := preload("res://banks.png")


func shoreline(p:Vector2,id:int,width:float):
	var cell := BANKS.get_size()/Vector2(4,2)
	var src := Rect2(Vector2(id%4,id>>2)*cell+Vector2(6,6),cell-Vector2(12,12))
	var size := Vector2.ONE*width
	oval(p+Vector2(1,width*0.21),Vector2(0.43,0.11)*width,Color("17212b66"),terrain_layer)
	terrain_layer.draw_texture_rect_region(BANKS,Rect2(p-size/2,size),src)

func water_hex(p:Vector2,id:int):
	var slime := id in SLIME_RIVER
	var deep := Color("113b36") if slime else Color("13516b")
	var surface := Color("13ad74") if slime else Color("34b3e5")
	var light := Color("aaff88") if slime else Color("a3f9ff")
	terrain_layer.draw_colored_polygon(hex(p,1.006),deep)
	terrain_layer.draw_texture_rect(grain,Rect2(p-Vector2(DX,96)*0.488,Vector2(DX,96)*0.976),false,surface)
	rim(p,Color(light,0.55),1.5,0.937,terrain_layer)
	if slime:
		for row in range(-1,2):
			var ripple := PackedVector2Array()
			for x in range(-25,26,2):
				var y := row*16.0+sin(x*0.22+id+row)*2.1
				ripple.append(p+Vector2(x,y))
			terrain_layer.draw_polyline(ripple,Color("05635180"),4,true)
			terrain_layer.draw_polyline(ripple.slice(4+row*3,18+row*3),Color("8dffb3cf"),1.6,true)
	rng.seed = id*277
	for i in 8:
		var q := p+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(7,32)
		if slime:
			var r := rng.randf_range(1.7,4.1)
			terrain_layer.draw_circle(q,r,deep)
			terrain_layer.draw_circle(q+Vector2.UP,r*0.8,Color("ceff50"))
			terrain_layer.draw_circle(q-Vector2.ONE,0.9,Color.WHITE)
		else:
			var w := rng.randf_range(2.5,6.0)
			terrain_layer.draw_polyline([q-Vector2(w,0),q+Vector2(0,1),q+Vector2(w,0)],Color(light,0.77),1.4,true)
	if id==68: shoreline(p+Vector2(-9,0),7,32)
	if id in [455,49,75]: shoreline(p+Vector2(0,-29),0,29)
	if id in [69,52,77]: shoreline(p+Vector2(0,28),2,25)
	if id in [379,362]: shoreline(p+Vector2(0,-26),4,30)

# Decks are defined along their actual approach vectors. Posts remain upright.
func draw_crossing(id:int):
	var p := pos(tile_numbers.find_key(id))
	var along := Vector2.DOWN
	var width := 21.0
	var span := 49.0
	var count := 11
	var timber := Color("c37937")
	var metal := Color("ffc65c")
	if id==CHANNEL_BRIDGE:
		along=Vector2.RIGHT
		width=17
		span=47
		count=13
		timber=Color("b66b36")
		metal=Color("87d9e6")
	elif id==SLIME_BRIDGE:
		along=(pos(tile_numbers.find_key(397))-pos(tile_numbers.find_key(361))).normalized()
		width=18
		span=46
		count=10
		timber=Color("ae6237")
		metal=Color("ccd77c")
	var across := along.orthogonal()
	var ink := Color("43231d")
	var stride := 2*span/count
	if id==BRIDGE and (not bridge_repaired or reveal_pending):
		draw_obstacle(4,p,53)
		return
	rng.seed=id
	for i in count:
		var mid := p+along*((i+0.5)*stride-span)
		var flare := absf((i+0.5)*2.0/count-1.0)
		var w := width+(7*flare*flare if id==BRIDGE else 0.0)
		var x := across*w
		var y := along*(stride/2)
		var plank := timber.lightened(rng.randf_range(0.0,0.18))
		details.draw_colored_polygon([mid-x-y,mid+x-y,mid+x+y,mid-x+y],ink)
		x-=across*1.5
		y-=along*0.8
		details.draw_colored_polygon([mid-x-y,mid+x-y,mid+x+y,mid-x+y],plank)
		details.draw_line(mid-x-y,mid+x-y,plank.lightened(0.42),1.5,true)
		details.draw_line(mid-x+y,mid+x+y,plank.darkened(0.3),1.5,true)
		var grain_at := mid+along*rng.randf_range(-1,1)
		details.draw_line(grain_at-x*0.65,grain_at+x*rng.randf_range(-0.1,0.64),Color("7d3e236f"),1,true)
		for side in [-1,1]:
			details.draw_circle(mid+across*(w-6)*float(side),1.1,ink)
	for side in [-1,1]:
		var rail := p+across*width*float(side)
		var length := span-10 if id==BRIDGE else span-4
		var rail_color := Color("775139") if id==SLIME_BRIDGE else Color("8c4824")
		for offset in [-1,1]:
			var edge := rail+along*length*float(offset)
			var bend := rail.lerp(edge,0.5)
			if id==CHANNEL_BRIDGE: bend.y+=3
			var line := PackedVector2Array([rail,bend,edge])
			details.draw_polyline(line,ink,6,true)
			details.draw_polyline(line,rail_color,4,true)
			details.draw_polyline(line,metal,1.45,true)
		for index in [-1,0,1]:
			var post := rail+along*length*float(index)
			if id==SLIME_BRIDGE:
				details.draw_rect(Rect2(post-Vector2(4,5),Vector2(8,10)),ink)
				details.draw_rect(Rect2(post-Vector2(3,4),Vector2(6,6)),metal)
			else:
				details.draw_circle(post,5.5,ink)
				details.draw_circle(post-Vector2(0,1),4,metal)
				details.draw_circle(post-Vector2(0,1),2.4,rail_color)
				details.draw_circle(post-Vector2(1,2),1.4,Color("ffe4a2"))


func village_bounds(town:Vector2, sprite:Texture2D) -> Rect2:
	var extent := sprite.get_size()*(126.0/sprite.get_width())
	return Rect2(town-extent/2-Vector2(0,12),extent)

func draw_village(town:Vector2, sprite:Texture2D):
	oval(town+Vector2(0,32),Vector2(51,16),Color("254d455c"),details)
	details.draw_texture_rect(sprite,village_bounds(town,sprite),false)

# Dust blooms over the old span, then drifts apart to reveal the new deck.
func draw_repair_dust():
	var origin:=pos(tile_numbers.find_key(BRIDGE))
	for i in 18:
		var t:=clampf((dust_phase-0.025*(i%6))/0.875,0.0,1.0)
		var alpha:=smoothstep(0.0,0.18,t)*(1.0-smoothstep(0.36,0.98,t))
		if alpha<=0: continue
		var dir:=Vector2.from_angle(i*2.4)
		var at:=origin+dir*Vector2(22,43)*(0.32+t*1.7)-Vector2(0,28*t*t)
		var radius:=(13.0+i%5)*smoothstep(0.0,0.22,t)*(1.0+t*0.22)
		draw_circle(at,radius,Color(0.75,0.54,0.31,alpha*0.76))
		draw_circle(at-Vector2(1,3),radius*0.93,Color(1.0,0.89,0.68,alpha*0.94))
		if t>0.4:
			var spark:=at+dir*13.0
			var length:=sin((t-0.4)*PI/0.6)*4.0
			draw_line(spark-Vector2.UP*length,spark+Vector2.UP*length,Color("fff6c5"),1.5,true)
			draw_line(spark-Vector2.RIGHT*length,spark+Vector2.RIGHT*length,Color("fff6c5"),1.5,true)

func _draw():
	var view := get_viewport_rect().size.max(Vector2.ONE)
	draw_set_transform(center,0,Vector2.ONE*scale_board)
	var p := player_point()
	if route.is_empty() and (preview_start!=current or preview_target!=hover):
		preview = path(current,hover)
		preview_start = current
		preview_target = hover
	var trail := route if not route.is_empty() else preview
	var last := p
	for cell in trail:
		var next := pos(cell)
		for i in range(1,5):
			var point := last.lerp(next,i/4.0)
			draw_texture_rect(brush,Rect2(point-Vector2.ONE*4.7,Vector2.ONE*9.4),false,Color("275044bb"))
			draw_texture_rect(brush,Rect2(point-Vector2.ONE*2.8,Vector2.ONE*5.6),false,Color("fff6c6"))
		last = next
	if not trail.is_empty():
		var target := pos(trail.back())
		draw_colored_polygon(hex(target,0.93),Color("ffdb6650"))
		rim(target,GOLD,4,0.9)
		draw_arc(target,11+sin(clock*5)*1.5,0,TAU,32,Color("fffacb"),3,true)
	elif hint:
		rim(p,Color("fffae6"),3,0.92)
	if hover!=NONE and (not walkable(hover) or (route.is_empty() and hover!=current and preview.is_empty())):
		rim(pos(hover),Color("ff9674"),4,0.93)
		for side in [-1,1]:
			var arm := Vector2(10,10*side)
			draw_line(pos(hover)-arm,pos(hover)+arm,Color("fff1ce"),5,true)
	elif hover!=NONE and not route.is_empty() and hover!=route.back():
		rim(pos(hover),Color("ffffffaa"),2,0.9)
	if dust_phase>0.0 and dust_phase<1.0: draw_repair_dust()
	draw_town_names(view)
	traveler.paint(self,center+p*scale_board,scale_board*1.28,not route.is_empty(),phase,clock)
	if revealing: return
	if numbered:
		draw_numbers(view)
	elif hint:
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		var label := "Choose a hex to move" if view.x<410 else "Click to move    /    Scroll to zoom"
		var width := ThemeDB.fallback_font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+36
		draw_rect(Rect2((view.x-width)/2,view.y-55,width,38),Color("102c3eee"))
		draw_string(ThemeDB.fallback_font,Vector2(0,view.y-30),label,HORIZONTAL_ALIGNMENT_CENTER,view.x,16,Color("d6f7ef"))

func draw_town_names(view:Vector2):
	town_labels.clear()
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	var font := ThemeDB.fallback_font
	var px := clampi(roundi(scale_board*18),11,22)
	for number in VILLAGES:
		if not fog_lifted and number in FOG: continue
		var town:Vector2 = town_points[number]
		var anchor := (center+(town+Vector2(0,45))*scale_board).round()
		if not Rect2(Vector2.ZERO,view).grow(100).has_point(anchor): continue
		var title:String = town_names[number]
		var width := ceilf(font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)+16
		var h := px+6
		var delta := center+player_point()*scale_board-anchor
		var clearance := width/2+24*scale_board
		if delta.y>0 and delta.y<40*scale_board+h/2 and absf(delta.x)<clearance:
			anchor.x -= roundf(signf(delta.x)*(clearance-absf(delta.x)))
		var panel := Rect2((anchor-Vector2(width,h)/2).round(),Vector2(width,h))
		town_labels[number] = panel
		var left := Vector2(panel.position.x,anchor.y)
		var right := Vector2(panel.end.x,anchor.y)
		var rim_points := PackedVector2Array([panel.position,Vector2(panel.end.x,panel.position.y),right+Vector2(6,0),panel.end,Vector2(panel.position.x,panel.end.y),left-Vector2(6,0),panel.position])
		draw_polyline(rim_points,Color("261627"),4,true)
		draw_colored_polygon(rim_points.slice(0,6),Color("302239"))
		draw_polyline(rim_points,Color("e6b773"),1.5,true)
		for stud in [left,right]: draw_circle(stud,1.5,GOLD)
		draw_string(font,Vector2(panel.position.x,anchor.y+roundf(px*0.35)),title,HORIZONTAL_ALIGNMENT_CENTER,width,px,Color("fff1c2"))

func draw_numbers(view:Vector2):
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	var font := ThemeDB.fallback_font
	var px := clampi(roundi(scale_board*21),10,20)
	var screen := Rect2(Vector2.ZERO,view).grow(32)
	for cell in tile_numbers:
		var anchor := (center+(pos(cell)+Vector2(0,21))*scale_board).round()
		if not screen.has_point(anchor): continue
		var label := str(tile_numbers[cell])
		var at := anchor+Vector2(-30,roundf(px*0.35))
		draw_string_outline(font,at,label,HORIZONTAL_ALIGNMENT_CENTER,60,px,maxi(3,roundi(px*0.28)),Color("102132"))
		draw_string(font,at,label,HORIZONTAL_ALIGNMENT_CENTER,60,px,GOLD if cell==hover else Color.WHITE)
