extends RefCounted

# Transparent equipment sheets use the base atlas dimensions and registration.
# Rows: southeast, east, northeast. Columns: idle, contact, extended stride.
enum Slot { LEGS, CHEST, CLOAK, HEAD }
var female:=false
const FEMALE:=preload("res://walk_female.png")
const BASE:=preload("res://walk_male.png")
const HATS := preload("res://headgear.png")
const STARTER_HATS := preload("res://starter_headgear.png")
const STARTER_ICONS := preload("res://starter_icons.png")
const STARTER_ARMOR := preload("res://starter_armor.png")
const STARTER_STRIDE := preload("res://starter_armor_walk.png")
const STARTER_FIT := [
	[Rect2(-124,-32,233,228),Rect2(-122,-33,235,231),Rect2(-116,-30,235,225)],
	[Rect2(-116,-25,220,231),Rect2(-115,-25,224,234),Rect2(-114,-25,225,230)],
	[Rect2(-129,-24,238,248),Rect2(-132,-23,235,246),Rect2(-123,-24,240,246)]
]
const STARTER_CUTS := [
	[Rect2(58,50,327,323),Rect2(460,50,330,323),Rect2(876,54,334,320)],
	[Rect2(57,430,328,344),Rect2(459,430,335,346),Rect2(875,430,341,346)],
	[Rect2(40,825,354,380),Rect2(440,825,357,380),Rect2(859,825,361,385)]
]
const STARTER_SPLIT := [Vector2(267,221),Vector2(262,607),Vector2(271,997)]
const ITEMS := [
	{"name":"Steel Helm","weight":"Heavy","fit":[Rect2(-163,-76,254,286),Rect2(-163,-79,263,286),Rect2(-135,-77,247,289)]},
	{"name":"Leather Cap","weight":"Medium","fit":[Rect2(-115,-24,219,222),Rect2(-114,-29,225,231),Rect2(-113,-22,222,226)]},
	{"name":"Cloth Hood","weight":"Light","fit":[Rect2(-129,-23,238,242),Rect2(-133,-22,236,238),Rect2(-123,-20,234,236)]}
]
const CUTS := [
	[Rect2(24,5,353,399),Rect2(435,8,365,395),Rect2(880,8,341,397)],
	[Rect2(51,452,335,341),Rect2(466,457,328,339),Rect2(882,455,330,340)],
	[Rect2(29,859,353,359),Rect2(433,860,360,355),Rect2(869,862,355,352)]
]
var head_item := -1

func toggle_head(index:int):
	if index<0 or index>=COUNT: return
	head_item = -1 if index==head_item else index
	equipment[Slot.HEAD] = (atlas(index) if index>=6 else HATS) if head_item>=0 else null
const CENTERS := [233,626,1030]
const FEET := [401,819,1237]
var equipment: Array[Texture2D] = [null,null,null,null]
var facing := Vector2(1,1)

const ARMOR := preload("res://armor.png")
const ARMOR_ICONS := preload("res://armor_icons.png")
const REAR_GREAVES := preload("res://rear_greaves.png")
const STRIDE := preload("res://armor_walk.png")
# Three consecutive IDs per level. Preserve original and starter IDs.
const LEVELS := [4,1,2,3,5,6,7,8,9,10,11,12,13]
const SETS := [
	["Steel","Leather","Cloth"],
	["Rusty Iron","Scrap Hide","Homespun"],
	["Bronze","Rawhide","Linen"],
	["Iron","Deerskin","Wool"],
	["Cobalt","Riverhide","Tideweave"],
	["Verdant","Briarhide","Moss Silk"],
	["Garnet","Red Drake","Rose Silk"],
	["Glacier","Frosthide","Iceweave"],
	["Amethyst","Night Hide","Dusk Silk"],
	["Sunsteel","Lionhide","Sunweave"],
	["Obsidian","Ash Drake","Ember Silk"],
	["Starsteel","Starhide","Star Silk"],
	["Dawn Gold","Sun Dragon","Dawn Silk"]
]
const PIECES := [["Greaves","Pants","Pants"],["Plate","Vest","Tunic"],[],["Helm","Cap","Hood"]]
const COUNT := 39

static func item_name(slot:int,index:int) -> String:
	return SETS[index/3][index%3]+" "+PIECES[slot][index%3]

# Each atlas holds one level. Rows are head, idle body and legs,
# walking body and legs, then independent inventory art.
static func atlas(index:int) -> Texture2D:
	return load("res://gear_%02d.png"%LEVELS[index/3])

static func frame(index:int,view:int,line:int) -> Rect2:
	var center := Vector2(index%3*3+view,line)*176+Vector2(88,88)
	var size := Vector2(160,160)
	if line in [1,2,3,4]:
		var widths := [[114,70,114],[86,58,86],[154,133,154],[158,149,158]]
		size = Vector2(widths[line-1][view],96)
	return Rect2(center-size*0.5,size)

var body_items := [-1,-1]

func selected(slot:int) -> int:
	return head_item if slot==Slot.HEAD else body_items[slot]

func toggle_item(slot:int,index:int):
	if slot==Slot.HEAD:
		toggle_head(index)
	elif slot in [Slot.CHEST,Slot.LEGS] and index>=0 and index<COUNT:
		body_items[slot] = -1 if body_items[slot]==index else index
		equipment[slot] = (atlas(index) if index>=6 else ARMOR) if body_items[slot]>=0 else null

func armor_region(slot:int,index:int,row:int,walking:bool) -> Rect2:
	if index>=6:
		return frame(index,row,(3 if walking else 1)+(1 if slot==Slot.LEGS else 0))
	if index>=3:
		var kind := index-3
		var left:int = ([55,454,840] if walking else [91,520,870])[row]
		var right:int = ([412,798,1202] if walking else [366,706,1162])[row]
		var seam:int = ([225,643,1043] if walking else [223,631,1044])[kind]
		if slot==Slot.CHEST:
			var start:int = ([20,432,841] if walking else [14,425,826])[kind]
			return Rect2(left,start,right-left,seam-start)
		if not walking:
			left = [141,550,919][row]
			right = [345,696,1133][row]
		return Rect2(left,seam,right-left,([412,832,1243] if walking else [408,815,1246])[kind]-seam)
	var seam:int = ([222,638,1060] if walking else [229,643,1067])[index]
	var left:int = ([57,462,844] if walking else [108,539,886])[row]
	var right:int = ([406,789,1196] if walking else [368,711,1154])[row]
	if slot==Slot.CHEST:
		var top:int = [14,430,849][index]
		return Rect2(left,top,right-left,seam-top)
	if not walking and row==0 and index<2:
		return Rect2(164,235 if index==0 else 649,177,174)
	if not walking:
		left = [151,550,923][row]
		right = [343,697,1120][row]
	return Rect2(left,seam,right-left,[411,828,1247][index]-seam)

func item_icon(slot:int,index:int) -> AtlasTexture:
	var icon := AtlasTexture.new()
	if index>=6:
		icon.atlas = atlas(index)
		icon.region = frame(index,[2,1,0,0][slot],5)
	elif index>=3:
		var kind := index-3
		var bounds:Array = [[0,208,431,617],[0,212,428,614],[0,225,415,612]][kind]
		var col:int = [2,1,0,0][slot]
		icon.atlas = STARTER_ICONS
		icon.region = Rect2(bounds[col],kind*210,bounds[col+1]-bounds[col],210)
	elif slot==Slot.HEAD:
		icon.atlas = HATS
		icon.region = CUTS[index][0]
	else:
		icon.atlas = ARMOR_ICONS
		# Match the visible height of the head icons inside the same buttons.
		icon.region = Rect2(index*512+54,22 if slot==Slot.CHEST else 520,404,450 if slot==Slot.CHEST else 466)
	icon.filter_clip = true
	return icon

func draw_piece(canvas:CanvasItem,slot:int,row:int,column:int,top:float,walking:bool):
	var moving := column!=0
	var index:int = body_items[slot]
	var region := armor_region(slot,index,row,moving)
	var height := 16.25 if slot==Slot.CHEST else 16.75
	var width := region.size.x/region.size.y*height
	var x := -0.8 if row==2 else 0.3
	var y := 20.0 if slot==Slot.CHEST else 33.5
	if slot==Slot.LEGS and body_items[Slot.CHEST]<0:
		# Tuck the waistband beneath the shorter starter shirt.
		y -= 2.0
		height += 2.0
	if moving:
		x -= 0.6
		if column==1:
			width *= 0.85
	var dest := Rect2(x-width*0.5,top+y,width,height)
	# The walk cycle also uses column zero. Replace only the stopped pose.
	if not walking and row==2 and slot==Slot.LEGS and index in [3,6]:
		var width_back := 15.4 if index==3 else 15.0
		dest.position.x = -0.8-width_back/2
		dest.size.x = width_back
		var left := 16 if index==3 else 272
		canvas.draw_texture_rect_region(REAR_GREAVES,dest,Rect2(left,16,224,224))
		return
	var sheet := STRIDE if moving else ARMOR
	if index>=6: sheet = equipment[slot]
	elif index>=3: sheet = STARTER_STRIDE if moving else STARTER_ARMOR
	canvas.draw_texture_rect_region(sheet,dest,region)

func base_slice(canvas:CanvasItem,origin:Vector2,top:float,start:int,end:int,left:=0,right:=368):
	var region := Rect2(origin+Vector2(left,start),Vector2(right-left,end-start))
	canvas.draw_texture_rect_region(FEMALE if female else BASE,Rect2(Vector2(-23+left/8.0,top+start/8.0),region.size/8.0),region)

func equip(slot:Slot, sheet:Texture2D) -> bool:
	if sheet and sheet.get_size()!=BASE.get_size(): return false
	if slot==Slot.HEAD: head_item = -1
	if slot in [Slot.CHEST,Slot.LEGS]: body_items[slot] = -1
	equipment[slot] = sheet
	return true

# The far ear flap turns inward under the jaw. Split inside the empty face
# opening, so the near flap and brow keep their original silhouette.
const FAR_EDGE := [Vector2(273,236),Vector2(257,622),Vector2(250,1030)]
const HEADGEAR_SCALE := 0.94
const HEADGEAR_DROP := 7.0

func draw_headgear(canvas:CanvasItem, row:int, top:float, behind:bool):
	var tint := Color.WHITE
	var starter := head_item>=3
	var kind := head_item%3
	var hats := STARTER_HATS if starter and head_item<6 else equipment[Slot.HEAD]
	var fit:Rect2 = STARTER_FIT[kind][row] if starter else ITEMS[kind].fit[row]
	if head_item>=6:
		var level:int = LEVELS[head_item/3]
		fit = Rect2(-121,-35,230,231)
		if kind==2 and level==2:
			fit = Rect2(-155,-42,304,222)
		elif kind==2 and level==5:
			fit = Rect2(-127,-52,244,207)
		elif kind==2 and level==3:
			fit = Rect2(-128,-80,244,202)
		elif kind==2 and level==9 and row!=2:
			fit = Rect2(-145,-52,247,237) if row==1 else Rect2(-144,-63,253,242)
		elif kind==2 and level==10 and row!=2:
			fit = Rect2(-145,-48,249,239) if row==1 else Rect2(-150,-49,249,239)
		elif kind==2 and level==12 and row!=2:
			fit = Rect2(-158,-51,250,240) if row==1 else Rect2(-153,-49,248,238)
		elif kind==2 and level==13 and row!=2:
			fit = Rect2(-154,-43,247,237) if row==1 else Rect2(-159,-39,242,232)
		elif kind==2 and level in [6,7,9,10,12,13]:
			fit = Rect2(-154,-87,290,278)
		elif kind==0 and level in [6,7,8,9,10,11,12,13]:
			fit = Rect2(-146,-65,273,266)
		elif kind==1 and level in [3,6,7,9,10,11,12,13]:
			fit = Rect2(-143,-68,264,265)
		if level==7 and kind==0:
			fit.position.x -= 41 if row==1 else 14
		elif row==1 and kind==0 and level in [6,8,9,10,11,12,13]:
			fit.position.x -= 23
		if row==1 and kind==1 and level==7:
			fit = Rect2(-155,-40,243,229)
		elif kind==1 and level==9 and row!=2:
			fit = Rect2(-165,-43,252,232) if row==1 else Rect2(-157,-56,256,246)
		elif kind==1 and level==10 and row!=2:
			fit = Rect2(-161,-37,251,234) if row==1 else Rect2(-150,-40,246,231)
		elif row==1 and kind==1 and level in [11,13]:
			fit.position.x -= 15
		if kind==0 and row==0:
			match level:
				5: fit = Rect2(-141,-26,234,221)
				6: fit = Rect2(-167,-44,267,244)
				7: fit = Rect2(-178,-53,266,251)
				8: fit = Rect2(-162,-53,260,250)
				10: fit = Rect2(-175,-59,268,253)
				11: fit = Rect2(-172,-61,273,255)
				12: fit = Rect2(-166,-60,268,252)
				13: fit = Rect2(-184,-52,279,252)
		if kind==0 and row==1 and level==6:
			fit = Rect2(-170,-38,259,232)
	# Resize around the head, independently of the plume and inventory icons.
	var pivot := Vector2(0,95)
	fit.position = pivot+(fit.position-pivot)*HEADGEAR_SCALE+Vector2(0,HEADGEAR_DROP)
	fit.size *= HEADGEAR_SCALE
	var cut:Rect2 = STARTER_CUTS[kind][row] if starter else CUTS[kind][row]
	if head_item>=6: cut = frame(head_item,row,0)
	var at := Vector2(0,top)+fit.position/8.0
	if row!=0:
		if behind: return
		var dest := Rect2(at,fit.size/8.0)
		# Obsidian's rear sprite faces left in the source atlas.
		if row==2 and head_item==30:
			dest.size.x = -dest.size.x
		canvas.draw_texture_rect_region(hats,dest,cut,tint)
		return
	var split:Vector2 = STARTER_SPLIT[kind] if starter else FAR_EDGE[kind]
	if head_item>=6: split = cut.position+Vector2(103,88)
	var right := Vector2(cut.end.x,split.y)
	var bottom := Vector2(split.x,cut.end.y)
	var uv := PackedVector2Array([split,right,cut.end,bottom]) if behind else PackedVector2Array([
		cut.position,Vector2(cut.end.x,cut.position.y),right,split,bottom,Vector2(cut.position.x,cut.end.y)])
	var points := PackedVector2Array()
	for i in uv.size():
		var pt := at+(uv[i]-cut.position)/cut.size*fit.size/8.0
		if behind:
			var drop := (uv[i].y-split.y)/(cut.end.y-split.y)
			pt += Vector2(-5.3,-1.3)*drop
		points.append(pt)
		uv[i] /= hats.get_size()
	canvas.draw_polygon(points,PackedColorArray([tint]),uv,hats)

func paint(canvas:CanvasItem, anchor:Vector2, scale_factor:float, moving:bool, phase:float, _clock:float, direction:Vector2 = Vector2.ZERO):
	if direction==Vector2.ZERO: direction = facing
	var row := 1 if direction.y==0 else (2 if direction.y<0 else 0)
	var column := 0
	if moving:
		column = [0,1,0,2][mini(int(phase*4),3)]
	var offset:=Vector2(0,[6,2,1][row]) if female else Vector2.ZERO
	var source := Rect2(Vector2(CENTERS[column]-184,FEET[row]-401)+offset,Vector2(368,406))
	var target := Rect2(-23,-40.125,46,50.75)
	var flip := -1.0 if direction.x<0 else 1.0
	canvas.draw_set_transform(anchor,0,Vector2(flip,1)*scale_factor)
	if row!=2 and equipment[Slot.CLOAK]:
		canvas.draw_texture_rect_region(equipment[Slot.CLOAK],target,source)
	var top := target.position.y
	var waist := 272 if column==0 else 263
	if body_items[Slot.LEGS]>=0:
		draw_piece(canvas,Slot.LEGS,row,column,top,moving)
	elif body_items[Slot.CHEST]>=0:
		if column==0:
			base_slice(canvas,source.position,top,waist,322,137,236)
			base_slice(canvas,source.position,top,322,406)
		else:
			base_slice(canvas,source.position,top,waist,300,123,242)
			base_slice(canvas,source.position,top,300,406)
	if body_items[Slot.CHEST]>=0:
		draw_piece(canvas,Slot.CHEST,row,column,top,moving)
	elif body_items[Slot.LEGS]>=0:
		base_slice(canvas,source.position,top,170,waist+6)
		if column==0:
			if row==0:
				base_slice(canvas,source.position,top,waist+6,322,0,139)
				base_slice(canvas,source.position,top,waist+6,297,235,285)
			elif row==1:
				base_slice(canvas,source.position,top,waist+6,313,147,194)
			else:
				base_slice(canvas,source.position,top,waist+6,313,210,275)
				base_slice(canvas,source.position,top,waist+6,283,110,140)
		else:
			base_slice(canvas,source.position,top,waist+6,294,0,116)
	var neck := 181 if body_items[0]>=0 or body_items[1]>=0 else 406
	if head_item>=0:
		draw_headgear(canvas,row,top,true)
		if (head_item in [15,19,28] and row==1) or (head_item==28 and row==0):
			base_slice(canvas,source.position,top,34,72,112,256)
		elif head_item>=6 and (head_item%3==2 or head_item==31):
			base_slice(canvas,source.position,top,16,72,108,256)
		base_slice(canvas,source.position,top,72,127,112,256)
		base_slice(canvas,source.position,top,127,164,0,256 if row==0 else 368)
		base_slice(canvas,source.position,top,164,neck)
	else:
		base_slice(canvas,source.position,top,0,neck)
	for slot in [Slot.LEGS,Slot.CHEST,Slot.CLOAK,Slot.HEAD]:
		if slot in [Slot.LEGS,Slot.CHEST] and body_items[slot]>=0: continue
		if slot==Slot.CLOAK and row!=2: continue
		if slot==Slot.HEAD and head_item>=0:
			draw_headgear(canvas,row,target.position.y,false)
			continue
		if equipment[slot]: canvas.draw_texture_rect_region(equipment[slot],target,source)
