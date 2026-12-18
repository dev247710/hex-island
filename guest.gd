extends RefCounted

const Save:=preload("res://private_save.gd")
const DEVICE_FILE:="user://guest_device.dat"

static func remember(value:String,path:=DEVICE_FILE)->bool:
	var file:=FileAccess.open(path,FileAccess.WRITE)
	if not file: return false
	file.store_string(value)
	file.close()
	if value.is_empty() and FileAccess.file_exists(path+".name"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path+".name"))
	return true

static func saved_name(path:=DEVICE_FILE)->String:
	if not FileAccess.file_exists(path) or not FileAccess.file_exists(path+".name"): return ""
	var device:=FileAccess.get_file_as_string(path).strip_edges()
	if not device.begins_with("hex_guest_") or device.length()!=74: return ""
	var data:=ConfigFile.new()
	if data.load(path+".name")!=OK or data.get_value("guest","fingerprint","")!=device.sha256_text(): return ""
	return data.get_value("guest","username","")

static func authenticate(parent,server_key:String,path:=DEVICE_FILE,allow_create:=true)->Dictionary:
	var device:=""
	if FileAccess.file_exists(path):
		device=FileAccess.get_file_as_string(path).strip_edges()
	if not device.begins_with("hex_guest_") or device.length()!=74: device=""
	for attempt in 6:
		var create:=device.is_empty()
		if create and not allow_create: return {}
		if create: device="hex_guest_"+Crypto.new().generate_random_bytes(32).hex_encode()
		var url:=Save.HOST+"account/authenticate/device"
		url+=("?create=true&username="+parent.guest_name()) if create else "?create=false"
		var headers:=["Content-Type: application/json","Authorization: Basic "+Marshalls.utf8_to_base64(server_key+":")]
		if parent.http.request(url,headers,HTTPClient.METHOD_POST,JSON.stringify({"id":device}))!=OK: return {}
		var reply=await parent.http.request_completed
		if reply[0]!=HTTPRequest.RESULT_SUCCESS: return {}
		if reply[1]==404 and not create:
			device=""
			continue
		if reply[1]==409 and create:
			device=""
			continue
		if reply[1]!=200: return {}
		var auth=JSON.parse_string(reply[3].get_string_from_utf8())
		if not auth is Dictionary or not auth.has("token"): return {}
		var identity:={}
		var key:=await Save.unlock(parent,auth.token,identity)
		if key.size()!=32 or identity.username.is_empty(): return {}
		if not identity.guest:
			remember("",path)
			return {}
		if create and not remember(device,path): return {}
		var data:=ConfigFile.new()
		data.set_value("guest","fingerprint",device.sha256_text())
		data.set_value("guest","username",identity.username)
		if data.save(path+".name")!=OK: push_warning("Could not remember the guest name.")
		var tree:SceneTree=parent.get_tree()
		tree.set_meta("identity",identity)
		tree.set_meta("session_token",auth.token)
		tree.set_meta("refresh_token",auth.get("refresh_token",""))
		tree.set_meta("player_scope","visitor_"+identity.uid.sha256_text())
		tree.set_meta("save_key",key)
		return identity
	return {}

static func link(parent:Node,email:String,password:String,path:=DEVICE_FILE)->bool:
	var tree:=parent.get_tree()
	var identity:Dictionary=tree.get_meta("identity",{})
	if not identity.get("guest",false) or not tree.has_meta("session_token"): return false
	var response:=await Save.authenticated(parent,"account/link/email",HTTPClient.METHOD_POST,{"email":email,"password":password})
	if not response.has("data"): return false
	identity.guest=false
	tree.set_meta("player_scope",email.sha256_text())
	var device:=FileAccess.get_file_as_string(path).strip_edges()
	remember("",path)
	if device.begins_with("hex_guest_"):
		await Save.authenticated(parent,"account/unlink/device",HTTPClient.METHOD_POST,{"id":device})
	return true
