extends RefCounted

const Tiers:=preload("res://tiers.gd")
# Power multiplier, seconds per attack, movement, stun, tier-one main-hand damage, growth per tier.
const RULES:={
	17:[1.00,1.10,1.00,0.0,29.00,3.00], # Sword
	19:[1.32,1.34,0.96,0.0,38.28,3.96], # Axe
	20:[1.04,1.20,0.95,0.55,30.16,3.12], # Mace
	22:[1.15,1.22,0.92,0.0,36.80,6.90], # Great Sword
	23:[1.52,1.49,0.87,0.0,48.64,9.12], # Great Axe
	24:[1.16,1.35,0.86,1.10,37.12,6.96], # Great Mace
	25:[0.94,0.98,1.04,0.0,27.26,2.82], # Wand
	26:[1.15,1.20,0.96,0.0,36.80,6.90], # Staff
	27:[1.00,1.05,1.02,0.0,32.00,6.00], # Bow
	28:[1.29,1.32,0.93,0.0,41.28,7.74], # Crossbow
	33:[0.82,0.82,1.08,0.0,23.78,2.46], # Dagger
	34:[1.12,1.14,0.94,0.0,35.84,6.72] # Polearm
}

static func weapon_damage(id:int)->float:
	var rule:Array=RULES[id%Tiers.STRIDE]
	return rule[4]+(Tiers.tier_of(id)-1)*rule[5]

static func weapon_summary(id:int)->String:
	if id<0 or not RULES.has(id%Tiers.STRIDE): return ""
	var rule:Array=RULES[id%Tiers.STRIDE]
	var base:=roundi(weapon_damage(id))
	return "Base %d–%d dmg · %s s/hit"%[base,base+2,String.num(rule[1],2)]

static func armor_weight(id:int)->int:
	return (id%Tiers.STRIDE-8)/3

static func speed_factor(slot:int,id:int)->float:
	if id<0: return 1.0
	if slot<3: return [0.97,0.99,1.0][armor_weight(id)]
	var key:=id%Tiers.STRIDE
	if key==21: return 0.93
	return RULES[key][2] if RULES.has(key) else 1.0

# Strength, Stamina, Endurance. Equal investment gives every weapon the same bonus.
static func movement_weights(worn:Array)->Vector3:
	var weights:=Vector3.ZERO
	var hands:=0
	for slot in [3,4]:
		match worn[slot]%Tiers.STRIDE:
			33,27: weights+=Vector3(0.5,3.5,2)
			17,34: weights+=Vector3(2,2,2)
			19,20,28: weights+=Vector3(2.5,1.5,2)
			22: weights+=Vector3(3,1.5,1.5)
			23,24: weights+=Vector3(3.5,1,1.5)
			25,26: weights+=Vector3(0.5,2,3.5)
			_: continue
		hands+=1
	return weights/hands if hands else Vector3(1,2,3)

static func movement(stats:Array,worn:Array)->float:
	var extra:=(Vector3(stats[0],stats[4],stats[5])-Vector3.ONE).max(Vector3.ZERO)
	var speed:=240.0+minf(120.0,extra.dot(movement_weights(worn)))
	for slot in 5: speed*=speed_factor(slot,worn[slot])
	return speed

# All distances use the same zone coordinate system, independent of screen size.
static func arrival(distance:float,speed:float,reach:float=0.0)->float:
	return maxf(distance-reach,0.0)/speed if speed>0 else INF

# Compare contenders for one target at a common tick. Exact ties keep registration order.
static func first_arrival(contenders:Array,target:Vector2,reach:float=0.0)->int:
	var winner:=-1
	var earliest:=INF
	for i in contenders.size():
		var runner:Dictionary=contenders[i]
		var eta:float=runner.start+arrival(runner.feet.distance_to(target),runner.speed,reach)
		if eta<earliest:
			earliest=eta
			winner=i
	return winner
