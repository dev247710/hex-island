extends RefCounted

# Local zone authority. Each zone can host multiple independent five-seat layers.
const CAPACITY:=5
const Loadout:=preload("res://loadout.gd")
var zones:={}
var membership:={}
var sequence:=0

class Layer:
	var members:={}
	var owners:={}
	var spent:={}
	var id:int
	var hex:int
	var levels:Array[int]=[]
	var timers:={}
	var mob_ids:=[]
	var mob_timers:={}

	func claim(target:String,position:Vector2,runners:Array,reach:=0.0)->String:
		if spent.has(target) or owners.has(target): return ""
		var eligible:=[]
		for runner in runners:
			if members.has(runner.player) and not owners.values().has(runner.player):
				eligible.append(runner)
		var winner:=Loadout.first_arrival(eligible,position,reach)
		if winner<0: return ""
		owners[target]=eligible[winner].player
		return owners[target]

	func complete(target:String,player:String)->bool:
		if not owners.has(target) or owners[target]!=player: return false
		owners.erase(target)
		spent[target]=true
		return true

	func release(player:String):
		for target in owners.keys():
			if owners[target]==player: owners.erase(target)

func join(hex:int,player:String,level:int,population:int=0)->Layer:
	if membership.has(player):
		if membership[player].hex==hex: return membership[player]
		leave(player)
	if not zones.has(hex): zones[hex]=[]
	var active:Layer
	for candidate in zones[hex]:
		if candidate.members.size()<CAPACITY:
			active=candidate
			break
	if not active:
		active=Layer.new()
		sequence+=1
		active.id=sequence
		active.hex=hex
		active.levels.resize(population if population>0 else randi_range(4,5))
		active.levels.fill(level)
		for i in active.levels.size(): active.mob_ids.append("mob_"+str(i))
		active.levels[randi_range(0,active.levels.size()-1)]+=1
		zones[hex].append(active)
	active.members[player]=true
	membership[player]=active
	return active

func leave(player:String):
	if not membership.has(player): return
	var layer:Layer=membership[player]
	layer.release(player)
	layer.members.erase(player)
	membership.erase(player)
	if layer.members.is_empty():
		zones[layer.hex].erase(layer)
		if zones[layer.hex].is_empty(): zones.erase(layer.hex)
