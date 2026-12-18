extends RefCounted

const SHEET:=preload("res://daggers_polearms.png")

static func icon(tier:int,kind:int)->Texture2D:
	var texture:=AtlasTexture.new()
	texture.atlas=SHEET
	texture.region=Rect2(kind*128,(tier-1)*128,128,128)
	texture.filter_clip=true
	return texture
