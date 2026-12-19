extends RefCounted

const SHEET := preload("res://wildlife.png")
const GARDEN := preload("res://garden.png")
const FROST := preload("res://frost_wildlife.png")
const FOREST := preload("res://forest_wolf.png")
const CASTER := preload("res://frost_mage.png")
const SNOW_BEAST := preload("res://yeti.png")
enum { BOAR, GRAY_WOLF, BEAR, FOX, MADCAP, ROTROOT, APPLE, BROWN_WOLF, FROST_WOLF, POLAR_BEAR, GOLEM, MAMMOTH, MAGE, YETI, PEBBLEKIN, SNOW_LEOPARD }
enum CreatureType { BEAST, HUMANOID, ELEMENTAL, PLANT }
const TYPES := {
	BOAR: CreatureType.BEAST, GRAY_WOLF: CreatureType.BEAST, BEAR: CreatureType.BEAST,
	FOX: CreatureType.BEAST, BROWN_WOLF: CreatureType.BEAST, FROST_WOLF: CreatureType.BEAST,
	POLAR_BEAR: CreatureType.BEAST, MAMMOTH: CreatureType.BEAST, YETI: CreatureType.BEAST,
	SNOW_LEOPARD: CreatureType.BEAST, MAGE: CreatureType.HUMANOID,
	GOLEM: CreatureType.ELEMENTAL, PEBBLEKIN: CreatureType.ELEMENTAL,
	MADCAP: CreatureType.PLANT, ROTROOT: CreatureType.PLANT, APPLE: CreatureType.PLANT,
}
const STRIPS := {
	BROWN_WOLF: FOREST, MAGE: CASTER, YETI: SNOW_BEAST,
	PEBBLEKIN: preload("res://pebblekin.png"), SNOW_LEOPARD: preload("res://snow_leopard.png"),
}
const WIDTH := [88,96,120,72,52,51,48,94,102,122,104,136,68,116,62,106]
const SPEED := [42,61,32,78,38,55,46,61,68,35,25,29,41,31,48,81]
const BASELINE := [231,223,230,230,310,300,310,514,229,222,234,228,628,581,551,505]
var spawn_key:String
var kind:int
var level:int
var health_fraction := 1.0
var feet:Vector2
var goal:Vector2
var wait:float
var sign_x := 1.0
var stride := 0.0
var bounds:Rect2
var hud:Array[Rect2]=[]
var unit:float
var rng := RandomNumberGenerator.new()

func skinnable()->bool:
	return TYPES[kind]==CreatureType.BEAST

func body_height()->float:
	var ratio:=0.62
	if kind in [MADCAP,ROTROOT,APPLE]: ratio=0.90
	elif kind==MAGE: ratio=1.08
	elif kind==YETI: ratio=0.86
	elif kind==PEBBLEKIN: ratio=0.70
	return WIDTH[kind]*unit*ratio

func clear_path(a:Vector2,b:Vector2,props:Array,others:Array) -> bool:
	var radius:float = WIDTH[kind]*unit*0.34
	for region in hud:
		var blocked:=region.grow_individual(maxf(32,radius),10,maxf(32,radius),maxf(WIDTH[kind]*unit,body_height())+16)
		if blocked.has_point(a) or blocked.has_point(b) or blocked.intersects(Rect2(a,b-a).abs()): return false
	for prop in props:
		var near := Geometry2D.get_closest_point_to_segment(prop[0],a,b) if a!=b else a
		if near.distance_to(prop[0])<radius+prop[1]*0.35: return false
	for other in others:
		if other==self: continue
		var near := Geometry2D.get_closest_point_to_segment(other.feet,a,b) if a!=b else a
		if near.distance_to(other.feet)<radius+WIDTH[other.kind]*unit*0.34: return false
	return true

func spawn(index:int,view:Vector2,scale_factor:float,props:Array,others:Array,player:Vector2) -> bool:
	kind=index
	unit=scale_factor
	var margin := Vector2(WIDTH[kind]*0.51*unit,body_height()+5*unit)
	margin.y += minf(81.0,view.y*0.25)
	bounds=Rect2(margin,view-margin-Vector2(margin.x,86))
	if not bounds.has_area(): return false
	var best := -1.0
	var spacing := minf(view.x,view.y)*0.39
	for i in 160:
		var p := bounds.position+bounds.size*Vector2(rng.randf(),rng.randf())
		if p.distance_to(player)<90*unit or not clear_path(p,p,props,others): continue
		var distance := p.distance_to(player)
		for other in others:
			distance = minf(distance,p.distance_to(other.feet))
		if distance>best:
			feet=p
			best=distance
		if best>=spacing: break
	if best<0: return false
	goal=feet
	sign_x=1.0 if feet.x<view.x/2 else -1.0
	wait=rng.randf_range(0,0.7)
	return true

func advance(delta:float,props:Array,others:Array,player:Vector2):
	if feet==goal:
		wait-=delta
		if wait>0: return
		for attempt in 32:
			var p := feet+Vector2.from_angle(rng.randf()*TAU)*unit*rng.randf_range(72,240)
			p=p.clamp(bounds.position,bounds.end)
			if absf(p.x-feet.x)<26*unit or not clear_path(feet,p,props,others): continue
			var crowded := p.distance_to(player)<112*unit
			for other in others:
				if other!=self and p.distance_to(other.goal)<150*unit: crowded=true
			if crowded: continue
			goal=p
			sign_x=signf(goal.x-feet.x)
			break
		wait=rng.randf_range(0.55,2.1)
		if feet==goal: return
	var next := feet.move_toward(goal,SPEED[kind]*unit*delta)
	if next.distance_to(player)<78*unit and next.distance_to(player)<feet.distance_to(player):
		goal=feet
		return
	for other in others:
		if other==self: continue
		if next.distance_to(other.feet)<(WIDTH[kind]+WIDTH[other.kind])*unit*0.54 and next.distance_to(other.feet)<feet.distance_to(other.feet):
			goal=feet
			wait=rng.randf_range(0.2,0.8)
			return
	stride=fmod(stride+feet.distance_to(next)/(WIDTH[kind]*unit*0.5),1.0)
	feet=next

func paint(canvas:Node2D):
	var frame := int(stride*4) if goal!=feet else 0
	var width:float = WIDTH[kind]*unit
	var texture:Texture2D=SHEET
	var row:=kind
	var frame_height:=256.0
	if kind in [MADCAP,ROTROOT,APPLE]:
		texture=GARDEN
		frame_height=GARDEN.get_width()/4.0
		row=kind-MADCAP
	elif kind>=FROST_WOLF and kind<=MAMMOTH:
		texture=FROST
		row=kind-FROST_WOLF
	elif STRIPS.has(kind):
		texture=STRIPS[kind]
		frame_height=texture.get_height()
		row=0
	var stride_x:=texture.get_width()/4.0
	var region:=Rect2(frame*stride_x,row*frame_height,stride_x,frame_height)
	if kind==FOX and frame==0: region.size.x=372
	if kind==GOLEM:
		region.position.y-=5
		region.size.y+=5
	if kind==YETI:
		var edges:=[0,535,1103,1579,2172]
		region.position.x=edges[frame]
		region.size.x=edges[frame+1]-edges[frame]
	var baseline:float=BASELINE[kind]*width/stride_x
	var extent:=region.size*width/stride_x
	canvas.draw_set_transform(feet,0,Vector2(sign_x,1))
	canvas.draw_texture_rect_region(texture,Rect2(-extent.x/2,-baseline,extent.x,extent.y),region)
	canvas.draw_set_transform(Vector2.ZERO)
