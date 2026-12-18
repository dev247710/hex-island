extends RefCounted

const Tiers:=preload("res://tiers.gd")
# Species order follows wildlife.gd. Every third strike uses the creature's skill.
const CREATURES:=[
	["Charge",4,1,1,5], ["Pounce",0,2,0,4], ["Maul",6,1,1,6],
	["Quick bite",0,1,0,3], ["Spore burst",2,0,0,4],
	["Root lash",0,1,0,3], ["Seed volley",2,0,1,3]
]
var health:int
var damage:int
var hit_chance:int
var crit_chance:int
var critical:=false
var accuracy_stat:="Agility"
var missed:=false
const CRIT_MULTIPLIER:=1.5
enum Type { BLUNT, EDGED, RANGED, MAGIC }
const ATTACKS:=[Type.BLUNT,Type.EDGED,Type.BLUNT,Type.EDGED,Type.MAGIC,Type.BLUNT,Type.RANGED]
# Per-tier protection for heavy, medium, light and shields.
const BLOCK:=[[1,4,4,0],[4,2,2,1],[1,1,1,4],[3,3,4,0]]
var protection:=[0,0,0,0]
var incoming:int
var evasion:=0
var parry:=0
var block:=0
var avoided:=""
var bulk:=0
var light:=0
var melee:=false
var shield_tier:=0
var damage_notes:=[]
var health_bonus:=0
var speed_notes:=[]
var timing_notes:=[]
var armor_notes:=[]
var health_notes:=[]
var ward:int
var enemy_health:int
var enemy_power:int
var enemy_guard:int
var special:String
var special_power:int
var enemy_turn:=0
var hands:Array
const Loadout:=preload("res://loadout.gd")
var interval:=1.10
var stun:=0.0
var player_turn:=0
var player_due:=0.16
var enemy_due:=0.71
var stunned:=false

func next_attack()->bool:
	return player_due<=enemy_due

func schedule(player:bool)->float:
	stunned=false
	var now:=minf(player_due,enemy_due)
	if player:
		player_turn+=1
		player_due+=interval
		if not missed and stun>0 and player_turn%3==0:
			enemy_due+=stun
			stunned=true
	else: enemy_due+=1.10
	return minf(player_due,enemy_due)-now

func _init(bag,kind:int=-1,level:int=1):
	if kind>=0:
		var species:Array=CREATURES[kind]
		special=species[0]
		enemy_health=36+22*level+species[1]
		enemy_power=8+5*level+species[2]
		enemy_guard=level/4+species[3]
		special_power=species[4]+level/3
		incoming=ATTACKS[kind]
	var profile=bag.profile
	var stats:Array=profile.totals
	health=100+roundi(8*stats[4])
	ward=stats[3]
	damage=18
	protection[Type.MAGIC]=ward
	hands=profile.worn.duplicate()
	var armed:=false
	for slot in 5:
		var id:int=hands[slot]
		if id<0: continue
		var key:=id%Tiers.STRIDE
		var tier:=Tiers.tier_of(id)
		var factor:=Loadout.speed_factor(slot,id)
		if factor!=1.0: speed_notes.append("%s ×%s"%[bag.NAMES[id],String.num(factor,2)])
		if slot<3 or key==21:
			var weight:=Loadout.armor_weight(id) if slot<3 else 3
			if weight==0: bulk+=1
			if weight==2: light+=1
			if weight==3: shield_tier=tier
			var skill:int=bag.skills.ARMOR[weight] if slot<3 else 21
			var training:=int(bag.skills.xp[0].get(skill,0))/100
			var amounts:=[]
			for type in 4:
				var amount:int=BLOCK[weight][type]*tier
				if amount>0: amount+=training
				protection[type]+=amount
				amounts.append(amount)
			armor_notes.append([bag.NAMES[id],amounts])
		elif key in bag.skills.WEAPONS:
			if key not in [25,26,27,28]: melee=true
			var power:=roundi(stats[profile.bonus(id)[0]]*2)
			if key in [25,26]: power+=ward
			var mastery:int=int(bag.skills.xp[0].get(key,0))/100
			var rule:Array=Loadout.RULES[key]
			var base:=Loadout.weapon_damage(id)
			# Only the main hand includes the traveler's base hit.
			if armed: base-=18.0*rule[0]
			var strike:=roundi((base+(power+mastery)*rule[0])*(0.5 if armed else 1.0))
			var attribute:int=profile.bonus(id)[0]
			var hp:=roundi(stats[attribute]*(1 if armed else 2))
			health_bonus+=hp
			health_notes.append("%s +%d (%s ×%d)"%[bag.NAMES[id],hp,profile.STATS[attribute],1 if armed else 2])
			timing_notes.append("%s %s s"%[bag.NAMES[id],String.num(rule[1],2)])
			damage_notes.append("%s · %s +%d"%[bag.NAMES[id],"Off-hand" if armed else "Main",strike])
			if not armed:
				damage=strike
				interval=rule[1]
				armed=true
			else:
				damage+=strike
				interval=(interval+rule[1])*0.5
			stun=maxf(stun,rule[3])

	health+=health_bonus
	# The active weapon sets the accuracy attribute for the combined attack.
	var primary:int=hands[3] if hands[3]>=0 else hands[4]
	var magic:=primary%Tiers.STRIDE in [25,26]
	accuracy_stat="Intellect" if magic else "Agility"
	var extra:=maxi(0,int(stats[2 if magic else 1])-1)
	hit_chance=mini(99,95+extra)
	crit_chance=mini(35,5+extra)
	evasion=clampi(stats[1]-1+light*4-bulk*3,0,30)
	if melee: parry=clampi(9+stats[1]-bulk*3,0,20)
	if shield_tier: block=mini(30,12+shield_tier*2+stats[5])

func defend(roll:int)->String:
	if roll<evasion: return "Evade"
	roll-=evasion
	if incoming in [Type.BLUNT,Type.EDGED]:
		if roll<parry: return "Parry"
		roll-=parry
	if incoming!=Type.MAGIC and roll<block: return "Block"
	return ""

func taken(raw:int,type:int)->int:
	return maxi(1,raw-protection[type])

func hit(player:bool,rng:RandomNumberGenerator)->int:
	avoided=""
	critical=false
	missed=false
	if player:
		missed=rng.randi_range(0,99)>=hit_chance
		if missed:
			avoided="Miss"
			return 0
		critical=rng.randi_range(0,99)<crit_chance
		var amount:=maxi(1,damage-enemy_guard+rng.randi_range(0,2))
		return roundi(amount*CRIT_MULTIPLIER) if critical else amount
	enemy_turn+=1
	avoided=defend(rng.randi_range(0,99))
	if not avoided.is_empty(): return 0
	var extra:=maxi(0,special_power-ward) if enemy_turn%3==0 else 0
	return taken(enemy_power+extra+rng.randi_range(0,1),incoming)
