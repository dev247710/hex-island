extends RefCounted
const Save:=preload("res://private_save.gd")
const PERIOD:=30*86400
const OFFLINE:="Couldn’t verify your name. Check the connection and try again."

static func failure(reply:Dictionary)->String:
	if reply.get("status")==401: return "Session expired. Please sign in again."
	return OFFLINE

static func change(parent:Node,username:String)->String:
	var tree:=parent.get_tree()
	var identity:Dictionary=tree.get_meta("identity")
	if identity.get("guest",true) or not tree.has_meta("session_token"): return "Create an account first."
	var query:={"collection":"hex_private","key":"rename","user_id":identity.uid}
	var read:=await Save.authenticated(parent,"storage",HTTPClient.METHOD_POST,{"object_ids":[query]})
	if not read.has("data"): return failure(read)
	var objects:Array=read.data.get("objects",[])
	var version:="*"
	if not objects.is_empty():
		var obj:Dictionary=objects[0]
		var record=JSON.parse_string(obj.value)
		if not record is Dictionary: return OFFLINE
		var elapsed:=int(Time.get_unix_time_from_system())-Time.get_unix_time_from_datetime_string(obj.update_time)
		if record.get("name")==identity.username and elapsed<PERIOD:
			return "You can change your name again in %d day(s)."%ceili((PERIOD-elapsed)/86400.0)
		if elapsed<15: return "Please wait a moment before trying again."
		version=obj.version
	var lock:={"collection":query.collection,"key":query.key,"version":version,"permission_read":1,"permission_write":1,"value":JSON.stringify({"name":username})}
	var write:=await Save.authenticated(parent,"storage",HTTPClient.METHOD_PUT,{"objects":[lock]})
	if not write.has("data"): return failure(write)
	var result:=await Save.authenticated(parent,"account",HTTPClient.METHOD_PUT,{"username":username})
	if result.get("status") in [400,409]: return "That name is unavailable. Try another."
	if not result.has("data"): return failure(result)
	identity.username=username
	return ""
