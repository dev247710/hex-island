extends RefCounted

const Combat:=preload("res://combat.gd")
const Loadout:=preload("res://loadout.gd")
const TITLES:=["Attributes","Combat Stats","Protection","Defense Chances"]
const NAMES:=["Strength","Agility","Intellect","Wisdom","Stamina","Endurance","Max Health","Move Speed","Hit Damage","Attack Time","Hit Chance","Critical Chance","Stun","Special Ward","Blunt","Edged","Ranged","Magic","Evasion","Parry","Block","Health Regen","Max Mana","Mana Regen","Mana Cost"]
const TYPES:=["Boars, bears, Rotroot, golems, mammoths and yetis","Wolves and foxes","Blight Apple","Madcap and Mad Frost Mage"]
var panels:=[]
var rows:=[]
var explanations:=[]
var popup:Label
var selected:=-1
var frame:Control

func _init(profile):
	frame=profile.player_page
	for name in TITLES:
		var heading=profile.caption(frame,18,"ffcf82")
		heading.text=name
		heading.add_theme_font_override("font",profile.heading.get_theme_font("font"))
		panels.append(heading)
	for i in NAMES.size():
		var row:=Button.new()
		frame.add_child(row)
		row.focus_mode=Control.FOCUS_NONE
		row.mouse_default_cursor_shape=Control.CURSOR_HELP
		for state in ["normal","hover","pressed"]:
			var bg:=StyleBoxFlat.new()
			bg.bg_color=Color("2b4855") if state!="normal" else Color("1c313f" if i%2==0 else "182b38")
			bg.set_corner_radius_all(4)
			row.add_theme_stylebox_override(state,bg)
		var title=profile.caption(row,15,"e3ebec")
		title.text=NAMES[i]
		var value=profile.caption(row,15,"ffda94" if i<6 else "97e2ce")
		value.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		for label in [title,value]: label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		rows.append([row,title,value])
		row.mouse_entered.connect(explain.bind(i))
		row.mouse_exited.connect(clear.bind(i))
		row.pressed.connect(explain.bind(i))
	popup=profile.caption(frame,14,"fff1cf")
	popup.z_index=12
	popup.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var style=profile.bag.box("0b1924","ccaa68")
	for side in 4: style.set_content_margin(side,12)
	popup.add_theme_stylebox_override("normal",style)
	popup.hide()

func clear(index:int):
	if selected==index:
		selected=-1
		popup.hide()

func explain(index:int):
	if explanations.is_empty(): return
	selected=index
	var lines:=[NAMES[index]+"   ·   "+rows[index][2].text]
	var font:=popup.get_theme_font("font")
	for paragraph in explanations[index].split("\n",false):
		var line:=""
		for word in paragraph.split(" ",false):
			if font.get_string_size(line+" "+word,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x>308:
				lines.append(line)
				line=""
			line+=(" " if line else "")+word
		lines.append(line)
	popup.text="\n".join(lines)
	popup.size=Vector2(342,popup.get_minimum_size().y)
	var row:Button=rows[index][0]
	var y:=row.position.y-popup.size.y-5
	if y<5: y=row.position.y+row.size.y+5
	popup.position=Vector2(clampf(row.position.x,12,frame.size.x-popup.size.x-12),y)
	popup.show()

func layout(mobile:bool):
	clear(selected)
	var left:=12 if mobile else 18
	var right:=192 if mobile else 404
	var w:=172 if mobile else 338
	for group in 4:
		var indices:Array=[[0,1,2,3,4,5,22,23,24],[6,21,7,8,9,10,11,12,13],[14,15,16,17],[18,19,20]][group]
		var x:int=[left,right,left,right][group] if mobile else [right,left,right,right][group]
		var y:int=[345,345,572,572][group] if mobile else [70,387,302,472][group]
		var width:int=w
		var pitch:int=31 if mobile else 32
		if group<2: pitch=22
		panels[group].position=Vector2(x+4,y)
		for j in indices.size():
			var r:Array=rows[indices[j]]
			r[0].position=Vector2(x,y+28+j*pitch)
			r[0].size=Vector2(width,pitch-2)
			for field in [1,2]:
				r[field].position=Vector2(8,0)
				r[field].size=Vector2(width-16,pitch-2)
				r[field].add_theme_font_size_override("font_size",13 if mobile else 15)

func refresh(profile):
	var battle:=Combat.new(profile.bag)
	var stats:Array=profile.totals
	var values:=stats.duplicate()
	values.append_array([battle.health,roundi(profile.move_speed),"%d–%d"%[battle.damage,battle.damage+2],
		String.num(battle.interval,3)+" s",str(battle.hit_chance)+"%",String.num(battle.crit_chance,1)+"%",String.num(battle.stun,2)+" s",battle.ward])
	values.append_array(battle.protection)
	for chance in [battle.evasion,battle.parry,battle.block]: values.append(str(chance)+"%")
	values.append_array([String.num(battle.health_regen,2)+"/s",battle.max_mana,String.num(battle.mana_regen,2)+"/s",battle.mana_cost])
	for i in range(22,25):
		rows[i][0].visible=battle.max_mana>0
		if not rows[i][0].visible: clear(i)
	explanations.clear()
	for i in 6:
		var parts:=["Base 1"]
		for slot in profile.worn.size():
			var id:int=profile.worn[slot]
			if id<0: continue
			for effect in profile.effects(id,profile.rolls[slot]):
				if effect[0]==i: parts.append("%s +%s"%[profile.bag.NAMES[id],str(effect[1])])
		explanations.append(profile.EFFECTS[i]+"\n"+" · ".join(parts))
	explanations.append("100 base + 8 per Stamina (%s).\n%s"%[str(stats[4]),"\n".join(battle.health_notes) if battle.health_bonus else "Unarmed adds no extra health."])
	var weights:Vector3=profile.Loadout.movement_weights(profile.worn)
	explanations.append("240 base. Per point above 1 with current weapons, add %s per Strength, %s per Stamina and %s per Endurance. Bonus caps at 120 before gear.\n"%[weights.x,weights.y,weights.z]+" · ".join(battle.speed_notes))
	explanations.append("Weapon base + scaled attribute and mastery bonuses. Magic adds Wisdom. Off-hand adds half its weapon contribution. Unarmed hits for 18–20.\n"+"\n".join(battle.damage_notes))
	explanations.append("Seconds between hits. Dual wielding averages both weapons. Unarmed takes 1.1 seconds.\n"+" · ".join(battle.timing_notes))
	explanations.append("95%% base. Each %s point above 1 adds 1 percentage point, up to 99%%. A miss deals no damage and cannot stun."%battle.accuracy_stat)
	var crit_rule:="Each point of Intellect or Wisdom above 1 adds 0.5 percentage points." if battle.spell_crit else "Each point of Agility above 1 adds 1 percentage point."
	explanations.append("5% base on landed hits. "+crit_rule+" Maximum 35%. Critical strikes deal 1.5× damage after guard.")
	explanations.append("Every third swing that connects delays the enemy’s next attack. Mace adds 0.55 seconds, Great Mace adds 1.1. Only the longer stun applies.")
	explanations.append("Wisdom reduces the bonus damage of every third enemy strike by one per point, down to zero.")
	for i in 4:
		var parts:=[]
		if i==3: parts.append("Wisdom +%d"%battle.ward)
		for piece in battle.armor_notes:
			if piece[1][i]: parts.append("%s +%d"%[piece[0],piece[1][i]])
		var rates:=[]
		for row in Combat.BLOCK: rates.append(str(row[i]))
		explanations.append("%s attacks. Flat points blocked when hit. A 20-point hit deals %d damage. At least 1 always gets through.\nHeavy / medium / light / shield block %s per tier. Each trained skill level adds 1 per contributing piece.\n%s"%[TYPES[i],battle.taken(20,i)," / ".join(rates)," · ".join(parts)])
	explanations.append("Avoid any hit. Agility above 1 grants 1% per point. Each light piece adds 4%, each heavy piece subtracts 3%. Maximum 30%.")
	explanations.append("Deflect blunt and edged hits with a melee weapon. Base 9% + 1% per Agility, minus 3% per heavy piece. Maximum 20%.")
	explanations.append("Stop physical hits with a shield. Base 17% + 2% per shield tier + 1% per Endurance. Maximum 35%. Magic bypasses shields.")
	explanations.append("During combat, recover 0.5 HP per second plus 0.25 per Stamina and 0.25 per Endurance. Recovery stops at max health.")
	explanations.append("Start every fight with 50 mana plus 8 per Intellect and 4 per Wisdom.")
	explanations.append("During combat, recover 2 mana per second plus 0.5 per Wisdom, up to max mana.")
	explanations.append("Each attack spends up to 8 mana per wand or 12 per staff, even on a miss. Running low does not reduce damage or slow attacks.")
	for i in values.size():
		rows[i][2].text=String.num(values[i],3) if values[i] is float else str(values[i])
	if selected>=0: explain(selected)
