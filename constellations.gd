extends RefCounted

# Each row is a suffix and two indices into Profile.STATS. Keep order stable in saves.
const PAIRS:=[
	["Orion",0,1],["Perseus",0,2],["Cepheus",0,3],["Hercules",0,4],["Fornax",0,5],
	["Lyra",1,2],["Sagitta",1,3],["Gemini",1,4],["Auriga",1,5],
	["Cassiopeia",2,3],["Andromeda",2,4],["Pictor",2,5],
	["Ara",3,4],["Crux",3,5],["Vela",4,5]
]
const RARITY:=["Common","Uncommon","Rare","Epic","Legendary"]
const COLORS:=["fff2ce","86eca5","80caff","d0a2ff","ffbd55"]
# Integer basis points keep the preview and the random draw identical.
const BASE_ODDS:=[8000,1500,400,90,10]
const MAX_BONUS_LEVELS:=40
const CRAFT_STEP:=50
const COMBAT_STEP:=25

static func quality(skills,id:int)->Dictionary:
	var key:int=id%skills.Tiers.STRIDE
	var use_key:int=skills.ARMOR[(key-8)/3] if key<17 else key
	var craft:int=skills.skill_level(1,key)
	var combat:int=skills.skill_level(0,use_key) if use_key in skills.COMBAT else 0
	var craft_bonus:=mini(craft-1,MAX_BONUS_LEVELS)*CRAFT_STEP
	var combat_bonus:=clampi(combat-1,0,MAX_BONUS_LEVELS)*COMBAT_STEP
	var steps:=(craft_bonus+combat_bonus)/25
	var odds:=BASE_ODDS.duplicate()
	# Split each 0.25 percentage point across the four higher rarities.
	for i in 5: odds[i]+=steps*[-25,15,7,2,1][i]
	return {odds=odds,craft=craft,combat=combat,craft_bonus=craft_bonus,combat_bonus=combat_bonus,
		craft_name=skills.skill_name(key,1),combat_name=skills.skill_name(use_key,0) if combat else ""}

static func generate(odds:Array=BASE_ODDS)->int:
	var chance:=randi_range(0,9999)
	var grade:=0
	while chance>=odds[grade]:
		chance-=odds[grade]
		grade+=1
	return grade*PAIRS.size()+randi_range(0,PAIRS.size()-1)

static func grade_of(roll:int)->int:
	return roll/PAIRS.size()

static func color(roll:int)->Color:
	return Color(COLORS[grade_of(roll)])

static func title(base:String,roll:int)->String:
	if roll<0: return base
	return base+" of "+PAIRS[roll%PAIRS.size()][0]

