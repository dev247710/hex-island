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
const CUTOFFS:=[55,82,94,99,100]

static func generate()->int:
	var chance:=randi_range(0,99)
	var grade:=0
	while chance>=CUTOFFS[grade]: grade+=1
	return grade*PAIRS.size()+randi_range(0,PAIRS.size()-1)

static func grade_of(roll:int)->int:
	return roll/PAIRS.size()

static func color(roll:int)->Color:
	return Color(COLORS[grade_of(roll)])

static func title(base:String,roll:int)->String:
	if roll<0: return base
	return base+" of "+PAIRS[roll%PAIRS.size()][0]

