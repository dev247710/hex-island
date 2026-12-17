extends RefCounted

# Within a tier: four resources, four materials, nine armor pieces and sixteen armory items.
# Preserve the copper sword and ring at IDs 17 and 18.
const STRIDE:=33
const ARMORY:=preload("res://armory.png")
const GEAR:=["Sword","Axe","Mace","Shield","Greatsword","Greataxe","Greatmace","Wand","Staff","Bow","Crossbow","Ring","Necklace","Trinket","Spellbook","Orb"]
const OFFSETS:=[17,19,20,21,22,23,24,25,26,27,28,18,29,30,31,32]
# Material offsets: 4 timber, 5 metal, 6 fabric, 7 leather.
const COSTS:=[
 {5:2,4:1},{5:2,4:2},{5:3,4:1},{4:3,5:2},
 {5:4,7:1},{5:3,4:3},{5:4,4:2},
 {4:1,5:1},{4:3,5:1},{4:3,7:1},{4:3,5:2},
 {5:1},{5:2,7:1},{5:1,6:2},{7:2,6:2},{5:2,6:1}
]

static func armory_icon(tier:int,col:int) -> AtlasTexture:
	var icon:=AtlasTexture.new()
	icon.atlas=ARMORY
	icon.region=Rect2(col*128,(tier-1)*128,128,128)
	icon.filter_clip=true
	return icon

const SHEET := preload("res://tier_resources.png")
const AREAS := ["Greenlands","Prairie","Red earth","High peaks","Sapphire","Marsh","Lava pools","Snowfields","Violet","Coast","Basalt","Crowlands","Deep Crowlands"]
const BIOMES := {"g":1,"f":1,"p":2,"w":2,"r":3,"m":4,"c":5,"t":6,"v":7,"s":8,"n":8,"a":9,"b":10,"l":11,"e":12}
# Timber, metal, plant, hide, fabric and leather.
const GOODS := [
 ["Oak","Copper","Flax","Raw","Linen Cloth","Leather"],
 ["Elm","Bronze","Goldwheat","Rough","Gold Linen","Rawhide"],
 ["Pine","Iron","Woolgrass","Spotted","Wool","Deerskin"],
 ["Cedar","Steel","Cotton","Thick","Fine Cloth","Tanned Hide"],
 ["Tide","Cobalt","Tide Reed","River","Tideweave","Riverhide"],
 ["Briar","Verdant","Mossgrass","Briar","Moss Silk","Briarhide"],
 ["Red Ash","Garnet","Fire Rose","Crimson","Rose Silk","Drake Skin"],
 ["Frost","Glacier","Frost Plume","Frost","Iceweave","Frosthide"],
 ["Dusk","Amethyst","Dusk Fern","Night","Dusk Silk","Night Leather"],
 ["Palm","Sunsteel","Sungrass","Golden","Sunweave","Lionhide"],
 ["Cinder","Obsidian","Flame Agave","Ash","Ember Silk","Ash Leather"],
 ["Star","Starsteel","Star Fern","Star","Star Silk","Starhide"],
 ["Dawn","Dawn Gold","Dawn Orchid","Dawn","Dawn Silk","Dawn Leather"]
]

static func base(tier:int) -> int:
	return (tier-1)*STRIDE

static func tier_of(id:int) -> int:
	return 1+id/STRIDE

static func region(kind:String,row:int) -> int:
	if kind=="e" and row>=23: return 13
	return BIOMES[kind]

static func art(tier:int,col:int) -> AtlasTexture:
	var icon:=AtlasTexture.new()
	icon.atlas=SHEET
	icon.region=Rect2(col*128,(tier-2)*128,128,128)
	icon.filter_clip=true
	return icon

