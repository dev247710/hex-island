extends Node2D

const Zone := preload("res://zone.gd")
const Animal := preload("res://wildlife.gd")
var map
var animal := Animal.new()
var rng := RandomNumberGenerator.new()
var cell:Vector2i
var active := false
var delay:float
var initial_delay:float
var elapsed := 0.0
var duration := 0.0
var start:Vector2

func _init(world,offset_seconds:float):
	initial_delay=offset_seconds
	delay=initial_delay
	map=world
	cell=map.NONE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func choose_cell()->Vector2i:
	var view:=get_viewport_rect().size
	var safe:=Rect2(62,78,view.x-154,view.y-165)
	var occupied:Vector2i=map.NONE
	for other in get_parent().get_children():
		if other!=self and other.get_script()==get_script() and other.active:
			if other.elapsed<0.85: return map.NONE
			occupied=other.cell
	var choices:Array[Vector2i]=[]
	for candidate in map.cells:
		if candidate==map.current or candidate==cell or candidate==occupied or candidate in map.route: continue
		var screen:Vector2=map.center+map.pos(candidate)*map.scale_board
		if not safe.has_point(screen) or not map.is_zone(candidate): continue
		choices.append(candidate)
	if choices.is_empty(): return map.NONE
	return choices[rng.randi_range(0,choices.size()-1)]

func _process(delta:float):
	if map.revealing or map.numbered or map.scale_board<0.6 or (active and (cell==map.current or cell in map.route)):
		if active:
			active=false
			queue_redraw()
		delay=initial_delay
		return
	if not active:
		delay-=delta
		if delay>0: return
		var next:=choose_cell()
		if next==map.NONE:
			delay=0.25
			return
		cell=next
		animal.kind=Zone.species_at(map,Zone.level_at(map,cell),cell)
		animal.unit=clampf(Animal.WIDTH[animal.kind]*0.36,23,36)/Animal.WIDTH[animal.kind]
		var offset:=Vector2(21 if rng.randf()<0.5 else -21,10 if rng.randf()<0.5 else -10)
		var middle:Vector2=map.pos(cell)+Vector2.DOWN*animal.body_height()*0.48
		if map.cells[cell] in ["m","n","f","w"]:
			middle.y+=12
			offset.y*=0.6
		start=middle-offset
		animal.goal=middle+offset
		animal.sign_x=signf(offset.x)
		duration=clampf(127.0/Animal.SPEED[animal.kind],1.9,3.4)
		elapsed=0
		active=true
	elapsed+=delta
	var progress:=minf(1,elapsed/duration)
	animal.feet=start.lerp(animal.goal,progress)
	animal.stride=fposmod(elapsed*1.65,1.0)
	modulate.a=smoothstep(0,0.16,minf(progress,1-progress))
	if progress>=1:
		active=false
		delay=rng.randf_range(0.35,1.0)
	queue_redraw()

func _draw():
	if active: animal.paint(self)
