extends Control

signal leaving
const SCENERY := {
	"g":[2,2,0], "f":[0,1,2], "w":[3], "p":[3], "b":[14],
	"m":[4,15], "r":[4,15], "n":[5], "s":[5], "l":[15,9],
	"v":[9,15], "a":[12], "c":[13], "e":[11,15], "t":[10]
}
const Animal := preload("res://wildlife.gd")
const SOURCES := [preload("res://resources/millbrook/oak_tree.png"),preload("res://resources/millbrook/copper_outcrop.png"),preload("res://resources/millbrook/flax_patch.png")]
const Inventory := preload("res://inventory.gd")
const Tiers := preload("res://tiers.gd")
var resource_tier:=1
var sources:=SOURCES.duplicate()

func reward(spawn:int) -> int:
	return Tiers.base(resource_tier)+resource_id(spawn)

var inventory:Inventory
var harvest := CheckBox.new()
const SPAWNS_PER_RESOURCE := 3
# Each spawn has a unique timer and location, even when its reward is identical.
static func resource_id(spawn:int) -> int:
	return spawn % SOURCES.size()

var source_timers := {}
var last_source_positions := {}
const RESPAWN_MIN := 5.0
const RESPAWN_MAX := 40.0
const HARVEST_SECONDS := 2.0
var harvest_elapsed := 0.0
var gathering := -1:
	set(value):
		gathering = value
		harvest_elapsed = 0.0
var pickup := Label.new()
var pickup_icon := TextureRect.new()
var pickup_time := 0.0
var animals := []
var mob_kind:int
var mob_level:int
var remaining_levels:Array[int] = []
var badge := Label.new()
var bar_style := StyleBoxFlat.new()
var props := []
var board
var kind:String
var tone:Color
var seed_id:int
var scenery_seed := randi()
const ANIMAL_NAMES := ["Boar","Wolf","Bear","Fox","Madcap","Rotroot","Blight Apple"]
# Millbrook garden encounters by stable hex number.
const GARDEN_MOBS := {136:4,90:4,92:4,196:4,71:4,177:5,115:5,221:5,219:5,114:6,198:6,140:6,94:6}
const MILLBROOK := 155
const OUTPOSTS := [72,268]

static func hex_distance(a:Vector2i,b:Vector2i) -> int:
	var dq := (a.x-(a.y>>1))-(b.x-(b.y>>1))
	var dr := a.y-b.y
	return maxi(absi(dq),maxi(absi(dr),absi(dq+dr)))

static func level_at(map) -> int:
	var distance := hex_distance(map.current,map.tile_numbers.find_key(MILLBROOK))
	# Stable staggered bands fill the levels between successive rings.
	var level := maxi(1,2*distance-2+int(map.tile_numbers[map.current])%2)
	for id in OUTPOSTS:
		if hex_distance(map.current,map.tile_numbers.find_key(id))<=1:
			level = maxi(10,level)
	return level

static func species_at(level:int,hex_id:int) -> int:
	if GARDEN_MOBS.has(hex_id): return GARDEN_MOBS[hex_id]
	if level<=2: return 3
	if level<=5: return 0
	if level<=8: return 1
	return 2

static func description(level:int,hex_id:int) -> String:
	return "%s  ·  Level %d"%[ANIMAL_NAMES[species_at(level,hex_id)],level]

var attack := CheckBox.new()
var result := Label.new()
var target:Animal
var battling := false
var enemy_hp := 100
var hero_hp := 100
var hero_bar := 1.0
var hit_enemy := true
var hit_time := 0.0
var hits := []
const HIT_INTERVAL := 0.55
var pause := 0.0
var encounter_rng := RandomNumberGenerator.new()
var exit_button := Button.new()
var field := Node2D.new()
var actor := Node2D.new()
var feet := Vector2.ZERO
var goal := Vector2.ZERO
var facing := Vector2(1,1)
var unit := 1.0
var clock := 0.0
var phase := 0.0

func setup(map):
	board = map
	kind = board.cells[board.current].to_lower()
	seed_id = board.tile_numbers[board.current]
	resource_tier=Tiers.region(kind,board.current.y)
	if resource_tier>1:
		for i in 3: sources[i]=Tiers.art(resource_tier,8+i)
	mob_level = level_at(board)
	mob_kind = species_at(mob_level,seed_id)
	tone = Color(board.PALETTE[kind])

func _ready():
	bar_style.bg_color = Color("281e30f5")
	bar_style.border_color = Color("d8b379")
	bar_style.set_border_width_all(1)
	bar_style.set_corner_radius_all(5)
	remaining_levels.resize(randi_range(4,5))
	remaining_levels.fill(mob_level)
	remaining_levels[randi_range(0,remaining_levels.size()-1)] += 1
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(field)
	field.draw.connect(draw_field)
	add_child(actor)
	actor.draw.connect(draw_actor)
	exit_button.text = "Exit Zone"
	exit_button.add_theme_font_size_override("font_size",21)
	exit_button.pressed.connect(leave)
	add_child(exit_button)
	harvest.text = "Harvest"
	harvest.disabled = false
	if not harvest.disabled:
		for i in range(SOURCES.size()*SPAWNS_PER_RESOURCE): source_timers[i] = randf_range(0.5,12.0)
	attack.text = "Attack"
	attack.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for check in [attack,harvest]:
		check.add_theme_font_size_override("font_size",19)
		check.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","hover_pressed","disabled"]:
		for check in [attack,harvest]:
			check.add_theme_stylebox_override(state,exit_button.get_theme_stylebox("hover" if "hover" in state else "normal"))
	attack.toggled.connect(toggle_attack)
	add_child(attack)
	harvest.toggled.connect(toggle_harvest)
	add_child(harvest)
	badge.text = description(mob_level,seed_id)
	badge.add_theme_stylebox_override("normal",exit_button.get_theme_stylebox("normal"))
	badge.add_theme_color_override("font_color",Color("ffe5aa"))
	badge.add_theme_font_size_override("font_size",17)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(badge)
	result.add_theme_stylebox_override("normal",exit_button.get_theme_stylebox("normal"))
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result.add_theme_font_size_override("font_size",20)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.hide()
	add_child(result)
	pickup.add_theme_stylebox_override("normal",bar_style)
	pickup.add_theme_font_size_override("font_size",16)
	pickup.add_theme_color_override("font_color",Color("ffedbc"))
	pickup.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pickup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pickup.size = Vector2(226,40)
	pickup_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pickup_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pickup_icon.position = Vector2(6,3)
	pickup_icon.size = Vector2(34,34)
	pickup.add_child(pickup_icon)
	pickup.hide()
	add_child(pickup)
	resized.connect(layout)
	feet = size*0.5
	layout()

func layout():
	unit = clampf(minf(size.x/780,size.y/580),0.65,1.65)
	exit_button.size = Vector2(184,52)
	exit_button.position = Vector2((size.x-184)/2,size.y-72).round()
	attack.size = Vector2(125,52)
	attack.position = Vector2(16,size.y-72)
	harvest.size = Vector2(133,52)
	harvest.position = Vector2(151,size.y-72)
	if size.x<780:
		exit_button.size.x=140
		exit_button.position.x=size.x-244
	if size.x<540:
		exit_button.position.x=maxf(6,(size.x-140)/2)
		attack.position = Vector2(size.x/2-133,size.y-130)
		harvest.position = Vector2(size.x/2+3,size.y-130)
	if size.x<330:
		exit_button.size.x=maxf(90,size.x-192)
		exit_button.position.x=(size.x-exit_button.size.x)*0.5
	badge.size = Vector2(240,40)
	badge.position = Vector2((size.x-badge.size.x)/2,12)
	result.size = Vector2(minf(126,size.x-8),36)
	reset_battle()
	badge.visible = not result.visible
	result.position = Vector2((size.x-result.size.x)/2,12)
	target = null
	feet = limit(feet)
	goal = feet
	gathering = -1
	pickup.position = Vector2((size.x-pickup.size.x)/2,size.y-(178 if size.x<540 else 120)).round()
	scatter()
	animals.clear()
	for level in remaining_levels:
		var animal := Animal.new()
		animal.level = level
		if animal.spawn(mob_kind,size,unit,props,animals,feet):
			animals.append(animal)
	advance_sources(0.0)
	attack.disabled = animals.is_empty()
	if attack.disabled: attack.button_pressed = false
	field.queue_redraw()

func limit(p:Vector2) -> Vector2:
	var margin := Vector2(32,110)*unit
	return p.clamp(margin,(size-Vector2(margin.x,88)).max(margin))

func _gui_input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		attack.button_pressed = false
		harvest.button_pressed = false
		gathering = -1
		goal = limit(event.position)
		for prop in props:
			if prop[2]>=0: continue
			var id:int = -1-prop[2]
			if source_rect(prop).grow(3).has_point(event.position):
				gathering = id
				goal = limit(prop[0]+Vector2(0,prop[1]*0.45))
				break
		accept_event()

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		leave()

func leave():
	hide()
	leaving.emit()
	queue_free()

func toggle_harvest(enabled:bool):
	if not enabled and gathering>=0:
		gathering = -1
		goal = feet

func toggle_attack(enabled:bool):
	if gathering>=0 and harvest.button_pressed: return
	gathering = -1
	if battling:
		reset_battle()
		badge.show()
	goal = feet
	target = null
	if enabled:
		result.hide()
		badge.show()
		pause = 0.0

func nearest() -> Animal:
	var closest:Animal
	var distance := INF
	for animal in animals:
		var d := feet.distance_squared_to(animal.feet)
		if d<distance:
			distance=d
			closest=animal
	return closest

func reset_battle():
	if target: target.health_fraction = 1.0
	battling = false
	hits.clear()
	hero_hp = 100
	enemy_hp = 100
	hero_bar = 1.0

func begin_battle():
	reset_battle()
	battling = true
	var gap:float = (47+Animal.WIDTH[target.kind]*0.45)*unit
	var side := 1.0 if feet.x>target.feet.x else -1.0
	if absf(limit(target.feet+Vector2(side*gap,0)).x-target.feet.x)<gap*0.9:
		side = -side
	goal = limit(target.feet+Vector2(side*gap,0))
	target.goal = target.feet
	target.sign_x = side
	# Identical rolls and a random first strike give both sides equal odds.
	hit_enemy = encounter_rng.randf()<0.5
	hit_time = 0.16
	badge.hide()

func advance_battle(delta:float):
	if feet!=goal: return
	facing = feet.direction_to(target.feet)
	target.health_fraction = move_toward(target.health_fraction,enemy_hp/100.0,delta*1.25)
	hero_bar = move_toward(hero_bar,hero_hp/100.0,delta*1.25)
	hit_time -= delta
	if hit_time>0: return
	if mini(hero_hp,enemy_hp)==0:
		resolve_encounter(enemy_hp==0)
		return
	var amount := mini(encounter_rng.randi_range(18,33),enemy_hp if hit_enemy else hero_hp)
	if hit_enemy: enemy_hp -= amount
	else: hero_hp -= amount
	var height:float = Animal.WIDTH[target.kind]*0.35 if hit_enemy else 48.0
	var point := (target.feet if hit_enemy else feet)-Vector2(0,height*unit)
	var side := 1.0 if target.feet.x>feet.x else -1.0
	hits.append({"age":0.0,"point":point,"side":side if hit_enemy else -side,"enemy":hit_enemy,"damage":amount})
	hit_enemy = not hit_enemy
	hit_time = HIT_INTERVAL

func position_result():
	var age := 1.6-pause
	var above := feet.y-102*unit-result.size.y-12*minf(1,age*3)
	result.position = Vector2(clampf(feet.x-result.size.x/2,4,size.x-result.size.x-4),maxf(4,above)).round()
	result.modulate.a = minf(1,pause*3)
	result.pivot_offset = result.size/2
	result.scale = Vector2.ONE*(1+0.09*sin(minf(1,age*4)*PI))

func resolve_encounter(won:bool):
	battling = false
	goal = feet
	if won:
		remaining_levels.erase(target.level)
		animals.erase(target)
		if target.kind in [0,1,2,3]: collect(Tiers.base(resource_tier)+3)
	result.text = ("Success" if won else "Defeat")
	result.add_theme_color_override("font_color",Color("bdffa6" if won else "ffa494"))
	badge.hide()
	result.show()
	pause = 1.6
	position_result()
	target = null
	if not won or animals.is_empty():
		attack.button_pressed = false
		attack.disabled = animals.is_empty()

func find_source_position(id:int,width:float) -> Vector2:
	var pad := width/2+5
	var low := Vector2(pad,56+pad)
	var high := size-Vector2(pad,(136 if size.x<540 else 80)+pad)
	if high.x<=low.x or high.y<=low.y: return Vector2.INF
	var previous:Vector2 = last_source_positions.get(id,Vector2.INF)
	for attempt in 120:
		var p := Vector2(randf_range(low.x,high.x),randf_range(low.y,high.y))
		if p.distance_to(previous)<minf(size.x,size.y)*0.18: continue
		var area := Rect2(p-Vector2.ONE*pad,Vector2.ONE*pad*2)
		if area.intersects(inventory.profile.button.get_rect().grow(4)): continue
		if area.intersects(Rect2(feet-Vector2(28,92)*unit,Vector2(56,100)*unit)): continue
		var free := true
		for prop in props:
			if area.intersects(source_rect(prop)):
				free = false
				break
		if not free: continue
		for mob in animals:
			var extent:float = Animal.WIDTH[mob.kind]*unit
			if area.intersects(Rect2(mob.feet-Vector2(0.45,0.75)*extent,Vector2(0.9,0.8)*extent)):
				free = false
				break
		if free: return p
	return Vector2.INF

func advance_sources(delta:float):
	if source_timers.is_empty(): return
	for id in source_timers.keys():
		source_timers[id] -= delta
		if source_timers[id]>0: continue
		var width:float = [115,77,60][resource_id(id)]*unit
		var p := find_source_position(id,width)
		if p==Vector2.INF:
			source_timers[id] = randf_range(0.3,1.2)
			continue
		source_timers.erase(id)
		last_source_positions[id] = p
		props.append([p,width,-1-id])
		field.queue_redraw()

func choose_source():
	var closest := INF
	for prop in props:
		if prop[2]>=0: continue
		if inventory.destination(reward(-1-prop[2]))<0: continue
		var destination := limit(prop[0]+Vector2(0,prop[1]*0.45))
		var distance := feet.distance_squared_to(destination)
		if distance<closest:
			closest = distance
			goal = destination
			gathering = -1-prop[2]
	if gathering>=0:
		target = null

func collect(id:int):
	var item:String = inventory.NAMES[id]
	if inventory.give(id):
		pickup.text = "          +1 %s   ·   %d"%[item,inventory.total(id)]
	else:
		pickup.text = "          Inventory full"
	pickup_icon.texture = inventory.item_icon(id)
	pickup_time = 1.65
	pickup.modulate.a = 1.0
	pickup.show()

func _process(delta):
	advance_sources(delta)
	if pickup_time>0:
		pickup_time = maxf(0,pickup_time-delta)
		pickup.position.y = size.y-(178 if size.x<540 else 120)-12*minf(1,(1.65-pickup_time)*2)
		pickup.modulate.a = minf(1,pickup_time*4)
		pickup.visible = pickup_time>0
	clock += delta
	for hit in hits: hit.age += delta
	while not hits.is_empty() and hits[0].age>=1.05: hits.pop_front()
	for animal in animals:
		if not battling or animal!=target: animal.advance(delta,props,animals,feet)
		if not battling or animal!=target: animal.health_fraction = move_toward(animal.health_fraction,1.0,delta*0.5)
	if pause>0:
		pause = maxf(0,pause-delta)
		position_result()
		if pause==0:
			result.hide()
			badge.show()
	# Harvest can redirect a chase, but never interrupt an encounter.
	if not battling and harvest.button_pressed and gathering<0 and pause==0:
		choose_source()
	if battling:
		advance_battle(delta)
	elif attack.button_pressed and gathering<0 and pause==0:
		target = nearest()
		if target:
			goal = limit(target.feet)
			var reach:float = (34.0+Animal.WIDTH[target.kind]*0.46)*unit
			if feet.distance_to(target.feet)<=reach or feet==goal:
				facing = feet.direction_to(target.feet)
				begin_battle()
	var arrival_time := feet.distance_to(goal)/(240.0*unit)
	if feet!=goal:
		facing = (goal-feet).normalized()
		if absf(facing.y)<0.32: facing.y = 0
		feet = feet.move_toward(goal,240*unit*delta)
		phase = fmod(phase+delta*3.2,1.0)
	else:
		phase = 0
	if gathering>=0 and feet==goal:
		harvest_elapsed += maxf(0,delta-arrival_time)
	if gathering>=0 and harvest_elapsed>=HARVEST_SECONDS:
		for prop in props:
			if prop[2]==-1-gathering:
				var available := inventory.destination(reward(gathering))>=0
				collect(reward(gathering))
				if available:
					source_timers[gathering] = randf_range(RESPAWN_MIN,RESPAWN_MAX)
					props.erase(prop)
					field.queue_redraw()
				break
		gathering = -1
	actor.queue_redraw()

func draw_actor():
	if not target and feet!=goal:
		actor.draw_arc(goal,10*unit,0,TAU,32,Color("fff1bd"),2,true)
	animals.sort_custom(func(a,b): return a.feet.y<b.feet.y)
	for animal in animals:
		if animal.feet.y<=feet.y: animal.paint(actor,board)
	board.oval(feet,Vector2(31,9)*unit,Color("241c3890"),actor)
	board.traveler.paint(actor,feet-Vector2(0,17)*unit,1.75*unit,feet!=goal,phase,clock,facing)
	actor.draw_set_transform(Vector2.ZERO)
	for animal in animals:
		if animal.feet.y>feet.y: animal.paint(actor,board)

	for animal in animals:
		draw_health(animal)

	if battling:
		var p := Vector2(clampf(feet.x,30,size.x-30),maxf(10,feet.y-100*unit)).round()
		actor.draw_style_box(bar_style,Rect2(p-Vector2(29,7),Vector2(58,14)))
		actor.draw_rect(Rect2(p-Vector2(25,3),Vector2(50*hero_bar,6)),Color("65dfff"))
	for hit in hits: draw_hit(hit)
	if gathering>=0 and feet==goal:
		draw_harvest_progress()

func draw_harvest_progress():
	var radius := clampf(19*unit,17,26)
	var center := feet-Vector2(0,96*unit+radius+4)
	if center.y<radius+6 or badge.get_rect().grow(radius+4).has_point(center):
		var side := 1 if feet.x<size.x/2 else -1
		center = feet+Vector2(side*(30*unit+radius),-40*unit)
	center = center.round()
	var end := -PI/2+TAU*clampf(harvest_elapsed/HARVEST_SECONDS,0,1)
	actor.draw_circle(center,radius+4,Color("281e30ef"),true,-1,true)
	actor.draw_arc(center,radius,0,TAU,64,Color("776056"),4,true)
	actor.draw_arc(center,radius,-PI/2,end,64,Color("ffce66"),4,true)
	actor.draw_circle(center+Vector2.from_angle(end)*radius,2.5,Color("fff4c2"),true,-1,true)
	var extent := Vector2.ONE*radius*1.48
	actor.draw_texture_rect(inventory.item_icon(reward(gathering)),Rect2(center-extent/2,extent),false)

func draw_hit(hit:Dictionary):
	var t:float = hit.age
	var point:Vector2 = hit.point
	var side:float = hit.side
	var tint := Color("ffde80") if hit.enemy else Color("ff9980")
	if t<0.31:
		var swing := 1.0-pow(1.0-t/0.31,2)
		actor.draw_set_transform(point,0,Vector2(side,1)*unit)
		var end := -2.55+swing*2.3
		actor.draw_arc(Vector2(0,12),34,end-1.15*swing,end,15,Color(tint,0.72*(1-t/0.31)),4,true)
		actor.draw_set_transform(point+Vector2(0,12)*unit,(end+PI/2)*side,Vector2.ONE*unit)
		var outline := Color("382032")
		var blade := PackedVector2Array([Vector2(-4,-5),Vector2(-3,-29),Vector2(0,-37),Vector2(3,-29),Vector2(4,-5),Vector2(-4,-5)])
		actor.draw_colored_polygon(blade,Color("c3eafa"))
		actor.draw_colored_polygon(PackedVector2Array([Vector2(0,-6),Vector2(0,-36),Vector2(3,-28),Vector2(4,-6)]),Color.WHITE)
		actor.draw_polyline(blade,outline,1.6,true)
		actor.draw_rect(Rect2(-3,-4,6,13),outline)
		actor.draw_rect(Rect2(-9,-8,18,5),outline)
		actor.draw_rect(Rect2(-8,-7,16,3),Color("ffd371"))
		actor.draw_circle(Vector2(0,8),3,Color("ffd371"))
		actor.draw_set_transform(Vector2.ZERO)
	var alpha := clampf((1.05-t)*3.4,0,1)
	var font := ThemeDB.fallback_font
	var px := roundi(clampf(unit*21,18,30))
	var text := "-%d"%hit.damage
	var w := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var pos := point+Vector2(side*(49+10*t),-9-47*t)*unit
	pos.x = clampf(pos.x-w/2,4,size.x-w-4)
	pos.y = maxf(px+4,pos.y)
	actor.draw_string_outline(font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,5,Color(Color("291a30"),alpha))
	actor.draw_string(font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(tint,alpha))

func draw_health(animal:Animal):
	var scale_ui := clampf(unit,1.0,1.35)
	var font := ThemeDB.fallback_font
	var px := roundi(13*scale_ui)
	var label := str(animal.level)
	var digits := ceilf(font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)
	var length := roundf(40*scale_ui)
	var bar_size := Vector2(length+digits+15,roundf(19*scale_ui))
	var height:float = Animal.WIDTH[animal.kind]*(0.90 if animal.kind>=4 else 0.62)*unit
	var pos := animal.feet-Vector2(bar_size.x/2,height+bar_size.y+3)
	pos.x = clampf(pos.x,3,size.x-bar_size.x-3)
	pos = pos.round()
	actor.draw_style_box(bar_style,Rect2(pos,bar_size))
	var track := Rect2(pos+Vector2(5,floorf((bar_size.y-6)/2)),Vector2(length,6))
	actor.draw_rect(track,Color("140f1b"))
	track.size.x *= clampf(animal.health_fraction,0,1)
	actor.draw_rect(track,Color("5bcd75"))
	actor.draw_rect(Rect2(track.position,Vector2(track.size.x,2)),Color("a4ee90"))
	var baseline := (bar_size.y+font.get_ascent(px)-font.get_descent(px))/2
	actor.draw_string(font,pos+Vector2(length+10,roundf(baseline)),label,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color("ffedbc"))
	if animal==target and not battling:
		var mark := pos+Vector2(bar_size.x/2,-2)
		actor.draw_colored_polygon(PackedVector2Array([mark+Vector2(-7,-8),mark+Vector2(7,-8),mark]),Color("ffca53"))

func ground_texture() -> ImageTexture:
	var img := Image.create(320,224,false,Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.seed = seed_id
	noise.frequency = 0.048
	for y in img.get_height():
		for x in img.get_width():
			var value := 1.04 - 0.09*y/img.get_height()
			value += noise.get_noise_2d(x,y)*0.13+noise.get_noise_2d(x*6,y*6)*0.045
			img.set_pixel(x,y,tone*value)
	return ImageTexture.create_from_image(img)

var ground:ImageTexture

func draw_field():
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id*67+424
	if not ground: ground = ground_texture()
	field.draw_texture_rect(ground,Rect2(Vector2.ZERO,size),false)
	for i in int(size.x*size.y/(2300*unit*unit)):
		var p := Vector2(rng.randf(),rng.randf())*size
		var ink := Color("37233838") if i%3 else Color("ffffc762")
		board.oval(p,Vector2(3,1.5)*unit,ink,field)
		if i%6==0 and kind in ["g","f","w","p"]:
			for x in [-1,1]:
				field.draw_line(p,p+Vector2(x*3,-6)*unit,ink,1.8*unit,true)
	for prop in props:
		if prop[2]>=0:
			board.prop(prop[0],prop[2],prop[1],field)
		else:
			var rect := source_rect(prop)
			board.oval(prop[0]+Vector2(0,prop[1]*0.32),Vector2(0.36,0.09)*prop[1],Color("37233842"),field)
			field.draw_texture_rect(sources[resource_id(-1-prop[2])],rect,false)

func source_rect(prop:Array) -> Rect2:
	var extent:Vector2 = Vector2.ONE*prop[1]
	return Rect2(prop[0]-extent/2,extent)

func scatter():
	props.clear()
	var rng := RandomNumberGenerator.new()
	var options:Array = SCENERY[kind]
	# Scatter once per visit. Redrawing the field keeps the same layout.
	rng.seed = scenery_seed
	var count := clampi(roundi(size.x*size.y/(39000*unit*unit)),6,42)
	var occupied:Array[Rect2] = []
	# Keep pending timers on resize. Only reposition nodes already visible.
	if not harvest.disabled:
		count = maxi(2,count-SOURCES.size()*SPAWNS_PER_RESOURCE)
		for i in range(SOURCES.size()*SPAWNS_PER_RESOURCE):
			if not source_timers.has(i): source_timers[i] = 0.0
	for attempt in count*20:
		if occupied.size()>=count: break
		var id:int = options[rng.randi()%options.size()]
		var width := rng.randf_range(54,94)*unit
		if id in [2,3,14,15]: width *= 0.64
		var pad := width*0.61+8
		var p := Vector2(rng.randf_range(pad,size.x-pad),rng.randf_range(pad,size.y-pad))
		var area := Rect2(p-Vector2.ONE*pad,Vector2.ONE*pad*2)
		if area.intersects(exit_button.get_rect().grow(15)) or area.intersects(attack.get_rect().grow(8)) or area.intersects(harvest.get_rect().grow(8)): continue
		if area.grow(54*unit).has_point(size*0.5): continue
		var free := true
		for other in occupied:
			if area.intersects(other):
				free = false
				break
		if free:
			occupied.append(area)
			props.append([p,width,id])
