extends Control

signal leaving
signal defeated
const Combat:=preload("res://combat.gd")
var fight:Combat
var returning:=false
const Layers:=preload("res://zone_layers.gd")
var layers:Layers
var layer:Layers.Layer
var player_id:String

func _exit_tree():
	if layers and layers.membership.get(player_id)==layer: layers.leave(player_id)

func claim_here(key:String,point:Vector2,reach:float=0.0)->bool:
	var runner:={"player":player_id,"feet":feet/unit,"speed":inventory.profile.move_speed,"start":clock}
	return layer.claim(key,point/unit,[runner],reach/unit)==player_id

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
var reputation_town:=-1
var sources:=SOURCES.duplicate()

func reward(spawn:int) -> int:
	return Tiers.base(resource_tier)+resource_id(spawn)

var inventory:Inventory
var action_area:=Rect2()
var switches:Array[Button]=[]
const ACTIVITIES:=["Woodcutting","Mining","Gathering","Skinning"]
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
		if gathering>=0 and layer: layer.release(player_id)
		gathering = value
		harvest_elapsed = 0.0
var gains:Array[Dictionary]=[]
var collected_icon:Texture2D
const GAIN_DURATION:=1.55
var animals := []
var mob_kind:int
var mob_level:int
var mob_levels:Array[int] = []
var badge := Label.new()
var bar_style := StyleBoxFlat.new()
var props := []
var board
var kind:String
var tone:Color
var seed_id:int
var scenery_seed := randi()
const ANIMAL_NAMES := ["Boar","Gray Wolf","Bear","Fox","Madcap","Rotroot","Blight Apple",
	"Brown Wolf","Frost Wolf","Polar Bear","Rock Golem","Woolly Mammoth","Mad Frost Mage","Yeti","Pebblekin","Snow Leopard"]
# Millbrook garden encounters by stable hex number.
const GARDEN_MOBS := {136:4,90:4,92:4,196:4,71:4,177:5,115:5,221:5,219:5,114:6,198:6,140:6,94:6}
const MILLBROOK := 155
const FROSTPEAK := 3
const OUTPOSTS := [72,268]

static func hex_distance(a:Vector2i,b:Vector2i) -> int:
	var dq := (a.x-(a.y>>1))-(b.x-(b.y>>1))
	var dr := a.y-b.y
	return maxi(absi(dq),maxi(absi(dr),absi(dq+dr)))

static func level_at(map,at_cell:Vector2i=map.current) -> int:
	var terrain:String=map.cells[at_cell].to_lower()
	if terrain in ["s","n"]:
		var distance_from_town:=hex_distance(at_cell,map.tile_numbers.find_key(FROSTPEAK))
		return clampi(9+distance_from_town,10,20)
	var distance := hex_distance(at_cell,map.tile_numbers.find_key(MILLBROOK))
	# Stable staggered bands fill the levels between successive rings.
	var level := maxi(1,2*distance-2+int(map.tile_numbers[at_cell])%2)
	for id in OUTPOSTS:
		if hex_distance(at_cell,map.tile_numbers.find_key(id))<=1:
			level = maxi(10,level)
	return level

static func near_summit(map,at_cell:Vector2i=map.current)->bool:
	for cell in map.cells:
		if map.tile_numbers[cell]!=map.FROST_ORB_HEX and map.cells[cell] in ["n","m"] and hex_distance(at_cell,cell)<=1:
			return true
	return false

static func species_at(map,level:int,at_cell:Vector2i=map.current) -> int:
	var terrain:String=map.cells[at_cell].to_lower()
	var hex_id:int=map.tile_numbers[at_cell]
	if terrain in ["s","n"]:
		# The sixteen mages come from the orb. Only their four surrounding zones are playable.
		if hex_distance(at_cell,map.tile_numbers.find_key(map.FROST_ORB_HEX))==1: return Animal.MAGE
		if level>=15 and (terrain=="n" or (level>=16 and near_summit(map,at_cell))): return Animal.YETI
		if level>=16 or (level>=13 and terrain=="n"): return Animal.GOLEM
		if level>=14: return Animal.MAMMOTH
		if hex_id in [2,13,24]: return Animal.PEBBLEKIN
		if hex_id in [1,14,463,471]: return Animal.SNOW_LEOPARD
		if level>=12: return Animal.POLAR_BEAR
		return Animal.FROST_WOLF
	if GARDEN_MOBS.has(hex_id): return GARDEN_MOBS[hex_id]
	if level<=2: return 3
	if level<=5: return 0
	if terrain=="f": return Animal.BROWN_WOLF
	if level<=8: return Animal.GRAY_WOLF
	return 2

static func description(map) -> String:
	var level:=level_at(map)
	return "%s  ·  Level %d"%[ANIMAL_NAMES[species_at(map,level)],level]

var attack := Button.new()
var result := Label.new()
var target:Animal
var battling := false
var enemy_hp := 100
var hero_hp := 100
var hero_bar := 1.0
var hit_enemy := true
var hit_time := 0.0
var hits := []
const Loadout:=preload("res://loadout.gd")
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
	mob_kind = species_at(board,mob_level)
	tone = Color(board.PALETTE[kind])

func _ready():
	bar_style.bg_color = Color("281e30f5")
	bar_style.border_color = Color("d8b379")
	bar_style.set_border_width_all(1)
	bar_style.set_corner_radius_all(5)
	if not layers: layers=Layers.new()
	player_id=str(get_instance_id())
	inventory.status_hud.zone=self
	layer=layers.join(seed_id,player_id,mob_level,4 if mob_kind==Animal.MAGE else 0)
	mob_levels=layer.levels
	if kind in ["s","n"]:
		for i in mob_levels.size(): mob_levels[i]=mini(20,mob_levels[i])
	source_timers=layer.timers
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(field)
	field.draw.connect(draw_field)
	add_child(actor)
	actor.draw.connect(draw_actor)
	exit_button.text = "Exit Zone"
	exit_button.add_theme_font_size_override("font_size",21)
	exit_button.pressed.connect(leave)
	add_child(exit_button)
	for i in range(SOURCES.size()*SPAWNS_PER_RESOURCE): source_timers[i] = randf_range(0.5,12.0)
	setup_actions()
	badge.text = preload("res://zone_names.gd").NAMES.get(seed_id,Tiers.AREAS[resource_tier-1])
	badge.add_theme_stylebox_override("normal",exit_button.get_theme_stylebox("normal"))
	badge.add_theme_color_override("font_color",Color("ffe5aa"))
	badge.add_theme_font_override("font",inventory.location.serif)
	badge.add_theme_font_size_override("font_size",18)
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
	resized.connect(layout)
	feet = size*0.5
	layout()

var skill_notice:=Label.new()
var notice_time:=0.0

func unlocked(id:int)->bool:
	return inventory.skills.can_harvest(Tiers.base(resource_tier)+id)

func requirement_text(id:int)->String:
	return "Level %d %s required"%[inventory.skills.harvest_requirement(resource_tier),ACTIVITIES[id]]

func setup_actions():
	skill_notice.add_theme_stylebox_override("normal",exit_button.get_theme_stylebox("normal"))
	skill_notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	skill_notice.add_theme_color_override("font_color",Color("ffe5aa"))
	skill_notice.mouse_filter=Control.MOUSE_FILTER_IGNORE
	skill_notice.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	skill_notice.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	skill_notice.z_index=2
	skill_notice.hide()
	add_child(skill_notice)
	for id in 5:
		var b:=attack if id==4 else Button.new()
		b.toggle_mode=true
		b.focus_mode=Control.FOCUS_NONE
		b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		b.tooltip_text="Attack" if id==4 else ACTIVITIES[id]
		for state in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
			b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		b.draw.connect(draw_action.bind(b,inventory.item_icon(17 if id==4 else id)))
		if id==4:
			b.toggled.connect(toggle_attack)
		else:
			switches.append(b)
			b.button_pressed=id==3 and inventory.skinning_enabled and unlocked(id)
			if not unlocked(id): b.tooltip_text=requirement_text(id)
			b.toggled.connect(set_choice.bind(id))
		add_child(b)

func set_choice(enabled:bool,id:int):
	if enabled and not unlocked(id):
		switches[id].set_pressed_no_signal(false)
		skill_notice.text=requirement_text(id)
		skill_notice.show()
		notice_time=3.0
		return
	if id==3: inventory.skinning_enabled=enabled
	if not enabled and gathering>=0 and resource_id(gathering)==id:
		gathering=-1
		goal=feet

func draw_action(b:Button,art:Texture2D):
	var c:=b.size/2
	var r:=c.x-3
	var active:=b.button_pressed
	var rim:=Color("ffdf88") if active else Color("afb9ba")
	if b.is_hovered() and not b.disabled: rim=Color("fff2ce")
	b.draw_circle(c,r+2,Color("101829e6"),true,-1,true)
	b.draw_circle(c,r,rim,true,-1,true)
	b.draw_circle(c,r-(3 if active else 1.5),Color("136356") if active else Color("17232e"),true,-1,true)
	var tint:=Color.WHITE if active or b.is_hovered() else Color("a3a8b4")
	var side:=b.size.x*0.65
	b.draw_texture_rect(art,Rect2(c-Vector2.ONE*side/2,Vector2.ONE*side),false,tint)
	if active:
		var dot:=c+Vector2.ONE*r*0.72
		b.draw_circle(dot,9,Color("10212d"),true,-1,true)
		b.draw_circle(dot,7.5,Color("74efc5"),true,-1,true)
		b.draw_polyline(PackedVector2Array([dot+Vector2(-4,0),dot+Vector2(-1,3),dot+Vector2(4,-3)]),Color("0b3734"),2,true)
	if b.disabled: b.draw_circle(c,r+1,Color("121b2db0"),true,-1,true)

func layout():
	if returning: return
	unit = clampf(minf(size.x/780,size.y/580),0.65,1.65)
	exit_button.size = Vector2(184,52)
	exit_button.position = Vector2((size.x-184)/2,size.y-72).round()
	var pitch:=minf(76,floorf((size.y-100)/5))
	var top:=maxf(inventory.status_hud.zone_rect(size).end.y+4,roundf((size.y-pitch*5)/2))
	var order:=[attack,switches[3],switches[2],switches[1],switches[0]]
	for i in order.size():
		var b:Button=order[i]
		b.size=Vector2.ONE*(pitch-5)
		b.position=Vector2(8 if size.x<540 else 16,top+pitch*i)
	action_area=attack.get_rect().merge(switches[0].get_rect()).grow(5)
	if size.x<540:
		exit_button.size.x=minf(140,size.x-action_area.end.x-inventory.button.size.x-15)
		exit_button.position.x=action_area.end.x+(size.x-action_area.end.x-inventory.button.size.x-4-exit_button.size.x)/2
	var edge:=inventory.status_hud.zone_rect(size).end.x+6
	var width:=minf(270,size.x-edge-8)
	badge.add_theme_font_size_override("font_size",clampi(floori(18*(width-16)/inventory.location.serif.get_string_size(badge.text,0,-1,18).x),10,18))
	badge.size = Vector2(width,40)
	badge.position = Vector2(maxf(edge,(size.x-badge.size.x)/2),14)
	skill_notice.add_theme_font_size_override("font_size",13 if size.x<460 else 15)
	skill_notice.size=Vector2(minf(286,size.x-168),42)
	skill_notice.position=Vector2((size.x-skill_notice.size.x)/2,size.y-126).round()
	result.size = Vector2(minf(126,size.x-8),36)
	reset_battle()
	badge.visible = not result.visible
	result.position = Vector2((size.x-result.size.x)/2,12)
	target = null
	feet = limit(feet)
	goal = feet
	gathering = -1
	scatter()
	animals.clear()
	# A resize rebuilds the visible population without resetting defeated slots.
	for index in mob_levels.size():
		if not layer.mob_timers.has(index): spawn_mob(index)
	advance_sources(0.0)
	field.queue_redraw()

func spawn_mob(index:int):
	var animal:=Animal.new()
	animal.level=mob_levels[index]
	animal.spawn_key=layer.mob_ids[index]
	animal.hud.assign([action_area,inventory.status_hud.zone_rect(size),badge.get_rect(),inventory.quests.shortcut.get_rect().merge(inventory.button.get_rect())])
	if not animal.spawn(mob_kind,size,unit,props,animals,feet):
		layer.mob_timers[index]=randf_range(0.3,1.2)
		return
	layer.mob_timers.erase(index)
	layer.spent.erase(animal.spawn_key)
	animals.append(animal)

func advance_mobs(delta:float):
	for index in layer.mob_timers.keys():
		layer.mob_timers[index]-=delta
		if layer.mob_timers[index]<=0: spawn_mob(index)

func limit(p:Vector2) -> Vector2:
	var margin := Vector2(32,110)*unit
	return p.clamp(margin,(size-Vector2(margin.x,88)).max(margin))

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		leave()

func leave():
	if returning: return
	start_exit(false)

func start_exit(defeat:bool):
	if inventory.travel_fade.visible: return
	process_mode=Node.PROCESS_MODE_DISABLED
	inventory.fade_travel(finish_exit.bind(defeat))

func finish_exit(defeat:bool):
	hide()
	if defeat: defeated.emit()
	else: leaving.emit()
	queue_free()

func toggle_attack(enabled:bool):
	if returning: return
	if gathering>=0 and switches[resource_id(gathering)].button_pressed: return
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
	if layer: layer.release(player_id)
	if target: target.health_fraction = 1.0
	battling = false
	hits.clear()
	hero_hp = 100
	enemy_hp = 100
	hero_bar = 1.0

func begin_battle():
	reset_battle()
	if not claim_here(target.spawn_key,target.feet,(34.0+Animal.WIDTH[target.kind]*0.46)*unit): return
	battling = true
	var gap:float = (47+Animal.WIDTH[target.kind]*0.45)*unit
	var side := 1.0 if feet.x>target.feet.x else -1.0
	if absf(limit(target.feet+Vector2(side*gap,0)).x-target.feet.x)<gap*0.9:
		side = -side
	goal = limit(target.feet+Vector2(side*gap,0))
	target.goal = target.feet
	target.sign_x = side
	fight=Combat.new(inventory,target.kind,target.level)
	hero_hp=fight.health
	enemy_hp=fight.enemy_health
	hit_enemy=true
	hit_time = fight.player_due
	badge.hide()

func advance_battle(delta:float):
	if feet!=goal: return
	if enemy_hp>0: hero_hp=fight.recover(hero_hp,delta)
	facing = feet.direction_to(target.feet)
	target.health_fraction = move_toward(target.health_fraction,float(enemy_hp)/fight.enemy_health,delta*1.25)
	hero_bar = move_toward(hero_bar,float(hero_hp)/fight.health,delta*1.25)
	hit_time -= delta
	if hit_time>0: return
	if mini(hero_hp,enemy_hp)==0:
		resolve_encounter(enemy_hp==0)
		return
	hit_enemy=fight.next_attack()
	var amount := mini(fight.hit(hit_enemy,encounter_rng),enemy_hp if hit_enemy else hero_hp)
	if amount>0 or fight.avoided=="Block": inventory.skills.combat_hit(hit_enemy,fight.hands)
	if hit_enemy: enemy_hp -= amount
	else:
		hero_hp -= amount
		if hero_hp==0: returning=true
	var height:float = Animal.WIDTH[target.kind]*0.35 if hit_enemy else 48.0
	var point := (target.feet if hit_enemy else feet)-Vector2(0,height*unit)
	var side := 1.0 if target.feet.x>feet.x else -1.0
	var delay:=fight.schedule(hit_enemy)
	hits.append({"age":0.0,"point":point,"side":side if hit_enemy else -side,"enemy":hit_enemy,"critical":fight.critical,"damage":amount,"skill":fight.avoided if amount==0 else "Stun" if fight.stunned else fight.special if not hit_enemy and fight.enemy_turn%3==0 else ""})
	hit_time=0.45 if mini(hero_hp,enemy_hp)==0 else delay+hit_time

func position_result():
	var age := 1.6-pause
	var above := feet.y-102*unit-result.size.y-12*minf(1,age*3)
	result.position = Vector2(clampf(feet.x-result.size.x/2,4,size.x-result.size.x-4),maxf(4,above)).round()
	result.modulate.a = minf(1,pause*3)
	result.pivot_offset = result.size/2
	result.scale = Vector2.ONE*(1+0.09*sin(minf(1,age*4)*PI))

func resolve_encounter(won:bool):
	if not target: return
	if won and not layer.complete(target.spawn_key,player_id): return
	if not won: layer.release(player_id)
	returning=not won
	var points:=inventory.skills.encounter_xp(target.level,won)
	if won and points>0 and reputation_town>=0:
		# Store the award in the same player save as the combat XP.
		var town=inventory.location
		town.discoveries.set_value("reputation",str(reputation_town),town.reputation(reputation_town)+1)
	inventory.skills.earn(points,"Victory" if won else "Defeat")
	battling = false
	goal = feet
	if won:
		layer.mob_timers[layer.mob_ids.find(target.spawn_key)]=randf_range(RESPAWN_MIN,RESPAWN_MAX)
		animals.erase(target)
		if switches[3].button_pressed and target.skinnable(): collect(Tiers.base(resource_tier)+3)
	result.text = ("Success" if won else "Defeat")
	result.add_theme_color_override("font_color",Color("bdffa6" if won else "ffa494"))
	badge.hide()
	result.show()
	pause = 1.6
	position_result()
	target = null
	if not won: attack.button_pressed = false

func find_source_position(id:int,width:float) -> Vector2:
	var pad := width/2+5
	var low := Vector2(pad,56+pad)
	var high := size-Vector2(pad,80+pad)
	if high.x<=low.x or high.y<=low.y: return Vector2.INF
	var previous:Vector2 = last_source_positions.get(id,Vector2.INF)
	for attempt in 120:
		var p := Vector2(randf_range(low.x,high.x),randf_range(low.y,high.y))
		if p.distance_to(previous)<minf(size.x,size.y)*0.18: continue
		var area := Rect2(p-Vector2.ONE*pad,Vector2.ONE*pad*2)
		if area.intersects(inventory.status_hud.zone_rect(size)) or area.intersects(action_area): continue
		if area.intersects(inventory.button.get_rect().grow(4)): continue
		if area.intersects(inventory.quests.shortcut.get_rect().grow(4)): continue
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
		layer.spent.erase("node_"+str(id))
		last_source_positions[id] = p
		props.append([p,width,-1-id])
		field.queue_redraw()

func choose_source():
	var closest := INF
	for prop in props:
		if prop[2]>=0: continue
		if not switches[resource_id(-1-prop[2])].button_pressed: continue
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
	if not inventory.skills.can_harvest(id): return
	if inventory.give(id):
		collected_icon=inventory.item_icon(id)
		inventory.skills.harvested(id)
		collected_icon=null
		inventory.quests.record_harvest(id)
	else:
		float_gain("Inventory full",null,Color("ffae91"),battling or target!=null)

func float_xp(points:float,source:String):
	var skin:=source=="Skinning"
	var icon:Texture2D=collected_icon if skin or source=="Gathering" else null
	float_gain("+%s XP"%str(points),icon,Color("ffdf88"),skin or source in ["Victory","Defeat"])

func float_gain(text:String,icon:Texture2D,tint:Color,combat:bool):
	var lift:=52.0 if combat else 0.0
	for gain in gains:
		if gain.age<0.65: gain.lift+=38
	gains.append({"text":text,"icon":icon,"color":tint,"anchor":feet-Vector2(0,93*unit+18),"age":0.0,"lift":lift})
	actor.queue_redraw()

func draw_gain(gain:Dictionary):
	var t:float=gain.age/GAIN_DURATION
	var opacity:=clampf((1.0-t)*3.6,0,1)
	var font:=ThemeDB.fallback_font
	var px:=clampi(roundi(18*unit),16,22)
	var extent:=float(px*2) if gain.icon else 0.0
	var offset:=extent+8 if gain.icon else 0.0
	var w:=font.get_string_size(gain.text,0,-1,px).x+offset
	var pos:Vector2=gain.anchor-Vector2(w/2,52*t)
	pos.x=clampf(pos.x,6,size.x-w-6)
	var ceiling:=maxf(23,inventory.status_hud.zone_rect(size).end.y+20 if pos.x<inventory.status_hud.size.x+12 else badge.get_rect().end.y+20)
	if gain.anchor.y<ceiling+26+gain.lift:
		var x:float=gain.anchor.x
		pos.x=clampf(x+35*unit if x<size.x/2 else x-35*unit-w,6,size.x-w-6)
		pos.y=maxf(ceiling+52,gain.anchor.y+58)-52*t
	else: pos.y=maxf(ceiling,pos.y-gain.lift)
	pos=pos.round()
	if gain.icon:
		var rect:=Rect2(pos-Vector2(0,extent/2),Vector2.ONE*extent)
		actor.draw_texture_rect(gain.icon,Rect2(rect.position+Vector2(1,2),rect.size),false,Color(0,0,0,0.55*opacity))
		actor.draw_texture_rect(gain.icon,rect,false,Color(Color.WHITE,opacity))
	pos+=Vector2(offset,roundf(px*0.36))
	actor.draw_string_outline(font,pos,gain.text,0,-1,px,5,Color(Color("211829"),opacity))
	actor.draw_string(font,pos,gain.text,0,-1,px,Color(gain.color,opacity))

func _process(delta):
	if notice_time>0:
		notice_time=maxf(0,notice_time-delta)
		if notice_time==0: skill_notice.hide()
	if not gains.is_empty():
		for gain in gains: gain.age+=delta
		while not gains.is_empty() and gains[0].age>=GAIN_DURATION: gains.pop_front()
		actor.queue_redraw()
	if returning and not battling:
		pause=maxf(0,pause-delta)
		position_result()
		if pause==0: start_exit(true)
		return
	advance_sources(delta)
	advance_mobs(delta)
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
	if not battling and gathering<0 and pause==0 and (switches[0].button_pressed or switches[1].button_pressed or switches[2].button_pressed):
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
	var speed:float=inventory.profile.move_speed*unit
	var arrival_time:=Loadout.arrival(feet.distance_to(goal),speed)
	if feet!=goal:
		facing = (goal-feet).normalized()
		if absf(facing.y)<0.32: facing.y = 0
		feet = feet.move_toward(goal,speed*delta)
		phase = fmod(phase+delta*3.2,1.0)
	else:
		phase = 0
	if gathering>=0 and feet==goal:
		var node_key:="node_"+str(gathering)
		if layer.owners.get(node_key)!=player_id and not claim_here(node_key,goal):
			gathering=-1
		else:
			harvest_elapsed += maxf(0,delta-arrival_time)
	if gathering>=0 and harvest_elapsed>=HARVEST_SECONDS:
		for prop in props:
			if prop[2]==-1-gathering:
				if not unlocked(resource_id(gathering)): break
				var available := inventory.destination(reward(gathering))>=0
				if available and not layer.complete("node_"+str(gathering),player_id): break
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
		if animal.feet.y<=feet.y: animal.paint(actor)
	board.traveler.paint(actor,feet-Vector2(0,17)*unit,1.75*unit,feet!=goal,phase,clock,facing)
	actor.draw_set_transform(Vector2.ZERO)
	for animal in animals:
		if animal.feet.y>feet.y: animal.paint(actor)

	for animal in animals:
		draw_health(animal)

	if battling:
		var p := Vector2(clampf(feet.x,30,size.x-30),maxf(10,feet.y-100*unit)).round()
		actor.draw_style_box(bar_style,Rect2(p-Vector2(29,7),Vector2(58,14)))
		actor.draw_rect(Rect2(p-Vector2(25,3),Vector2(50*hero_bar,6)),Color("65dfff"))
	for hit in hits: draw_hit(hit)
	for gain in gains: draw_gain(gain)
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
	if not hit.skill.is_empty():
		text=hit.skill+"  "+text if hit.damage>0 else hit.skill
		px=mini(px,17)
	if hit.get("critical",false):
		text="Crit! "+text
		tint=Color("fff263")
		px=mini(px+2,24)
	elif hit.skill=="Miss":
		tint=Color("e7effa")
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
	var height:float = animal.body_height()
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
		if area.intersects(exit_button.get_rect().grow(15)) or area.intersects(action_area): continue
		if area.grow(54*unit).has_point(size*0.5): continue
		var free := true
		for other in occupied:
			if area.intersects(other):
				free = false
				break
		if free:
			occupied.append(area)
			props.append([p,width,id])
