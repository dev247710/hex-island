extends Panel

const Tiers:=preload("res://tiers.gd")
const Stars:=preload("res://constellations.gd")
const Loadout:=preload("res://loadout.gd")
const CREAM:=Color("fff2d9")
const MUTED:=Color("becfdb")
const GOLD:=Color("f0c782")
var lines:Array=[]
var y:=0
var bonus_width:=0.0

func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("101d29fc")
	style.border_color=Color("b99461")
	style.set_corner_radius_all(9)
	style.set_border_width_all(1)
	style.shadow_size=5
	style.shadow_color=Color("08091270")
	add_theme_stylebox_override("panel",style)
	hide()

func line(value:String,ink:Color,px:=14):
	var font:=ThemeDB.fallback_font
	var width:=size.x-28
	var part:=""
	for word in value.split(" "):
		var next:=word if part.is_empty() else part+" "+word
		if not part.is_empty() and font.get_string_size(next,0,-1,px).x>width:
			lines.append([part,y+px,ink,px])
			y+=px+6
			part=word
		else: part=next
	lines.append([part,y+px,ink,px])
	y+=px+6

func pair(left:String,right:String,ink:Color):
	var px:=14
	var font:=ThemeDB.fallback_font
	while px>10 and font.get_string_size(left+right,0,-1,px).x>size.x-40: px-=1
	lines.append([left,y+px,ink,px,right])
	y+=px+6

func bonus_line(amount:String,description:String,ink:Color):
	bonus_width=maxf(bonus_width,ThemeDB.fallback_font.get_string_size(amount,0,-1,14).x)
	lines.append([amount,y+14,ink,14,description,"bonus"])
	y+=20

func populate(bag,id:int,roll:int=-1,equipped:int=-1,count:int=1):
	var p=bag.profile
	lines.clear()
	bonus_width=0
	y=10
	size.x=minf(286,get_viewport_rect().size.x-12)
	if id<0:
		var busy:bool=equipped==p.OFF_HAND and p.worn[p.HAND]>=0 and bag.item_type(p.worn[p.HAND])=="Two-handed"
		line("Both hands in use" if busy else p.LABELS[equipped],CREAM,16)
	else:
		line(Stars.title(bag.NAMES[id],roll),Stars.color(roll),17)
		y+=2
		var slot:int=p.slot_for(id)
		var kind:String=bag.item_type(id)
		var key:=id%Tiers.STRIDE
		if slot>=0:
			if kind in ["One-handed","Two-handed","Off-hand"]:
				var family:String=Tiers.GEAR[Tiers.OFFSETS.find(key)]
				if key==31: family="Book"
				pair({"One-handed":"One Hand","Two-handed":"Two Hand","Off-hand":"Off Hand"}[kind],family.trim_prefix("Great "),MUTED)
			elif kind=="Armor":
				pair(p.LABELS[slot],["Metal","Leather","Cloth"][Loadout.armor_weight(id)],MUTED)
			else:
				line("Slot · "+p.LABELS[slot],MUTED)
		else:
			line(kind,CREAM)
		if slot>=0:
			y+=5
			if Loadout.RULES.has(key):
				var base:=roundi(Loadout.weapon_damage(id))
				pair("%d–%d damage"%[base,base+2],String.num(Loadout.RULES[key][1],2)+" speed",CREAM)
			for effect in p.effects(id,roll):
				bonus_line("+%s"%effect[1],p.STATS[effect[0]],Color("95e3be"))
		y+=6
		line("Tier %d"%Tiers.tier_of(id),MUTED,13)
		var price:=Tiers.sell_price(id,roll)
		line(("Sell price each · %d" if count>1 else "Sell price · %d")%price,GOLD)
		if count>1: line("Stack of %d · %d"%[count,price*count],GOLD,13)
	size.y=y+7
	queue_redraw()

func _draw():
	for row in lines:
		if row.size()==6 and row[5]=="bonus":
			draw_string(ThemeDB.fallback_font,Vector2(14,row[1]),row[0],HORIZONTAL_ALIGNMENT_RIGHT,bonus_width,row[3],row[2])
			draw_string(ThemeDB.fallback_font,Vector2(14+bonus_width+7,row[1]),row[4],HORIZONTAL_ALIGNMENT_LEFT,-1,row[3],row[2])
			continue
		draw_string(ThemeDB.fallback_font,Vector2(14,row[1]),row[0],HORIZONTAL_ALIGNMENT_LEFT,-1,row[3],row[2])
		if row.size()==5:
			draw_string(ThemeDB.fallback_font,Vector2(14,row[1]),row[4],HORIZONTAL_ALIGNMENT_RIGHT,size.x-28,row[3],row[2])
		if row[2]==GOLD:
			var width:=ThemeDB.fallback_font.get_string_size(row[0],HORIZONTAL_ALIGNMENT_LEFT,-1,row[3]).x
			draw_set_transform(Vector2(14+width+12,row[1]-5),0,Vector2.ONE*0.65)
			preload("res://gold_coin.gd").paint(self,Vector2.ZERO)
			draw_set_transform(Vector2.ZERO)
